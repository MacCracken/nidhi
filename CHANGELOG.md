# Changelog

## 2.3.2 — 2027-01-01

**The notices of the code that shravan is ported from.** nidhi's own code has not changed.
- ⚠ **A program built with nidhi has to bring `LICENSE-THIRD-PARTY` and `COPYING` along,** in its
  documentation or beside it. It holds shravan's audio codecs, which are ported in part from libopus,
  libFLAC, FFmpeg and others, and their licenses ask for that. nidhi did not say so, and its own
  release, `nidhi-smoke`, went out without them. The release has both files now.
- **shravan 2.12.7 → 2.12.11.** A consumer moves its own tag of shravan in the same step. A host sees
  two things of it:
  - AAC decodes its noise to the same samples at every load. They are not the samples of 2.3.1, where
    the noise went on from where the last load had left it. Every other file loads as before, to the
    bit.
  - When the heap runs out while an audio file decodes, the loaders answer `NIDHI_ERR_IMPORT`. Most such
    refusals ended the process. An MP3 can still come back with no samples
    ([state.md](docs/development/state.md)).
- An Ogg file with Vorbis is refused with `NIDHI_ERR_IMPORT`, as before. Only shravan's own functions
  have a code for it now (`ERR_VORBIS`).
- `scripts/check-notices.sh`, in CI: `LICENSE-THIRD-PARTY` is that of the shravan in `lib/`, word for
  word.
- `sha256sum -c SHA256SUMS` works beside a release's files. The list had the program's folder in its
  name.

**16 suites, 1,291 assertions**, as in 2.3.1, and all pass on x86_64, on aarch64 under qemu and on AGNOS
under mirshi. The four fuzz harnesses find no crash.
- **Loading, against shravan 2.12.7:** 49 files made with ffmpeg (WAV, AIFF, FLAC, MP3, AAC, ALAC and
  Opus, mono to 5.1, some cut short or not audio). 47 give the same bits or the same refusal. The other
  two are AAC with noise, as loud as before.
- **Refused allocations:** each heap allocation refused in turn while 13 small files load. None of 756
  ends the process; with shravan 2.12.7 it was 773 of 1,210.
- **The smoke program** is 4,803,192 bytes (4,786,448 in 2.3.1).
- A consumer still needs cyrius 6.7.23 or later: a program that loads files was built and run with
  6.7.23 too.

## 2.3.1 — 2026-12-24

**cyrius 6.7.24, and the newest dependencies that do not ask for a newer one.**
- **A consumer needs cyrius 6.7.23 or later** (6.7.5 for 2.3.0), because hisab 3.6.0 does.
- **Two faults in dependencies that a host could reach through nidhi are gone.** A compressor or a
  FLAC first used inside an allocation scope went on reading memory the host had taken back.
- **The refused allocations that 2.3.0's sweep had missed are reported** instead of written through or
  ending the host.
- **The benchmark program runs about 40 % fewer instructions**, all of it from the toolchain.

**No output changes on valid input on x86_64.** The release differential (11,310 lines) is
byte-identical to 2.3.0 on cyrius 6.7.18. On aarch64 one line moves in the last bits; see below.

**16 suites, 1,291 assertions** (1,059 in 2.3.0).

### Changed — toolchain and dependencies

| | 2.3.0 | 2.3.1 |
|---|---|---|
| cyrius | 6.7.18 | 6.7.24 |
| naad | 2.3.5 | 2.3.6 |
| shravan | 2.12.4 | 2.12.7 |
| sankoch | 2.8.9 | 2.10.2 |
| hisab | 3.5.0 | 3.6.0 |
| goonj (naad's) | 2.3.2 | 2.4.0 |
| bayan (shravan's) | 1.11.1 | 1.11.7 |

- sankoch 2.10.3 and later and bayan 1.11.8 and later pin cyrius 6.8, so they wait. The other four are
  at their newest release.
- **To take this release, move `cyrius` and all of nidhi's dependencies in one step.** hisab 3.6.0 has
  functions that return `f32`, which cyrius 6.7.22 and older refuse. Measured with a program on
  `dist/nidhi.cyr`: 6.7.18 to 6.7.22 stop at a compile error in `lib/hisab.cyr`, 6.7.23 and 6.7.24
  build and run it. nidhi's own code needs 6.7.21.
- The stdlib brings three more files into `lib/`: `alloc_scope.cyr`, `cpuid.cyr` and `freelist.cyr`.
- **On aarch64 the compressor and the limiter can move in the last bits**, because the stdlib's
  `f64_exp` has another algorithm there since 6.7.21. One of the differential's 11,310 lines differs
  under qemu, a limiter followed by a compressor: 203 of its 900,002 values moved, by at most 7.8e-16.
- **The smoke program is 14 % smaller**: 5,589,112 → 4,786,448 bytes.

### Fixed — a first use inside an allocation scope

Since cyrius 6.7.19 a host can put everything a call allocates in a scope (`alloc_push` … `alloc_pop`)
and take it back at once. Two dependencies built a table on the heap at first use and kept the pointer
for good, so a first use inside a scope left them reading whatever the host put there next.

| First use inside a scope | With 2.3.0's dependencies | Now |
|---|---|---|
| a compressor in an effect chain (naad's dB table) | 512 of 512 later samples wrong | unchanged samples |
| `n_load_wav` on a FLAC (shravan's tables) | the next FLAC segfaults | loads |

`tests/effect_chain.tcyr` and `tests/io.tcyr` hold both, and fail with the old dependencies. What
nidhi itself builds in a scope still belongs to that scope
([architecture 001](docs/architecture/001-the-allocator-never-frees.md)).

### Fixed — refused allocations that 2.3.0 missed

| What | On a refusal, 2.3.0 | Now |
|---|---|---|
| `n_effect_chain_add`, `n_stretcher_new`, `n_sfz_clone_region` | written through 0 | 0; `add` leaves the chain unchanged |
| `n_effect_chain_new`, in its slot list | a chain without a list, and the next use of it crashed | 0 |
| A voice's filter, when only one channel's could be made | filtered left, dry right | off, and the next note tries again |
| A voice's pitch or filter LFO | a voice without it for good | no voice: `n_voice_new` returns 0, and so does `n_engine_new` |
| `n_trim_silence` | ended the host | `NIDHI_ERR_PLAYBACK`, the sample unchanged |
| `n_recorder_finish_processed`, in its trim | ended the host, take lost | returns the take untrimmed |
| `n_detect_loop_points` | ended the host | an empty list, or 0 when not even that can be made |
| `n_sample_detect_onsets` | ended the host | `NIDHI_ERR_PLAYBACK`, no slices |
| `n_instrument_find_zones` | ended the host | 0, never part of the list |
| `n_stretch` when it only copies its input | ended the host | an empty vec, or 0 when not even that can be made |
| An SFZ number of 64 characters or more | the opcode was dropped | parsed in place, nothing to refuse |

- `n_effect_chain_add`, `n_stretcher_new`, `n_stretcher_with_frame_size`, the stretch functions,
  `n_sfz_clone_region` and `n_sample_detect_onsets` also accept a 0 or an error code as their object,
  as the zone and sample builders do since 2.3.0. `n_sample_detect_onsets` answers
  `NIDHI_ERR_INVALID_PARAMETER` to it.
- **Copies and lists whose length is known are sized once**: the trimmed take, the downmix and
  crossings of loop detection, the onset energies and an engine's voices. They grew by doubling, and
  each outgrown buffer stayed behind. A 128-voice engine left 896 bytes that way.
- The comments of the stretch functions now say what they answer: the samples, an empty vec, or 0. The
  other paths of a stretch gave that 0 on an exhausted heap in 2.3.0 already. Test for it before
  `vec_len`.
- **Still open, as in 2.3.0:** the envelopes and smoothers a voice takes from naad stop the process when
  refused, by naad's design (its ADR-0006). And shravan's decoders write through a refused allocation,
  so loading an audio file can segfault when the heap runs out. `SECURITY.md` and
  [state.md](docs/development/state.md) list both.
- `n_trim_silence` and `n_sample_detect_onsets` can fail now and are not `#must_use`. 2.3.0 counted that
  marker as an API change, so it waits for the next minor release, with the other functions that lack
  it ([roadmap](docs/development/roadmap.md)).
- `tests/alloc_refused.tcyr` now covers these (203 assertions, was 62), and stops in a segfault on
  2.3.0's source. The long SFZ numbers are in `tests/sfz.tcyr`.

### Changed — stdlib in place of nidhi's own

- `n_round_half_away` is the stdlib's `f64_round_ties_away` and `n_vec_with_cap` its
  `vec_with_capacity`, both there since cyrius 6.7.21. Answers are the same, to the bit.
- SFZ numbers go through `f64_parse_n`. `n_sfz_parse_span`, an internal helper that copied each number
  for the older `f64_parse`, is gone.

### Performance

Against 2.3.0 on cyrius 6.7.18, minimum of 24 rounds in a rotating order, on a loaded machine
([BENCHMARKS.md](BENCHMARKS.md)):

| Benchmark | 2.3.0 | 2.3.1 | |
|---|---|---|---|
| `fill_buffer_stereo/16` | 2.464 ms | 1.427 ms | −42 % |
| `fill_buffer_stereo_filtered_8v` | 2.040 ms | 1.018 ms | −50 % |
| `interpolation_cubic` | 73 ns | 37 ns | −49 % |
| `wsola_1sec_2x` | 504.4 ms | 315.2 ms | −38 % |

The whole program retires 9.05 billion instructions where it retired 15.12. 2.3.0's source on the new
toolchain retires the same 9.05, so none of it is nidhi's own doing.

### Tests and CI

- **CI and the release workflow download the cyrius installer before running it.** In `curl | sh` a
  failed download gave `sh` an empty script, which exits 0, and the job went on without a toolchain.
- Every test, fuzz harness and benchmark ends in `SYS_EXIT`. A literal 60 is another call on agnos.
- `tests/sample.tcyr` holds the exact frame of each onset, worked out by hand. It checked a range.
- All 16 suites were also run on aarch64 (qemu) and agnos (mirshi) for this release, and all 1,291
  assertions pass on each. One is a one-second limit in `tests/capture.tcyr`: under qemu on a busy
  machine it was missed once and met in three more runs. CI runs x86_64 only.
- The test build's warnings about undefined names, a `strlen` of a `Str`, a mixed comparison and ignored
  results are repaired. What remains is no fault: `detect_format`, defined by both sankoch and shravan;
  the `alloc` that `tests/alloc_refused.tcyr` replaces on purpose; and a new note on about 156,000 bytes
  of static data, which is the dependencies' tables.

### License file

- **The repository now has a `LICENSE` file.** It holds the GPL notice for version 3 of the License only,
  as the manifest and the README already said. The license itself does not change.

### Documentation

- `SECURITY.md` described the Rust crate. It now describes this port and its dependencies.
- **A duplicate `var` is not always silent.** cyrius warns when both values are constants and they
  differ, on 6.7.5, 6.7.18 and 6.7.24 alike. Architecture 002, ADR 0005 and CONTRIBUTING said it never
  does.
- **Serde is no longer blocked by the language**: a copy of `NZone` with its 34 fields went to JSON and
  back with every bit in place. It waits for a consumer ([ADR 0003](docs/adr/0003-serde-is-not-ported.md)).
- 69 of nidhi's 305 top-level names lack the `n_`/`N` prefix; the notes said about 80.
- **Cyrius is not f64-only**, as the benchmark notes and the port briefs said. It has `f32`, and nidhi
  uses none.
- **`#inline` takes more than brief 13 said.** Its limits were those of cyrius 6.7.22 and older: 2
  parameters, 32 tokens, no branch and no local. Since 6.7.23 they are 6 parameters and 64 tokens, with
  branches and locals allowed; a loop is still refused. Brief 10 now opens with what else the language
  has gained since the port.
- The analysis table in `docs/benchmarks-rust-v-cyrius.md` said high-pass, band-pass and notch voices
  still allocate per sample. They have not since 2.2.1.

## 2.3.0 — 2026-11-18

The rest of 2.2.2's hardening, from the roadmap's 2.3.0 section.
- **A refused allocation is now reported, not written through**, in every constructor nidhi owns,
  and through the SFZ and SF2 importers.
- **SF2 records are read lazily**, so a file's record tables cost nothing on the heap.
- **SFZ gains a `(ptr, len)` entry point.**
- **Two guard-page fuzz harnesses** fault on any read past an input's end.

**No output changes on valid input.** The release differential, all 43 WAV/AIFF fixtures, a
69,915-line SF2 dump and a 65-file SFZ field dump are byte-identical to 2.2.2.

It is a minor release for three API changes:
- the new `n_sfz_parse_n`;
- `n_recorder_write` is now `#must_use`;
- `n_sfz_to_zones` and `n_sfz_to_instrument` can return a negative code.

**16 suites, 1,059 assertions** (939 in 2.2.2). **A consumer still needs cyrius 6.7.5.**

### Changed — API

- **`n_sfz_parse_n(data, len)`** parses exactly `len` bytes. `n_sfz_parse(cstr)` is now
  `n_sfz_parse_n(cstr, strlen(cstr))`.
  - A NUL is an ordinary byte, as in the oracle, whose `char::is_whitespace` does not count it as
    whitespace. It stays inside tokens, does not split them, and is not trimmed.
  - In 2.2.2 everything after an embedded NUL was silently dropped.
- **`n_sfz_to_zones` and `n_sfz_to_instrument` are all-or-nothing.**
  - They return `NIDHI_ERR_INVALID_PARAMETER` for a 0 or error-code file, and `NIDHI_ERR_IMPORT`
    when any allocation is refused. They never return a partial instrument, because one missing
    regions plays wrong notes.
  - A consumer must check for a negative result. On valid input the result is unchanged.
  - `n_sfz_parse` likewise returns `NIDHI_ERR_IMPORT` when a region cannot be allocated, where it
    used to write through 0.
- **`n_recorder_write` is `#must_use`**: an ignored refusal silently drops that block from the take.
  It also refuses a 0 or error-code recorder or data vec.
- **`n_sample_bank_add` and `n_instrument_add_zone` return a negative code.**
  - `NIDHI_ERR_INVALID_PARAMETER` for a 0 or error-code argument.
  - `NIDHI_ERR_PLAYBACK` when the vec cannot grow; `vec_push` used to end the host here.
  - On a refusal `add_zone` leaves the instrument unchanged: the group's counter slot is sized
    first, and a zone never sits in the list without its sequence counter.

### Fixed — a refused allocation is reported, not written through

On the bump allocator, `alloc` returns 0 when it refuses, and a constructor that kept that 0
segfaulted at its first field write. That happened inside the host, and before 2.3.0 only after
the 2.2.2 importers had already reported success
([architecture 001](docs/architecture/001-the-allocator-never-frees.md)).

| What | 2.3.0 |
|---|---|
| `n_sample_from_mono` / `_stereo` | `alloc` and the slices vec checked, so they return 0. A 0 or error-code data vec is no sample. |
| `n_zone_new`, `n_instrument_new`, `n_sample_bank_new`, `n_recorder_new` | Every allocation checked; they return 0. |
| `n_adsr_config_new`, `n_adsr_config_default`, `n_adsr_config_from_seconds` | They return 0. `n_amp_envelope_new` of no config is no envelope. |
| The 24 `n_zone_with_*` and 2 `n_sample_with_*` builders | A 0 or an error code passes straight through, so a chain on a failed constructor stays 0. |
| `n_zone_with_adsr`, `n_zone_with_filter_envelope` | They return 0 when the config copy is refused. Storing 0 would silently drop the envelope. |
| `n_recorder_finish` | Builds the fresh buffer and the Sample before the hand-off, so a refusal returns 0 and the recorder keeps the take. |
| `n_trim_silence`, `n_normalize_peak`/`_rms`, `n_detect_loop_points` | Accept 0. |
| `n_voice_new`, `n_engine_new` | nidhi's own allocations checked (configs, the filter struct, the bank, the default ADSR). Refusals inside naad's constructors still stop at the null page, by naad's design (its ADR-0006). |
| Round-robin counters | `n_instrument_ensure_counters` uses a checked grow. `find_zone_rr` plays a re-grouped zone as its first match rather than read past the end. |
| `n_load_wav*`, `n_stream_reader_read_all` | A refused Sample is `NIDHI_ERR_IMPORT`. |

**`tests/alloc_refused.tcyr` is new** (62 assertions), and uses naad's technique: it replaces the
stdlib `alloc` with one that refuses a chosen request.
- **Each constructor** is refused at every one of its allocations in turn: 1 to 7, measured, never
  assumed. Each must return 0, and each loop has a floor, so it cannot pass by refusing nothing.
- **An exhausted heap**, the builder pass-through, the grow refusals and the kept take are covered
  too.
- **On 2.2.2's code it segfaults at the first refusal.**

**SF2 and SFZ.**
- **SF2:** the six constructor sites in `sf2.cyr` return `NIDHI_ERR_IMPORT`. Under a lowered
  `ALLOC_MAX`, 2.2.2 returned "success" with a preset missing, or 32 of 40 zones. A sweep of 129
  ceilings (0 to 1024 in steps of 8) gave 23 partial results on 2.2.2 and none now: every run is the full result or
  `NIDHI_ERR_IMPORT`.
- **SFZ:** refusals in parse, to_zones and to_instrument, including the `default_path` join, the
  cc entries and the envelope configs, all end in the code above. Before, a refused copy silently
  dropped `sample=`, and a refused cc entry was written through 0. Three lowered ceilings target
  `n_zone_new`, `n_instrument_new` and parse alone, and on 2.2.2 the first of them segfaults.

### Performance — SF2 records, SFZ imports

- **SF2 records are read straight from the chunk** by index, for all seven tables. The five
  record structs and their parsers are gone, and names are built only for the presets and samples
  returned.

  | SF2 file | Heap, 2.2.2 → 2.3.0 | Time, 2.2.2 → 2.3.0 |
  |---|---|---|
  | 42 MB, 10.5M igen records | 251.7 MB → 2,664 B | ~370 → 0.09 ms |
  | 60,000-zone generator-heavy | 20.4 → 18.9 MB | 38.9 → 33.8 ms |
  | 4,096 presets + 4,096 generators | ~2.4 MB → < 16 KB | |

  The two generator loops read with unchecked 16-bit loads: their index is below the record count
  derived from the validated chunk length, and bounds-checked reads made them 2× slower.
  - **Behaviour change:** a pbag chunk with more records than `VEC_CAP_MAX` now parses, since
    records are no longer vec elements. The work budget still bounds the walk.
- **SFZ `to_instrument` skips re-hashing a shared long name.** A pointer-keyed map sits in front of
  the content map for names of 64 bytes or more:

  | Case | 2.2.2 | 2.3.0 |
  |---|---|---|
  | 4 KB `default_path`, 20k regions | 257.2 ms, 13.6 MB | 13.4 ms, 7.3 MB |
  | Plain imports | unchanged | unchanged |

  Ids and order are identical.
- **SFZ `to_zones`** merges each region in one stack scratch record instead of a 312-byte heap
  clone: 20k regions take 12.5 → 6.3 MB.
- **The Hann window is sized once**, about 8 KB less dead heap per stretch, with identical values.
- **Benchmarks are flat** (six rotating rounds against 2.2.2): render −0.0 to −1.6 %,
  `wsola_1sec_2x` +0.1 %. The two filtered rows show −3.0 % and −5.7 % with no render-path change
  behind them, which is layout, not a gain.

### Added — guard-page fuzzing

- **`fuzz/guard_sf2.fcyr`** and **`fuzz/guard_sfz.fcyr`** put each input against a `PROT_NONE`
  page, so a read even one byte past the end faults instead of reading the neighbouring heap.
  - Where `cyr_mmap` returns -1 (the agnos target) each falls back to a plain buffer and says so.
  - `guard_sfz` feeds `n_sfz_parse_n` the exact length with no NUL terminator. It also makes the
    input inaccessible before to_zones and to_instrument, so a view left pointing into the input
    faults.
  - Each adds structure-aware inputs that the ~600-byte fuzzers could not build: SF2 skeletons up to
    62 KB with shuffled chunk order and hostile counts, and SFZ tokens up to 200 KB, multi-byte
    whitespace cut at the buffer end, and a 4 KB `default_path` over 12k regions.
  - `guard_sf2` runs 6,000 inputs in 4.2 s and `guard_sfz` 7,258 in 3.7 s.
- **They can fail.** Four out-of-bounds reads were planted in scratch copies of `src/`: two in the
  SF2 parser (one record past the igen table, a PCM check 8 bytes loose) and two in the SFZ
  scanner. The guard harnesses fault on all four, and `fuzz_sf2` and `fuzz_sfz` miss all four.
- `fuzz_sfz` also feeds every input through both entry points and checks they agree on NUL-free
  input.

### Also

- The README's SFZ example called `n_sfz_to_instrument`'s result an instrument. It is an
  `NSfzInstResult`, the mistake one test made from 2.0.2 to 2.2.1. It now shows the accessors, the
  error return and `n_sfz_parse_n`.
- `docs/port/12-vidya-port-template.md` opens with where nidhi diverged from it: one file per
  module, `lib/` committed, `rust-old/` retired in 2.0.4. `docs/port/13-hisab-lib-template.md`'s
  error snippet shows the prefixed form to copy, and its `#inline` advice says what the compiler
  actually honours.
- `n_sfz_adsr_new` is now a one-line wrapper over `n_adsr_config_from_seconds`, which checks its
  own allocation, instead of a second copy of the same arithmetic.
- The SF2 rewrite removed the five `Sf2*` record structs and eight helpers, and added twelve
  `sf2_*` field readers. 0 collisions with `lib/`.
- `programs/smoke.cyr` prints 2.3.0.

### Verified

- **16 suites, 1,059 assertions, 0 failures:**

  | Suite | 2.2.2 | 2.3.0 |
  |---|---|---|
  | alloc_refused | — | 62 (new) |
  | capture | 48 | 55 |
  | sf2 | 42 | 56 |
  | sfz | 190 | 227 |

  Every new group fails on 2.2.2's code.
- **Fuzz 4 of 4.** `distlib --check` passes, there is no `src/` warning, and `cyrius fmt --check`
  is clean.
- **Identity:**
  - the 419-case render, effect, stretch and capture differential: byte-identical to 2.2.2;
  - all 43 WAV/AIFF fixtures through three loaders: identical;
  - SF2 (14 files, 69,915 dump lines): 0 differences;
  - SFZ (65 inputs, with 215 round-robin picks per file): identical.
- **Consumer floor:** every pin from 6.7.5 to 6.7.18 builds and runs a program on
  `dist/nidhi.cyr`. It covers a high-pass render with 0 bytes allocated, SFZ through both entry
  points, a 6-channel WAV and the stream reader. 6.7.4 still fails on sankoch's `loop { }`.

## 2.2.2 — 2026-11-18

Dependency release plus a P(-1) sweep of every module. naad 2.3.3 → **2.3.5**, hisab 3.4.1 →
**3.5.0**, shravan 2.9.3 → **2.12.4**, goonj 2.3.1 → **2.3.2**, all still on cyrius **6.7.18**.
The bump alone moves no output. The sweep fixes crashes, allocation bombs and CPU bombs a hostile
file could reach, and repairs nine defects inherited from the Rust oracle, seven of them with an
ADR, after the maintainer chose which to fix.

**15 suites, 939 assertions** (672 in 2.2.1), every new group failing on 2.2.1's code first.
Render paths run **8 % to 38 % faster** in every round. **A consumer still needs cyrius 6.7.5.**

Output changes, all deliberate:
- filtered voices, from their first frame;
- released sustain loops that have a crossfade;
- samples whose rate differs from the engine's;
- instruments with round-robin groups or SFZ sequences, which now cycle;
- files with more than two channels;
- the reverb and chorus slots.

Everything else is byte-identical to 2.2.1 on the release differential: unfiltered voices, delay,
compressor, limiter, time-stretch, normalize, loop points, interpolation, and every mono and stereo
WAV/AIFF fixture.

### Changed — dependencies

| Dependency | Was | Now | Note |
|---|---|---|---|
| naad | 2.3.3 | **2.3.5** | pins 6.7.18 |
| hisab | 3.4.1 | **3.5.0** | pins 6.7.18 |
| shravan | 2.9.3 | **2.12.4** | pins 6.7.18 |
| goonj (transitive) | 2.3.1 | **2.3.2** | pins 6.7.18 |
| sankoch | 2.8.9 | 2.8.9 | unchanged; still the 6.7.18 snapshot's copy |
| bayan (transitive) | 1.11.1 | 1.11.1 | unchanged |
| sakshi | 2.5.10 | 2.5.10 | now a stdlib leaf from the snapshot, not a commit-pinned package |

- **The bump alone moves nothing.** Built against the new bundles, 2.2.1's `src/` gives
  byte-identical output on a 419-case differential (400 engine renders across 4 sample rates, mono
  and stereo, every loop mode, every filter mode, LFOs, filter envelopes, velocity curves, pitch
  bend and 1 or 7 voices; 10 effect runs; 5 stretches; normalize, loop points and interpolation).
  It is also byte-identical through all three loaders on 43 WAV/AIFF fixtures, hostile headers
  included. Both probes were checked to fail on a planted one-ulp change.
- **A consumer still needs cyrius 6.7.5 or later.** Re-measured with a program built on
  `dist/nidhi.cyr`: every pin from 6.7.5 to 6.7.18 builds and runs it, including a high-pass render
  that allocates nothing. 6.7.4 still fails at compile time on sankoch's `loop { }`.
- **`lib/` was regenerated from empty.** 48 files are byte-identical to the 6.7.18 snapshot, and
  the six git bundles (naad, hisab, shravan, goonj, sankoch, bayan-json) to their tags' `dist/`.
  `cyrius deps --locked` confirms the lock.
- **The smoke binary grows from 4,610,552 to 5,589,112 bytes**, almost all of it shravan's new
  FLAC, AAC, SILK and Opus encoders, which nidhi does not call. `CYRIUS_DCE=1` removes them.
- **Through `n_load_wav`, more files load, and MP3/MP4 lengths change.** shravan 2.10.3 decodes
  multichannel Opus and AAC, and 2.10.2 trims encoder priming and padding from MP3 and MP4 by
  default (gapless), as players do, so those samples are shorter by the encoder's delay.
- naad 2.3.4 lets `filter_svf_new` and `modulation_lfo_new` return `NAAD_ERR_ALLOCATION` (-6).
  nidhi already turns any negative result into "no filter" / "no LFO". hisab 3.5.0 retires 16
  names, and nidhi calls none. naad renamed `power_spectrum` to `naad_power_spectrum`, and nidhi
  calls neither.

### Changed — nine oracle defects, fixed by decision

The Rust oracle had each of these. The port reproduced them, which is why no parity check could
see them. The maintainer chose which to fix. Reverse-loop start and four SF2-spec items stay on the
roadmap.

- **Polyphony collapsed after a repeated note** ([ADR 0006](docs/adr/0006-nidhi-voice-state-decides-allocation.md)).
  - naad's voice pool and nidhi's voices disagreed. naad freed a slot at `note_off` while the
    voice was still releasing, and freed only the first slot of a retriggered note.
  - So a new note cut a release tail although idle voices existed. After three retriggered notes,
    a 4-voice engine played a 3-note chord on 2 voices, until `all_notes_off`.
  - `note_on` now copies nidhi's `active` flags into naad before naad allocates.
- **Filter velocity tracking lasted zero frames** ([ADR 0007](docs/adr/0007-filter-velocity-tracking-lasts-the-note.md)).
  - At note_on velocity 16 sat at 1007 Hz and velocity 127 at 8000 Hz. After 2000 frames both were
    at 6000 Hz, so `fil_veltrack` had no audible effect.
  - The factor is now folded into the voice's base cutoff. With `vel_track` 0, the default,
    output is bit-identical.
- **A released LoopSustain voice crossfaded into a seam** ([ADR 0008](docs/adr/0008-released-sustain-loop-skips-the-crossfade.md)).
  - On the pass after release the voice plays straight through `loop_end`. Fading loop-start
    material in there made a jump 100 times the ramp's step (0.000999 against 0.100996).
- **Samples played at the wrong pitch unless their rate matched the engine's** ([ADR 0009](docs/adr/0009-playback-speed-includes-sample-rate.md)).
  - Nothing read `NSample`'s sample rate. A 48 kHz sample in a 44.1 kHz engine played 1.47
    semitones flat; a 22,050 Hz SF2 sample, an octave high.
  - `note_on` now scales speed by `sample_rate / engine_rate`. When the rates match, speed is
    bit-identical.
- **Files with more than two channels loaded as scrambled stereo** ([ADR 0010](docs/adr/0010-multichannel-loads-front-pair.md)).
  - A 6-channel 256-frame WAV became a 768-frame "stereo" sample. The stream reader reported 256
    frames and served 768.
  - All three loaders now take the front pair at the right length, and agree. Since shravan 2.10.3
    this also reaches 5.1 Opus and AAC through `n_load_wav`.
- **The chorus was a passthrough, and the reverb a 1-sample resonator** ([ADR 0011](docs/adr/0011-effect-slots-get-the-parameters-meant.md)).
  - The chorus received 0.02 and 0.002, meant as seconds, in millisecond slots. It now gets 20 ms
    and 2 ms.
  - The reverb received the sample rate as its decay and 0.6 as its sample rate, so an impulse
    left nothing after 10 ms. Each oracle number now goes in the slot whose range it fits: decay
    0.6, damping 0.3, pre-delay 1.5 ms, mix 0.5, the real rate.
  - Both are now tested to do something: an impulse rings past 100 ms, and the chorus changes all
    4000 test samples.
- **Round-robin never played** ([ADR 0012](docs/adr/0012-round-robin-plays.md)).
  - The oracle's `note_on` played the first matching zone, so `find_zone_rr` and every zone
    group did nothing in the engine.
  - SFZ `seq_position` wrote the round-robin group. Each region of a set got its own group, so
    the set could never cycle, and `seq_length` was not parsed.
  - `note_on` now selects through `find_zone_rr`. Zones carry SFZ's `seq_length` and
    `seq_position`, with a per-zone counter that advances on every note-on the zone matches, so a
    `seq_length=3` set plays a1, a2, a3, a1.
  - Unsequenced, ungrouped zones select exactly as before. One consequence: co-matching zones that
    share an SFZ `group=` number now alternate. SFZ means `group=` as a choke class, and nidhi
    implements neither that nor layering.
- **normalize wrote NaN, or erased the take** ([ADR 0002 amendment](docs/adr/0002-nan-clamps-to-the-bound.md)).
  - `n_normalize_rms` with a non-finite target wrote it into every sample.
  - `n_normalize_peak` on a take holding one +Inf computed a gain of 0, zeroed the take and turned
    the Inf into NaN.
  - Both now leave the data alone.
- **Cross-correlation seeds its search with −∞**, as the oracle did. The port seeded from the first
  lag, which differed when that lag's sum was NaN or −∞. Bit-identical on finite input.

### Fixed — crashes and bombs a hostile file or call could reach

nidhi runs inside dhvani and shruti, and an out-of-range `vec_get` or a failed `alloc` there ends
the host ([architecture 001](docs/architecture/001-the-allocator-never-frees.md)).

| What | Input | 2.2.1 | 2.2.2 |
|---|---|---|---|
| SFZ `default_path` joined per region | 1.19 MB file | segfault (8 GB asked) | 4.67 MB heap |
| SFZ parse, ~124 heap bytes per input byte | 40 MB of `x\n` | segfault | parses; 1 MB takes 1,104 B, not 130 MB |
| SFZ filename dedup, quadratic | 40,000 regions (1.13 MB) | 14.6 s | 37 ms |
| SF2 preset-bag range allocated per visit | 376 KB file | segfault (4.7 GB) | `-5` in 0.69 s |
| SF2 walk with no work budget | 525 KB file | > 30 s, 14 s per extra preset | `-5` in 0.19 s |
| SF2 record parsers, unchecked `alloc` | 300 MB file | exit 1 or segfault | `-5` |
| `n_load_wav` through shravan's unchecked read | `/dev/zero` under a 700 MB limit | segfault | `-5` |
| Recorder growth | 23 min of stereo, 4 GB limit | exit 1, take lost | `-4`, take kept |
| `detect_loop_points` sort, quadratic | 2 s of noise | 4,098 ms (60 s extrapolates to an hour) | 23 ms |
| `min_loop_frames` near 2^62 | any sample | 3.1 s for nothing | returns at once |
| Stretch overlap via the derived setter | 1.5 | exit 1 | copy path |
| Stretch at frame size 2-3, ratio 1e-19 | any input | exit 1 | empty result |
| Stretch request `n_stretch_fits` accepts | 163,840,000 samples, 4 GB limit | exit 1 (grown by push) | succeeds (sized once) |
| `n_engine_set_bank(e, code)` | negative or 0 | segfault on first render | `NIDHI_ERR_INVALID_PARAMETER` |
| Negative ADSR / filter-envelope config | `n_zone_with_adsr(z, -3)` | segfault at note_on | treated as none |
| `n_engine_new(20000000, sr)` | absurd voice count | segfault | 128 voices, naad's own cap |
| `n_instrument_find_zone_rr` | negative or re-assigned group | exit 1 | plays ungrouped |
| A sample whose frames/data were desynced through setters | read past the vec | heap contents as audio | silence |

- The SF2 work budget is 2^24 bag and generator visits. A conforming file within the existing
  65,536-zone budget needs at most about 12.2M.
- The SFZ `default_path` cap is 4096 bytes (PATH_MAX, which open(2) enforces anyway). A longer one
  is ignored, and the joined name is memoized per distinct sample name.
- `fuzz/fuzz_sfz.fcyr` gained a splice mode (multi-byte whitespace, cut-off sequences, quote runs,
  usize edges) and a heap-per-input-byte bound.

### Fixed — the port's own regressions

- **A reused voice released at the previous note's level.** 2.1.1 re-arms each voice's envelope
  instead of rebuilding it, and left `current_value` behind. note_on + note_off in one MIDI block
  then released a full-level tail where the oracle's fresh envelope released silence. `rearm` now
  resets exactly what naad's constructor sets.
- **Every filtered note opened with a 25 ms sweep.** 2.1.1 snapped the cutoff smoother to the base
  cutoff, but render multiplies by the brightness factor first, so the first frame's target was
  0.75 of it: 7990 Hz at frame 0, 6000 Hz by frame 1999 on an 8 kHz zone. 2.1.1's note that "a
  fresh voice is unaffected" was also wrong: fresh voices used to glide up from 0.
- **NaN or Inf `volume` put non-finite samples in the mix** (1000 of 1000). ADR 0004 applies the
  value, and its Context called it "clamped"; it was not. note_on now clamps to [-144, +24] dB,
  NaN to the floor. The stored field keeps the raw value, as the oracle stored it
  ([ADR 0004 amendment](docs/adr/0004-apply-zone-volume-db.md)).
- **A NaN pitch bend, or `pitchlfo_depth=nan`, silenced a held note for good**, even after the bend
  returned to 0. A non-finite effective speed now falls back to the unbent speed.
- **SFZ parity, checked against the oracle source:**
  - `loop_start`, `loop_end`, `offset` and `end` parse as usize, as the oracle did. 2.0.2 made them
    u32.
  - Octave arithmetic no longer wraps an i64 (`c4611686018427387903` was note 0).
  - `hikey=-0` is rejected, as Rust's `parse::<u8>` rejects it.
  - `#include` strips every surrounding quote.
  - Whitespace covers all 25 Unicode White_Space code points that `split_whitespace` uses, form
    feed included.
- **Parsed strings aliased the caller's buffer.** SFZ sample and include names, SF2 preset,
  instrument and sample names, and `n_load_wav`'s sample name all pointed into memory the caller
  owns. A host that reuses its read buffer renamed earlier samples, and the SFZ ones were not
  NUL-terminated, so `n_load_wav(str_data(name))` opened a garbage path. All are owned copies now.
- **The stream reader skipped the non-finite scrub** the other loaders apply. NaN or Inf in a
  64-bit float WAV reached the voice through it, and a NaN latches the SVF.
- **`n_read_file` treated a read error as end of file**, so a truncated or unreadable file could
  load as a shorter one. It is an error now.
- **Six allocation sites were growing the heap on routine calls:**
  - `n_engine_set_release_ms` and `n_engine_set_adsr`: 32 B per call. Release automation at 1 kHz
    meant 115 MB an hour. They now write the engine's own config in place.
  - `n_instrument_find_zone_rr`: 152 to 304 B per call. Now 0.
  - Each SFZ float token made a substring, three lowercased copies and a NUL-terminated copy on
    the heap. Now none, for any token under 64 bytes.
  - `n_load_wav`: at least 1 MB per call, even for a 244-byte file. Now 1,520 B.
  - Stretch: 2.8 MB less per 1-second ×2 call.

### Performance

Ten rotating rounds per tree against 2.2.1 (see `BENCHMARKS.md`):

| Benchmarks | Change | Faster in |
|---|---|---|
| `voice_count_scaling` | −7.6 % to −23.6 % | every round |
| `fill_buffer_stereo` / `fill_buffer_per_sample` | −10.2 % to −28.4 % | every round |
| filtered renders | −33.8 % and −37.9 % | every round |
| `interpolation_stereo` | −6.9 % | every round |
| `wsola_1sec_2x` | −0.8 % (flat) | 8 of 10 |

- **LFOs are gated on depth, not on the pointer.** Since 2.1.1 every voice owns persistent LFOs,
  so render took a sine per LFO per voice per frame at depth 0, plus a power on filtered voices.
  The oracle built an LFO only when its rate and depth were non-zero. Output is bit-identical, and
  this is most of the speed-up.
- The cubic Hermite is inlined by hand into the interpolation fast paths, bit-exact.
- The I/O work is bit-identical:
  - `sf2_pcm16_to_f32` sizes once and multiplies by 1/32768: 22.7 → 3.9 ms per million samples.
  - The non-finite scrub uses a raw pointer: 7.5 → 1.5 ms per 882k samples.
  - The stream reader copies by word, and `read_all` on a fresh reader hands over the decoded
    buffer.
- `n_stretch` and `n_stretch_ola` share their prologue, buffer setup and epilogue. That retires
  the roadmap's 49-line duplication; the two frame loops stay separate.
- A 4-accumulator dot product would make WSOLA 1.44× faster, but it is not bit-exact, so it was
  declined: playback accuracy over speed.

### Also

- **25 `#inline` attributes the compiler ignored are gone.** It printed a warning for each on every
  build, and binaries are byte-identical without them. The 9 it honours stay.
- **`cyrius fmt --check` passes on every source file.** The six roadmap failures were
  continuation-indent whitespace. Binaries are byte-identical.
- **`dist/nidhi.deps` is back, naming `hashmap`.** The SFZ fixes use the stdlib hashmap, whose seed
  resists hash flooding. `cyrius deps` reads the sidecar. A consumer that vendors
  `dist/nidhi.cyr` by hand needs `hashmap` in its own `[deps].stdlib`.
- **The SFZ float parser keeps the 6.7.5 floor.** It parses through a stack copy with `f64_parse`,
  not 6.7.9's `f64_parse_n`, with identical bits on 200,000 random tokens. Using `f64_parse_n`
  would have broken every pin from 6.7.5 to 6.7.8.
- **Six dead unprefixed SFZ helpers are removed**, so the unprefixed-name count in ADR 0005 drops
  from 86 to 80.
- README: the zones line says round-robin and SFZ sequences play, and the effects line says what
  changed.
- `tests/sfz.tcyr` passed an `NSfzInstResult` where an instrument was expected, since 2.0.2. The
  check passed by accident (it read the file list as the zone list). It now tests the instrument.
- `docs/port/22-mod-dsp.md` no longer says the chorus arguments "line up sensibly".
- `programs/smoke.cyr` prints 2.2.2.

### Verified

- **15 suites, 939 assertions, 0 failures.** By suite:
  - capture 19 → 48
  - effect_chain 32 → 35
  - engine 92 → 133
  - instrument 13 → 36
  - io 58 → 116
  - sample 65 → 76
  - sf2 29 → 42
  - sfz 126 → 190
  - stretch 62 → 87
  - golden 43/43 unchanged.

  Every new group was run alone against 2.2.1's code and fails there. Several crash, which is the
  defect.
- **Both differential probes can fail**, checked by planting a one-ulp change in the engine and
  in the WAV loader.
- **Fuzz 2 of 2.** `deps --locked`, `deps --verify`, `build --check-lib-sync` and `distlib --check`
  all pass. No `src/` warning remains, and `cyrius fmt --check` is clean.
- **The differential moves only where intended:**
  - 320 filtered engine cases (the snap and velocity tracking);
  - 8 released-sustain cases with a crossfade;
  - the chorus and reverb.

  The other 72 engine cases, the delay, compressor and limiter runs, 5 stretches, normalize, loop
  points and 4,100 interpolation positions are byte-identical to 2.2.1. So are 40 of the 43 WAV/AIFF
  fixtures through all three loaders; the other 3 are the multichannel files.
- **Consumer floor:** every pin from 6.7.5 to 6.7.18 builds and runs a program on
  `dist/nidhi.cyr` that:
  - renders high-pass with 0 bytes allocated;
  - parses SFZ with `default_path`;
  - loads a 6-channel WAV as 256 stereo frames;
  - opens the stream reader.

### Not fixed — on the roadmap

- A reverse-loop zone is silent without a start offset (oracle-faithful; the maintainer deferred
  it).
- SF2-spec items, all oracle-faithful: sampleModes 2 maps to Forward (the spec says no loop),
  `original_pitch` 128-255 is used as the root (the spec says 60), and `loop_end` past the sample
  is kept.
- SFZ `group=` / `off_by` exclusive classes (choke) and layered regions: nidhi plays one zone per
  note and maps `group=` to round-robin, as the oracle did.
- WSOLA amplifies output at the edges (oracle-faithful).
- Per-zone bus routing is still unimplemented.
- shravan 2.12.4's WAV stream decoder is genuinely incremental now, which unblocks a streaming
  `NStreamReader`.
- SF2 records still cost about 6× their file size on the heap (they are eagerly parsed).
- A few constructors in other modules leave `alloc` unchecked (`n_sample_from_mono`, `n_zone_new`,
  `n_instrument_new`, `n_sample_bank_new`).

## 2.2.1 — 2026-11-07

Toolchain and dependency release: `cyrius` 6.7.9 → **6.7.18**, and every dependency moved to its
newest tag, which is also the set that toolchain pins. **Render output is byte-identical to 2.2.0.**
One `src/` change takes up an API naad shipped for nidhi: **high-pass, band-pass and notch voices
no longer allocate** on the render path. Most render benchmarks run up to 4.7 % slower, a cost of
the 6.7.18 toolchain (measured below).

### Changed — toolchain and dependencies

| Dependency | Was | Now | Note |
|---|---|---|---|
| naad | 2.3.0 | **2.3.3** | pins 6.7.18 |
| hisab | 3.4.0 | **3.4.1** | pins 6.7.18 |
| shravan | 2.9.0 | **2.9.3** | pins 6.7.18 |
| goonj (transitive) | 2.1.0 | **2.3.1** | pins 6.7.18 |
| sankoch | 2.8.3 | **2.8.9** | the copy the 6.7.18 snapshot bundles |
| sakshi (transitive) | 2.5.8 | **2.5.10** | the copy the 6.7.18 snapshot bundles |
| bayan (transitive, new) | — | **1.11.1** | shravan's own dep: `dist/bayan-json.cyr` |

- **A consumer still needs cyrius 6.7.5 or later.** Measured again with a program built on
  `dist/nidhi.cyr`, resolving each pin's own snapshot and these tags: every pin from 6.7.5 to 6.7.18
  (6.7.5 and 6.7.9 to 6.7.18) builds and runs it, including a high-pass render that must allocate
  nothing. 6.7.2 and 6.7.4 fail at compile time on sankoch's `loop { }`, as with 2.2.0. dhvani pins
  6.6.10, so it still has to move its toolchain.
- **The `bayan` stdlib leaf is gone from `[deps].stdlib`.** nidhi listed it in July because shravan's
  consumers then had to supply bayan themselves. shravan 2.9.2 declares its own `[deps.bayan]`, the
  JSON-only bundle, and nidhi calls none of bayan. Keeping the leaf made cyrius link the full bayan
  instead: `build/nidhi-smoke` is 5,460,064 bytes with it and 4,610,552 without (4,182,464 on 2.2.0).
  `lib/bayan.cyr` is replaced by `lib/bayan-json.cyr`. A consumer's own manifest is unaffected.
- **`lib/` was regenerated from empty.** 48 files are byte-identical to the 6.7.18 snapshot, and the
  five git bundles (naad, hisab, shravan, goonj, bayan-json) to their tags' `dist/`. `cyrius deps
  --locked` confirms `lib/` and the lock are what the tags resolve. New: `lib/simd.cyr` (goonj's row
  kernels), `lib/slice.cyr`, `lib/bayan-json.cyr`. Gone: `lib/bayan.cyr`.
- **The sankoch/shravan order no longer decides decoding.** shravan 2.9.2 detects formats through its
  own `shravan_detect_format`. With sankoch moved below shravan, all 36 WAV/AIFF fixtures below still
  decode identically, and only `tests/io.tcyr`'s direct `detect_format` assertion fails. sankoch
  stays above shravan; `cyrius.cyml`, `tests/io.tcyr` and `CLAUDE.md` now say why.
- Two of the build's three duplicate-function warnings are gone (shravan 2.9.2 removed its duplicate
  `silk_bwexpander_32` and `silk_div32_varq`). `detect_format` remains.

### Fixed — high-pass, band-pass and notch voices allocated every sample

These three modes took naad's one-shot `filter_svf_process_sample`, which allocates a 32-byte
`SvfOutput` per channel per voice per sample: 180 MB/s at 64 voices, never freed by the bump
allocator. Low-pass has been allocation-free since 2.0.2. naad 2.3.2 added
`filter_svf_process_sample_into`, closing nidhi's request, and `nvf_process_stereo` now writes into
a 32-byte stack buffer instead. naad's allocating form is `alloc` plus `_into`, so the filter state
and output are unchanged by construction, and measured unchanged below.

- New test group in `tests/engine.tcyr`: all three modes at 8 and 64 voices allocate 0 bytes over 20
  blocks. Against the 2.2.0 `engine.cyr` each of its 6 assertions fails, at 531,712 bytes.
- `fill_buffer_stereo_filtered_hp_8v` is 4.3 % faster than 2.2.0, in all 8 rounds, despite the
  toolchain cost below (7.1 % faster built with 6.7.9).

### Changed in the dependencies, reaching nidhi

- **More WAV and AIFF files load.** shravan 2.9.2 and 2.9.3 decode 64-bit float WAV, 12-bit WAV and
  AIFF, and other non-byte depths in their whole-byte containers, where 2.2.0 returned
  `NIDHI_ERR_IMPORT` (or, for 12-bit AIFF, an empty sample). AIFF-C `fl32` decoded as integers and
  now decodes as float. Measured over 36 hand-built fixtures, written in Python rather than by
  shravan's encoder: these 5 differ from 2.2.0, each now correct, and the other 31, hostile headers
  included, are byte-identical through all three of `n_load_wav`, `n_load_wav_from_memory` and the
  stream reader.
- **The one-shot decode ceiling doubled**, to 2^26 interleaved samples (about 12.7 minutes of 44.1 kHz
  stereo). Past it shravan refuses before allocating, and nidhi still reports `NIDHI_ERR_IMPORT`.
- naad 2.3.2 lets `comb_filter_new` and `voice_manager_new` return an error. Neither can reach one
  from nidhi: the delay slot's length is tested against `VEC_CAP_MAX` before the call (2.1.3), and the
  voice manager gets constant, valid modes.
- No hisab function is called from `src/`, so hisab 3.4.1's changed answers do not reach nidhi.

### Verified

- **Render output is byte-identical to 2.2.0** on 6.7.9: the same 145,420-line differential, and a
  wider 268,305-line one with high-pass, band-pass and notch engine cases, before and after the
  filter change.
- **All 176 extreme inputs and the 120 sample-rate cases give identical results** on 6.7.9 and 6.7.18.
- **The 6.7.10 to 6.7.18 language changes do not reach nidhi.** They rework struct values, generics,
  vectors, multi-value receives and method calls; nidhi has no type annotations in `src/`, no
  enums, `for` loops, float literals or method calls.
- **15 suites, 672 assertions, 0 failures**, no `#must_use` warning. Fuzz 2 of 2. `deps --verify`,
  `deps --locked`, `build --check-lib-sync` and `distlib --check` pass. `dist/nidhi.cyr` differs from
  2.2.0 in its version line and the filter change.
- ⚠ **Most render benchmarks are slower, and the 6.7.18 toolchain is why.** A third tree, 2.2.1
  built with cyrius 6.7.9 (same dependency bundles byte for byte), splits it: on 6.7.9, 2.2.1 is
  0 to 7.1 % faster than 2.2.0, and the same source built with 6.7.18 is 1.1 to 6.5 % slower than
  that. Net, `voice_count_scaling` and `fill_buffer*` run −0.5 % to +4.7 % against 2.2.0 (low-pass
  filtered +4.7 %, 64 voices +3.5 %, slower in all 8 rounds for the 8- to 64-voice cases). The
  stdlib changes on these paths are cold or unused, which points at 6.7.18's code generation or
  layout; not narrowed further. Eight rounds per tree: see `BENCHMARKS.md` and
  `bench-history.csv`.

### Found, not fixed

- **A reverse-loop zone is silent unless it has a start offset.** The voice starts at offset 0, steps
  backwards and ends after one frame. The Rust oracle does the same, so the fix is a deliberate
  divergence; it is on the roadmap.

### Also

- `programs/smoke.cyr` prints 2.2.1.

## 2.2.0 — 2026-11-07

Toolchain and dependency release: `cyrius` 6.6.20 → **6.7.9**, and every dependency moved to the
set that toolchain pins. **No `src/` change, and output is byte-identical to 2.1.3.** It is a minor
because a consumer now needs a newer toolchain: **cyrius 6.7.5 or later.**

### Changed — toolchain and dependencies

| Dependency | Was | Now | Why this tag |
|---|---|---|---|
| naad | 2.2.5 | **2.3.0** | pins 6.7.9; 2.3.1 onward needs 6.7.18 |
| hisab | 3.3.7 | **3.4.0** | pins 6.7.9; 3.4.1 needs 6.7.18 |
| shravan | 2.8.2 | **2.9.0** | pins 6.7.9; 2.9.1 onward needs 6.7.18 |
| goonj (transitive) | 2.0.6 | **2.1.0** | pins 6.7.9; 2.1.1 onward needs 6.7.18 |
| sankoch | 2.8.1 | **2.8.3** | the copy the 6.7.9 snapshot bundles |
| sakshi (transitive) | 2.5.7 | **2.5.8** | the copy hisab declares and the 6.7.9 snapshot bundles |

- ⚠ **A consumer now needs cyrius 6.7.5 or later.** Measured with a program built on
  `dist/nidhi.cyr`, resolving each pin's own snapshot and these tags. 6.7.5 and 6.7.9 build and
  run. 6.7.2 to 6.7.4 fail on sankoch 2.8.3's `loop { }` (`expected '=', got '{'`), and 6.7.1 and
  below fail earlier. Every failure is at compile time. naad 2.3.0 and goonj 2.1.0 report 6.7.2,
  which is right for them, since neither pulls sankoch in. dhvani pins 6.6.10 and nidhi 2.1.2, so it
  moves its toolchain to take this release.
- **hisab 3.4.0 retires 27 public names, and none reaches nidhi.** None appears in `src/`, the
  tests, the fuzzers or `programs/`, and `src/` calls no hisab symbol directly.
- **sakshi stays at 2.5.8.** 2.5.9 and 2.5.10 also pin 6.7.9, but hisab and goonj report that 2.5.10
  warns on every compile that `lib/` shadows the snapshot's copy.
- **`lib/` was regenerated from empty.** 47 files are byte-identical to the 6.7.9 snapshot, and the
  four first-party bundles to their tags' `dist/`. `cyrius deps --locked` confirms `lib/` and the
  lock are what the tags resolve, and replaying `lib sync` and `deps` from an empty `lib/`
  reproduces both byte for byte. No file was added or removed.
- **`dist/nidhi.cyr` differs from 2.1.3 only in its version line.**
- **sankoch stays above shravan.** Both still define `detect_format` at these tags.

### Verified — nothing moved

- **The 6.7 language changes do not reach nidhi.** Outside comments and strings it has no lone `!`
  (a no-op until 6.7.3, so a real one would have flipped), no `~`, no `>>>`, no unary minus, and no
  `true`, `false`, `const`, `do`, `dyn`, `impl` or `trait` used as a name. Every build passes the
  6.7.7 forward-call arity check, and the warnings match 6.6.20's class by class.
- **Render output is byte-identical to 2.1.3**: the same 145,420-line differential used for 2.1.3,
  with three full engine configurations, five stretch cases and four effects.
- **All 176 extreme inputs give identical results on 6.6.20 and 6.7.9**, exit codes and output
  digests included, and the 120 sample-rate combinations give an identical table. Every 2.1.3 guard
  holds.
- **15 suites, 666 assertions, 0 failures.** Fuzz 2 of 2. `deps --verify`, `build --check-lib-sync`
  and `distlib --check` pass.
- **Benchmarks are flat** over eight interleaved runs per toolchain: see `BENCHMARKS.md`.

### Also

- `CLAUDE.md`'s Quick Start uses `cyrius test tests`. 6.7.6 deprecated `cyrius tests`, which goes in
  the next release.
- `programs/smoke.cyr` prints 2.2.0.

## 2.1.3 — 2026-11-07

Toolchain and dependency release: `cyrius` 6.6.3 → **6.6.20**, and every dependency moved to the
set that toolchain pins. The move itself was the small part. One of its fixes stopped `n_load_wav`
working at all, and a second broke two paths with the whole suite still green.

### Changed — toolchain and dependencies

| Dependency | Was | Now | Why this tag |
|---|---|---|---|
| naad | 2.2.2 | **2.2.5** | pins 6.6.20; its changelog calls this the matched set |
| hisab | 2.11.2 | **3.3.7** | pins 6.6.20; 3.4.0 onward needs 6.7.x |
| shravan | 2.8.0 | **2.8.2** | pins 6.6.20 |
| goonj (transitive) | 2.0.4 | **2.0.6** | pins 6.6.20 |
| sankoch | 2.7.10, transitive | **2.8.1**, declared | the copy the 6.6.20 snapshot bundles |
| sakshi (transitive) | 2.4.11 | **2.5.7** | the copy the 6.6.20 snapshot bundles |

- **hisab's major version does not reach nidhi.** Its 3.0.0 `Result` migration changed 48
  signatures, but `src/` calls no hisab symbol directly, and naad 2.2.5 moved its own call sites.
- **`lib/` was regenerated from empty.** `cyrius deps` over the 2.1.2 tree left 6.6.3 copies of
  `callback`, `mmap`, `sync*` and `thread*` beside 6.6.20's `alloc` and `vec`, and kept the old and
  new commit line for every dep in `cyrius.lock`. `deps --verify` passed anyway, because it hashes
  what is on disk. Now 47 files are byte-identical to the snapshot and the four first-party bundles
  to their tags' `dist/`. `callback.cyr` is gone; `alloc_cx`, `chrono`, `hashmap_fast` and `poison`
  are new.
- **`thread` joins `[deps] stdlib`.** sankoch includes `lib/thread.cyr` and calls `mutex_lock`.
  Only shravan's old sidecar put that file in `lib/`; on a clean resolve it came from outside `lib/`
  and outside the lock.
- **`dist/` regenerated with `cyrius distlib --all`, and `dist/nidhi.deps` is gone.** Since 6.6.18 a
  sidecar lists only what the bundle's named deps do not already bring, which here is nothing.
  naad 2.2.5 publishes the same way. A program including `dist/nidhi.cyr`, with nidhi's deps
  declared, loads a WAV through `decode_file`, renders and stretches.

### Fixed — regressions this toolchain would have shipped

- **`n_load_wav` refused every audio file.** sankoch and shravan both define a global
  `detect_format`, and sankoch resolved transitively, after shravan. Under 6.6.3 shravan's own call
  bound shravan's definition, the latest one seen at that point. 6.6.20 fixed that: "a redefined fn
  binds every call to its LAST definition, as the warning always said". So `decode_file` ran
  sankoch's detector, got `-4` for a valid WAV, and failed. `tests/io.tcyr` caught it as a SIGSEGV.
  `[deps.sankoch]` is now declared above `[deps.shravan]`, and a named assertion reports a
  reordered manifest before the crash. Both repos still define the name at their latest tags, so
  this order is a standing rule, and a consumer on 6.6.20 or later needs it too. dhvani and jalwa
  already have it.
- **`n_stretch` and `n_stretch_ola` hung on a huge ratio.** `f64_to` has saturated since 6.6.8. With
  input shorter than a frame and `input_len * ratio` at or past 2^63, the length used to cast to
  `i64::MIN` and skip the push loop by accident; it now casts to `i64::MAX` and pushes until the
  process dies. Both now test in f64 against `VEC_CAP_MAX` first and return an empty result, as
  they do for a non-positive or non-finite ratio. Lengths from 2^28 to 2^63, which no vec can hold
  on any toolchain, are refused the same way.
- **`FX_DELAY` ended the process at an absurd sample rate**, the same way: `sr * 0.3` reached
  naad's floor-only `delay_line_new` as `i64::MAX`. It now tests `delay_len_overflows` first and
  leaves a None slot, as the reverb and chorus branches already did. **This changes behaviour:**
  +Inf, f64::MAX, 1e300 and 1e30 used to build a working 1-sample delay and are now passthrough.

The suite and both fuzzers passed through both of the last two. The bug was found by reading naad's
and goonj's changelogs, which record the same failure.

### Fixed — already wrong before this release

- **A finite read position at or past 2^63 read outside the sample.** `n_sample_read_cubic` and
  `n_sample_read_stereo_interpolated` guarded with `n_is_finite`, which a position like 1e30 passes.
  `idx - 1` or `idx + 2` then wraps, both bounds tests succeed, and the fast path loads from just
  before the buffer, returning garbage or ±Inf instead of silence. It happened on 6.6.3 and 6.6.20
  alike; only the garbage differed. The guard is now `n_pos_in_range`, |x| < 2^53, which is the same
  one mask and one compare, and also covers NaN and ±Inf.
- **`n_engine_new` with a NaN, ±Inf, zero or negative sample rate segfaulted on the first render.**
  A 2.1.1 regression. Moving LFO construction into `n_voice_new` dropped the check note-on had, so
  naad's error code sat in the LFO slot, and render, which gates on `!= 0`, dereferenced it. The slot
  now holds 0, the oracle's `Lfo::new(..).ok()`. The engine still builds and the note still plays,
  without its filter or LFOs. It does not refuse the rate: the oracle's constructor cannot fail, and
  an error code from a function nobody checks would only move the wild pointer to the caller.
- **A +Inf sample rate put non-finite samples in the mix**, hidden behind that crash. Also 2.1.1:
  `n_amp_envelope_rearm` wrote the rate through a setter that skips validation, where the oracle
  rebuilt the envelope per note and took its fallback of (0, 0, 1.0, 0.01, 44100). naad then computed
  `0 * Inf` on every tick. `rearm` now asks `validate_sample_rate` and takes the same fallback.

### Numerics moved

Render output is **not bit-identical** to 2.1.2, with no intended audio change. Upstream rewrote
`f64_sin`/`f64_cos` (6.6.9) and `f64_pow` (6.6.10) and naad moved; this measures the sum of it, not
each cause. Same arithmetic-only input on both toolchains, 145,408 samples across three full engine
configurations, five stretch cases and four effects:

- Worst difference **6.8e-13**, or **−243 dB** relative to peak. The floor of 24-bit audio is about
  −144 dB.
- Delay, chorus and limiter are bit-identical. `tests/golden.tcyr` passes unchanged.
- The guards above contribute nothing: 2.1.2's `src/` and this `src/` on 6.6.20 are byte-identical
  over the same run.

### Verified

- **15 suites, 666 assertions, 0 failures** (573 existing, 93 new). Fuzz 2 of 2. `deps --verify`,
  `build --check-lib-sync` and `distlib --check` all pass.
- **176 extreme inputs through both toolchains**, one process per case, with a timeout and a memory
  cap. On 6.6.20 no stretch or effect case hangs or aborts, and every read outside the sample is
  silent.
- **120 sample-rate combinations** on 6.6.20: 12 rates from NaN to f64::MAX, across all five loop
  modes, with a plain and a fully modulated zone. No crash, no hang, no non-finite sample.
- **Each new test was mutation-checked.** Removing either length guard, restoring `n_is_finite`,
  moving sankoch below shravan, dropping the LFO check or dropping `rearm`'s fallback each fails its
  suite. Dropping the LFO check reproduces the original SIGSEGV.
- **Benchmarks show no measurable change**, on a noisy machine: see `BENCHMARKS.md`.

### Not fixed

- **shravan's `silk_div32_varq` is defined twice with different overflow handling**, and its decoder
  now binds the encoder's copy under the same 6.6.20 rule. That is Opus decode only, no nidhi test
  reaches it, and shravan 2.8.2 reports no numeric movement. Not checked here.
- **Seven `cyrius fmt --check` failures** carry over unchanged. CI does not gate them.

### Also

- `tests/io.tcyr` spells `O_WRONLY | O_CREAT | O_TRUNC` instead of a bare `577`.
- `programs/smoke.cyr` printed `nidhi 2.0.0` through every release since the port.
- Comments describing `f64_to` as returning `i64::MIN` are corrected.

## 2.1.2 — Unblocked by cyrius 6.6.3

Toolchain-pin release. `cyrius` 6.6.2 → **6.6.3**; no source change.

6.6.2 could not compile this project. `#inline` became a real directive at cyrius
v6.5.63, which taught the compiler's PASS 2 to arm it — but PASS 1, the
declaration-collection scan, was never taught to CONSUME the token. An unconsumed
directive there falls through to the catchall and **terminates the scan**, so every
declaration after the first `#inline` went unregistered and the next `#derive`d
struct reached the parser as an unknown top-level token. The error named the struct,
which was innocent, hundreds of lines from the real trigger.

cyrius 6.6.3 closes both halves in all seven per-target compiler forks. Re-vendored
and rebuilt against it; tests green.

## 2.1.1 — 2026-08-31

**note_on now allocates nothing.** 264 B (pre-2.1.0) → 72 B (2.1.0) → **0**.

And the reason it took three releases is worth recording: 2.1.0 filed the last 72 B as
"upstream-gated on naad". **That was wrong, and the error was systematic.**

### The mistake

Every "naad gives no way to re-arm X" claim in this repo was written by grepping naad for a named
`*_reset` or `*_set_params` function, finding none, and concluding the capability was absent —
without ever reading the struct declaration one screen above.

**79 naad structs carry `#derive(accessors)`**, which generates a setter for every field.
`struct Adsr` exposes `attack_time`, `decay_time`, `sustain_level`, `release_time` and
`sample_rate` as settable fields, and naad's own constructor writes them through exactly those
generated accessors. `struct Lfo` exposes `phase`. On top of that
**`modulation_lfo_set_frequency` already existed** as a validating setter — I asserted its
absence having only ever searched for `*_reset`.

nidhi already consumed one of these accessors (`Adsr_attack_time` in `tests/envelope.tcyr`), so
the mechanism was demonstrably reachable the whole time.

An audit of every naad claim across the repo found this pattern in five files. The corrections
are applied; the 2.1.0 entry now carries a warning rather than being silently rewritten.

### Fixed — per-note allocation is zero

- **Amp envelope**: each voice keeps one `Adsr` for the life of the engine. `n_amp_envelope_rearm`
  re-points it at the new zone's parameters via the derive accessors. No reset is needed —
  `envelope_adsr_gate_on` sets `state=ATTACK`, `stage_samples=0`, and `envelope_adsr_next_value`
  recomputes `current_value` from `stage_samples` in every branch, so nothing of the previous
  note survives the first tick.
- **Filter envelope**: same, held persistently per voice. A zero `filter_env_depth` is what
  disables it, so the render path now gates on depth rather than on a null pointer.
- **LFOs**: `modulation_lfo_set_frequency` + `Lfo_set_phase(lfo, 0)`. nidhi only builds SINE
  LFOs, whose output depends on phase and frequency alone, so the sample-and-hold rng and latch
  are untouched by this shape.

Render output is **bit-identical** — verified against the same 24,576-sample differential used
for 2.0.7.

### Fixed — a reused voice inherited the previous note's cutoff

The per-voice cutoff smoother is persistent, and `note_on` never reset it: a voice picking up a
new note glided over ~5 ms from the **old** note's cutoff into the new one — an audible filter
sweep at the start of every note on a busy voice. `note_on` now snaps the smoother to the new
note's own cutoff.

Precisely the defect `filter_svf_reset` was added to `nvf_reinit` to fix in 2.1.0, one field
over — and it was found by the same audit, not by a test. ⚠ **Output-changing** for a reused
voice whose new zone has a different cutoff; a fresh voice is unaffected.

### Changed — the upstream filing moved to the right repo

The two issue documents added under `docs/development/issues/` in the previous turn are gone.
An issue in nidhi's docs is a note to itself; it does nothing for naad.

- The **ADSR/LFO** request was **withdrawn** — it was wrong, and the work is done here instead.
- The **allocation-free four-output SVF core** request is real (`filter_svf_process_sample`
  genuinely allocates 32 B/call and no `_into` variant exists) and is now filed in **naad's own
  roadmap**, matching naad's convention for consumer-filed items.

Its supporting argument was also corrected: naad's out-param pattern appears **at least six**
times, not twice (`panning_pan_mono_into`'s header names `reverb_process_core` as the split it
follows — the strongest precedent, and it was missed), and the claim that nidhi could not fix it
"without forking DSP" was **false**. `filter_biquad_process_sample` is an allocation-free naad
filter covering high-pass, band-pass and notch. So the item is **not blocking**, and every
"gated on naad" phrasing in the roadmap, state.md and the benchmark docs is corrected.

### Quality
- **15 suites / 573 assertions / 0 failures**, fuzz 2/2, zero `#must_use` warnings.
- `tests/engine.tcyr` now asserts per-note allocation is exactly **0**, and that a reused voice
  is filtered by its own cutoff.

## 2.1.0 — 2026-08-31

First minor since the port. Three substantive changes, two ADRs, and one breaking rename.

### Fixed — zone `volume` was parsed, inherited, stored, and never applied

`NZone.volume_db` came in from the SFZ `volume=` opcode, was inherited through `<group>` and
`<global>`, was clamped and stored, was exposed through a public accessor — **and read by
nothing**. Voice amplitude was `velocity_curve × envelope × pressure`, with no dB term anywhere.

`<region> volume=-6` rendered at full level. Worse, the *relative* balance a multi-region
instrument encodes was silently discarded: a layered patch with `volume=-3` on its soft layer
and `volume=0` on its hard layer played both identically — not slightly wrong, the wrong
instrument.

**The oracle had the same gap**, so this is a deliberate divergence rather than a parity repair
([ADR 0004](docs/adr/0004-apply-zone-volume-db.md)). Applied once at note-on via naad's
`naad_db_to_amplitude`, because a zone's volume cannot change for the life of a voice — one
`f64_pow` per note-on, nothing per frame. Guarded by `if (vol_db != 0)`, so a zone that never
sets `volume` renders bit-identically to 2.0.7.

⚠ **This changes rendered audio** for any zone with a non-zero `volume`, which is most real SFZ
instruments. Anyone who compensated by pre-scaling their samples will need to undo that.

### Fixed — `note_on` allocated a filter per note

Every voice already owns an `NVoiceFilter` from `n_voice_new`; `note_on` threw it away and built
a fresh one — the struct plus **two naad SVFs per note**, never reclaimed, because the
allocator's free is a no-op. `nvf_reinit` now re-arms the voice's own filter in place.

**Measured: 264 → 72 bytes per note_on/note_off pair.**

Reuse is behaviour-preserving, not merely cheaper: `filter_svf_set_params` validates frequency
and q exactly as `filter_svf_new` does, and `filter_svf_reset` zeroes `ic1eq`/`ic2eq` —
*precisely* the two state variables the constructor zeroes. The reset is load-bearing: without it
a new note inherits the previous note's integrator state and starts mid-ring.

The remaining 72 B is the envelope and LFOs. ⚠ **This release claimed that half was
"upstream-gated" on naad. That was wrong** — see 2.1.1, which took it to zero with no upstream
change. `struct Adsr` and `struct Lfo` are `#derive(accessors)`, so every parameter is already
settable, and `modulation_lfo_set_frequency` already exists. The claim came from grepping for a
named `*_reset` function and never reading the struct declaration.

### Changed — the streaming reader decodes once instead of twice

`n_stream_reader_open` ran a full `wav_decode` purely to read the format header, **threw the
samples away**, and then `read_chunk` fed the entire file back through shravan's stream decoder
to recover them — 85.9 ms and 14.4 MB of never-reclaimed heap on a 10 s file *before the first
chunk*, which is the opposite of what a streaming reader is for. `read_chunk` also rebuilt its
`pending` buffer into a fresh vec on every call, so `read_all` was two more full copies.

The decoded buffer now lives on the reader and chunks are a cursor into it. That drops the
shravan streaming shim, the pending buffer, and the file-data/offset bookkeeping entirely, and
`total_frames` is derived from the **decoded** data rather than the header's declared total —
which makes the 2.0.2 disagreement (correct `total_frames`, 1013 frames returned) unrepresentable.

Honest about what this is *not*: still not incremental. `open()` holds the whole decoded file.
Genuinely streaming needs an incremental decoder from shravan; the current one is
buffer-then-decode-once, which is the defect behind that 4 KB truncation bug.

### Changed — BREAKING: `CC_*` → `N_CC_*`

The 13 RIFF/SoundFont chunk fourccs in `src/sf2.cyr`. They sit in exactly the namespace a codec
dependency grows into — **shravan already parses RIFF** — and Cyrius is *silent* on a duplicate
`var`, so a future `CC_RIFF` there would resolve last-definition-wins with no diagnostic and the
SF2 parser would quietly stop recognising chunks. Also `ignore_i` → `n_ignore`, added in 2.0.6
and about as collision-prone a name as ships in a flat namespace.

### Deliberately NOT done — the other 86 unprefixed names

[ADR 0005](docs/adr/0005-namespace-prefix-scope.md). 88 top-level names in `src/` skip the
mandatory `n_`/`N` prefix. Measured this release: **0 collisions across all 6,478 top-level names
in the 46 files in `lib/`** — so the benefit is preventive, and the measurement is not close.

The two with a *named* forward path are renamed above. The rest waits because the naming
questions are not mechanical (`nvf_*` already starts with `n` but not `n_`; `Sf2Shdr` → `NSf2Shdr`
is consistent and ugly), a partially-applied rename in a flat-namespace language is a live hazard
rather than a cosmetic one, and an 88-symbol diff touching every file would bury the three
changes above — and reviewability is what catches the subtle one. The ADR records the per-family
decisions the next attempt needs.

### Quality
- **15 suites / 571 assertions / 0 failures**, fuzz 2/2, zero `#must_use` warnings.
- Benchmarks hold within run-to-run noise of 2.0.7 (`wsola_1sec_2x` 221 ms,
  `fill_buffer_stereo/16` 1.973 ms, `voice_count_scaling/64` 13.6 µs).
- New coverage: zone volume ratios (−6 dB → ×0.501, +6 dB → ×1.995), per-note allocation,
  sequential chunk reads, and that opening a file does not hold multiple decoded copies.

## 2.0.7 — 2026-08-31

Performance. **Every change is bit-identical** — no audio output moves.

| | 2.0.6 | 2.0.7 | |
|---|---:|---:|---:|
| `wsola_1sec_2x` | 874.7 ms | **217.7 ms** | **4.02×** |
| `interpolation_stereo` | 170 ns | **60 ns** | **2.83×** |
| `interpolation_cubic` | 87 ns | **37 ns** | **2.35×** |
| `voice_count_scaling/64` | 21.761 µs | **13.245 µs** | **1.64×** |
| `fill_buffer_stereo/16` | 2.945 ms | **1.901 ms** | **1.55×** |
| `fill_buffer_stereo_filtered_8v` | 2.063 ms | **1.511 ms** | **1.37×** |

`fill_buffer_stereo/16` is now 1.901 ms against an 11.6 ms budget — **6.1× real-time headroom**,
up from 3.9×.

### How bit-identity was established

A render differential dumps **24,576 samples** as raw bit patterns across 8 configurations —
mono and stereo source, forward loop, crossfaded loop, low-pass, high-pass, pitched, key-tracked,
each over three blocks with a note-off partway. Captured before the first edit and re-compared
after every one; `cmp` clean throughout. The WSOLA path additionally has `tests/golden.tcyr`,
which asserts output *values* against the retired Rust oracle — the coverage 2.0.4 captured
specifically so a change like this could be made safely.

### Optimised

- **WSOLA correlation search → raw-pointer dot product** (`src/stretch.cyr`). ~88M element pairs
  per one-second stretch, every one going through `vec_get`'s two bounds tests, twice over. The
  callers have already proven both spans in range.
- **`prev` is now an index into `input`, not a copy.** It was a fresh `frame_size` vec built per
  frame — but the frame is a pure slice of `input`, and the loop guard already proves the whole
  span in range, so the copy allocated and memcpy'd for nothing: ~2.8 MB per stretch on an
  allocator that never reclaims.
- **Interpolation interior fast path** (`src/sample.cyr`). The four taps span `idx-1 .. idx+2`,
  so a single test — `idx - 1 >= 0 && idx + 2 < frames` — proves all of them in range, *including*
  for stereo, because the highest element touched is `(idx+2)*2+1 ≤ 2*frames-1` under exactly
  that condition. Eight per-tap helper calls (each with two bounds tests, three accessor calls,
  and `vec_get`'s own bounds test) collapse to eight raw loads. Zero-padding semantics stay on the
  edge path. ⚠ That test must stay exactly as written: an off-by-one is a silent OOB read.
- **Hermite coefficients are literal bit patterns** — they were rebuilt with two divides and
  three negations on every interpolated sample.
- **Filter key-tracking folded into `base_cutoff` at note-on.** Both inputs (the voice's note and
  its `fil_keytrack`) are written once and never mutated, so the render path was paying an
  `f64_pow` — an x87 ln+exp pair — per sample per voice for a constant. Multiplication order is
  unchanged, `(base × keytrack) × env × lfo`, which is why it stays bit-identical.
- **Non-allocating `n_instrument_find_first_zone`** for `note_on`, which previously called
  `find_zones` (allocating a vec of *every* match), took element 0, then scanned the zone list a
  second time comparing pointers to recover its index. Two O(Z) passes and ~1 KB of unreclaimed
  heap per note-on. `n_instrument_find_zones` is untouched — it is public API and tests use it.
  Deliberately *not* reused: `find_zone_rr` advances the round-robin counter and picks a group
  member, so substituting it would silently change zone selection for every grouped instrument.
- **`nvf_set_cutoff` literal hoists** — 0.49, 20.0 and the 0.5 hysteresis threshold were rebuilt
  with divides per sample per filtered voice.
- Widened one more `inst == 0` guard to `<= 0` in `n_engine_note_on`; negative error codes from
  `sf2_parse` / `n_load_wav` were still passing through it.

### Added — a benchmark that is meant to look bad

`fill_buffer_stereo_filtered_hp_8v` (1.797 ms) runs the same workload as the low-pass case
(1.511 ms) with `FILTER_HIGHPASS`. The **19 % penalty** is naad shipping an allocation-free SVF
core for low-pass *only*; high-pass, band-pass and notch voices still take the allocating
one-shot path at ~180 MB/s at 64 voices. Every other benchmark in the file sets `FILTER_LOWPASS`,
so this gap had no way to show up. Tracked for 2.1.0, gated on a naad change.

### Not done, deliberately

**PERF-03 layer 3** (the Cauchy–Schwarz early-exit prune) stays rejected. It is a numerical
heuristic with a hand-tuned margin, not an exact transformation, and it would trade audio
accuracy for speed against an explicit project rule. The two layers that *are* exact delivered
4.02× on their own.

### Quality
- **15 suites / 556 assertions / 0 failures**, fuzz 2/2, zero `#must_use` warnings.
- Before/after recorded in `bench-history.csv` per CLAUDE.md.

## 2.0.6 — 2026-08-31

Latent-hazard closeout. Every item is reachable by a **consumer** rather than by nidhi's own
code — and `dist/nidhi.cyr` is a public bundle, so "no in-tree caller does this" was never a
defence. Three ADRs, 556 assertions (up from 518).

### Fixed — `#derive(accessors)` re-opened states Rust made unrepresentable

This is the through-line for most of the release. Rust kept these fields **private**, so the bad
states could not be constructed; the derive generates a public setter for every one of them.

- **`n_effect_apply` dispatched on a mutable tag.** Rust's `EffectType` was an enum whose
  variant *carried* the state, so tag and payload could not disagree. Retagging a live
  `FX_REVERB` slot to `FX_CHORUS` handed a `Reverb*` to `effects_chorus_process_sample` — a wild
  read inside the audio callback. `NEffectSlot` now records a `state_type` at construction and
  dispatches on that; a mismatched slot passes through untouched. **Highest-severity item here.**
- **`NSampleRecorder_set_channels(r, 0)`** was an integer divide-by-zero in `n_recorder_frames`.
  Treated as mono.
- `NTimeStretcher_set_frame_size(s, -1000)` was already closed at the consumer in 2.0.3.

### Fixed — memory safety

- **`n_engine_fill_buffer(e, buf, n)` never checked `n` against `vec_len(buf)`.** Rust derived
  the frame count *from* `buffer.len()`, so over-asking was unrepresentable; the port took a
  separate length and trusted it, and `vec_set` past the end is `_vec_die` → `exit(1)` inside the
  audio callback. Both the mono and stereo fills now clamp.
- **A non-finite read position wrapped past every range guard.** `f64_to` is a raw `cvttsd2si`:
  `NaN` or an out-of-range position yields `i64::MIN`, and `idx - 1` then wraps to `i64::MAX`, so
  the "before the start" *and* "past the end" checks both read as in-range. `n_sample_read_cubic`
  and `n_sample_read_stereo_interpolated` reject non-finite up front.
- **The fourth unsaturated `f64_to`** (`n_adsr_config_is_default_sfz`) — an absurd `sample_rate`
  made the threshold negative, which *inverts* that predicate rather than merely widening it.

### Fixed — aliasing where Rust took by value

Same class as the `set_release_ms` fix in 2.0.2, now swept: `n_zone_with_adsr`,
`n_zone_with_filter_envelope` and `n_engine_set_adsr` stored the caller's `NAdsrConfig` pointer.
One config handed to several zones made them share mutable state, and a later
`NAdsrConfig_set_*` rewrote every one of them at once. All three now copy.

⚠ `tests/zone.tcyr` previously asserted `NZone_adsr(za) == cfg` — it was **pinning the aliasing
itself**. Replaced with value equality plus a proof that mutating the source config reaches
neither of two zones built from it.

### Fixed — `-0.0` broke the SFZ inheritance sentinel

`sfz_inh` decides "was this opcode explicitly set?" by comparing against the default as a raw
**bit pattern**, and `-0.0` is `0x8000…0`, not bit-equal to `+0.0`. The oracle compared with
`== 0.0`, where `-0.0` *is* equal. So `<global> volume=-6` + `<region> volume=-0` inherited
`-6.0` in Rust and stayed at `-0.0` here — and at the `has_ampeg` gate, `ampeg_attack=-0` made
the port wire a 1-sample-release ADSR the oracle never wired at all. `sfz_f64` now normalises
`-0.0` at the parse site: one fix for all 36 inheritance sites, and behaviour-preserving
downstream (same amplitude, same pan, same envelope).

### Decided — two open questions closed with ADRs

- **[ADR 0002](docs/adr/0002-nan-clamps-to-the-bound.md) — a NaN parameter clamps to a bound.**
  `f64_min`/`f64_max` are built on `f64_lt`/`f64_gt`, which return 0 for a NaN operand, so
  `n_zone_with_tune(z, NaN)` → `-12800` and `n_zone_with_pan(z, NaN)` → hard left, both finite,
  where Rust's `f32::clamp` propagates NaN. **Kept deliberately**: a NaN reaching the SVF latches
  the voice for its whole life, and nidhi stops non-finite audio at every other boundary already.
  Now pinned — finiteness *and* the specific bound.
- **[ADR 0003](docs/adr/0003-serde-is-not-ported.md) — serde is not ported.** The Rust crate
  derived `Serialize + Deserialize` on ~18 public types. **Four documents claimed the port
  carried this forward and none of it exists** — `grep '#derive' src/` is 100 % `accessors`. The
  2.0.3 audit found this independently in five of its six module groups. `CLAUDE.md`,
  `src/error.cyr` (which pointed readers at `zone.cyr` "for an example" that never had it),
  `docs/port/01-PLAN.md` D2 and `docs/port/16-serde-and-testing.md` are corrected. Implementing
  it is a feature for 2.1.0, not a repair: `NZone` has 32 fields against a 16-field guidance, and
  Cyrius has no traits, so there is no `Deserialize` to derive.

### Quality
- **15 suites / 556 assertions / 0 failures**, fuzz 2/2, zero `#must_use` warnings.

## 2.0.5 — 2026-08-31

Coverage backfill. Every Rust `#[test]` the 2.0.4 audit named as having no Cyrius counterpart now
has one, recovered from git history now that `rust-old/` is gone.

**518 assertions, up from 441.** Nothing failed on first run — these paths were correct, they
were simply never asserted, which is exactly what makes them cheap to break later.

### Added — envelope

- **`amp_envelope_zero_attack`.** `attack_samples=0, decay_samples=0` must settle at sustain.
  Not an edge case: this is the shape of the **default** config and of every SFZ region with no
  `ampeg` opcodes — the most common configuration in production, and it had no assertion
  anywhere.
- **`amp_envelope_smooth_release_from_mid_attack`.** Releasing part-way up the attack ramp must
  ramp *down* from the current level, not restart from 1.0 — otherwise the envelope jumps up on
  note-off, an audible click. Every existing release assertion released from a settled sustain,
  so this path was untested.

### Added — SFZ

- `parse_empty_file`, and `invalid_opcode_ignored` (unknown opcodes must be dropped silently
  without derailing the rest of the region).
- **`loop_mode_mapping`, all six oracle cases.** `no_loop` and `one_shot` are not recognised
  names in the mapper — they reach `OneShot` through the same default as an unknown token, which
  is exactly why the oracle asserted all six explicitly rather than trusting the fall-through.
- **`loop_start` / `loop_end` values** — the suite asserted the loop *mode* but never the
  numbers, on the path 2.0.2 rewrote to `sfz_u32`.
- **Wiring exercised by nothing in the repo**: `resonance` / `fil_resonance` (both spellings),
  `pitchlfo_freq` / `pitchlfo_depth`, `fillfo_freq` / `fillfo_depth`, and the `<curve>` header.

### Added — the oracle's maximal Zone builder chain

`rust-old/src/lib.rs`'s round-trip test built a Zone through **23 chained builders**, and
`docs/port/20-mod-core.md` called it "the single best fixture for Zone field parity" — while
citing it by *line number* rather than reproducing it, so it died with the oracle. Reconstructed
from git history in `tests/zone.tcyr`, with every field read back and matching re-checked
afterwards. **15 of the 23 builders had no direct assertion anywhere** before this.

### Changed — two tolerances restored

The port had flattened both onto the suite's general tolerance, weakening what they tested:

- **Hann window endpoints: 0.02 → `1e-6`.** The oracle used two different tolerances here on
  purpose — endpoints are *structurally* zero, the midpoint only approximately 1.0. A 0.02
  endpoint check passes on a window that never tapers, which is the entire property.
- **`trim_silence` value: 0.01 → `N_F32_EPSILON`.** Trim must copy the surviving frames
  untouched, so anything but an exact carry is a defect.

### Added — remaining partials

- **`invalid_ratio_returns_empty` was half-ported**: the four guards on `n_stretch` were
  asserted, the four on `n_stretch_ola` were not — and it is a separate function with its own
  copy of the guard prologue. Both halves now, plus `-Inf`, which neither side ever tested.
- `detect_onsets` on an empty sample and on a sample shorter than its window.

### Quality
- **15 suites / 518 assertions / 0 failures**, fuzz 2/2, zero `#must_use` warnings.
- Recovery from git history worked exactly as 2.0.4 documented. One wrinkle worth recording:
  under zsh, `git show $REV:rust-old/src/x.rs` silently mangles the path — `$REV:r` is parsed as
  a variable modifier. Use `${REV}:rust-old/...`.

## 2.0.4 — 2026-08-31

**The Rust oracle is retired.** `rust-old/` is gone from the working tree — 377 MB reclaimed,
repo 525 MB → 148 MB — after capturing the behaviour it pinned and recording the two things
about it that were not in git.

### Why this was safe

The 2.0.3 audit's verdict was "safe after pre-work", and the pre-work was smaller than it looked.
`rust-old/` was **git-tracked** (1002 files), so every `.rs` file, benchmark definition and
`#[test]` is recoverable forever with `git show <rev>:rust-old/src/<mod>.rs`. Only three things
genuinely needed doing first, and all three are done:

1. **`Cargo.lock` was untracked** (`.gitignore` excluded it) — the single unrecoverable file in
   the directory, and the only record of what "parity" was measured against. All 88 dependency
   versions are now in
   [`docs/port/oracle-build-identity.md`](docs/port/oracle-build-identity.md), along with the
   rustc identity (`1.97.1 (8bab26f4f 2026-07-14)`, LLVM 22.1.6) that
   `rust-old/rust-toolchain.toml` never pinned. **The oracle linked naad 1.2.5** — a different
   major version from the naad the port links today, so any future "did Rust really do X?"
   question has to be answered against 1.2.5.
2. **`bench-history-rust.csv` was untracked** — a blanket `*.csv` in `.gitignore` was silently
   excluding it *and* the live `bench-history.csv`. Both are tracked now.
3. **Stretch output *values* were untested on both sides** — the audit's headline gap. All 13
   Rust and all 40 Cyrius stretch assertions checked only length, non-emptiness or finiteness, so
   a wholesale algorithmic defect that preserved output length passed everything.

### Added — golden vectors

`tests/golden.tcyr` (**43 assertions**) against `tests/golden-oracle.txt`, captured from a live
oracle build before deletion. Generated by a throwaway crate depending on `rust-old/` **by path**,
so the oracle itself was never modified (CLAUDE.md's rule held right up to its removal).

The fixture is `((i * 7) % 32) / 32` — values `k/32`, exactly representable in **both** f32 and
f64, so any mismatch is the algorithm and never the input.

| Vector | What it pins |
|---|---|
| `stretch_short` × 4 ratios | Full output values + lengths from the linear-interp resample path |
| WSOLA / OLA × 2 ratios | Interior values at index 2000 (fully-overlapped region) + total lengths |
| `round_ties` | `n = 1,3,5,7,9,11` at ratio 0.5 → **1,2,3,4,5,6**. Half-to-even would give 0,2,2,4,4,6, so this is a direct discriminator for the 2.0.3 `n_round_half_away` fix |
| `loop_points` | The full 10-candidate `detect_loop_points` ordering |

All 43 passed on the first run — including `detect_loop_points`, where the audit had flagged that
the f32→f64 mono downmix could permute near-ties. It does not.

### Recorded — an inherited defect, captured before the oracle went

`TimeStretcher::stretch` amplifies its output by up to **~588×** (measured: input max 0.97 →
output max 588.5, on every fixture tried). `normalize_by_window_sum` divides by `window_sum` only
where it exceeds `1e-6`, so at the output edges — one Hann frame, tiny taper — the division
amplifies instead of normalising. **The Cyrius port reproduces this faithfully** (identical
threshold and `>` guard), so it is an *inherited upstream defect, not a port defect*. Fixing it
is a deliberate divergence needing its own ADR; tracked for 2.1.0. The golden vectors above
deliberately sample the interior region so they measure the algorithm rather than this
amplification.

### Changed
- **CLAUDE.md's port conventions rewritten.** "Cross-check against `rust-old/`" is replaced by an
  ordered procedure: golden vectors first, then git history, then the recorded build identity.
  The "do not modify `rust-old/`" rule is retired with the directory.
- `docs/development/state.md`, `roadmap.md`, `docs/guides/getting-started.md`,
  `docs/port/01-PLAN.md` and `docs/benchmarks-rust-v-cyrius.md` updated — the last of those noted
  a `cd rust-old && cargo bench` reproduction step that no longer exists.
- Provenance comments in `src/*.cyr` and `tests/*.tcyr` ("Ports rust-old/src/X.rs") are left
  alone: they are accurate history and still resolve against git.
- **`CONTRIBUTING.md` rewritten for Cyrius.** It was still a pure Rust document — `cargo fmt`,
  `cargo clippy`, MSRV 1.89, `#[non_exhaustive]`, "feature-gate `naad` behind
  `#[cfg(feature = \"std\")]`" — orphaned since the port and actively misleading once the Rust
  tree was gone. Now documents the real toolchain, the flat-namespace and f64-bit-pattern rules,
  the zero-allocation render-path constraint, and the parity procedure.

### Quality
- **15 suites / 441 assertions / 0 failures** (up from 398), fuzz 2/2, zero `#must_use` warnings.

## 2.0.3 — 2026-08-31

Closes the loop-crossfade seam, the one item the 2.0.2 sweep confirmed but deferred because it
changes rendered audio and had no coverage to change it against.

### Fixed — loop crossfade never closed the seam

The port faithfully transcribed `rust-old/src/engine.rs:813-829`, which reads the fade-in source
**forward** from `loop_start`:

```
xfade_pos = loop_start + (xfade - dist)
```

`dist` counts down to 0 as the playhead reaches `loop_end`, so at the wrap this reads
`loop_start + xfade` — while the very next frame, now wrapped, plays `loop_start`. The seam ends
on a jump of `xfade` samples backwards through the material. **The crossfade attenuated the click
without ever closing it.** That formula belongs to a convention where the loop also wraps to
`loop_start + xfade`; the wrap target is plain `loop_start`, so the port inherited a formula from
one convention and a wrap point from the other.

The fade-in source now walks **backward** — `loop_start - dist` — because the material that must
follow `loop_end` is the material that *precedes* `loop_start`. At the wrap it reads exactly
`loop_start`, where the post-wrap playhead sits. The loop's period, and so its pitch, is
unchanged.

Two clamps, both load-bearing:
- **against the loop length** — a crossfade longer than the loop used to be live from frame 0,
  so the loop's own material was never heard at full level.
- **against `loop_start`** — there is no material before frame 0 and reads there return
  zero-padding, so an unclamped backward fade blends in **silence** and attenuates the loop by up
  to 50 %. The naive fix is wrong without this.

Where `loop_start < xfade` there is no pre-roll at all, and no crossfade can close a seam whose
endpoints differ — only moving the wrap point could, at the cost of the loop's pitch. That case
keeps the legacy forward blend: closure where it is achievable, never worse than 2.0.2 where it
is not. Disabling the fade there was measured and rejected — it was worse than shipping nothing.

⚠ **This changes rendered audio** for any zone with `crossfade_length > 0`, a forward or sustain
loop, and `loop_start >= crossfade_length`. A deliberate divergence from the oracle, recorded in
[ADR 0001](docs/adr/0001-loop-crossfade-seam.md). CLAUDE.md's "sample-accurate loop points and
crossfades" is what makes the oracle's behaviour a defect rather than a baseline.

### Added — the coverage that made this measurable

There was **no crossfade test and no crossfade benchmark anywhere in the repo** before this
release, which is why the defect survived the port, two parity audits, and a P-1 sweep.

`tests/engine.tcyr` now measures the largest frame-to-frame discontinuity across the wrap on a
400-frame linear ramp — a signal where a correct crossfade is *exactly* continuous. Values ×1e6:

| case | 2.0.2 | 2.0.3 |
|---|---:|---:|
| `xfade=20`, loop 100..200 | 22,999 | **4,000** |
| `xfade=0` (control) | 99,000 | 99,000 |
| `xfade=20`, loop 0..200 (no pre-roll) | 28,000 | 28,000 |
| `xfade=500` (longer than the 100-frame loop) | 19,602 | **1,000** |

The ramp's own per-frame step is ~2,500, so 4,000 is essentially a closed seam. The control and
the no-pre-roll case are pinned unchanged, so neither can regress silently.

### Fixed — two more parity divergences, found by re-reading the oracle

A full `rust-old/` port-coverage audit ran alongside this release (six modules, each
adversarially verified). It confirmed 293/328 public items ported and could not falsify a single
symbol-level claim — but it caught two real divergences that the 383-assertion suite could not
see, both by reading the Rust source rather than the tests:

- **`f64_round` is round-half-to-EVEN; Rust's `.round()` is half-away-from-zero.** Verified:
  Cyrius gives 0.5 → 0, 1.5 → 2, 2.5 → 2, 3.5 → 4. All three `.round()` sites in the oracle set a
  stretched buffer's target length, so any `input_len × ratio` landing exactly on .5 produced an
  output **one frame shorter** than Rust's. Now `n_round_half_away` in `src/f64_util.cyr`,
  computed from floor/ceil rather than `floor(x + 0.5)` — which is subtly wrong for
  `x = 0.49999999999999994`, where the addition rounds up to exactly 1.0.
- **Signed `inf` / `nan` were rejected by the 2.0.2 SFZ float validator.** `str_substr` takes an
  exclusive **end index**, not a length, so the validator sliced the wrong span whenever a sign
  was present. Unsigned `inf` worked only by coincidence (end == len with no sign). Introduced in
  2.0.2 and fixed here.

The audit also found that the 2.0.2 `group=300000000` regression test passed a `Str` where
`n_sfz_parse` takes a cstring, so it was never exercising the path it claimed to. Corrected.

### Quality
- **14 suites / 398 assertions / 0 failures**, up from 378. Fuzz 2/2.
- First ADR in the repo; `docs/adr/README.md`'s index was still "_No ADRs yet_".
- [`docs/development/roadmap.md`](docs/development/roadmap.md) rewritten: every item deferred by
  the 2.0.2 sweep and the 2.0.3 audit is now pinned to a release across the 2.0.x arc, replacing
  a stale v0.1.0-era milestone scaffold.

## 2.0.2 — 2026-08-31

**P-1 audit and repair sweep.** A seven-lens adversarial audit (security, memory safety, oracle
parity, numerics, error discipline, performance, hygiene) raised 54 findings; 46 survived
independent refutation. This release fixes the security, memory-safety and correctness tier.

Two of them could kill the host process from a small input file, and one made most WAVs silent.

### Fixed — security

- **SF2 allocation bomb (`src/sf2.cyr`).** `preset → pbag → ibag` was an un-memoized triple loop
  over three attacker-declared u16 index fields, re-converting the *same* sample's PCM once per
  triple, so memory grew as the **cube** of file size. A **7,322-byte** file reached
  `vec: alloc failed → syscall(60,1)` — an unconditional `exit(1)` of the host (dhvani/shruti),
  with no catchable error. Now memoized per `shdr` **and** capped at 65,536 zones; both halves
  are load-bearing. Verified: the same file that killed the old binary under a 1 GB limit now
  completes with a 1-entry bank and 9 MB of heap.
- **Unbounded read loop (`src/io.cyr`).** `alloc`'s 2 GiB ceiling rejects with `>` not `>=`, so
  the doubling chain reached 2^32, `alloc` returned 0, and `memcpy(0, buf, 2147483648)`
  segfaulted. **No large file was needed** — `n_read_file("/dev/zero", …)` reached it, and
  `n_stream_reader_open` is public, steerable by an SFZ `default_path` + `sample=` pair.
- **SFZ numeric parsing (`src/sfz.cyr`).** Integer opcodes accumulated into an i64 and wrapped
  silently: `group=9223372036854775808` became `i64::MIN` and reached `vec_get` as a negative
  index — `exit(1)` from a **47-byte** file. Overflow is now rejected (or saturated where Rust's
  `parse::<usize>()` genuinely accepts the value), `sfz_u8` rejects negatives, and `group` /
  `seq_position` / loop points / `offset` / `end` / `tune` / `transpose` parse at the oracle's
  own widths via new `sfz_u32` / `sfz_i32`.
- **Group index bound (`src/instrument.cyr`).** Round-robin groups index `rr_counters` directly,
  so the group number doubled as an allocation size. `group=300000000` — a valid u32 the oracle
  accepts — asked for ~4 GB and hit `vec: capacity overflow`. Groups now cap at 4096; above that
  a zone imports as ungrouped.

### Fixed — memory safety

- **The render path allocated on every frame.** `n_engine_next_sample_stereo` called `alloc(16)`
  three times per frame and `n_engine_next_sample` a fourth: **48 B/frame stereo = 2,116,800 B/s**
  at 44.1 kHz, never reclaimed, because `lib/alloc.cyr` is a bump allocator with a no-op free.
  The endgame was not a leak but memory *unsafety* — once `alloc` returns 0 the render path
  `store64`s through a null pointer inside the audio callback. Now four per-engine slots
  allocated once in `n_engine_new`. `tests/engine.tcyr` asserts an `alloc_used()` delta of
  **exactly 0** across 20 blocks at 8 and 64 voices, filtered and unfiltered.
- **Allocating SVF on the hot path.** Low-pass voices now use naad's
  `filter_svf_process_sample_lowpass`; the one-shot API allocated an `SvfOutput` per channel per
  voice per sample (22.6 MB/s at 8 voices, 180 MB/s at 64). naad's own header says the hot path
  must use this form. Integrator writes are identical, so filter state evolves bit-for-bit.
- **Reverb allocated per sample** (`src/effect_chain.cyr`) — 1,411,200 B/s. Now routed through
  `reverb_process_core` with one reused scratch, which is exactly what the wrapper did anyway.
- **Recorder buffer aliasing** (`src/capture.cyr`). Rust *moved* the buffer out of `finish()`;
  the port aliased it, so `finish()` then `clear()` left the Sample claiming N frames over an
  empty vec (`exit(1)` on the next read) — and the non-crashing shape was worse, silently playing
  the *new* take's audio under the old frame count. `finish()` now consumes the recording.
- **Stale zone index across a live instrument swap** (`src/engine.cyr`). Hot-swapping an 8-zone
  patch to a 1-zone patch on a sustaining note indexed the new vec out of bounds → `exit(1)`
  mid-render. The voice now deactivates, mirroring the existing sample guard.
- **Voice-count desync** — naad clamps `max_voices` to ≥1, nidhi did not, so `n_engine_new(0, sr)`
  built 0 nidhi voices against naad's 1 and the first `note_on` indexed an empty vec.
- **Negative error codes laundered into pointers.** `n_load_wav` and `sf2_parse` return negative
  codes; `== 0` guards let them through into `NSample_frames(-5)` — a wild read in the audio
  callback. `n_sample_bank_add` now rejects them at the trust boundary, and the `== 0` guards in
  `engine.cyr` / `effect_chain.cyr` became `<= 0`.

### Fixed — correctness

- **Integer-PCM WAVs decoded to silence** (carried over from 2.0.1's known list). nidhi never
  called `shravan_init_constants()`, so all 17 of shravan's f64 constants were the bit pattern 0
  — which is `+0.0`. The little-endian converters *multiply* by them, so every 8/16/24/32-bit
  integer PCM file decoded to pure silence; the big-endian converters *divide* by them, so an
  AIFF returned a **successful** Sample whose every frame was ±inf/NaN. A new idempotent
  `n_init()` runs from every public entry point. `tests/io.tcyr` now asserts decoded *values*
  for I8/I16/I24/I32 — the old fixtures were all `PCM_F32`, the one format needing no constant,
  which is exactly why this was invisible.
- **The streaming reader truncated every file over ~4 KB to its first 1013 frames.** It fed
  shravan in 4096-byte slices, but that decoder is buffer-then-decode-once and `wav_decode`
  clamps the declared size to what is present — so the first slice decoded as a *complete* WAV
  and every later feed was ignored. `total_frames` stayed correct, so the reader disagreed with
  itself. Now feeds the whole remainder.
- **`n_normalize_peak` amplified near-silence** (`src/capture.cyr`). Rust scales only when
  `peak > 1e-10`; naad guards only `peak > 0`. A 1e-12 peak was amplified ×1e12, and a
  *denormal* peak made `1.0/peak` overflow to **+inf**, writing non-finite values into sample
  data — an inf/NaN injection site inside nidhi with no foreign decoder involved.
- **Non-finite samples now stopped at the decode boundary.** One NaN frame latches the SVF and
  poisons a voice for its whole life.
- **SFZ float opcodes accepted trailing garbage.** `f64_parse_ok` succeeds on a prefix, so
  `cutoff=1000Hz` low-passed every note at 1 kHz where the oracle disables the filter, and
  `ampeg_attack=10ms` became `attack_samples=441000` — a **ten-second fade-in on every note**
  where the oracle applies no envelope at all. Now whole-token validated, still accepting
  `.5`, `5.`, `+3`, `1e1`, `inf`, `NaN` as Rust does.
- **`f64_to` overflow inverted long envelopes.** It is a raw `cvttsd2si` returning `i64::MIN`
  out of range, which collapses to 0 — so an "infinite" attack/release became *instantaneous*, a
  click. Saturated to u32 range at all three live sites.
- **Sub-1 Hz sample rates hung voices forever.** A denormal `sample_rate` (most plausibly a raw
  i64 `44100` passed where an f64 bit pattern was expected, which reads as 2.18e-319) made the
  release time `+inf`; naad accepts that, and the voice never reached IDLE. Routed into the
  existing fallback — *without* clamping the input, so the oracle-parity behaviour that
  `tests/envelope.tcyr` pins for finite rates is unchanged.
- **Negative velocity produced NaN** — `f64_sqrt` of a negative. Rust's `u8` made it
  unrepresentable; the i64 port did not. Lower bound clamped; the upper bound deliberately is
  not, since u8 legitimately spans 0..255.
- **Negative `frame_size` hung `n_stretch` forever** — `out_pos` marched negative and the sole
  loop exit was never reachable.
- **`n_engine_set_release_ms` mutated a shared config in place**, rewriting the caller's own
  object and every zone handed the same pointer. Rust's `set_adsr` takes the config by value.

### Changed — BREAKING

- **`ERR_*` → `NIDHI_ERR_*`.** In the flat concatenated bundle a bare `ERR_NONE` collided three
  ways — nidhi, `lib/goonj.cyr`, and shravan's `enum ShravanErr`. All were `0`, so nothing
  misbehaved, which is precisely the hazard: Cyrius warns on a duplicate `fn` and is **silent**
  on a duplicate `var`, so the clash stays invisible until one side renumbers. naad escaped the
  same trap in 2.2.0. `docs/port/26-mod-io-bench.md` specified `NIDHI_ERR_IMPORT` from the start.
  Consumers must update; dhvani is coordinated separately and shruti is not yet ported.
- **`src/sf2.cyr` no longer returns raw magic literals.** All 15 (`-1`..`-3`, `-6`..`-15`) now
  return `NIDHI_ERR_IMPORT`. Three were bit-identical to codes from a *different* taxonomy, so
  handing a WAV to the SF2 importer reported "invalid parameter" and a truncated file reported
  "sample not found". rust-old returns `ImportError` for all 19 corresponding sites.

### Performance

- `fill_buffer_stereo_filtered_8v` **2.247 → ~2.0 ms (−12 %)**, from the alloc-free low-pass
  path. Cumulative since the 6.3.34 baseline: 2.592 → 2.0 ms, ~22 %.
- `n_trim_silence` now short-circuits both scans. The oracle uses `.find()` / `.rev().find()`;
  the port kept walking the whole buffer after finding its frame.
- Everything else is within run-to-run noise. See `BENCHMARKS.md` and `bench-history.csv`.

### Quality
- **14 suites / 378 assertions / 0 failures**, up from 313 — the new coverage is concentrated
  exactly where the defects were invisible: `io.tcyr` 18 → 48, `sfz.tcyr` 63 → 90,
  `engine.tcyr` 29 → 37.
- **Zero `#must_use` warnings**, down from 28 after the four new annotations landed.
- Fuzz 2/2, `cyrius distlib --check` current.
- `error.cyr` and `f64_util.cyr` are now included by every test/bench/fuzz file, as the
  documented module-order convention always required.

### Fixed — CI
- `.github/workflows/ci.yml` and `release.yml` built `src/main.cyr`, a binary-project scaffold
  path that has never existed here — CI was red. Both now derive `[build].entry` / `[build].output`
  from `cyrius.cyml`, the same way they already derive the toolchain pin.
- `release.yml`'s changelog extraction required a **bracketed** heading (`^## \[$TAG\]`), which
  no heading in this file has ever used, so every release fell back to "No changelog entry". It
  also interpolated the tag into a regex, where a version's dots are metacharacters. It now
  compares the heading's version token literally and accepts either form.
- `release.yml` gained a `cyrius distlib --check` gate so a release cannot ship a `dist/nidhi.cyr`
  that disagrees with `src/`.

### Deferred
Real but out of scope for a patch release: the voice-major block render (measured *worse* than
frame-major at ≥8 voices without invariant hoisting), the streaming-reader restructure, WSOLA's
cross-correlation rewrite, the loop-crossfade seam (`xfade_pos` cannot close the loop, and
`crossfade_length` is unclamped against the loop length — both character-identical to rust-old,
both output-changing, and **there is no crossfade test or benchmark today**), per-note-on
allocation, `fill_buses_stereo`, and the `n_`/`N` prefix sweep over the remaining 100 top-level
names (currently zero measured collisions).

## 2.0.1 — 2026-08-31

Toolchain and dependency catch-up. **No functional change to nidhi's own behaviour** — the only
source edits are five renames forced by naad's namespace migration.

### Changed
- **Cyrius toolchain 6.3.36 → 6.5.36** (`cyrius.cyml [package].cyrius`, the single source of
  truth; CI reads the pin rather than hardcoding it)
- **naad 2.1.0 → 2.2.2**, **shravan 2.5.12 → 2.8.0**, **hisab 2.6.7 → 2.11.2**. Transitive:
  goonj 2.0.0 → 2.0.4, sankoch 1.0.0 → 2.7.10, sakshi 2.4.2 → 2.4.11.
- **naad namespace migration** — naad 2.1.1/2.2.0 moved six bare-lowercase helpers onto the
  `naad_` prefix. nidhi's five call sites follow; the function bodies are byte-identical, so
  output is bit-stable:
  ```
  normalize         -> naad_normalize          src/capture.cyr:136
  rms               -> naad_rms                src/capture.cyr:144
  peak              -> naad_peak               tests/capture.tcyr:81,128
  rms               -> naad_rms                tests/capture.tcyr:88
  db_to_amplitude   -> naad_db_to_amplitude    tests/naad_link.tcyr:13
  amplitude_to_db   -> naad_amplitude_to_db    tests/naad_link.tcyr:14
  ```
- `bump-version.sh` no longer edits a `Cargo.toml` — the file has not existed since the Cyrius
  port, and `set -e` made the script abort on it. VERSION is the sole source of truth
  (`cyrius.cyml` derives it via `${file:VERSION}`); the script now validates the SemVer argument
  and warns if that derivation is ever inlined.
- `docs/development/state.md` refreshed — it still described the 0.1.0 `cyrius port` scaffold.

### Fixed
- **Three undefined symbols resolved**: `mutex_new` / `mutex_lock` / `mutex_unlock` were
  referenced by the vendored bundles with nothing supplying them. The 6.5.36 stdlib snapshot adds
  `lib/sync.cyr` (plus `thread.cyr`, `thread_local.cyr`, `mmap.cyr`, `callback.cyr`), so the
  build now has **zero** undefined-function warnings, down from three.

### Not changed, and why — naad's headline rename does not apply
naad 2.2.0's `FILTER_* → NAAD_FILTER_*` rename names nidhi explicitly, because nidhi defines
`FILTER_LOWPASS..FILTER_NOTCH = 0..3` with values identical to naad's. **naad renamed its own
constants to de-collide, so nidhi needs no edit** — nidhi never consumed naad's `FILTER_*`, and
`src/zone.cyr:30-33` keeps its definitions. Likewise `ERR_* → NAAD_ERR_*` (2.1.3) and
`VOICE_* → NAAD_VOICE_*`: nidhi's `ERR_*` in `src/error.cyr` are its own.

nidhi references none of naad's behaviour-changed surfaces — `convolution`, `fit_polynomial`,
`tuning_note_name`, `ambisonics`, `binaural`, `panning`, `chromagram` — and none of hisab's public
API. Every other naad function nidhi calls is bit-identical between 2.1.0 and 2.2.2, and struct
layouts and enum values are unchanged, so the derive-generated accessors are safe.

### Quality
- **14 suites / 313 assertions / 0 failures**, identical per-suite counts to 2.0.0
- **Fuzz**: 2 harnesses, 0 crashes · **`cyrius audit`** exits 0 · `dist/nidhi.cyr` restamped v2.0.1
- **Benchmarks** re-run on 6.5.36 (`bench-history.csv`, `BENCHMARKS.md`). Everything is within
  run-to-run noise of the 6.3.34 baseline except `fill_buffer_stereo_filtered_8v`, **~12–13 %
  faster** across three runs (2.247 / 2.289 / 2.313 ms vs 2.592 ms) — the path that leans hardest
  on naad's SVF. Note that 6.5.19 reworked `lib/bench.cyr` to subtract a calibrated clock-read
  floor from every sample; at nidhi's batch sizes that is ≤0.3 ns/op, so the two series remain
  comparable, but sub-200 ns rows are dominated by timer jitter and should be read as indicative.

### Known — pre-existing, not introduced here
- **Integer-PCM WAVs decode to silence.** nidhi never calls `shravan_init_constants()`, so
  shravan's `F64_RCP_128` / `F64_RCP_32768` / `F64_RCP_8388608` / `F64_RCP_2147483648` stay at
  their `0` initialiser — which as an f64 bit pattern is `+0.0`. Every 8/16/24/32-bit integer PCM
  file therefore scales to zero; only `PCM_F32` decodes correctly. `tests/io.tcyr` does not catch
  it because every fixture encodes `PCM_F32`. Verified identical in shravan 2.5.12 and 2.8.0, so
  this predates the upgrade — but it is a real defect and should be fixed on its own, with
  integer-PCM coverage added to `tests/io.tcyr`.
- **`ERR_NONE` collides three ways** — `src/error.cyr:18`, `lib/goonj.cyr:16`, and
  `lib/shravan.cyr:82` (`enum ShravanErr`). All three are `0`, so nothing misbehaves, and Cyrius
  warns on a duplicate `fn` but not a duplicate `var`. This is exactly the invisible-until-one-
  side-renumbers hazard naad escaped in 2.2.0. Renaming nidhi's public error constants to the
  `N_` convention is breaking, so it is deferred to the next minor.
- **`.github/workflows/ci.yml` builds `src/main.cyr`**, a scaffold path that does not exist — the
  entry is `programs/smoke.cyr`.
- **Release notes never extract a changelog body.** `.github/workflows/release.yml:61` awks for
  `^## \[$TAG\]` — a *bracketed* heading — but no heading in this file has ever used brackets, so
  every release has silently fallen back to "No changelog entry for $TAG." Bracketing only this
  entry would be worse, not better: with no later bracketed heading the awk never hits its exit
  and would paste the entire file into the 2.0.1 release body (verified: 216 lines). The real fix
  is the awk pattern, not the headings.

## 2.0.0 — 2026-07-03

Full Rust → **Cyrius** port (toolchain 6.3.36). Major version marking the rewrite (and aligning
with the naad/shravan/hisab 2.x ecosystem); supersedes the Rust 1.1.0 line below. The Rust 1.1.0 source is preserved under
`rust-old/` as the parity oracle. All 14 modules ported for **feature-set parity**, leaning on
the converted **naad** (DSP/filters/LFOs/effects/voice management), **shravan** (WAV codecs), and
**hisab** (math) Cyrius libraries.

### Ported
- `error` (integer codes), `f64_util`, `loop_mode`, `envelope` (naad ADSR), `zone` (32 fields +
  velocity curves + `matches`/`playback_ratio`), `sample` (cubic-hermite interp, energy onset
  detection, `SampleBank`), `instrument` (find_zones + round-robin), `capture` (recorder, trim,
  loop detection), `stretch` (WSOLA/OLA), `effect_chain` (5-slot naad effects), `io` (WAV
  load/stream via shravan), `sf2` (RIFF/SoundFont binary parser), `sfz` (40+ opcode text parser),
  `engine` (voice mgmt + per-sample render loop over naad SVF/LFO/smoother/VoiceManager)
- Samples/floats are f64 (Cyrius has no f32); `#derive(Serialize)`-ready config structs; symbols
  `n_`/`N`-prefixed for the flat bundle namespace

### Quality
- **14 test suites, ~327 assertions, 0 failures** (`cyrius test`)
- Adversarial parity audit vs `rust-old/` (2 passes): fixed a sub-1.0-sample-rate envelope
  divergence, SFZ integer-parse strictness (u8 `>255` / negative-unsigned / leading `+`), an SF2
  malformed-sub-chunk error path, and made capture's loop-point sort stable
- **Benchmarks** — 7 Criterion benchmarks reproduced in `tests/nidhi.bcyr` (`BENCHMARKS.md`,
  `bench-history.csv`) for Rust-vs-Cyrius comparison
- **Fuzz** — `fuzz/fuzz_sf2.fcyr` + `fuzz/fuzz_sfz.fcyr` never-crash harnesses (6000 mutated/random
  inputs, 0 crashes)
- `dist/nidhi.cyr` distributable bundle via `cyrius distlib`

## 1.1.0 — 2026-03-28

Performance + real-time safety release. Zero-allocation render path, block-based voice rendering, filter caching, denormal protection, and SIMD infrastructure.

### Performance
- **Block-based voice rendering** — `fill_buffer_stereo` now renders each voice for the entire block into a pre-allocated scratch buffer, then accumulates into output. ~2.9x speedup for single-voice workloads, ~1.2x for 16 voices
- **Filter coefficient caching** — epsilon check on cutoff skips expensive `set_params()` when cutoff hasn't changed meaningfully (< 0.5 Hz). 3.4x speedup on filtered voices
- **Parameter smoothing** — per-voice `naad::smoothing::ParamSmoother` on filter cutoff modulation for click-free filter changes (std only)
- **SIMD stereo mixing** — SSE2 (x86_64) and NEON (aarch64) buffer accumulation behind `simd` feature gate, with scalar fallback
- **SIMD cubic Hermite interpolation** — SSE-accelerated stereo interpolation computes both L/R channels in a single SIMD pass (behind `simd` feature gate)
- **Pre-allocated scratch buffer** — engine allocates a reusable stereo scratch buffer at construction, eliminating render-path heap allocation

### Real-time Safety
- **Denormal flushing** — `flush_denormal()` applied to no_std filter feedback paths and envelope release ramp to prevent 10–100x slowdowns on x86
- **Removed per-sample Vec allocation** in `fill_buses_stereo` — eliminated `Vec::new()` that was called every sample frame

### Bug Fixes
- **Fixed infinite loop** in `detect_onsets()` when sample has ≤ 3 frames (hop became 0)
- **Fixed integer overflow** in SF2 chunk iterator — crafted SF2 with large chunk size could cause wraparound and infinite loop
- **Fixed `stretch()`/`stretch_ola()`** — ratio ≤ 0, NaN, or infinity now returns empty instead of producing inf/NaN

### Quality
- **Benchmark suite** — 7 Criterion benchmarks: voice count scaling, block vs per-sample buffer fill, cubic/stereo interpolation, filtered rendering, WSOLA throughput
- Added `#[must_use]` on 10 accessors/constructors across 5 modules
- Added `#[inline]` on 9 hot-path render functions and accessors
- **117 unit tests + 4 doc-tests** (up from 114)
- New `simd` feature flag for SIMD-accelerated mixing and interpolation

## 1.0.1 — 2026-03-28

### Changed
- **Replace hound with shravan** for WAV I/O — shravan provides broader codec support (WAV, FLAC, AIFF, Ogg, MP3, Opus), streaming decoding, and PCM format conversion
- `StreamingWavReader` now uses shravan's `WavStreamDecoder` for chunked decoding

## 1.0.0 — 2026-03-28

Stable release. Full-featured sample playback engine for AGNOS.

### Engine
- **Polyphonic playback** with configurable voice count and cubic Hermite interpolation
- **Voice management** via `naad::VoiceManager` (std) with hand-rolled fallback (no_std)
- **Steal modes**: Oldest, Quietest, Lowest, None (`StealMode` enum)
- **Poly modes**: Poly, Mono, Legato (`PolyMode` enum)
- **Choke groups**: Voices in the same group silence each other on note-on
- **Per-note expression**: `apply_pitch_bend()`, `apply_pressure()`, `apply_brightness()`
- **Pitch bend range** config (default ±2 semitones)
- **Multi-output routing**: Per-zone bus assignment, `fill_buses_stereo()`

### Zones
- **Key/velocity mapping** with full MIDI range, round-robin groups
- **Root note + tuning** (cents, transpose support)
- **Volume, pan** (constant-power stereo)
- **Velocity curves**: Linear, Convex, Concave, Switch
- **Filter**: SVF (LP/HP/BP/Notch) via naad with true stereo, resonance, velocity tracking, key tracking
- **Filter envelope**: Per-zone `fileg_*` config, modulates cutoff per-sample
- **Per-zone ADSR**: Overrides engine default, wired from SFZ `ampeg_*` opcodes
- **Pitch LFO + Filter LFO**: Per-voice via naad, from zone config
- **Loop modes**: OneShot, Forward, PingPong, Reverse, LoopSustain (release exits loop)
- **Crossfade loops**: Configurable linear blend at loop boundary
- **Sample offset/end**: Partial playback within a sample
- **Time-stretch ratio**: Per-zone config (0.25x–4.0x)
- **Output bus**: Per-zone routing to main or aux buses

### Envelopes
- **AmpEnvelope**: Wraps `naad::envelope::Adsr` (std) or built-in linear ADSR (no_std)
- **Smooth release** from any envelope level
- **AdsrConfig**: Sample-based config with `from_seconds()` convenience

### SFZ Import
- **Parser**: `<global>`, `<group>`, `<region>`, `<control>`, `<curve>` headers
- **40+ opcodes**: sample, key ranges, velocity, pitch_keycenter, tune, transpose, volume, pan, loop modes, filter (cutoff, resonance, fil_type, fil_veltrack), envelopes (ampeg_*, fileg_*), LFOs (pitchlfo_*, fillfo_*), fil_keytrack, offset, end, output
- **Note-name parsing**: C-1 through G9 with sharps/flats
- **`key` shorthand**: Sets lokey=hikey=pitch_keycenter
- **`<control> default_path`**: Prepends path to all sample filenames
- **SFZ v2**: `#include` directive collection, `_onccN` CC modulation parsing
- **Inheritance**: Global → group → region with correct override semantics

### SF2/SoundFont Import
- **RIFF binary parser**: Pure `&[u8]` parsing, no_std compatible
- **Preset/instrument/zone chain** resolution with key/velocity range masking
- **PCM16→f32** sample data extraction
- **Loop mode mapping**: SF2 sampleModes → nidhi LoopMode (including mode 3 → LoopSustain)
- **Returns nidhi-native types**: `(Vec<Sf2Preset>, Vec<Instrument>, SampleBank)`

### Sample Capture
- **SampleRecorder**: Accumulate `&[f32]` audio buffers into a `Sample`
- **Auto-trim**: `trim_silence()` removes leading/trailing silence
- **Normalize**: `normalize_peak()` (0 dB) and `normalize_rms()` (target RMS)
- **Loop detection**: `detect_loop_points()` via zero-crossing + cross-correlation scoring
- **Onset detection**: `Sample::detect_onsets()` for REX-style slice points

### Effects
- **EffectChain**: Up to 5 serial slots routing through naad effects
- **Effect types**: Reverb, Delay, Chorus, Compressor, Limiter
- **Per-slot bypass** and wet/dry mix

### File I/O (`io` feature)
- **WAV loading**: `load_wav()`, `load_wav_from_memory()` via shravan
- **Streaming**: `StreamingWavReader` for chunked reading of large instruments
- Supports 8/16/24-bit integer and 32-bit float WAV

### Time-Stretching
- **WSOLA**: Waveform Similarity Overlap-Add with cross-correlation splice points
- **OLA**: Simple Overlap-Add for speech/mono
- **TimeStretcher**: Offline processing with configurable frame size and overlap

### Quality
- **114 unit tests + 4 doc-tests**
- **Serde roundtrip tests** for all public types
- **Send + Sync** assertions for all public types
- **`#[must_use]`** on all accessors, **`#[non_exhaustive]`** on all public enums
- **Fuzz targets** for SFZ and SF2 parsers (libfuzzer-sys)
- **no_std + alloc** support with `std` as default feature
