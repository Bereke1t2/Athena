package rageval

import (
	"context"
	"testing"
)

func TestRAGEval(t *testing.T) {
	g, err := LoadGolden("testdata/golden.json")
	if err != nil {
		t.Fatal(err)
	}
	cases := []struct {
		name  string
		opt   Options
		floor float64
	}{
		{"keyword", Options{K: 8}, 0.90},
		{"hybrid-hash", Options{K: 8, Embedder: HashEmbedder{Dim: 512}}, 0.80},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			rep, err := Run(context.Background(), g, tc.opt)
			if err != nil {
				t.Fatal(err)
			}
			t.Log("\n" + rep.Table())
			if rep.RecallAtK < tc.floor {
				t.Fatalf("recall@%d %.3f below floor %.2f", rep.K, rep.RecallAtK, tc.floor)
			}
		})
	}
}

func TestRAGEvalReportK3AndK8(t *testing.T) {
	g, err := LoadGolden("testdata/golden.json")
	if err != nil {
		t.Fatal(err)
	}
	for _, k := range []int{3, 8} {
		for _, emb := range []bool{false, true} {
			opt := Options{K: k}
			if emb {
				opt.Embedder = HashEmbedder{Dim: 512}
			}
			rep, err := Run(context.Background(), g, opt)
			if err != nil {
				t.Fatal(err)
			}
			t.Log("\n" + rep.Table())
		}
	}
}
