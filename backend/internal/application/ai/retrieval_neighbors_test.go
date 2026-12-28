package ai

import (
	"context"
	"errors"
	"strings"
	"testing"

	"github.com/google/uuid"

	domainai "athena/backend/internal/domain/ai"
)

type plainSearcher struct{ list []domainai.RetrievedChunk }

func (p *plainSearcher) SearchByVector(context.Context, uuid.UUID, []float32, string, int) ([]domainai.RetrievedChunk, error) {
	return nil, nil
}
func (p *plainSearcher) SearchKeyword(context.Context, uuid.UUID, string, int) ([]domainai.RetrievedChunk, error) {
	return p.list, nil
}
func (p *plainSearcher) ListLeadingChunks(context.Context, uuid.UUID, int) ([]domainai.RetrievedChunk, error) {
	return nil, nil
}

type neighborSearcher struct {
	plainSearcher
	bySeq map[int]string
	err   error
	asked []int
}

func (n *neighborSearcher) ListChunksBySeq(_ context.Context, paper uuid.UUID, seqs []int) ([]domainai.RetrievedChunk, error) {
	if n.err != nil {
		return nil, n.err
	}
	n.asked = append(n.asked, seqs...)
	var out []domainai.RetrievedChunk
	for _, q := range seqs {
		if t, ok := n.bySeq[q]; ok {
			out = append(out, mk(paper, q, 1, t))
		}
	}
	return out, nil
}

func TestNeighborExpansionMergesAndSkipsSelected(t *testing.T) {
	p := uuid.New()
	c1 := mk(p, 3, 0.9, "middle three")
	c2 := mk(p, 4, 0.8, "middle four unrelated oceans")
	ns := &neighborSearcher{plainSearcher: plainSearcher{list: []domainai.RetrievedChunk{c1, c2}},
		bySeq: map[int]string{2: "prev two", 3: "x", 4: "x", 5: "next five"}}
	svc := NewRetrievalService(nil, ns)
	svc.MMRLambda = 1
	got, err := svc.Retrieve(context.Background(), domainai.ChunkQuery{PaperID: p, Question: "q", TopK: 2})
	if err != nil {
		t.Fatal(err)
	}
	if got[0].ContextText() != "prev two\nmiddle three" || got[0].ID != c1.ID {
		t.Fatalf("c1: %q", got[0].ContextText())
	}
	if got[1].ContextText() != "middle four unrelated oceans\nnext five" {
		t.Fatalf("c2: %q", got[1].ContextText())
	}
	for _, q := range ns.asked {
		if q == 3 || q == 4 {
			t.Fatalf("fetched already-selected seq %d", q)
		}
	}
}

func TestNeighborExpansionCap(t *testing.T) {
	p := uuid.New()
	c := mk(p, 1, 1, "core")
	big := strings.Repeat("word ", 3000)
	ns := &neighborSearcher{plainSearcher: plainSearcher{list: []domainai.RetrievedChunk{c}},
		bySeq: map[int]string{0: big, 2: "tail"}}
	svc := NewRetrievalService(nil, ns)
	got, _ := svc.Retrieve(context.Background(), domainai.ChunkQuery{PaperID: p, Question: "q", TopK: 1})
	text := got[0].ContextText()
	if approxTokens(text) > maxExpandedTokens+1 {
		t.Fatalf("over cap: %d", approxTokens(text))
	}
	if got[0].Content != "core" || !strings.HasSuffix(text, "word\ncore\ntail") {
		t.Fatalf("got %q", text[len(text)-40:])
	}
}

func TestNeighborExpansionNeverTrimsTheMatch(t *testing.T) {
	p := uuid.New()
	match := strings.TrimSpace(strings.Repeat("match ", 530))
	c := mk(p, 1, 1, match)
	ns := &neighborSearcher{plainSearcher: plainSearcher{list: []domainai.RetrievedChunk{c}},
		bySeq: map[int]string{0: strings.Repeat("prev ", 640), 2: strings.Repeat("next ", 640)}}
	got, err := NewRetrievalService(nil, ns).Retrieve(context.Background(), domainai.ChunkQuery{PaperID: p, Question: "q", TopK: 1})
	if err != nil {
		t.Fatal(err)
	}
	text := got[0].ContextText()
	if !strings.Contains(text, match) || got[0].Before == "" || got[0].After == "" {
		t.Fatalf("match or neighbors lost: before=%d after=%d", len(got[0].Before), len(got[0].After))
	}
	if approxTokens(text) > maxExpandedTokens+1 {
		t.Fatalf("over cap: %d", approxTokens(text))
	}
}

func TestNeighborContextDropsChunkOverlap(t *testing.T) {
	before, after := neighborContext("shared one. body. shared two.", func(d int) string {
		if d < 0 {
			return "earlier. shared one."
		}
		return "shared two. later."
	}, 1)
	if before != "earlier." || after != "later." {
		t.Fatalf("before=%q after=%q", before, after)
	}
}

func TestNeighborExpansionFetchErrorReturnsUnexpanded(t *testing.T) {
	p := uuid.New()
	c := mk(p, 1, 1, "core")
	ns := &neighborSearcher{plainSearcher: plainSearcher{list: []domainai.RetrievedChunk{c}}, err: errors.New("boom")}
	got, err := NewRetrievalService(nil, ns).Retrieve(context.Background(), domainai.ChunkQuery{PaperID: p, Question: "q", TopK: 1})
	if err != nil || len(got) != 1 || got[0].Content != "core" {
		t.Fatalf("got %+v err %v", got, err)
	}
}

func TestNeighborExpansionSkippedWithoutInterface(t *testing.T) {
	p := uuid.New()
	ps := &plainSearcher{list: []domainai.RetrievedChunk{mk(p, 1, 1, "core")}}
	got, err := NewRetrievalService(nil, ps).Retrieve(context.Background(), domainai.ChunkQuery{PaperID: p, Question: "q", TopK: 1})
	if err != nil || got[0].Content != "core" {
		t.Fatalf("got %+v err %v", got, err)
	}
}
