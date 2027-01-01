package database

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strings"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"athena/backend/internal/domain/ai"
)

// AIStore persists AI artifacts: cached summaries, RAG chunks, embeddings
// and chat sessions/messages. All operations are idempotent-friendly.
type AIStore struct {
	pool *pgxpool.Pool
}

func NewAIStore(pool *pgxpool.Pool) *AIStore { return &AIStore{pool: pool} }

// ---- summaries --------------------------------------------------------------

// GetSummary returns the cached summary for (paper, level), or
// ai.ErrNotFound when absent.
func (s *AIStore) GetSummary(ctx context.Context, paperID uuid.UUID, level ai.ExplanationLevel) (ai.Summary, error) {
	row := s.pool.QueryRow(ctx, `
		SELECT paper_id, explanation_level::text, model_id, prompt_template_version,
		       input_content_hash, COALESCE(tldr,''), sections::text,
		       token_usage::text, created_at
		FROM ai_summaries WHERE paper_id = $1 AND explanation_level = $2`,
		paperID, string(level))

	var sum ai.Summary
	var sectionsJSON, usageJSON string
	err := row.Scan(&sum.PaperID, &sum.Level, &sum.ModelID, &sum.PromptVersion,
		&sum.InputContentHash, &sum.TLDR, &sectionsJSON, &usageJSON, &sum.GeneratedAt)
	if errors.Is(err, pgx.ErrNoRows) {
		return ai.Summary{}, ai.ErrNotFound
	}
	if err != nil {
		return ai.Summary{}, fmt.Errorf("get summary: %w", err)
	}
	if sectionsJSON != "" {
		_ = json.Unmarshal([]byte(sectionsJSON), &sum.Sections)
	}
	_ = json.Unmarshal([]byte(usageJSON), &sum.TokenUsage)
	return sum, nil
}

// SaveSummary upserts the cache row keyed by (paper_id, level).
func (s *AIStore) SaveSummary(ctx context.Context, sum ai.Summary) error {
	sections, err := json.Marshal(sum.Sections)
	if err != nil {
		return fmt.Errorf("encode summary sections: %w", err)
	}
	usage, err := json.Marshal(sum.TokenUsage)
	if err != nil {
		return fmt.Errorf("encode summary usage: %w", err)
	}
	_, err = s.pool.Exec(ctx, `
		INSERT INTO ai_summaries (id, paper_id, explanation_level, model_id,
			prompt_template_version, input_content_hash, tldr, sections, token_usage)
		VALUES ($1, $2, $3, $4, $5, $6, NULLIF($7,''), $8::jsonb, $9::jsonb)
		ON CONFLICT (paper_id, explanation_level) DO UPDATE SET
			model_id               = EXCLUDED.model_id,
			prompt_template_version = EXCLUDED.prompt_template_version,
			input_content_hash      = EXCLUDED.input_content_hash,
			tldr                    = EXCLUDED.tldr,
			sections                = EXCLUDED.sections,
			token_usage             = EXCLUDED.token_usage,
			created_at              = now()`,
		uuid.New(), sum.PaperID, string(sum.Level), sum.ModelID, sum.PromptVersion,
		sum.InputContentHash, sum.TLDR, string(sections), string(usage))
	if err != nil {
		return fmt.Errorf("save summary: %w", err)
	}
	return nil
}

// ---- chunks -----------------------------------------------------------------

// ReplaceChunks swaps the chunk set of one paper inside a transaction and
// writes embeddings alongside. Embedding rows are keyed (chunk_id, model_id).
func (s *AIStore) ReplaceChunks(ctx context.Context, paperID uuid.UUID,
	chunks []ai.Chunk, vectors [][]float32, modelID string) error {
	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("begin tx: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if _, err := tx.Exec(ctx, `DELETE FROM paper_chunks WHERE paper_id = $1`, paperID); err != nil {
		return fmt.Errorf("clear chunks: %w", err)
	}
	batch := &pgx.Batch{}
	for i := range chunks {
		c := chunks[i]
		if c.ID == uuid.Nil {
			c.ID = uuid.New()
			chunks[i] = c
		}
		batch.Queue(`
			INSERT INTO paper_chunks (id, paper_id, seq, section_path, heading, content,
				token_count, content_hash)
			VALUES ($1, $2, $3, NULLIF($4,''), NULLIF($5,''), $6, $7, $8)`,
			c.ID, paperID, c.Seq, c.SectionPath, c.Heading, c.Content,
			c.TokenCount, c.ContentHash)

		if modelID != "" && i < len(vectors) && len(vectors[i]) > 0 {
			batch.Queue(`
				INSERT INTO chunk_embeddings (chunk_id, model_id, dim, embedding)
				VALUES ($1, $2, $3, $4::vector)
				ON CONFLICT (chunk_id, model_id) DO UPDATE SET embedding = EXCLUDED.embedding`,
				c.ID, modelID, len(vectors[i]), pgvectorLiteral(vectors[i]))
		}
	}

	br := tx.SendBatch(ctx, batch)
	for j := 0; j < batch.Len(); j++ {
		if _, err := br.Exec(); err != nil {
			_ = br.Close()
			return fmt.Errorf("batch insert item %d: %w", j, err)
		}
	}
	if err := br.Close(); err != nil {
		return fmt.Errorf("close batch: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("commit chunks: %w", err)
	}
	return nil
}

// ListChunks returns the paper's chunks in sequence order.
func (s *AIStore) ListChunks(ctx context.Context, paperID uuid.UUID) ([]ai.Chunk, error) {
	rows, err := s.pool.Query(ctx, `
		SELECT id, paper_id, seq, COALESCE(section_path,''), COALESCE(heading,''),
		       content, token_count, content_hash
		FROM paper_chunks WHERE paper_id = $1 ORDER BY seq`, paperID)
	if err != nil {
		return nil, fmt.Errorf("list chunks: %w", err)
	}
	defer rows.Close()

	var out []ai.Chunk
	for rows.Next() {
		var c ai.Chunk
		if err := rows.Scan(&c.ID, &c.PaperID, &c.Seq, &c.SectionPath,
			&c.Heading, &c.Content, &c.TokenCount, &c.ContentHash); err != nil {
			return nil, err
		}
		out = append(out, c)
	}
	return out, rows.Err()
}

// ChunkCount returns how many RAG chunks exist for a paper.
func (s *AIStore) ChunkCount(ctx context.Context, paperID uuid.UUID) (int, error) {
	var n int
	err := s.pool.QueryRow(ctx,
		`SELECT count(*) FROM paper_chunks WHERE paper_id = $1`, paperID).Scan(&n)
	return n, err
}

// SearchByVector runs cosine ANN within one paper's chunks; embeddings must
// exist under modelID.
func (s *AIStore) SearchByVector(ctx context.Context, paperID uuid.UUID,
	vec []float32, modelID string, k int) ([]ai.RetrievedChunk, error) {
	rows, err := s.pool.Query(ctx, `
		SELECT c.id, c.paper_id, c.seq, COALESCE(c.section_path,''), COALESCE(c.heading,''),
		       c.content, c.token_count, c.content_hash, 1 - (e.embedding <=> $1::vector) AS score
		FROM paper_chunks c
		JOIN chunk_embeddings e ON e.chunk_id = c.id AND e.model_id = $3
		WHERE c.paper_id = $2
		ORDER BY e.embedding <=> $1::vector
		LIMIT $4`, pgvectorLiteral(vec), paperID, modelID, k)
	if err != nil {
		return nil, fmt.Errorf("vector search: %w", err)
	}
	return scanRetrieved(rows)
}

// SearchKeyword is the lexical leg of hybrid retrieval: BM25 over one paper's
// chunks. Any matching term counts, because requiring all of them finds
// nothing for natural-language questions. Scoring per paper on the fly is fine
// at this size.
func (s *AIStore) SearchKeyword(ctx context.Context, paperID uuid.UUID, query string, k int) ([]ai.RetrievedChunk, error) {
	rows, err := s.pool.Query(ctx, `
		WITH terms AS (
			SELECT lexeme FROM unnest(to_tsvector('english', $2))
		), docs AS (
			SELECT id, to_tsvector('english', content) AS tsv,
			       GREATEST(token_count, 1)::float8 AS len
			FROM paper_chunks WHERE paper_id = $1
		), stats AS (
			SELECT count(*)::float8 AS n, avg(len) AS avg_len FROM docs
		), tf AS (
			SELECT d.id, d.len, l.lexeme, cardinality(l.positions)::float8 AS f
			FROM docs d
			CROSS JOIN LATERAL unnest(d.tsv) AS l
			JOIN terms t ON t.lexeme = l.lexeme
		), df AS (
			SELECT lexeme, count(*)::float8 AS n FROM tf GROUP BY lexeme
		), scored AS (
			SELECT tf.id, sum(
				ln(1 + (stats.n - df.n + 0.5) / (df.n + 0.5))
				* tf.f * 2.2 / (tf.f + 1.2 * (0.25 + 0.75 * tf.len / stats.avg_len))
			) AS score
			FROM tf JOIN df ON df.lexeme = tf.lexeme CROSS JOIN stats
			GROUP BY tf.id
		)
		SELECT c.id, c.paper_id, c.seq, COALESCE(c.section_path,''), COALESCE(c.heading,''),
		       c.content, c.token_count, c.content_hash, scored.score
		FROM scored JOIN paper_chunks c ON c.id = scored.id
		ORDER BY scored.score DESC, c.seq
		LIMIT $3`, paperID, query, k)
	if err != nil {
		return nil, fmt.Errorf("keyword search: %w", err)
	}
	return scanRetrieved(rows)
}

// ListLeadingChunks returns the first k chunks of a paper in sequence order for fallback context.
func (s *AIStore) ListLeadingChunks(ctx context.Context, paperID uuid.UUID, k int) ([]ai.RetrievedChunk, error) {
	if k <= 0 {
		k = 8
	}
	rows, err := s.pool.Query(ctx, `
		SELECT id, paper_id, seq, COALESCE(section_path,''), COALESCE(heading,''),
		       content, token_count, content_hash, 1.0 AS score
		FROM paper_chunks
		WHERE paper_id = $1
		ORDER BY seq ASC
		LIMIT $2`, paperID, k)
	if err != nil {
		return nil, fmt.Errorf("list leading chunks: %w", err)
	}
	return scanRetrieved(rows)
}

// ListChunksBySeq returns the chunks of a paper with the given sequence numbers.
func (s *AIStore) ListChunksBySeq(ctx context.Context, paperID uuid.UUID, seqs []int) ([]ai.RetrievedChunk, error) {
	if len(seqs) == 0 {
		return nil, nil
	}
	ids := make([]int32, len(seqs))
	for i, q := range seqs {
		ids[i] = int32(q)
	}
	rows, err := s.pool.Query(ctx, `
		SELECT id, paper_id, seq, COALESCE(section_path,''), COALESCE(heading,''),
		       content, token_count, content_hash, 1.0 AS score
		FROM paper_chunks
		WHERE paper_id = $1 AND seq = ANY($2)
		ORDER BY seq ASC`, paperID, ids)
	if err != nil {
		return nil, fmt.Errorf("list chunks by seq: %w", err)
	}
	return scanRetrieved(rows)
}

func scanRetrieved(rows pgx.Rows) ([]ai.RetrievedChunk, error) {
	defer rows.Close()
	var out []ai.RetrievedChunk
	for rows.Next() {
		var rc ai.RetrievedChunk
		if err := rows.Scan(&rc.ID, &rc.PaperID, &rc.Seq, &rc.SectionPath,
			&rc.Heading, &rc.Content, &rc.TokenCount, &rc.ContentHash, &rc.Score); err != nil {
			return nil, err
		}
		out = append(out, rc)
	}
	return out, rows.Err()
}

// pgvectorLiteral renders a float vector as pgvector text input.
func pgvectorLiteral(v []float32) string {
	var b strings.Builder
	b.WriteByte('[')
	for i, x := range v {
		if i > 0 {
			b.WriteByte(',')
		}
		fmt.Fprintf(&b, "%g", x)
	}
	b.WriteByte(']')
	return b.String()
}

// ---- chat -------------------------------------------------------------------

// CreateSession inserts a single-paper, comparison, or collection chat session.
func (s *AIStore) CreateSession(ctx context.Context, in ai.NewSessionInput) (ai.Session, error) {
	sType := in.SessionType
	if sType == "" {
		if in.CollectionID != uuid.Nil {
			sType = "collection"
		} else if len(in.ComparePaperIDs) >= 2 {
			sType = "comparison"
		} else {
			sType = "single_paper"
		}
	}

	var paperIDParam *uuid.UUID
	if in.PaperID != uuid.Nil {
		paperIDParam = &in.PaperID
	}
	var colIDParam *uuid.UUID
	if in.CollectionID != uuid.Nil {
		colIDParam = &in.CollectionID
	}
	compareIDs := in.ComparePaperIDs
	if compareIDs == nil {
		compareIDs = []uuid.UUID{}
	}

	row := s.pool.QueryRow(ctx, `
		INSERT INTO chat_sessions (id, user_id, session_type, paper_id, collection_id, compare_paper_ids, title)
		VALUES ($1, $2, $3, $4, $5, $6, NULLIF($7,''))
		RETURNING id, session_type, COALESCE(paper_id, '00000000-0000-0000-0000-000000000000'::uuid),
		          COALESCE(collection_id, '00000000-0000-0000-0000-000000000000'::uuid),
		          compare_paper_ids, user_id, COALESCE(title,''), message_count, last_message_at, created_at`,
		uuid.New(), in.UserID, sType, paperIDParam, colIDParam, compareIDs, in.Title)

	var sess ai.Session
	err := row.Scan(&sess.ID, &sess.SessionType, &sess.PaperID, &sess.CollectionID,
		&sess.ComparePaperIDs, &sess.UserID, &sess.Title,
		&sess.MessageCount, &sess.LastMessageAt, &sess.CreatedAt)
	if err != nil {
		return ai.Session{}, fmt.Errorf("create chat session: %w", err)
	}
	return sess, nil
}

// GetSession loads one session header.
func (s *AIStore) GetSession(ctx context.Context, id uuid.UUID) (ai.Session, error) {
	row := s.pool.QueryRow(ctx, `
		SELECT id, session_type, COALESCE(paper_id, '00000000-0000-0000-0000-000000000000'::uuid),
		       COALESCE(collection_id, '00000000-0000-0000-0000-000000000000'::uuid),
		       compare_paper_ids, user_id, COALESCE(title,''), message_count, last_message_at, created_at
		FROM chat_sessions WHERE id = $1`, id)
	var sess ai.Session
	err := row.Scan(&sess.ID, &sess.SessionType, &sess.PaperID, &sess.CollectionID,
		&sess.ComparePaperIDs, &sess.UserID, &sess.Title,
		&sess.MessageCount, &sess.LastMessageAt, &sess.CreatedAt)
	if errors.Is(err, pgx.ErrNoRows) {
		return ai.Session{}, ai.ErrNotFound
	}
	if err != nil {
		return ai.Session{}, fmt.Errorf("get chat session: %w", err)
	}
	return sess, nil
}

// ListMessages returns the most recent messages of a session, oldest-first.
func (s *AIStore) ListMessages(ctx context.Context, sessionID uuid.UUID, limit int) ([]ai.Message, error) {
	if limit <= 0 || limit > 500 {
		limit = 200
	}
	rows, err := s.pool.Query(ctx, `
		SELECT id, session_id, role::text, content, citations::text,
		       COALESCE(model_id,''), COALESCE(token_usage::text,'{}'), created_at
		FROM (
			SELECT * FROM chat_messages WHERE session_id = $1
			ORDER BY created_at DESC LIMIT $2
		) recent ORDER BY created_at`,
		sessionID, limit)
	if err != nil {
		return nil, fmt.Errorf("list messages: %w", err)
	}
	defer rows.Close()

	var out []ai.Message
	for rows.Next() {
		m, scanErr := scanMessage(rows)
		if scanErr != nil {
			return nil, scanErr
		}
		out = append(out, m)
	}
	return out, rows.Err()
}

type rowScanner interface{ Scan(dest ...any) error }

func scanMessage(row rowScanner) (ai.Message, error) {
	var m ai.Message
	var citationsJSON, usageJSON string
	if err := row.Scan(&m.ID, &m.SessionID, &m.Role, &m.Content,
		&citationsJSON, &m.ModelID, &usageJSON, &m.CreatedAt); err != nil {
		return ai.Message{}, err
	}
	if citationsJSON != "" && citationsJSON != "[]" {
		_ = json.Unmarshal([]byte(citationsJSON), &m.Citations)
	}
	if usageJSON != "" {
		_ = json.Unmarshal([]byte(usageJSON), &m.TokenUsage)
	}
	return m, nil
}

// AppendMessage stores one turn and bumps the session counters atomically.
func (s *AIStore) AppendMessage(ctx context.Context, m ai.Message) (ai.Message, error) {
	citations, err := json.Marshal(m.Citations)
	if err != nil {
		return ai.Message{}, fmt.Errorf("encode citations: %w", err)
	}
	usage, err := json.Marshal(m.TokenUsage)
	if err != nil {
		return ai.Message{}, fmt.Errorf("encode token usage: %w", err)
	}

	row := s.pool.QueryRow(ctx, `
		WITH ins AS (
			INSERT INTO chat_messages (id, session_id, role, content, citations, model_id, token_usage)
			VALUES ($1, $2, $3, $4, $5::jsonb, NULLIF($6,''), $7::jsonb)
			RETURNING id, session_id, role::text, content, citations::text,
			          COALESCE(model_id,'') AS model_id, COALESCE(token_usage::text,'{}') AS token_usage, created_at
		), bump AS (
			UPDATE chat_sessions SET
				message_count = message_count + 1,
				last_message_at = now()
			WHERE id = $2
		)
		SELECT id, session_id, role, content, citations, model_id, token_usage, created_at FROM ins`,
		uuid.New(), m.SessionID, string(m.Role), m.Content, string(citations),
		m.ModelID, string(usage))

	msg, err := scanMessage(row)
	if err != nil {
		return ai.Message{}, fmt.Errorf("append message: %w", err)
	}
	return msg, nil
}
