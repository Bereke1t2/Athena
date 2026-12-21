package ai

import (
	"testing"

	"github.com/google/uuid"

	domainai "athena/backend/internal/domain/ai"
)

func mk(paper uuid.UUID, seq int, score float64, content string) domainai.RetrievedChunk {
	return domainai.RetrievedChunk{
		Chunk: domainai.Chunk{ID: uuid.New(), PaperID: paper, Seq: seq, Content: content},
		Score: score,
	}
}

func TestSelectMMRPrefersDiverseOverNearDuplicate(t *testing.T) {
	p := uuid.New()
	a := mk(p, 1, 0.9, "transformer attention heads scale quadratically with sequence length")
	dup := mk(p, 2, 0.85, "transformer attention heads scale quadratically with sequence length today")
	other := mk(p, 9, 0.5, "training dataset consisted of curated web documents and books")
	got := selectMMR([]domainai.RetrievedChunk{a, dup, other}, 2, 0.7)
	if len(got) != 2 || got[0].ID != a.ID || got[1].ID != other.ID {
		t.Fatalf("expected diverse pick, got %+v", got)
	}
}

func TestSelectMMRLambdaOneKeepsScoreOrder(t *testing.T) {
	p := uuid.New()
	a := mk(p, 1, 0.9, "same words here again")
	b := mk(p, 2, 0.8, "same words here again")
	c := mk(p, 3, 0.1, "entirely different material about oceans")
	got := selectMMR([]domainai.RetrievedChunk{a, b, c}, 2, 1)
	if got[0].ID != a.ID || got[1].ID != b.ID {
		t.Fatalf("score order not kept: %+v", got)
	}
}

func TestSelectMMRKLargerThanCandidates(t *testing.T) {
	p := uuid.New()
	got := selectMMR([]domainai.RetrievedChunk{mk(p, 1, 1, "alpha beta gamma"), mk(p, 5, 0.5, "delta epsilon zeta")}, 10, 0.7)
	if len(got) != 2 {
		t.Fatalf("len=%d", len(got))
	}
	if selectMMR(nil, 3, 0.7) != nil {
		t.Fatal("expected nil")
	}
}
