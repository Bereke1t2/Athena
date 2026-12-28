// Package chat implements grounded, streaming paper chat (ADR-0004,
// docs/architecture/ai-rag.md §7): retrieval-assembled context, the grounding
// contract baked into prompts, post-generation citation validation with one
// regeneration attempt, and honest refusal when evidence is insufficient.
package chat

import (
	"context"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/google/uuid"

	appai "athena/backend/internal/application/ai"
	domainai "athena/backend/internal/domain/ai"
	domaincollection "athena/backend/internal/domain/collection"
	"athena/backend/internal/domain/research"
)

// RefusalSentence is the exact string the grounding contract mandates when
// evidence is insufficient.
const RefusalSentence = "The provided material does not contain enough evidence to answer this."

// SessionStore persists chat sessions/messages (implemented by AIStore).
type SessionStore interface {
	CreateSession(ctx context.Context, in domainai.NewSessionInput) (domainai.Session, error)
	GetSession(ctx context.Context, id uuid.UUID) (domainai.Session, error)
	ListMessages(ctx context.Context, sessionID uuid.UUID, limit int) ([]domainai.Message, error)
	AppendMessage(ctx context.Context, m domainai.Message) (domainai.Message, error)
}

// PaperSource loads the paper metadata card for context assembly.
type PaperSource interface {
	GetDetailByID(ctx context.Context, id uuid.UUID) (research.PaperDetail, error)
}

// CollectionSource loads collection metadata and member papers for collection chat.
type CollectionSource interface {
	GetByID(ctx context.Context, id uuid.UUID) (domaincollection.Collection, error)
	ListPapers(ctx context.Context, collectionID uuid.UUID) ([]domaincollection.CollectionPaper, error)
}

var chunkRefRe = regexp.MustCompile(`(?i)\[(?:chunk|source)\s*[:#]?\s*(\d+)\]|\[(\d{1,2})\]`)

// Service orchestrates grounded single-paper and collection conversations.
type Service struct {
	LLM         domainai.LLMProvider // nil ⇒ AI disabled upstream
	Sessions    SessionStore
	Retriever   domainai.ChunkRetriever // nil ⇒ metadata-only grounding
	Papers      PaperSource
	Collections CollectionSource
	Logger      *slog.Logger

	// Indexer optionally builds full-text chunks on first use.
	Indexer appai.Indexer

	HistoryTurns int
	TopK         int

	// RewriteFollowUps turns context-dependent follow-ups into standalone
	// retrieval queries before search.
	RewriteFollowUps bool

	indexTimeout time.Duration
}

func NewService(llm domainai.LLMProvider, sessions SessionStore,
	retriever domainai.ChunkRetriever, papers PaperSource, log *slog.Logger) *Service {
	return &Service{LLM: llm, Sessions: sessions, Retriever: retriever,
		Papers: papers, Logger: log, HistoryTurns: 8, TopK: 8, RewriteFollowUps: true,
		indexTimeout: 60 * time.Second}
}

// WithCollections configures collection access for collection-grounded chat.
func (s *Service) WithCollections(collections CollectionSource) *Service {
	s.Collections = collections
	return s
}

// CreateSession opens a single-paper chat container and starts background indexing
// if full-text chunks have not yet been generated for this paper.
func (s *Service) CreateSession(ctx context.Context, in domainai.NewSessionInput) (domainai.Session, error) {
	session, err := s.Sessions.CreateSession(ctx, in)
	if err != nil {
		return domainai.Session{}, err
	}
	if s.Indexer != nil && in.PaperID != uuid.Nil {
		paperID := in.PaperID
		go func() {
			ictx, cancel := context.WithTimeout(context.Background(), s.indexTimeout)
			defer cancel()
			if _, ierr := s.Indexer.IngestPaper(ictx, paperID); ierr != nil {
				if s.Logger != nil {
					s.Logger.Debug("background chat pre-indexing skipped or failed", "paper_id", paperID, "error", ierr)
				}
			} else if s.Logger != nil {
				s.Logger.Info("background chat pre-indexing completed", "paper_id", paperID)
			}
		}()
	} else if s.Indexer != nil && in.CollectionID != uuid.Nil && s.Collections != nil {
		collID := in.CollectionID
		go func() {
			ictx, cancel := context.WithTimeout(context.Background(), s.indexTimeout*2)
			defer cancel()
			papers, perr := s.Collections.ListPapers(ictx, collID)
			if perr == nil {
				for _, cp := range papers {
					_, _ = s.Indexer.IngestPaper(ictx, cp.PaperID)
				}
			}
		}()
	}
	return session, nil
}

// Messages lists the transcript oldest-first.
func (s *Service) Messages(ctx context.Context, sessionID uuid.UUID) ([]domainai.Message, error) {
	if _, err := s.Sessions.GetSession(ctx, sessionID); err != nil {
		return nil, mapReadErr(err)
	}
	return s.Sessions.ListMessages(ctx, sessionID, 0)
}

// Ask answers one question: stores the user turn, streams grounded deltas to
// onDelta, validates citations (regenerating once on failure), then stores
// and returns the final assistant message.
func (s *Service) Ask(ctx context.Context, sessionID uuid.UUID, question string, onDelta func(string)) (domainai.Message, error) {
	session, err := s.Sessions.GetSession(ctx, sessionID)
	if err != nil {
		return domainai.Message{}, mapReadErr(err)
	}
	question = strings.TrimSpace(question)
	if question == "" {
		return domainai.Message{}, fmt.Errorf("%w: empty question", domainai.ErrInvalidQuery)
	}

	priorHistory := s.historyWindow(ctx, sessionID)
	retrievalQuery := s.searchQuery(ctx, priorHistory, question)

	var detail research.PaperDetail
	var chunks []domainai.RetrievedChunk

	if session.SessionType == "collection" && session.CollectionID != uuid.Nil {
		if s.Collections == nil {
			return domainai.Message{}, fmt.Errorf("collection chat not supported without collection source")
		}
		col, colErr := s.Collections.GetByID(ctx, session.CollectionID)
		if colErr != nil {
			return domainai.Message{}, fmt.Errorf("get collection: %w", colErr)
		}
		colPapers, colPapersErr := s.Collections.ListPapers(ctx, session.CollectionID)
		if colPapersErr != nil {
			return domainai.Message{}, fmt.Errorf("list collection papers: %w", colPapersErr)
		}

		perPaper := make([][]domainai.RetrievedChunk, len(colPapers))
		sem := make(chan struct{}, collectionRetrieveConcurrency)
		var wg sync.WaitGroup
		for i, cp := range colPapers {
			wg.Add(1)
			sem <- struct{}{}
			go func() {
				defer wg.Done()
				defer func() { <-sem }()
				perPaper[i] = s.retrieve(ctx, cp.PaperID, retrievalQuery)
			}()
		}
		wg.Wait()

		var summaryB strings.Builder
		summaryB.WriteString("Collection papers: ")
		for i, cp := range colPapers {
			if i > 0 {
				summaryB.WriteString("; ")
			}
			fmt.Fprintf(&summaryB, "\"%s\" (%d)", cp.Paper.Title, cp.Paper.Year)
			for j := range perPaper[i] {
				perPaper[i][j].Heading = fmt.Sprintf("[%s] %s", cp.Paper.Title, perPaper[i][j].Heading)
			}
		}
		chunks = mergeCollectionChunks(perPaper, s.TopK)
		summaryStr := summaryB.String()
		detail = research.PaperDetail{
			Summary: research.PaperSummary{
				ID:       session.CollectionID,
				Title:    "Collection: " + col.Name,
				Abstract: &summaryStr,
			},
		}
	} else {
		var detailErr error
		detail, detailErr = s.Papers.GetDetailByID(ctx, session.PaperID)
		if detailErr != nil {
			if errors.Is(detailErr, research.ErrNotFound) {
				return domainai.Message{}, domainai.ErrNotFound
			}
			return domainai.Message{}, detailErr
		}
		chunks = s.retrieve(ctx, session.PaperID, retrievalQuery)
	}

	if _, err := s.Sessions.AppendMessage(ctx, domainai.Message{
		SessionID: sessionID, Role: domainai.RoleUser, Content: question,
	}); err != nil {
		s.Logger.Error("Ask append user message failed", "error", err)
		return domainai.Message{}, fmt.Errorf("store user message: %w", err)
	}

	if s.LLM == nil {
		return domainai.Message{}, domainai.ErrNotGrounded // AI disabled
	}

	// Conversational greetings & pleasantries bypass strict chunk citation refusal
	if greetingText, isGreeting := handleGreeting(detail, question); isGreeting {
		if onDelta != nil {
			onDelta(greetingText)
		}
		appai.RecordChatStatus("ok")
		return s.Sessions.AppendMessage(ctx, domainai.Message{
			SessionID:  sessionID,
			Role:       domainai.RoleAssistant,
			Content:    greetingText,
			Citations:  nil,
			ModelID:    s.LLM.Model(),
			TokenUsage: domainai.TokenUsage{TotalTokens: len(greetingText) / 4},
		})
	}

	history := append(append([]domainai.HistoryTurn(nil), priorHistory...),
		domainai.HistoryTurn{Role: domainai.RoleUser, Content: question})
	answer, usage, modelID, err := s.groundedAnswer(ctx, detail, chunks, history, question, onDelta)
	if err != nil {
		s.Logger.Error("chat answer failed", "error", err, "session", sessionID)
		return domainai.Message{}, err
	}

	cited := citedChunkIndices(answer, len(chunks))
	refused := strings.Contains(answer, RefusalSentence)
	if len(chunks) > 0 && len(cited) == 0 && !refused {
		s.Logger.Warn("citation validation failed; regenerating", "session", sessionID)
		answer2, usage2, model2, err2 := s.groundedAnswerStrict(ctx, detail, chunks, question, answer, nil)
		if err2 != nil {
			s.Logger.Error("strict chat regeneration failed", "error", err2, "session", sessionID)
			return domainai.Message{}, err2
		}
		usage.TotalTokens += usage2.TotalTokens
		if idx2 := citedChunkIndices(answer2, len(chunks)); len(idx2) > 0 || strings.Contains(answer2, RefusalSentence) {
			answer, modelID = answer2, model2
			cited, refused = idx2, strings.Contains(answer2, RefusalSentence)
		} else {
			answer, refused = RefusalSentence, true
			modelID += "+refused"
		}
	}

	switch {
	case len(cited) > 0:
		appai.RecordChatStatus("ok")
	case refused:
		appai.RecordChatStatus("refused")
	default:
		appai.RecordChatStatus("uncited")
	}

	msg, err := s.Sessions.AppendMessage(ctx, domainai.Message{
		SessionID:  sessionID,
		Role:       domainai.RoleAssistant,
		Content:    answer,
		Citations:  citationsFor(cited, chunks),
		ModelID:    modelID,
		TokenUsage: usage,
	})
	if err != nil {
		return domainai.Message{}, fmt.Errorf("store assistant message: %w", err)
	}
	return msg, nil
}

const collectionRetrieveConcurrency = 4

// mergeCollectionChunks picks up to topK chunks so every paper with evidence
// is represented: first each paper's best chunk (strongest first), then the
// remaining chunks by score. Per-paper lists must be sorted by score.
func mergeCollectionChunks(perPaper [][]domainai.RetrievedChunk, topK int) []domainai.RetrievedChunk {
	if topK <= 0 {
		return nil
	}
	var firsts, rest []domainai.RetrievedChunk
	for _, list := range perPaper {
		if len(list) == 0 {
			continue
		}
		firsts = append(firsts, list[0])
		rest = append(rest, list[1:]...)
	}
	sort.SliceStable(firsts, func(i, j int) bool { return firsts[i].Score > firsts[j].Score })
	sort.SliceStable(rest, func(i, j int) bool { return rest[i].Score > rest[j].Score })
	out := make([]domainai.RetrievedChunk, 0, topK)
	for _, c := range append(firsts, rest...) {
		if len(out) == topK {
			break
		}
		out = append(out, c)
	}
	return out
}

// retrieve wraps hybrid retrieval; failures degrade to metadata-only so the
// model refuses honestly instead of hallucinating. An empty result triggers
// one lazy full-text indexing attempt before giving up.
func (s *Service) retrieve(ctx context.Context, paperID uuid.UUID, question string) []domainai.RetrievedChunk {
	if s.Retriever == nil {
		return nil
	}
	q := domainai.ChunkQuery{PaperID: paperID, Question: question, TopK: s.TopK}
	chunks, err := s.Retriever.Retrieve(ctx, q)
	if err != nil {
		s.Logger.Warn("chat retrieval failed; answering from metadata only", "error", err)
		return nil
	}
	if len(chunks) == 0 && s.Indexer != nil {
		ictx, cancel := context.WithTimeout(ctx, s.indexTimeout)
		defer cancel()
		if _, ierr := s.Indexer.IngestPaper(ictx, paperID); ierr != nil {
			s.Logger.Info("lazy rag indexing unavailable; metadata grounding",
				"paper_id", paperID, "error", ierr)
			return nil
		}
		if chunks, err = s.Retriever.Retrieve(ctx, q); err != nil {
			return nil
		}
	}
	return chunks
}

const (
	rewriteTimeout   = 4 * time.Second
	rewriteMaxTurns  = 4
	rewriteTurnChars = 300
	rewriteMinWords  = 8
)

var (
	dependentWords = map[string]bool{
		"it": true, "they": true, "them": true, "this": true, "that": true,
		"these": true, "those": true, "its": true, "their": true,
		"above": true, "previous": true, "earlier": true,
	}
	dependentPhrases = []string{
		"the second", "the first", "the last", "what about", "and the", "how about",
	}
)

func looksSelfContained(question string) bool {
	words := strings.Fields(strings.ToLower(question))
	if len(words) < rewriteMinWords {
		return false
	}
	for _, w := range words {
		if dependentWords[strings.Trim(w, `.,;:!?()[]"'`)] {
			return false
		}
	}
	joined := " " + strings.Join(words, " ") + " "
	for _, p := range dependentPhrases {
		if strings.Contains(joined, " "+p+" ") {
			return false
		}
	}
	return true
}

func truncateRunes(t string, n int) string {
	r := []rune(t)
	if len(r) <= n {
		return t
	}
	return string(r[:n]) + "..."
}

// searchQuery returns the text used for retrieval. Follow-ups that lean on
// earlier turns are rewritten into a standalone query; any failure falls back
// to the original question so the answer is never blocked.
func (s *Service) searchQuery(ctx context.Context, history []domainai.HistoryTurn, question string) string {
	if !s.RewriteFollowUps || s.LLM == nil || len(history) == 0 || looksSelfContained(question) {
		return question
	}
	if len(history) > rewriteMaxTurns {
		history = history[len(history)-rewriteMaxTurns:]
	}
	var b strings.Builder
	b.WriteString("Conversation so far:\n")
	for _, h := range history {
		fmt.Fprintf(&b, "%s: %s\n", h.Role, truncateRunes(strings.TrimSpace(h.Content), rewriteTurnChars))
	}
	b.WriteString("\nLatest question: " + question + "\n\nStandalone search query:")

	rctx, cancel := context.WithTimeout(ctx, rewriteTimeout)
	defer cancel()
	resp, err := s.LLM.Generate(rctx, domainai.GenerateRequest{
		System: "Rewrite the latest question into a standalone search query that makes sense without the conversation. " +
			"Resolve pronouns and references using the conversation. Output only the query on a single line. Do not answer the question.",
		Prompt:      b.String(),
		MaxTokens:   64,
		Temperature: 0,
	})
	if err != nil {
		if s.Logger != nil {
			s.Logger.Debug("query rewrite failed; using original question", "error", err)
		}
		return question
	}
	q := strings.TrimSpace(resp.Text)
	q = strings.TrimSpace(strings.Trim(q, "\"'`"))
	if n := len([]rune(q)); n < 3 || n > 300 || strings.ContainsAny(q, "\r\n") {
		return question
	}
	return q
}

func (s *Service) historyWindow(ctx context.Context, sessionID uuid.UUID) []domainai.HistoryTurn {
	msgs, err := s.Sessions.ListMessages(ctx, sessionID, s.HistoryTurns*2+4)
	if err != nil {
		return nil
	}
	if max := s.HistoryTurns * 2; len(msgs) > max {
		msgs = msgs[len(msgs)-max:]
	}
	turns := make([]domainai.HistoryTurn, 0, len(msgs))
	for _, m := range msgs {
		turns = append(turns, domainai.HistoryTurn{Role: m.Role, Content: m.Content})
	}
	return turns
}

// maxExcerptChars only guards against runaway chunks; retrieval already
// bounds each excerpt to its expanded token budget.
const maxExcerptChars = 8000

func (s *Service) buildContext(d research.PaperDetail, chunks []domainai.RetrievedChunk) string {
	var b strings.Builder
	fmt.Fprintf(&b, "PAPER: %s\n", d.Summary.Title)
	if d.Summary.Abstract != nil && *d.Summary.Abstract != "" {
		fmt.Fprintf(&b, "ABSTRACT: %s\n", *d.Summary.Abstract)
	}

	b.WriteString("\n### CONTEXT\n")
	if len(chunks) == 0 {
		b.WriteString("(No full-text excerpts are available for this paper — you may only use the title/abstract above. State this limitation if relevant.)\n")
		return b.String()
	}
	for i, c := range chunks {
		label := firstNonEmpty(c.SectionPath, c.Heading, "body")
		fmt.Fprintf(&b, "\n[chunk %d] (%s)\n%s\n", i+1, label, truncate(c.ContextText(), maxExcerptChars))
	}
	return b.String()
}

func (s *Service) runStream(ctx context.Context, system, prompt string, onDelta func(string)) (string, domainai.TokenUsage, string, error) {
	stream, err := s.LLM.GenerateStream(ctx, domainai.GenerateRequest{
		System: system, Prompt: prompt, Temperature: 0.3, MaxTokens: 8192,
	})
	if err != nil {
		s.Logger.Error("open stream failed", "error", err)
		appai.RecordChatStatus("error")
		return "", domainai.TokenUsage{}, s.LLM.Model(), fmt.Errorf("open stream: %w", err)
	}
	defer stream.Close()

	var b strings.Builder
	for {
		delta, err := stream.Next(ctx)
		if errors.Is(err, io.EOF) {
			break
		}
		if err != nil {
			return "", domainai.TokenUsage{}, s.LLM.Model(), fmt.Errorf("stream: %w", err)
		}
		b.WriteString(delta)
		if onDelta != nil {
			onDelta(delta)
		}
	}
	text := strings.TrimSpace(b.String())
	usage := appai.EstimateUsage(system+prompt, text)
	appai.RecordUsage("chat", s.LLM.Model(), usage)
	return text, usage, s.LLM.Model(), nil
}

func (s *Service) groundedAnswer(ctx context.Context, d research.PaperDetail,
	chunks []domainai.RetrievedChunk, history []domainai.HistoryTurn,
	question string, onDelta func(string)) (string, domainai.TokenUsage, string, error) {

	system := appai.GroundingSystem()
	if len(chunks) == 0 {
		system = `You are Athena, a careful research assistant.

Rules you must never break:
1. Answer using the provided title and abstract context.
2. Distinguish findings from interpretation from speculation; keep stated limitations.
3. If the user asks about something not addressed in the title or abstract, explain what the paper covers based on the available metadata and note that full-text excerpts are not available.
4. Numbers and statistics must appear verbatim in the context or be omitted.
5. Never invent citations, authors, papers, or figures.`
	}

	var b strings.Builder
	b.WriteString(s.buildContext(d, chunks))
	b.WriteString("\n### HISTORY\n")
	b.WriteString(renderHistory(history))
	b.WriteString("\n### QUESTION\n")
	b.WriteString(question)
	b.WriteString("\n\n")
	if len(chunks) > 0 {
		b.WriteString("Instructions: Answer the user's question clearly, thoroughly, and factually based on the excerpts provided above. Cite your sources using [chunk N] or [N] (e.g. [chunk 1] or [1]). If the question is completely outside the scope of this paper, reply with:\n" + RefusalSentence)
	} else {
		b.WriteString("Instructions: Answer the user's question based on the paper title and abstract provided above. State clearly what is covered and note that full-text excerpts have not yet been indexed for this paper. If the question is completely outside the scope of this paper, reply with:\n" + RefusalSentence)
	}

	text, usage, model, err := s.runStream(ctx, system, b.String(), onDelta)
	if err != nil {
		s.Logger.Error("chat generation failed", "error", err, "prompt", b.String())
		return "", usage, "failed:" + model, fmt.Errorf("%w: %v", domainai.ErrLLMUnavailable, err)
	}
	s.Logger.Info("chat generated response", "text", text, "model", model)
	return text, usage, model, nil
}

func (s *Service) groundedAnswerStrict(ctx context.Context, d research.PaperDetail,
	chunks []domainai.RetrievedChunk, question, badAnswer string, onDelta func(string)) (string, domainai.TokenUsage, string, error) {

	system := appai.GroundingSystem() + `

CRITICAL: Every claim must cite the relevant context excerpt using [chunk N] or [N] (e.g. [chunk 1] or [1]). If the context does not contain enough evidence to answer, reply with:
` + RefusalSentence

	prompt := s.buildContext(d, chunks) +
		"\n### QUESTION\n" + question +
		"\n\nPrevious draft:\n" + truncate(badAnswer, 800) +
		"\n\nInstructions: Include citation brackets [chunk N] or [N] for each factual point, or reply with the refusal sentence if not supported."

	text, usage, model, err := s.runStream(ctx, system, prompt, onDelta)
	if err != nil {
		return "", usage, "failed:" + model, fmt.Errorf("%w: %v", domainai.ErrLLMUnavailable, err)
	}
	return text, usage, model, nil
}

// citedChunkIndices extracts [chunk N], [source N], or [N] references that exist
// in the retrieved set. Out-of-range explicit chunk indices invalidate the whole
// answer; external bracketed bibliography numbers outside 1..n are safely ignored.
func citedChunkIndices(answer string, n int) []int {
	seen := map[int]bool{}
	valid := true
	found := false
	for _, m := range chunkRefRe.FindAllStringSubmatch(answer, -1) {
		numStr := m[1]
		if numStr == "" {
			numStr = m[2]
		}
		if numStr == "" {
			continue
		}
		idx, err := strconv.Atoi(numStr)
		if err != nil {
			continue
		}
		isExplicitChunk := strings.Contains(strings.ToLower(m[0]), "chunk") || strings.Contains(strings.ToLower(m[0]), "source")
		if isExplicitChunk {
			found = true
			if idx < 1 || idx > n {
				valid = false
				continue
			}
			seen[idx] = true
		} else {
			if idx >= 1 && idx <= n {
				found = true
				seen[idx] = true
			}
		}
	}
	if !found || !valid {
		return nil
	}
	out := make([]int, 0, len(seen))
	for i := range seen {
		out = append(out, i)
	}
	sortInts(out)
	return out
}

func citationsFor(indices []int, chunks []domainai.RetrievedChunk) []domainai.Citation {
	out := make([]domainai.Citation, 0, len(indices))
	for _, i := range indices {
		c := chunks[i-1]
		out = append(out, domainai.Citation{
			ChunkID:     c.ID,
			SectionPath: firstNonEmpty(c.SectionPath, c.Heading),
			Quote:       cleanCitationQuote(c.Content),
		})
	}
	return out
}

func cleanCitationQuote(s string) string {
	s = strings.TrimSpace(s)
	lines := strings.Split(s, "\n")
	for _, ln := range lines {
		ln = strings.TrimSpace(ln)
		if len(ln) >= 30 && !strings.HasPrefix(ln, "#") {
			return firstSentence(ln)
		}
	}
	return firstSentence(s)
}

func renderHistory(turns []domainai.HistoryTurn) string {
	if len(turns) == 0 {
		return "(new conversation)"
	}
	var b strings.Builder
	for _, t := range turns {
		var role string
		switch t.Role {
		case domainai.RoleUser:
			role = "USER"
		case domainai.RoleAssistant:
			role = "ASSISTANT"
		default:
			continue
		}
		fmt.Fprintf(&b, "%s: %s\n", role, truncate(t.Content, 600))
	}
	return b.String()
}

func firstSentence(s string) string {
	s = strings.TrimSpace(s)
	for i := 0; i < len(s); i++ {
		if (s[i] == '.' || s[i] == '!' || s[i] == '?') &&
			(i+1 >= len(s) || s[i+1] == ' ' || s[i+1] == '\n') {
			return s[:i+1]
		}
	}
	return truncate(s, 160)
}

func truncate(s string, n int) string {
	if len(s) <= n {
		return s
	}
	for n > 0 && !utf8.RuneStart(s[n]) {
		n--
	}
	return s[:n] + "…"
}

func sortInts(a []int) {
	for i := 1; i < len(a); i++ {
		for j := i; j > 0 && a[j] < a[j-1]; j-- {
			a[j], a[j-1] = a[j-1], a[j]
		}
	}
}

func firstNonEmpty(vals ...string) string {
	for _, v := range vals {
		if v != "" {
			return v
		}
	}
	return ""
}

func mapReadErr(err error) error {
	if errors.Is(err, domainai.ErrNotFound) || errors.Is(err, research.ErrNotFound) {
		return domainai.ErrNotFound
	}
	return err
}

func handleGreeting(d research.PaperDetail, q string) (string, bool) {
	norm := strings.ToLower(strings.TrimSpace(q))
	norm = strings.Trim(norm, "!?. ,")

	greetings := map[string]bool{
		"hi": true, "hello": true, "hey": true, "howdy": true, "helo": true, "helow": true,
		"hi there": true, "hello there": true, "hey there": true,
		"whats up": true, "what's up": true, "sup": true, "yo": true,
		"greetings": true, "hiya": true, "heya": true, "how are you": true, "how are you doing": true,
		"good morning": true, "good afternoon": true, "good evening": true,
		"who are you": true, "what can you do": true, "help": true, "can you help": true, "can you help me": true,
		"thanks": true, "thank you": true, "thank you!": true,
	}

	if greetings[norm] ||
		strings.HasPrefix(norm, "hi athena") || strings.HasPrefix(norm, "hello athena") ||
		strings.HasPrefix(norm, "hey athena") || strings.HasPrefix(norm, "hey there athena") ||
		strings.HasPrefix(norm, "hi there athena") || strings.HasPrefix(norm, "hello there athena") ||
		strings.HasPrefix(norm, "can you help") || strings.HasPrefix(norm, "what can you do") {
		if norm == "thanks" || norm == "thank you" {
			return "You're welcome! Feel free to ask any questions about the methodology, experimental results, or findings.", true
		}
		title := d.Summary.Title
		if title == "" {
			title = "this research paper"
		}
		return fmt.Sprintf("Hello! I'm Athena, your research assistant for \"%s\".\n\nI can help you break down the methodology, explain complex equations, analyze experimental results, or discuss key findings from the full text. What would you like to explore?", title), true
	}
	return "", false
}
