---
name: rfc
description: >-
    Draft, iterate, review, ratify, or retire Requests for Comments (RFCs), RFDs, and technical
    design proposals. Use when framing unresolved architectural trade-offs, cross-module or
    cross-team contracts, irreversible data/protocol/security changes, or features spanning multiple
    agent sessions before writing code; also use when running spec-quality audits, fresh-reader
    clarity checks, or pre-implementation compliance gates against an approved RFC. Do not use for
    already-settled single architectural decisions or retroactive docs for shipped code (route to
    `adr`), small single-session reversible edits, product-only PRDs without technical contracts, or
    persistent repository-wide operational rules (`AGENTS.md`).
---

# RFC — Requests for Comments and Technical Design Proposals

An RFC resolves **open** technical trade-offs and locks behavioral contracts before code is written.
It serves two audiences without mixing their concerns: human reviewers need honest motivation,
trade-offs, and ownership; stateless agents need low-noise invariants, unambiguous requirements, and
zero implementation dumps.

## Triage gate: skip, Mini-RFC, Full RFC, or ADR

Before drafting, pick the smallest artifact that protects the decision:

- **Shipped code or already-locked single decision**: refuse a retrofit RFC; route to `adr`.
- **Level 0 (Skip RFC)**: single module, reversible ("two-way door"), one-session scope—decline the
  RFC and use direct planning, `tydd`, and tests.
- **Level 1 (Mini-RFC, under 900 words)**: single-team feature spanning multiple agent sessions or
  multi-module interfaces.
- **Level 2 (Full RFC, 1,500-2,500 words)**: irreversible "one-way door" (persistent storage or
  schema, external API/protocol, security/trust boundary, cross-team contract, high rollback cost).
- **One-sentence scope test**: if the summary needs `"and also"` across unrelated bounded contexts,
  split into sequenced RFCs.

## Modes

| Mode                      | When to use                                                  | Reference                        |
| ------------------------- | ------------------------------------------------------------ | -------------------------------- |
| **Draft**                 | Frame an open design (Mini-RFC or Full RFC)                  | `references/rfc-templates.md`    |
| **Review & Clarity Gate** | Audit spec text, run fresh-reader probe, or run `SatisFix`   | `references/review-and-gates.md` |
| **Ratify & Handoff**      | Record consensus, distill ADRs via `adr`, hand off to `tydd` | `references/review-and-gates.md` |
| **Close / Retire**        | Mark `implemented`, `superseded by RFC-MMMM`, or `abandoned` | `SKILL.md` (Step 4 & guardrails) |

## Core workflow

### Step 1 — Recon live code and align intent first

1. Detect existing RFC/RFD/design directories (`docs/rfcs/`, `rfcs/`, `rfd/`, `docs/design/`),
   numbering (`NNNN-slug.md`), index files, and house templates. Follow existing conventions;
   bootstrap `docs/rfcs/NNNN-slug.md` (4-digit zero-padded) when none exist. Compute `max(NNNN) + 1`
   dynamically and check for duplicate numeric prefixes across branches.
2. Read governing ADRs, related RFCs, and touched source files first. Omit directory tours and facts
   inferable from the repository.
3. **Anti-rubber-stamp pause**: never dump a multi-page draft cold when scope, invariants, or
   options are unaligned. Share a 5-10 line framing of the problem and candidate options, ask 1-3
   highest-impact questions (`Scope > Security/Privacy > UX/DX > Technical Details`, leading with a
   recommended option), and wait for alignment.

### Step 2 — Draft verifiable contracts, not implementation code

Load `references/rfc-templates.md`:

- Pin `TL;DR and Core Invariants` and metadata (`status`, single accountable `dri`—never `TBD`,
  `reviewers`, `review-deadline`, `target-adrs`) at the top.
- Write `Motivation` as compact narrative prose decoupled from the proposed solution, paired with
  explicit `Non-Goals` and `Assumptions`.
- Split **Guide-level explanation** (mental model, ergonomics, error/migration UX) from
  **Reference-level explanation** (Mermaid topology/state/sequence diagrams, boundary types, failure
  modes).
- Express normative requirements with **IETF RFC 8174 ALL-CAPS keywords**, **EARS 5-clause syntax**,
  **stable IDs** (`FR-001`, `INV-001`), and **Correctness Properties** (`CP-001`: round-trip,
  idempotency, monotonicity). Add `Always / Ask First / Never` boundaries for automated/agent
  actions. Ban vague words (`fast`, `gracefully`, `robust`, `etc.`).
- Express brownfield contract edits as explicit `ADDED`, `MODIFIED` (full requirement replacement,
  never partial prose patches), or `REMOVED` (with reason and migration).
- Include steel-manned `Drawbacks` and `Rationale and Alternatives` with a **Do Nothing / Status
  Quo** baseline. Keep rejected alternatives terse and quarantined from normative rules.
- Cap inline markers at **max 3 `[NEEDS CLARIFICATION: question — owner]`** (use
  `[NEEDS DATA: metric]` instead of guessed numbers); place reasonable defaults in
  `### Assumptions`. Partition `## Unresolved Questions` into **(a) Blocking Approval**, **(b)
  Deferrable to Prototyping/Implementation**, and **(c) Out-of-Scope Future Work**.
- Front-load **Production Readiness** (trust boundaries, observability signals, rollback trigger and
  path). Exclude raw function bodies, full SQL DDL dumps, line numbers, and task checklists.

### Step 3 — Audit spec quality and fresh-reader clarity

Run the Spec-Quality Checklist ("Unit Tests for English") and Fresh-Reader Clarity Gate in
`references/review-and-gates.md`. Block `accepted` while any `[NEEDS CLARIFICATION]` marker or
Bucket (a) blocking question remains open.

### Step 4 — Ratify, distill ADRs, and guard handoff

- Seek rough consensus (no unaddressed fatal technical flaw). On approval, set `status: "accepted"`
  and fill `## Decision Record` with outcome, `dri`, **Recorded Dissent**, and measurable **Revisit
  Triggers**. Move rejected proposals to `"abandoned"` with reasons instead of deleting them.
- Distill durable architectural choices into atomic MADR 4.0 records via `adr` and link them in
  `target-adrs` and `## Decision Record`.
- Before implementing an `accepted` RFC, run the two-step **`SatisFix` deviation gate** in
  `references/review-and-gates.md`, hand off boundary types via `tydd`, and verify completion in an
  independent context or automated test suite—never coder self-attestation.

## Hard guardrails

- **Code-dump ceiling**: limit code blocks to boundary types/schemas, wire/CLI signatures, state
  machines, and `<= 25`-line usage snippets.
- **Temporal authority**: do not implement from a `draft` or `review` RFC unless explicitly running
  a spike. Once `implemented`, freeze the RFC; live code and distilled ADRs govern maintenance, and
  major pivots require a new RFC.
- **Zero-paraphrase handoff**: pass canonical `path#ID` anchors (`docs/rfcs/NNNN-slug.md#FR-001`) or
  verbatim clauses across subagents and sessions—never natural-language summaries.
- **Self-contained code comments**: do not proactively reference RFC or ADR identifiers in source
  code comments; explain the underlying invariant or constraint directly so the code stays readable
  without chasing external document IDs that may move or be superseded. Only cite an RFC or ADR ID
  in a comment when explicitly requested or required by repository tooling.
- **Zero fabricated data and language fit**: mark missing numbers `[NEEDS DATA: ...]`. Write
  generated RFCs in the target repository's `docs/` language, or the user's request language in new
  repositories.

## References

- `references/rfc-templates.md`: Full RFC template, Mini-RFC subset, and EARS + RFC 8174 table.
- `references/review-and-gates.md`: Spec-Quality Checklist, Fresh-Reader Clarity Gate, `SatisFix`
  protocol, and execution handoff rules.
