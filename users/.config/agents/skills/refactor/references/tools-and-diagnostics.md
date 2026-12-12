# Diagnostic Tools & Git Forensics Reference

Load this reference in Step 2 to prioritize targets with Git history and run language-appropriate
static analysis tools.

---

## 1. Missing CLI Tool Policy

Never install external CLI tools silently. Before invoking any optional tool below:

1. Check if it is already available (`command -v <tool>`, or project-local runner such as
   `./node_modules/.bin/<tool>`, `cargo <subcmd> --version`, `uv run <tool> --version`).
2. If the tool is **not** installed and would materially improve accuracy for the current task (for
   example `knip` in a large TypeScript repo or `jscpd` in a multi-file sweep):
    - Explain in one sentence what the tool detects and why it helps here.
    - Ask the user whether they want to add/install it (using their project's package manager or
      environment tooling) OR continue with built-in compiler/linter checks plus manual analysis.
3. If the user declines or wants zero setup, fall back cleanly to built-in compiler warnings,
   linters, and manual entry-point/symbol inspection.

---

## 2. Git Forensics: Default Scope & Hotspots

Use these read-only commands when the user does not specify an explicit target path.

### Current branch diff

```bash
# Changed files relative to default branch (adjust main/master as needed)
git diff --name-only main...HEAD
# Plus uncommitted working-tree changes
git status --short
```

### Churn hotspots (high modification frequency in recent history)

```bash
# Top 15 most frequently modified files in the last 90 days (or last 100 commits)
git log --since="90 days ago" --name-only --pretty=format: \
  | grep -v '^$' \
  | sort | uniq -c | sort -rn | head -n 15
```

Combine churn with file size (`wc -l`) or complexity to spot true **hotspots** (high churn x high
complexity). Ignore complex legacy files that never change unless the user explicitly requested a
full-repo sweep.

### Change coupling (files that repeatedly change together)

When a hotspot file is found, check which other files frequently appear in the same commits—this
often exposes hidden copy-paste clones or broken module boundaries:

```bash
git log -n 50 --pretty=format: --name-only -- <hotspot-file> \
  | grep -v '^$' | sort | uniq -c | sort -rn | head -n 10
```

---

## 3. Multi-Language Clone & Structural Tools

| Tool              | Purpose                                                                   | Typical Read-Only Invocation                                         | Notes                                                                                          |
| :---------------- | :------------------------------------------------------------------------ | :------------------------------------------------------------------- | :--------------------------------------------------------------------------------------------- |
| `jscpd`           | Type 1–3 copy-paste clone detection (220+ formats, token rolling hash)    | `jscpd --min-tokens 50 --min-lines 6 --reporters consoleFull <path>` | Tune `--min-tokens` (default ~50) to filter short coincidental matches; supports `--gitignore` |
| `ast-grep` (`sg`) | AST pattern search for structural anti-patterns and pass-through wrappers | `sg --pattern '<pattern>' <path>`                                    | Far higher precision than regex for finding redundant try/catch or wrapper shapes              |
| `semgrep`         | Custom/community anti-pattern & code-smell rules                          | `semgrep scan --config auto <path>`                                  | Useful for recurring codebase-specific anti-patterns                                           |

---

## 4. Language-Specific Dead Code, Dependency & Mutation Tools

### TypeScript / JavaScript

| Tool                 | Purpose                                                                                    | Read-Only Invocation                                                              |
| :------------------- | :----------------------------------------------------------------------------------------- | :-------------------------------------------------------------------------------- |
| `knip`               | Unused files, exports, types, and `package.json` dependencies via entry-point module graph | `npx knip` (check `knip.json` / framework plugins first to avoid false positives) |
| `dependency-cruiser` | Orphan modules, circular dependencies, and architectural boundary rules                    | `npx depcruise --config .dependency-cruiser.js <src>`                             |
| `tsc`                | Type-checker unused locals/params baseline                                                 | `npx tsc --noEmit --noUnusedLocals --noUnusedParameters`                          |
| `stryker`            | Mutation testing for objective test-pruning verification                                   | `npx stryker run --mutate <target-file>`                                          |

### Python

| Tool      | Purpose                                                                                 | Read-Only Invocation                           |
| :-------- | :-------------------------------------------------------------------------------------- | :--------------------------------------------- |
| `ruff`    | Fast lint for unused imports/vars, complexity (`C901`), simplify (`SIM`), dead branches | `ruff check --select F,SIM,C90,PIE,RET <path>` |
| `vulture` | Dead functions, classes, methods, and variables with confidence score                   | `vulture <path> --min-confidence 80`           |
| `mutmut`  | Mutation testing for Python test suites                                                 | `mutmut run --paths-to-mutate <path>`          |

### Rust

| Tool            | Purpose                                                                                            | Read-Only Invocation                                                                       |
| :-------------- | :------------------------------------------------------------------------------------------------- | :----------------------------------------------------------------------------------------- |
| `cargo clippy`  | Dead code (`dead_code`), redundant clones, needless borrows, cognitive complexity, collapsible ifs | `cargo clippy --all-targets -- -W clippy::cognitive_complexity -W clippy::redundant_clone` |
| `cargo-machete` | Fast unused dependency detection in `Cargo.toml`                                                   | `cargo machete`                                                                            |
| `cargo-udeps`   | Compiler-backed unused dependency check (requires nightly)                                         | `cargo +nightly udeps --all-targets`                                                       |
| `cargo-mutants` | Mutation testing for Rust crates                                                                   | `cargo mutants --file <path>`                                                              |

### Go

| Tool                                           | Purpose                                                           | Read-Only Invocation                                        |
| :--------------------------------------------- | :---------------------------------------------------------------- | :---------------------------------------------------------- |
| `deadcode` (`golang.org/x/tools/cmd/deadcode`) | Call-graph reachability analysis from `main` / test entry points  | `deadcode -test ./...`                                      |
| `golangci-lint`                                | Aggregates `unused`, `unparam`, `gocognit`, `dupl`, `staticcheck` | `golangci-lint run --enable=unused,unparam,gocognit <path>` |

### Nix (Relevant for NixOS / Flake Repositories)

| Tool      | Purpose                                                               | Read-Only Invocation  |
| :-------- | :-------------------------------------------------------------------- | :-------------------- |
| `deadnix` | Unused Nix lambda arguments, `let` bindings, and `inherit` statements | `deadnix <path>`      |
| `statix`  | Nix anti-patterns and redundant expressions                           | `statix check <path>` |

---

## 5. Interpreting Tool Output Safely

1. **Cross-check entry points before trusting dead-code reports:** if `knip`, `vulture`, or
   `deadcode` flags a file or function that is invoked via CLI config, framework file-based routing,
   reflection, or Nix/Makefile scripts, classify it as **Tier 3** or exclude it—do not blindly
   delete.
2. **Use a ratchet baseline:** on legacy repositories with large pre-existing debt, record the
   current warning/clone count as a baseline and ensure every refactor pass strictly reduces or
   holds that number without blocking on unrelated legacy files.
3. **Never let tool noise bloat the plan:** filter findings for high signal and concrete
   actionability before presenting Step 4's confirmation table.
