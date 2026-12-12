# Ephemeral Personal Cheat-Sheet Template

> **Rule**: Deliver this cheat sheet inline in chat (or as an isolated ephemeral output outside the repository). NEVER
> write or commit it into the target repository.

````markdown
# Mental Map: <Repository Name> (HEAD: <short_sha>)

## 1. Core Abstractions (Altitude 1)

<!-- <= 10-node static Mermaid diagram; do not repeat edges in prose -->

```mermaid
flowchart LR
  Entry[Entry Point] --> Guard[Auth / Policy Guard]
  Guard --> Core[Core Handler]
```
````

## 2. Verified Golden Path (Altitude 2)

1. **[Subgoal 1]** — `[Fact: path#Symbol:Lstart-Lend]`
2. **[Subgoal 2]** — `[Fact: path#Symbol:Lstart-Lend]`
3. **[Subgoal 3]** — `[Fact: path#Symbol:Lstart-Lend]`

## 3. Key Invariants & Design Rationale (Altitude 3–4)

- **Invariant**: <statement> `[Fact: ...]`
- **Why (Trade-off)**: <rationale> `[Rationale: ADR/Commit]`
- **Dynamic Boundary**: <runtime seam> `[Inference/Unverified]`

## 4. Your Progress (OLM 0–5) & Open Questions

- `concept_id`: `[###--] 3/5`
- **Open Questions**: <unread/deferred paths>

```

```
