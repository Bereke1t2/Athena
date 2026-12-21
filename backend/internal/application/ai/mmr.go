package ai

import (
	"strings"
	"unicode"

	domainai "athena/backend/internal/domain/ai"
)

const defaultMMRLambda = 0.7

func tokenSet(s string) map[string]struct{} {
	out := map[string]struct{}{}
	for _, w := range strings.FieldsFunc(strings.ToLower(s), func(r rune) bool {
		return !unicode.IsLetter(r) && !unicode.IsDigit(r)
	}) {
		if len(w) >= 3 {
			out[w] = struct{}{}
		}
	}
	return out
}

func jaccard(a, b map[string]struct{}) float64 {
	if len(a) == 0 || len(b) == 0 {
		return 0
	}
	inter := 0
	for w := range a {
		if _, ok := b[w]; ok {
			inter++
		}
	}
	union := len(a) + len(b) - inter
	return float64(inter) / float64(union)
}

func chunkSimilarity(a, b domainai.RetrievedChunk, sa, sb map[string]struct{}) float64 {
	j := jaccard(sa, sb)
	d := a.Seq - b.Seq
	if d < 0 {
		d = -d
	}
	if a.PaperID == b.PaperID && d <= 1 && j > 0.5 {
		return 1
	}
	return j
}

// selectMMR picks k chunks balancing fused score against redundancy with
// already-picked chunks. cands must be sorted by descending score.
func selectMMR(cands []domainai.RetrievedChunk, k int, lambda float64) []domainai.RetrievedChunk {
	if k <= 0 || len(cands) == 0 {
		return nil
	}
	if k >= len(cands) || lambda >= 1 {
		if k > len(cands) {
			k = len(cands)
		}
		return append([]domainai.RetrievedChunk(nil), cands[:k]...)
	}
	maxS := cands[0].Score
	for _, c := range cands {
		if c.Score > maxS {
			maxS = c.Score
		}
	}
	norm := func(s float64) float64 {
		if maxS <= 0 {
			return 1
		}
		return s / maxS
	}
	sets := make([]map[string]struct{}, len(cands))
	for i, c := range cands {
		sets[i] = tokenSet(c.Content)
	}
	used := make([]bool, len(cands))
	var picked []int
	for len(picked) < k {
		best, bestVal := -1, 0.0
		for i := range cands {
			if used[i] {
				continue
			}
			maxSim := 0.0
			for _, p := range picked {
				if s := chunkSimilarity(cands[i], cands[p], sets[i], sets[p]); s > maxSim {
					maxSim = s
				}
			}
			val := lambda*norm(cands[i].Score) - (1-lambda)*maxSim
			if best == -1 || val > bestVal {
				best, bestVal = i, val
			}
		}
		used[best] = true
		picked = append(picked, best)
	}
	out := make([]domainai.RetrievedChunk, 0, k)
	for _, p := range picked {
		out = append(out, cands[p])
	}
	return out
}
