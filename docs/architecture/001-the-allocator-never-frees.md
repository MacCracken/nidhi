# 001 — The allocator never frees, so allocation on the render path is fatal, not slow

`lib/alloc.cyr` is a **bump allocator**. `alloc(n)` hands out the next `n` bytes and advances a
pointer; the free path (`_alloc_free_noop`) does nothing. nidhi allocates through it and gives
nothing back. What reclaims the memory is always the host's act: `alloc_reset()`, which invalidates
every live pointer at once, or, since cyrius 6.7.19, a scope of its own (below).

This single fact explains more decisions in this codebase than any other, and it is not derivable
from reading `src/`.

## What follows from it

**Allocation on a per-sample or per-note path is unbounded growth for the life of the process.**
Not churn a good allocator would absorb — growth. Four measured examples, all fixed:

| | rate | fixed in |
|---|---|---|
| Render scratch (3 × `alloc(16)` per frame) | 2,116,800 B/s at 44.1 kHz | 2.0.2 |
| naad's allocating one-shot SVF | 180.6 MB/s at 64 voices | 2.0.7 (low-pass only) |
| Reverb's allocating wrapper | 1,411,200 B/s | 2.0.2 |
| A filter per `note_on` | 264 B/note | 2.1.0 (→ 72 B) |

**The endgame is memory unsafety, not an out-of-memory error.** `alloc()` returns **0** on
failure, and Cyrius has no null-pointer trap. A render path that does not check it goes on to
`store64(0, ...)` — a segfault inside the audio callback. That is why `n_engine_new` checks all
four of its scratch slots, and why `tests/engine.tcyr` asserts an `alloc_used()` delta of exactly
zero across a rendered block rather than merely a small one.

**`vec` death is an unconditional process exit.** `vec_push` on a failed grow, and any
out-of-range `vec_get`/`vec_set`, call `_vec_die()`, which exits with status 1. There is no error
return and nothing to catch: a bad index in nidhi takes down the host (dhvani, and thereby shruti)
with it. This is why the SF2 allocation bomb (2.0.2) and the unbounded SFZ `group=` index (2.0.2) were
treated as security defects rather than robustness nits — a ~7 KB file could kill the process.

**Peak memory is total memory**, unless the host uses a scope. Freeing a large intermediate does not
help, so the fix is always to not allocate it: the WSOLA `prev` frame became an index into `input`
rather than a copy (2.0.7, ~2.8 MB per stretch), and the streaming reader stopped decoding every
file twice (2.1.0).

## A host can take memory back with a scope

`alloc_push(arena)` sends every later `alloc` to that arena until `alloc_pop()`, and `reset_via(arena)`
then gives all of it back at once. That fits work whose result is copied out: an import, a stretch, an
offline render. Two rules follow.

- **An object belongs to the scope it was built in.** An engine, a sample or a chain built inside one
  is gone after the reset. Build what must last outside.
- **nidhi keeps no heap pointer in a global**, so a scope takes nothing from under it. Its dependencies
  did until naad 2.3.6 and shravan 2.12.7: a compressor or a FLAC first used inside a scope went on
  reading memory the host had taken back. `tests/effect_chain.tcyr` and `tests/io.tcyr` hold both.

## What this does NOT mean

Allocation at construction time is fine and normal. `n_engine_new` allocating per-engine scratch,
`n_voice_new` allocating a filter per voice, and parsers allocating their result vectors are all
correct — they happen once, bounded by the caller's own structure. The rule is specifically about
paths whose call count is driven by *audio time* or *user activity*.
