local wezterm = require("wezterm")

local config = wezterm.config_builder()
local palette = {
	bg = "#1b1d2b",
	bg_dark = "#16161e",
	bg_soft = "#222436",
	bg_highlight = "#2f334d",
	fg = "#c8d3f5",
	fg_muted = "#7a88cf",
	blue = "#82aaff",
	cyan = "#86e1fc",
	green = "#c3e88d",
	orange = "#ff966c",
	red = "#ff757f",
	violet = "#c099ff",
	yellow = "#ffc777",
}

local function basename(path)
	if not path or path == "" then
		return ""
	end

	path = path:gsub("^file://", "")
	path = path:gsub("[/\\]+$", "")
	return path:match("([^/\\]+)$") or path
end

local function process_name(path)
	if not path or path == "" then
		return ""
	end

	local name = path:match("([^/\\]+)$") or path
	return name:gsub("%.exe$", "")
end

local is_windows = wezterm.target_triple and wezterm.target_triple:find("windows") ~= nil

local function decode_uri_component(text)
	if not text or text == "" then
		return text
	end

	return (text:gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end))
end

local function cwd_uri_to_path(cwd_uri)
	if not cwd_uri then
		return nil
	end

	local path = cwd_uri.file_path or cwd_uri.path
	if (not path or path == "") and type(cwd_uri) == "string" then
		path = cwd_uri:match("^file://[^/]*(/.*)$")
	end
	if (not path or path == "") then
		local uri = tostring(cwd_uri)
		path = uri and uri:match("^file://[^/]*(/.*)$") or nil
	end
	if not path or path == "" then
		return nil
	end

	path = decode_uri_component(path)
	if is_windows then
		path = path:gsub("/", "\\")
		path = path:gsub("^\\([A-Za-z]:\\)", "%1")
	end

	return path
end

local function resolve_cwd(pane)
	local cwd_uri = pane and pane:get_current_working_dir() or nil
	return cwd_uri_to_path(cwd_uri)
end

local function resolve_cwd_or_default(pane)
	return resolve_cwd(pane) or config.default_cwd or wezterm.home_dir
end

local function trim(text)
	if not text then
		return nil
	end

	return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function split_current_pane(pane, direction)
	local split_opts = {
		direction = direction,
		domain = "CurrentPaneDomain",
	}

	local cwd = resolve_cwd(pane)
	if cwd and cwd ~= "" then
		split_opts.cwd = cwd
	end

	pane:split(split_opts)
end

local function spawn_workspace_layout(window, pane, cwd)
	local mux_window = window:mux_window()
	if not mux_window then
		return
	end

	local target_cwd = cwd and cwd ~= "" and cwd or resolve_cwd_or_default(pane)
	local _, root_pane = mux_window:spawn_tab({
		cwd = target_cwd,
	})

	local right_top = root_pane:split({
		direction = "Right",
		size = 0.5,
		cwd = target_cwd,
	})
	right_top:split({
		direction = "Bottom",
		size = 0.5,
		cwd = target_cwd,
	})
	root_pane:activate()
end

-- Leader key for custom actions (Ctrl+Space)
config.leader = { key = "Space", mods = "CTRL" }

-- Start in PowerShell instead of Command Prompt
config.default_prog = { "pwsh.exe", "-NoLogo" }
config.default_cwd = "C:\\git-repos"

config.font = wezterm.font_with_fallback({
	"Cascadia Mono",
})
config.freetype_load_target = "Light"
config.freetype_render_target = "Light"
config.font_size = 10.25
config.line_height = 1.12
config.cell_width = 1.0

config.window_decorations = "RESIZE"
config.adjust_window_size_when_changing_font_size = false
config.window_padding = {
	left = 12,
	right = 12,
	top = 10,
	bottom = 8,
}
config.window_background_opacity = 1.0
config.text_background_opacity = 1.0
config.use_fancy_tab_bar = true
config.hide_tab_bar_if_only_one_tab = true
config.tab_bar_at_bottom = true
config.tab_max_width = 32
config.enable_scroll_bar = false
config.inactive_pane_hsb = {
	saturation = 0.78,
	brightness = 0.62,
}
config.colors = {
	foreground = palette.fg,
	background = palette.bg_dark,
	cursor_bg = palette.blue,
	cursor_fg = palette.bg_dark,
	cursor_border = palette.blue,
	selection_bg = palette.bg_highlight,
	selection_fg = palette.fg,
	scrollbar_thumb = palette.bg_highlight,
	split = "#5b72b3",
	ansi = {
		"#1b1d2b",
		palette.red,
		palette.green,
		palette.yellow,
		palette.blue,
		palette.violet,
		palette.cyan,
		"#828bb8",
	},
	brights = {
		"#444a73",
		"#ff8b92",
		"#d5f7a4",
		"#ffd8a8",
		"#9ab8ff",
		"#c8a8ff",
		"#b4f0ff",
		"#d7defb",
	},
	tab_bar = {
		background = "#10131a",
		active_tab = {
			bg_color = palette.bg_highlight,
			fg_color = palette.fg,
			intensity = "Bold",
		},
		inactive_tab = {
			bg_color = palette.bg_soft,
			fg_color = palette.fg_muted,
		},
		inactive_tab_hover = {
			bg_color = palette.bg_highlight,
			fg_color = palette.fg,
		},
		new_tab = {
			bg_color = "#10131a",
			fg_color = palette.fg_muted,
		},
		new_tab_hover = {
			bg_color = palette.bg_highlight,
			fg_color = palette.fg,
		},
	},
}
config.window_frame = {
	active_titlebar_bg = palette.bg_dark,
	inactive_titlebar_bg = "#10131a",
}

-- Split pane keybindings + session manager
config.keys = {
	-- Vertical split (pane on the right)
	{
		key = "v",
		mods = "ALT",
		action = wezterm.action_callback(function(_, pane)
			split_current_pane(pane, "Right")
		end),
	},
	-- Horizontal split (pane below)
	{
		key = "o",
		mods = "ALT",
		action = wezterm.action_callback(function(_, pane)
			split_current_pane(pane, "Bottom")
		end),
	},
	-- Override the default split shortcuts so they also inherit the active pane cwd
	{
		key = "%",
		mods = "CTRL|ALT",
		action = wezterm.action_callback(function(_, pane)
			split_current_pane(pane, "Right")
		end),
	},
	{
		key = '"',
		mods = "CTRL|ALT",
		action = wezterm.action_callback(function(_, pane)
			split_current_pane(pane, "Bottom")
		end),
	},
	{
		key = "5",
		mods = "CTRL|SHIFT|ALT",
		action = wezterm.action_callback(function(_, pane)
			split_current_pane(pane, "Right")
		end),
	},
	{
		key = "'",
		mods = "CTRL|SHIFT|ALT",
		action = wezterm.action_callback(function(_, pane)
			split_current_pane(pane, "Bottom")
		end),
	},
	-- Navigate between panes
	{ key = "h", mods = "ALT", action = wezterm.action({ ActivatePaneDirection = "Left" }) },
	{ key = "l", mods = "ALT", action = wezterm.action({ ActivatePaneDirection = "Right" }) },
	{ key = "k", mods = "ALT", action = wezterm.action({ ActivatePaneDirection = "Up" }) },
	{ key = "j", mods = "ALT", action = wezterm.action({ ActivatePaneDirection = "Down" }) },
	-- Close current pane
	{ key = "w", mods = "CTRL", action = wezterm.action({ CloseCurrentPane = { confirm = false } }) },
	-- Open a new tab with a fixed 3-pane layout in the current pane's directory
	{
		key = "d",
		mods = "LEADER",
		action = wezterm.action_callback(function(window, pane)
			spawn_workspace_layout(window, pane)
		end),
	},
	-- Prompt for a directory, then open the same layout there
	{
		key = "d",
		mods = "LEADER|SHIFT",
		action = wezterm.action.PromptInputLine({
			description = "Open the workspace layout in a specific directory",
			action = wezterm.action_callback(function(window, pane, line)
				local cwd = trim(line)
				if not cwd or cwd == "" then
					return
				end

				spawn_workspace_layout(window, pane, cwd)
			end),
		}),
	},
}

wezterm.on("update-right-status", function(window, pane)
	local cwd_uri = pane:get_current_working_dir()
	local cwd = ""
	if cwd_uri then
		cwd = basename(cwd_uri.file_path or cwd_uri.path or tostring(cwd_uri))
	end

	window:set_right_status(wezterm.format({
		{ Foreground = { Color = palette.fg_muted } },
		{ Text = "  " .. (cwd ~= "" and cwd or window:active_workspace()) .. "  " },
		{ Foreground = { Color = palette.blue } },
		{ Text = wezterm.strftime("%a %H:%M") .. "  " },
	}))
end)

wezterm.on("format-tab-title", function(tab, tabs, panes, config_, hover, max_width)
	local pane = tab.active_pane
	local cwd_uri = pane and pane.current_working_dir or nil
	local cwd = cwd_uri and basename(cwd_uri.file_path or cwd_uri.path or tostring(cwd_uri)) or ""
	local proc = pane and process_name(pane.foreground_process_name) or ""

	local title = cwd
	if title == "" then
		title = proc
	end
	if title == "" then
		title = "tab"
	end

	if proc ~= "" and proc ~= "pwsh" and proc ~= title then
		title = title .. " [" .. proc .. "]"
	end

	title = wezterm.truncate_right(title, math.max(8, max_width - 4))

	local bg = palette.bg_soft
	local fg = palette.fg_muted
	if tab.is_active then
		bg = palette.bg_highlight
		fg = palette.fg
	elseif hover then
		bg = palette.bg_highlight
		fg = palette.fg
	end

	return {
		{ Background = { Color = bg } },
		{ Foreground = { Color = fg } },
		{ Text = " " .. title .. " " },
	}
end)

return config
