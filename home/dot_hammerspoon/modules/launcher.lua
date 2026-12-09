-- Launcher (docs chapter 9): Alt+Space opens a Spotlight-style picker over
-- whatever app you're in. It lists your apps and a few commands; type a few
-- letters of a name (fuzzy, like fzf: "vsc" finds Visual Studio Code), Enter
-- opens it, Esc closes. What you pick most recently comes first. While it's
-- open, typing is in English; your input source comes back when it closes.
--
-- To add a command, add a row to COMMANDS below: a title, a line of
-- description, optional extra words to find it by, and what it does.

local M = {}

local HOME = os.getenv "HOME"
local REX = "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
local ENGLISH = "com.apple.keylayout.US"
local RECENT_KEY = "launcher.recent" -- hs.settings: picked ids, most recent first
local RECENT_MAX = 50

-- Same folders as the `apps` picker in the terminal (~/.local/bin/launcher),
-- plus ~/Applications. The first folder wins when two hold the same name.
local APP_DIRS = {
	"/Applications",
	"/System/Applications",
	"/System/Applications/Utilities",
	"/System/Library/CoreServices",
	HOME .. "/Applications",
}

-- Run a program in the background (Hammerspoon doesn't wait for it).
local function run(path, args)
	hs.task.new(path, nil, args or {}):start()
end

local function focus_rex()
	hs.application.launchOrFocusByBundleID "com.superlogical.rex"
end

local COMMANDS = {
	{
		title = "New Rex window",
		desc = "Like Alt+Enter",
		words = "terminal",
		icon = { app = "com.superlogical.rex" },
		run = function()
			run(HOME .. "/.local/bin/rex-new-window")
		end,
	},
	{
		title = "Open Dotfiles in Rex",
		desc = "A new Rex tab in ~/Dotfiles",
		words = "chezmoi config",
		icon = { app = "com.superlogical.rex" },
		run = function()
			hs.task
				.new(REX, function()
					focus_rex()
				end, { "window", "new", "Dotfiles", "--cwd", HOME .. "/Dotfiles" })
				:start()
		end,
	},
	{
		title = "Lock screen",
		desc = "Also clears a stuck Secure Input",
		words = "lock away",
		icon = { name = "NSLockLockedTemplate" },
		run = function()
			hs.caffeinate.lockScreen()
		end,
	},
	{
		title = "Reload Hammerspoon",
		desc = "After chezmoi apply changes ~/.hammerspoon",
		words = "config restart",
		icon = { app = "org.hammerspoon.Hammerspoon" },
		run = function()
			hs.reload()
		end,
	},
}

---------------------------------------------------------------------------
-- Matching (no hs.* here, so it can be tested outside Hammerspoon)

-- How well `query` matches `text`, higher is better; nil when it doesn't.
-- Both are lowercase. Whole name > start of name > start of a word >
-- anywhere > the letters in order with gaps (fewer, shorter gaps win).
function M.score(text, query)
	if query == "" then
		return 0
	end
	if text == query then
		return 1000
	end
	local at = text:find(query, 1, true)
	if at == 1 then
		return 800
	elseif at and text:sub(at - 1, at - 1):match "[%s%-%._]" then
		return 600
	elseif at then
		return 400
	end
	local pos, gaps = 0, 0
	for i = 1, #query do
		local found = text:find(query:sub(i, i), pos + 1, true)
		if not found then
			return nil
		end
		if i > 1 and found > pos + 1 then
			gaps = gaps + (found - pos - 1)
		end
		pos = found
	end
	return math.max(1, 200 - gaps)
end

-- The items to show for `query`, best first. Each item has `name` (lowercase
-- title), optional `words`, and `id`. `recent` lists ids, most recent first.
function M.rank(items, query, recent)
	query = (query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local order = {}
	for i, id in ipairs(recent or {}) do
		order[id] = i
	end
	local hits = {}
	for _, it in ipairs(items) do
		local s = M.score(it.name, query)
		if not s and it.words then
			local w = M.score(it.words, query)
			s = w and w / 2 -- matching a keyword counts for less than the name
		end
		if s then
			hits[#hits + 1] = { item = it, score = s, recent = order[it.id] or math.huge }
		end
	end
	table.sort(hits, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		if a.recent ~= b.recent then
			return a.recent < b.recent
		end
		return a.item.name < b.item.name
	end)
	local out = {}
	for i, h in ipairs(hits) do
		out[i] = h.item
	end
	return out
end

-- `recent` with `id` moved to the front, at most RECENT_MAX long.
function M.bump(recent, id)
	local out = { id }
	for _, r in ipairs(recent or {}) do
		if r ~= id and #out < RECENT_MAX then
			out[#out + 1] = r
		end
	end
	return out
end

---------------------------------------------------------------------------
-- The picker (only inside Hammerspoon)

if not hs then
	return M
end

local icons = {} -- cache: app path or command title → image

local function app_icon(path)
	if icons[path] == nil then
		local info = hs.application.infoForBundlePath(path)
		local id = info and info.CFBundleIdentifier
		icons[path] = (id and hs.image.imageFromAppBundle(id)) or false
	end
	return icons[path] or nil
end

local function command_icon(c)
	if icons[c.title] == nil then
		local img = c.icon.app and hs.image.imageFromAppBundle(c.icon.app)
			or c.icon.name and hs.image.imageFromName(c.icon.name)
		icons[c.title] = img or false
	end
	return icons[c.title] or nil
end

-- Every app and command, read fresh each time the picker opens (so a new
-- app shows up at once); only the icons are cached.
local function collect()
	local items, seen = {}, {}
	for _, dir in ipairs(APP_DIRS) do
		if hs.fs.attributes(dir, "mode") == "directory" then
			for file in hs.fs.dir(dir) do
				local name = file:match "^(.+)%.app$"
				if name and not seen[name] then
					seen[name] = true
					local path = dir .. "/" .. file
					items[#items + 1] = { id = path, title = name, name = name:lower(), kind = "app", path = path }
				end
			end
		end
	end
	for _, c in ipairs(COMMANDS) do
		items[#items + 1] = {
			id = "command:" .. c.title,
			title = c.title,
			name = c.title:lower(),
			words = c.words,
			kind = "command",
			command = c,
		}
	end
	return items
end

-- "/Users/you/Applications/X.app" → "~/Applications"
local function folder(path)
	local dir = path:match "^(.*)/[^/]+$" or path
	if dir:sub(1, #HOME) == HOME then
		dir = "~" .. dir:sub(#HOME + 1)
	end
	return dir
end

local items, by_id = {}, {}
local chooser
local saved_source

local function show_matches(query)
	local list = M.rank(items, query, hs.settings.get(RECENT_KEY))
	local rows = {}
	for i, it in ipairs(list) do
		if i > 60 then
			break -- nobody scrolls further; keeps typing quick
		end
		rows[i] = {
			text = it.title,
			subText = it.kind == "app" and folder(it.path) or it.command.desc,
			image = it.kind == "app" and app_icon(it.path) or command_icon(it.command),
			id = it.id,
		}
	end
	chooser:choices(rows)
end

local function pick(row)
	if not row then
		return -- Esc
	end
	local it = by_id[row.id]
	if not it then
		return
	end
	hs.settings.set(RECENT_KEY, M.bump(hs.settings.get(RECENT_KEY), it.id))
	if it.kind == "app" then
		hs.application.launchOrFocus(it.path)
	else
		it.command.run()
	end
end

chooser = hs.chooser.new(pick)
chooser:placeholderText "Open an app or run a command"
chooser:width(30)
chooser:rows(9)
chooser:queryChangedCallback(show_matches) -- also turns off the built-in search
chooser:showCallback(function()
	saved_source = hs.keycodes.currentSourceID()
	if saved_source ~= ENGLISH then
		hs.keycodes.currentSourceID(ENGLISH)
	end
end)
chooser:hideCallback(function()
	if saved_source and saved_source ~= ENGLISH then
		hs.keycodes.currentSourceID(saved_source)
	end
	saved_source = nil
end)

local function open()
	items, by_id = collect(), {}
	for _, it in ipairs(items) do
		by_id[it.id] = it
	end
	chooser:query ""
	show_matches ""
	chooser:show()
end

M.hotkey = hs.hotkey.bind({ "alt" }, "space", function()
	if chooser:isVisible() then
		chooser:hide()
	else
		open()
	end
end)

return M
