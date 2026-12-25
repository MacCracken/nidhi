# 002 — Everything shares one flat namespace, and a duplicate `var` can be silent

`dist/nidhi.cyr` is a **plain concatenation** of `cyrius.cyml [lib].modules` in order. A consumer
then concatenates *that* with `lib/naad.cyr`, `lib/goonj.cyr`, `lib/shravan.cyr`,
`lib/sankoch.cyr`, `lib/hisab.cyr` and the stdlib. There is no module system, no namespacing, and
no visibility: every top-level `fn`, `var` and `struct` in every one of those files occupies one
shared global scope.

Two consequences a reader cannot derive from `src/`.

## Duplicate `fn` always warns. Duplicate `var` warns only sometimes.

Cyrius emits `duplicate fn 'x' (last definition wins)` for functions. For variables the later
definition wins too, and there is a message in one case only: both values are constants and they
differ (`duplicate symbol 'x' redefined with conflicting value`). When the values are equal, or when
either is set at run time, it says **nothing**. Measured the same on cyrius 6.7.5, 6.7.18 and 6.7.24.
Until 2.3.1 this note said that no duplicate `var` is ever reported.

That asymmetry is the hazard. A collision of equal constants produces no diagnostic, no test failure,
and no symptom *until one side changes its value*, and one with a run-time value never says a word.
nidhi shipped exactly this: `ERR_NONE` was defined as `0` by nidhi, by `lib/goonj.cyr`, and by shravan's `enum ShravanErr`
simultaneously. Nothing misbehaved, because all three agreed — which is precisely what made it
dangerous. Renamed to `NIDHI_ERR_*` in 2.0.2.

naad hit the same trap from the other side and renamed its `FILTER_*` / `ERR_*` / `VOICE_*`
families in 2.2.0 specifically to de-collide with nidhi's.

## Hence the `n_` / `N` prefix rule

Every nidhi symbol carries `n_` (functions, constants) or `N` (types). It is not stylistic. As of
2.1.0, 86 top-level names still skip it — measured at **0 collisions** against all 6,478
top-level names in `lib/`, so the exposure is forward-looking rather than live. (2.2.2: 80 skip
it, and all 294 of nidhi's top-level names still collide with none of the 9,579 in `lib/`. 2.3.1: 69
of 305 start with neither `n_` nor `N`, counted as every top-level `fn`, `var` and `struct`, and the
305 collide with none of 12,995 names in `lib/`, enum members included.) The two with a
named growth path (`CC_*`, sitting where a RIFF-parsing codec dependency would collide, and
`ignore_i`) were prefixed in 2.1.0; the rest is
[ADR 0005](../adr/0005-namespace-prefix-scope.md).

## Practical rules this implies

- **No `include` between `src/*.cyr` files.** Concatenation order *is* the dependency graph, so a
  module may reference symbols from any module above it in `[lib].modules` and none below.
- **Tests must include what they use.** A `.tcyr` compiles a different unit from the bundle, so
  `error.cyr` and `f64_util.cyr` have to be included explicitly even though the bundle would have
  supplied them.
- **Re-measure before assuming the namespace is clear.** It is one `comm` over `grep`ped
  top-level names and takes seconds. A dependency bump can introduce a collision that prints
  nothing.
