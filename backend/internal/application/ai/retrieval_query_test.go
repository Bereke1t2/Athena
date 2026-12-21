package ai

import (
	"context"
	"testing"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	domainai "athena/backend/internal/domain/ai"
)

type plainEmbedder struct{ embedCalls int }

func (p *plainEmbedder) Embed(_ context.Context, texts []string) ([][]float32, error) {
	p.embedCalls++
	return [][]float32{{1}}, nil
}
func (p *plainEmbedder) Model() string { return "m" }

type queryEmbedder struct {
	plainEmbedder
	queryCalls int
}

func (q *queryEmbedder) EmbedQuery(_ context.Context, _ string) ([]float32, error) {
	q.queryCalls++
	return []float32{2}, nil
}

type stubSearcher struct{ vec []float32 }

func (s *stubSearcher) SearchByVector(_ context.Context, _ uuid.UUID, v []float32, _ string, _ int) ([]domainai.RetrievedChunk, error) {
	s.vec = v
	return nil, nil
}
func (s *stubSearcher) SearchKeyword(context.Context, uuid.UUID, string, int) ([]domainai.RetrievedChunk, error) {
	return nil, nil
}
func (s *stubSearcher) ListLeadingChunks(context.Context, uuid.UUID, int) ([]domainai.RetrievedChunk, error) {
	return nil, nil
}

func TestRetrieveUsesEmbedQueryWhenAvailable(t *testing.T) {
	emb := &queryEmbedder{}
	sr := &stubSearcher{}
	_, err := NewRetrievalService(emb, sr).Retrieve(context.Background(), domainai.ChunkQuery{PaperID: uuid.New(), Question: "why?"})
	require.NoError(t, err)
	assert.Equal(t, 1, emb.queryCalls)
	assert.Equal(t, 0, emb.embedCalls)
	assert.Equal(t, []float32{2}, sr.vec)
}

func TestRetrieveFallsBackToEmbed(t *testing.T) {
	emb := &plainEmbedder{}
	sr := &stubSearcher{}
	_, err := NewRetrievalService(emb, sr).Retrieve(context.Background(), domainai.ChunkQuery{PaperID: uuid.New(), Question: "why?"})
	require.NoError(t, err)
	assert.Equal(t, 1, emb.embedCalls)
	assert.Equal(t, []float32{1}, sr.vec)
}
