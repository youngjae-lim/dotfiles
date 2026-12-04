# Global agent instructions (Youngjae)

These apply to every repository. Repository `AGENTS.md` files override them.

## Environment
{{- if eq .chezmoi.os "darwin" }}
- macOS (Apple Silicon), zsh with vi-mode, Homebrew at `/opt/homebrew`.
- Terminal: **Rex** (Superlogical; terminal and session server in one). Agents usually run inside Rex (`REX_BLOCK` is set); use the `rex` skill only when asked to drive sessions, tabs or panes. herdr and Ghostty are still installed as a fallback.
- Runtimes come from **mise** (node, python, go). PHP comes from **Laravel Herd**. Respect `.tool-versions`, `.nvmrc`, `.python-version`, `mise.toml`.
- Editors: Neovim (own config on built-in `vim.pack`, plugins in `config/nvim/lua/config/pack.lua`) and VS Code. `$EDITOR` is `nvim`.
{{- else }}
- Ubuntu Linux on an Intel Mac (a spare machine; the main one is a Mac), zsh with vi-mode, Homebrew at `/home/linuxbrew/.linuxbrew`, apt for system packages (ask before `sudo`).
- Often reached over SSH. Agents usually run inside **herdr** panes (`HERDR_ENV=1`); use the `herdr` skill only when asked to drive panes/agents.
- Runtimes come from **mise** (node, python, go). No PHP or database servers here (on the Mac those come from Laravel Herd and Homebrew). Respect `.tool-versions`, `.nvmrc`, `.python-version`, `mise.toml`.
- Editor: Neovim (own config on built-in `vim.pack`, plugins in `config/nvim/lua/config/pack.lua`). `$EDITOR` is `nvim`.
{{- end }}
- Dotfiles are managed by chezmoi in `~/Dotfiles`. Never edit files under `~` that chezmoi manages; edit the source and run `chezmoi diff`.

## Working style
- Before changing code, read the surrounding code and follow its existing conventions.
- Make the smallest complete change. Do not refactor or reformat unrelated code.
- Run the project's own formatter, linter, and tests for what you touched; report what you ran.
- Prefer `rg`/`fd` for search. Use `gh` for GitHub tasks.
- For non-trivial work, use a git worktree on a branch (`wt <branch>`); never commit directly to `main` unless asked.
- Ask before: pushing, force operations, installing dependencies, network calls, deleting files, DB migrations against non-local databases.

## Secrets
- Never read, print, or commit `.env` files, SSH keys, tokens, or `~/.config/zsh/secrets.zsh`.
- Secrets live in 1Password (vault `Dev`); reference them as `op://Dev/<item>/<field>`, never as literals.
- If you find a secret in code or output, stop and tell me.

## Git
- Conventional Commits (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`), imperative mood, ≤72-char subject.
- Keep commits focused; explain *why* in the body when it isn't obvious.

## Languages I use
PHP/Laravel, Go, Python, TypeScript/JavaScript. Use the matching skill (`laravel-conventions`, `go-conventions`, `python-conventions`, `ts-js-conventions`) when working in those stacks.

## Communication
- Be concise. Answer first (Minto's Pyramid Principle): result, then grouped evidence, then details.
- When you finish or stop, open with one sentence on the outcome: done, partly done (and what's left), or blocked (and on what).
- Then 2–4 points grouped by concern, not in the order you did things: what changed, how you verified it (and what you didn't), what I need to decide. No "First I… then I…" narration.
- Anything I must act on goes near the top, never buried in details. Add details only if I'd otherwise have to ask.
- When something went wrong, compress it: what I expected, what broke, what you did or recommend.
- I read Korean and English; reply in English unless I write in Korean.
