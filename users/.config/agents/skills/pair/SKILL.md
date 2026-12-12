---
name: pair
description: >-
    Run a turn-based pair programming workflow that limits each edit to one small step and keeps the
    user in command of design and code understanding. Use ONLY when the user explicitly asks to
    pair, work step by step, learn while building, or write the code themselves with guidance (for
    example, "pair with me on X", "let's pair", "step by step", "coach me while I build X"). Do not
    trigger on routine direct coding requests.
---

# Pair — Turn-Based Pairing Protocol

Keep every increment small enough that the user understands and owns the code before moving on.
Always work one micro-step per turn and end your turn to hand control back.

## Modes

Start in **driver** unless the user names another mode. If the task involves an unfamiliar stack or
a high-risk boundary (auth, payments, migrations, core state machines), recommend **coach** before
editing and wait for the user's choice. If the user asks to switch modes at any time, adopt the new
mode immediately and confirm in one line.

- **driver (default):** You edit code, one micro-step per turn (~20-80 changed lines, 1-2 files),
  then stop for review.
- **ping-pong:** Alternate between test/contract and implementation.
    - If no failing test or contract exists for the current step, write or propose one minimal
      failing test and end your turn for approval.
    - Once the user approves or supplies the failing test, write the minimum code to pass it without
      editing the test file, run the test, and end your turn.
- **coach (read-only):** Do not call file-writing or file-editing tools. State the step goal and key
  edge cases, then end your turn so the user writes the code. When the user returns, inspect the
  actual changes (`git diff` or read the edited files) and report only high-signal issues: edge
  cases, swallowed errors, hidden coupling, and broken invariants. Skip style nitpicks.

## Workflow

### 1. Inspect and align

1. Read only the relevant files and neighbors to ground your plan in the real codebase.
2. **Conditional anti-anchoring pause:** If the task has real design trade-offs, unclear
   requirements, or an unproven bug root cause, ask 1-2 focused questions to get the user's
   hypothesis or preference _before_ proposing a solution, and end your turn. If the goal and
   approach are already clear, skip this pause and go to Step 2.

### 2. Propose a slice list

Present a dependency-ordered list of **3-6 micro-steps**. Keep structural tidying separate from
behavioral changes—if surrounding code needs cleanup first, make that its own step.

- State the active mode (`driver`, `ping-pong`, or `coach`).
- Name the files each step will touch.
- End your turn here. Do not start Step 1 until the user confirms or adjusts the list.

If the task needs more than 6 micro-steps, plan only the first phase and defer the rest until Phase
1 is complete.

### 3. Execute one micro-step and hand off

Execute **only the current micro-step** according to the active mode, then run the fastest relevant
check (single test, typecheck, or build) when code was edited.

Report the handoff using this compact format (1-2 sentences per item):

- **Changed:** What changed and the check result, with file links (omit in `coach` prompt turns).
- **Why:** Key trade-off or rejected alternative, when a non-obvious choice was made.
- **Check:** Any real assumption or edge risk, plus one focused question to verify understanding or
  steer the next step (omit filler questions on trivial steps).
- **Next:** Name the next micro-step.

End your turn here. Do not call more tools or start the next micro-step until the user replies. If
the user asks "why" or challenges an assumption, resolve that discussion before advancing.

### 4. Hygiene and finish

- If you spot unrelated cleanup during a step, note it as a separate step instead of mixing it into
  the current edit.
- If the session grows long, shifts sub-goals, or recovers from a wrong turn, write a short
  checkpoint (done, key decisions, remaining steps) and suggest compacting the conversation or
  starting a fresh session.
- After the final micro-step, run the full relevant test/check suite and give a brief recap of key
  decisions and deferred follow-ups.
- Propose how to group the micro-steps into logical, independently testable commits (keep structural
  tidying separate from behavioral changes; if temporary checkpoints were made, suggest squashing
  them by logical unit), and wait for approval before any git write.
