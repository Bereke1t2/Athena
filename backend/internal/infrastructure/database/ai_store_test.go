package database_test

import (
	"context"
	"fmt"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	domainai "athena/backend/internal/domain/ai"
	"athena/backend/internal/infrastructure/database"
	"athena/backend/migrations"
)

// testPool migrates a throwaway database on the server named by
// ATHENA_TEST_DATABASE_URL and drops it afterwards. Existing data on that
// server is never touched.
func testPool(t *testing.T) *pgxpool.Pool {
	t.Helper()
	base := os.Getenv("ATHENA_TEST_DATABASE_URL")
	if base == "" {
		t.Skip("ATHENA_TEST_DATABASE_URL not set")
	}
	ctx := context.Background()
	admin, err := pgx.Connect(ctx, base)
	require.NoError(t, err)
	name := "athena_test_" + strings.ReplaceAll(uuid.NewString(), "-", "")
	_, err = admin.Exec(ctx, "CREATE DATABASE "+name)
	require.NoError(t, err)

	u, err := url.Parse(base)
	require.NoError(t, err)
	u.Path = "/" + name
	t.Cleanup(func() {
		_, derr := admin.Exec(ctx, "DROP DATABASE "+name+" WITH (FORCE)")
		assert.NoError(t, derr)
		_ = admin.Close(ctx)
	})
	require.NoError(t, migrations.Apply(ctx, u.String()))
	pool, err := pgxpool.New(ctx, u.String())
	require.NoError(t, err)
	t.Cleanup(pool.Close)
	return pool
}

func insertPaper(t *testing.T, pool *pgxpool.Pool) uuid.UUID {
	t.Helper()
	id := uuid.New()
	_, err := pool.Exec(context.Background(), `
		INSERT INTO papers (id, title, title_normalized, fingerprint)
		VALUES ($1, 'Test paper', 'test paper', $2)`, id, id.String())
	require.NoError(t, err)
	return id
}

func chunk(seq int, content string) domainai.Chunk {
	return domainai.Chunk{Seq: seq, Content: content,
		TokenCount: len(content) / 4, ContentHash: fmt.Sprintf("h%d", seq)}
}

func TestAIStore_SearchKeywordMatchesNaturalQuestions(t *testing.T) {
	pool := testPool(t)
	store := database.NewAIStore(pool)
	ctx := context.Background()
	paper := insertPaper(t, pool)
	require.NoError(t, store.ReplaceChunks(ctx, paper, []domainai.Chunk{
		chunk(0, "The study introduces the model and the study design."),
		chunk(1, "A key limitation is the small sample size of the study."),
		chunk(2, "Funding was provided by the national agency."),
	}, nil, ""))

	got, err := store.SearchKeyword(ctx, paper, "What are the main limitations that the authors of this study mention?", 5)
	require.NoError(t, err)
	require.Len(t, got, 2)
	assert.Equal(t, 1, got[0].Seq, "the rare term must outrank the common one")

	for _, q := range []string{"", "the of and", `"quo'ted" & | ! (x`} {
		got, err := store.SearchKeyword(ctx, paper, q, 5)
		require.NoError(t, err, q)
		assert.Empty(t, got, q)
	}
}

func TestAIStore_ListMessagesReturnsNewestInOrder(t *testing.T) {
	pool := testPool(t)
	store := database.NewAIStore(pool)
	ctx := context.Background()
	sess, err := store.CreateSession(ctx, domainai.NewSessionInput{PaperID: insertPaper(t, pool)})
	require.NoError(t, err)
	for i := range 6 {
		_, err := store.AppendMessage(ctx, domainai.Message{
			SessionID: sess.ID, Role: domainai.RoleUser, Content: fmt.Sprintf("m%d", i)})
		require.NoError(t, err)
		time.Sleep(time.Millisecond)
	}
	msgs, err := store.ListMessages(ctx, sess.ID, 3)
	require.NoError(t, err)
	var got []string
	for _, m := range msgs {
		got = append(got, m.Content)
	}
	assert.Equal(t, []string{"m3", "m4", "m5"}, got)
}
