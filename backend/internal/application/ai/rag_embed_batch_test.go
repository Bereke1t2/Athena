package ai

import (
	"context"
	"errors"
	"fmt"
	"io"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	domainai "athena/backend/internal/domain/ai"
	"athena/backend/internal/domain/research"
)

type batchEmbedder struct {
	calls      []int
	failFirst  int
	failAlways bool
	shortBy    int
	attempts   int
}

func (b *batchEmbedder) Embed(_ context.Context, texts []string) ([][]float32, error) {
	b.attempts++
	if b.failAlways || b.attempts <= b.failFirst {
		return nil, errors.New("boom")
	}
	b.calls = append(b.calls, len(texts))
	out := make([][]float32, len(texts)-b.shortBy)
	for i := range out {
		var n int
		fmt.Sscanf(texts[i], "t%d", &n)
		out[i] = []float32{float32(n)}
	}
	return out, nil
}
func (b *batchEmbedder) Model() string   { return "m" }
func (b *batchEmbedder) Dimensions() int { return 1 }

func newBatchRAG(e *batchEmbedder, size int) (*RAGService, *[]time.Duration) {
	var sleeps []time.Duration
	r := NewRAGService(nil, nil, nil, e, nil, nil)
	r.EmbedBatchSize = size
	r.sleep = func(_ context.Context, d time.Duration) error { sleeps = append(sleeps, d); return nil }
	return r, &sleeps
}

func numbered(n int) []string {
	t := make([]string, n)
	for i := range t {
		t[i] = fmt.Sprintf("t%d", i)
	}
	return t
}

func TestEmbedBatched_SplitsAndKeepsOrder(t *testing.T) {
	e := &batchEmbedder{}
	r, _ := newBatchRAG(e, 100)
	vecs, err := r.embedBatched(context.Background(), numbered(250))
	require.NoError(t, err)
	assert.Equal(t, []int{100, 100, 50}, e.calls)
	require.Len(t, vecs, 250)
	for i, v := range vecs {
		assert.Equal(t, float32(i), v[0])
	}
}

func TestEmbedBatched_DefaultSize(t *testing.T) {
	e := &batchEmbedder{}
	r, _ := newBatchRAG(e, 0)
	_, err := r.embedBatched(context.Background(), numbered(130))
	require.NoError(t, err)
	assert.Equal(t, []int{64, 64, 2}, e.calls)
}

func TestEmbedBatched_RetriesThenSucceeds(t *testing.T) {
	e := &batchEmbedder{failFirst: 2}
	r, sleeps := newBatchRAG(e, 100)
	vecs, err := r.embedBatched(context.Background(), numbered(10))
	require.NoError(t, err)
	assert.Len(t, vecs, 10)
	assert.Equal(t, []time.Duration{500 * time.Millisecond, time.Second}, *sleeps)
}

func TestEmbedBatched_AlwaysFails(t *testing.T) {
	e := &batchEmbedder{failAlways: true}
	r, _ := newBatchRAG(e, 100)
	_, err := r.embedBatched(context.Background(), numbered(10))
	require.Error(t, err)
	assert.Equal(t, 4, e.attempts)
}

func TestEmbedBatched_CountMismatch(t *testing.T) {
	e := &batchEmbedder{shortBy: 1}
	r, _ := newBatchRAG(e, 100)
	_, err := r.embedBatched(context.Background(), numbered(10))
	require.Error(t, err)
}

func TestEmbedBatched_ContextCancelledDuringBackoff(t *testing.T) {
	e := &batchEmbedder{failAlways: true}
	r := NewRAGService(nil, nil, nil, e, nil, nil)
	r.sleep = func(ctx context.Context, _ time.Duration) error { return context.Canceled }
	_, err := r.embedBatched(context.Background(), numbered(3))
	assert.ErrorIs(t, err, context.Canceled)
}

type countingWriter struct{ called bool }

func (c *countingWriter) ReplaceChunks(context.Context, uuid.UUID, []domainai.Chunk, [][]float32, string) error {
	c.called = true
	return nil
}

type plainFetcher struct{}

func (plainFetcher) Fetch(context.Context, string) (io.ReadCloser, error) {
	return io.NopCloser(strings.NewReader(strings.Repeat("Findings and methods are described here in detail. ", 50))), nil
}

func TestIngestPaper_EmbedFailureSkipsReplaceChunks(t *testing.T) {
	id := uuid.New()
	papers := &fakePapers{detail: research.PaperDetail{
		Summary:   research.PaperSummary{ID: id, Title: "T"},
		BestOAURL: "https://example.com/p.pdf",
	}}
	w := &countingWriter{}
	e := &batchEmbedder{failAlways: true}
	r, _ := newBatchRAG(e, 100)
	r.Papers, r.Chunks, r.Extractor, r.Fetcher = papers, w, stubExtractor{}, plainFetcher{}
	_, err := r.IngestPaper(context.Background(), id)
	require.Error(t, err)
	assert.False(t, w.called)
}
