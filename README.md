# Full BSD verification in Lean

On December 29, 2026, I ran Comparator on two challenges from [OpenAI’s Family 387](https://github.com/openai/math/blob/0364b3e06d1c3b91010358658966a9ae79491f15/lean/docs/387.md) on my Ubuntu server. **Lean’s default kernel accepted both patched solutions.** Comparator reported success and both commands exited with code 0.

| Challenge | Comparator | Lake jobs | Wall time | Peak recorded VmHWM | Max sampled swap | Evidence |
|---|---|---:|---:|---:|---:|---|
| [NumberFieldBSD](verification/NumberFieldBSD/verdict.log) | PASS | 21,781 | 5h 18m 35.928s | 27.90 GiB | 0.00 GiB | [Results](verification/NumberFieldBSD/result.json) · [CSV](verification/NumberFieldBSD/comparator-memory.csv) |
| [StrongBSD](verification/StrongBSD/verdict.log) | PASS | 24,446 | 5h 12m 22.681s | 56.60 GiB | 0.00 GiB | [Results](verification/StrongBSD/result.json) · [CSV](verification/StrongBSD/comparator-memory.csv) |

## What I checked

- [NumberFieldBSD](https://github.com/openai/math/blob/0364b3e06d1c3b91010358658966a9ae79491f15/lean/ComparatorChallenges/NumberFieldBSD.lean) covers abelian varieties over number fields. The theorem is `OAI.AlgebraicGeometry.AbelianVariety.birchSwinnertonDyer`.
- [StrongBSD](https://github.com/openai/math/blob/0364b3e06d1c3b91010358658966a9ae79491f15/lean/ComparatorChallenges/StrongBSD.lean) covers elliptic curves over the rationals given by a global minimal Weierstrass equation. The theorem is `OAI.NumberTheory.EllipticCurve.BSD.strong_bsd`.

I applied the [two author patches published by Andrew Sutherland](https://math.mit.edu/~drew/full-bsd/) to [OpenAI’s commit](https://github.com/openai/math/commit/0364b3e06d1c3b91010358658966a9ae79491f15) `0364b3e06d1c3b91010358658966a9ae79491f15`. The patches changed six solution files and left the challenge files unchanged. [Patch checksums](patches.sha256) identify the inputs. My archived combined diff has SHA-256 `31fba8c99d5749f62e2b0c6531dd049dafb4676b96023396e6eea0a89912c915`.

The challenge configurations allow `propext`, `Classical.choice` and `Quot.sound`. Both disable Nanoda. These results cover two formal statements under those settings. I have not included independent kernel checks, a review of the mathematical definitions, or verdicts on the other nine challenges.

## What changed after patching

I stopped the original unpatched NumberFieldBSD run after about 21 hours and 40 minutes under heavy paging. It had finished compiling. The final process snapshot showed about 223 GiB resident and 129 GiB swapped. **The original run has no Comparator verdict.** Its shell printed an exit status of zero during shutdown, which by itself cannot establish acceptance.

![Comparator RSS over elapsed process time for the two patched runs](benchmarks/memory.svg)

The StrongBSD memory spike subsided before the run ended. The graph plots process RSS at roughly one-minute intervals. The table uses the largest recorded process high-water mark, which can catch peaks between samples. Sampling started after launch and ended before process exit. A zero swap reading refers to the sampled Comparator process only.

Wall time is the shell’s `real` measurement for the entire Comparator invocation, including builds and export. StrongBSD reused artifacts from NumberFieldBSD. Lake job counts include reused work. CPU counters in each CSV cover the Comparator process only. The two wall times therefore measure different build conditions.

## Environment and evidence

- Ubuntu 22.04 on two Intel Xeon E5-2695 v4 CPUs, 72 logical CPUs, 256 GB installed RAM and NVMe storage.
- Lean 4.34.1, Mathlib `d13f23b723b8a846827a245b89c10fc7d3f11612`, 32 Lean threads and a 256 MiB stack limit.
- I ran the builds and checks on one machine as root under systemd with private networking and a restricted filesystem. This differs from the separate build and check machines in [Sutherland’s report](https://math.mit.edu/~drew/full-bsd/).
- Each verdict log contains selected lines in their original order. Each result file records SHA-256 hashes of the private source log and CSV, the archived diff, the challenge configuration and the verification tools. Published CSVs use standardized headers. The [manifest](SHA256SUMS) hashes the distributed files.

## Repeat a check

First verify the published files from this repository’s root.

```bash
sha256sum -c SHA256SUMS
```

To run the checks yourself, use a disposable Linux environment with Git, curl, Elan, Lean 4.34.1 and compatible versions of [Comparator](https://github.com/leanprover/comparator), lean4export and landrun on PATH. Review [the script](scripts/recheck.sh) first. Each invocation downloads the pinned source and dependencies into a new directory, checks both patches and runs one target. The script uses the installed tools and prints their hashes for comparison. It does not recreate the original systemd isolation or reuse the first run’s build cache.

```bash
bash scripts/recheck.sh NumberFieldBSD
bash scripts/recheck.sh StrongBSD
```

The proof sources and challenge files are maintained in [openai/math](https://github.com/openai/math). See also [Michael Rubinstein’s verification record](https://mrubinst.github.io/openai-bsd-lean-check/).
