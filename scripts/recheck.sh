#!/usr/bin/env bash
# Run on a disposable Linux machine with the listed prerequisites.
set -euo pipefail
case "${1:-}" in
    NumberFieldBSD|StrongBSD) target="$1" ;;
    *) echo "Usage: bash scripts/recheck.sh NumberFieldBSD|StrongBSD" >&2; exit 2 ;;
esac
repo=$(cd "$(dirname "$0")/.." && pwd)
export ELAN_TOOLCHAIN=leanprover/lean4:v4.34.1
export LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-32}" LEAN_ABORT_ON_PANIC=1
export COMPARATOR_LEAN4EXPORT="$(command -v lean4export)"
export COMPARATOR_LANDRUN="$(command -v landrun)"
cmpbin=$(command -v comparator)
for f in "$cmpbin" "$COMPARATOR_LANDRUN" "$COMPARATOR_LEAN4EXPORT"; do test -x "$f"; done
work=$(mktemp -d "$PWD/recheck-$target-XXXXXXXX")
echo "Working directory: $work"
cd "$work"
rev=0364b3e06d1c3b91010358658966a9ae79491f15
git init -q math
git -C math fetch --depth 1 https://github.com/openai/math.git "$rev"
git -C math checkout -q --detach FETCH_HEAD
test "$(git -C math rev-parse HEAD)" = "$rev"
for p in 0001-support-opacity.patch 0002-local-field-conversions.patch; do
    curl --fail --location --retry 3 "https://math.mit.edu/~drew/full-bsd/patches/$p" -o "$p"
done
sha256sum -c "$repo/patches.sha256"
cd math
git apply ../0001-support-opacity.patch ../0002-local-field-conversions.patch
git diff --exit-code HEAD -- lean/ComparatorChallenges
cd lean
ulimit -s 262144
lean --version
lake update
test "$(git -C .lake/packages/mathlib rev-parse HEAD)" = d13f23b723b8a846827a245b89c10fc7d3f11612
lake exe cache get
sha256sum "$cmpbin" "$COMPARATOR_LEAN4EXPORT" "$COMPARATOR_LANDRUN" "ComparatorChallenges/$target.json"
time lake env "$cmpbin" "ComparatorChallenges/$target.json" 2>&1 | tee "$work/check.log"
grep -Fxq 'Lean default kernel accepts the solution' "$work/check.log"
grep -Fxq 'Your solution is okay!' "$work/check.log"
echo "PASS $target"
