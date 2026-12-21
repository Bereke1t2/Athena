// Package rageval is an offline retrieval evaluation harness. It chunks a
// golden set of documents, indexes them in memory, runs the production
// RetrievalService over a list of questions and scores recall@k and MRR.
package rageval

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"sort"
	"strings"
	"unicode"

	"github.com/google/uuid"

	appai "athena/backend/internal/application/ai"
	domainai "athena/backend/internal/domain/ai"
)

type Document struct {
	ID    string `json:"id"`
	Title string `json:"title"`
	Text  string `json:"text"`
}

type Question struct {
	DocID              string   `json:"doc_id"`
	Question           string   `json:"question"`
	ExpectedSubstrings []string `json:"expected_substrings"`
	Tag                string   `json:"tag,omitempty"`
}

type GoldenSet struct {
	Documents []Document `json:"documents"`
	Questions []Question `json:"questions"`
}

func LoadGolden(path string) (GoldenSet, error) {
	var g GoldenSet
	raw, err := os.ReadFile(path)
	if err != nil {
		return g, err
	}
	if err := json.Unmarshal(raw, &g); err != nil {
		return g, fmt.Errorf("decode golden set: %w", err)
	}
	return g, nil
}

// MemoryIndex is an in-memory ChunkSearcher: BM25 for the keyword leg and
// cosine similarity for the vector leg.
type MemoryIndex struct {
	chunks  map[uuid.UUID][]indexed
	vectors bool
}

type indexed struct {
	chunk  domainai.Chunk
	terms  map[string]int
	length int
	vec    []float32
}

func NewMemoryIndex() *MemoryIndex {
	return &MemoryIndex{chunks: map[uuid.UUID][]indexed{}}
}

func (m *MemoryIndex) Add(paperID uuid.UUID, drafts []appai.ChunkDraft, vecs [][]float32) {
	for i, d := range drafts {
		toks := tokenize(d.Content)
		tf := map[string]int{}
		for _, t := range toks {
			tf[t]++
		}
		ch := indexed{
			chunk: domainai.Chunk{
				ID: uuid.New(), PaperID: paperID, Seq: d.Seq, SectionPath: d.SectionPath,
				Content: d.Content, TokenCount: d.TokenCount, ContentHash: d.ContentHash,
			},
			terms:  tf,
			length: len(toks),
		}
		if i < len(vecs) {
			ch.vec = vecs[i]
			m.vectors = true
		}
		m.chunks[paperID] = append(m.chunks[paperID], ch)
	}
}

func (m *MemoryIndex) SearchByVector(_ context.Context, paperID uuid.UUID, vec []float32, _ string, k int) ([]domainai.RetrievedChunk, error) {
	var out []domainai.RetrievedChunk
	for _, c := range m.chunks[paperID] {
		if len(c.vec) != len(vec) {
			continue
		}
		out = append(out, domainai.RetrievedChunk{Chunk: c.chunk, Score: cosine(vec, c.vec)})
	}
	return topK(out, k), nil
}

func (m *MemoryIndex) SearchKeyword(_ context.Context, paperID uuid.UUID, query string, k int) ([]domainai.RetrievedChunk, error) {
	docs := m.chunks[paperID]
	if len(docs) == 0 {
		return nil, nil
	}
	const k1, b = 1.2, 0.75
	df := map[string]int{}
	var total int
	for _, c := range docs {
		total += c.length
		for t := range c.terms {
			df[t]++
		}
	}
	avg := float64(total) / float64(len(docs))
	n := float64(len(docs))
	qterms := map[string]bool{}
	for _, t := range tokenize(query) {
		if !stopwords[t] {
			qterms[t] = true
		}
	}
	var out []domainai.RetrievedChunk
	for _, c := range docs {
		var score float64
		for t := range qterms {
			f := float64(c.terms[t])
			if f == 0 {
				continue
			}
			idf := logf(1 + (n-float64(df[t])+0.5)/(float64(df[t])+0.5))
			score += idf * f * (k1 + 1) / (f + k1*(1-b+b*float64(c.length)/avg))
		}
		if score > 0 {
			out = append(out, domainai.RetrievedChunk{Chunk: c.chunk, Score: score})
		}
	}
	return topK(out, k), nil
}

func (m *MemoryIndex) ListLeadingChunks(_ context.Context, paperID uuid.UUID, k int) ([]domainai.RetrievedChunk, error) {
	var out []domainai.RetrievedChunk
	for _, c := range m.chunks[paperID] {
		out = append(out, domainai.RetrievedChunk{Chunk: c.chunk})
	}
	sort.Slice(out, func(i, j int) bool { return out[i].Seq < out[j].Seq })
	if len(out) > k {
		out = out[:k]
	}
	return out, nil
}

func topK(list []domainai.RetrievedChunk, k int) []domainai.RetrievedChunk {
	sort.SliceStable(list, func(i, j int) bool {
		if list[i].Score != list[j].Score {
			return list[i].Score > list[j].Score
		}
		return list[i].Seq < list[j].Seq
	})
	if k > 0 && len(list) > k {
		list = list[:k]
	}
	return list
}

func tokenize(s string) []string {
	return strings.FieldsFunc(strings.ToLower(s), func(r rune) bool {
		return !unicode.IsLetter(r) && !unicode.IsDigit(r)
	})
}

var stopwords = map[string]bool{}

func init() {
	for _, w := range strings.Fields("a an and are as at be by did do does for from how in is it of on or that the this to was were what when which who why with") {
		stopwords[w] = true
	}
}

// HashEmbedder is a deterministic bag-of-words hashing embedder, so the
// harness needs no network and no infrastructure imports.
type HashEmbedder struct{ Dim int }

func (e HashEmbedder) Model() string { return fmt.Sprintf("hash-%d", e.dim()) }

func (e HashEmbedder) dim() int {
	if e.Dim <= 0 {
		return 512
	}
	return e.Dim
}

func (e HashEmbedder) Embed(_ context.Context, texts []string) ([][]float32, error) {
	d := e.dim()
	out := make([][]float32, len(texts))
	for i, t := range texts {
		v := make([]float32, d)
		for _, w := range tokenize(t) {
			if stopwords[w] {
				continue
			}
			h := fnv32(w)
			sign := float32(1)
			if h&(1<<31) != 0 {
				sign = -1
			}
			v[int(h%uint32(d))] += sign
		}
		var norm float64
		for _, c := range v {
			norm += float64(c) * float64(c)
		}
		if norm > 0 {
			inv := float32(1 / sqrt(norm))
			for j := range v {
				v[j] *= inv
			}
		}
		out[i] = v
	}
	return out, nil
}

func fnv32(s string) uint32 {
	h := uint32(2166136261)
	for i := 0; i < len(s); i++ {
		h ^= uint32(s[i])
		h *= 16777619
	}
	return h
}

func cosine(a, b []float32) float64 {
	var dot, na, nb float64
	for i := range a {
		dot += float64(a[i]) * float64(b[i])
		na += float64(a[i]) * float64(a[i])
		nb += float64(b[i]) * float64(b[i])
	}
	if na == 0 || nb == 0 {
		return 0
	}
	return dot / (sqrt(na) * sqrt(nb))
}

type QuestionResult struct {
	Question string
	DocID    string
	Tag      string
	Rank     int // 1-based rank of first relevant chunk, 0 if none
}

// TagStats is the recall and MRR for the questions that share a tag.
type TagStats struct {
	Tag       string
	Questions int
	Hits      int
	RecallAtK float64
	MRR       float64
}

type Report struct {
	Mode      string
	K         int
	Questions int
	Hits      int
	RecallAtK float64
	MRR       float64
	Chunks    int
	Results   []QuestionResult
}

type Options struct {
	K        int
	Embedder domainai.EmbeddingProvider // nil => keyword only
}

func Run(ctx context.Context, g GoldenSet, opt Options) (Report, error) {
	k := opt.K
	if k <= 0 {
		k = 8
	}
	idx := NewMemoryIndex()
	ids := map[string]uuid.UUID{}
	rep := Report{K: k, Mode: "keyword"}
	if opt.Embedder != nil {
		rep.Mode = "hybrid"
	}
	for _, d := range g.Documents {
		drafts := appai.ChunkText(appai.CleanText(d.Text))
		var vecs [][]float32
		if opt.Embedder != nil {
			texts := make([]string, len(drafts))
			for i, c := range drafts {
				texts[i] = c.Content
			}
			var err error
			if vecs, err = opt.Embedder.Embed(ctx, texts); err != nil {
				return rep, fmt.Errorf("embed %s: %w", d.ID, err)
			}
		}
		id := uuid.New()
		ids[d.ID] = id
		idx.Add(id, drafts, vecs)
		rep.Chunks += len(drafts)
	}

	svc := appai.NewRetrievalService(opt.Embedder, idx)
	for _, q := range g.Questions {
		pid, ok := ids[q.DocID]
		if !ok {
			return rep, fmt.Errorf("question references unknown doc %q", q.DocID)
		}
		got, err := svc.Retrieve(ctx, domainai.ChunkQuery{PaperID: pid, Question: q.Question, TopK: k})
		if err != nil {
			return rep, fmt.Errorf("retrieve %q: %w", q.Question, err)
		}
		rank := 0
		for i, c := range got {
			if relevant(c.Content, q.ExpectedSubstrings) {
				rank = i + 1
				break
			}
		}
		rep.Questions++
		if rank > 0 {
			rep.Hits++
			rep.MRR += 1 / float64(rank)
		}
		rep.Results = append(rep.Results, QuestionResult{Question: q.Question, DocID: q.DocID, Tag: tagOf(q.Tag), Rank: rank})
	}
	if rep.Questions > 0 {
		rep.RecallAtK = float64(rep.Hits) / float64(rep.Questions)
		rep.MRR /= float64(rep.Questions)
	}
	return rep, nil
}

func tagOf(t string) string {
	if t == "" {
		return "untagged"
	}
	return t
}

// ByTag aggregates recall@k and MRR per question tag, sorted by tag name.
func (r Report) ByTag() []TagStats {
	m := map[string]*TagStats{}
	for _, q := range r.Results {
		st := m[q.Tag]
		if st == nil {
			st = &TagStats{Tag: q.Tag}
			m[q.Tag] = st
		}
		st.Questions++
		if q.Rank > 0 {
			st.Hits++
			st.MRR += 1 / float64(q.Rank)
		}
	}
	out := make([]TagStats, 0, len(m))
	for _, st := range m {
		st.RecallAtK = float64(st.Hits) / float64(st.Questions)
		st.MRR /= float64(st.Questions)
		out = append(out, *st)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].Tag < out[j].Tag })
	return out
}

func relevant(content string, expected []string) bool {
	norm := strings.ToLower(strings.Join(strings.Fields(content), " "))
	for _, e := range expected {
		e = strings.ToLower(strings.Join(strings.Fields(e), " "))
		if e != "" && strings.Contains(norm, e) {
			return true
		}
	}
	return false
}

func (r Report) Table() string {
	var b strings.Builder
	fmt.Fprintf(&b, "mode=%s chunks=%d questions=%d k=%d\n", r.Mode, r.Chunks, r.Questions, r.K)
	fmt.Fprintf(&b, "%-8s %-12s %-14s %s\n", "rank", "tag", "doc", "question")
	for _, q := range r.Results {
		rank := "miss"
		if q.Rank > 0 {
			rank = fmt.Sprint(q.Rank)
		}
		fmt.Fprintf(&b, "%-8s %-12s %-14s %s\n", rank, q.Tag, q.DocID, q.Question)
	}
	for _, st := range r.ByTag() {
		fmt.Fprintf(&b, "  tag=%-11s recall@%d=%.3f (%d/%d)  MRR=%.3f\n", st.Tag, r.K, st.RecallAtK, st.Hits, st.Questions, st.MRR)
	}
	fmt.Fprintf(&b, "overall recall@%d=%.3f (%d/%d)  MRR=%.3f\n", r.K, r.RecallAtK, r.Hits, r.Questions, r.MRR)
	return b.String()
}
