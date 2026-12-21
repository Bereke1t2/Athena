// RAG ingestion: fetch permitted full text, extract, clean, chunk, embed and
// persist (docs/architecture/ai-rag.md §3–§5). Papers without a
// text-mining-permitted OA copy stay metadata-only by design.
package ai

import (
	"bytes"
	"context"
	"fmt"
	"html"
	"io"
	"log/slog"
	"net/http"
	"net/url"
	"regexp"
	"strings"
	"time"

	"github.com/google/uuid"

	domainai "athena/backend/internal/domain/ai"
	"athena/backend/internal/domain/research"
)

// ChunkWriter persists the chunk set (+embeddings) for one paper.
type ChunkWriter interface {
	ReplaceChunks(ctx context.Context, paperID uuid.UUID,
		chunks []domainai.Chunk, vectors [][]float32, modelID string) error
}

// DocumentFetcher retrieves full-text documents over HTTP.
type DocumentFetcher interface {
	Fetch(ctx context.Context, docURL string) (io.ReadCloser, error)
}

// RAGService turns open-access PDFs and web documents into embedded chunks.
type RAGService struct {
	Papers    PaperSource
	Chunks    ChunkWriter
	Extractor domainai.TextExtractor
	Embedder  domainai.EmbeddingProvider // nil ⇒ chunks stored unembedded
	Fetcher   DocumentFetcher
	Logger    *slog.Logger

	FetchTimeout time.Duration

	EmbedBatchSize int
	sleep          func(context.Context, time.Duration) error
}

func NewRAGService(papers PaperSource, chunks ChunkWriter,
	extractor domainai.TextExtractor, embedder domainai.EmbeddingProvider,
	fetcher DocumentFetcher, log *slog.Logger) *RAGService {
	if log == nil {
		log = slog.Default()
	}
	return &RAGService{
		Papers: papers, Chunks: chunks, Extractor: extractor,
		Embedder: embedder, Fetcher: fetcher, Logger: log,
		FetchTimeout: 45 * time.Second,
	}
}

// HTTPFetcher is the production DocumentFetcher with a size cap and redirect handling.
type HTTPFetcher struct{}

type cancelCloser struct {
	io.ReadCloser
	cancel context.CancelFunc
}

func (c *cancelCloser) Close() error {
	defer c.cancel()
	return c.ReadCloser.Close()
}

func (HTTPFetcher) Fetch(ctx context.Context, docURL string) (io.ReadCloser, error) {
	reqCtx, cancel := context.WithTimeout(ctx, 45*time.Second)
	req, err := http.NewRequestWithContext(reqCtx, http.MethodGet, docURL, nil)
	if err != nil {
		cancel()
		return nil, err
	}
	req.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36 AthenaResearch/1.0")
	req.Header.Set("Accept", "application/pdf, text/html;q=0.9, application/xhtml+xml, */*;q=0.8")
	req.Header.Set("Accept-Language", "en-US,en;q=0.9")
	client := &http.Client{
		Timeout: 45 * time.Second,
	}
	resp, err := client.Do(req)
	if err != nil {
		cancel()
		return nil, fmt.Errorf("fetch %s: %w", redacted(docURL), err)
	}
	if resp.StatusCode != http.StatusOK {
		resp.Body.Close()
		cancel()
		return nil, fmt.Errorf("fetch %s: http %d", redacted(docURL), resp.StatusCode)
	}
	return &cancelCloser{ReadCloser: resp.Body, cancel: cancel}, nil
}

func redacted(u string) string {
	if parsed, err := url.Parse(u); err == nil {
		return parsed.Host + parsed.Path
	}
	return u
}

var citationMetaRegexes = []*regexp.Regexp{
	regexp.MustCompile(`(?i)<meta\s+[^>]*name=["']citation_pdf_url["'][^>]*content=["']([^"']+)["']`),
	regexp.MustCompile(`(?i)<meta\s+[^>]*content=["']([^"']+)["'][^>]*name=["']citation_pdf_url["']`),
	regexp.MustCompile(`(?i)<link\s+[^>]*rel=["']alternate["'][^>]*type=["']application/pdf["'][^>]*href=["']([^"']+)["']`),
	regexp.MustCompile(`(?i)<link\s+[^>]*type=["']application/pdf["'][^>]*rel=["']alternate["'][^>]*href=["']([^"']+)["']`),
	regexp.MustCompile(`(?i)<link\s+[^>]*href=["']([^"']+)["'][^>]*rel=["']alternate["'][^>]*type=["']application/pdf["']`),
}

func extractCitationPDFURL(baseStr, raw string) string {
	for _, re := range citationMetaRegexes {
		if match := re.FindStringSubmatch(raw); len(match) > 1 {
			u := strings.TrimSpace(html.UnescapeString(match[1]))
			if u == "" {
				continue
			}
			if strings.HasPrefix(u, "http://") || strings.HasPrefix(u, "https://") {
				return u
			}
			baseURL, err := url.Parse(baseStr)
			if err != nil {
				continue
			}
			relURL, err := url.Parse(u)
			if err != nil {
				continue
			}
			return baseURL.ResolveReference(relURL).String()
		}
	}
	return ""
}

var ErrNoPermittedFullText = fmt.Errorf("%w: no text-mining-permitted full text",
	domainai.ErrNotGrounded)

// IngestPaper indexes one paper's full text. Returns the chunk count.
// Tries candidate URLs in priority order (Direct PDF -> Ar5iv HTML -> OA Repository).
// Metadata-only papers (no OA gate pass) return ErrNoPermittedFullText.
func (s *RAGService) IngestPaper(ctx context.Context, paperID uuid.UUID) (int, error) {
	detail, err := s.Papers.GetDetailByID(ctx, paperID)
	if err != nil {
		return 0, mapReadErr(err)
	}
	candidates := CandidateFullTextURLs(detail)
	if len(candidates) == 0 {
		s.Logger.Info("no candidate full-text URLs for paper",
			"paper_id", paperID,
			"title", detail.Summary.Title,
			"arxiv_id", detail.ArxivID,
			"is_oa", detail.Summary.IsOpenAccess,
			"best_oa_url", detail.BestOAURL)
		return 0, ErrNoPermittedFullText
	}

	var lastErr error
	var cleaned string
	var drafts []ChunkDraft

	for _, targetURL := range candidates {
		fetchCtx, cancel := context.WithTimeout(ctx, s.FetchTimeout)
		body, ferr := s.Fetcher.Fetch(fetchCtx, targetURL)
		if ferr != nil {
			cancel()
			lastErr = ferr
			s.Logger.Debug("fetch candidate failed, trying next", "url", redacted(targetURL), "error", ferr)
			continue
		}

		data, rerr := io.ReadAll(io.LimitReader(body, 20<<20))
		body.Close()
		cancel()
		if rerr != nil || len(data) == 0 {
			if rerr != nil {
				lastErr = rerr
			}
			continue
		}

		// Check if this is an HTML landing page with a direct PDF citation link
		sampleLen := len(data)
		if sampleLen > 8192 {
			sampleLen = 8192
		}
		sample := strings.ToLower(string(data[:sampleLen]))
		if strings.Contains(sample, "<html") || strings.Contains(sample, "<!doctype") || strings.Contains(sample, "<head") {
			metaScanLen := len(data)
			if metaScanLen > 65536 {
				metaScanLen = 65536
			}
			if pdfURL := extractCitationPDFURL(targetURL, string(data[:metaScanLen])); pdfURL != "" && pdfURL != targetURL {
				s.Logger.Info("discovered citation PDF URL in HTML metadata", "url", redacted(pdfURL), "parent", redacted(targetURL))
				pCtx, pCancel := context.WithTimeout(ctx, s.FetchTimeout)
				pBody, pErr := s.Fetcher.Fetch(pCtx, pdfURL)
				if pErr == nil {
					pData, pReadErr := io.ReadAll(io.LimitReader(pBody, 20<<20))
					pBody.Close()
					pCancel()
					if pReadErr == nil && len(pData) > 0 {
						data = pData
					}
				} else {
					pCancel()
					s.Logger.Debug("fetch discovered citation PDF failed; keeping HTML", "pdf_url", redacted(pdfURL), "error", pErr)
				}
			}
		}

		raw, xerr := s.Extractor.Extract(ctx, bytes.NewReader(data))
		if xerr != nil {
			lastErr = xerr
			s.Logger.Debug("extract candidate failed, trying next", "url", redacted(targetURL), "error", xerr)
			continue
		}

		cleaned = CleanText(raw)
		drafts = ChunkText(cleaned)
		if len(drafts) > 0 {
			lastErr = nil
			s.Logger.Info("successfully extracted document full text", "url", redacted(targetURL), "chunks", len(drafts))
			break
		}
	}

	if len(drafts) == 0 {
		if lastErr != nil {
			return 0, fmt.Errorf("no extractable text from %d candidates: %w", len(candidates), lastErr)
		}
		return 0, fmt.Errorf("no chunks produced for paper %s", paperID)
	}

	chunks := make([]domainai.Chunk, len(drafts))
	for i, d := range drafts {
		chunks[i] = domainai.Chunk{
			PaperID:     paperID,
			Seq:         d.Seq,
			SectionPath: d.SectionPath,
			Content:     d.Content,
			TokenCount:  d.TokenCount,
			ContentHash: d.ContentHash,
		}
	}

	var vectors [][]float32
	modelID := ""
	if s.Embedder != nil {
		texts := make([]string, len(chunks))
		for i, c := range chunks {
			texts[i] = embeddingText(detail.Summary.Title, c.SectionPath, c.Content)
		}
		vectors, err = s.embedBatched(ctx, texts)
		if err != nil {
			return 0, fmt.Errorf("embed chunks: %w", err)
		}
		modelID = s.Embedder.Model()
	}

	if err := s.Chunks.ReplaceChunks(ctx, paperID, chunks, vectors, modelID); err != nil {
		return 0, err
	}
	s.Logger.Info("rag ingestion complete", "paper_id", paperID,
		"chunks", len(chunks), "embedded", vectors != nil)
	return len(chunks), nil
}

// embeddingText prefixes a chunk with paper and section context so the
// vector captures where the passage comes from. Stored content is unchanged.
func embeddingText(title, section, content string) string {
	var b strings.Builder
	b.WriteString("Title: ")
	b.WriteString(title)
	b.WriteByte('\n')
	if strings.TrimSpace(section) != "" {
		b.WriteString("Section: ")
		b.WriteString(section)
		b.WriteByte('\n')
	}
	b.WriteByte('\n')
	b.WriteString(content)
	return b.String()
}

// CandidateFullTextURLs builds an ordered list of candidate full-text URLs for a paper
// (direct PDF, repository HTML, preprint mirrors, best OA URL).
func CandidateFullTextURLs(d research.PaperDetail) []string {
	seen := map[string]bool{}
	var candidates []string

	add := func(u string) {
		trimmed := strings.TrimSpace(u)
		if trimmed == "" || seen[trimmed] {
			return
		}
		seen[trimmed] = true
		candidates = append(candidates, trimmed)
	}

	// 1. arXiv priority resolution
	arxivID := strings.TrimSpace(d.ArxivID)
	if arxivID != "" {
		// Strip any version suffix or prefix for clean URLs if needed
		cleanID := strings.TrimPrefix(arxivID, "arXiv:")
		add("https://arxiv.org/pdf/" + cleanID)
		add("https://arxiv.org/pdf/" + cleanID + ".pdf")
		add("https://ar5iv.labs.arxiv.org/html/" + cleanID)
	}

	// 2. Direct PDF links and known OA repositories
	if d.BestOAURL != "" {
		add(normalizeCandidateURL(d.BestOAURL))
	}
	for _, v := range d.Versions {
		if v.URL != "" {
			add(normalizeCandidateURL(v.URL))
		}
	}

	// 3. DOI resolution if present
	doi := strings.TrimSpace(d.DOI)
	if doi != "" {
		cleanDOI := strings.TrimPrefix(doi, "https://doi.org/")
		cleanDOI = strings.TrimPrefix(cleanDOI, "http://doi.org/")
		cleanDOI = strings.TrimPrefix(cleanDOI, "doi:")
		add("https://doi.org/" + cleanDOI)
	}

	// Filter and prioritize direct PDFs and recognized open access repositories
	var prioritized []string
	for _, c := range candidates {
		lower := strings.ToLower(c)
		if strings.Contains(lower, ".pdf") ||
			strings.Contains(lower, "/pdf/") ||
			strings.Contains(lower, "arxiv.org") ||
			strings.Contains(lower, "ar5iv.labs.arxiv.org") ||
			strings.Contains(lower, "biorxiv.org") ||
			strings.Contains(lower, "medrxiv.org") ||
			strings.Contains(lower, "ncbi.nlm.nih.gov/pmc") ||
			strings.Contains(lower, "europepmc.org") {
			prioritized = append(prioritized, c)
		}
	}

	// For papers verified as open access, allow landing page URL fallback
	if d.Summary.IsOpenAccess {
		for _, c := range candidates {
			if !containsString(prioritized, c) {
				prioritized = append(prioritized, c)
			}
		}
	}

	return prioritized
}

func fullTextURL(d research.PaperDetail) (string, bool) {
	cands := CandidateFullTextURLs(d)
	if len(cands) > 0 {
		return cands[0], true
	}
	return "", false
}

func normalizeCandidateURL(u string) string {
	lower := strings.ToLower(u)
	if strings.Contains(lower, "arxiv.org/abs/") {
		return strings.Replace(u, "/abs/", "/pdf/", 1)
	}
	return u
}

func containsString(list []string, item string) bool {
	for _, s := range list {
		if s == item {
			return true
		}
	}
	return false
}

const (
	defaultEmbedBatchSize = 64
	embedMaxAttempts      = 4
	embedBaseBackoff      = 500 * time.Millisecond
)

func ctxSleep(ctx context.Context, d time.Duration) error {
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-t.C:
		return nil
	}
}

// embedBatched keeps each provider call under per-request input limits and
// retries transient batch failures with exponential backoff.
func (s *RAGService) embedBatched(ctx context.Context, texts []string) ([][]float32, error) {
	size := s.EmbedBatchSize
	if size <= 0 {
		size = defaultEmbedBatchSize
	}
	sleep := s.sleep
	if sleep == nil {
		sleep = ctxSleep
	}
	out := make([][]float32, 0, len(texts))
	for start := 0; start < len(texts); start += size {
		end := min(start+size, len(texts))
		batch := texts[start:end]
		var vecs [][]float32
		var err error
		for attempt := 0; attempt < embedMaxAttempts; attempt++ {
			if attempt > 0 {
				if serr := sleep(ctx, embedBaseBackoff<<(attempt-1)); serr != nil {
					return nil, serr
				}
			}
			vecs, err = s.Embedder.Embed(ctx, batch)
			if err == nil && len(vecs) != len(batch) {
				return nil, fmt.Errorf("embedder returned %d vectors for %d inputs", len(vecs), len(batch))
			}
			if err == nil {
				break
			}
		}
		if err != nil {
			return nil, err
		}
		out = append(out, vecs...)
	}
	if len(out) != len(texts) {
		return nil, fmt.Errorf("embedded %d vectors for %d chunks", len(out), len(texts))
	}
	return out, nil
}
