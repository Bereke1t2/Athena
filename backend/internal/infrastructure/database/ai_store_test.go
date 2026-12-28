package database_test

import (
	"context"
	"net/url"
	"os"
	"strings"
	"testing"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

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
