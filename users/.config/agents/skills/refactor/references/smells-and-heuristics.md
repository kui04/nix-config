# Refactoring Heuristics, Smells & Safe Mechanics

Use this reference during Step 3 (Diagnose & Classify) and Step 5 (Execute). Principles apply across
languages and paradigms (OOP, functional, procedural, infrastructure/config).

---

## 1. Cohesion, Coupling & Module Boundaries

- **God modules & grab-bag `utils`:** when one file or class accumulates unrelated responsibilities
  with high churn, split along domain or lifecycle boundaries so each module has one clear reason to
  change.
- **Feature Envy:** a function in module A that primarily reads or mutates module B's data belongs
  in module B.
- **Circular dependencies (`A -> B -> A`):** break cycles by extracting the shared contract/types to
  a lower-level module or inverting the dependency direction.
- **Layer inversions:** lower/shared layers must not import higher feature/UI layers; move feature
  logic up or inject the dependency.
- **Data Clumps & long positional parameter lists:** when the same group of values (for example
  `(userId, tenantId, role)` or `(start, end)`) travels together across 3+ functions—or a function
  takes 4+ positional arguments—group them into a named struct/options object. For deeper domain
  modeling (Primitive Obsession, Boolean Blindness, unrepresentable states), hand off to the `tydd`
  skill.
- **Dependency & barrel-file hygiene:** remove unused third-party dependencies, flag overlapping
  libraries serving the same job (Tier 2/3), and avoid blanket `export *` barrel chains that hide
  cycles or break tree-shaking.

---

## 2. Abstraction Depth, Duplication & De-Abstraction

### 2.1 Duplication vs. Premature Abstraction

- **Rule of Three:** tolerate 2 occurrences; consider extracting on the 3rd.
- **Avoid the wrong abstraction:** duplication is cheaper than the wrong abstraction. Extract shared
  code **only** when:
    1. The blocks share the **same domain concept** (they change for the same business reason).
    2. The resulting interface stays clean—no boolean/mode flag explosion.
    3. The abstraction lowers total cognitive load rather than forcing readers to jump files for
       trivial lines.
- **Semantic clones (Type 4 duplication):** when code reimplements logic that already exists in the
  standard library or a shared project module using different syntax, converge onto the existing
  implementation even at 2 copies.

### 2.2 Over-Abstraction & Over-Encapsulation

A healthy module is **deep** (narrow interface, substantial hidden complexity). Watch for **shallow
layers** and speculative indirection:

| Pattern                                 | Signal                                                                                                                                        | Action                                                                                                                                  |
| :-------------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------- |
| **Pass-through wrappers & Middle Man**  | A function, method, or layer only forwards arguments to another call without adding invariants, boundaries, or error translation              | Inline the wrapper or collapse the middle layer                                                                                         |
| **Speculative generality (YAGNI)**      | An interface, trait, ABC, factory, registry, or generic parameter with only **one** implementation and no I/O-isolation or plugin requirement | Remove the indirection and use the concrete type directly                                                                               |
| **Over-decomposed / conjoined helpers** | A cohesive 20–30 line flow fragmented into 5+ single-use private helpers that force readers to ping-pong up and down                          | Inline single-use fragments back into the cohesive parent                                                                               |
| **Value-less stdlib / SDK wrapper**     | A custom wrapper mirroring a clean stdlib or library API (`fetch`, `fs`, `Map`, `Date`) without adding domain invariants or error contracts   | Remove the wrapper and call the underlying API directly                                                                                 |
| **Flag-bloated wrong abstraction**      | A shared function/component accumulating flags (`isAdmin`, `skipCheck`, `legacyMode`) for diverging callers                                   | Inline the shared function back into each caller, delete unused branches per caller, and only re-extract if a clean shared core remains |

### 2.3 When to KEEP an abstraction (do NOT over-inline)

Preserve an abstraction when it serves one of these concrete purposes:

- **Trust boundary / Anti-Corruption Layer:** parses untrusted input or isolates an unstable
  external SDK.
- **Domain invariant / smart constructor:** even a short wrapper (newtype, validated constructor)
  that makes illegal states unrepresentable.
- **I/O test seam:** a narrow interface separating pure core logic from network, disk, database, or
  clock side effects.
- **External public API facade:** exported symbols consumed outside the repository (always **Tier
  3**, never inline silently).

---

## 3. Clarity, Cognitive Complexity & Error Hygiene

### 3.1 Cognitive Complexity Flattening

Cognitive complexity penalizes **control-flow breaks** (`if`, `for`, `while`, `catch`, recursion)
and **nesting depth**. When nesting exceeds 3 levels or a function mixes concerns, apply these
transforms:

1. **Guard clauses (early return/throw):** invert preconditions at the top to eliminate outer `if`
   blocks.
2. **Eliminate `else` chains:** once branches exit early, drop redundant `else` wrappers.
3. **Collapse nested conditionals:** merge sequential guards or replace `if/else-if` ladders with
   `switch`, pattern matching, or lookup tables.
4. **Extract cohesive sub-steps:** extract only when the extracted unit has a clear domain name and
   hides real detail.

### 3.2 Redundant Logic, Error Handling & Semantic Drift

- **Redundant defensive checks:** runtime null/type guards inside internal code whose static type
  contract already proves the invariant -> remove (keep validation at trust boundaries).
- **Redundant `try/catch`:** blocks that only rethrow or duplicate outer error handling -> unwrap.
- **Repeated boundary validation / error mapping:** identical input checks or error-to-status
  mappings duplicated across every handler -> consolidate at the transport/trust boundary (Tier 2).
- **Swallowed errors:** bare `catch { return null }` or log-and-ignore blocks that hide failures ->
  flag as **Tier 3** because propagating errors may change runtime behavior.
- **Magic literals & noise comments:** hoist repeated magic constants/timeouts to named constants;
  strip comments that merely narrate syntax (preserve _why_, invariants, and bug references).
- **Naming / contract drift (Tier 3 only):** flag clear mismatches—such as a `getX` function with
  hidden write side effects or conflicting names for the same domain ID across adjacent modules.
  Skip subjective renaming.

---

## 4. Liveness, Dead Code & Migration Cruft

- **Entry-point reachability:** code is live only if reachable from real entry points (`main`,
  library `exports`, CLI commands, routes, jobs, framework hooks). Code referenced only by itself or
  its own unit test is dead.
- **Static vs. dynamic caution:** static analysis misses reflection, string-based dispatch, DI
  containers, serialization hooks, and external consumers. Classify ambiguous exports or dynamic
  targets as **Tier 3**.
- **Cascading cleanup:** deleting a dead entry point often orphans downstream helpers, types,
  constants, configs, and tests. Re-scan the local graph after each deletion batch until no new
  orphans appear.
- **Migration & legacy cruft:** remove commented-out code blocks (Git preserves history, Tier 1),
  collapse permanently constant feature flags / dead `legacyMode` branches (Tier 1/2), and remove
  verified-unused `_old`/`v1` dual tracks (Tier 2 internal, Tier 3 exported).

---

## 5. Safe Refactoring Mechanics

- **Characterization tests first:** when modifying untested legacy code, write tests that capture
  current observable behavior before touching structure.
- **Small atomic steps:** isolate one structural move per batch (dead code, then reuse, then
  flattening) and verify tests between batches.
- **Expand-Contract (Parallel Change):** when reshaping a widely used internal signature or data
  shape, add the new form alongside the old, migrate callers incrementally while staying green, then
  remove the old form.
- **Branch by Abstraction / Strangler:** for large module replacements, introduce a clean seam, move
  traffic/callers piece by piece, and delete the legacy implementation once unreferenced.

---

## 6. Test Suite Refactoring (Phase B Only)

- **Test behavior, not implementation:** healthy tests should survive internal refactoring
  unchanged. Tests that break only because a private helper was renamed or inlined are coupled to
  implementation details—rewrite against the public contract or delete if public-contract tests
  already cover that behavior.
- **DAMP, not DRY:** production code favors DRY; tests favor **DAMP (Descriptive And Meaningful
  Phrases)**. Collapse repetitive input/output cases into clear **parameterized / table-driven
  tests**, but do **not** hide test intent behind deep helper hierarchies or opaque shared `setUp`
  inheritance.
- **Common test smells:**
    - _Duplicate branch micro-tests_ (multiple cases testing the same equivalence class) -> keep one
      representative + boundaries, or table-drive.
    - _Tautological / mirror tests_ (asserting constants, mock setups, or reimplemented production
      math) -> replace with real behavioral assertions or delete.
    - _Over-mocked interaction tests_ (asserting internal call order on private collaborators) ->
      assert observable outcomes/state instead.
    - _General Fixture bloat_ (constructing huge unrelated state) -> trim to minimal local builders
      with explicit overrides.
- **Objective pruning criterion:** delete or merge a test only if remaining tests kill the same
  mutants (when mutation testing is available) or cover the exact same observable behavior and
  branches. When uncertain, keep the test.
