package ai

import (
	"context"
	"strings"
	"testing"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"athena/backend/internal/domain/research"
)

func para(word string, n int) string {
	return strings.Repeat(word+" ", n)
}

func joinedContent(ds []ChunkDraft) string {
	var parts []string
	for _, d := range ds {
		parts = append(parts, d.Content)
	}
	return strings.Join(parts, "\n")
}

func TestChunkText_DropsReferenceHeadingStyles(t *testing.T) {
	for _, h := range []string{"References", "REFERENCES", "7. References", "VII REFERENCES", "Bibliography", "Works Cited", "Literature Cited"} {
		t.Run(h, func(t *testing.T) {
			doc := "1. Introduction\n" + para("introword", 60) + "\n\n" + h + "\n" + para("citedjunk", 60)
			out := joinedContent(ChunkText(CleanText(doc)))
			assert.Contains(t, out, "introword")
			assert.NotContains(t, out, "citedjunk")
		})
	}
}

func TestChunkText_DropsAcknowledgementsKeepsFollowing(t *testing.T) {
	doc := "1. Introduction\n" + para("introword", 60) +
		"\n\nAcknowledgments\n" + para("thanksword", 60) +
		"\n\n2. Conclusion\n" + para("conclword", 60)
	ds := ChunkText(CleanText(doc))
	out := joinedContent(ds)
	assert.NotContains(t, out, "thanksword")
	assert.Contains(t, out, "introword")
	assert.Contains(t, out, "conclword")
}

func TestChunkText_DropsAfterReferencesButKeepsAppendix(t *testing.T) {
	doc := "1. Introduction\n" + para("introword", 60) +
		"\n\nREFERENCES\n" + para("citedjunk", 60) +
		"\n\nAuthor Biographies\n" + para("biojunk", 60) +
		"\n\nAppendix A\n" + para("appxword", 60)
	ds := ChunkText(CleanText(doc))
	out := joinedContent(ds)
	assert.Contains(t, out, "introword")
	assert.Contains(t, out, "appxword")
	assert.NotContains(t, out, "citedjunk")
	assert.NotContains(t, out, "biojunk")
	for i, d := range ds {
		assert.Equal(t, i, d.Seq)
	}
}

func TestChunkText_AllReferencesKeepsOutput(t *testing.T) {
	doc := "References\n" + para("citedjunk", 60)
	ds := ChunkText(CleanText(doc))
	require.NotEmpty(t, ds)
	assert.Contains(t, joinedContent(ds), "citedjunk")
}

func TestEmbeddingText(t *testing.T) {
	assert.Equal(t, "Title: T\nSection: S\n\nbody", embeddingText("T", "S", "body"))
	assert.Equal(t, "Title: T\n\nbody", embeddingText("T", "", "body"))
}

type recordingEmbedder struct{ texts []string }

func (r *recordingEmbedder) Embed(_ context.Context, texts []string) ([][]float32, error) {
	r.texts = append(r.texts, texts...)
	out := make([][]float32, len(texts))
	for i := range out {
		out[i] = []float32{1}
	}
	return out, nil
}
func (r *recordingEmbedder) Model() string { return "rec" }

func TestIngestPaper_EmbedsWithHeaderStoresRaw(t *testing.T) {
	paperID := uuid.New()
	detail := research.PaperDetail{
		Summary:   research.PaperSummary{ID: paperID, Title: "My Paper", IsOpenAccess: true},
		BestOAURL: "https://publisher.com/articles/9.pdf",
	}
	body := "1. Introduction\n" + para("introword", 60)
	fetcher := &fakeFetcherWithPDF{htmlContent: body, pdfContent: body}
	writer := &memoryChunkWriter{}
	emb := &recordingEmbedder{}
	rag := NewRAGService(&fakePapers{detail: detail}, writer, stubExtractor{}, emb, fetcher, nil)

	n, err := rag.IngestPaper(context.Background(), paperID)
	require.NoError(t, err)
	require.Greater(t, n, 0)
	require.Len(t, emb.texts, len(writer.chunks))
	for i, c := range writer.chunks {
		assert.False(t, strings.HasPrefix(c.Content, "Title:"))
		assert.Equal(t, embeddingText("My Paper", c.SectionPath, c.Content), emb.texts[i])
		assert.True(t, strings.HasPrefix(emb.texts[i], "Title: My Paper\n"))
	}
}
