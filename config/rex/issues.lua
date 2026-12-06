-- Issue palette (docs chapter 6): Ctrl+B Shift+I, or "GitHub: Issues…" in
-- the command palette. Lists the open GitHub issues of the repo the focused
-- pane is in (type a number to pick one that isn't listed). The issue you
-- pick gets its own worktree on a branch issue-<number>-<title words>,
-- branched from the freshly fetched default branch (an issue that already
-- has a branch or worktree reuses it). Then a new tab opens there with an
-- agent already told which issue to work on. The tab is named after the
-- branch, so `wt rm` and `wt prune` close it like any worktree tab.

local wt = require("worktrees")

local LIMIT = 100 -- issues listed; type a number to reach older ones

-- One line per issue: number, title, labels, assignees, tab-separated.
-- TSV formats one issue (gh issue view); LIST_TSV goes through a list of them
-- (gh issue list).
local FIELDS = "number,title,labels,assignees"
local TSV = '[(.number | tostring), .title, ([.labels[].name] | join(", ")),'
  .. ' ([.assignees[].login] | join(", "))] | @tsv'
local LIST_TSV = ".[] | " .. TSV

-- Run gh in dir. Rex starts programs with the system PATH, which doesn't
-- include Homebrew's folder, so add it. Returns the trimmed output, or nil
-- and the error text.
local function gh(dir, args)
  local argv = { "/bin/sh", "-c", 'PATH="/opt/homebrew/bin:/usr/local/bin:$PATH" exec gh "$@"', "gh" }
  for _, a in ipairs(args) do
    argv[#argv + 1] = a
  end
  local r, err = rex.exec(argv, { cwd = dir, timeout = 30 })
  if not r then
    return nil, err
  end
  if not r.ok then
    local e = (r.stderr or ""):gsub("%s+$", "")
    if e:find("exec: gh: not found", 1, true) or e:find("gh: command not found", 1, true) then
      e = "gh isn't installed (it's in the Brewfile: brew bundle)"
    elseif e == "" then
      e = "gh failed"
    end
    return nil, e
  end
  return ((r.stdout or ""):gsub("%s+$", ""))
end

-- @tsv writes a tab inside a value as \t (and \n, \r, \\ likewise).
local function untsv(v)
  return (v:gsub("\\(.)", { t = " ", n = " ", r = " ", ["\\"] = "\\" }))
end

local function parse(line)
  local f = {}
  for v in (line .. "\t"):gmatch("([^\t]*)\t") do
    f[#f + 1] = untsv(v)
  end
  return { number = f[1], title = f[2] or "", labels = f[3] or "", assignees = f[4] or "" }
end

-- "Fix login on Safari 18!" → "fix-login-on-safari-18", at most ~40 characters,
-- cut at a word boundary.
local function slug(title)
  local s = title:lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")
  if #s > 40 then
    local cut = s:sub(1, 41):match("^(.*)%-")
    s = (cut and #cut >= 10) and cut or s:sub(1, 40)
    s = s:gsub("%-+$", "")
  end
  return s
end

-- The branch an issue already has: a worktree's (preferred) or a local one.
-- Matches issue-<n> and issue-<n>-anything.
local function issue_of(branch)
  return branch and (branch:match("^issue%-(%d+)$") or branch:match("^issue%-(%d+)%-"))
end

-- Where a new branch starts: the default branch as on GitHub right now
-- (fetched first; if that fails, offline say, the last fetched copy), or
-- the pane's commit when the repo has no origin.
local function base_ref(repo)
  local head = wt.git(repo, { "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD" })
  if not head or head == "" then
    return "HEAD"
  end
  wt.git(repo, { "fetch", "--quiet", "origin", (head:gsub("^origin/", "")) })
  return head
end

rex.action({
  name = "issue_palette",
  title = "GitHub: Issues…",
  description = "Pick an open GitHub issue of this repo: a worktree for it, and an agent told to work on it.",
  category = "Git",
  keywords = "issue github gh worktree branch agent claude copilot",
  run = function(ctx)
    local here, repo, name, parent = wt.repo_here("issue palette")

    local out, err =
      gh(repo, { "issue", "list", "--state", "open", "--limit", tostring(LIMIT), "--json", FIELDS, "--jq", LIST_TSV })
    if not out then
      error("issue palette: " .. tostring(err))
    end

    -- What each issue already has: a worktree, or just a local branch.
    local list = wt.list_worktrees(repo) or {}
    local wt_of, branch_of = {}, {}
    for _, w in ipairs(list) do
      local n = issue_of(w.branch)
      if n and not wt_of[n] then
        wt_of[n] = w
      end
    end
    local refs = wt.git(repo, { "for-each-ref", "--format=%(refname:short)", "refs/heads/" }) or ""
    for b in refs:gmatch("[^\n]+") do
      local n = issue_of(b)
      if n and not branch_of[n] then
        branch_of[n] = b
      end
    end

    local issues, items = {}, {}
    for line in out:gmatch("[^\n]+") do
      local it = parse(line)
      if it.number then
        issues[it.number] = it
        local notes = {}
        if wt_of[it.number] then
          notes[#notes + 1] = "worktree: " .. wt_of[it.number].branch
        elseif branch_of[it.number] then
          notes[#notes + 1] = "branch: " .. branch_of[it.number]
        end
        if it.labels ~= "" then
          notes[#notes + 1] = it.labels
        end
        if it.assignees ~= "" then
          notes[#notes + 1] = "@" .. it.assignees:gsub(", ", ", @")
        end
        items[#items + 1] = {
          id = it.number,
          title = "#" .. it.number .. "  " .. it.title,
          subtitle = #notes > 0 and table.concat(notes, "  ·  ") or nil,
        }
      end
    end

    local choice
    if #items > 0 then
      choice = rex.ui.pick({
        title = "Issues: " .. name,
        placeholder = "Pick an issue, or type an issue number",
        items = items,
        allow_other = true,
        confirm = "Open",
      })
    else
      choice = rex.ui.input({ title = "No open issues in " .. name, placeholder = "Issue number" })
      if type(choice) == "string" then
        choice = { text = choice }
      end
    end
    if choice == nil then
      return -- cancelled
    end

    local issue
    if type(choice) == "table" then
      local n = tostring(choice.text or ""):match("^%s*#?(%d+)%s*$")
      if not n then
        error("issue palette: type an issue number, like 42")
      end
      issue = issues[n]
      if not issue then
        local one, e = gh(repo, { "issue", "view", n, "--json", FIELDS, "--jq", TSV })
        if not one then
          error("issue palette: #" .. n .. ": " .. tostring(e))
        end
        issue = parse(one)
      end
    else
      issue = issues[choice]
    end
    local n = issue.number

    local dir, branch, created = nil, nil, false
    if wt_of[n] then
      dir, branch = wt_of[n].path, wt_of[n].branch
    else
      branch = branch_of[n]
      local ok, e
      if branch then
        dir = parent .. "/" .. name .. "--" .. branch:gsub("/", "-")
        ok, e = wt.git(here, { "worktree", "add", dir, branch })
      else
        local s = slug(issue.title)
        branch = "issue-" .. n .. (s ~= "" and "-" .. s or "")
        dir = parent .. "/" .. name .. "--" .. branch
        ok, e = wt.git(here, { "worktree", "add", "--no-track", "-b", branch, dir, base_ref(repo) })
      end
      if not ok then
        error("issue palette: git worktree add failed: " .. tostring(e))
      end
      created = true
    end

    -- The prompt names the issue by number only, so no title can break the
    -- shell quoting; the agent reads the rest with gh.
    local task = "'Work on GitHub issue #" .. n .. ". Start by reading it with: gh issue view " .. n .. " --comments'"
    local starts = {
      { id = "claude " .. task, title = "Claude, on issue #" .. n, icon = "terminal" },
      { id = "copilot -i " .. task, title = "Copilot, on issue #" .. n, icon = "terminal" },
      { id = "shell", title = "Just a shell", icon = "terminal" },
    }
    if not created then
      table.insert(starts, 1, {
        id = "claude --continue",
        title = "Claude, continuing its last conversation",
        icon = "terminal",
      })
    end
    local start = rex.ui.pick({
      title = "#" .. n .. "  " .. issue.title,
      items = starts,
      confirm = "Open tab",
    })
    if start == nil or start == "shell" then
      start = "" -- a plain shell (also when this pick is cancelled: the worktree may be new)
    end

    wt.open_tab(ctx, dir, branch, start)
  end,
})
