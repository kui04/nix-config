---
name: adr
description: >-
    Author, supersede, amend, distill, or audit Architecture Decision Records (ADRs) in MADR 4.0
    format. Use when recording a settled architectural or technical trade-off, distilling an
    accepted RFC or design document into atomic immutable decisions, superseding or amending an
    existing ADR, auditing whether live code has drifted from accepted decisions, checking why an
    architectural choice exists, or triaging whether a decision belongs in an ADR, an RFC, or
    AGENTS.md. Do not use for open multi-option design proposals (route to `rfc`), routine commit
    messages, PR descriptions, changelogs, or everyday repository commands (`AGENTS.md`).
---

# ADR — Architecture Decision Records (MADR 4.0)

An ADR records **one** settled architectural decision, why it beat viable alternatives, and what
consequences the team accepts—in one to two pages. It exists so future engineers and stateless
agents understand non-obvious boundaries without guessing or repeating rejected debates.

## Triage gate: ADR, RFC, or neither

Before creating a file, route the request to the right channel:

- **Unresolved design, cross-component contract, or multi-step rollout**: stop and route to `rfc`.
  Do not disguise an open proposal or implementation schedule as an ADR.
- **Fact inferable from local code or manifests, reversible local tactic, or recurring CLI
  command**: decline the ADR. Route session-wide operational landmines to `agents-md`.
- **Settled, non-obvious boundary, storage/protocol/library choice, consistency or security
  invariant, or deliberate trade-off ("Chesterton's Fence")**: write one atomic ADR.

## Modes

| Mode                  | When to use                                                      | Reference                           |
| --------------------- | ---------------------------------------------------------------- | ----------------------------------- |
| **Author**            | Record a single settled decision (new or `proposed`)             | `references/madr-templates.md`      |
| **Distill**           | Extract durable atomic ADRs from an accepted/implemented RFC     | `references/lifecycle-and-audit.md` |
| **Supersede / Amend** | Replace or partially modify an `accepted` or `implemented` ADR   | `references/lifecycle-and-audit.md` |
| **Audit**             | Detect code drift, broken links, or revisit triggers (read-only) | `references/lifecycle-and-audit.md` |

## Core workflow

### Step 1 — Inspect repository conventions and live code

1. Detect existing ADR directories (`docs/adr/`, `docs/decisions/`, `adr/`,
   `architecture/decisions/`), filename schemes (`NNNN-slug.md`, `NNN-slug.md`, or
   `YYYY-MM-DD-slug.md`), index files (`README.md`), and house templates. Follow what already
   exists. When bootstrapping a repo with no ADR directory, default to `docs/adr/NNNN-slug.md`
   (4-digit zero-padded) with MADR 4.0.
2. Scan existing titles, statuses, and sequence prefixes immediately before writing. Compute
   `max(NNNN) + 1` dynamically and check for duplicate numeric prefixes—concurrent branches can
   merge two `0007-*.md` files without a Git conflict.
3. Read the real governed source files and manifests. Context, `files:` globs, and verification
   checks must reflect verified repository reality, never assumptions.

### Step 2 — Enforce atomicity, honest provenance, and trade-offs

- **One decision per file**: split bundled orthogonal choices (for example, database engine,
  migration tool, and retry queue) into separate ADRs so each can be superseded independently.
- **Honest provenance**: never write `status: "accepted"` or invent `decision-makers` for an
  unratified agent choice. Use `"proposed"` until a human decision-maker confirms; use `"accepted"`
  (ratified target, rollout pending or active) or `"implemented"` (verified live in code) only when
  ratified.
- **No strawman options and mandatory cost**: include only genuinely viable options (add status quo
  / do nothing when relevant). State at least one concrete `* Bad, because ...` cost for the chosen
  option. Keep rejected option details terse and quarantined in `## Pros and Cons of the Options`—
  verbose writeups of rejected designs act as high-similarity semantic distractors.
- If decision drivers, the chosen option, or ratification status remain ambiguous, ask one or two
  focused questions (leading with a recommended option) and wait before writing files.

### Step 3 — Write MADR 4.0 with executable `### Confirmation`

Load `references/madr-templates.md`. Pick **Full MADR 4.0** for cross-cutting or multi-option
decisions, or **Minimal MADR 4.0** for bounded choices.

- Keep YAML `status` as a plain quoted string (never embed Markdown links inside YAML `status`; put
  links in `## More Information`). Use `decision-makers`, optional `consulted` / `informed`, `files`
  globs for governed code paths, and optional `origin-rfc`.
- Follow authentic MADR 4.0 sections: `## Context and Problem Statement`, `## Considered Options`,
  `## Decision Outcome` (`Chosen option: "...", because ...`), `### Consequences`, and
  `### Confirmation`.
- Anchor `### Confirmation` to a deterministic check whenever feasible (architecture boundary test,
  linter or `ast-grep` rule, dependency rule, or runnable CLI check). Deterministic checks block in
  CI; LLM checks only advise. When editing governed source code, explain non-obvious constraints
  directly in comments instead of proactively citing `ADR-NNNN` or `RFC-NNNN` IDs.
- Exclude file-by-file task checklists, raw line numbers, and rollout schedules; those rot quickly
  and belong in the RFC or execution plan.

### Step 4 — Verify and update index

- Check that sequence numbers are unique, relative links resolve, `files:` globs match real or
  planned paths, and repository Markdown formatting passes.
- Update the ADR index (`README.md`) if the repository keeps one.
- For supersession, amendment, `RFC -> ADR` distillation, or drift audits, follow
  `references/lifecycle-and-audit.md`.

## Hard guardrails

- **Point-in-time immutability**: never rewrite the context, options, or outcome of an `accepted` or
  `implemented` ADR. Create a new ADR to supersede or amend it, and change only `status`, `date`,
  and a pointer in `## More Information` on the old file.
- **Code-vs-ADR precedence**: unless executing an explicitly requested migration for an `accepted`
  target ADR, when passing live code contradicts an `implemented` ADR, follow the live code
  conventions. Never rewrite unrelated working code to match a stale ADR; report every `file:line`
  vs `ADR-NNNN` discrepancy for human resolution.
- **Zero-paraphrase handoff**: when delegating work governed by an ADR, pass the canonical file path
  and verbatim `Decision Outcome` / `Confirmation` lines instead of summarizing them.
- **Self-contained code comments**: do not proactively reference ADR or RFC identifiers in source
  code comments; explain the underlying invariant or constraint directly so the code stays readable
  without chasing external document IDs that may move or be superseded. Only cite an ADR or RFC ID
  in a comment when explicitly requested or required by repository tooling.
- **Output language**: write generated ADRs in the target repository's documentation language, or
  the user's request language when starting a new repository.

## References

- `references/madr-templates.md`: Full and Minimal MADR 4.0 templates plus `### Confirmation`
  archetypes.
- `references/lifecycle-and-audit.md`: Supersession, partial amendment, RFC-to-ADR distillation, and
  non-mutating drift audit procedures.
