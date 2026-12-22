# RFC Templates and Normative Syntax

## Full RFC template (1,500-2,500 words)

```markdown
---
rfc: "NNNN"
title: "<Concise Title>"
status: "draft" # draft | review | accepted | implemented | superseded by RFC-MMMM | abandoned
dri: "<single accountable owner>"
reviewers: []
created: YYYY-MM-DD
review-deadline: YYYY-MM-DD
target-adrs: []
---

# RFC-NNNN: <Title>

## TL;DR and Core Invariants

<One-paragraph summary of the problem, chosen approach, and main trade-off.>

- `INV-001`: <Non-negotiable invariant>
- Boundaries (when automating): `Always`: <...> | `Ask First`: <...> | `Never`: <...>

## Motivation and Non-Goals

<Compact prose describing the quantified pain and constraints, independent of the solution.>

### Non-Goals

- <Explicitly excluded capability or scope>

### Assumptions

- <Informed default used where clarification was non-blocking>

## Guide-Level Explanation

<Mental model, usage/CLI/API ergonomics, error behavior, and migration experience as if shipped.>

## Reference-Level Explanation

<Mermaid topology, sequence, or state diagram + boundary types/schemas (no raw function bodies).>

### Normative Requirements

<!-- For brownfield changes, group under ADDED / MODIFIED (full replacement) / REMOVED (reason + migration). -->

- `FR-001`: WHEN <trigger>, the <system> MUST <observable response>.
- `FR-002`: IF <fault>, THEN the <system> MUST <mitigation>.

### Correctness Properties

- `CP-001`: <Universal invariant, round-trip, idempotency, or monotonicity> (validates `FR-001`).

## Production Readiness

- Security / trust boundaries: <auth, data handling, isolation>
- Observability: <metrics, logs, alerts confirming health or failure>
- Rollback: <trigger condition and concrete reversal path>

## Drawbacks

- <Concrete operational, complexity, latency, or migration cost accepted>

## Rationale and Alternatives

<!-- Keep rejected options terse and quarantined from normative rules. -->

- **Do Nothing / Status Quo**: <impact and why insufficient>
- **<Alternative A>**: <concise rejection reason>

## Unresolved Questions

- **Blocking Approval**: <must resolve before `accepted`; max 3 `[NEEDS CLARIFICATION: q — owner]`>
- **Deferrable to Prototyping/Implementation**: <bounded unknowns safe to resolve later>
- **Out-of-Scope Future Work**: <noted without committing current or future scope>

## Decision Record

- Outcome: `<accepted | abandoned | superseded by RFC-MMMM>` | DRI: `<name>` | Date: `YYYY-MM-DD`
- Recorded dissent: `<unresolved objections noted under rough consensus, or "none">`
- Revisit triggers: `<measurable condition that justifies reopening or superseding>`
- Distilled ADRs: `<[ADR-XXXX](../adr/XXXX-slug.md)>`
```

## Mini-RFC variant (under 900 words)

Copy the Full frontmatter, `## TL;DR and Core Invariants`, `## Motivation and Non-Goals`, and
`## Decision Record`. Collapse the middle into three lean sections:
`## Design and Normative Requirements` (Mermaid/types plus EARS `FR-NNN` and brownfield deltas),
`## Drawbacks and Alternatives` (with status quo), and `## Rollback and Verification`.

## EARS + IETF RFC 8174 syntax

Only ALL-CAPS keywords (`MUST`, `MUST NOT`, `SHOULD`, `SHOULD NOT`, `MAY`) carry normative force.
Put one normative verb and one observable behavior per requirement ID; every `SHOULD` must state
when an exception is valid.

| Pattern            | Clause template                                                         |
| ------------------ | ----------------------------------------------------------------------- |
| Ubiquitous         | `The <system> MUST <observable response>.`                              |
| State-driven       | `WHILE <state holds>, the <system> MUST <observable response>.`         |
| Event-driven       | `WHEN <trigger event>, the <system> MUST <observable response>.`        |
| Unwanted behavior  | `IF <fault or invalid condition>, THEN the <system> MUST <mitigation>.` |
| Optional / variant | `WHERE <feature or mode is enabled>, the <system> MUST <response>.`     |
