# nidhi — Claude Code Instructions

> **Core rule**: this file is **preferences, process, and procedures** — durable rules that
> change rarely. Volatile state (current version, module line counts, port progress, test
> counts) lives in `VERSION`, `CHANGELOG.md`, and `docs/port/01-PLAN.md`. Do not inline state here.

## Project Identity

**nidhi** (Sanskrit: *treasure*) — the **sample playback engine** for AGNOS. Cyrius port of the
Rust 1.1.0 crate. The oracle (`rust-old/`, 7180 lines) was retired in 2.0.4 — see below.

- **Type**: Port (Rust → Cyrius), flat library
- **License**: GPL-3.0-only
- **Language**: Cyrius (toolchain pinned in `cyrius.cyml [package].cyrius`)
- **Version**: `VERSION` at the project root is the source of truth — do not inline the number here
- **Standards**: [First-Party Standards](https://github.com/MacCracken/agnosticos/blob/main/docs/development/applications/first-party-standards.md) · [First-Party Documentation](https://github.com/MacCracken/agnosticos/blob/main/docs/development/applications/first-party-documentation.md)

## Goal

nidhi OWNS sample playback in the AGNOS audio stack: key/velocity zones, loop modes, crossfades,
per-zone filters/envelopes/LFOs, time-stretching, and SFZ/SF2 import — a polyphonic sampler engine
consumed by **dhvani** (audio engine) and thereby **shruti** (DAW), replacing
`shruti-instruments::sampler`. It leans on **naad** for DSP so it stays a thin, correct sampler.

## Dependencies

Declared in `cyrius.cyml [deps.*]` (git + tag + `dist/*.cyr` bundle), resolved by `cyrius deps`:

- **naad** (2.3.6) — DSP: SVF/biquad filters, ADSR, LFOs, effects, voice management, interpolation,
  onset/normalize helpers. **Use naad fully** — do not reimplement DSP naad already provides.
- **shravan** (2.12.11) — audio codecs (WAV decode/encode + streaming), behind the `io` module. It
  declares its own bayan (the JSON-only bundle), so nidhi does not list the `bayan` stdlib leaf:
  listing it links the full bayan instead.
- **sankoch** (2.10.2) — compression, shravan's dep; the copy the 6.7.24 snapshot bundles. Kept above
  `[deps.shravan]` in `cyrius.cyml`: both define a global `detect_format`, deps are prepended in
  manifest order, and every call binds the last definition since cyrius 6.6.20. Since shravan 2.9.2
  only a direct `detect_format` caller sees the order (`tests/io.tcyr` pins it); decoding does not.
- **hisab** (3.6.0) — math (pulled transitively by naad; also directly available).

## Quick Start

```sh
cyrius deps                                     # resolve stdlib + naad/shravan/hisab bundles
cyrius build programs/smoke.cyr build/nidhi-smoke   # build the [build].entry (smoke, proves the chain links)
cyrius test                                     # run every tests/*.tcyr
cyrius test tests                               # same, explicit dir
cyrius bench tests/nidhi.bcyr                   # run the parity benchmarks
cyrius fuzz                                     # run fuzz/*.fcyr never-crash harnesses
cyrius distlib                                  # rebuild dist/nidhi.cyr (the consumer bundle)
```

nidhi is a **library** (hisab-style layout), not a binary: `[build].entry` is
`programs/smoke.cyr` (a minimal build-chain smoke test); the real code is the `[lib].modules`
list, bundled into `dist/nidhi.cyr` for consumers via `cyrius distlib`.

## Module structure (`src/*.cyr`, dependency order)

`error` → `f64_util` → `loop_mode` → `envelope` (naad ADSR) → `zone` → `sample` → `instrument`
→ `capture` → `stretch` → `effect_chain` (naad effects) → `io` (shravan WAV) → `sf2` (RIFF parser)
→ `sfz` (text parser) → `engine` (voice mgmt + render loop; depends on all above + naad).

Modules are **self-contained**: NO `include` between `src/*.cyr` files; stdlib auto-resolves from
`[deps].stdlib`; first-party deps are `include "lib/hisab.cyr"` / `lib/goonj.cyr` / `lib/naad.cyr`
/ `lib/shravan.cyr` in the tests/bench/fuzz files (dependency order). The bundle concatenates
`[lib].modules` in order.

## Port conventions (durable)

- **The correctness bar is still "matches what Rust did"** — but `rust-old/` is no longer in the
  working tree (removed 2.0.4, after a full port-coverage audit: 293/328 public items ported, no
  falsifiable symbol-level gap). Cross-check against, in order:
  1. `tests/golden.tcyr` — 43 assertions against values captured from a live oracle build
     (`tests/golden-oracle.txt`): stretch values, WSOLA/OLA interiors, `.round()` ties,
     `detect_loop_points` ordering.
  2. `git show <rev>:rust-old/src/<mod>.rs` — the full Rust source is in git history forever.
     `git log --all -- rust-old/` finds the revisions.
  3. [`docs/port/oracle-build-identity.md`](docs/port/oracle-build-identity.md) — the exact
     dependency versions and rustc the oracle was built with. **The oracle linked naad 1.2.5**,
     a different major version from the naad the port links today; any "did Rust really do X?"
     question must be answered against 1.2.5.
  To re-derive golden vectors, restore the crate from git and build a throwaway crate that
  depends on it **by path** — never modify a restored oracle tree.
- **Parity = feature-set, not behavioral clone** — reproduce capabilities (same benchmarks), but
  take cleaner routes where naad/Cyrius idioms offer them. Behavior tracks naad (== Rust std path).
- **Samples/floats are f64** — nidhi uses no `f32`; every Rust `f32` is an f64 bit-pattern via
  `f64_add/mul/div/...`, `f64_from(int)` / `f64_to(bits)` (truncates). Matches naad/shravan.
- **Symbols are `n_`/`N`-prefixed** (`NSample`, `n_zone_new`) to avoid collisions in the flat
  concatenated bundle namespace.
- **Errors are negative integer codes** (naad/hisab convention).
- **Serde is NOT ported** — `#derive` in `src/` is 100% `accessors`. The Rust crate derived
  `Serialize + Deserialize` on every public type; the port dropped it and four documents
  (including this one) claimed otherwise until 2.0.6. See
  [ADR 0003](docs/adr/0003-serde-is-not-ported.md).
- **Comments go above a `struct`, not inside its body** (house style: they broke older parsers,
  though cyrius 6.7.24 accepts them).
- **Test a length in f64 BEFORE `f64_to`.** The cast has saturated since cyrius 6.6.8, so a floor
  such as `if (n < 1)` no longer catches an overflow. Compare against `VEC_CAP_MAX` first
  (naad ADR-0004); `delay_len_overflows` does it for delays.
- Playback accuracy over speed; sample-accurate loop points and crossfades.

## Testing / benchmarking

- Tests: `tests/*.tcyr` (assert / assert_eq / test_group / assert_summary). Every module has a
  suite porting the Rust `#[cfg(test)]` cases as parity checks.
- Benchmarks: `tests/nidhi.bcyr` reproduces the 7 Rust criterion benchmarks; results in
  `BENCHMARKS.md` + `docs/benchmarks-rust-v-cyrius.md`, series in `bench-history.csv`.
- Fuzz: `fuzz/fuzz_sf2.fcyr` + `fuzz/fuzz_sfz.fcyr` (small random/mutated inputs) and
  `fuzz/guard_sf2.fcyr` + `fuzz/guard_sfz.fcyr` (each input against a `PROT_NONE` page, so a read
  past the end faults). Parsers must return an error code, never crash, on any input.
- A constructor returns 0 on a refused `alloc`, never writes through it, and a builder passes a 0
  or an error code through. `tests/alloc_refused.tcyr` refuses each allocation in turn; add a
  case there for every new constructor.
- Never claim a perf win without before/after numbers in `bench-history.csv`.
- A pin bump regenerates `lib/` from empty: `rm -rf lib cyrius.lock`, `mkdir lib`,
  `cyrius lib sync`, `cyrius deps`. Over an old tree `cyrius deps` keeps stale leaves and old lock
  lines, and `--verify` still passes. Then run `cyrius distlib --all`. A green suite does not clear
  a pin bump; drive extreme inputs through both toolchains and compare.

## Rules (Hard Constraints)

- **Do not commit or push** — the user handles all git operations
- **Never use `gh` CLI** — use `curl` to the GitHub API if needed
- Do not skip tests before claiming changes work
- Do not modify `lib/` files (vendored stdlib / dep bundles, regenerated by `cyrius deps`)
- Do not hardcode toolchain versions in CI YAML — `cyrius = "X.Y.Z"` in `cyrius.cyml` is the source of truth
- Do not add unnecessary dependencies

## Documentation

- [`docs/port/01-PLAN.md`](docs/port/01-PLAN.md) — the port plan, locked decisions, status, and Cyrius gotchas
- [`docs/port/`](docs/port/) — per-module port specs + language/stdlib/dep briefs (10–26)
- [`BENCHMARKS.md`](BENCHMARKS.md) · [`docs/benchmarks-rust-v-cyrius.md`](docs/benchmarks-rust-v-cyrius.md) — perf
- [`docs/adr/`](docs/adr/) — Architecture Decision Records (*why X over Y?*)
