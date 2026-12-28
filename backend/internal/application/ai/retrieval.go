// Hybrid retrieval (docs/architecture/ai-rag.md §6): embed the question for
// pgvector ANN, run lexical FTS alongside, fuse with Reciprocal Rank Fusion,
// and return the top-k chunks.
package ai

import (
	"context"
	"fmt"
	"log/slog"
	"strings"

	"github.com/google/uuid"

	domainai "athena/backend/internal/domain/ai"
)

// ChunkSearcher is the store-side search surface (implemented by AIStore).
type ChunkSearcher interface {
	SearchByVector(ctx context.Context, paperID uuid.UUID, vec []float32, modelID string, k int) ([]domainai.RetrievedChunk, error)
	SearchKeyword(ctx context.Context, paperID uuid.UUID, query string, k int) ([]domainai.RetrievedChunk, error)
	ListLeadingChunks(ctx context.Context, paperID uuid.UUID, k int) ([]domainai.RetrievedChunk, error)
}

// NeighborSearcher is an optional capability of a ChunkSearcher that fetches
// specific chunks of a paper by sequence number.
type NeighborSearcher interface {
	ListChunksBySeq(ctx context.Context, paperID uuid.UUID, seqs []int) ([]domainai.RetrievedChunk, error)
}

const maxExpandedTokens = 1600

// RetrievalService implements domainai.ChunkRetriever over the hybrid legs.
// Without an Embedder it degrades to keyword-only — never an error.
type RetrievalService struct {
	Embedder   domainai.EmbeddingProvider // nil ⇒ keyword only
	Searcher   ChunkSearcher
	Logger     *slog.Logger
	CandidateK int
	// MMRLambda 0 means 0.7; >= 1 disables diversity re-ranking.
	MMRLambda float64
	// NeighborWindow > 0 enables prev/next chunk expansion when the searcher supports it.
	NeighborWindow int
}

func NewRetrievalService(embedder domainai.EmbeddingProvider, searcher ChunkSearcher) *RetrievalService {
	return &RetrievalService{Embedder: embedder, Searcher: searcher, CandidateK: 12, NeighborWindow: 1}
}

func (s *RetrievalService) Retrieve(ctx context.Context, q domainai.ChunkQuery) ([]domainai.RetrievedChunk, error) {
	k := q.TopK
	if k <= 0 {
		k = 8
	}
	cand := s.CandidateK
	if cand < k {
		cand = k
	}

	type hit struct {
		rc    domainai.RetrievedChunk
		score float64
	}
	fused := map[uuid.UUID]*hit{}

	add := func(list []domainai.RetrievedChunk, weight float64) {
		for rank, rc := range list {
			h, ok := fused[rc.ID]
			if !ok {
				h = &hit{rc: rc}
				fused[rc.ID] = h
			}
			h.score += weight / float64(60+rank+1)
		}
	}

	var err error
	if s.Embedder != nil && q.Question != "" {
		var vecs [][]float32
		var embErr error
		if qe, ok := s.Embedder.(domainai.QueryEmbedder); ok {
			var v []float32
			v, embErr = qe.EmbedQuery(ctx, q.Question)
			vecs = [][]float32{v}
		} else {
			vecs, embErr = s.Embedder.Embed(ctx, []string{q.Question})
		}
		if embErr == nil && len(vecs) == 1 {
			var vecList []domainai.RetrievedChunk
			vecList, err = s.Searcher.SearchByVector(ctx, q.PaperID, vecs[0], s.Embedder.Model(), cand)
			if err != nil {
				return nil, fmt.Errorf("vector leg: %w", err)
			}
			add(vecList, 1.0)
		} else if embErr != nil {
			// Embedding outage must not kill lexical retrieval.
			if s.Logger != nil {
				s.Logger.WarnContext(ctx, "embedding leg failed, falling back to keyword retrieval", "error", embErr)
			}
		}
	}

	if q.Question != "" {
		kwList, kwErr := s.Searcher.SearchKeyword(ctx, q.PaperID, q.Question, cand)
		if kwErr != nil {
			if len(fused) == 0 {
				return nil, fmt.Errorf("keyword leg: %w", kwErr)
			}
			// Keep vector results if the lexical leg fails.
		} else {
			add(kwList, 1.0)
		}
	}

	out := make([]domainai.RetrievedChunk, 0, len(fused))
	for _, h := range fused {
		h.rc.Score = h.score
		out = append(out, h.rc)
	}
	sortByScore(out)
	lambda := s.MMRLambda
	if lambda == 0 {
		lambda = defaultMMRLambda
	}
	out = selectMMR(out, k, lambda)

	// Structural fallback: if query returned no specific hits but the paper has chunks,
	// load the paper's leading structural chunks so chat remains grounded in full text.
	if len(out) == 0 && q.PaperID != uuid.Nil && s.Searcher != nil {
		leading, lerr := s.Searcher.ListLeadingChunks(ctx, q.PaperID, k)
		if lerr == nil && len(leading) > 0 {
			return leading, nil
		}
	}

	return s.expandNeighbors(ctx, out), nil
}

func (s *RetrievalService) expandNeighbors(ctx context.Context, sel []domainai.RetrievedChunk) []domainai.RetrievedChunk {
	ns, ok := s.Searcher.(NeighborSearcher)
	if !ok || s.NeighborWindow <= 0 || len(sel) == 0 {
		return sel
	}
	type key struct {
		paper uuid.UUID
		seq   int
	}
	selected := map[key]bool{}
	for _, c := range sel {
		selected[key{c.PaperID, c.Seq}] = true
	}
	want := map[uuid.UUID][]int{}
	seen := map[key]bool{}
	for _, c := range sel {
		for d := 1; d <= s.NeighborWindow; d++ {
			for _, seq := range []int{c.Seq - d, c.Seq + d} {
				k := key{c.PaperID, seq}
				if seq < 0 || selected[k] || seen[k] {
					continue
				}
				seen[k] = true
				want[c.PaperID] = append(want[c.PaperID], seq)
			}
		}
	}
	fetched := map[key]string{}
	for paper, seqs := range want {
		got, err := ns.ListChunksBySeq(ctx, paper, seqs)
		if err != nil {
			if s.Logger != nil {
				s.Logger.WarnContext(ctx, "neighbor expansion failed, returning unexpanded chunks", "error", err)
			}
			return sel
		}
		for _, g := range got {
			fetched[key{paper, g.Seq}] = g.Content
		}
	}
	out := make([]domainai.RetrievedChunk, len(sel))
	for i, c := range sel {
		c.Before, c.After = neighborContext(c.Content, func(d int) string {
			return fetched[key{c.PaperID, c.Seq + d}]
		}, s.NeighborWindow)
		out[i] = c
	}
	return out
}

// neighborContext collects text around a match. The match itself is never
// trimmed; neighbors share whatever budget it leaves, nearest text first.
func neighborContext(match string, at func(offset int) string, window int) (string, string) {
	budget := maxExpandedTokens*int(tokensPerChar) - len(match)
	if budget <= 0 {
		return "", ""
	}
	before, after := "", ""
	for d := window; d >= 1; d-- {
		before = joinOverlapping(before, at(-d))
	}
	for d := 1; d <= window; d++ {
		after = joinOverlapping(after, at(d))
	}
	before = strings.TrimSpace(before[:len(before)-overlapLen(before, match)])
	after = strings.TrimSpace(after[overlapLen(match, after):])

	half := budget / 2
	beforeMax, afterMax := half, half
	if len(before) < half {
		afterMax = budget - len(before)
	} else if len(after) < half {
		beforeMax = budget - len(after)
	}
	return tailText(before, beforeMax), headText(after, afterMax)
}

func joinOverlapping(a, b string) string {
	if a == "" || b == "" {
		return a + b
	}
	return a + "\n" + strings.TrimSpace(b[overlapLen(a, b):])
}

// overlapLen is the length of the longest suffix of a that is a prefix of b,
// limited to what chunk overlap can produce.
func overlapLen(a, b string) int {
	n := min(len(a), len(b), 2*chunkOverlapTokens*int(tokensPerChar))
	for ; n > 0; n-- {
		if strings.HasSuffix(a, b[:n]) {
			return n
		}
	}
	return 0
}

// headText and tailText cut at whitespace so words and runes stay whole.
func headText(s string, limit int) string {
	if len(s) <= limit {
		return s
	}
	cut := strings.LastIndexAny(s[:limit+1], " \n\t")
	if cut <= 0 {
		return ""
	}
	return strings.TrimSpace(s[:cut])
}

func tailText(s string, limit int) string {
	if len(s) <= limit {
		return s
	}
	start := len(s) - limit - 1
	cut := strings.IndexAny(s[start:], " \n\t")
	if cut < 0 {
		return ""
	}
	return strings.TrimSpace(s[start+cut:])
}

// sortByScore is a tiny insertion sort — candidate sets are small (<40).
func sortByScore(list []domainai.RetrievedChunk) {
	for i := 1; i < len(list); i++ {
		for j := i; j > 0 && list[j].Score > list[j-1].Score; j-- {
			list[j], list[j-1] = list[j-1], list[j]
		}
	}
}
