# ADR Lifecycle, Distillation, and Drift Audit

Load this reference when superseding or amending an existing ADR, distilling an accepted RFC into
ADRs, or auditing whether live code matches historical decisions.

## 1. Full supersession (`ADR-NNNN` -> `ADR-MMMM`)

1. Create `ADR-MMMM` explaining in `## Context and Problem Statement` what changed since `ADR-NNNN`.
2. In `ADR-MMMM`, link backward under `## More Information`: `Supersedes [ADR-NNNN](NNNN-old.md).`
3. On `ADR-NNNN`, edit **only** these fields—leave all original body prose untouched:
    - `status: "superseded by ADR-MMMM"` (plain string, no Markdown link in YAML)
    - `date: YYYY-MM-DD`
    - Under `## More Information`: `Superseded by [ADR-MMMM](MMMM-new.md).`
4. Update the ADR index (`README.md`) if present.

## 2. Partial amendment and dated addenda

- **Substantive partial change** (one slice changes while the parent decision remains active): write
  a narrow `ADR-MMMM` that links `Amends [ADR-NNNN](NNNN-parent.md).` under `## More Information`.
  On `ADR-NNNN`, update only `status: "implemented (amended by ADR-MMMM)"`, `date`, and add
  `Amended by [ADR-MMMM](MMMM-amendment.md).` under `## More Information`.
- **Minor factual note** (post-launch metric, vendor price shift, errata): append a dated line under
  `## More Information` (`YYYY-MM-DD Addendum: ...`). Do not edit the original decision text.

## 3. RFC-to-ADR distillation (`RFC` -> 1..N ADRs)

Run when an RFC reaches `accepted` or `implemented`:

1. Read the canonical RFC and identify each durable, cross-cutting architectural choice. Skip local
   implementation steps, rollout checklists, and rules that belong in `AGENTS.md`.
2. Draft one atomic MADR 4.0 file per choice (typically one to five ADRs). Match status honestly:
    - `"accepted"` for ratified choices whose code is not yet merged.
    - `"implemented"` for ratified choices already verified in live code.
    - `"proposed"` for sub-decisions still awaiting a spike or human sign-off.
3. Wire bidirectional links: set `origin-rfc: "RFC-NNNN"` and link the RFC under
   `## More Information` in each ADR; record the created ADR IDs back in the RFC's outcome table.

## 4. Non-mutating drift audit (doc-gardening)

Treat audit runs as **read-only**. Do not mutate historical ADRs or rewrite working code during an
audit.

### Hygiene scan (run from repository root)

```bash
# Detect duplicate numeric prefixes (for example, two 0007-*.md files merged from parallel branches)
fd -t f '^[0-9]+-.*\.md$' docs/adr | xargs -r -n1 basename | cut -d- -f1 | sort | uniq -d

# List status and governed files globs without loading every full ADR body
rg -n '^(status|date|files|origin-rfc):' docs/adr/
```

Check manually for broken relative links and `files:` globs that no longer match any path.

### Two-stage triage

1. Filter via the index or frontmatter scan above. Skip `superseded`, `deprecated`, and `rejected`
   records unless auditing link integrity.
2. For each `accepted` or `implemented` ADR: run its `### Confirmation` command (when read-only and
   safe) and inspect its governed `files:` paths. Classify as:
    - **Corroborated**: live code and automated checks match the decision.
    - **Drifted**: concrete `file:line` evidence contradicts the decision.
    - **Revisit Triggered**: a threshold listed in `## More Information` now holds.

### Report and human decision gate

Never edit an `accepted` or `implemented` ADR to match drifted code, and never flip `status` to
`superseded` without human confirmation—code drift may be an accidental regression or an
undocumented pivot. Output a concise report citing exact `ADR-NNNN` and `file:line` evidence, then
ask the user to choose per item:

1. Fix the code regression to restore compliance with `ADR-NNNN`.
2. Draft a `proposed` superseding or amending ADR documenting the new reality.
3. Mark the ADR `deprecated` if the governed subsystem no longer exists.
