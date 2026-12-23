# MADR 4.0 Templates and Confirmation Archetypes

Use authentic MADR 4.0.0 section names and field semantics. Never mix in stale MADR 3.x keys
(`deciders`, `## Validation`, or Markdown links inside YAML `status`).

## Full MADR 4.0 template

Use for cross-cutting, irreversible, or multi-option architectural decisions.

```markdown
---
status: "proposed" # proposed | accepted | implemented | deprecated | superseded by ADR-NNNN
date: YYYY-MM-DD
decision-makers: [name-or-role]
consulted: [name-or-role] # optional: two-way input before decision
informed: [name-or-role] # optional: one-way notice after decision
files: ["path/to/governed/**"] # optional: globs for code governed by this ADR
origin-rfc: "RFC-NNNN" # optional: originating RFC identifier
---

# ADR-NNNN: <Title Naming Problem and Chosen Solution>

## Context and Problem Statement

State the constraint, problem, and why a decision is required now in two to four concrete sentences.
Link relevant issues or PRs. Omit repository overviews inferable from code.

## Decision Drivers

- <Force, invariant, or constraint that drives selection>
- <Measurable quality attribute, cost limit, or operational risk>

## Considered Options

- <Option 1 — chosen>
- <Option 2 — rejected>
- <Do nothing / status quo — when viable>

## Decision Outcome

Chosen option: "<Option 1>", because <concise justification mapped to Decision Drivers>.

### Consequences

- Good, because <concrete benefit or invariant established>
- Bad, because <concrete cost, complexity, or operational trade-off accepted>

### Confirmation

- Governed boundary: <rule that code must preserve>
- Automated check: `<deterministic command, test path, or linter rule>`
- Code rationale: <non-obvious entry point or boundary; state the invariant directly without citing
  ADR/RFC IDs>

## Pros and Cons of the Options

### <Option 1>

- Good, because <argument>
- Neutral, because <trade-off that is neither clearly good nor bad>
- Bad, because <argument>

### <Option 2>

- Good, because <argument>
- Bad, because <argument>

## More Information

- Revisit triggers: <measurable condition that invalidates this choice>
- Originating RFC: [RFC-NNNN](../rfcs/NNNN-slug.md)
- Supersedes / Related ADRs: [ADR-XXXX](XXXX-slug.md)
```

## Minimal MADR 4.0 variant

For bounded, single-team choices where inline rationale suffices, copy the Full template and omit
`consulted`, `informed`, `origin-rfc`, `## Decision Drivers`, `## Pros and Cons of the Options`, and
`## More Information`. Retain `status`, `date`, `decision-makers`, `files`,
`## Context and Problem Statement` (2-3 sentences), `## Considered Options`, `## Decision Outcome`
(with `### Consequences` and `### Confirmation`).

## `### Confirmation` archetypes

Prefer deterministic checks that block in CI. Use manual review only when no automated signal
exists.

| Invariant type           | Example deterministic check                                                |
| ------------------------ | -------------------------------------------------------------------------- |
| Module / import boundary | `cargo test -p arch-tests lease_boundary` / `dependency-cruiser`           |
| Banned API or pattern    | `ast-grep scan` rule or `rg -n '<banned>' src/` returning zero hits        |
| Schema / config contract | CI schema validator, `nix flake check`, or contract round-trip test        |
| Review-only fallback     | Checklist item in PR review; explain the invariant inline (no ADR/RFC IDs) |
