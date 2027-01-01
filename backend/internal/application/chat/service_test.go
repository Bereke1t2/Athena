package chat

import (
	"context"
	"errors"
	"io"
	"log/slog"
	"strings"
	"testing"

	"github.com/google/uuid"

	domainai "athena/backend/internal/domain/ai"
	domaincollection "athena/backend/internal/domain/collection"
	"athena/backend/internal/domain/research"
)

// ---- fakes ------------------------------------------------------------------

type fakeChatLLM struct {
	responses  []string // popped per stream open
	streams    int
	lastSys    string
	lastPrompt string

	genResp   string
	genErr    error
	gens      int
	genPrompt string
}

func (f *fakeChatLLM) Model() string { return "fake-chat-1" }

func (f *fakeChatLLM) Generate(_ context.Context, req domainai.GenerateRequest) (domainai.GenerateResponse, error) {
	f.gens++
	f.genPrompt = req.Prompt
	if f.genErr != nil {
		return domainai.GenerateResponse{}, f.genErr
	}
	return domainai.GenerateResponse{Text: f.genResp}, nil
}

func (f *fakeChatLLM) GenerateStream(_ context.Context, req domainai.GenerateRequest) (domainai.StreamReader, error) {
	f.streams++
	f.lastSys = req.System
	f.lastPrompt = req.Prompt
	resp := RefusalSentence
	if len(f.responses) > 0 {
		resp = f.responses[0]
		f.responses = f.responses[1:]
	}
	return &sliceStream{words: strings.Fields(resp)}, nil
}

type sliceStream struct {
	words []string
	i     int
}

func (s *sliceStream) Next(context.Context) (string, error) {
	if s.i >= len(s.words) {
		return "", io.EOF
	}
	t := s.words[s.i] + " "
	s.i++
	return t, nil
}

func (s *sliceStream) Close() error { return nil }

type fakeSessions struct {
	sessions map[uuid.UUID]domainai.Session
	messages []domainai.Message
}

func (f *fakeSessions) CreateSession(_ context.Context, in domainai.NewSessionInput) (domainai.Session, error) {
	s := domainai.Session{
		ID:           uuid.New(),
		SessionType:  in.SessionType,
		PaperID:      in.PaperID,
		CollectionID: in.CollectionID,
		Title:        in.Title,
	}
	if f.sessions == nil {
		f.sessions = map[uuid.UUID]domainai.Session{}
	}
	f.sessions[s.ID] = s
	return s, nil
}

func (f *fakeSessions) GetSession(_ context.Context, id uuid.UUID) (domainai.Session, error) {
	if s, ok := f.sessions[id]; ok {
		return s, nil
	}
	return domainai.Session{}, domainai.ErrNotFound
}

func (f *fakeSessions) ListMessages(_ context.Context, sessionID uuid.UUID, limit int) ([]domainai.Message, error) {
	var out []domainai.Message
	for _, m := range f.messages {
		if m.SessionID == sessionID {
			out = append(out, m)
		}
	}
	if limit > 0 && len(out) > limit {
		out = out[len(out)-limit:]
	}
	return out, nil
}

func (f *fakeSessions) AppendMessage(_ context.Context, m domainai.Message) (domainai.Message, error) {
	m.ID = uuid.New()
	f.messages = append(f.messages, m)
	return m, nil
}

type fakeRetriever struct {
	chunks    []domainai.RetrievedChunk
	questions []string
}

func (f *fakeRetriever) Retrieve(_ context.Context, q domainai.ChunkQuery) ([]domainai.RetrievedChunk, error) {
	f.questions = append(f.questions, q.Question)
	return f.chunks, nil
}

type fakeChatPapers struct{}

func (f *fakeChatPapers) GetDetailByID(context.Context, uuid.UUID) (research.PaperDetail, error) {
	abs := "Transformers beat RNNs."
	return research.PaperDetail{
		Summary: research.PaperSummary{
			ID: uuid.New(), Title: "Attention Is All You Need", Abstract: &abs,
		},
	}, nil
}

// ---- fixtures ----------------------------------------------------------------

func twoChunks() []domainai.RetrievedChunk {
	return []domainai.RetrievedChunk{
		{Chunk: domainai.Chunk{ID: uuid.New(), Seq: 0, SectionPath: "3. Methods",
			Content: "We trained on eight GPUs. The model uses multi-head attention."}, Score: 1.2},
		{Chunk: domainai.Chunk{ID: uuid.New(), Seq: 1, Heading: "Results",
			Content: "BLEU score reached 28.4 on WMT14."}, Score: 0.9},
	}
}

func newHarness(t *testing.T, responses []string, chunks []domainai.RetrievedChunk) (*Service, *fakeSessions, *fakeChatLLM) {
	t.Helper()
	llm := &fakeChatLLM{responses: responses}
	sessions := &fakeSessions{}
	retriever := &fakeRetriever{chunks: chunks}
	svc := NewService(llm, sessions, retriever, &fakeChatPapers{},
		slog.New(slog.DiscardHandler))
	return svc, sessions, llm
}

// ---- tests ------------------------------------------------------------------

// Acceptance: "Chat answers carry valid citations…"
func TestAskStreamsGroundedAnswerWithCitations(t *testing.T) {
	answer := "The model uses multi-head attention [chunk 1] and reached 28.4 BLEU [chunk 2]."
	svc, sessions, llm := newHarness(t, []string{answer}, twoChunks())

	var streamed strings.Builder
	msg, err := svc.Ask(context.Background(),
		mustSession(t, svc), "What architecture did they use?",
		func(d string) { streamed.WriteString(d) })
	if err != nil {
		t.Fatal(err)
	}
	if msg.Content != answer {
		t.Fatalf("content mismatch: %q", msg.Content)
	}
	if len(msg.Citations) != 2 {
		t.Fatalf("want 2 citations, got %+v", msg.Citations)
	}
	if msg.Citations[0].Quote == "" || msg.Citations[0].SectionPath != "3. Methods" {
		t.Fatalf("citation metadata missing: %+v", msg.Citations[0])
	}
	if !strings.Contains(streamed.String(), "multi-head") && llm.streams == 1 {
		t.Fatalf("deltas not streamed: %q", streamed.String())
	}
	if llm.streams != 1 {
		t.Fatalf("valid first answer must not regenerate, streams=%d", llm.streams)
	}

	// Transcript persisted: user question + assistant answer.
	all, _ := sessions.ListMessages(context.Background(), msg.SessionID, 0)
	if len(all) != 2 || all[0].Role != domainai.RoleUser || all[1].Role != domainai.RoleAssistant {
		t.Fatalf("transcript wrong: %+v", all)
	}
}

// A fabricated [chunk 9] must trigger exactly one strict regeneration.
func TestAskRegeneratesOnceOnInvalidCitation(t *testing.T) {
	bad := "Invented claim citing nothing real [chunk 9]."
	good := "Grounded statement [chunk 1]."
	svc, _, llm := newHarness(t, []string{bad, good}, twoChunks())

	msg, err := svc.Ask(context.Background(), mustSession(t, svc), "?", nil)
	if err != nil {
		t.Fatal(err)
	}
	if llm.streams != 2 {
		t.Fatalf("want exactly one regeneration, streams=%d", llm.streams)
	}
	if msg.Content != good || len(msg.Citations) != 1 {
		t.Fatalf("regenerated answer wrong: %q", msg.Content)
	}
}

// Acceptance: "…or explicit 'insufficient evidence' refusal on adversarial questions."
func TestAskRefusesWhenEvidenceInsufficient(t *testing.T) {
	svc, _, _ := newHarness(t, []string{RefusalSentence}, twoChunks())
	msg, err := svc.Ask(context.Background(), mustSession(t, svc), "What is the meaning of life?", nil)
	if err != nil {
		t.Fatal(err)
	}
	if msg.Content != RefusalSentence {
		t.Fatalf("expected refusal, got %q", msg.Content)
	}
	if len(msg.Citations) != 0 {
		t.Fatal("refusal must carry no citations")
	}
}

// Two consecutive invalid answers degrade to the refusal — never a hallucination.
func TestAskDegradesToRefusalAfterFailedRegeneration(t *testing.T) {
	svc, _, _ := newHarness(t, []string{
		"Hallucinated [chunk 42].",
		"Still hallucinating [chunk 99].",
	}, twoChunks())
	msg, err := svc.Ask(context.Background(), mustSession(t, svc), "?", nil)
	if err != nil {
		t.Fatal(err)
	}
	if msg.Content != RefusalSentence {
		t.Fatalf("must degrade to refusal, got %q", msg.Content)
	}
}

// Metadata-only papers still answer — from the abstract — with no citations.
func TestAskMetadataOnlyAnswersWithoutCitations(t *testing.T) {
	svc, _, llm := newHarness(t, []string{"Based only on the abstract, transformers beat RNNs."},
		nil) // no chunks at all
	msg, err := svc.Ask(context.Background(), mustSession(t, svc), "What did they do?", nil)
	if err != nil {
		t.Fatal(err)
	}
	if len(msg.Citations) != 0 {
		t.Fatalf("metadata-only answer cannot cite chunks: %+v", msg.Citations)
	}
	if strings.Contains(llm.lastPrompt, "[chunk 1]") {
		t.Fatal("no chunks were retrieved; prompt must not contain chunk blocks")
	}
}

// citedChunkIndices unit table.
func TestCitedChunkIndices(t *testing.T) {
	cases := []struct {
		name string
		text string
		n    int
		want []int
	}{
		{"valid single", "x [chunk 1]", 2, []int{1}},
		{"valid multiple sorted", "b [chunk 2] a [chunk 1]", 3, []int{1, 2}},
		{"valid plain numbers", "attention mechanism [1] achieved state of the art [2]", 3, []int{1, 2}},
		{"plain numbers with external bib ref", "as established in [2024], we demonstrate [1]", 2, []int{1}},
		{"out of range invalidates", "[chunk 5]", 2, nil},
		{"no citations", "nothing here", 2, nil},
		{"mixed invalid", "[chunk 1] [chunk 7]", 3, nil},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got := citedChunkIndices(tc.text, tc.n)
			if len(got) != len(tc.want) {
				t.Fatalf("got %v want %v", got, tc.want)
			}
			for i := range got {
				if got[i] != tc.want[i] {
					t.Fatalf("got %v want %v", got, tc.want)
				}
			}
		})
	}
}

func TestCitationsForExtractsQuotes(t *testing.T) {
	chunks := twoChunks()
	cits := citationsFor([]int{2}, chunks)
	if len(cits) != 1 || cits[0].ChunkID != chunks[1].ID ||
		!strings.Contains(cits[0].Quote, "BLEU") {
		t.Fatalf("bad citations: %+v", cits)
	}
}

func TestExpandedChunkKeepsMatchInPromptAndQuote(t *testing.T) {
	match := "The matched passage explains the result. " + strings.Repeat("detail ", 440) + "MATCHEND"
	chunks := []domainai.RetrievedChunk{{
		Chunk:  domainai.Chunk{ID: uuid.New(), Seq: 1, Content: match},
		Before: strings.Repeat("previous chunk sentence here. ", 50),
		After:  strings.Repeat("next chunk sentence here. ", 50),
	}}
	svc := &Service{}
	if prompt := svc.buildContext(research.PaperDetail{}, chunks); !strings.Contains(prompt, match) {
		t.Fatal("prompt lost part of the matched chunk")
	}
	if q := citationsFor([]int{1}, chunks)[0].Quote; q != "The matched passage explains the result." {
		t.Fatalf("quote must come from the match, got %q", q)
	}
}

func TestAskHandlesGreetingsWarmly(t *testing.T) {
	greetingPhrases := []string{
		"hello",
		"hey there",
		"hi there",
		"what's up",
		"hey athena",
		"hey there athena!",
		"good morning",
	}

	for _, phrase := range greetingPhrases {
		t.Run(phrase, func(t *testing.T) {
			svc, _, _ := newHarness(t, []string{"unused"}, nil)
			sessID := mustSession(t, svc)

			var streamed string
			msg, err := svc.Ask(context.Background(), sessID, phrase, func(d string) {
				streamed += d
			})
			if err != nil {
				t.Fatalf("Ask greeting failed for %q: %v", phrase, err)
			}
			if !strings.Contains(msg.Content, "Attention Is All You Need") {
				t.Fatalf("greeting should mention paper title for %q: %q", phrase, msg.Content)
			}
			if strings.Contains(msg.Content, RefusalSentence) {
				t.Fatalf("greeting must not refuse for %q: %q", phrase, msg.Content)
			}
			if streamed != msg.Content {
				t.Fatalf("streamed content mismatch: got %q, want %q", streamed, msg.Content)
			}
		})
	}
}

// ---- helpers ----------------------------------------------------------------

func mustSession(t *testing.T, svc *Service) uuid.UUID {
	t.Helper()
	s, err := svc.CreateSession(context.Background(),
		domainai.NewSessionInput{PaperID: uuid.New()})
	if err != nil {
		t.Fatal(err)
	}
	return s.ID
}

type fakeCollections struct {
	collections map[uuid.UUID]domaincollection.Collection
	papers      map[uuid.UUID][]domaincollection.CollectionPaper
}

func (f *fakeCollections) GetByID(_ context.Context, id uuid.UUID) (domaincollection.Collection, error) {
	if c, ok := f.collections[id]; ok {
		return c, nil
	}
	return domaincollection.Collection{}, domaincollection.ErrNotFound
}

func (f *fakeCollections) ListPapers(_ context.Context, collectionID uuid.UUID) ([]domaincollection.CollectionPaper, error) {
	return f.papers[collectionID], nil
}

func TestAsk_CollectionChatWithMultiPaperSynthesis(t *testing.T) {
	colID := uuid.New()
	p1ID := uuid.New()
	p2ID := uuid.New()

	fakeCol := &fakeCollections{
		collections: map[uuid.UUID]domaincollection.Collection{
			colID: {
				ID:   colID,
				Name: "Diffusion Reading Group",
			},
		},
		papers: map[uuid.UUID][]domaincollection.CollectionPaper{
			colID: {
				{
					CollectionID: colID,
					PaperID:      p1ID,
					Paper: research.PaperSummary{
						ID:    p1ID,
						Title: "DDPM Principles",
						Year:  2020,
					},
				},
				{
					CollectionID: colID,
					PaperID:      p2ID,
					Paper: research.PaperSummary{
						ID:    p2ID,
						Title: "Latent Diffusion",
						Year:  2022,
					},
				},
			},
		},
	}

	sessions := &fakeSessions{}
	llm := &fakeChatLLM{
		responses: []string{"Both DDPM and Latent Diffusion operate on noise schedules [chunk 1]."},
	}
	retriever := &fakeRetriever{
		chunks: []domainai.RetrievedChunk{
			{Chunk: domainai.Chunk{ID: uuid.New(), Content: "We parameterize the forward process using linear schedules.", SectionPath: "3. Methods"}},
		},
	}

	svc := NewService(llm, sessions, retriever, &fakeChatPapers{}, slog.Default()).WithCollections(fakeCol)

	sess, err := svc.CreateSession(context.Background(), domainai.NewSessionInput{
		SessionType:  "collection",
		CollectionID: colID,
		Title:        "Diffusion Discussion",
	})
	if err != nil {
		t.Fatalf("create collection session failed: %v", err)
	}
	if sess.SessionType != "collection" || sess.CollectionID != colID {
		t.Fatalf("unexpected session attributes: %+v", sess)
	}

	var streamed string
	msg, err := svc.Ask(context.Background(), sess.ID, "How do noise schedules compare?", func(d string) {
		streamed += d
	})
	if err != nil {
		t.Fatalf("Ask collection chat failed: %v", err)
	}
	if len(msg.Citations) == 0 {
		t.Fatalf("expected citations in collection answer, got: %v", msg)
	}
	if !strings.Contains(msg.Content, "[chunk 1]") {
		t.Fatalf("expected [chunk 1] in answer: %s", msg.Content)
	}
}

func scored(title string, scores ...float64) []domainai.RetrievedChunk {
	out := make([]domainai.RetrievedChunk, len(scores))
	for i, sc := range scores {
		out[i] = domainai.RetrievedChunk{Chunk: domainai.Chunk{ID: uuid.New(), Heading: title}, Score: sc}
	}
	return out
}

func TestMergeCollectionChunks_EveryPaperRepresented(t *testing.T) {
	a := scored("A", 0.9, 0.89, 0.88, 0.87, 0.86, 0.85, 0.84, 0.83)
	b := scored("B", 0.3, 0.2)
	c := scored("C", 0.5)
	got := mergeCollectionChunks([][]domainai.RetrievedChunk{a, b, c}, 8)
	if len(got) != 8 {
		t.Fatalf("want 8 chunks, got %d", len(got))
	}
	seen := map[string]bool{}
	for _, g := range got {
		seen[g.Heading] = true
	}
	if !seen["A"] || !seen["B"] || !seen["C"] {
		t.Fatalf("missing paper in %v", seen)
	}
	if got[0].Heading != "A" || got[1].Heading != "C" || got[2].Heading != "B" {
		t.Fatalf("round one should be ordered by best score: %s %s %s", got[0].Heading, got[1].Heading, got[2].Heading)
	}
}

func TestMergeCollectionChunks_MorePapersThanTopK(t *testing.T) {
	lists := [][]domainai.RetrievedChunk{
		scored("P1", 0.1), scored("P2", 0.9), scored("P3", 0.5), scored("P4", 0.7),
	}
	got := mergeCollectionChunks(lists, 2)
	if len(got) != 2 || got[0].Heading != "P2" || got[1].Heading != "P4" {
		t.Fatalf("unexpected winners: %+v", got)
	}
}

func TestMergeCollectionChunks_Empty(t *testing.T) {
	if got := mergeCollectionChunks(nil, 5); len(got) != 0 {
		t.Fatalf("want empty, got %d", len(got))
	}
	if got := mergeCollectionChunks([][]domainai.RetrievedChunk{nil, {}}, 5); len(got) != 0 {
		t.Fatalf("want empty, got %d", len(got))
	}
	if got := mergeCollectionChunks([][]domainai.RetrievedChunk{scored("A", 1)}, 0); len(got) != 0 {
		t.Fatalf("topK 0 should yield nothing")
	}
}

type perPaperRetriever struct {
	byPaper map[uuid.UUID][]domainai.RetrievedChunk
}

func (f *perPaperRetriever) Retrieve(_ context.Context, q domainai.ChunkQuery) ([]domainai.RetrievedChunk, error) {
	return f.byPaper[q.PaperID], nil
}

func TestAsk_CollectionContextIncludesEveryPaper(t *testing.T) {
	colID := uuid.New()
	titles := []string{"Alpha Paper", "Beta Paper", "Gamma Paper"}
	var cps []domaincollection.CollectionPaper
	byPaper := map[uuid.UUID][]domainai.RetrievedChunk{}
	for i, title := range titles {
		id := uuid.New()
		cps = append(cps, domaincollection.CollectionPaper{
			CollectionID: colID, PaperID: id,
			Paper: research.PaperSummary{ID: id, Title: title, Year: 2020 + i},
		})
		if i == 0 {
			byPaper[id] = scored("Intro", 0.99, 0.98, 0.97, 0.96, 0.95, 0.94, 0.93, 0.92)
		} else {
			byPaper[id] = scored("Intro", 0.2, 0.1)
		}
	}
	fakeCol := &fakeCollections{
		collections: map[uuid.UUID]domaincollection.Collection{colID: {ID: colID, Name: "Group"}},
		papers:      map[uuid.UUID][]domaincollection.CollectionPaper{colID: cps},
	}
	llm := &fakeChatLLM{responses: []string{"Answer [chunk 1]."}}
	svc := NewService(llm, &fakeSessions{}, &perPaperRetriever{byPaper: byPaper}, &fakeChatPapers{},
		slog.New(slog.DiscardHandler)).WithCollections(fakeCol)
	sess, err := svc.CreateSession(context.Background(), domainai.NewSessionInput{
		SessionType: "collection", CollectionID: colID, Title: "t",
	})
	if err != nil {
		t.Fatal(err)
	}
	if _, err := svc.Ask(context.Background(), sess.ID, "compare them", nil); err != nil {
		t.Fatal(err)
	}
	for _, title := range titles {
		if !strings.Contains(llm.lastPrompt, "["+title+"]") {
			t.Fatalf("prompt missing chunks from %q", title)
		}
	}
}

// ---- follow-up query rewriting ------------------------------------------------

func seedHistory(sessions *fakeSessions, sid uuid.UUID) {
	sessions.messages = append(sessions.messages,
		domainai.Message{SessionID: sid, Role: domainai.RoleUser, Content: "What datasets did they use?"},
		domainai.Message{SessionID: sid, Role: domainai.RoleAssistant, Content: "They used WMT14 and WMT16 [chunk 1]."})
}

func rewriteHarness(t *testing.T) (*Service, *fakeSessions, *fakeChatLLM, *fakeRetriever, uuid.UUID) {
	t.Helper()
	svc, sessions, llm := newHarness(t, []string{"Answer [chunk 1]."}, twoChunks())
	ret := svc.Retriever.(*fakeRetriever)
	return svc, sessions, llm, ret, mustSession(t, svc)
}

func TestAsk_NoHistoryNoRewrite(t *testing.T) {
	svc, _, llm, ret, sid := rewriteHarness(t)
	llm.genResp = "should not be used"
	if _, err := svc.Ask(context.Background(), sid, "what about it?", nil); err != nil {
		t.Fatal(err)
	}
	if llm.gens != 0 || ret.questions[0] != "what about it?" {
		t.Fatalf("gens=%d questions=%v", llm.gens, ret.questions)
	}
}

func TestAsk_FollowUpUsesRewrittenQueryForRetrievalOnly(t *testing.T) {
	svc, sessions, llm, ret, sid := rewriteHarness(t)
	seedHistory(sessions, sid)
	llm.genResp = "  \"WMT16 evaluation results\"  "
	if _, err := svc.Ask(context.Background(), sid, "what about the second one?", nil); err != nil {
		t.Fatal(err)
	}
	if llm.gens != 1 || ret.questions[0] != "WMT16 evaluation results" {
		t.Fatalf("gens=%d questions=%v", llm.gens, ret.questions)
	}
	if !strings.Contains(llm.genPrompt, "WMT14") {
		t.Fatalf("rewrite prompt lacks history: %q", llm.genPrompt)
	}
	if !strings.Contains(llm.lastPrompt, "what about the second one?") || strings.Contains(llm.lastPrompt, "WMT16 evaluation results") {
		t.Fatalf("answer prompt should carry the original question: %q", llm.lastPrompt)
	}
}

func TestAsk_RewriteErrorFallsBack(t *testing.T) {
	svc, sessions, llm, ret, sid := rewriteHarness(t)
	seedHistory(sessions, sid)
	llm.genErr = errors.New("boom")
	if _, err := svc.Ask(context.Background(), sid, "how did they evaluate it?", nil); err != nil {
		t.Fatal(err)
	}
	if llm.gens != 1 || ret.questions[0] != "how did they evaluate it?" {
		t.Fatalf("gens=%d questions=%v", llm.gens, ret.questions)
	}
}

func TestAsk_BadRewriteOutputFallsBack(t *testing.T) {
	for name, out := range map[string]string{
		"empty":     "  ",
		"too long":  strings.Repeat("x", 301),
		"multiline": "line one\nline two",
	} {
		t.Run(name, func(t *testing.T) {
			svc, sessions, llm, ret, sid := rewriteHarness(t)
			seedHistory(sessions, sid)
			llm.genResp = out
			if _, err := svc.Ask(context.Background(), sid, "how did they evaluate it?", nil); err != nil {
				t.Fatal(err)
			}
			if ret.questions[0] != "how did they evaluate it?" {
				t.Fatalf("questions=%v", ret.questions)
			}
		})
	}
}

func TestAsk_SelfContainedQuestionSkipsRewrite(t *testing.T) {
	svc, sessions, llm, ret, sid := rewriteHarness(t)
	seedHistory(sessions, sid)
	llm.genResp = "unused"
	q := "How many attention heads does the base Transformer model use per layer?"
	if _, err := svc.Ask(context.Background(), sid, q, nil); err != nil {
		t.Fatal(err)
	}
	if llm.gens != 0 || ret.questions[0] != q {
		t.Fatalf("gens=%d questions=%v", llm.gens, ret.questions)
	}
}

func TestAsk_RewriteDisabled(t *testing.T) {
	svc, sessions, llm, ret, sid := rewriteHarness(t)
	seedHistory(sessions, sid)
	svc.RewriteFollowUps = false
	llm.genResp = "unused"
	if _, err := svc.Ask(context.Background(), sid, "how did they evaluate it?", nil); err != nil {
		t.Fatal(err)
	}
	if llm.gens != 0 || ret.questions[0] != "how did they evaluate it?" {
		t.Fatalf("gens=%d questions=%v", llm.gens, ret.questions)
	}
}
