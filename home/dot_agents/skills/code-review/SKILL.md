---
name: code-review
description: Review a diff, branch, or PR for real bugs, security issues, and design problems. Use when asked to review code, a PR, a branch, or "check my changes".
---

# Code review

Scope: `git diff` (unstaged), `git diff --staged`, `git diff main...HEAD` (branch), or `gh pr diff <n>` (PR). Ask if unclear.

Look for issues that matter, in this order of severity:
1. **Bugs** — logic errors, off-by-one, nil/null handling, error paths ignored, race conditions, wrong API use.
2. **Security** — injection (SQL, shell, template), authz/authn gaps, secrets in code, unsafe deserialization, mass assignment (Laravel `$fillable`/`$guarded`), SSRF, path traversal.
3. **Data** — migrations that lose data or lock tables, N+1 queries, missing transactions/indexes.
4. **Tests** — changed behavior without tests; tests that don't assert anything meaningful.
5. **Design** — only when it will cause real maintenance pain.

Report verdict first (Minto's Pyramid Principle):
1. **Verdict** in one line: **Approve**, **Approve once** <the specific fix>, or **Request changes** with the one reason that drives it. Request changes needs at least one blocking finding.
2. **Blocking** (must fix before merge), then **Should fix** (real, but can wait). Every finding goes in exactly one group.
3. Each finding, in this order:
   - **Claim:** what's wrong and what it causes, in one sentence ("Two workers can claim the same row, so a webhook is delivered twice").
   - **Evidence:** `file:line` and the input or scenario that triggers it.
   - **Fix:** a concrete change, or the question that must be answered.

Rules:
- Read surrounding code before flagging; confirm the issue is real (run the test or reproduce if cheap).
- Group by issue, not by file: the same mistake in five places is one finding with five locations.
- Lead with the consequence, not the observation: "Page load passes 5s above 2,000 items because this loop is O(n²)", not "This loop is O(n²)".
- Skip style nits the formatter/linter would catch.
- If everything looks good, say so briefly. Don't invent findings.
