---
name: plan
description: Write an implementation plan or design proposal before coding, recommendation first. Use when asked to plan, propose an approach, write a design doc, or "plan first, don't code yet".
---

# Plan

Answer first (Minto's Pyramid Principle): the recommendation, then why, then the steps, then the risks. Alternatives go last; I only need them if I doubt the recommendation.

1. Investigate before proposing: read the relevant code, tests and recent commits; reproduce the bug if cheap. Don't plan against code you haven't read.
2. Write the plan in this order:

   ```markdown
   **Recommendation:** <1–2 sentences: what to do, the main benefit, rough size (hours or days, files touched)>

   <2–3 sentences: what's wrong or missing today, with evidence: numbers, errors, issue links>

   ## Why this approach
   - <2–4 independent reasons, each a claim followed by its evidence>

   ## Steps
   1. <a checkable outcome, not an activity>

   ## Risks and decisions
   - <risk → mitigation>
   - **Decide:** <a question for me, with your recommended answer>

   ## Alternatives
   - <option: why not, one line>
   ```

3. If the plan hinges on a decision only I can make, lead with that decision and your recommended answer instead of the recommendation.
4. Scale it to the task: for something small and clear, one line of approach plus the steps is enough.
5. Wait for approval before implementing. Mark irreversible steps (data migrations, deletions, public API changes) and ask again right before running them.

Rules:
- Steps are outcomes you can check: "`read_rows()` uses `csv`; `pytest tests/import` passes", not "work on the parser". Make each one testable on its own where possible.
- Steps don't overlap, and together they reach "done". Say what "done" means (the command that must pass).
- Prefer independent reasons over a long chain of "A, so B, so C": one weak link then doesn't sink the case.
- Every reason has evidence. "Cleaner" isn't a reason until you say what it saves.
