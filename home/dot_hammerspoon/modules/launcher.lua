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

-- How it looks. Fonts are macOS font names: "system" and "boldSystem" are
-- the Mac's own (SF); for Rex's font use "IosevkaCharonMono-Regular" and
-- "IosevkaCharonMono-Bold". Colours are hex RGB.
local STYLE = {
	width = 32, -- percent of the screen's width
	rows = 10,
	font = "system",
	bold = "boldSystem", -- matched letters
	size = 16,
	sub_size = 12,
	text = "#E6E6E6",
	match = "#F5B041", -- amber: matched letters, like fzf's highlight
	sub = "#8C8C8C",
	kind = "#B0B0B0", -- "Application" / "Command" in the subtitle
}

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

-- How well `query` matches `text`, higher is better, and which letters of
-- `text` matched (positions, for highlighting); nil when it doesn't match.
-- Both are lowercase. Whole name > start of name > start of a word >
-- initials ("am" → Activity Monitor) > anywhere > the letters in order
-- with gaps (fewer, shorter gaps win).
function M.match(text, query)
	if query == "" then
		return 0, {}
	end
	local at = text:find(query, 1, true)
	if at then
		local pos = {}
		for i = at, at + #query - 1 do
			pos[#pos + 1] = i
		end
		if text == query then
			return 1000, pos
		elseif at == 1 then
			return 800, pos
		elseif text:sub(at - 1, at - 1):match "[%s%-%._]" then
			return 600, pos
		end
		return 400, pos
	end
	-- Letters in order: try twice, once taking each letter at the start of a
	-- word when it can ("vsc" → Visual Studio Code), once taking the first
	-- one it finds; keep the better. Gaps cost, letters at a word start earn.
	local best, best_pos
	for _, words_first in ipairs { true, false } do
		local pos, last, score = {}, 0, 200
		for i = 1, #query do
			local ch, found = query:sub(i, i), nil
			if words_first then
				local from = last + 1
				while true do
					local f = text:find(ch, from, true)
					if not f then
						break
					end
					if f == 1 or text:sub(f - 1, f - 1):match "[%s%-%._]" then
						found = f
						break
					end
					from = f + 1
				end
			end
			found = found or text:find(ch, last + 1, true)
			if not found then
				pos = nil
				break
			end
			if i > 1 and found > last + 1 then
				score = score - (found - last - 1)
			end
			if found == 1 or text:sub(found - 1, found - 1):match "[%s%-%._]" then
				score = score + 10
			end
			pos[#pos + 1] = found
			last = found
		end
		if pos and (not best or score > best) then
			best, best_pos = score, pos
		end
	end
	if not best then
		return nil
	end
	-- Every letter at the start of a word ("am" → Activity Monitor): initials,
	-- worth more than letters in the middle of a word ("am" in Teams).
	local initials = #query > 1
	for _, p in ipairs(best_pos) do
		if not (p == 1 or text:sub(p - 1, p - 1):match "[%s%-%._]") then
			initials = false
		end
	end
	if initials then
		return 500, best_pos
	end
	return math.min(399, math.max(1, best)), best_pos
end

-- Just the score.
function M.score(text, query)
	return (M.match(text, query))
end

-- The items to show for `query`, best first, and for each the positions of
-- its name's matched letters (empty when only a keyword matched). Each item
-- has `name` (lowercase title), optional `words`, and `id`. `recent` lists
-- ids, most recent first.
function M.rank(items, query, recent)
	query = (query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	local order = {}
	for i, id in ipairs(recent or {}) do
		order[id] = i
	end
	local hits = {}
	for _, it in ipairs(items) do
		local s, pos = M.match(it.name, query)
		if not s and it.words then
			local w = M.score(it.words, query)
			s, pos = w and w / 2, {} -- matching a keyword counts for less than the name
		end
		if s then
			hits[#hits + 1] = { item = it, score = s, pos = pos, recent = order[it.id] or math.huge }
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
	local out, marks = {}, {}
	for i, h in ipairs(hits) do
		out[i], marks[i] = h.item, h.pos
	end
	return out, marks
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

local function color(hex)
	return {
		red = tonumber(hex:sub(2, 3), 16) / 255,
		green = tonumber(hex:sub(4, 5), 16) / 255,
		blue = tonumber(hex:sub(6, 7), 16) / 255,
		alpha = 1,
	}
end

-- A font by name, or the Mac's own when that name isn't installed.
local function font(name, size)
	local default = hs.styledtext.defaultFonts[name]
	if default then
		return { name = default.name, size = size }
	end
	for _, n in ipairs(hs.styledtext.fontNames()) do
		if n == name then
			return { name = name, size = size }
		end
	end
	return { name = hs.styledtext.defaultFonts.system.name, size = size }
end

local look -- STYLE turned into fonts and colours, once

local function title_text(title, pos)
	local t = hs.styledtext.new(title, { font = look.font, color = look.text })
	-- Highlight only plain-ASCII names: positions count bytes, styledtext counts characters.
	if not title:find "[\128-\255]" then
		for _, p in ipairs(pos or {}) do
			t = t:setStyle({ font = look.bold, color = look.match }, p, p)
		end
	end
	return t
end

local function sub_text(kind, detail)
	return hs.styledtext.new(kind, { font = look.sub_font, color = look.kind })
		.. hs.styledtext.new("  ·  " .. detail, { font = look.sub_font, color = look.sub })
end

local items, by_id = {}, {}
local chooser
local saved_source

local function show_matches(query)
	local list, marks = M.rank(items, query, hs.settings.get(RECENT_KEY))
	local rows = {}
	for i, it in ipairs(list) do
		if i > 60 then
			break -- nobody scrolls further; keeps typing quick
		end
		rows[i] = {
			text = title_text(it.title, marks[i]),
			subText = it.kind == "app" and sub_text("Application", folder(it.path)) or sub_text("Command", it.command.desc),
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
look = {
	font = font(STYLE.font, STYLE.size),
	bold = font(STYLE.bold, STYLE.size),
	sub_font = font(STYLE.font, STYLE.sub_size),
	text = color(STYLE.text),
	match = color(STYLE.match),
	sub = color(STYLE.sub),
	kind = color(STYLE.kind),
}
chooser:bgDark(true)
chooser:width(STYLE.width)
chooser:rows(STYLE.rows)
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
