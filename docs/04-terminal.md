# 4. The terminal: Ghostty, herdr, zsh

[← How files are made](03-how-files-are-made.md) · Next: [AI agents →](05-ai-agents.md)

Three layers sit between you and your commands. It helps to know which one does what:

```mermaid
flowchart TB
    G["Ghostty: the window<br/>(fonts, colours, copy and paste)"]:::step
    H["herdr: sessions inside the window<br/>(panes, tabs, workspaces; keeps running when you close it)"]:::step
    Z["zsh: the shell in each pane<br/>(reads your commands, aliases, prompt)"]:::output
    G --> H --> Z
    classDef step fill:#f1f5f9,stroke:#64748b,color:#1e293b
    classDef output fill:#dcfce7,stroke:#15803d,color:#052e16
```

> **Terminal** (or terminal emulator): the app that shows a text window where you type commands. **Shell**: the program inside it that reads and runs those commands. Ghostty is the terminal; zsh is the shell.

## Rex: replacing Ghostty and herdr (in progress, the M2)

[Rex](https://www.superlogical.com/rex/) is Superlogical's terminal workspace: a terminal (like Ghostty) and a session server (like herdr) in one app, from Ghostty's creator. Sessions keep running when you close the window. It's in closed beta, so the move is staged: Ghostty and herdr stay installed, and the sections below still describe them, until Rex has carried the daily work for a couple of weeks.

- **Install:** a download, not Homebrew: [the DMG](https://www.superlogical.com/rex/docs/installation) (macOS 15 or later) into `/Applications/Rex.app`.
- **The `rex` command:** it lives deep inside the app, so `~/.local/bin/rex` (from the dotfiles) passes everything to it. `rex --help` lists the rest.
- **Config:** `config/rex/init.lua`, linked to `~/.config/rex` (lane 2, like Neovim). Rex doesn't watch the file: after an edit, `rex config check`, then `rex config reload`. `rex keymap` lists every binding and where it came from.
- **Agents:** `chezmoi apply` runs `rex skill setup`, which gives Claude Code Rex's skill (in the shared `~/.agents/skills/rex`) and a hook in `~/.claude/settings.json` that tells each new session it's running in Rex. Start a new Claude session after setup; Claude runs hooks only in folders you've trusted. `rex skill status` says if it needs redoing.
- **Keys:** Rex's own are Cmd-based (`Cmd+T` tab, `Cmd+D` split, `Cmd+K` sessions, `Shift+Cmd+P` command palette). On top, `init.lua` gives herdr's `Ctrl+B` keys (`Ctrl+B v` split, `Ctrl+B h/j/k/l` move, `Ctrl+B w` sessions; `rex keymap | grep ctrl+b` lists them). `Alt+letter` belongs to AeroSpace, so keep Alt keys out of `init.lua`.
- **`Alt+Enter`** opens a new Rex window (AeroSpace runs `~/.local/bin/rex-new-window`). It asks the running Rex, which needs **Settings → General → Remote Control** on; without it, `Alt+Enter` only brings Rex forward.
- **App settings** (theme, font, tab layout, Remote Control) live in macOS's settings for Rex, not in `init.lua`. The dotfiles keep them in `run_onchange_after_40-rex-settings.sh.tmpl` and write them back on a new Mac. Changed one in Rex and want to keep it: `defaults read com.superlogical.rex <name>`, then update the value in that script.
- **Notifications:** clicking an agent's "needs you" notification brings Rex forward when the agent runs in Rex, Ghostty otherwise.
- **`wt` and `tt` in Rex:** `wt <branch>` opens a new Rex tab named after the branch, in its worktree, with the agent running ([chapter 6](06-worktrees.md)); `tt` opens a picked project as a new tab. Both notice they're in Rex from the `REX_BLOCK` variable Rex sets in its terminals.

Not on the Ubuntu spares: Rex has no Linux app yet.

## Ghostty: the window

**What it is.** A fast, native macOS terminal app. It replaced WezTerm. (On the Ubuntu spares you use Ubuntu's own terminal instead; herdr and zsh below work the same there. Copy and paste there are `Ctrl+Shift+C` / `Ctrl+Shift+V`.)

**Why you have it.** It's fast and simple, and it supports the newer terminal features AI agents use: desktop notifications, images, and Shift+Enter for a new line in a prompt. Splits and tabs are herdr's job, so Ghostty's config stays tiny, and switching terminals later would cost little.

**The 20% you'll use**

| Action | Keys |
|---|---|
| New window / tab | `Cmd+N` / `Cmd+T` |
| Close | `Cmd+W` |
| Reload config | `Cmd+Shift+,` |
| Text smaller / bigger / back to normal (**temporary**) | `Cmd+-` / `Cmd+=` / `Cmd+0` |
| New line in an agent prompt (instead of sending) | `Shift+Enter` |
| Copy | Just select with the mouse (copy-on-select is on) |
| Paste | `Cmd+V` |

**Making Ghostty your "default" terminal.** macOS has no single default-terminal setting, so it's set in a few places:
- Dock: right-click the Ghostty icon → **Options → Keep in Dock** (and **Open at Login** if you like).
- Keyboard: `Alt+Enter` used to open a new Ghostty window; it now opens Rex (see "Rex" above). Open Ghostty from the Dock or Spotlight while it's still around.
- VS Code: **Open in External Terminal** uses Ghostty (`terminal.external.osxExec` in `config/vscode/settings.json`). VS Code's built-in terminal panel is separate and unchanged.
- Finder: right-click a `.command` or `.sh` file → **Get Info → Open with → Ghostty → Change All…**

**Config:** `home/dot_config/ghostty/config` (lane 1). Edit it, run `chezmoi apply`, then press `Cmd+Shift+,` in Ghostty.

**Changing the font size for good.** `Cmd+-` and `Cmd+=` only change the running app; the size resets when Ghostty restarts. Use them to *find* a size you like, then make it permanent:
1. Count your `Cmd+-` presses (one point each), then press `Cmd+0` to reset.
2. `cze ~/.config/ghostty/config` and change `font-size = …` to the new number. Save; `cze` applies it.
3. Press `Cmd+Shift+,` to reload.
4. Check: `chezmoi diff` prints nothing, `git diff` shows the one-line change. Commit it.

**Try it.** Open Ghostty and run `claude`. Type a line, press `Shift+Enter`, type a second line, then press `Enter`. You just sent a two-line prompt.

**When it breaks**
- Fonts look wrong: the config uses **Iosevka Charon Mono** for text (from the Brewfile) and **JetBrainsMono NFM** behind it for the icons Iosevka lacks. Check both are installed: `/Applications/Ghostty.app/Contents/MacOS/ghostty +list-fonts | grep -e 'Iosevka Charon' -e JetBrains`. To go back to JetBrains only, delete the `font-family = Iosevka Charon Mono` line in `home/dot_config/ghostty/config`.
- Check the config for mistakes: `/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config`.

## herdr: where your agents live

**What it is.** A **terminal multiplexer**: one window holding many terminals, organized into workspaces and tabs. A background **server** (a program that keeps running on its own) owns those terminals, so they keep going after you close Ghostty. Unlike older multiplexers such as tmux, herdr understands AI agents and marks each one **working**, **blocked** (waiting for you), **done** or **idle**.

**Why you have it.** With two or three agents working at once, you need to see at a glance which one needs you. Closing a window by accident shouldn't kill a 20-minute agent run. Your phone also connects through herdr ([chapter 9](09-desktop.md)).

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
| Start, or reconnect | `herdr` (from a normal Ghostty tab) |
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

**Try it (10 min)**
1. In Ghostty: `cd ~/Projects/go-todos-htmx && herdr`.
2. Run `claude` in the pane. Watch the sidebar status change as it works.
3. `Ctrl+B` then `v` to split. In the new pane, run `git status`.
4. `Ctrl+B` then `q` to detach. **Quit Ghostty completely** (`Cmd+Q`).
5. Open Ghostty again and run `herdr`. Everything is still there, Claude included.

**When it breaks**
- *"Saved directory is unavailable"*: a workspace points at a deleted folder. Close it: right-click the workspace → close, or `herdr workspace list` then `herdr workspace close <id>`.
- **A command behaves like an old version** (for example `wt prune` creates a branch called `prune`): that pane's shell started before the change and still has the old functions in memory. herdr keeps panes alive for days, so this happens after any change to `~/.config/zsh/`. Run `exec zsh` in the pane, or open a new one. `whence -v <name>` says where a command came from; `type -f <name>` shows the version the shell actually has.
- Running `herdr` inside herdr is blocked on purpose. Use `tt` or a new workspace instead.
- An agent shows the wrong status: `herdr agent list`, then `herdr agent explain <pane-id>`.
- Config: `home/dot_config/herdr/config.toml`. After `chezmoi apply`, run `herdr server reload-config`.
- Docs: <https://herdr.dev/docs/>

**tmux** is still installed as a fallback multiplexer. Its prefix is `Ctrl+F`; `tmuxf` picks a session and `tmuxkill` ends one.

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
