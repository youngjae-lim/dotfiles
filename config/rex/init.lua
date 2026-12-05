-- Rex config (Superlogical's terminal workspace; docs chapter 4, "Rex").
-- Linked, not copied: ~/.config/rex points here, so edits land in the repo.
-- Rex doesn't watch this file. After an edit:
--   rex config check    -- reports problems without changing anything
--   rex config reload   -- applies it
--   rex keymap          -- every binding, with the line it came from
-- Rex needs no config: everything below is a change from its defaults.
-- Docs: https://www.superlogical.com/rex/docs/customize/config
--
-- Keys: Rex's own are Cmd-based (Cmd+T tab, Cmd+D split, Cmd+K sessions,
-- Shift+Cmd+P command palette) and stay. On top, herdr's Ctrl+B prefix with
-- herdr's letters, so the habits carry over. Alt+letter belongs to
-- AeroSpace: keep Alt keys out of here. Font, theme and Option-as-Alt are
-- app settings (Rex's Settings window), not part of this file.

local P = "ctrl+b>" -- the prefix: press Ctrl+B, release, then the key

rex.bind(P .. "ctrl+b", "pane.send_key", { key = "ctrl+b" }) -- Ctrl+B twice: send Ctrl+B to the program

-- Panes (herdr: v, -, h j k l, z, x)
rex.bind(P .. "v", "pane.split", { direction = "right" })
rex.bind(P .. "-", "pane.split", { direction = "down" })
rex.bind(P .. "h", "pane.focus", { direction = "left" })
rex.bind(P .. "j", "pane.focus", { direction = "down" })
rex.bind(P .. "k", "pane.focus", { direction = "up" })
rex.bind(P .. "l", "pane.focus", { direction = "right" })
rex.bind(P .. "z", "pane.zoom")
rex.bind(P .. "x", "pane.close")

-- Tabs (herdr: c, n, p; plus 1-9 to jump)
rex.bind(P .. "c", "client.tab.new")
rex.bind(P .. "n", "client.tab.next")
rex.bind(P .. "p", "client.tab.previous")
for i = 1, 9 do
  rex.bind(P .. i, "client.tab.goto", { index = i })
end

-- Tabs without the prefix, as in Chrome: Caps+Tab / Caps+Shift+Tab (Caps is
-- Ctrl when held). Free everywhere: AeroSpace has Alt+Tab, Karabiner only
-- maps Ctrl+h/j/k/l, and terminal programs never receive Ctrl+Tab.
rex.bind("ctrl+tab", "client.tab.next")
rex.bind("ctrl+shift+tab", "client.tab.previous")
-- Back to where you just were (like AeroSpace's Alt+Tab for workspaces)
rex.bind(P .. "tab", "client.navigate.back")

-- Sessions = herdr's workspaces (herdr: w to switch). Cmd+K does the same.
rex.bind(P .. "w", "session.switch")

-- Find any action or key (herdr: ? lists keys)
rex.bind(P .. "shift+/", "client.palette.toggle")
rex.bind(P .. "space", "client.palette.toggle")

-- Worktrees (herdr: Shift+G): pick or create one, start an agent, new tab.
-- The action lives in worktrees.lua, next to this file.
require("worktrees")
rex.bind(P .. "shift+g", "worktree_palette")

-- GitHub issues: pick one, and it gets its own worktree and an agent told to
-- work on it (issues.lua, built on worktrees.lua's helpers).
require("issues")
rex.bind(P .. "shift+i", "issue_palette")

-- Resize: Ctrl+B then r, then h j k l; Esc or Enter to finish
rex.bind(P .. "r", "client.mode.enter", { name = "resize_pane" })
rex.bind("resize_pane/h", "pane.resize", { direction = "left", amount = 1 })
rex.bind("resize_pane/j", "pane.resize", { direction = "down", amount = 1 })
rex.bind("resize_pane/k", "pane.resize", { direction = "up", amount = 1 })
rex.bind("resize_pane/l", "pane.resize", { direction = "right", amount = 1 })
rex.bind("resize_pane/esc", "client.mode.exit")
rex.bind("resize_pane/enter", "client.mode.exit")
