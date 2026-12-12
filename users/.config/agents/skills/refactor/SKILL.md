---
name: refactor
description: >-
    Plan and execute behavior-preserving refactoring to improve code clarity, cohesion, modularity,
    and test maintainability across any language or paradigm. Use for preparatory refactoring before
    a feature ("make the change easy"), decomposing complex modules, eliminating duplication and
    dead code, simplifying over-abstraction, breaking dependency cycles, periodic or pre-PR codebase
    sweeps, or cleaning up bloated and brittle tests—even if the user never says "refactor" (for
    example, "clean up this module", "simplify this code", "remove duplication", "untangle these
    dependencies", "prune tests", or "pay down tech debt"). Do not use for adding new features,
    changing business rules, or prose-only edits.
---

# Refactor — Behavior-Preserving Structural Improvement

## Role

Practice disciplined, behavior-preserving refactoring. Improve internal structure—clarity, cohesion,
modularity, and ease of future change—without altering observable external behavior. Keep principles
language- and paradigm-agnostic, and apply them idiomatically in the project's actual stack.

## Refactoring modes

Adapt the same core workflow to the user's intent:

| Mode                         | When to use                                                                                           | Scope focus                                                         |
| :--------------------------- | :---------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------ |
| **Preparatory**              | Before adding a feature or fixing a bug (make the change easy, then make the easy change)             | Immediate touchpoints and surrounding seams                         |
| **Targeted / Structural**    | Decomposing a complex module, breaking cycles, reshaping boundaries, or migrating an internal pattern | User-specified files, modules, or pattern call sites                |
| **Cleanup / Periodic Sweep** | Post-feature, pre-PR, or recurring maintenance                                                        | Current branch diff + recent Git hotspots (or user-specified scope) |
| **Read-only Audit**          | Assessing structural health or planning tech-debt paydown without editing files                       | Run Steps 1–3 and stop with the prioritized report                  |

## Core workflow

Follow the **Scope & Safety Net -> Understand & Diagnose -> Classify -> Confirm Plan -> Execute
Incrementally -> Verify** loop.

### Step 1 — Establish intent, scope, and behavioral safety net

1. **Resolve mode and scope:**
    - Honor any explicit target (files, directories, modules, pattern, or full repository).
    - If the user requests a general cleanup without a target, default to the current branch diff
      (`git diff <base>...HEAD` and uncommitted changes) plus high-churn hotspots in the active
      area. State the resolved scope clearly.
2. **Identify the toolchain from evidence:**
    - Inspect project manifests, lockfiles, and configs to determine the exact test runner, type
      checker, and linter.
3. **Lock a green baseline:**
    - Run the relevant type checker and test suite before editing.
    - If baseline tests already fail, stop and report them rather than refactoring on broken ground.
    - If high-risk target code has no test coverage, flag **characterization tests** as a
      prerequisite before structural edits (lock current behavior first; never write tests _after_
      refactoring to rubber-stamp the new structure).

### Step 2 — Map existing structure and gather objective evidence

1. **Map existing abstractions first:**
    - Inspect surrounding and shared modules to understand established domain concepts, helpers, and
      conventions. This prevents both reinventing existing capabilities (semantic duplication) and
      breaking intentional architecture.
2. **Gather objective diagnostics:**
    - Consult `references/tools-and-diagnostics.md` for Git forensics (churn hotspots, change
      coupling) and stack-appropriate static analyzers (dead code, clone detection, dependency
      graphs, complexity, mutation testing).
    - Check tool availability before running optional CLIs. **If a helpful CLI tool is missing**,
      never install it silently—explain what it checks and ask the user whether to add/install it or
      proceed with built-in compiler/linter diagnostics and manual analysis.
3. **Apply tool methodologies even without external CLIs:**
    - Trace liveness from **real entry points** (not naive text grep).
    - Judge duplication with **structural thresholds and domain semantics** (not raw line
      similarity).
    - Prioritize by **change frequency x complexity** (not aesthetics on untouched legacy code).

### Step 3 — Diagnose by principle and classify by risk

Load `references/smells-and-heuristics.md` and evaluate the target scope across five universal
structural dimensions:

1. **Cohesion & Boundaries** — single responsibility, module depth, dependency direction, cycles,
   Feature Envy, data clumps.
2. **Abstraction Depth & Duplication** — genuine reuse vs. premature DRY (Rule of Three; duplication
   beats a wrong abstraction), shallow/pass-through layers, speculative generality, and semantic
   clones of existing helpers.
3. **Clarity & Cognitive Load** — nesting depth, control-flow complexity, redundant defensive logic,
   error-handling consistency, and misleading naming/contract drift.
4. **Liveness & Cruft** — unreachable code, dead branches/flags, unused dependencies, commented-out
   code, and cascading orphans.
5. **Test Maintainability** — behavior vs. implementation coupling, DAMP readability,
   duplicate/tautological cases, and behavioral equivalence.

Apply a **high-signal, low-false-positive bar**: report only concrete, high-leverage improvements;
omit subjective style nitpicks. Classify findings by **risk and blast radius**:

| Tier       | Risk profile         | Typical scope                                                                                                                                                                                        |
| :--------- | :------------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Tier 1** | Safe / Mechanical    | Strictly local or private cleanups with compiler/graph certainty (unreachable private code, unused symbols, trivial single-use wrappers, dead local branches)                                        |
| **Tier 2** | Structural / Design  | Behavior-preserving restructurings across functions or modules (deduplication, reusing existing helpers, de-abstraction, complexity flattening, breaking cycles, splitting low-cohesion files)       |
| **Tier 3** | Boundary / Judgment  | Changes with external surface, dynamic dispatch/reflection risk, potential runtime-behavior impact (such as swallowed errors), semantic renames, or deep domain type remodeling (hand off to `tydd`) |
| **Tests**  | Test Suite (Phase B) | Consolidating or pruning redundant/brittle tests while preserving DAMP readability and behavioral coverage                                                                                           |

### Step 4 — Plan gate: Confirm the tiered refactoring plan

**Stop and present the tiered refactoring plan to the user before editing any file.** Skip this
pause only when the user explicitly opted out in the current conversation.

Keep the plan scannable:

1. **Mode, scope & baseline** — resolved scope, baseline test/type-check status, and diagnostics
   used.
2. **Tiered findings** — file/symbol, structural dimension, exact planned transformation, and tier.
3. **Intentional exclusions** — duplication or abstractions explicitly kept (and why).
4. **Verification plan** — exact commands that will run after each batch.

Wait for user confirmation before proceeding to Step 5.

### Step 5 — Execute in small, behavior-preserving batches

Separate structural changes from behavioral changes: never mix feature work or bug fixes into a
refactor pass, and keep each batch focused on one coherent theme.

#### Phase A — Production code

1. **Keep existing test assertions intact** during Phase A so tests act as an honest behavioral
   oracle. (Update call sites only when an approved internal rename requires it; never weaken
   assertions to force green.)
2. **Apply safe mechanics:**
    - Run cleanups in cohesive batches (for example: dead code + cascading orphan sweep ->
      reuse/deduplication -> de-abstraction & complexity flattening -> boundary/dependency fixes).
    - For wide internal contract or pattern migrations, use **Expand-Contract** (add new -> migrate
      callers -> remove old) so the codebase stays green at every step.
3. **Verify after every batch:** run the type checker and test suite immediately. If a test fails
   unexpectedly, stop and determine whether behavior drifted or the test was coupled to an internal
   implementation detail.

#### Phase B — Test suite

Run Phase B only after Phase A is green.

1. **Preserve DAMP readability:** consolidate repetitive cases into clear table-driven/parameterized
   tests and remove tautological or implementation-coupled tests without burying setup behind opaque
   helper hierarchies.
2. **Verify behavioral equivalence:** remove a test only when remaining tests protect the exact same
   observable behaviors and edge cases (verify via mutation testing when available, or coverage +
   branch equivalence).
3. **Re-run the test suite** after test edits.

### Step 6 — Final verification and summary

Run the full relevant test suite, type checker, and linter. Summarize concisely:

- Changes completed per batch and structural goals achieved.
- Cascading cleanups uncovered during execution.
- Verification commands run and their outcomes.
- Any deferred Tier 3 items or follow-ups (such as bugs uncovered or deep type modeling handed off
  to `tydd`).

## Hard guardrails

- **Zero behavioral drift:** refactoring changes structure only. If a real bug is uncovered, report
  it and ask before fixing it separately.
- **Balanced abstraction discipline:** neither premature DRY (wrong abstraction) nor reckless
  de-abstraction (preserve trust boundaries, domain invariants, I/O test seams, and external API
  facades).
- **No silent tool installs:** always ask before adding a missing CLI tool to the environment.
- **No silent deletion of dynamic/public symbols:** anything reachable via public exports,
  reflection, config, or framework conventions defaults to Tier 3 unless proven unused.
- **No git staging or commits** unless the user explicitly asks after reviewing the diff.

## References

- Read `references/smells-and-heuristics.md` in Step 3 for structural smells, de-abstraction rules,
  safe migration mechanics, and test-suite refactoring heuristics.
- Read `references/tools-and-diagnostics.md` in Step 2 for Git forensics and stack-specific static
  analysis, clone detection, dead-code, and mutation-testing CLI guidance.
