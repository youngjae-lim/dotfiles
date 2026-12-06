# 4. The terminal: Rex, zsh (and herdr on the spares)

[← How files are made](03-how-files-are-made.md) · Next: [AI agents →](05-ai-agents.md)

Two layers sit between you and your commands on the M2. It helps to know which one does what:

```mermaid
flowchart TB
    R["Rex: the window and the sessions in it<br/>(tabs, panes, fonts, copy and paste;<br/>keeps running when you close it)"]:::step
    Z["zsh: the shell in each pane<br/>(reads your commands, aliases, prompt)"]:::output
    R --> Z
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
```

> **Terminal** (or terminal emulator): the app that shows a text window where you type commands. **Shell**: the program inside it that reads and runs those commands. Rex is the terminal; zsh is the shell. **Multiplexer**: a terminal that holds many terminals (tabs, panes) and keeps them running after you close the window; Rex is that too.

On the Ubuntu spares it's three layers, as it was on the M2 before Rex: Ubuntu's terminal, then herdr for the sessions, then zsh ([below](#herdr-on-the-ubuntu-spares)).

## Rex: the window and your sessions (the M2)

**What it is.** [Rex](https://www.superlogical.com/rex/) is Superlogical's terminal workspace, from Ghostty's creator: a terminal and a session server in one app. The **server** (a program that keeps running on its own) owns your terminals, so they keep going after you close the window or even quit Rex. It replaced Ghostty (the window) and herdr (the sessions) on the M2 in December 2026. It's in closed beta.

**Why you have it.** With two or three agents working at once, you need to see at a glance which one needs you, and closing a window by accident shouldn't kill a 20-minute agent run. Rex does both in one app, and after a restart it resumes Claude and Copilot sessions where they left off (`claude --resume`).

**Words you need.** Rex's app and its `rex` command use slightly different names for the same things:

| In the app | In `rex` commands | Meaning |
|---|---|---|
| Session | session | A set of tabs, one per project or job; `Cmd+K` switches |
| Tab (the list on the left) | window | A layout of panes |
| Pane | block | One real terminal |
| Prefix | | `Ctrl+B`: press it, **let go**, then the action key (herdr's keys, kept on purpose) |

**The 20% you'll use**

| Action | Keys / command |
|---|---|
| New window | `Alt+Enter` from anywhere (AeroSpace), or `Shift+Cmd+N` in Rex |
| New tab | `Cmd+T` or `Ctrl+B c` |
| Next / previous tab | `Caps+Tab` / `Caps+Shift+Tab` (as in Chrome), or `Ctrl+B n` / `Ctrl+B p` |
| Tab 1–9 / the tab you were just on | `Ctrl+B 1`–`9` / `Ctrl+B Tab`, or click it in the list |
| Split right / down | `Cmd+D` or `Ctrl+B v` / `Shift+Cmd+D` or `Ctrl+B -` |
| Move between panes | `Ctrl+B h` `j` `k` `l`, or click |
| Zoom a pane (toggle) / close it | `Ctrl+B z` / `Ctrl+B x` (`Cmd+W` closes a pane, then the tab, then the window) |
| Resize panes | `Ctrl+B r`, then `h` `j` `k` `l`; `Esc` or `Enter` to finish |
| Switch session | `Cmd+K` or `Ctrl+B w` |
| Find any action or key | `Shift+Cmd+P` (command palette), or `Ctrl+B ?` |
| A real `Ctrl+B` for the program (Neovim, Claude Code) | `Ctrl+B Ctrl+B` |
| Text smaller / bigger / normal (**temporary**) | `Cmd+-` / `Cmd+=` / `Cmd+0` |
| New line in an agent prompt (instead of sending) | `Shift+Enter` |
| A worktree tab with an agent | `Ctrl+B Shift+G` (pick or type a branch, then the agent), or `wt <branch>` ([chapter 6](06-worktrees.md)) |
| A tab for a GitHub issue, with an agent on it | `Ctrl+B Shift+I` (pick the issue, then the agent; [chapter 6](06-worktrees.md)) |
| A project tab | `tt` |
| Leave, keeping everything running | Close the window, or quit Rex (`Cmd+Q`) |

`rex keymap` lists every binding with the line it came from; `rex ls` lists your sessions from any terminal.

**Try it (10 min)**
1. `Alt+Enter`, then `cd ~/Projects/go-todos-htmx` and run `claude`.
2. `Ctrl+B v` to split. In the new pane, run `git status`.
3. Quit Rex completely (`Cmd+Q`), then `Alt+Enter` again. Both panes are still there, Claude included.

**Config** comes in two parts, because Rex keeps some settings itself:
- **Keys and actions:** `config/rex/init.lua` (plus `worktrees.lua` and `issues.lua`, the worktree and issue palettes), linked to `~/.config/rex` (lane 2, like Neovim, [chapter 2](02-chezmoi-basics.md)). Rex doesn't watch the file: after an edit, `rex config check`, then `rex config reload`. `Alt+letter` belongs to AeroSpace, so keep Alt keys out of it.
- **App settings** (theme, font, tab layout, Remote Control): Rex's Settings window (or search the command palette). Rex saves them in macOS's settings for `com.superlogical.rex`, not in `init.lua`, so the dotfiles keep a copy in `run_onchange_after_40-rex-settings.sh.tmpl` and write it back on a new Mac. Today: themes phosphor-archive (dark) and merino-light, Iosevka Charon Mono 12, vertical tabs, sidebar on the left. **Changed one and want to keep it?** `defaults read com.superlogical.rex <name>`, then update the value in that script.

**Setup the dotfiles do for you**
- **Install:** a download, not Homebrew: [the DMG](https://www.superlogical.com/rex/docs/installation) (macOS 15 or later) into `/Applications/Rex.app`. Everything below waits for it.
- **The `rex` command:** it lives deep inside the app, so `~/.local/bin/rex` passes everything to it.
- **`Alt+Enter`:** AeroSpace runs `~/.local/bin/rex-new-window`, which asks the running Rex for a window. That needs **Settings → General → Remote Control** on (the settings script turns it on).
- **Agents:** `chezmoi apply` runs `rex skill setup`: Claude Code gets Rex's skill (in the shared `~/.agents/skills/rex`) and a hook that tells each new session it's in Rex. `rex skill status` says if it needs redoing.
- **Notifications:** clicking an agent's "needs you" notification brings Rex forward.
- **`wt` and `tt`** notice they're in Rex from the `REX_BLOCK` variable Rex sets in its terminals.
- **Your folder:** zsh tells the terminal which folder you're in at every `cd` (a standard signal called OSC 7, in `prompt.zsh`). Rex uses it to open splits in the same folder and for the worktree and issue palettes.

**When it breaks**
- **Rex stops responding** (spinning cursor): Force Quit it (`Option+Cmd+Esc`) and reopen. Your sessions live in the server, so they survive. `rex server status` checks the server, `rex server logs | tail -40` shows what it was doing. Note the last keys you pressed: it's a beta.
- **`Alt+Enter` only brings Rex forward:** Remote Control is off (Settings → General).
- **A key does nothing or the wrong thing:** `rex config check`, then `rex keymap | grep <key>` shows what's bound and where.
- **A command behaves like an old version** (for example `wt prune` creates a branch called `prune`): that pane's shell started before the change and still has the old functions in memory. Rex keeps panes alive for days, so this happens after any change to `~/.config/zsh/`. Run `exec zsh` in the pane, or open a new one. `whence -v <name>` says where a command came from.
- Docs: <https://www.superlogical.com/rex/docs>

## herdr: on the Ubuntu spares

Rex has no Linux app, so the spares keep herdr. It's also still installed on the M2 until mid-December, as a fallback and because your phone's Ovis app connects through it ([chapter 9](09-desktop.md)).

**What it is.** A **terminal multiplexer**: one window holding many terminals, organized into workspaces and tabs. A background **server** (a program that keeps running on its own) owns those terminals, so they keep going after you close the terminal window. Unlike older multiplexers such as tmux, herdr understands AI agents and marks each one **working**, **blocked** (waiting for you), **done** or **idle**.

### Words you need

```mermaid
flowchart TB
    S["Session: the background server<br/>(usually one)"]:::step --> W1["Workspace: one per project<br/>(the sidebar list)"]:::source
    S --> W2["Workspace: another project"]:::source
    W1 --> T1["Tab: a layout<br/>(e.g. agents, logs)"]:::step
    T1 --> P1["Pane: one real terminal<br/>running claude"]:::agent
    T1 --> P2["Pane: one real terminal<br/>running zsh"]:::output
    classDef source fill:#dbeafe,stroke:#1d4ed8,color:#0b1b3f
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
    classDef agent fill:#ffedd5,stroke:#c2410c,color:#431407
```

| Word | Meaning |
|---|---|
| **Session** | The background server. You usually have one. Running `herdr` connects you to it. |
| **Workspace** | One per project (the list in the sidebar). |
| **Tab** | A layout inside a workspace (e.g. "agents", "server logs"). |
| **Pane** | One real terminal. |
| **Prefix** | `Ctrl+B`. Press it, **let go**, then press the action key. |
| **Detach** | Leave herdr without stopping anything. Everything keeps running in the background. |

### The 20% you'll use

| Action | Keys / command |
|---|---|
| Start, or reconnect | `herdr` (from a plain terminal) |
| **Detach** (everything keeps running) | `Ctrl+B` then `q` |
| Show every key binding | `Ctrl+B` then `?` |
| Split right / split down | `Ctrl+B` then `v` / `Ctrl+B` then `-` |
| Move between panes | `Ctrl+B` then `h` `j` `k` `l`, or **click** |
| Zoom a pane full-size (toggle) | `Ctrl+B` then `z` |
| Close pane | `Ctrl+B` then `x` |
| New tab / next / previous | `Ctrl+B` then `c` / `n` / `p` |
| New workspace | `Ctrl+B` then `Shift+N`, or click **new** in the sidebar |
| Switch workspace | `Ctrl+B` then `w`: the sidebar becomes a list; arrows (or `j`/`k`) to move, `Enter` to switch, `Esc` to cancel. Or click it |
| New git worktree workspace | `Ctrl+B` then `Shift+G` (or `wt`, [chapter 6](06-worktrees.md)) |
| Lazygit popup | `Ctrl+B` then `Alt+G` |
| Open a project as a workspace | `tt` (your project picker) |
| Stop everything for real | `herdr server stop` |

The mouse works for everything: click panes, drag borders, right-click for menus. You don't need the keys on day one.

**Try it (10 min, on a spare)**
1. In the terminal: `cd ~/Projects/go-todos-htmx && herdr`.
2. Run `claude` in the pane. Watch the sidebar status change as it works.
3. `Ctrl+B` then `v` to split. In the new pane, run `git status`.
4. `Ctrl+B` then `q` to detach. **Close the terminal window.**
5. Open a terminal again and run `herdr`. Everything is still there, Claude included.

**When it breaks**
- *"Saved directory is unavailable"*: a workspace points at a deleted folder. Close it: right-click the workspace → close, or `herdr workspace list` then `herdr workspace close <id>`.
- **A command behaves like an old version** (for example `wt prune` creates a branch called `prune`): that pane's shell started before the change and still has the old functions in memory. herdr keeps panes alive for days, so this happens after any change to `~/.config/zsh/`. Run `exec zsh` in the pane, or open a new one. `whence -v <name>` says where a command came from; `type -f <name>` shows the version the shell actually has.
- Running `herdr` inside herdr is blocked on purpose. Use `tt` or a new workspace instead.
- An agent shows the wrong status: `herdr agent list`, then `herdr agent explain <pane-id>`.
- Config: `home/dot_config/herdr/config.toml`. After `chezmoi apply`, run `herdr server reload-config`.
- Docs: <https://herdr.dev/docs/>

## Ghostty and tmux: the M2's fallback until mid-December

Ghostty (the M2's terminal before Rex) and tmux stay installed until Rex has carried the daily work for a couple of weeks; then they leave the dotfiles. Until then:
- **Ghostty:** open it from the Dock or Spotlight. Config: `home/dot_config/ghostty/config` (Iosevka Charon Mono 12, JetBrainsMono NFM behind it for icons, Catppuccin Mocha); after `chezmoi apply`, `Cmd+Shift+,` reloads it. `/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config` checks it.
- **tmux:** prefix `Ctrl+F`; `tmuxf` picks a session and `tmuxkill` ends one.

## zsh: your shell

**What it is.** zsh is the shell: it reads what you type, runs commands, and shows the prompt. Its settings are split into small files so each one is easy to find.

**Which file runs when.** zsh reads several files when it starts. Which ones depends on the kind of shell:

```mermaid
flowchart TD
    START["zsh starts"]:::step --> ENV["~/.zshenv<br/>every shell, even ones agents start:<br/>PATH and environment only"]:::source
    ENV --> LOGIN{"Login shell?<br/>(a new terminal window)"}:::step
    LOGIN -->|yes| PROF["~/.zprofile<br/>Homebrew setup"]:::source
    LOGIN -->|no| INT
    PROF --> INT{"Interactive?<br/>(a person typing)"}:::step
    INT -->|yes| RC["~/.zshrc<br/>loads the modules below"]:::source
    INT -->|"no (scripts, agents)"| DONE["Done: fast and quiet"]:::output
    RC --> MODS["~/.config/zsh/*.zsh<br/>options, plugins, prompt,<br/>aliases, functions, agents"]:::output
    classDef source fill:#dbeafe,stroke:#1d4ed8,color:#0b1b3f
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
```

> **PATH**: the list of folders the shell searches when you type a command name. If `node` runs the wrong version, PATH is usually why. **Environment variable**: a named value every program can read, like `EDITOR=nvim`.

**Where to edit** (all lane 1, in `home/dot_config/zsh/`):

| File | Holds |
|---|---|
| `env.zsh` | PATH and environment variables |
| `options.zsh` | History, vi mode, key bindings |
| `plugins.zsh` | The plugin list (autosuggestions, syntax highlighting…) |
| `prompt.zsh` | What your prompt looks like |
| `aliases.zsh` | Short names for commands |
| `functions.zsh` | Small helpers: `cdf`, `fav`, `tt`, `updater`… |
| `agents.zsh.tmpl` | AI agent helpers: `wt`, `??`, the `copilot` wrapper ([chapter 5](05-ai-agents.md)) |
| `local.zsh` | Your untracked, machine-only extras (create it if you want; not in git) |

**Vi mode.** Your shell uses Vim keys. `[I]` in the prompt means insert mode, `[N]` normal mode. Press `Esc` then `v` to edit a long command (or an agent prompt) in Neovim.

**Arrows, Tab and Ctrl+R**: suggestions appear as you type (zsh-autocomplete below the line, zsh-autosuggestions in grey after the cursor).

| Key | Does |
|---|---|
| `↑` / `↓` | Step through past commands **containing what you've typed**, in place, with the match highlighted (type `git`, then `↑`). On an empty line: plain previous / next command. In a multi-line command they move the cursor |
| `→` | Accept the grey suggestion |
| `Tab` / `Shift+Tab` | Insert the top completion / expand the current word |
| `Alt+↑` | The **history menu**: a list of matching past commands to pick from |
| `Alt+↓` | The **completion menu**: files, commands or options for the current word |
| `Ctrl+R` | **Fuzzy search** of the whole history (fzf): type fragments in any order (`deploy prod`), `Enter` puts the command on the line |
| In a menu | Arrows move, `Enter` takes the item, `Ctrl+S` / `Ctrl+R` search the list, `Ctrl+C` leaves without changing anything |

In normal mode (`[N]`), `k` and `j` do what `↑` and `↓` do. Where these are set: the end of `plugins.zsh`.

**Plugins download themselves.** `plugins.zsh` downloads any plugin it doesn't find (into `$SHELL_PLUGIN_DIR`) the first time a shell starts on a new machine, and loads it straight away; `shell_upgrade` updates them all. If the history menu (`Alt+↑`) ever prints `command not found: _autocomplete__history_lines`: on the Ubuntu spares that came from Ubuntu's own zsh settings starting the completion system before the plugin could, fixed by `skip_global_compinit=1` in `~/.zshenv` (the dotfiles set it; open a new terminal after `chezmoi update`). If it still happens, clear the completion cache: `rm -f ~/.zcompdump* ~/.cache/zsh/compdump*`, then `exec zsh`.

Next: [AI agents →](05-ai-agents.md)
