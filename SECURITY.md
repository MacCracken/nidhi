# Security Policy

## Scope

nidhi is a sample playback engine library. It performs no network access and starts no process. File
I/O is reading audio files, all of it in `src/io.cyr`. The SFZ and SF2 parsers take bytes the caller
has read.

## Attack Surface

| Area | Risk | Mitigation |
|------|------|------------|
| SFZ parser | Hostile text: huge tokens, counts, paths | A number is taken only if the whole token is one; group numbers and joined paths are bounded; unknown opcodes are ignored. Fuzzed, also with each input ending at an unmapped page |
| SF2 parser | Malformed RIFF chunks, hostile record counts | Counts come from the validated chunk length, not from the file's word; a work budget bounds the walk. Fuzzed the same way |
| Audio files (`n_load_wav`, the stream reader) | A huge or endless input, a damaged file | A regular file past `n_read_max()` (512 MiB by default) and an input of unknown size past 256 MiB are refused; the decoders are shravan's; non-finite samples are zeroed |
| Memory | A refused allocation written through | nidhi's constructors, importers and list builders check every allocation of their own and report it. Two dependencies do not in every place: most of naad's constructors stop the process, by its design. shravan's decoders report a heap that runs out since 2.12.8, but not a refusal of the tables they map at their first use, which can end in a segfault |
| Render path | Unbounded growth in a process that lives long | `note_on` and rendering allocate nothing (`tests/engine.tcyr`) |
| Parameters | NaN or infinity reaching a filter's state | A NaN lands on a clamp bound ([ADR 0002](docs/adr/0002-nan-clamps-to-the-bound.md)); voice count is clamped to 1–128 |

## Reporting Vulnerabilities

Report security issues to the repository maintainer via GitHub Security Advisories. Do not file public issues for security vulnerabilities.

## Dependencies

| Dependency | Purpose | Risk |
|---|---|---|
| `naad` | DSP: filters, envelopes, LFOs, effects | Pure computation, no I/O |
| `shravan` | Audio codecs | Decodes the bytes nidhi has read |
| `sankoch` | Compression, for shravan | Pure computation on those bytes |
| `hisab`, `goonj` | Math and acoustics, for naad | Pure computation, no I/O |
| `bayan` (JSON only) | For shravan | nidhi calls none of it |

`cyrius.lock` pins each of them to a commit and every file in `lib/` to a hash.
