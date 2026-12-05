# 6. Git worktrees and `wt`

[← AI agents](05-ai-agents.md) · Next: [Secrets →](07-secrets.md)

## First, two git words

> **Branch**: a separate line of work in a repo. You make a branch, change things on it, and later **merge** it back into `main` (usually through a **pull request**, or **PR**: a request on GitHub to merge, where changes are reviewed first).
>
> **Checkout**: the files you see in the project folder. Normally a repo has **one** checkout, so you can only have one branch "open" at a time.

## What a worktree is

A **worktree** is a **second checkout** of the same repo, in another folder, on another branch. Both folders share one history, but their files are separate.

```mermaid
flowchart TB
    REPO["One repo, one shared history"]:::step
    REPO --> M["~/Projects/todos<br/>branch: main"]:::output
    REPO --> W1["~/Projects/todos--feat-export<br/>branch: feat/export<br/>Claude works here"]:::agent
    REPO --> W2["~/Projects/todos--fix-login<br/>branch: fix/login<br/>Copilot works here"]:::agent
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
    classDef agent fill:#ffedd5,stroke:#c2410c,color:#431407
```

**Why you have it.** Two agents editing the same folder trample each other's files. With one agent per worktree, each works in peace, and each branch becomes its own pull request that's easy to review.

## Your helper: `wt`

`wt` creates a worktree and starts an agent in it, in one step:

```
wt <branch> [claude|copilot|gemini|none] [base]
```

- **In Rex** (the M2, [chapter 4](04-terminal.md)): creates `../<repo>--<branch>` next to the repo and opens it as a **new tab** named after the branch, with the agent running (Claude by default). When the agent exits, the tab stays as a shell there. `wt <branch> none` opens just the shell.
- **In herdr** (the Ubuntu spares): creates the worktree under `~/.herdr/worktrees/`, opens it as a **new workspace**, and starts the agent.
- **Anywhere else:** creates `../<repo>--<branch>`, moves you there, and starts the agent in the current shell.
- If the branch already has a worktree, `wt` uses that one instead of making another.

**In Rex, without typing a command: the worktree palette.** Press `Ctrl+B` then `Shift+G` (herdr's worktree key), or pick **Git: Worktrees…** in the command palette (`Shift+Cmd+P`), in a pane inside the repo:

1. A list of the repo's worktrees appears: each branch, with its folder; the main checkout comes first. Pick one, or **type a branch name that isn't listed** to create it, as a new worktree next to the repo (`../<repo>--<branch>`) branched from the commit you're on, like `wt`.
2. Then pick what to start: **Claude**, **Copilot**, **Just a shell**, or, for a worktree that already existed, **Claude, continuing its last conversation**.
3. It opens as a new tab named after the branch. The agent runs in a normal shell, so when it exits you're at a prompt in the worktree.

It lives in `config/rex/worktrees.lua`. If it says Rex doesn't know the pane's folder, run `exec zsh` in that pane (older shells don't report their folder yet) and try again.

**Starting from a GitHub issue: the issue palette.** Press `Ctrl+B` then `Shift+I`, or pick **GitHub: Issues…** in the command palette, in a pane inside the repo. It takes you from an issue to an agent working on it in two picks:

1. A list of the repo's open issues appears: number, title, labels and who's assigned. An issue that already has a branch or worktree says so. To reach one that isn't listed (closed, or older than the newest 100), type its number.
2. Then pick what to start: **Claude, on issue #42** or **Copilot, on issue #42** (the agent starts already told to read the issue with `gh issue view 42 --comments` and work on it), or **Just a shell**. When the issue's worktree already existed, **Claude, continuing its last conversation** comes first.
3. It opens as a new tab named after the branch.

The worktree it uses:
- **A new issue** gets a branch named `issue-<number>-<title words>`, such as `issue-42-fix-login-on-safari`, in a worktree next to the repo. The branch starts from the **default branch as it is on GitHub right now**: the palette fetches it first, whichever branch your pane is on.
- **An issue with a branch already** (any branch named `issue-42` or `issue-42-…`) reuses it, and its worktree if it has one.
- Push it as usual with `git push`: the dotfiles' git settings create the branch on GitHub the first time. When the PR mentions `Fixes #42`, merging it closes the issue, and `wt prune` cleans up the worktree and its tab.

It uses the GitHub CLI, `gh`, which must be signed in: `gh auth status` checks that. It lives in `config/rex/issues.lua`.

## The life of a worktree

```mermaid
flowchart LR
    A["wt feat/x<br/>create + start agent"]:::source --> B["Agent works,<br/>you review"]:::agent
    B --> C["Commit, push,<br/>open a PR"]:::step
    C --> D["PR merged<br/>on GitHub"]:::output
    D --> E["wt prune<br/>clean up"]:::source
    classDef source fill:#dbeafe,stroke:#1d4ed8,color:#0b1b3f
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
    classDef agent fill:#ffedd5,stroke:#c2410c,color:#431407
```

## The 20% you'll use

```sh
wt feat/delete-todo            # new branch + worktree + Claude
wt fix/login-bug copilot       # same, with Copilot
wt ls                          # see all worktrees and their folders
wt rm fix/login-bug            # remove one (refuses if it has unsaved work; add --force)
wt prune                       # remove every clean worktree whose branch is merged
```

**What `wt prune` removes.** It lists what it plans to do and asks before removing anything. A worktree is removed only if:
- it has no uncommitted changes, **and**
- you made at least one commit on its branch (a brand-new branch is never treated as "merged"), **and**
- the branch is merged: it's contained in `main`, or `gh` says its pull request was merged. That second check catches **squash merges**, where GitHub combines your commits into one new commit.

In Rex, `wt rm` and `wt prune` also close the worktree's tab (the one named after its branch). In herdr, close the leftover workspace yourself.

## Worked example: add a feature with an agent, end to end

This is the loop you'll repeat for every change an agent makes, shown with a real one from November 2026: letting **Copilot** run `mix test` and `mix format` without asking. It takes about 15 minutes, most of it the agent working while you do something else. It's written for Rex on the M2; on a spare, herdr's workspaces play the part of Rex's tabs ([chapter 4](04-terminal.md#herdr-on-the-ubuntu-spares)).

```mermaid
flowchart TD
    A["1. Rex, in ~/Dotfiles on main<br/>git pull"]:::source --> B["2. wt feat/name<br/>new tab + Claude"]:::source
    B --> C["3. give the task<br/>watch the tab list"]:::agent
    C --> D["4. review in the worktree<br/>log, diff, check.sh"]:::step
    D -->|"something's off"| C
    D --> E["5. push + PR<br/>merge on GitHub"]:::step
    E --> F["6. back in ~/Dotfiles<br/>git pull, chezmoi apply"]:::output
    F --> G["7. wt prune<br/>(closes its tab)"]:::source
    classDef source fill:#dbeafe,stroke:#1d4ed8,color:#0b1b3f
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
    classDef agent fill:#ffedd5,stroke:#c2410c,color:#431407
```

**Rex in one breath** (more in [chapter 4](04-terminal.md#rex-the-window-and-your-sessions-the-m2)): the **tab list** on the left holds one tab per project or worktree, each with one or more **panes** (terminals). The `Ctrl+B` keys work as in herdr: hold Caps Lock (Ctrl), tap `B`, **let go**, then the action key. The mouse works for everything too.

| You want to | Keys |
|---|---|
| Switch tab | `Caps+Tab` / `Caps+Shift+Tab`, click it in the list, or `Ctrl+B` `n` / `p` / `1`–`9` |
| Open a shell next to the agent | `Ctrl+B` `v` (splits right, in the same folder) |
| Move between panes | `Ctrl+B` `h`/`j`/`k`/`l`, or click |
| Close a pane, then its tab | `Ctrl+B` `x` (or `Cmd+W`) |
| Leave, keeping everything running | close the window, or quit Rex (`Cmd+Q`) |

### 1. Start in Rex, in `~/Dotfiles`, on a fresh `main`

In a Rex window (`Alt+Enter` for a new one):

```sh
cd ~/Dotfiles && git switch main && git pull
exec zsh                                # only if this pane is old: loads the current wt
```

**Check:** the prompt shows `~/Dotfiles main`. Starting from an up-to-date `main` matters: a branch from an old `main` would undo newer changes when applied ([chapter 2](02-chezmoi-basics.md#the-routine-start-to-finish)).

### 2. Create the agent's worktree

```sh
wt feat/copilot-mix                     # Claude; or: wt feat/x copilot / none (gemini can't sign in, chapter 5)
```

**Expect:** a new tab named after the branch, Rex switched to it, and Claude starting in `~/Dotfiles--feat-copilot-mix`, next to `~/Dotfiles`. Your `~/Dotfiles` stays on `main`, untouched.

### 3. Give the task, then let it work

Be specific about **what**, **where**, **how to check** and **where to stop**:

> Add `shell(mix test)` and `shell(mix format)` to `agents.copilot.allowTools` in `home/.chezmoidata/agents.yaml`, next to the other test runners. Run `scripts/check.sh`. Commit with a conventional commit message. Don't push.

Watch the tab list: it shows which agent is working and which is waiting for you (for example to approve a `git commit`), and a notification pops up when one needs you. You can switch to another tab, or close the window, and come back; the agent keeps going. When it asks to run something, read it first: that's your `agents.yaml` rules at work ([chapter 5](05-ai-agents.md)).

### 4. Review its work yourself

When it says it's done, press `Ctrl+B` `v` in the agent's tab to open a shell beside it. `pwd` should show the worktree folder. Then:

```sh
git log --oneline main..HEAD            # expect: one commit, feat(agents): …
git diff main                           # expect: exactly the 2 lines you asked for
scripts/check.sh                        # expect: all checks pass
chezmoi --source "$PWD" diff ~/.config/zsh/agents.zsh   # expect: 2 new --allow-tool lines
```

The last line previews what the change will do to the M2, using the worktree as the repo just this once. Name a file as shown: without one, chezmoi also shows your linked configs (Neovim, Karabiner, VS Code) "moving" into the worktree, which is noise. **Never run `apply` with `--source`**, or those links would point into a folder that step 7 deletes.

If something's off (an extra change, a failing check), tell the agent in its pane and review again.

### 5. Push and merge

Still in the worktree shell:

```sh
git push -u origin feat/copilot-mix
gh pr create --fill
```

Merge it on GitHub (the green button). GitHub deletes its copy of the branch by itself.

### 6. Bring it home: pull and apply from `~/Dotfiles`

Switch to your **Dotfiles** tab (click it, or `Ctrl+B` `p`). **Check** the prompt says `~/Dotfiles main`, then:

```sh
git pull                                # the merged change arrives in ~/Dotfiles
chezmoi apply                           # and reaches the M2's home folder
```

**Check it landed:** `grep -c "shell(mix test)" ~/.config/zsh/agents.zsh` prints `1`. Shells that were already open still have the old `copilot` wrapper; open a new tab, or `exec zsh`, before using it.

### 7. Clean up

```sh
wt prune                                # lists "remove feat/copilot-mix (PR merged)", asks, then removes it
```

Its tab closes by itself; `wt prune` closes the tabs of the worktrees it removes. **Check:** `wt ls` shows only `~/Dotfiles`, `git branch` shows only `main`.

### What went wrong the first time, so it won't next time

- **`wt prune` made a workspace called `prune`** (in herdr, before Rex). That pane's shell had started days earlier, with an older `wt` that didn't know `prune`. Fix: `exec zsh` in old panes (step 1). Clean-up: quit Claude in it, close the tab or workspace, `wt rm prune --force`.
- **The full `chezmoi --source` diff looked alarming.** Those were the linked configs, not the agent's change (step 4).
- **In herdr, `Ctrl+B` `w` showed no pop-up.** It turns the sidebar into the list instead. (In Rex, `Ctrl+B` `w` opens the session picker.)

## Try it (5 min, without an agent)

In a Rex pane inside a repo, run `wt try/worktree none` (`none` means "don't start an agent"). A new tab appears, named `try/worktree`. Run `git branch --show-current` there. To clean up: close that tab, then `wt rm try/worktree` from the repo.

## When it breaks

- *"is already checked out"*: a branch can be open in only one worktree at a time. `wt ls` shows where.
- *"contains modified or untracked files"*: the worktree has unsaved work. Commit it, or use `wt rm <branch> --force` to throw it away.
- `wt rm` says the branch was kept: it isn't merged yet. Delete it with `git branch -D <branch>` if you're sure.

Next: [Secrets →](07-secrets.md)
