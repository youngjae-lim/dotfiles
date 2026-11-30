---
name: pr-description
description: Draft a pull request title and description from the current branch, and optionally open it with gh. Use when asked to open/create a PR or write a PR description.
---

# PR description

1. Gather context: `git log --oneline main..HEAD`, `git diff --stat main...HEAD`, and the full diff for anything non-obvious. Use the repo's default branch if not `main` (`gh repo view --json defaultBranchRef`).
2. Title: Conventional Commits style (`feat: ...`), ≤72 chars, stating the outcome: `feat(webhooks): retry failed deliveries with backoff`, not `feat: update webhook.ts`. If it needs "and", suggest splitting the PR.
3. Body, answer first (Minto's Pyramid Principle): the opening paragraph lets a reviewer decide whether to approve and how closely to look; the sections below only support it. Use the repo's `.github/pull_request_template.md` if present (still put the opening paragraph first), else:

   ```markdown
   <2–3 sentences: the problem, with evidence (numbers, errors, issue links), and what this PR does about it. Closes #123>

   ## Changes
   - <grouped by concern (behaviour, data, config, API), not by file; one idea per bullet>

   ## Testing
   - <commands run and results; manual steps; what was *not* tested>

   ## Risk and rollout
   <migrations, flags, breaking changes, how to roll back; omit if none>

   ## Review guide
   <where to start reading, what can be skimmed; omit for small PRs>
   ```

   Each fact goes in one section only. Anything risky must be visible in the opening paragraph or under Risk, never only in the diff.
4. Ask before pushing. Then: `gh pr create --draft --title "..." --body-file <tmp>` (draft unless told otherwise).
