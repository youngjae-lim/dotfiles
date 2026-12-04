# 10. A day with this setup

[← Windows, keyboard and phone](09-desktop.md) · Next: [Neovim →](11-neovim.md)

## A typical day

```mermaid
flowchart TD
    M["Morning<br/>Alt+Enter (Rex), then tt to open a project"]:::step --> F1["Feature work<br/>wt feat/export-csv starts Claude"]:::agent
    M --> F2["In parallel<br/>wt fix/flaky-test copilot"]:::agent
    F1 --> R["Review<br/>'review my changes', lazygit"]:::step
    F2 --> R
    R --> C["Save<br/>'commit this', 'open a draft PR'"]:::source
    C --> L["Leave<br/>close Rex; agents keep going,<br/>check in from your phone"]:::step
    L --> P["Later<br/>PR merged, then wt prune"]:::output
    classDef source fill:#dbeafe,stroke:#1d4ed8,color:#0b1b3f
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
    classDef agent fill:#ffedd5,stroke:#c2410c,color:#431407
```

The same day as commands:

```sh
# Morning
# Alt+Enter                   a Rex window (your sessions are where you left them)
tt                            # pick a project → new tab

# Feature work
wt feat/export-csv            # worktree + Claude in a new tab
# > "Add CSV export to /todos. Plan first."   (plan skill; Shift+Tab for plan mode)
# > "Looks good, implement it. Done = go test ./... passes."
# …meanwhile, in another tab…
wt fix/flaky-test copilot     # second agent, second branch

# Review
# > "review my changes"       (code-review skill)
#   Ctrl+B v, then lazygit    look at the diff yourself (in a split)
# > "commit this"             (commit skill; asks before committing)
# > "open a draft PR"         (pr-description skill; asks before pushing)

# Leaving
#   close the window or Cmd+Q  agents keep going in Rex's server
#   phone: Termux (`mac`), then `rex ls` / `rex capture` to check on them

# After the PRs are merged
wt prune                      # remove finished worktrees
```

## Now and then

Not every day, but don't let these slide:

| How often | Where | Do | Why |
|---|---|---|---|
| After the external drive changes, or weekly | the M2, drive plugged in | `drive-backup` | New photos are only safe after a run ([chapter 13](13-drive-backup.md)) |
| Every few months | the M2 | `drive-backup check`, and a small test restore | Proves the backup is readable |
| After merging a PR | the M2 | `git pull` in `~/Dotfiles`, then `chezmoi apply` | The merged change reaches your home folder |
| When you sit down at a spare, or every few weeks | each Ubuntu spare | `chezmoi update` | Keeps it in step with `main` ([chapter 14](14-spare-linux.md#keeping-them-current)) |
| Every week or two | any computer | `updater` | Homebrew, mise, agents, herdr (spares), zsh plugins. Rex updates itself |

## Four-week learning plan

Spend about **20 minutes a day**. Don't move on until the current week's tools feel normal.

**Week 1: terminal + one agent**
- [ ] [Chapter 1](01-big-picture.md): read it once.
- [ ] [Chapter 4](04-terminal.md): Rex's "Try it", especially quitting and coming back; `Shift+Enter` in a Claude prompt.
- [ ] [Chapter 5](05-ai-agents.md): Claude Code only, one small real task per day.
- [ ] Learn: `Esc`, `Esc Esc`, `Shift+Tab`, `/clear`, `@file`.

**Week 2: safety + git flow**
- [ ] [Chapter 5](05-ai-agents.md) again: notice what runs without asking and what asks. Read `agents.yaml`.
- [ ] [Chapter 6](06-worktrees.md): one feature per `wt` branch, and `wt prune` after merging.
- [ ] lazygit for reviewing ([chapter 8](08-languages-and-tools.md)); let the agent write commits with the `commit` skill.
- [ ] Try `copilot` for one task, and `/review` on your own diff.

**Week 3: your environment**
- [ ] [Chapter 2](02-chezmoi-basics.md): do the alias exercise, then change one real thing.
- [ ] [Chapter 3](03-how-files-are-made.md): add one command to `allowCommands`, run `scripts/check.sh`, apply.
- [ ] [Chapter 7](07-secrets.md): add one secret the right way.
- [ ] [Chapter 8](08-languages-and-tools.md): pin a version in one project with mise.
- [ ] [Chapter 9](09-desktop.md): one AeroSpace workspace per app, all week.

**Week 4: parallel + remote**
- [ ] Two agents in parallel on two `wt` branches.
- [ ] [Chapter 9](09-desktop.md): check on a running agent from your phone (Termux over Tailscale).
- [ ] Run `agents-init` in your most-used project and fill in its `AGENTS.md`.
- [ ] Write your **own** skill: copy a folder in `home/dot_agents/skills/`, edit its `SKILL.md`, then `chezmoi apply`.

## When you're stuck

1. **Ask an agent.** Run `claude` in `~/Dotfiles`. It reads this repo's `AGENTS.md` and knows how everything fits together, so "why does X…?" works well. Point it at a chapter: "read @docs/04-terminal.md and help me with Rex".
2. **Health checks:** `chezmoi doctor`, `mise doctor`, `rex server status` (`herdr status` on a spare), `tailscale status`, `op vault list`, `scripts/check.sh`.
3. **Undo:** the repo is in git, so `git log` shows every change and `git checkout -- <file>` undoes an uncommitted one. To back out a whole branch you tried, see [Abandoning a branch](02-chezmoi-basics.md#abandoning-a-branch). A full backup of the old setup is at `~/Backups/dotfiles-2026-11-14.tar.gz`.
4. **Look a word up** in the [glossary](glossary.md).
5. **Official docs:** [Rex](https://www.superlogical.com/rex/docs) · [herdr](https://herdr.dev/docs/) · [chezmoi](https://chezmoi.io/user-guide/command-overview/) · [mise](https://mise.jdx.dev/getting-started.html) · [AeroSpace](https://nikitabobko.github.io/AeroSpace/guide) · [Ghostty](https://ghostty.org/docs) · [Claude Code](https://code.claude.com/docs/) · [Copilot CLI](https://docs.github.com/copilot/how-tos/use-copilot-agents/use-copilot-cli) · [Antigravity CLI](https://antigravity.google) (Gemini CLI's replacement) · [Ovis](https://github.com/devswha/ovis/blob/main/docs/guide.md)
