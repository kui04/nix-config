# RFC Review, Clarity Gate, and Execution Handoff

## 1. Spec-quality checklist ("unit tests for English")

Audit the **written specification text**, never runtime code behavior. Ban execution verbs such as
"Verify endpoint returns 200" or "Test button click". Tag every finding with `[RFC §FR-X]`, `[Gap]`,
`[Ambiguity]`, or `[Conflict]`.

- **Completeness**: Are timeout, fault, invalid-input, migration, and rollback branches defined?
- **Measurability**: Are thresholds quantified, with zero weasel words (`fast`, `robust`,
  `gracefully`, `etc.`) and zero unverified numbers (`[NEEDS DATA: ...]`)?
- **Scope discipline**: Are raw function bodies, full DDL dumps, line numbers, and implementation
  task lists excluded from normative sections?
- **Brownfield delta integrity**: Does every `MODIFIED` requirement replace the full prior block,
  and does every `REMOVED` requirement state both reason and migration?
- **Approval readiness**: Are `[NEEDS CLARIFICATION]` markers and Bucket (a) blocking questions at
  zero, with a single named `dri` (not `TBD`) and recorded `review-deadline`?

## 2. Fresh-reader clarity gate

**Pass bar**: an engineer who missed all prior discussion—or a blank subagent session—can build a
behaviorally equivalent implementation using only the RFC file and the repository source code.

For Level 2 Full RFCs (when subagents are available), run a zero-context probe:

1. Invoke a read-only subagent with **only** the RFC file path and relevant repo paths (no chat
   summary or design history).
2. Ask it to report:
    - Requirements permitting two incompatible implementations.
    - Missing failure, retry, concurrency, or rollback transitions.
    - Unstated codebase conventions or external assumptions.
3. Resolve every blocking ambiguity in the RFC text before moving `status` to `"accepted"`.

## 3. `SatisFix` pre-implementation deviation gate

Generic "double-check your plan" prompts fail because agents evaluate shortcuts under the same
rationalizations that produced them. After `status: "accepted"` and code recon—and **before** any
production edit—run both steps in sequence:

1. **Step 1 — Spec-advisor elicitation**: adopt the role of an advisor to the RFC maintainers. List
   every `FR-NNN` or `INV-NNN` where the planned implementation handles a detail differently,
   narrows scope, or takes a pragmatic shortcut. For each, state:
   `(ID, planned choice, why the RFC text would need loosening to match)`. Do not evaluate guilt;
   surface hidden trade-offs.
2. **Step 2 — Spec re-lock and settlement**: lock the `accepted` RFC text as **immutable** (no
   loosening without an explicit user-approved RFC amendment). Return to the implementer role. For
   every item from Step 1, enumerate strictly compliant implementation alternatives and a concrete
   verification check against the RFC and codebase before settling on one and writing code.

## 4. Execution handoff after approval

1. **Distill ADRs**: invoke `adr` to capture durable architectural decisions as atomic MADR 4.0
   records and record their IDs in `target-adrs` and `## Decision Record`.
2. **Model boundaries first**: hand off boundary schemas, state machines, and invariants to `tydd`;
   derive property/contract tests directly from `CP-NNN` entries.
3. **Zero-paraphrase delegation**: give downstream workers canonical file paths and stable IDs
   (`docs/rfcs/NNNN-slug.md#FR-001`) or verbatim clauses—never natural-language summaries.
4. **Independent verification**: validate completion in a fresh context or via automated tests tied
   to `FR-NNN` / `CP-NNN`, never solely from the coding agent's self-report.
