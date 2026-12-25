# nidhi benchmarks — Cyrius vs Rust

The Cyrius port reproduces the 7 Rust Criterion benchmarks (`rust-old/benches/benchmarks.rs`)
as `tests/nidhi.bcyr`, measuring the **same operations** so the two implementations can be
compared head-to-head.

## Run

```sh
# Cyrius port:
cyrius bench tests/nidhi.bcyr

# Rust original: NOT reproducible from the working tree -- rust-old/ was retired in 2.0.4.
# Its numbers survive in bench-history-rust.csv. To re-measure, restore the crate from git
# history and see docs/port/oracle-build-identity.md for the exact deps and rustc.
#   git log --all -- rust-old/            # find the last revision that had it
```

Cyrius batches N iterations between one `clock_gettime` pair and reports the per-iteration
average (`bench_batch_start` → tight loop → `bench_batch_stop(N)` → `bench_report`). Criterion
reports a statistical estimate per call. Compare the **per-operation** figures.

## Cyrius current (toolchain 6.7.24, x86_64 Linux, 2026-12-25, nidhi 2.3.1)

naad 2.3.6 · shravan 2.12.7 · hisab 3.6.0. Three trees, 24 rounds each in a rotating order, minimum
per tree. The middle column is 2.3.0's `src/` on 2.3.1's toolchain and dependencies.

⚠ **The machine was heavily loaded** (load average 32 on 16 threads), so read the columns against each
other and not against the sections below: the same 2.3.0 binary took about twice what it takes there.
The counters are steadier than the clock. For the whole program, in user mode:

| Tree | Instructions | Cycles |
|---|---|---|
| 2.3.0 on 6.7.18 | 15.12 billion | 5.74 billion |
| 2.3.0's `src/`, 6.7.24 and new dependencies | 9.05 billion | 3.51 billion |
| 2.3.1 | 9.05 billion | 3.36 billion |

| Benchmark | 2.3.0 | 2.3.0 src, 6.7.24 | 2.3.1 | toolchain and deps | net | 2.3.1 faster in |
|---|---|---|---|---|---|---|
| `voice_count_scaling/1` | 1.07 µs | 645 ns | 656 ns | -39.7 % | -38.6 % | 21 of 24 |
| `voice_count_scaling/4` | 1.88 µs | 1.08 µs | 956 ns | -42.7 % | -49.1 % | 23 of 24 |
| `voice_count_scaling/8` | 3.03 µs | 1.70 µs | 1.65 µs | -44.1 % | -45.6 % | 23 of 24 |
| `voice_count_scaling/16` | 5.25 µs | 2.82 µs | 2.63 µs | -46.2 % | -49.9 % | 23 of 24 |
| `voice_count_scaling/32` | 9.31 µs | 5.11 µs | 4.96 µs | -45.2 % | -46.8 % | 23 of 24 |
| `voice_count_scaling/64` | 17.48 µs | 9.48 µs | 9.14 µs | -45.8 % | -47.7 % | 23 of 24 |
| `fill_buffer_stereo/1` | 490.04 µs | 342.76 µs | 336.47 µs | -30.1 % | -31.3 % | 22 of 24 |
| `fill_buffer_stereo/8` | 1.410 ms | 871.32 µs | 820.51 µs | -38.2 % | -41.8 % | 24 of 24 |
| `fill_buffer_stereo/16` | 2.464 ms | 1.474 ms | 1.427 ms | -40.2 % | -42.1 % | 24 of 24 |
| `fill_buffer_per_sample/1` | 494.69 µs | 342.26 µs | 336.14 µs | -30.8 % | -32.1 % | 23 of 24 |
| `fill_buffer_per_sample/8` | 1.457 ms | 873.45 µs | 842.96 µs | -40.1 % | -42.1 % | 24 of 24 |
| `fill_buffer_per_sample/16` | 2.588 ms | 1.471 ms | 1.366 ms | -43.2 % | -47.2 % | 24 of 24 |
| `interpolation_cubic` | 73 ns | 37 ns | 37 ns | -49.3 % | -49.3 % | 24 of 24 |
| `interpolation_stereo` | 113 ns | 55 ns | 53 ns | -51.3 % | -53.1 % | 24 of 24 |
| `fill_buffer_stereo_filtered_8v` | 2.040 ms | 1.079 ms | 1.018 ms | -47.1 % | -50.1 % | 24 of 24 |
| `fill_buffer_stereo_filtered_hp_8v` | 2.301 ms | 1.214 ms | 1.204 ms | -47.2 % | -47.7 % | 24 of 24 |
| `wsola_1sec_2x` | 504.406 ms | 318.778 ms | 315.227 ms | -36.8 % | -37.5 % | 24 of 24 |

**About 40 % fewer instructions and cycles, all of it from the toolchain.** 2.3.0 with its own
dependencies retires 15.12 billion instructions on cyrius 6.7.18, 12.54 on 6.7.21 and 6.7.22, and 9.07
on 6.7.23 and 6.7.24. nidhi's own changes make no difference that can be seen: the last two trees retire
the same instructions to within 0.003 %, so the few percent between their columns is noise. The output
is byte-identical to 2.3.0's on x86_64.

## Cyrius 2.3.0 (toolchain 6.7.18, x86_64 Linux, 2026-11-18)

Same dependencies as 2.2.2. Two trees, six rounds each in a rotating order, minimum per tree.
2.3.0 changes no render code. Its changes are allocation checks in constructors, lazy SF2 record
reads, the SFZ entry point, and a once-sized Hann window. So this run is a regression check, not
a speed claim.

| Benchmark | 2.2.2 | 2.3.0 | change | 2.3.0 faster in |
|---|---|---|---|---|
| `voice_count_scaling/1` | 519 ns | 514 ns | -1.0 % | 2 of 6 |
| `voice_count_scaling/4` | 897 ns | 884 ns | -1.4 % | 3 of 6 |
| `voice_count_scaling/8` | 1.40 µs | 1.40 µs | -0.1 % | 3 of 6 |
| `voice_count_scaling/16` | 2.41 µs | 2.37 µs | -1.4 % | 6 of 6 |
| `voice_count_scaling/32` | 4.44 µs | 4.37 µs | -1.5 % | 6 of 6 |
| `voice_count_scaling/64` | 8.40 µs | 8.30 µs | -1.2 % | 5 of 6 |
| `fill_buffer_stereo/1` | 270.85 µs | 270.79 µs | -0.0 % | 4 of 6 |
| `fill_buffer_stereo/8` | 720.23 µs | 714.38 µs | -0.8 % | 5 of 6 |
| `fill_buffer_stereo/16` | 1.238 ms | 1.228 ms | -0.8 % | 5 of 6 |
| `fill_buffer_per_sample/1` | 270.12 µs | 269.91 µs | -0.1 % | 3 of 6 |
| `fill_buffer_per_sample/8` | 729.65 µs | 717.99 µs | -1.6 % | 5 of 6 |
| `fill_buffer_per_sample/16` | 1.236 ms | 1.223 ms | -1.1 % | 5 of 6 |
| `interpolation_cubic` | 35 ns | 34 ns | -2.9 % | 3 of 6 |
| `interpolation_stereo` | 57 ns | 56 ns | -1.8 % | 3 of 6 |
| `fill_buffer_stereo_filtered_8v` | 954.19 µs | 900.07 µs | -5.7 % | 6 of 6 |
| `fill_buffer_stereo_filtered_hp_8v` | 1.061 ms | 1.029 ms | -3.0 % | 6 of 6 |
| `wsola_1sec_2x` | 232.410 ms | 232.532 ms | +0.1 % | 3 of 6 |

**Flat.** Render rows run 0 to −1.6 %, interpolation is within the timer's resolution, and WSOLA
is +0.1 %. The two filtered rows are faster in every round, but no code on their path changed, so
that is layout, and not a result to bank. The same 2.2.2 binary measured up to 7.5 % differently
here than in the 2.2.2 section below (the filtered row: 954.19 against 887.62 µs), so compare rows
within one table, never across sessions. The SF2 and SFZ import speed-ups are not on these
benchmarks; the CHANGELOG has them.

## Cyrius 2.2.2 (toolchain 6.7.18, x86_64 Linux, 2026-11-18)

naad 2.3.5 · shravan 2.12.4 · hisab 3.5.0. Three trees, ten rounds each, run in a rotating order in
one session. The machine was not quiet: another session's `fuzz_decode` held one core at 100 %
throughout, and the rotation spreads that load evenly over the three trees. The middle column is
2.2.1's `src/` built against 2.2.2's dependency bundles, which separates the dependency bump from
the sweep. Minimum of ten rounds per tree.

| Benchmark | 2.2.1 | 2.2.1 src, new deps | 2.2.2 | deps | src | net | 2.2.2 faster in |
|---|---|---|---|---|---|---|---|
| `voice_count_scaling/1` | 556 ns | 547 ns | 514 ns | -1.6 % | -6.0 % | -7.6 % | 10 of 10 |
| `voice_count_scaling/4` | 1.02 µs | 1.00 µs | 877 ns | -2.2 % | -12.3 % | -14.2 % | 10 of 10 |
| `voice_count_scaling/8` | 1.67 µs | 1.63 µs | 1.38 µs | -2.4 % | -15.5 % | -17.6 % | 10 of 10 |
| `voice_count_scaling/16` | 2.99 µs | 2.87 µs | 2.33 µs | -4.0 % | -18.7 % | -22.0 % | 10 of 10 |
| `voice_count_scaling/32` | 5.57 µs | 5.33 µs | 4.33 µs | -4.3 % | -18.8 % | -22.2 % | 10 of 10 |
| `voice_count_scaling/64` | 10.73 µs | 10.29 µs | 8.20 µs | -4.1 % | -20.3 % | -23.6 % | 10 of 10 |
| `fill_buffer_stereo/1` | 297.40 µs | 294.20 µs | 261.38 µs | -1.1 % | -11.2 % | -12.1 % | 10 of 10 |
| `fill_buffer_stereo/8` | 944.40 µs | 919.28 µs | 705.83 µs | -2.7 % | -23.2 % | -25.3 % | 10 of 10 |
| `fill_buffer_stereo/16` | 1.684 ms | 1.637 ms | 1.205 ms | -2.8 % | -26.4 % | -28.4 % | 10 of 10 |
| `fill_buffer_per_sample/1` | 296.48 µs | 288.36 µs | 266.27 µs | -2.7 % | -7.7 % | -10.2 % | 10 of 10 |
| `fill_buffer_per_sample/8` | 941.83 µs | 914.50 µs | 703.67 µs | -2.9 % | -23.1 % | -25.3 % | 10 of 10 |
| `fill_buffer_per_sample/16` | 1.674 ms | 1.630 ms | 1.208 ms | -2.6 % | -25.9 % | -27.8 % | 10 of 10 |
| `interpolation_cubic` | 35 ns | 34 ns | 34 ns | -2.9 % | +0.0 % | -2.9 % | 6 of 10 |
| `interpolation_stereo` | 58 ns | 57 ns | 54 ns | -1.7 % | -5.3 % | -6.9 % | 10 of 10 |
| `fill_buffer_stereo_filtered_8v` | 1.430 ms | 1.349 ms | 887.62 µs | -5.7 % | -34.2 % | -37.9 % | 10 of 10 |
| `fill_buffer_stereo_filtered_hp_8v` | 1.525 ms | 1.478 ms | 1.010 ms | -3.1 % | -31.7 % | -33.8 % | 10 of 10 |
| `wsola_1sec_2x` | 229.571 ms | 229.861 ms | 227.816 ms | +0.1 % | -0.9 % | -0.8 % | 8 of 10 |

**Every render path is faster, in all ten rounds.** Most of it is one change: the pitch and filter
LFOs are now gated on their depth rather than on the LFO pointer. Since 2.1.1 every voice owns
persistent LFOs, so the render loop evaluated a sine per LFO per voice per frame at depth 0, plus an
`f64_pow` per frame on filtered voices. The oracle built an LFO only when its rate and depth were
non-zero, so skipping the tick restores its cost model, and the output is bit-identical. That is
the −12 % to −38 % on the `voice_count_scaling`, `fill_buffer*` and filtered rows. The
hand-inlined cubic Hermite gives `interpolation_stereo` −5.3 %, and `interpolation_cubic` is flat
within the timer's resolution. `wsola_1sec_2x` is flat: the stretch repairs size their buffers once,
which saves 2.8 MB per call but no measurable time. The dependency bump alone runs −1 % to −6 % on
render paths, with no `src/` change behind it, so that column is layout and naad's constructor
changes, not a result to bank on. The release differential shows unfiltered render output
byte-identical to 2.2.1, so those rows compare like for like. The two filtered rows also carry
2.2.2's deliberate filter changes (the smoother snap and velocity tracking; see the CHANGELOG).

## Cyrius 2.2.1 (toolchain 6.7.18, x86_64 Linux, 2026-11-07)

naad 2.3.3 · shravan 2.9.3 · hisab 3.4.1. Three trees, minimum of eight rounds each, run in a
rotating order in one session on a quiet machine. The middle column is 2.2.1's source and
dependencies built with cyrius 6.7.9, which isolates the toolchain: its dependency bundles are
byte-identical to 2.2.1's, and only the compiler and its stdlib differ.

| Benchmark | 2.2.0 on 6.7.9 | 2.2.1 on 6.7.9 | 2.2.1 on 6.7.18 | deps + filter | toolchain | net | 2.2.1 faster in |
|---|---|---|---|---|---|---|---|
| `voice_count_scaling/1` | 548 ns | 548 ns | 554 ns | +0.0 % | +1.1 % | +1.1 % | 2 of 8 |
| `voice_count_scaling/4` | 1.01 µs | 968 ns | 1.01 µs | -4.4 % | +4.1 % | -0.5 % | 1 of 8 |
| `voice_count_scaling/8` | 1.64 µs | 1.61 µs | 1.65 µs | -1.4 % | +2.3 % | +0.9 % | 0 of 8 |
| `voice_count_scaling/16` | 2.86 µs | 2.75 µs | 2.93 µs | -3.7 % | +6.4 % | +2.4 % | 0 of 8 |
| `voice_count_scaling/32` | 5.30 µs | 5.30 µs | 5.47 µs | -0.1 % | +3.2 % | +3.1 % | 0 of 8 |
| `voice_count_scaling/64` | 10.24 µs | 10.03 µs | 10.59 µs | -2.0 % | +5.6 % | +3.5 % | 0 of 8 |
| `fill_buffer_stereo/1` | 287.06 µs | 284.32 µs | 293.10 µs | -1.0 % | +3.1 % | +2.1 % | 1 of 8 |
| `fill_buffer_stereo/8` | 904.40 µs | 874.38 µs | 931.07 µs | -3.3 % | +6.5 % | +2.9 % | 1 of 8 |
| `fill_buffer_stereo/16` | 1.612 ms | 1.565 ms | 1.645 ms | -2.9 % | +5.1 % | +2.0 % | 1 of 8 |
| `fill_buffer_per_sample/1` | 286.31 µs | 283.00 µs | 292.56 µs | -1.2 % | +3.4 % | +2.2 % | 2 of 8 |
| `fill_buffer_per_sample/8` | 905.47 µs | 881.01 µs | 929.21 µs | -2.7 % | +5.5 % | +2.6 % | 1 of 8 |
| `fill_buffer_per_sample/16` | 1.601 ms | 1.559 ms | 1.651 ms | -2.6 % | +5.9 % | +3.1 % | 1 of 8 |
| `interpolation_cubic` | 34 ns | 33 ns | 34 ns | -2.9 % | +3.0 % | +0.0 % | 5 of 8 |
| `interpolation_stereo` | 57 ns | 56 ns | 56 ns | -1.8 % | +0.0 % | -1.8 % | 3 of 8 |
| `fill_buffer_stereo_filtered_8v` | 1.346 ms | 1.323 ms | 1.409 ms | -1.7 % | +6.5 % | +4.7 % | 2 of 8 |
| `fill_buffer_stereo_filtered_hp_8v` | 1.569 ms | 1.457 ms | 1.502 ms | -7.1 % | +3.1 % | -4.3 % | 8 of 8 |
| `wsola_1sec_2x` | 227.894 ms | 226.438 ms | 227.721 ms | -0.6 % | +0.6 % | -0.1 % | 6 of 8 |

**The dependencies and the filter change make 2.2.1 faster, and the 6.7.18 toolchain takes more than
that back on most render paths.** On 6.7.9, 2.2.1 is 0 to 7.1 % faster than 2.2.0. Built with
6.7.18, the same source is 1.1 to 6.5 % slower than that on every `voice_count_scaling` and
`fill_buffer*` row. Net against 2.2.0 those rows run −0.5 % to +4.7 %, and 2.2.1 is faster in at
most 2 of 8 rounds. The exceptions are high-pass, 4.3 % faster in all 8 rounds
because it no longer allocates, and `wsola_1sec_2x`, flat. The stdlib changes between the two
snapshots on these paths are cold (`vec`'s abort messages) or unused here (`math`'s float parsing
tables, `lcm`). That points at 6.7.18's code generation or layout, not narrowed further. An earlier
two-tree run of eight interleaved pairs agrees: low-pass filtered +6.0 %, high-pass −3.9 %.
Output is byte-identical to 2.2.0.

## Cyrius 2.2.0 (toolchain 6.7.9, x86_64 Linux, 2026-11-07)

naad 2.3.0 · shravan 2.9.0 · hisab 3.4.0. Minimum of eight interleaved runs per tree, same session,
on a quiet machine (run-to-run spread 2–19 %). These line up with the August figures far better
than the 2.1.3 table below, which was measured on a loaded machine.

| Benchmark | 6.6.20 (2.1.3) | 6.7.9 (2.2.0) | Δ min | Δ median | 6.7.9 slower in |
|---|---|---|---|---|---|
| `voice_count_scaling/1` | 567 ns | 564 ns | -0.5 % | -2.1 % | 3 of 8 |
| `voice_count_scaling/4` | 1.03 µs | 1.03 µs | -0.1 % | -0.3 % | 6 of 8 |
| `voice_count_scaling/8` | 1.69 µs | 1.68 µs | -0.1 % | -0.8 % | 4 of 8 |
| `voice_count_scaling/16` | 2.97 µs | 2.98 µs | +0.2 % | +0.6 % | 5 of 8 |
| `voice_count_scaling/32` | 5.56 µs | 5.57 µs | +0.2 % | +1.0 % | 6 of 8 |
| `voice_count_scaling/64` | 10.67 µs | 10.64 µs | -0.2 % | +0.5 % | 6 of 8 |
| `fill_buffer_stereo/1` | 302.08 µs | 301.54 µs | -0.2 % | +0.7 % | 7 of 8 |
| `fill_buffer_stereo/8` | 941.21 µs | 935.11 µs | -0.6 % | +2.0 % | 6 of 8 |
| `fill_buffer_stereo/16` | 1.673 ms | 1.661 ms | -0.7 % | +0.3 % | 6 of 8 |
| `fill_buffer_per_sample/1` | 301.37 µs | 299.41 µs | -0.7 % | -0.6 % | 2 of 8 |
| `fill_buffer_per_sample/8` | 940.61 µs | 943.95 µs | +0.4 % | +0.7 % | 5 of 8 |
| `fill_buffer_per_sample/16` | 1.674 ms | 1.652 ms | -1.3 % | +0.5 % | 5 of 8 |
| `interpolation_cubic` | 36 ns | 36 ns | +0.0 % | +0.0 % | 4 of 8 |
| `interpolation_stereo` | 60 ns | 59 ns | -1.7 % | -1.6 % | 2 of 8 |
| `fill_buffer_stereo_filtered_8v` | 1.439 ms | 1.386 ms | -3.7 % | -0.8 % | 2 of 8 |
| `fill_buffer_stereo_filtered_hp_8v` | 1.658 ms | 1.606 ms | -3.1 % | +1.1 % | 5 of 8 |
| `wsola_1sec_2x` | 240.935 ms | 235.458 ms | -2.3 % | -1.5 % | 2 of 8 |

**Flat.** The minimums move between −3.7 % and +0.4 %, and every benchmark's ranges overlap. The
first three runs had all six `voice_count_scaling` cases at +3–5 %; five more runs took them to
−0.5 % to +0.2 %, so that was noise. Output is byte-identical to 2.1.3.

## Cyrius 2.1.3 (toolchain 6.6.20, x86_64 Linux, 2026-11-07)

naad 2.2.5 · shravan 2.8.2 · hisab 3.3.7. Best of three alternating runs per tree, same machine,
same session. **Compare within this table only:** this machine read about twice the August figures
below on both toolchains that day, so the absolute numbers do not line up with the older sections.

| Benchmark | 6.6.3 (2.1.2) | 6.6.20 (2.1.3) | Δ | Spread on 6.6.20 |
|---|---|---|---|---|
| `voice_count_scaling/1` | 1.23 µs | 1.28 µs | +3.6 % | 48 % |
| `voice_count_scaling/4` | 3.04 µs | 2.32 µs | -23.7 % | 57 % |
| `voice_count_scaling/8` | 5.28 µs | 3.93 µs | -25.6 % | 30 % |
| `voice_count_scaling/16` | 7.49 µs | 6.96 µs | -7.2 % | 24 % |
| `voice_count_scaling/32` | 13.18 µs | 12.88 µs | -2.3 % | 27 % |
| `voice_count_scaling/64` | 25.94 µs | 24.69 µs | -4.8 % | 30 % |
| `fill_buffer_stereo/1` | 683.59 µs | 669.58 µs | -2.0 % | 36 % |
| `fill_buffer_stereo/8` | 2.049 ms | 2.131 ms | +4.0 % | 32 % |
| `fill_buffer_stereo/16` | 3.715 ms | 3.801 ms | +2.3 % | 36 % |
| `fill_buffer_per_sample/1` | 683.39 µs | 669.72 µs | -2.0 % | 36 % |
| `fill_buffer_per_sample/8` | 2.073 ms | 2.124 ms | +2.5 % | 35 % |
| `fill_buffer_per_sample/16` | 3.618 ms | 3.762 ms | +4.0 % | 35 % |
| `interpolation_cubic` | 77 ns | 76 ns | -1.3 % | 8 % |
| `interpolation_stereo` | 128 ns | 122 ns | -4.7 % | 50 % |
| `fill_buffer_stereo_filtered_8v` | 3.131 ms | 3.349 ms | +7.0 % | 30 % |
| `fill_buffer_stereo_filtered_hp_8v` | 3.501 ms | 3.865 ms | +10.4 % | 27 % |
| `wsola_1sec_2x` | 522.435 ms | 531.510 ms | +1.7 % | 27 % |

**No measurable change.** The runs spread 2–67 % within a single tree, and every Δ sits inside that.
`interpolation_cubic` and `interpolation_stereo`, the paths that gained the 2.1.3 position guard,
read −1.3 % and −4.7 %. The filtered 8-voice cases read +7–10 % with 27–42 % spread: not evidence of
a regression, and not evidence against one. A quiet machine would settle it.

Output is **not** bit-identical to 2.1.2. See the 2.1.3 changelog entry.

## Cyrius 2.0.7 (toolchain 6.5.36, x86_64 Linux, 2026-08-31)

naad 2.2.2 · shravan 2.8.0 · hisab 2.11.2. **Every 2.0.7 change is bit-identical** — verified by
a render differential over 24,576 samples across 8 configurations (mono/stereo source, forward
loop, crossfaded loop, low-pass, high-pass, pitched, key-tracked), plus the golden vectors in
`tests/golden.tcyr` for the WSOLA path.

| Benchmark | 2.0.7 | 2.0.6 | 6.3.34 baseline | 2.0.6 → 2.0.7 |
|---|---:|---:|---:|---:|
| `voice_count_scaling/1` | 720 ns | 893 ns | 887 ns | **1.24×** |
| `voice_count_scaling/4` | 1.293 µs | 1.926 µs | 1.875 µs | **1.49×** |
| `voice_count_scaling/8` | 2.120 µs | 3.194 µs | 3.173 µs | **1.51×** |
| `voice_count_scaling/16` | 3.644 µs | 5.829 µs | 5.591 µs | **1.60×** |
| `voice_count_scaling/32` | 6.970 µs | 11.069 µs | 10.689 µs | **1.59×** |
| `voice_count_scaling/64` | 13.245 µs | 21.761 µs | 20.886 µs | **1.64×** |
| `fill_buffer_stereo/1` | 364.3 µs | 442.8 µs | 457.7 µs | 1.22× |
| `fill_buffer_stereo/8` | 1.113 ms | 1.626 ms | 1.569 ms | **1.46×** |
| `fill_buffer_stereo/16` | 1.901 ms | 2.945 ms | 2.877 ms | **1.55×** |
| `fill_buffer_per_sample/1` | 361.4 µs | 433.4 µs | 440.9 µs | 1.20× |
| `fill_buffer_per_sample/8` | 1.080 ms | 1.614 ms | 1.582 ms | **1.49×** |
| `fill_buffer_per_sample/16` | 1.904 ms | 2.924 ms | 2.869 ms | **1.54×** |
| `interpolation_cubic` | 37 ns | 87 ns | 82 ns | **2.35×** |
| `interpolation_stereo` | 60 ns | 170 ns | 155 ns | **2.83×** |
| `fill_buffer_stereo_filtered_8v` | 1.511 ms | 2.063 ms | 2.592 ms | **1.37×** |
| `fill_buffer_stereo_filtered_hp_8v` | 1.797 ms | *(new)* | — | — |
| `wsola_1sec_2x` | **217.7 ms** | 874.7 ms | 857.1 ms | **4.02×** |

### Where the time went

**WSOLA, 4.02×** — the correlation search evaluates ~88M element pairs for a one-second stretch,
and every one went through `vec_get`'s two bounds tests, twice. It now uses a raw-pointer dot
product, and `prev` became an *index* into `input` rather than a fresh frame-size copy per frame
(it was always a pure slice, and the loop guard already proved the span in range) — which also
stops ~2.8 MB of never-reclaimed allocation per stretch.

**Interpolation, 2.35–2.83×** — the four taps span `idx-1 .. idx+2`, so one interior test
(`idx - 1 >= 0 && idx + 2 < frames`) proves all of them in range, for stereo too. That retires
eight per-tap helper calls with their own bounds tests and accessor calls in favour of eight raw
loads. Zero-padding semantics stay on the edge path. The hermite coefficients are now literal
bit patterns instead of two divides and three negations per call.

**Voice scaling, up to 1.64×** — mostly the interpolation win compounding per voice, plus the
filter key-tracking factor folded into `base_cutoff` at note-on (its two inputs are fixed for the
voice's life, so an `f64_pow` per sample per voice was pure waste) and the literal hoists in
`nvf_set_cutoff`.

**Real-time headroom**: `fill_buffer_stereo/16` is 1.901 ms against a 512-frame budget of
11.6 ms at 44.1 kHz — **6.1× headroom**, up from 3.9×. 64 voices sit at 13.245 µs per
`next_sample_stereo`.

### The high-pass case is new, and it is there to be uncomfortable

`fill_buffer_stereo_filtered_hp_8v` (1.797 ms) runs the same workload as
`fill_buffer_stereo_filtered_8v` (1.511 ms) with `FILTER_HIGHPASS`. The **19 % penalty** is naad
shipping an allocation-free SVF core for low-pass only; high-pass, band-pass and notch voices
still take the allocating one-shot path (~180 MB/s at 64 voices). Every other benchmark in the
file sets `FILTER_LOWPASS`, so this gap was invisible. Filed in naad's roadmap. Not strictly blocking: naad's `filter_biquad_process_sample` is an allocation-free alternative covering all three modes, at the cost of a different topology.

## Cyrius baseline (toolchain 6.3.34, x86_64 Linux, 2026-07-02)

| Benchmark | Operation | Cyrius avg |
|---|---|---:|
| `voice_count_scaling/1` | `next_sample_stereo`, 1 voice | 887 ns |
| `voice_count_scaling/4` | 4 voices | 1.875 µs |
| `voice_count_scaling/8` | 8 voices | 3.173 µs |
| `voice_count_scaling/16` | 16 voices | 5.591 µs |
| `voice_count_scaling/32` | 32 voices | 10.689 µs |
| `voice_count_scaling/64` | 64 voices | 20.886 µs |
| `fill_buffer_stereo/1` | 512-frame block, 1 voice | 457.7 µs |
| `fill_buffer_stereo/8` | 8 voices | 1.569 ms |
| `fill_buffer_stereo/16` | 16 voices | 2.877 ms |
| `fill_buffer_per_sample/1` | 512-frame per-sample loop, 1 voice | 440.9 µs |
| `fill_buffer_per_sample/8` | 8 voices | 1.582 ms |
| `fill_buffer_per_sample/16` | 16 voices | 2.869 ms |
| `interpolation_cubic` | `read_cubic` (mono) | 82 ns |
| `interpolation_stereo` | `read_stereo_interpolated` | 155 ns |
| `fill_buffer_stereo_filtered_8v` | 512-frame block, 8 filtered voices | 2.592 ms |
| `wsola_1sec_2x` | WSOLA stretch 2× on 1 s | 857.1 ms |

## Notes on parity of the comparison

- **`next_sample_stereo` scales ~linearly** with voice count (887 ns → 20.9 µs for 1→64
  voices), as expected — each voice is an independent interpolate → filter → envelope → mix.
- **`fill_buffer_stereo` ≈ `fill_buffer_per_sample`** in Cyrius: the Cyrius port renders the
  block per-frame (output-identical to the Rust per-voice block render, but without Rust's
  cache-locality restructuring), so the two paths measure nearly the same cost here. This is a
  known, deliberate simplification (see `docs/port/01-PLAN.md`).
- Expect the Cyrius figures to be **slower than Rust in absolute ns** (the ecosystem reference
  is ~40× on hot f64 loops, since nidhi computes in f64 and Cyrius does no autovectorization, and
  the SVF and reverb allocated an output struct per sample at the baseline above). The **relative
  shape** across benchmarks is the parity signal, not the absolute nanoseconds.
- `wsola_1sec_2x` is dominated by the O(frames × tolerance × frame_size) cross-correlation
  search — the most Cyrius-vs-Rust-divergent case.

History rows are appended to `bench-history.csv`, which is tracked as of 2.0.4 — the inherited
`.gitignore` excluded it via a blanket `*.csv`, and that also excluded `bench-history-rust.csv`,
now the only surviving record of the Rust oracle's numbers.
