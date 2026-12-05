-- Worktree palette (docs chapter 6): Ctrl+B Shift+G, or "Git: Worktrees…" in
-- the command palette. Lists the git worktrees of the repo the focused pane
-- is in; type a name that isn't listed to create that branch and worktree.
-- Then pick what to start, and it opens as a new tab named after the branch.
-- Same layout as `wt`: new worktrees go next to the repo, ../<repo>--<branch>,
-- branched from the commit the focused pane is on (HEAD).

local TERMINAL = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"
local HOME = os.getenv("HOME") or ""
local REX = "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"

-- The helpers are shared: issues.lua (the issue palette) uses them too.
local M = {}

-- Run git in dir. Returns its trimmed output, or nil and the error text.
local function git(dir, args)
  local argv = { "git" }
  for _, a in ipairs(args) do
    argv[#argv + 1] = a
  end
  local r, err = rex.exec(argv, { cwd = dir, timeout = 30 })
  if not r then
    return nil, err
  end
  if not r.ok then
    return nil, (r.stderr or ""):gsub("%s+$", "")
  end
  return (r.stdout or ""):gsub("%s+$", "")
end

-- The folder the focused pane is in. Rex reports it as the shell last told
-- it (often a file:// URL), and may hand it back as a string or a table.
local function focused_dir()
  local ok, r = pcall(rex.block.call, TERMINAL, "pwd", {})
  if not ok or r == nil then
    return nil
  end
  local p = r
  if type(r) == "table" then
    p = r.pwd or r.cwd or r.path or r.directory or r.dir
    if p == nil then -- an unexpected field name: take the first path-like value
      for _, v in pairs(r) do
        if type(v) == "string" and (v:sub(1, 1) == "/" or v:sub(1, 7) == "file://") then
          p = v
          break
        end
      end
    end
  end
  if type(p) ~= "string" or p == "" then
    return nil
  end
  p = p:gsub("^file://[^/]*", "")
  p = p:gsub("%%(%x%x)", function(h)
    return string.char(tonumber(h, 16))
  end)
  return p
end

local function tilde(p)
  if HOME ~= "" and p:sub(1, #HOME) == HOME then
    return "~" .. p:sub(#HOME + 1)
  end
  return p
end

-- `git worktree list --porcelain` → { {path=, branch=}, ... }, main repo first.
local function list_worktrees(dir)
  local out, err = git(dir, { "worktree", "list", "--porcelain" })
  if not out then
    return nil, err
  end
  local list, cur = {}, nil
  for line in (out .. "\n"):gmatch("([^\n]*)\n") do
    local path = line:match("^worktree (.+)$")
    if path then
      cur = { path = path }
      list[#list + 1] = cur
    elseif cur then
      local b = line:match("^branch refs/heads/(.+)$")
      if b then
        cur.branch = b
      elseif line == "detached" then
        cur.branch = nil
      end
    end
  end
  return list
end

local function open_tab(ctx, dir, label, start)
  local options = { cwd = dir }
  if start ~= "" then
    options.initial_input = start .. "\r" -- typed at the prompt, so the shell stays when it exits
  end
  local w = rex.session.new_window({
    session_id = ctx.session_id,
    window_label = label,
    layout = { block = { flavor = SHELL, label = label, options = options } },
  })
  -- Focus. new_window makes it the server's active window, but the app
  -- switches back to the tab the palette was opened from as the palette
  -- closes (rex window ls then shows the old tab ACTIVE), and a client action
  -- queued from here runs too early. So: find the new tab's position (the
  -- app shows tabs in the server's order), then have a short-lived `rex do`
  -- select it a moment later, as from a terminal (needs Remote Control,
  -- which the dotfiles turn on).
  if w and w.window_id then
    local ok, view = pcall(rex.session.view, { session_id = ctx.session_id })
    if ok and type(view) == "table" and type(view.windows) == "table" then
      for i, win in ipairs(view.windows) do
        if win.window_id == w.window_id then
          rex.exec({
            "sh",
            "-c",
            '(sleep 0.4; "$0" do client.tab.goto "index=$1") >/dev/null 2>&1 &',
            REX,
            tostring(i),
          }, { timeout = 5 })
          break
        end
      end
    end
  end
  return w
end

-- The repo the focused pane is in. Returns the pane's folder, the main
-- checkout's folder, the repo's name and the folder the repo sits in (where
-- worktrees go). Stops with a message naming `who` if there's no repo.
local function repo_here(who)
  local here = focused_dir()
  if not here then
    error(who .. ": Rex doesn't know this pane's folder yet; run `exec zsh` in it (or open a new pane) and try again")
  end
  if not git(here, { "rev-parse", "--is-inside-work-tree" }) then
    error(who .. ": " .. tilde(here) .. " isn't in a git repo")
  end
  local common = git(here, { "rev-parse", "--path-format=absolute", "--git-common-dir" })
  local repo = common and common:gsub("/%.git/?$", "") or here
  local name = repo:match("([^/]+)$") or "repo"
  local parent = repo:match("^(.*)/[^/]+$") or repo
  return here, repo, name, parent
end

M.git = git
M.tilde = tilde
M.list_worktrees = list_worktrees
M.open_tab = open_tab
M.repo_here = repo_here

rex.action({
  name = "worktree_palette",
  title = "Git: Worktrees…",
  description = "Open a git worktree of this repo in a new tab, or create one, with an agent.",
  category = "Git",
  keywords = "wt worktree branch agent claude copilot",
  run = function(ctx)
    local here, repo, name, parent = M.repo_here("worktree palette")

    local list, err = list_worktrees(repo)
    if not list then
      error("worktree palette: " .. tostring(err))
    end
    local items, by_branch = {}, {}
    for i, w in ipairs(list) do
      if w.branch then
        by_branch[w.branch] = w.path
      end
      items[#items + 1] = {
        id = w.path,
        title = w.branch or "(detached)",
        subtitle = tilde(w.path) .. (i == 1 and "  (main checkout)" or ""),
        icon = i == 1 and "folder" or "branch",
      }
    end

    local choice = rex.ui.pick({
      title = "Worktrees: " .. name,
      placeholder = "Pick a worktree, or type a new branch name",
      items = items,
      allow_other = true,
      confirm = "Open",
    })
    if choice == nil then
      return -- cancelled
    end

    local dir, branch, created = nil, nil, false
    if type(choice) == "table" then
      branch = (choice.text or ""):gsub("^%s+", ""):gsub("%s+$", "")
      if branch == "" then
        return
      end
      if not git(repo, { "check-ref-format", "--branch", branch }) then
        error("worktree palette: '" .. branch .. "' isn't a valid branch name")
      end
      dir = by_branch[branch]
      if not dir then
        dir = parent .. "/" .. name .. "--" .. branch:gsub("/", "-")
        local exists = git(repo, { "show-ref", "--verify", "--quiet", "refs/heads/" .. branch })
        local ok, e
        if exists then
          ok, e = git(here, { "worktree", "add", dir, branch })
        else
          ok, e = git(here, { "worktree", "add", "-b", branch, dir, "HEAD" })
        end
        if not ok then
          error("worktree palette: git worktree add failed: " .. tostring(e))
        end
        created = true
      end
    else
      dir = choice
      for _, w in ipairs(list) do
        if w.path == dir then
          branch = w.branch or dir:match("([^/]+)$")
        end
      end
    end

    local starts = {
      { id = "claude", title = "Claude", icon = "terminal" },
      { id = "copilot", title = "Copilot", icon = "terminal" },
      { id = "shell", title = "Just a shell", icon = "terminal" },
    }
    if not created then
      table.insert(starts, 2, {
        id = "claude --continue",
        title = "Claude, continuing its last conversation",
        icon = "terminal",
      })
    end
    local start = rex.ui.pick({
      title = "Start in " .. branch,
      items = starts,
      confirm = "Open tab",
    })
    if start == nil or start == "shell" then
      start = "" -- a plain shell (also when this pick is cancelled: the worktree may be new)
    end

    open_tab(ctx, dir, branch, start)
  end,
})

return M
