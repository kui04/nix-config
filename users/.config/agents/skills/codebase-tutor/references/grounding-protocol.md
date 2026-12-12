# Codebase Grounding Protocol

## Table of Contents

1. [Exploration Routing: Code-Graph MCP vs. Portable Mode](#1-exploration-routing-code-graph-mcp-vs-portable-mode)
2. [Budgeted BFS & Open Questions Discipline](#2-budgeted-bfs--open-questions-discipline)
3. [Uncovering "Why": Tests, ADRs, and Filtered `git log -L`](#3-uncovering-why-tests-adrs-and-filtered-git-log--l)
4. [Static Analysis Dynamic-Dispatch Blind Spots](#4-static-analysis-dynamic-dispatch-blind-spots)

---

## 1. Exploration Routing: Code-Graph MCP vs. Portable Mode

1. **If a Code-Graph or Semantic LSP MCP is available** (e.g., CodeGraph, LatentGraph, Repowise,
   Serena):
    - Query high-centrality symbols, module communities, and direct callers/callees first to save
      context tokens.
    - Still read the exact `<=25`-line source slice before quoting or citing it.
2. **Portable Zero-Dependency Mode (default)**:
    - Run
      `python3 <skill_dir>/scripts/scan_repo_map.py <repo_path> --depth 3 --file-cap 30 --byte-cap 204800`.
    - Use the JSON summary (`entry_candidates`, `core_files_by_centrality`, `canonical_docs`,
      `test_files`) to choose which files to read next.
    - Treat `README.md` strictly as a **claim to verify** against real code—explicitly call out
      discrepancies when `README.md` is stale.

## 2. Budgeted BFS & Open Questions Discipline

- Never dump entire directories or read unbounded files into context.
- Expand outward from entry points along the single Golden Path first.
- Whenever `scan_repo_map.py` reports `truncated: true` or you hit a read budget, **never guess or
  extrapolate unread files**. Log skipped paths into `open_questions` and disclose them
  transparently to the learner.

## 3. Uncovering "Why": Tests, ADRs, and Filtered `git log -L`

Current code answers _How_; combine three evidence sources to answer _Why_:

1. **Executable Specifications (Unit/Integration Tests)**: Read Given-When-Then tests before diving
   into glue code; prefer running read-only tests (`python3 -m unittest`, `pytest -q`) to ground
   behavior deterministically.
2. **Canonical Design Docs**: Check `CONTEXT.md`, `docs/adr/`, and `AGENTS.md` for recorded
   architecture trade-offs.
3. **Line-Range Git Archeology (`git log -L`)**:
    - Run `git log -L <start>,<end>:<file> -n 5 --no-patch` (or with `--stat`) to trace why a
      non-obvious guard or patch exists.
    - **Filter out trivial commits**: ignore pure formatting (`style:`, whitespace/trailing
      newlines), comment-only edits, dead-code deletions, and mechanical renames. Surface only
      commits that explain behavioral or architectural trade-offs, tagged as
      `[Rationale: Commit <sha>]`.

## 4. Static Analysis Dynamic-Dispatch Blind Spots

Static reading and AST maps lose precision at runtime indirection seams. Whenever you encounter one
of the patterns below, **explicitly declare a Runtime Dynamic-Binding Boundary** rather than
claiming a guaranteed call edge:

| Dynamic Pattern                                                             | Why Static Analysis Breaks                               | Required Tutor Action                                                                                                                          |
| :-------------------------------------------------------------------------- | :------------------------------------------------------- | :--------------------------------------------------------------------------------------------------------------------------------------------- |
| **Plugin / Event Registry** (`registry.emit(...)`, pub/sub)                 | Subscribers are registered dynamically at runtime        | Label as runtime boundary; list registered callbacks found in tests/app wiring or verify via read-only test run                                |
| **Dependency Injection (DI) Container**                                     | Concrete implementation bound via config/container       | Name the interface, list candidate implementations in repo, mark concrete wiring as `[Inference/Unverified]` unless verified in bootstrap code |
| **Interface Polymorphism / Reflection** (`getattr`, factories)              | Target method resolved from runtime values               | State possible concrete types and show how tests instantiate the boundary                                                                      |
| **Implicit Framework Routing / Middleware**                                 | Decorators or file-based routes wire handlers implicitly | Point to the routing registration table or test harness that proves dispatch order                                                             |
| **Async / External Coupling** (Redis channels, MQ topics, shared DB tables) | Producers and consumers share no direct code import      | Explicitly note the implicit contract key/topic and mark cross-service consumers outside the repo as unverified                                |
