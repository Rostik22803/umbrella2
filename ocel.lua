-- language: Lua (Luau), file: UmbrellaMM2.lua, target: Roblox MM2, mobile + PC executors
-- UMBRELLA CORPORATION // Murder Mystery 2 // mobile suite
-- ESP + head circle / chams + self chams / aimbot / silent aim / triggerbot
-- visuals + colliders + crosshair + HUD / skin changer (1024 items)
-- spinner + knife orbit / fling + anti-fling

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--============================================================ utils
local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function clamp(v, a, b)
	if v < a then return a end
	if v > b then return b end
	return v
end

local function mix(a, b, t)
	return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

local function deep_copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do
		out[k] = deep_copy(x)
	end
	return out
end

local function set_color(dst, src)
	dst.R = src.R
	dst.G = src.G
	dst.B = src.B
end

local function resolve_gui_parent()
	local ok, hui = pcall(function()
		if gethui then return gethui() end
		return nil
	end)
	if ok and typeof(hui) == "Instance" then
		return hui
	end
	local ok2, cg = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok2 and cg then
		return cg
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

--============================================================ re-inject guard
local ENV = _G
pcall(function()
	if typeof(getgenv) == "function" then
		ENV = getgenv()
	end
end)
if ENV and type(ENV.UmbrellaMM2_Unload) == "function" then
	pcall(ENV.UmbrellaMM2_Unload)
end

--============================================================ theme
local Theme = {
	bg = C(8, 8, 10),
	panel = C(14, 14, 17),
	card = C(22, 22, 26),
	card2 = C(32, 32, 38),
	border = C(50, 50, 58),
	accent = C(214, 23, 38),
	accent_dark = C(110, 12, 22),
	text = C(238, 238, 242),
	dim = C(145, 145, 156),
	good = C(46, 204, 113),
	amber = C(245, 158, 11),
	blue = C(59, 130, 246),
}

local F_BLACK = Enum.Font.GothamBlack
local F_BOLD = Enum.Font.GothamBold
local F_MED = Enum.Font.GothamMedium
local F_MONO = Enum.Font.Code

local ROLE_INFO = {
	Murderer = { label = "MURDERER", color = C(228, 32, 48) },
	Sheriff = { label = "SHERIFF", color = C(59, 130, 246) },
	Hero = { label = "HERO", color = C(56, 189, 248) },
	Innocent = { label = "INNOCENT", color = C(40, 200, 90) },
}
local ROLE_UNKNOWN = { label = "PLAYER", color = C(245, 158, 11) }

--============================================================ config
local cfg = {
	esp = {
		enabled = true,
		boxes = true,
		names = true,
		health = true,
		skeleton = true,
		distance = true,
		role = true,
		tracers = false,
		fill = false,
		team_check = false,
		max_dist = 700,
		head_circle = true,
	},
	chams = {
		enemies = false,
		enemy_fill = C(214, 23, 38),
		enemy_outline = C(255, 255, 255),
		fill_trans = 0.45,
		outline_trans = 0.0,
		through_walls = true,
		self_chams = false,
		self_fill = C(250, 200, 40),
		self_outline = C(255, 255, 255),
		hands = false,
		hands_color = C(214, 23, 38),
		weapon = false,
		weapon_color = C(242, 242, 248),
	},
	aim = {
		enabled = false,
		mode = "Always",
		fov = 180,
		speed = 28,
		part = "Head",
		wall_check = false,
		team_check = true,
		show_fov = true,
	},
	silent = {
		enabled = false,
		fov = 150,
		part = "Head",
		wall_check = false,
		team_check = true,
		knife = true,
		show_fov = true,
	},
	visuals = {
		fullbright = false,
		fb_color = C(255, 255, 255),
		fog = false,
		fog_start = 0,
		fog_end = 900,
		fog_color = C(110, 120, 135),
		colliders = false,
		colliders_top = false,
		collider_range = 150,
		collider_color = C(214, 23, 38),
		collider_max = 160,
		tracers = true,
		tracer_color = C(214, 23, 38),
		crosshair = false,
		crosshair_color = C(255, 255, 255),
	},
	trigger = {
		enabled = false,
		mode = "Always",
		fov = 60,
		part = "Head",
		wall_check = false,
		team_check = true,
		delay = 0.10,
		auto_equip = true,
	},
	fling = {
		enabled = false,
		mode = "Button",
		power = 40000,
		radius = 18,
		team_check = true,
	},
	antifling = {
		enabled = false,
		threshold = 450,
		anchor = true,
	},
	spin = {
		enabled = false,
		speed = 540,
		orbit = false,
		orbit_count = 4,
		orbit_radius = 4.5,
		orbit_height = 1.5,
		orbit_speed = 180,
	},
	hud = {
		enabled = true,
	},
	skin = {
		enabled = false,
		type = "Knife",
		key = "DefaultKnife",
		rarity = "All",
		search = "",
		others = false,
		server = false,
	},
}

local DEFAULTS = deep_copy(cfg)

--============================================================ state
local State = {
	conns = {},
	refreshers = {},
	esp_objects = {},
	hl = setmetatable({}, { __mode = "k" }),
	skin_backup = setmetatable({}, { __mode = "k" }),
	unloaded = false,
	hook_ok = false,
	roles_ok = false,
	aim_active = false,
	aim_touch = false,
	aim_pos = nil,
	last_silent = nil,
	ui = {},
	timers = { chams = 0, skins = 0, colliders = 0, hud = 0 },
	skin_db = nil,
	data_ok = false,
	-- gameplay modules
	clock = 0,
	fps = 60,
	fps_frames = 0,
	fps_time = 0,
	trigger_pos = nil,
	trigger_until = 0,
	trigger_cd = 0,
	triggers = 0,
	fling_cd = 0,
	flings = 0,
	touch_bound = setmetatable({}, { __mode = "k" }),
	af_until = 0,
	af_anchored = nil,
	af_last_pos = nil,
	af_count = 0,
	orbit_parts = {},
	orbit_angle = 0,
	orbit_folder = nil,
	skins_patched = 0,
}

local function bind(sig, fn)
	if not sig then return nil end
	local ok, c = pcall(function()
		return sig:Connect(fn)
	end)
	if ok and c then
		State.conns[#State.conns + 1] = c
		return c
	end
	return nil
end

--============================================================ gui root
local HUI = resolve_gui_parent()
local gui = Instance.new("ScreenGui")
gui.Name = "UmbrellaCorp_MM2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = true
local parent_ok = pcall(function()
	gui.Parent = HUI
end)
if not parent_ok then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end
State.gui = gui

local GLYPH = string.char(226, 152, 130) -- umbrella

local function mk(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

-- Rasterized eight-sector octagon: no external image or font dependency.
local function umbrella_icon(parent, size, z)
	local root = mk("Frame", {
		Name = "UmbrellaEmblem", BackgroundTransparency = 1, Rotation = 0,
		Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = z,
	}, parent)
	local step = 2
	local function sector(x, y)
		local nx, ny = (x + 1) / size - 0.5, (y + 1) / size - 0.5
		if math.max(math.abs(nx), math.abs(ny)) > 0.48 or math.abs(nx) + math.abs(ny) > 0.68 then return nil end
		return math.floor((math.atan2(ny, nx) + math.pi / 8) / (math.pi / 4)) % 2
	end
	for y = 0, size - 1, step do
		local start, active = 0, sector(0, y)
		for x = step, size + step, step do
			local next_sector = x < size and sector(x, y) or nil
			if next_sector ~= active or x >= size then
				if active ~= nil then
					mk("Frame", {
						BorderSizePixel = 0, BackgroundColor3 = active == 0 and Theme.accent or Theme.text,
						Position = UDim2.fromOffset(start, y), Size = UDim2.fromOffset(math.min(x, size) - start, step),
						ZIndex = z,
					}, root)
				end
				start, active = x, next_sector
			end
		end
	end
	return root
end

local function corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
	return c
end

local function stroke(inst, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function pad(inst, top, right, bottom, left)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingRight = UDim.new(0, right)
	p.PaddingBottom = UDim.new(0, bottom)
	p.PaddingLeft = UDim.new(0, left)
	p.Parent = inst
	return p
end

local function vlist(parent, gap)
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Vertical
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.HorizontalAlignment = Enum.HorizontalAlignment.Left
	l.Padding = UDim.new(0, gap or 6)
	l.Parent = parent
	return l
end

--============================================================ layers
local esp_layer = mk("Frame", {
	Name = "EspLayer", BackgroundTransparency = 1, BorderSizePixel = 0,
	Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
	Active = false, Interactable = false, ZIndex = 1,
}, gui)

local tracer_layer = mk("Frame", {
	Name = "TracerLayer", BackgroundTransparency = 1, BorderSizePixel = 0,
	Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
	Active = false, Interactable = false, ZIndex = 2,
}, gui)

local function make_fov_circle(color)
	local f = mk("Frame", {
		Size = UDim2.fromOffset(200, 200), Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
		BorderSizePixel = 0, Visible = false, Active = false, Interactable = false, ZIndex = 3,
	}, gui)
	corner(f, 100000)
	local s = stroke(f, color, 1.5, 0.25)
	return f, s
end

local fov_aim, fov_aim_stroke = make_fov_circle(Theme.accent)
local fov_silent, fov_silent_stroke = make_fov_circle(Theme.amber)
State.esp_layer = esp_layer
State.tracer_layer = tracer_layer
State.fov_aim = { frame = fov_aim, stroke = fov_aim_stroke }
State.fov_silent = { frame = fov_silent, stroke = fov_silent_stroke }

--============================================================ panel shell (horizontal)
local HEADER_H = 50
local TABS_Y = 54
local TABS_H = 28
local CONTENT_Y = TABS_Y + TABS_H + 6
local PANEL_VER = "v2.1"

local panel = mk("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(720, 420), BackgroundColor3 = Theme.panel, BorderSizePixel = 0,
	ClipsDescendants = true, Visible = false, ZIndex = 10, Active = true,
}, gui)
corner(panel, 10)
stroke(panel, Theme.border, 1, 0.15)

local header = mk("Frame", {
	Name = "Header", Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1,
	Active = true, ZIndex = 11,
}, panel)

local emblem = mk("Frame", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(10, 9),
	BackgroundColor3 = Theme.accent, BorderSizePixel = 0, ZIndex = 12,
}, header)
corner(emblem, 16)
stroke(emblem, C(255, 255, 255), 1, 0.55)
local emblem_glyph = umbrella_icon(emblem, 26, 13)

local title = mk("TextLabel", {
	Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -200, 0, 19), BackgroundTransparency = 1,
	Text = "UMBRELLA CORPORATION", Font = F_BLACK, TextSize = 13, TextColor3 = Theme.text,
	TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true, ZIndex = 12,
}, header)
do
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 13
	c.Parent = title
end
mk("TextLabel", {
	Position = UDim2.fromOffset(50, 25), Size = UDim2.new(1, -200, 0, 14), BackgroundTransparency = 1,
	Text = "MM2 // MOBILE DIVISION // " .. PANEL_VER, Font = F_MONO, TextSize = 10, TextColor3 = Theme.dim,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12,
}, header)

local header_stats = mk("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), Size = UDim2.fromOffset(150, 20),
	BackgroundTransparency = 1, Text = "FPS --", Font = F_MONO, TextSize = 10, TextColor3 = Theme.dim,
	TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 12,
}, header)

local close_btn = mk("TextButton", {
	Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -38, 0, 10), BackgroundTransparency = 1,
	Text = "X", Font = F_BLACK, TextSize = 13, TextColor3 = Theme.dim, ZIndex = 13, AutoButtonColor = false,
}, header)

mk("Frame", {
	Position = UDim2.new(0, 0, 0, HEADER_H - 1), Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = Theme.accent, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 12,
}, panel)

local content = mk("Frame", {
	Name = "Content", Position = UDim2.new(0, 0, 0, CONTENT_Y), Size = UDim2.new(1, 0, 1, -CONTENT_Y),
	BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 11,
}, panel)

local TABS = {
	{ id = "esp", label = "ESP" },
	{ id = "chams", label = "CHAMS" },
	{ id = "aim", label = "AIM" },
	{ id = "visuals", label = "VISUALS" },
	{ id = "motion", label = "MOTION" },
	{ id = "skins", label = "SKINS" },
	{ id = "misc", label = "MISC" },
}
local tab_buttons = {}
local Pages = {}

local function layout_panel()
	local vp = Camera.ViewportSize
	local max_w = math.max(180, vp.X - 12)
	local max_h = math.max(140, vp.Y - 12)
	-- Wide by default; height follows the viewport so the panel stays horizontal.
	local w = math.floor(clamp(vp.X * 0.90, 300, 880))
	if w > max_w then w = max_w end
	local h = math.floor(math.min(vp.Y * 0.84, w * 0.66))
	if h < 240 then h = 240 end
	if h > 600 then h = 600 end
	if h > max_h then h = max_h end
	panel.Size = UDim2.fromOffset(w, h)
	local pad_x, gap = 8, 4
	local bw = (w - pad_x * 2 - gap * (#TABS - 1)) / #TABS
	for i, btn in ipairs(tab_buttons) do
		btn.Size = UDim2.fromOffset(math.floor(bw), TABS_H)
		btn.Position = UDim2.fromOffset(math.floor(pad_x + (i - 1) * (bw + gap)), TABS_Y)
	end
end

for i, t in ipairs(TABS) do
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(88, TABS_H), Position = UDim2.fromOffset(8, TABS_Y),
		BackgroundColor3 = Theme.card, BorderSizePixel = 0, Text = t.label,
		Font = F_BLACK, TextSize = 10, TextColor3 = Theme.dim, AutoButtonColor = false, ZIndex = 12,
		TextScaled = true,
	}, panel)
	corner(b, 5)
	do
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = 11
		c.MinTextSize = 7
		c.Parent = b
	end
	tab_buttons[i] = b
end

local function add_page(id)
	local p = mk("ScrollingFrame", {
		Name = "Page_" .. id, Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 12,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.accent, ScrollBarImageTransparency = 0.35,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, Active = true,
	}, content)
	pad(p, 8, 12, 26, 10)
	vlist(p, 6)
	Pages[id] = p
	return p
end

local current_tab = nil

local function set_tab(id)
	current_tab = id
	for i, t in ipairs(TABS) do
		local active = (t.id == id)
		tab_buttons[i].BackgroundColor3 = active and Theme.accent or Theme.card
		tab_buttons[i].TextColor3 = active and C(255, 255, 255) or Theme.dim
		if Pages[t.id] then
			Pages[t.id].Visible = active
		end
	end
	local cb = State.tab_open_cb and State.tab_open_cb[id]
	if cb then
		task.spawn(cb)
	end
end

for i, t in ipairs(TABS) do
	bind(tab_buttons[i].Activated, function()
		set_tab(t.id)
	end)
end

local function toggle_panel(force)
	local show = force
	if show == nil then
		show = not panel.Visible
	end
	panel.Visible = show
	State.ui.panel_open = show
	if show then
		layout_panel()
		local vp = Camera.ViewportSize
		if panel.AnchorPoint.X == 0.5 then
			panel.Position = UDim2.fromScale(0.5, 0.5)
		else
			local ax, ay = panel.Position.X.Offset, panel.Position.Y.Offset
			panel.Position = UDim2.fromOffset(clamp(ax, -panel.AbsoluteSize.X + 60, vp.X - 60), clamp(ay, 0, vp.Y - 44))
		end
		if not current_tab then
			set_tab("esp")
		end
	end
end

bind(close_btn.Activated, function()
	toggle_panel(false)
end)

State.ui.panel = panel
State.ui.content = content
State.ui.Pages = Pages
State.ui.layout = layout_panel
State.ui.toggle = toggle_panel
State.ui.set_tab = set_tab
State.tab_open_cb = {}

--============================================================ form components
local function row_base(parent, height)
	local r = mk("Frame", {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, parent)
	corner(r, 6)
	return r
end

local function section(parent, heading)
	local f = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
	}, parent)
	mk("Frame", {
		Size = UDim2.fromOffset(3, 14), Position = UDim2.new(0, 2, 0.5, -7),
		BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
	}, f)
	mk("TextLabel", {
		Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -12, 1, 0), BackgroundTransparency = 1,
		Text = string.upper(heading), Font = F_BLACK, TextSize = 11, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	return f
end

local function toggle_row(parent, heading, subtitle, get, set)
	local r = row_base(parent, subtitle and 48 or 44)
	mk("TextLabel", {
		Position = UDim2.fromOffset(12, subtitle and 7 or 0), Size = UDim2.new(1, -78, 0, subtitle and 17 or 44), BackgroundTransparency = 1,
		Text = heading, Font = F_BOLD, TextSize = 12, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = subtitle and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
	}, r)
	if subtitle then
		mk("TextLabel", {
			Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -78, 0, 14), BackgroundTransparency = 1,
			Text = subtitle, Font = F_MONO, TextSize = 9, TextColor3 = Theme.dim,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, r)
	end
	local pill = mk("Frame", {
		Size = UDim2.fromOffset(42, 22), Position = UDim2.new(1, -52, 0.5, -11),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0,
	}, r)
	corner(pill, 11)
	local knob = mk("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 3, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C(240, 240, 244), BorderSizePixel = 0,
	}, pill)
	corner(knob, 8)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 3,
	}, r)
	local function refresh()
		local on = get() and true or false
		pill.BackgroundColor3 = on and Theme.accent or Theme.card2
		knob.Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
	end
	bind(btn.Activated, function()
		set(not get())
		refresh()
	end)
	refresh()
	State.refreshers[#State.refreshers + 1] = refresh
	return { row = r, refresh = refresh }
end

local function slider_row(parent, heading, min, max, step, get, set, fmt)
	local r = row_base(parent, 56)
	local lbl = mk("TextLabel", {
		Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -100, 0, 18), BackgroundTransparency = 1,
		Text = heading, Font = F_BOLD, TextSize = 12, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, r)
	local val = mk("TextLabel", {
		Position = UDim2.new(1, -92, 0, 5), Size = UDim2.fromOffset(80, 18), BackgroundTransparency = 1,
		Text = "", Font = F_MONO, TextSize = 11, TextColor3 = Theme.accent,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, r)
	local zone = mk("TextButton", {
		Position = UDim2.new(0, 10, 0, 28), Size = UDim2.new(1, -20, 0, 22),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	}, r)
	local track = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0,
	}, zone)
	corner(track, 3)
	local fill = mk("Frame", {
		Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
	}, track)
	corner(fill, 3)
	local knob = mk("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C(250, 250, 252), BorderSizePixel = 0, ZIndex = 4,
	}, zone)
	corner(knob, 8)
	local function refresh()
		local v = get()
		local t = clamp((v - min) / (max - min), 0, 1)
		fill.Size = UDim2.new(t, 0, 1, 0)
		knob.Position = UDim2.new(t, 0, 0.5, 0)
		val.Text = fmt and fmt(v) or tostring(v)
	end
	bind(zone.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			local function update(x)
				local zx = zone.AbsolutePosition.X
				local zw = zone.AbsoluteSize.X
				if zw <= 0 then return end
				local t = clamp((x - zx) / zw, 0, 1)
				local raw = min + (max - min) * t
				local v = math.floor(raw / step + 0.5) * step
				v = clamp(v, min, max)
				set(v)
				refresh()
			end
			State.ui.drag = { kind = "slider", input = input, update = update }
			update(input.Position.X)
		end
	end)
	refresh()
	State.refreshers[#State.refreshers + 1] = refresh
	return { row = r, refresh = refresh }
end

local function select_row(parent, heading, options, get, set)
	local r = row_base(parent, 44)
	mk("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -130, 1, 0), BackgroundTransparency = 1,
		Text = heading, Font = F_BOLD, TextSize = 12, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, r)
	local val = mk("TextButton", {
		Position = UDim2.new(1, -112, 0, 9), Size = UDim2.fromOffset(100, 26),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0, Text = "",
		Font = F_MONO, TextSize = 11, TextColor3 = Theme.accent, AutoButtonColor = false, ZIndex = 3,
	}, r)
	corner(val, 5)
	local function index_of()
		local cur = get()
		for i, o in ipairs(options) do
			if o.v == cur then return i end
		end
		return 1
	end
	local function refresh()
		val.Text = options[index_of()].l
	end
	bind(val.Activated, function()
		local i = index_of() % #options + 1
		set(options[i].v)
		refresh()
	end)
	refresh()
	State.refreshers[#State.refreshers + 1] = refresh
	return { row = r, refresh = refresh }
end

local function button_row(parent, heading, primary, onClick)
	local r = row_base(parent, 44)
	r.BackgroundColor3 = primary and Theme.accent or Theme.card2
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = heading,
		Font = F_BLACK, TextSize = 11, TextColor3 = primary and C(255, 255, 255) or Theme.text,
		AutoButtonColor = false, ZIndex = 3,
	}, r)
	bind(b.Activated, onClick)
	return r
end

--============================================================ color picker
local picker = mk("ScrollingFrame", {
	Name = "Picker", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
	BackgroundColor3 = Theme.panel, BorderSizePixel = 0, ZIndex = 40, Visible = false,
	Active = true, Interactable = true, CanvasSize = UDim2.new(0, 0, 0, 368),
	ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 2,
	ScrollBarImageColor3 = Theme.accent, ScrollBarImageTransparency = 0.3,
}, content)
local picker_state = { color = C(255, 255, 255), get = nil, set = nil }

local picker_title = mk("TextLabel", {
	Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), BackgroundTransparency = 1,
	Text = "COLOR", Font = F_BLACK, TextSize = 12, TextColor3 = Theme.text,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 41,
}, picker)

local picker_swatch = mk("Frame", {
	Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 0, 32),
	BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, ZIndex = 41,
}, picker)
corner(picker_swatch, 6)
stroke(picker_swatch, Theme.border, 1, 0.1)

local picker_list = mk("Frame", {
	Position = UDim2.fromOffset(4, 66), Size = UDim2.new(1, -8, 0, 176),
	BackgroundTransparency = 1, ZIndex = 41,
}, picker)
vlist(picker_list, 4)

local picker_sliders = {}
local function picker_apply()
	picker_swatch.BackgroundColor3 = picker_state.color
	if picker_state.set then
		picker_state.set(picker_state.color)
	end
end
local function picker_channel(get_ch, set_ch)
	local function get()
		local ch = get_ch(picker_state.color)
		return math.floor(ch * 255 + 0.5)
	end
	local function set(v)
		picker_state.color = set_ch(picker_state.color, clamp(v, 0, 255) / 255)
		picker_apply()
	end
	return get, set
end
local channels = {
	{ "RED", function(c) return c.R end, function(c, v) return Color3.new(v, c.G, c.B) end },
	{ "GREEN", function(c) return c.G end, function(c, v) return Color3.new(c.R, v, c.B) end },
	{ "BLUE", function(c) return c.B end, function(c, v) return Color3.new(c.R, c.G, v) end },
}
for i, ch in ipairs(channels) do
	local g, s = picker_channel(ch[2], ch[3])
	local sl = slider_row(picker_list, ch[1], 0, 255, 1, g, s, function(v) return tostring(math.floor(v)) end)
	picker_sliders[i] = sl
end

local PRESETS = {
	C(214, 23, 38), C(255, 255, 255), C(190, 190, 200), C(70, 70, 80),
	C(46, 204, 113), C(0, 230, 230), C(59, 130, 246), C(139, 92, 246),
	C(236, 72, 153), C(255, 140, 0), C(250, 220, 40), C(0, 0, 0),
}
local presets_frame = mk("Frame", {
	Position = UDim2.fromOffset(12, 248), Size = UDim2.new(1, -24, 0, 66),
	BackgroundTransparency = 1, ZIndex = 41,
}, picker)
local preset_grid = Instance.new("UIGridLayout")
preset_grid.CellSize = UDim2.new(1 / 6, -5, 0, 30)
preset_grid.CellPadding = UDim2.new(0, 6, 0, 6)
preset_grid.SortOrder = Enum.SortOrder.LayoutOrder
preset_grid.Parent = presets_frame
for i, col in ipairs(PRESETS) do
	local sw = mk("TextButton", {
		BackgroundColor3 = col, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 42,
		LayoutOrder = i,
	}, presets_frame)
	corner(sw, 5)
	stroke(sw, C(255, 255, 255), 1, 0.75)
	bind(sw.Activated, function()
		picker_state.color = col
		picker_apply()
		for _, sl in ipairs(picker_sliders) do
			sl.refresh()
		end
	end)
end

local picker_done = mk("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 322),
	Size = UDim2.fromOffset(170, 36), BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
	Text = "DONE", Font = F_BLACK, TextSize = 11, TextColor3 = C(255, 255, 255),
	AutoButtonColor = false, ZIndex = 42,
}, picker)
corner(picker_done, 6)
bind(picker_done.Activated, function()
	picker.Visible = false
end)

local function open_picker(heading, get, set)
	local c = get()
	picker_state.color = Color3.new(c.R, c.G, c.B)
	picker_state.get = get
	picker_state.set = set
	picker_title.Text = "COLOR // " .. string.upper(heading)
	picker_swatch.BackgroundColor3 = picker_state.color
	for _, sl in ipairs(picker_sliders) do
		sl.refresh()
	end
	picker.Visible = true
end

local function color_row(parent, heading, get, set)
	local r = row_base(parent, 44)
	mk("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1,
		Text = heading, Font = F_BOLD, TextSize = 12, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, r)
	local sw = mk("Frame", {
		Position = UDim2.new(1, -62, 0, 9), Size = UDim2.fromOffset(52, 26),
		BackgroundColor3 = get(), BorderSizePixel = 0,
	}, r)
	corner(sw, 5)
	stroke(sw, C(255, 255, 255), 1, 0.45)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	}, r)
	local function refresh()
		sw.BackgroundColor3 = get()
	end
	local function wrapped_set(c)
		set(c)
		refresh()
	end
	bind(btn.Activated, function()
		open_picker(heading, get, wrapped_set)
	end)
	State.refreshers[#State.refreshers + 1] = refresh
	return { row = r, refresh = refresh }
end

local function text_row(parent, placeholder, get, set, on_clear)
	local r = row_base(parent, 44)
	local box = mk("TextBox", {
		Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -58, 0, 28),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0, Text = get() or "",
		PlaceholderText = placeholder, PlaceholderColor3 = Theme.dim, TextColor3 = Theme.text,
		Font = F_MONO, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = false, ZIndex = 3,
	}, r)
	corner(box, 5)
	pad(box, 0, 8, 0, 8)
	local x = mk("TextButton", {
		Position = UDim2.new(1, -44, 0, 8), Size = UDim2.fromOffset(34, 28),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0, Text = "X",
		Font = F_BLACK, TextSize = 11, TextColor3 = Theme.dim, AutoButtonColor = false, ZIndex = 3,
	}, r)
	corner(x, 5)
	bind(box.FocusLost, function()
		local txt = box.Text or ""
		set(txt)
		if on_clear then on_clear(txt) end
	end)
	bind(x.Activated, function()
		box.Text = ""
		set("")
		if on_clear then on_clear("") end
	end)
	return { row = r, box = box }
end

--============================================================ drag system
bind(UserInputService.InputChanged, function(input)
	local d = State.ui.drag
	if not d then return end
	local ut = input.UserInputType
	if d.kind == "slider" then
		if ut == Enum.UserInputType.MouseMovement then
			d.update(UserInputService:GetMouseLocation().X)
		elseif input == d.input then
			d.update(input.Position.X)
		end
		return
	end
	local is_mouse = (ut == Enum.UserInputType.MouseMovement)
	if not (is_mouse or input == d.input) then return end
	local px, py
	if is_mouse then
		local ml = UserInputService:GetMouseLocation()
		px, py = ml.X, ml.Y
	else
		px, py = input.Position.X, input.Position.Y
	end
	local vp = Camera.ViewportSize
	d.moved = d.moved + math.abs(px - d.lx) + math.abs(py - d.ly)
	d.lx, d.ly = px, py
	local nx, ny = px - d.dx, py - d.dy
	if d.kind == "fab" then
		if State.ui.fab then
			nx = clamp(nx, 0, vp.X - 54)
			ny = clamp(ny, 0, vp.Y - 54)
			State.ui.fab.Position = UDim2.fromOffset(nx, ny)
		end
	elseif d.kind == "panel" then
		local ps = panel.AbsoluteSize
		nx = clamp(nx, -ps.X + 60, vp.X - 60)
		ny = clamp(ny, 0, vp.Y - 44)
		panel.Position = UDim2.fromOffset(nx, ny)
	end
end)

bind(UserInputService.InputEnded, function(input)
	local d = State.ui.drag
	if not d then return end
	if d.kind == "slider" then
		if input == d.input or (d.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
			State.ui.drag = nil
		end
		return
	end
	if input == d.input or (d.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
		State.ui.drag = nil
		if d.kind == "fab" and d.moved < 12 then
			toggle_panel()
		end
	end
end)

bind(header.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		local ap = panel.AbsolutePosition
		if panel.AnchorPoint.X ~= 0 then
			panel.AnchorPoint = Vector2.new(0, 0)
			panel.Position = UDim2.fromOffset(ap.X, ap.Y)
		end
		State.ui.drag = {
			kind = "panel", input = input,
			dx = input.Position.X - ap.X, dy = input.Position.Y - ap.Y,
			lx = input.Position.X, ly = input.Position.Y, moved = 0,
		}
	end
end)

bind(Camera:GetPropertyChangedSignal("ViewportSize"), function()
	if panel.Visible then
		layout_panel()
	end
end)

--============================================================ floating button
local fab = mk("TextButton", {
	Name = "Fab", Size = UDim2.fromOffset(54, 54), Position = UDim2.new(1, -66, 0.55, 0),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.accent, BorderSizePixel = 0,
	Text = "", AutoButtonColor = false, ZIndex = 20, Visible = false, ClipsDescendants = false,
}, gui)
corner(fab, 27)
stroke(fab, C(255, 255, 255), 2, 0.3)
local fab_icon = umbrella_icon(fab, 42, 21)
State.ui.fab = fab

local aim_touch_button = mk("TextButton", {
	Name = "AimTouch", Size = UDim2.fromOffset(64, 64), Position = UDim2.new(1, -90, 0.5, -90),
	BackgroundColor3 = Theme.panel, BackgroundTransparency = 0.15, BorderSizePixel = 0,
	Text = "AIM", Font = F_BLACK, TextSize = 14, TextColor3 = Theme.text,
	AutoButtonColor = false, Visible = false, ZIndex = 22,
}, gui)
corner(aim_touch_button, 32)
local aim_touch_stroke = stroke(aim_touch_button, Theme.accent, 2, 0.1)
local held_aim_input
bind(aim_touch_button.InputBegan, function(input)
	if not held_aim_input and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		held_aim_input = input
		State.aim_touch = true
	end
end)
bind(UserInputService.InputEnded, function(input)
	if input == held_aim_input then
		held_aim_input = nil
		State.aim_touch = false
	end
end)
bind(UserInputService.WindowFocusReleased, function()
	held_aim_input = nil
	State.aim_touch = false
	State.ui.drag = nil
end)

-- Floating FLING button: the mobile-friendly way to trigger a fling without
-- touching an enemy (works together with the tapped/key modes of cfg.fling).
local fling_button = mk("TextButton", {
	Name = "FlingTouch", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(66, 66),
	Position = UDim2.new(0, 84, 1, -112), BackgroundColor3 = Theme.panel, BackgroundTransparency = 0.12,
	BorderSizePixel = 0, Text = "FLING", Font = F_BLACK, TextSize = 12, TextColor3 = Theme.text,
	AutoButtonColor = false, Visible = false, ZIndex = 22,
}, gui)
corner(fling_button, 33)
stroke(fling_button, Theme.accent, 2, 0.1)
bind(fling_button.Activated, function()
	local ok, res = pcall(function()
		if State.game and State.game.fling_nearest then
			return State.game.fling_nearest()
		end
		return false
	end)
	if State.toast then
		State.toast((ok and res) and "fling!" or "fling: no target in radius")
	end
end)
State.ui.fling_button = fling_button

function State.animate_brand(dt)
	fab_icon.Rotation = (fab_icon.Rotation + dt * 35) % 360
	local show = cfg.aim.enabled and cfg.aim.mode == "Touch Hold"
	aim_touch_button.Visible = show
	if not show then held_aim_input = nil; State.aim_touch = false end
	aim_touch_stroke.Color = State.aim_touch and Theme.good or Theme.accent
	fling_button.Visible = cfg.fling.enabled and (cfg.fling.mode == "Button" or cfg.fling.mode == "Both")
end

bind(fab.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		local ap = fab.AbsolutePosition
		fab.AnchorPoint = Vector2.new(0, 0)
		fab.Position = UDim2.fromOffset(ap.X, ap.Y)
		State.ui.drag = {
			kind = "fab", input = input,
			dx = input.Position.X - ap.X, dy = input.Position.Y - ap.Y,
			lx = input.Position.X, ly = input.Position.Y, moved = 0,
		}
	end
end)

--============================================================ crosshair + watermark
local crosshair = mk("Frame", {
	Name = "Crosshair", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, BorderSizePixel = 0,
	Visible = false, Active = false, Interactable = false, ZIndex = 4,
}, gui)
local cross_parts = {
	mk("Frame", { Position = UDim2.fromOffset(11, 0), Size = UDim2.fromOffset(2, 7), BorderSizePixel = 0, ZIndex = 4 }, crosshair),
	mk("Frame", { Position = UDim2.fromOffset(11, 17), Size = UDim2.fromOffset(2, 7), BorderSizePixel = 0, ZIndex = 4 }, crosshair),
	mk("Frame", { Position = UDim2.fromOffset(0, 11), Size = UDim2.fromOffset(7, 2), BorderSizePixel = 0, ZIndex = 4 }, crosshair),
	mk("Frame", { Position = UDim2.fromOffset(17, 11), Size = UDim2.fromOffset(7, 2), BorderSizePixel = 0, ZIndex = 4 }, crosshair),
}
local cross_dot = mk("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0, ZIndex = 5 }, crosshair)
corner(cross_dot, 2)
State.ui.crosshair = crosshair

function State.update_crosshair()
	local on = cfg.visuals.crosshair and true or false
	crosshair.Visible = on
	if on then
		for i = 1, #cross_parts do
			cross_parts[i].BackgroundColor3 = cfg.visuals.crosshair_color
		end
		cross_dot.BackgroundColor3 = cfg.visuals.crosshair_color
	end
end

local watermark = mk("Frame", {
	Name = "Watermark", Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(360, 24),
	BackgroundColor3 = Theme.panel, BackgroundTransparency = 0.12, BorderSizePixel = 0,
	Visible = false, Active = false, ZIndex = 30,
}, gui)
corner(watermark, 5)
stroke(watermark, Theme.accent, 1, 0.3)
mk("Frame", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(3, 14), BackgroundColor3 = Theme.accent, BorderSizePixel = 0, ZIndex = 31 }, watermark)
local wm_label = mk("TextLabel", {
	Position = UDim2.fromOffset(15, 0), Size = UDim2.new(1, -20, 1, 0), BackgroundTransparency = 1,
	Text = "", Font = F_MONO, TextSize = 11, TextColor3 = Theme.text,
	TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 31,
}, watermark)
State.ui.watermark = watermark
State.ui.watermark_label = wm_label

function State.update_hud()
	local on = {}
	if cfg.esp.enabled then on[#on + 1] = "ESP" end
	if cfg.chams.enemies then on[#on + 1] = "CHAMS" end
	if cfg.chams.self_chams then on[#on + 1] = "SELF" end
	if cfg.aim.enabled then on[#on + 1] = "AIM" end
	if cfg.silent.enabled then on[#on + 1] = "SILENT" end
	if cfg.trigger.enabled then on[#on + 1] = "TRIG" end
	if cfg.visuals.colliders then on[#on + 1] = "COLLIDERS" end
	if cfg.fling.enabled then on[#on + 1] = "FLING" end
	if cfg.antifling.enabled then on[#on + 1] = "ANTI-FLING" end
	if cfg.spin.enabled then on[#on + 1] = "SPIN" end
	if cfg.spin.orbit then on[#on + 1] = "ORBIT" end
	if cfg.skin.enabled then on[#on + 1] = "SKINS" end
	local mods = #on > 0 and table.concat(on, " · ") or "IDLE"
	local fps = math.floor((State.fps or 60) + 0.5)
	local vp = Camera.ViewportSize
	local w = math.min(math.max(200, vp.X - 24), 520)
	watermark.Size = UDim2.fromOffset(w, 24)
	wm_label.Text = string.format("UMBRELLA %s // %d FPS // %s", PANEL_VER, fps, mods)
	watermark.Visible = cfg.hud.enabled and true or false
	header_stats.Text = string.format("%d FPS // %s", fps, State.hook_ok and "HOOK OK" or "HOOK --")
end

--============================================================ splash
local function show_splash()
	local splash = mk("Frame", {
		Name = "Splash", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = Theme.bg, BorderSizePixel = 0, ZIndex = 100, Active = true,
	}, gui)

	local holder = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(280, 220), BackgroundTransparency = 1, ZIndex = 101,
	}, splash)

	local oct = mk("Frame", {
		Size = UDim2.fromOffset(92, 92), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, ZIndex = 102,
	}, holder)
	for i = 0, 1 do
		local sq = mk("Frame", {
			Size = UDim2.fromOffset(70, 70), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1, Rotation = i * 45, ZIndex = 102,
		}, oct)
		corner(sq, 5)
		stroke(sq, Theme.accent, 2, 0.15)
	end
	local spin = umbrella_icon(oct, 64, 103)

	mk("TextLabel", {
		Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1,
		Text = "UMBRELLA CORPORATION", Font = F_BLACK, TextSize = 18, TextColor3 = Theme.text, ZIndex = 102,
	}, holder)
	mk("TextLabel", {
		Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
		Text = "MM2 // MOBILE DIVISION // " .. PANEL_VER, Font = F_MONO, TextSize = 10, TextColor3 = Theme.dim, ZIndex = 102,
	}, holder)
	local bar_bg = mk("Frame", {
		Position = UDim2.fromOffset(30, 172), Size = UDim2.fromOffset(180, 4),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0, ZIndex = 102,
	}, holder)
	corner(bar_bg, 2)
	local bar = mk("Frame", {
		Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.accent, BorderSizePixel = 0, ZIndex = 103,
	}, bar_bg)
	corner(bar, 2)
	local status = mk("TextLabel", {
		Position = UDim2.fromOffset(0, 184), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
		Text = "INITIALIZING...", Font = F_MONO, TextSize = 9, TextColor3 = Theme.dim, ZIndex = 102,
	}, holder)

	TweenService:Create(bar, TweenInfo.new(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 1, 0) }):Play()
	task.delay(1.1, function()
		if splash.Parent then
			status.Text = "LOADING MODULES..."
		end
	end)

	local finished = false
	local function finish()
		if finished then return end
		finished = true
		if splash.Parent then
			TweenService:Create(splash, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(holder, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			for _, d in ipairs(holder:GetDescendants()) do
				if d:IsA("TextLabel") then
					TweenService:Create(d, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
				elseif d:IsA("UIStroke") then
					TweenService:Create(d, TweenInfo.new(0.25), { Transparency = 1 }):Play()
				elseif d:IsA("Frame") then
					TweenService:Create(d, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
				end
			end
			task.delay(0.4, function()
				if splash then splash:Destroy() end
			end)
		end
		fab.Visible = true
		toggle_panel(true)
	end

	task.delay(1.9, finish)
	bind(splash.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			finish()
		end
	end)

	task.spawn(function()
		local rot = 0
		local oct_rot = 0
		while splash.Parent and not finished do
			rot = (rot + 4) % 360
			oct_rot = (oct_rot - 0.8) % 360
			spin.Rotation = rot
			oct.Rotation = oct_rot
			task.wait(0.016)
		end
		spin.Rotation = 0
		oct.Rotation = 0
	end)
end

State.ui.open_picker = open_picker
State.build_splash = show_splash

--============================================================ game glue
local Game = {}
State.game = Game

--============================================================ roles
local function refresh_roles()
	if not State.roles_ok or not State.crc then return end
	pcall(function()
		if State.crc.GetLatestPlayerData then
			local data = State.crc:GetLatestPlayerData()
			if type(data) == "table" then
				State.crc.PlayerData = data
			end
		end
	end)
end

local function init_roles()
	local ok, crc = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Modules", 5):WaitForChild("CurrentRoundClient", 5))
	end)
	if ok and type(crc) == "table" then
		State.crc = crc
		State.roles_ok = true
	end
end

init_roles()
bind(LocalPlayer.CharacterAdded, function()
	task.delay(2, refresh_roles)
end)
task.spawn(function()
	local tries = 0
	while not State.unloaded and not State.roles_ok and tries < 25 do
		task.wait(1.5)
		tries = tries + 1
		init_roles()
	end
end)

local function role_of(plr)
	local crc = State.crc
	if not crc then return nil, false end
	local ok, d = pcall(function()
		return crc.PlayerData[plr.Name]
	end)
	if ok and type(d) == "table" then
		return d.Role, d.Dead == true
	end
	return nil, false
end

local function team_of(role)
	if role == nil then return nil end
	if role == "Innocent" or role == "Sheriff" or role == "Hero" then
		return "Innocent"
	end
	return role
end

local function is_teammate(plr, role)
	local my_role = role_of(LocalPlayer)
	if my_role == nil or role == nil then
		return false
	end
	return team_of(my_role) == team_of(role)
end

Game.role_of = role_of
Game.is_teammate = is_teammate

--============================================================ aiming
local function part_point(char, mode)
	local use = mode
	if use == "Random" then
		if math.random() < 0.5 then
			use = "Head"
		else
			use = "Torso"
		end
	end
	local part
	if use == "Head" then
		part = char:FindFirstChild("Head")
	else
		part = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
	end
	if not part or not part:IsA("BasePart") then
		return nil
	end
	return part.Position + Vector3.new(0, part.Size.Y * 0.12, 0)
end

local function has_los(char, target_pos)
	local cam = Camera
	local origin = cam.CFrame.Position
	if not origin then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filter = { char }
	local lpchar = LocalPlayer.Character
	if lpchar then
		filter[#filter + 1] = lpchar
	end
	params.FilterDescendantsInstances = filter
	params.IgnoreWater = true
	local ok, hit = pcall(function()
		return Workspace:Raycast(origin, target_pos - origin, params)
	end)
	if not ok then return true end
	if hit and hit.Instance and hit.Instance.Transparency < 0.95 then
		return false
	end
	return true
end

function Game.pick_target(acfg)
	local cam = Camera
	local vp = cam.ViewportSize
	local cx, cy = vp.X * 0.5, vp.Y * 0.5
	local best_plr, best_pos, best_d = nil, nil, acfg.fov + 1
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hum and hum.Health > 0 then
				local role, dead = role_of(plr)
				local skip = dead
				if not skip and acfg.team_check and is_teammate(plr, role) then
					skip = true
				end
				if not skip then
					local pos = part_point(char, acfg.part)
					if pos then
						local sp, _ = cam:WorldToViewportPoint(pos)
						if sp.Z > 0 then
							local dx, dy = sp.X - cx, sp.Y - cy
							local d = math.sqrt(dx * dx + dy * dy)
							if d <= acfg.fov and d < best_d then
								if (not acfg.wall_check) or has_los(char, pos) then
									best_plr, best_pos, best_d = plr, pos, d
								end
							end
						end
					end
				end
			end
		end
	end
	return best_plr, best_pos
end

local function aim_key_active()
	local mode = cfg.aim.mode
	if mode == "Touch Hold" then
		return State.aim_touch
	elseif mode == "RMB" then
		return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	elseif mode == "Key E" then
		return UserInputService:IsKeyDown(Enum.KeyCode.E)
	end
	return true
end
Game.aim_key_active = aim_key_active

--============================================================ weapon service hooks
local function setup_hooks()
	local ok_inst, svc_inst = pcall(function()
		return ReplicatedStorage:WaitForChild("ClientServices", 5):WaitForChild("WeaponService", 5)
	end)
	if not (ok_inst and svc_inst) then return end
	local ok, svc = pcall(function()
		return require(svc_inst)
	end)
	if not (ok and type(svc) == "table") then return end
	State.weapon_instance = svc_inst
	State.weapon_service = svc
	local orig_gmt = svc.GetMouseTargetCFrame
	local orig_gtp = svc.GetTargetPosition
	if type(orig_gmt) ~= "function" or type(orig_gtp) ~= "function" then
		return
	end
	State.orig_gmt = orig_gmt
	State.orig_gtp = orig_gtp

	svc.GetMouseTargetCFrame = function(self, ...)
		local args = { ... }
		local nargs = select("#", ...)
		local ok2, res = pcall(function()
			if State.trigger_pos and State.clock <= State.trigger_until then
				return CFrame.new(State.trigger_pos)
			end
			if cfg.silent.enabled then
				local _, pos = Game.pick_target(cfg.silent)
				if pos then
					State.last_silent = pos
					return CFrame.new(pos)
				end
			end
			if State.aim_active and cfg.aim.enabled then
				local vp = Camera.ViewportSize
				local ok3, cf = pcall(orig_gtp, self, vp.X * 0.5, vp.Y * 0.5)
				if ok3 and cf then
					return cf
				end
			end
			return orig_gmt(self, table.unpack(args, 1, nargs))
		end)
		if ok2 and res ~= nil then
			return res
		end
		return orig_gmt(self, table.unpack(args, 1, nargs))
	end

	svc.GetTargetPosition = function(self, x, y, ...)
		local args = { ... }
		local nargs = select("#", ...)
		local ok2, res = pcall(function()
			if State.trigger_pos and State.clock <= State.trigger_until then
				return CFrame.new(State.trigger_pos)
			end
			if cfg.silent.enabled and cfg.silent.knife then
				local _, pos = Game.pick_target(cfg.silent)
				if pos then
					State.last_silent = pos
					return CFrame.new(pos)
				end
			end
			return orig_gtp(self, x, y, table.unpack(args, 1, nargs))
		end)
		if ok2 and res ~= nil then
			return res
		end
		return orig_gtp(self, x, y, table.unpack(args, 1, nargs))
	end
	State.hook_ok = (svc.GetMouseTargetCFrame ~= orig_gmt) and (svc.GetTargetPosition ~= orig_gtp)
end
setup_hooks()

function Game.restore_hooks()
	local svc = State.weapon_service
	if not svc then return end
	pcall(function()
		if State.orig_gmt then svc.GetMouseTargetCFrame = State.orig_gmt end
		if State.orig_gtp then svc.GetTargetPosition = State.orig_gtp end
	end)
end

--============================================================ bullet tracers
local tracer_pool = {}

local function spawn_tracer(from_world, to_world, color)
	if not cfg.visuals.tracers then return end
	local cam = Camera
	local sp1, _ = cam:WorldToViewportPoint(from_world)
	local sp2, _ = cam:WorldToViewportPoint(to_world)
	if sp1.Z <= 0 or sp2.Z <= 0 then return end
	local dx, dy = sp2.X - sp1.X, sp2.Y - sp1.Y
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 2 or len > 12000 then return end
	local slot = nil
	for i = 1, #tracer_pool do
		local t = tracer_pool[i]
		if not t.busy then
			slot = t
			break
		end
	end
	if not slot then
		if #tracer_pool >= 32 then return end
		local f = mk("Frame", {
			BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, BackgroundTransparency = 1,
			Visible = false, Active = false, Interactable = false, ZIndex = 2,
		}, tracer_layer)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		slot = { frame = f, busy = false, t = 0, life = 0.28 }
		tracer_pool[#tracer_pool + 1] = slot
	end
	slot.busy = true
	slot.t = 0
	slot.life = 0.28
	slot.from_world = from_world
	slot.to_world = to_world
	local f = slot.frame
	f.Visible = true
	f.BackgroundColor3 = color or cfg.visuals.tracer_color
	f.BackgroundTransparency = 0
	f.Size = UDim2.fromOffset(len, 2)
	f.Position = UDim2.fromOffset((sp1.X + sp2.X) * 0.5, (sp1.Y + sp2.Y) * 0.5)
	f.Rotation = math.deg(math.atan2(dy, dx))
end

local function update_tracers(dt)
	for i = 1, #tracer_pool do
		local s = tracer_pool[i]
		if s.busy then
			s.t = s.t + dt
			local a = s.t / s.life
			if a >= 1 or not cfg.visuals.tracers then
				s.busy = false
				s.frame.Visible = false
			else
				s.frame.BackgroundTransparency = a
				local p1 = Camera:WorldToViewportPoint(s.from_world)
				local p2 = Camera:WorldToViewportPoint(s.to_world)
				s.frame.Visible = p1.Z > 0 and p2.Z > 0
				if s.frame.Visible then
					local dx, dy = p2.X - p1.X, p2.Y - p1.Y
					s.frame.Position = UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5)
					s.frame.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 2)
					s.frame.Rotation = math.deg(math.atan2(dy, dx))
				end
			end
		end
	end
end

local function resolve_pos(v)
	if typeof(v) == "Vector3" then
		return v
	end
	if typeof(v) == "Instance" then
		if v:IsA("BasePart") then
			return v.Position
		end
		if v:IsA("Attachment") then
			return v.WorldPosition
		end
	end
	return nil
end

local function hook_shot_events()
	local svc = State.weapon_service
	local inst = State.weapon_instance
	if not svc then return end
	task.spawn(function()
		pcall(function()
			local gf = inst and (inst:FindFirstChild("GunFired") or inst:WaitForChild("GunFired", 8))
			if gf and gf:IsA("RemoteEvent") then
				bind(gf.OnClientEvent, function(_a, b, c, _d)
					local pb = resolve_pos(b)
					local pc = resolve_pos(c)
					if pb and pc then
						spawn_tracer(pb, pc, cfg.visuals.tracer_color)
					end
				end)
			end
		end)
		pcall(function()
			local kt = svc.KnifeThrown
			if kt and kt.Event then
				bind(kt.Event, function()
					if cfg.silent.enabled and cfg.silent.knife and State.last_silent then
						local char = LocalPlayer.Character
						local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
						if hand then
							spawn_tracer(hand.Position, State.last_silent, cfg.visuals.tracer_color)
						end
						State.last_silent = nil
					end
				end)
			end
		end)
	end)
end
hook_shot_events()

--============================================================ chams
local function set_highlight(adornee, style)
	local h = State.hl[adornee]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.Name = "_UC_HL"
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Parent = adornee
		State.hl[adornee] = h
	end
	h.Adornee = adornee
	h.FillColor = style.fill
	h.OutlineColor = style.outline
	h.FillTransparency = style.fill_trans
	h.OutlineTransparency = style.outline_trans
	if style.through then
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	else
		h.DepthMode = Enum.HighlightDepthMode.Occluded
	end
	h.Enabled = true
end

local HAND_PARTS = { "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "Left Arm", "Right Arm" }

local function refresh_highlights()
	local wanted = {}
	if cfg.chams.enemies then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char and hum and hum.Health > 0 then
					local _, dead = role_of(plr)
					if not dead then
						wanted[char] = {
							fill = cfg.chams.enemy_fill,
							outline = cfg.chams.enemy_outline,
							fill_trans = cfg.chams.fill_trans,
							outline_trans = cfg.chams.outline_trans,
							through = cfg.chams.through_walls,
						}
					end
				end
			end
		end
	end
	local lpchar = LocalPlayer.Character
	if cfg.chams.self_chams and lpchar and lpchar:IsA("Model") then
		wanted[lpchar] = {
			fill = cfg.chams.self_fill,
			outline = cfg.chams.self_outline,
			fill_trans = cfg.chams.fill_trans,
			outline_trans = cfg.chams.outline_trans,
			through = cfg.chams.through_walls,
		}
	end
	if cfg.chams.hands and lpchar then
		for i = 1, #HAND_PARTS do
			local p = lpchar:FindFirstChild(HAND_PARTS[i])
			if p and p:IsA("BasePart") then
				wanted[p] = {
					fill = cfg.chams.hands_color,
					outline = cfg.chams.hands_color,
					fill_trans = 0.35,
					outline_trans = 0.0,
					through = cfg.chams.through_walls,
				}
			end
		end
	end
	if cfg.chams.weapon and lpchar then
		local handles = {}
		local function add_tool_parts(container)
			if not container then return end
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") then
					local handle = tool:FindFirstChild("Handle")
					if handle and handle:IsA("BasePart") then
						handles[#handles + 1] = handle
					end
				end
			end
		end
		add_tool_parts(lpchar)
		add_tool_parts(LocalPlayer:FindFirstChildOfClass("Backpack"))
		local ref = lpchar:FindFirstChild("HumanoidRootPart") or lpchar:FindFirstChild("Head")
		local ref_pos = ref and ref.Position
		if ref_pos then
			for _, inst in ipairs(Workspace:GetChildren()) do
				if inst:IsA("BasePart") and inst.Name == "Handle" and (inst:IsA("MeshPart") or inst:FindFirstChild("Mesh") or inst:FindFirstChildWhichIsA("SpecialMesh")) then
					if (inst.Position - ref_pos).Magnitude < 14 then
						handles[#handles + 1] = inst
					end
				end
			end
		end
		local ps = LocalPlayer:FindFirstChild("PlayerScripts")
		local thv = ps and ps:FindFirstChild("ToolHandleVisuals")
		if thv then
			for _, inst in ipairs(thv:GetChildren()) do
				if inst:IsA("BasePart") then
					handles[#handles + 1] = inst
				end
			end
		end
		for i = 1, #handles do
			wanted[handles[i]] = {
				fill = cfg.chams.weapon_color,
				outline = cfg.chams.weapon_color,
				fill_trans = 0.35,
				outline_trans = 0.0,
				through = cfg.chams.through_walls,
			}
		end
	end
	for adornee, style in pairs(wanted) do
		local ok = pcall(set_highlight, adornee, style)
		if not ok then
			State.hl[adornee] = nil
		end
	end
	for adornee, h in pairs(State.hl) do
		if h and h.Parent and not wanted[adornee] then
			h.Enabled = false
		end
	end
end

local function clear_highlights()
	for adornee, h in pairs(State.hl) do
		if h then
			pcall(function()
				h.Enabled = false
				h:Destroy()
			end)
		end
		State.hl[adornee] = nil
	end
end
State.refresh_highlights = refresh_highlights
State.clear_highlights = clear_highlights

--============================================================ lighting
local lighting_orig = nil

local function capture_lighting()
	if lighting_orig then return end
	lighting_orig = {
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		Brightness = Lighting.Brightness,
		ClockTime = Lighting.ClockTime,
		GlobalShadows = Lighting.GlobalShadows,
		EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
		FogColor = Lighting.FogColor,
	}
end

local function apply_lighting()
	capture_lighting()
	local o = lighting_orig
	if cfg.visuals.fullbright then
		Lighting.Brightness = 3
		Lighting.ClockTime = 14
		Lighting.Ambient = cfg.visuals.fb_color
		Lighting.OutdoorAmbient = cfg.visuals.fb_color
		Lighting.GlobalShadows = false
		Lighting.EnvironmentDiffuseScale = 1
		Lighting.EnvironmentSpecularScale = 1
	else
		Lighting.Ambient = o.Ambient
		Lighting.OutdoorAmbient = o.OutdoorAmbient
		Lighting.Brightness = o.Brightness
		Lighting.ClockTime = o.ClockTime
		Lighting.GlobalShadows = o.GlobalShadows
		Lighting.EnvironmentDiffuseScale = o.EnvironmentDiffuseScale
		Lighting.EnvironmentSpecularScale = o.EnvironmentSpecularScale
	end
	if cfg.visuals.fog then
		Lighting.FogStart = cfg.visuals.fog_start
		Lighting.FogEnd = cfg.visuals.fog_end
		Lighting.FogColor = cfg.visuals.fog_color
	else
		Lighting.FogStart = o.FogStart
		Lighting.FogEnd = o.FogEnd
		Lighting.FogColor = o.FogColor
	end
end
State.apply_lighting = apply_lighting

--============================================================ colliders
-- Wireframe rendering: SelectionBox draws true 3D edge outlines around each
-- collision part (LineThickness is in studs, default 0.15).
local collider_pool = {}

local function safe_prop(inst, prop, val)
	pcall(function()
		inst[prop] = val
	end)
end

local function update_colliders()
	if not cfg.visuals.colliders then
		for i = 1, #collider_pool do
			local ad = collider_pool[i]
			if ad.Adornee ~= nil then
				ad.Adornee = nil
			end
			ad.Visible = false
		end
		return
	end
	-- Anchor the scan on the local character, not the camera: on mobile the
	-- third-person camera can sit far behind the player and would otherwise
	-- fill the pool with geometry that is nowhere near the body.
	local origin = Camera.CFrame.Position
	local lpchar = LocalPlayer.Character
	local root = lpchar and (lpchar:FindFirstChild("HumanoidRootPart") or lpchar:FindFirstChild("Head"))
	if root and root:IsA("BasePart") then
		origin = root.Position
	end
	local range = cfg.visuals.collider_range
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	local filter = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			filter[#filter + 1] = plr.Character
		end
	end
	op.FilterDescendantsInstances = filter
	op.MaxParts = 500
	local ok, parts = pcall(function()
		return Workspace:GetPartBoundsInRadius(origin, range, op)
	end)
	if not ok or not parts then return end
	local list = {}
	for i = 1, #parts do
		local part = parts[i]
		-- no transparency filter: invisible walls are exactly what we want to see
		if part:IsA("BasePart") and part.CanCollide and part.Size.Magnitude > 0.2 then
			local d = (part.Position - origin).Magnitude
			if d <= range then
				list[#list + 1] = { part = part, d = d }
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local maxn = math.min(#list, cfg.visuals.collider_max)
	for i = 1, maxn do
		local ad = collider_pool[i]
		if not ad then
			ad = Instance.new("SelectionBox")
			ad.Name = "_UC_Collider"
			ad.Parent = Workspace
			safe_prop(ad, "LineThickness", 0.15)
			collider_pool[i] = ad
		end
		ad.Adornee = list[i].part
		ad.Visible = true
		safe_prop(ad, "Color3", cfg.visuals.collider_color)
		safe_prop(ad, "AlwaysOnTop", cfg.visuals.colliders_top)
	end
	for i = maxn + 1, #collider_pool do
		local ad = collider_pool[i]
		ad.Adornee = nil
		ad.Visible = false
	end
end

local function clear_colliders()
	for i = 1, #collider_pool do
		pcall(function()
			collider_pool[i].Adornee = nil
			collider_pool[i]:Destroy()
		end)
	end
	collider_pool = {}
end

--============================================================ esp
local ESP_BONES = 15

local function new_esp_frame()
	return mk("Frame", {
		BackgroundColor3 = C(255, 255, 255), BorderSizePixel = 0, BackgroundTransparency = 1,
		Visible = false, Active = false, Interactable = false, ZIndex = 1,
	}, esp_layer)
end

local function new_esp_label()
	return mk("TextLabel", {
		BackgroundTransparency = 1, Text = "", Font = F_BOLD, TextSize = 12, TextColor3 = C(255, 255, 255),
		TextStrokeColor3 = C(0, 0, 0), TextStrokeTransparency = 0.1, Visible = false,
		Active = false, Interactable = false, ZIndex = 2, TextXAlignment = Enum.TextXAlignment.Center,
	}, esp_layer)
end

local function ensure_esp_obj(plr)
	local o = State.esp_objects[plr]
	if o then return o end
	o = { bones = {} }
	o.box = new_esp_frame()
	o.stroke = Instance.new("UIStroke")
	o.stroke.Thickness = 1.5
	o.stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	o.stroke.Parent = o.box
	o.hp_bg = new_esp_frame()
	o.hp_fill = new_esp_frame()
	o.name = new_esp_label()
	o.info = new_esp_label()
	o.info.Font = F_MONO
	o.info.TextSize = 10
	o.head_circle = new_esp_frame()
	o.head_circle.Name = "HeadCircle"
	o.head_circle.AnchorPoint = Vector2.new(0.5, 0.5)
	o.head_circle.ZIndex = 2
	local hc = Instance.new("UICorner")
	hc.CornerRadius = UDim.new(1, 0)
	hc.Parent = o.head_circle
	o.head_stroke = Instance.new("UIStroke")
	o.head_stroke.Thickness = 1.75
	o.head_stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	o.head_stroke.Parent = o.head_circle
	o.tracer = new_esp_frame()
	o.tracer.AnchorPoint = Vector2.new(0.5, 0.5)
	for i = 1, ESP_BONES do
		local b = new_esp_frame()
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		o.bones[i] = b
	end
	State.esp_objects[plr] = o
	return o
end

local function destroy_esp_obj(o)
	local list = { o.box, o.hp_bg, o.hp_fill, o.name, o.info, o.tracer, o.head_circle }
	for i = 1, #list do
		list[i]:Destroy()
	end
	for i = 1, #o.bones do
		o.bones[i]:Destroy()
	end
end

local function hide_esp_obj(o)
	o.box.Visible = false
	o.hp_bg.Visible = false
	o.hp_fill.Visible = false
	o.name.Visible = false
	o.info.Visible = false
	o.tracer.Visible = false
	o.head_circle.Visible = false
	for i = 1, ESP_BONES do
		o.bones[i].Visible = false
	end
end

local function set_segment(frame, ax, ay, bx, by, thick, color, alpha)
	local dx, dy = bx - ax, by - ay
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 0.75 then
		frame.Visible = false
		return
	end
	frame.Visible = true
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = alpha
	frame.Size = UDim2.fromOffset(len, thick)
	frame.Position = UDim2.fromOffset((ax + bx) * 0.5, (ay + by) * 0.5)
	frame.Rotation = math.deg(math.atan2(dy, dx))
end

local function collect_bones(char)
	local segs = {}
	local head = char:FindFirstChild("Head")
	if not head then return segs end
	local head_top = head.Position + Vector3.new(0, head.Size.Y * 0.5, 0)
	local head_bot = head.Position - Vector3.new(0, head.Size.Y * 0.5, 0)
	local ut = char:FindFirstChild("UpperTorso")
	if ut then
		local lt = char:FindFirstChild("LowerTorso")
		local lua_ = char:FindFirstChild("LeftUpperArm")
		local lla = char:FindFirstChild("LeftLowerArm")
		local lh = char:FindFirstChild("LeftHand")
		local rua = char:FindFirstChild("RightUpperArm")
		local rla = char:FindFirstChild("RightLowerArm")
		local rh = char:FindFirstChild("RightHand")
		local lul = char:FindFirstChild("LeftUpperLeg")
		local lll = char:FindFirstChild("LeftLowerLeg")
		local lf = char:FindFirstChild("LeftFoot")
		local rul = char:FindFirstChild("RightUpperLeg")
		local rll = char:FindFirstChild("RightLowerLeg")
		local rf = char:FindFirstChild("RightFoot")
		if lt and lua_ and lla and lh and rua and rla and rh and lul and lll and lf and rul and rll and rf then
			segs[1] = { head_top, head_bot }
			segs[2] = { head_bot, ut.Position }
			segs[3] = { ut.Position, lt.Position }
			segs[4] = { ut.Position, lua_.Position }
			segs[5] = { lua_.Position, lla.Position }
			segs[6] = { lla.Position, lh.Position }
			segs[7] = { ut.Position, rua.Position }
			segs[8] = { rua.Position, rla.Position }
			segs[9] = { rla.Position, rh.Position }
			segs[10] = { lt.Position, lul.Position }
			segs[11] = { lul.Position, lll.Position }
			segs[12] = { lll.Position, lf.Position }
			segs[13] = { lt.Position, rul.Position }
			segs[14] = { rul.Position, rll.Position }
			segs[15] = { rll.Position, rf.Position }
		end
		return segs
	end
	local torso = char:FindFirstChild("Torso")
	if torso then
		local la = char:FindFirstChild("Left Arm")
		local ra = char:FindFirstChild("Right Arm")
		local ll = char:FindFirstChild("Left Leg")
		local rl = char:FindFirstChild("Right Leg")
		if la and ra and ll and rl then
			local ttop = torso.Position + Vector3.new(0, torso.Size.Y * 0.5, 0)
			local tbot = torso.Position - Vector3.new(0, torso.Size.Y * 0.5, 0)
			local function top(part)
				return part.Position + Vector3.new(0, part.Size.Y * 0.5, 0)
			end
			local function bot(part)
				return part.Position - Vector3.new(0, part.Size.Y * 0.5, 0)
			end
			segs[1] = { head_top, head_bot }
			segs[2] = { head_bot, torso.Position }
			segs[3] = { torso.Position, tbot }
			segs[4] = { ttop, top(la) }
			segs[5] = { top(la), bot(la) }
			segs[6] = { ttop, top(ra) }
			segs[7] = { top(ra), bot(ra) }
			segs[8] = { tbot, top(ll) }
			segs[9] = { top(ll), bot(ll) }
			segs[10] = { tbot, top(rl) }
			segs[11] = { top(rl), bot(rl) }
		end
	end
	return segs
end

-- World-space AABB of a character built from its actual body parts, so the
-- ESP box always spans head-top .. feet-bottom instead of a fixed stub size.
local ESP_CORNERS = {
	{ 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 },
	{ 0, 0, 1 }, { 1, 0, 1 }, { 0, 1, 1 }, { 1, 1, 1 },
}

local function char_aabb(char)
	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
	local n = 0
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") then
			n = n + 1
			local pos, sz = p.Position, p.Size
			local hx, hy, hz = sz.X * 0.5, sz.Y * 0.5, sz.Z * 0.5
			if pos.X - hx < minX then minX = pos.X - hx end
			if pos.X + hx > maxX then maxX = pos.X + hx end
			if pos.Y - hy < minY then minY = pos.Y - hy end
			if pos.Y + hy > maxY then maxY = pos.Y + hy end
			if pos.Z - hz < minZ then minZ = pos.Z - hz end
			if pos.Z + hz > maxZ then maxZ = pos.Z + hz end
		end
	end
	if n == 0 or minX > maxX or minY > maxY then
		return nil
	end
	local pad = 0.15
	return Vector3.new(minX - pad, minY - pad, minZ - pad), Vector3.new(maxX + pad, maxY + pad, maxZ + pad)
end

local function update_esp_for(plr, o)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not (char and hum and hrp and head) or hum.Health <= 0 then
		hide_esp_obj(o)
		return
	end
	local role, dead = role_of(plr)
	if dead then
		hide_esp_obj(o)
		return
	end
	if cfg.esp.team_check and is_teammate(plr, role) then
		hide_esp_obj(o)
		return
	end
	local cam = Camera
	local cam_pos = cam.CFrame.Position
	local dist = (cam_pos - hrp.Position).Magnitude
	if dist > cfg.esp.max_dist then
		hide_esp_obj(o)
		return
	end
	local lo, hi = char_aabb(char)
	if not lo then
		hide_esp_obj(o)
		return
	end
	local spanX, spanY, spanZ = hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for i = 1, 8 do
		local cn = ESP_CORNERS[i]
		local wp = lo + Vector3.new(spanX * cn[1], spanY * cn[2], spanZ * cn[3])
		local sp, _ = cam:WorldToViewportPoint(wp)
		if sp.Z <= 0 then
			hide_esp_obj(o)
			return
		end
		if sp.X < minX then minX = sp.X end
		if sp.X > maxX then maxX = sp.X end
		if sp.Y < minY then minY = sp.Y end
		if sp.Y > maxY then maxY = sp.Y end
	end
	local boxW = maxX - minX
	local boxH = maxY - minY
	if boxW < 1 or boxH < 1 or boxH > 5000 then
		hide_esp_obj(o)
		return
	end
	local info = ROLE_INFO[role or ""] or ROLE_UNKNOWN
	local col = info.color
	if cfg.esp.boxes then
		o.box.Visible = true
		o.box.Position = UDim2.fromOffset(minX, minY)
		o.box.Size = UDim2.fromOffset(boxW, boxH)
		o.box.BackgroundColor3 = col
		o.box.BackgroundTransparency = cfg.esp.fill and 0.82 or 1
		o.stroke.Color = col
		o.stroke.Transparency = 0
	else
		o.box.Visible = false
	end
	-- Head circle: a ring sized from the projected head height, so it tracks
	-- the head both at range and up close.
	if cfg.esp.head_circle then
		local sh, _ = cam:WorldToViewportPoint(head.Position)
		local up = Vector3.new(0, head.Size.Y * 0.5, 0)
		local st, _ = cam:WorldToViewportPoint(head.Position + up)
		local sb, _ = cam:WorldToViewportPoint(head.Position - up)
		local rad = math.abs(st.Y - sb.Y) * 0.5
		if sh.Z > 0 and rad >= 1 then
			local d = math.max(rad * 2 * 1.12, 12)
			o.head_circle.Visible = true
			o.head_stroke.Color = col
			o.head_circle.Size = UDim2.fromOffset(d, d)
			o.head_circle.Position = UDim2.fromOffset(sh.X, sh.Y)
		else
			o.head_circle.Visible = false
		end
	else
		o.head_circle.Visible = false
	end
	local frac = clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
	if cfg.esp.health then
		local hx = math.floor(minX - 7)
		local hcol
		if frac > 0.5 then
			hcol = mix(C(240, 200, 30), C(46, 204, 113), (frac - 0.5) * 2)
		else
			hcol = mix(C(228, 32, 48), C(240, 200, 30), frac * 2)
		end
		o.hp_bg.Visible = true
		o.hp_bg.Position = UDim2.fromOffset(hx, minY)
		o.hp_bg.Size = UDim2.fromOffset(4, boxH)
		o.hp_bg.BackgroundColor3 = C(18, 18, 22)
		o.hp_bg.BackgroundTransparency = 0.3
		o.hp_fill.Visible = true
		o.hp_fill.Position = UDim2.fromOffset(hx, minY + boxH * (1 - frac))
		o.hp_fill.Size = UDim2.fromOffset(4, math.max(boxH * frac, 0))
		o.hp_fill.BackgroundColor3 = hcol
		o.hp_fill.BackgroundTransparency = 0
	else
		o.hp_bg.Visible = false
		o.hp_fill.Visible = false
	end
	local cx = (minX + maxX) * 0.5
	local labelW = math.max(boxW + 90, 150)
	if cfg.esp.names then
		local nm = plr.Name
		if cfg.esp.role then
			nm = nm .. " // " .. info.label
		end
		o.name.Visible = true
		o.name.Text = nm
		o.name.TextColor3 = col
		o.name.Size = UDim2.fromOffset(labelW, 14)
		o.name.Position = UDim2.fromOffset(cx - labelW * 0.5, minY - (cfg.esp.distance and 29 or 15))
	else
		o.name.Visible = false
	end
	if cfg.esp.distance then
		o.info.Visible = true
		o.info.Text = string.format("%d studs | %d hp", math.floor(dist + 0.5), math.ceil(hum.Health))
		o.info.TextColor3 = col
		o.info.Size = UDim2.fromOffset(labelW, 12)
		o.info.Position = UDim2.fromOffset(cx - labelW * 0.5, minY - 14)
	else
		o.info.Visible = false
	end
	if cfg.esp.skeleton then
		local segs = collect_bones(char)
		for i = 1, ESP_BONES do
			local seg = segs[i]
			local bf = o.bones[i]
			if seg then
				local sa, _ = cam:WorldToViewportPoint(seg[1])
				local sb, _ = cam:WorldToViewportPoint(seg[2])
				if sa.Z > 0 and sb.Z > 0 then
					set_segment(bf, sa.X, sa.Y, sb.X, sb.Y, 1.5, col, 0.15)
				else
					bf.Visible = false
				end
			else
				bf.Visible = false
			end
		end
	else
		for i = 1, ESP_BONES do
			o.bones[i].Visible = false
		end
	end
	if cfg.esp.tracers then
		local vp = cam.ViewportSize
		set_segment(o.tracer, vp.X * 0.5, vp.Y, cx, maxY, 1.25, col, 0.35)
	else
		o.tracer.Visible = false
	end
end

local function update_esp()
	local active = {}
	if cfg.esp.enabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local o = ensure_esp_obj(plr)
				update_esp_for(plr, o)
				active[plr] = true
			end
		end
	end
	for plr, o in pairs(State.esp_objects) do
		if not active[plr] then
			hide_esp_obj(o)
			if plr.Parent == nil then
				destroy_esp_obj(o)
				State.esp_objects[plr] = nil
			end
		end
	end
end

local function clear_esp()
	for plr, o in pairs(State.esp_objects) do
		destroy_esp_obj(o)
		State.esp_objects[plr] = nil
	end
end

local function update_fov_circles()
	local vp = Camera.ViewportSize
	local fa, fs = State.fov_aim, State.fov_silent
	local show_a = cfg.aim.enabled and cfg.aim.show_fov
	fa.frame.Visible = show_a
	if show_a then
		local d = cfg.aim.fov * 2
		fa.frame.Size = UDim2.fromOffset(d, d)
		fa.frame.Position = UDim2.fromOffset(vp.X * 0.5, vp.Y * 0.5)
	end
	local show_s = cfg.silent.enabled and cfg.silent.show_fov
	fs.frame.Visible = show_s
	if show_s then
		local d = cfg.silent.fov * 2
		fs.frame.Size = UDim2.fromOffset(d, d)
		fs.frame.Position = UDim2.fromOffset(vp.X * 0.5, vp.Y * 0.5)
	end
end

State.update_esp = update_esp
State.update_tracers = update_tracers
State.update_fov_circles = update_fov_circles
State.update_colliders = update_colliders
State.clear_colliders = clear_colliders
State.clear_esp = clear_esp
State.spawn_tracer = spawn_tracer

bind(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
	local cam = Workspace.CurrentCamera
	if cam then
		Camera = cam
	end
end)

--============================================================ gameplay modules
-- Triggerbot, fling / anti-fling, spinbot and the knife orbit all run from
-- on_render_esp. They only touch client-side state: tool activation, part
-- velocities and render CFrames.
local function has_tag(inst, tag)
	local ok, res = pcall(function()
		return CollectionService:HasTag(inst, tag)
	end)
	return ok and res == true
end

function Game.equipped_weapon()
	local char = LocalPlayer.Character
	if not char then return nil end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and State.tool_kind and State.tool_kind(c) then
			return c
		end
	end
	return nil
end

local function player_from_hit(hit)
	local node = hit
	for _ = 1, 3 do
		if node == nil then break end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character == node then return plr end
		end
		node = node.Parent
	end
	return nil
end

function Game.alive_target(plr, team_check)
	if not plr or plr == LocalPlayer then return nil, nil end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and hum and hum.Health > 0) then return nil, nil end
	local role, dead = role_of(plr)
	if dead then return nil, nil end
	if team_check and is_teammate(plr, role) then return nil, nil end
	return char, hum
end

--============================================================ triggerbot
function Game.trigger_step(dt)
	if State.trigger_cd > 0 then
		State.trigger_cd = math.max(0, State.trigger_cd - dt)
	end
	if not cfg.trigger.enabled then return end
	if State.trigger_cd > 0 then return end
	local mode = cfg.trigger.mode
	if mode == "Hold RMB" then
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
	elseif mode == "Hold E" then
		if not UserInputService:IsKeyDown(Enum.KeyCode.E) then return end
	end
	local _, pos = Game.pick_target(cfg.trigger)
	if not pos then return end
	local tool = Game.equipped_weapon()
	if not tool and cfg.trigger.auto_equip then
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		if hum and bp then
			for _, c in ipairs(bp:GetChildren()) do
				if c:IsA("Tool") and State.tool_kind and State.tool_kind(c) then
					pcall(function() hum:EquipTool(c) end)
					tool = c
					break
				end
			end
		end
	end
	if not tool then return end
	-- The shot window lets the WeaponService hooks resolve the trigger target
	-- even when the camera is not looking straight at it.
	State.trigger_pos = pos
	State.trigger_until = State.clock + 0.15
	State.trigger_cd = math.max(0.02, cfg.trigger.delay)
	State.triggers = State.triggers + 1
	local ok = pcall(function() tool:Activate() end)
	if not ok then
		pcall(function()
			if mouse1click then mouse1click() end
		end)
	end
end

--============================================================ anti-fling
function Game.anti_fling_step(dt)
	if not cfg.antifling.enabled then
		State.af_last_pos = nil
		if State.af_anchored then
			local part = State.af_anchored
			State.af_anchored = nil
			pcall(function() part.Anchored = false end)
		end
		return
	end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hum.Health > 0) then return end
	local limit = cfg.antifling.threshold
	local hit = false
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			local speed, spin = 0, 0
			pcall(function()
				local v = p.AssemblyLinearVelocity
				if typeof(v) == "Vector3" then speed = v.Magnitude end
				local w = p.AssemblyAngularVelocity
				if typeof(w) == "Vector3" then spin = w.Magnitude end
			end)
			if speed > limit or spin > limit * 0.25 then
				hit = true
				pcall(function()
					p.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					p.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
					p.Velocity = Vector3.new(0, 0, 0)
					p.RotVelocity = Vector3.new(0, 0, 0)
				end)
			end
		end
	end
	-- A teleport-style launch is caught from the per-frame position delta too.
	local pos = hrp.Position
	local last = State.af_last_pos
	if last then
		local jump = (pos - last).Magnitude
		if jump > limit * math.max(dt, 0.001) * 2.5 then
			hit = true
		end
	end
	State.af_last_pos = pos
	if hit then
		State.af_count = State.af_count + 1
		State.af_until = State.clock + 0.2
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
		end)
		if cfg.antifling.anchor and not State.af_anchored then
			local ok = pcall(function()
				hrp.Anchored = true
			end)
			if ok then State.af_anchored = hrp end
		end
	end
	if State.af_anchored and State.clock >= State.af_until then
		local part = State.af_anchored
		State.af_anchored = nil
		pcall(function() part.Anchored = false end)
	end
end

--============================================================ fling
function Game.fling_player(plr)
	if not plr or plr == LocalPlayer then return false end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and hum and hum.Health > 0) then return false end
	local power = cfg.fling.power
	local ax, az = math.random() * 2 - 1, math.random() * 2 - 1
	local lin = Vector3.new(ax * power * 0.35, power, az * power * 0.35)
	local ang = Vector3.new(power * 0.5, power * 0.3, power * 0.4)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			pcall(function()
				p.AssemblyLinearVelocity = lin
				p.AssemblyAngularVelocity = ang
				p.Velocity = lin
				p.RotVelocity = ang
			end)
		end
	end
	State.flings = State.flings + 1
	return true
end

function Game.nearest_fling_target()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local best, best_d = nil, cfg.fling.radius
	for _, plr in ipairs(Players:GetPlayers()) do
		local tchar = Game.alive_target(plr, cfg.fling.team_check)
		local root = tchar and tchar:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - hrp.Position).Magnitude
			if d <= best_d then
				best, best_d = plr, d
			end
		end
	end
	return best
end

function Game.fling_nearest()
	if State.fling_cd > State.clock then return false end
	local target = Game.nearest_fling_target()
	if target and Game.fling_player(target) then
		State.fling_cd = State.clock + 0.5
		return true
	end
	return false
end

local function bind_touch_fling(char)
	if not char or State.touch_bound[char] then return end
	State.touch_bound[char] = true
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			bind(p.Touched, function(hit)
				if not cfg.fling.enabled then return end
				if cfg.fling.mode ~= "Touch" and cfg.fling.mode ~= "Both" then return end
				if State.fling_cd > State.clock then return end
				local plr = player_from_hit(hit)
				if not plr or plr == LocalPlayer then return end
				local _, hum = Game.alive_target(plr, cfg.fling.team_check)
				if not hum then return end
				if Game.fling_player(plr) then
					State.fling_cd = State.clock + 0.4
				end
			end)
		end
	end
end
bind(LocalPlayer.CharacterAdded, function(ch)
	bind_touch_fling(ch)
end)
if LocalPlayer.Character then
	bind_touch_fling(LocalPlayer.Character)
end

--============================================================ spinner (spinbot + knife orbit)
function Game.spin_step(dt)
	if not cfg.spin.enabled or dt <= 0 then return end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hum.Health > 0) then return end
	pcall(function()
		hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(cfg.spin.speed * dt), 0)
	end)
end

local function orbit_asset_id()
	local id = "196750384"
	local skins = State.skins
	if skins and skins.find then
		local item = nil
		if cfg.skin.type == "Knife" then
			item = skins.find("Knife", cfg.skin.key)
		end
		if not item then item = skins.find("Knife", "DefaultKnife") end
		if item and item.id then id = item.id end
	end
	return id
end

local function destroy_orbit()
	for i = #State.orbit_parts, 1, -1 do
		local p = State.orbit_parts[i]
		State.orbit_parts[i] = nil
		if p then pcall(function() p:Destroy() end) end
	end
	State.orbit_parts = {}
	if State.orbit_folder then
		local f = State.orbit_folder
		State.orbit_folder = nil
		pcall(function() f:Destroy() end)
	end
end

function Game.clear_orbit()
	destroy_orbit()
end

local function ensure_orbit_part(i, asset)
	if not State.orbit_folder or not State.orbit_folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "UmbrellaOrbit"
		f.Parent = Workspace
		State.orbit_folder = f
	end
	local p = State.orbit_parts[i]
	if p and p.Parent == State.orbit_folder then
		local m = p:FindFirstChild("Mesh")
		if m and m.MeshId ~= asset then pcall(function() m.MeshId = asset end) end
		return p
	end
	p = Instance.new("Part")
	p.Name = "UmbrellaKnife"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Size = Vector3.new(1, 1, 1)
	p.Transparency = 0
	p.Parent = State.orbit_folder
	local m = Instance.new("SpecialMesh")
	m.Name = "Mesh"
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = asset
	m.Parent = p
	State.orbit_parts[i] = p
	return p
end

function Game.orbit_step(dt)
	if not cfg.spin.orbit then
		if #State.orbit_parts > 0 or State.orbit_folder then destroy_orbit() end
		return
	end
	local asset = "rbxassetid://" .. orbit_asset_id()
	local count = clamp(math.floor(cfg.spin.orbit_count + 0.5), 1, 8)
	State.orbit_angle = (State.orbit_angle + math.rad(cfg.spin.orbit_speed) * dt) % (math.pi * 2)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local alive = hum and hrp and hum.Health > 0
	for i = 1, count do
		local p = ensure_orbit_part(i, asset)
		if alive then
			local a = State.orbit_angle + (i - 1) * (math.pi * 2 / count)
			local r = cfg.spin.orbit_radius
			local pos = hrp.Position + Vector3.new(math.cos(a) * r, cfg.spin.orbit_height + math.sin(a * 2) * 0.4, math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			p.Transparency = 0
			pcall(function()
				p.CFrame = CFrame.lookAt(pos, pos + tangent)
			end)
		else
			p.Transparency = 1
		end
	end
	for i = #State.orbit_parts, count + 1, -1 do
		local p = State.orbit_parts[i]
		State.orbit_parts[i] = nil
		if p then pcall(function() p:Destroy() end) end
	end
end

function Game.release_dynamics()
	State.trigger_pos = nil
	State.trigger_until = 0
	State.af_last_pos = nil
	if State.af_anchored then
		local p = State.af_anchored
		State.af_anchored = nil
		pcall(function() p.Anchored = false end)
	end
end

function Game.reset_runtime()
	Game.release_dynamics()
	destroy_orbit()
end

--============================================================ skin changer core
-- Only `Skins` lives in the main chunk scope; everything else is wrapped in a
-- do-block so the ~30 helper locals are released at the end of this section
-- (the whole bundle is one Lua chunk and the main function has a 200-local
-- register limit, which the shared p1..p5 scope would otherwise exhaust).
local Skins = {}
State.skins = Skins
do

local SKIN_DATA = [==[
Knife|2015|2015|Common|h:199026945|199026945|0
Knife|8bit|8bit|Common|a:198453482|198438554|0
Knife|Abduction_K_2025|Abduction|Uncommon|a:107510647616718|107510647616718|0
Knife|Abstract|Abstract|Rare|h:365569428|365569428|0
Knife|Adurite|Adurite|Uncommon|a:192492943|196749885|0
Knife|Alex|Alex|Common|h:546159020|546159020|0
Knife|AmericaSword|Old Glory|Godly|h:446047742|473570051|0
Knife|Apoc_K_2022|Apocalypse|Common|h:11254172968|11254172968|0
Knife|Aqua|Aqua|Common|h:315501208|315501208|0
Knife|Aquarium_K_2025|Aquarium|Legendary|a:80900354672590|80900354672590|0
Knife|Arctic_K_2022|Arctic|Legendary|h:11834401547|11834401547|0
Knife|Aurora_K_2019|Aurora|Rare|h:4534860689|4534860689|0
Knife|Aurora_K_2021|Aurora|Legendary|h:8304750877|8304750877|0
Knife|AuroraKnife|Australis|Godly|a:101343256002049|101343256002049|0
Knife|Bats|Bats|Rare|h:531873625|531873625|0
Knife|Bats_K_2020|Bats|Common|h:5930729222|5930729222|0
Knife|Bats_K_2024|Bats|Common|a:0|104747488009018|0
Knife|Bats_K_2025|Cats|Common|a:140366567839959|140366567839959|0
Knife|Bats_K_2026|Bats|Uncommon|a:97796748868270|97796748868270|0
Knife|BatsK|Bats|Common|h:2513732731|2513732731|0
Knife|BattleAxe|BattleAxe|Godly|h:1133237368|1133237368|0
Knife|BattleAxe2|BattleAxe II|Godly|h:2513535503|2513535503|0
Knife|Batwing|Glitch1|Common|h:196751515|196751515|0
Knife|BaubleKnife|Ornament|Godly|a:111092946728824|111092946728824|0
Knife|BaubleKnifeChroma|Ornament|Godly|t:116076334016329|111092946728824|1
Knife|Beach_K_2023|Beach|Legendary|t:13944136198|13944135892|0
Knife|Beachy|Beachy|Godly|a:120888453565511|120888453565511|0
Knife|BeachyChroma|Beachy|Godly|t:111734394956319|120888453565511|1
Knife|Bells_K_2023|Bells|Common|h:15635570486|15635570486|0
Knife|Bio_K_2023|Bio|Rare|h:12965298174|12965298174|0
Knife|Bioblade|Bioblade|Godly|a:4751540097|4751539262|0
Knife|Bleached|Bleached|Common|h:315500879|315500879|0
Knife|BloodKnife|Blood|Classic|a:144307188|473573464|0
Knife|Bloom|Bloom|Godly|t:132419834610569|128553215441980|0
Knife|Blossom|Blossom|Common|h:363150561|363150561|0
Knife|Blossom_K_2026|Blossom|Uncommon|a:110160120309916|110160120309916|0
Knife|BlueCamo_K_2022|Survivor Camo|Common|h:11254146743|11254146743|0
Knife|BlueCandy|Blue Candy|Unique|h:1489495701|1489495701|0
Knife|BlueSeer|Blue Seer|Godly|t:3184139996|3184125087|0
Knife|Bluesteel|Bluesteel|Uncommon|h:159947939|196750197|0
Knife|BlueVampiresEdge|Blue Vamp\'s Edge|Unique|h:12253491988|6084854835|0
Knife|Boneblade|Boneblade|Godly|h:2513505477|2513505477|0
Knife|BonebladeChroma|Boneblade|Godly|h:2513597845|2513598419|1
Knife|Bones|Bones|Common|h:531873816|531873816|0
Knife|Bones_K_2020|Bones|Rare|h:5872492951|5872492951|0
Knife|Bones_K_2022|Boney|Common|h:11254152435|11254152435|0
Knife|Bones_K_2024|Bones|Uncommon|a:0|76461209737867|0
Knife|Borders|Borders|Common|a:198453499|198434881|0
Knife|Brains|Brains|Common|h:531873956|531873956|0
Knife|Brains2019|Brains|Uncommon|h:4210929184|4210929184|0
Knife|Branches|Branches|Uncommon|h:4210943691|4210943691|0
Knife|Brew_K_2026|Brew|Uncommon|a:122819917596476|122819917596476|0
Knife|Broken_K_2023|Broken|Legendary|h:12339323856|12339323856|0
Knife|BronzeCandy|Bronze Candy|Unique|h:1520189487|1520189487|0
Knife|BronzeHallow|Bronze Hallow|Unique|h:2511342846|2511342846|0
Knife|BronzeIcebreaker|Bronze Icebreaker|Unique|h:6404127119|6404127119|0
Knife|BronzeVampiresEdge|Bronze Vamp\'s Edge|Unique|h:12253493272|6084842077|0
Knife|Brush|Brush|Uncommon|h:365568602|365568602|0
Knife|Bubbles_K_2026|Bubbles|Legendary|a:138388933477235|138388933477235|0
Knife|Bullets_K_2026|Bullets|Common|a:135993253228227|135993253228227|0
Knife|Bunnies_K_2025|Bunnies|Legendary|a:90549252812333|90549252812333|0
Knife|Bunny|Bunny|Common|h:387874365|387874365|0
Knife|CamoKnife|Camo|Uncommon|h:3183606225|3183606225|0
Knife|Candied_K_2022|Candied|Common|h:11834384755|11834384755|0
Knife|Candle_K_2020|Candle|Common|h:5872491708|5872491708|0
Knife|Candleflame|Candleflame|Godly|h:7805833970|7805833970|0
Knife|CandleflameChroma|Candleflame|Godly|a:7806149582|7806121918|1
Knife|Candles_K_2024|Candles|Common|a:0|133654810681274|0
Knife|Candy|Candy|Godly|h:332021011|332021011|0
Knife|CandyCorn|CandyCorn|Common|h:1133337797|1133337797|0
Knife|CandyCorn2019|Candy Corn|Common|h:4210934082|4210934082|0
Knife|CandyCorn_K_2020|Candy Corn|Common|h:5866435364|5866435364|0
Knife|CandyCorn_K_2022|Candy Corn|Common|h:11254057417|11254057417|0
Knife|CandyCorn_K_2024|Candy Corn|Common|a:0|115093067149752|0
Knife|CandyCorn_K_2025|Candy Corn|Common|a:86405207895194|86405207895194|0
Knife|CandyCorn_K_2026|Candy Corn|Common|a:76239234099948|76239234099948|0
Knife|CandySwirl_K_2019|Candy Swirl|Rare|h:4534860226|4534860226|0
Knife|Cane|Cane|Rare|h:331140746|331140746|0
Knife|Cane_K_2018|Cane|Rare|h:2669638508|2669638508|0
Knife|Cane_K_2021|Cane|Common|h:8304750295|8304750295|0
Knife|Canes_K_2023|Canes|Uncommon|h:15635574962|15635574962|0
Knife|Cardboard|Cardboard|Common|h:235366729|235366729|0
Knife|Carrot|Carrot|Common|h:387874071|387874071|0
Knife|Carrot_K_2023|Carrot|Uncommon|h:12965307410|12965307410|0
Knife|Carrot_K_2024|Carrot|Uncommon|a:0|16959771850|0
Knife|Carrots_K_2025|Carrots|Common|a:76914260444878|76914260444878|0
Knife|Carved_K_2020|Carved|Common|h:5866436906|5866436906|0
Knife|Catseye_K_2026|Catseye|Rare|a:139022213069738|139022213069738|0
Knife|Cavern_K_2019|Cavern|Legendary|h:4534861110|4534861110|0
Knife|Celestial|Celestial|Ancient|a:136673966529736|136673966529736|0
Knife|Celestial_Bronze|Bronze Celestial|Unique|a:119399643874968|119399643874968|0
Knife|Celestial_Gold|Gold Celestial|Unique|a:104229967982042|104229967982042|0
Knife|Celestial_Red|Red Celestial|Unique|a:119157529694972|119157529694972|0
Knife|Celestial_Silver|Silver Celestial|Unique|a:90241292303974|90241292303974|0
Knife|Checker|Checker|Uncommon|a:198461230|198443382|0
Knife|Cheesy|Cheesy|Uncommon|a:198455898|198440101|0
Knife|Cherry|Cherry|Common|h:6711852603|6711852603|0
Knife|Chick_K_2025|Chick|Common|a:116361515042274|116361515042274|0
Knife|Chill|Chill|Godly|h:332022166|332022166|0
Knife|Chips|Blue|Uncommon|h:473626317|473626317|0
Knife|Choco|Choco|Common|h:387874991|387874991|0
Knife|Chromatic_K_2023|Chromatic|Legendary|h:12965304445|12965304445|0
Knife|Circuit|Circuit|Uncommon|h:235366945|235366945|0
Knife|Clan|Clan|Common|h:235366460|235366460|0
Knife|Clockwork|Clockwork|Godly|h:360609441|473570519|0
Knife|Clown|Clown|Common|h:315501118|315501118|0
Knife|Clownfish_K_2024|Clownfish|Common|a:0|18322183619|0
Knife|Coal|Coal|Common|h:1268699677|1268699677|0
Knife|Coal_K_2018|Coal|Common|h:2669638285|2669638285|0
Knife|Coal_K_2021|Coal|Common|h:8304751659|8304751659|0
Knife|Coal_K_2022|Coal|Common|h:11834390120|11834390120|0
Knife|Coconut_K_2025|Coconut|Common|a:75237025203058|75237025203058|0
Knife|Combat|Combat|Common|h:3183604570|3183604570|0
Knife|Combat2|Combat II|Common|h:4972196241|4972196241|0
Knife|Constellation_K_2024|Nightstar|Legendary|a:113979322866878|113979322866878|0
Knife|Cookie_K_2021|Cookie|Uncommon|h:8304752586|8304752586|0
Knife|Cookieblade|Cookieblade|Godly|h:6121574620|6125733703|0
Knife|Copper|Copper|Common|h:3183605392|3183605392|0
Knife|Corl|Corl|Common|h:546161858|546161858|0
Knife|CottonCandy|Cotton Candy|Legendary|h:435933179|435933179|0
Knife|Cowboy_K_2026|Cowboy|Rare|a:137905346768007|137905346768007|0
Knife|Cracks_K_2021|Cracks|Common|h:7800224981|7800224981|0
Knife|Cupid_K_2026|Cupid|Legendary|a:123955324398353|123955324398353|0
Knife|Cursed_K_2024|Cursed|Legendary|a:0|132565936309463|0
Knife|Damp|Damp|Rare|a:198461253|198443956|0
Knife|Dark_K_2023|Darkknife|Rare|h:15091343579|15091343579|0
Knife|Darkness_K_2022|Darkness|Common|h:11254081561|11254081561|0
Knife|Darksword|Darksword|Godly|h:15080267070|15080267070|0
Knife|Deathshard|Deathshard|Godly|t:3175017717|196750305|0
Knife|DeathshardChroma|Deathshard|Godly|t:3187397317|3187390667|1
Knife|Decorated_K_2025|Decorated|Uncommon|a:124860763249593|124860763249593|0
Knife|DeepSea|Deep Sea|Rare|h:4659634072|4659634072|0
Knife|DefaultKnife|Default Knife|Common|t:584555920|196750384|0
Knife|Denis|Denis|Common|h:546161062|546161062|0
Knife|Dew|Black|Rare|h:473626646|473626646|0
Knife|Doge|Doge|Uncommon|h:235371276|235371276|0
Knife|Dolphins_K_2025|Dolphins|Common|a:133219566412887|133219566412887|0
Knife|Donut|Donut|Uncommon|h:235366815|235366815|0
Knife|Doritos|Purple|Rare|h:473626740|473626740|0
Knife|Drool_K_2026|Drool|Uncommon|a:98538217869001|98538217869001|0
Knife|Dungeon|Dungeon|Rare|h:4210920512|4210920512|0
Knife|Eclipse_K_2023|Eclipse|Uncommon|h:15091404278|15091404278|0
Knife|Eco|Eco|Common|h:365567889|365567889|0
Knife|Ecto|Ecto|Common|h:1133331679|1133331679|0
Knife|Eggblade|Eggblade|Godly|a:6607512359|6607277825|0
Knife|Eggs|Egg|Common|h:387875405|387875405|0
Knife|ElderwoodKnife|Elderwood Blade|Godly|h:11254879631|11262771067|0
Knife|ElderwoodKnifeBlue|Blue Elderwood|Unique|h:11505913287|11505913287|0
Knife|ElderwoodKnifeBronze|Bronze Elderwood|Unique|h:11505914752|11505914752|0
Knife|ElderwoodKnifeChroma|Elderwood Blade|Godly|a:11255021976|11254975176|1
Knife|ElderwoodKnifeGold|Gold Elderwood|Unique|h:11505917850|11505917850|0
Knife|ElderwoodKnifeSilver|Silver Elderwood|Unique|h:11505916486|11505916486|0
Knife|ElderwoodScythe|Elderwood Scythe|Ancient|h:4468593654|4211148191|0
Knife|Elf|Elf|Common|h:331746317|331746317|0
Knife|Elf2017|Elf|Common|h:1268703023|1268703023|0
Knife|Elite|Elite|Legendary|h:241095344|241095344|0
Knife|EliteBlue|Blue Elite|Legendary|h:1269374321|1269374321|0
Knife|EliteGreen|Green Elite|Legendary|h:332754554|332731156|0
Knife|Emberknife_K_2026|Emberknife|Legendary|a:112982010307079|112982010307079|0
Knife|Emberscythe|Emberscythe|Ancient|a:113246722870618|113246722870618|0
Knife|EmberscytheChroma|Emberscythe|Ancient|t:97078043406069|113246722870618|1
Knife|Embersickle|Embersickle|Godly|a:113946366917108|113946366917108|0
Knife|EmbersickleChroma|Embersickle|Godly|t:78843406455139|113946366917108|1
Knife|Emerald|Emerald|Legendary|a:198461276|198444909|0
Knife|Energized_K_2025|Energized|Legendary|a:86258299490709|86258299490709|0
Knife|Eternal|Eternal|Godly|h:538706317|619605312|0
Knife|Eternal2|Eternal II|Godly|h:2545253030|2545253030|0
Knife|Eternal3|Eternal III|Godly|t:3281170430|3279011390|0
Knife|Eternal4|Eternal IV|Godly|h:4999958740|4999958740|0
Knife|EternalCane|Eternalcane|Godly|h:4488391411|4488391411|0
Knife|Euro|Euro|Common|h:305504173|305504173|0
Knife|Eyeball_K_2022|Eyeball|Common|h:11254065007|11254065007|0
Knife|Eyes_K_2020|Watcher|Common|h:5866438542|5866438542|0
Knife|Fade|Fade|Legendary|h:315501640|315501640|0
Knife|Fang|Fang|Godly|t:3187397768|198442811|0
Knife|FangChroma|Fang|Godly|t:3187397850|3187392501|1
Knife|Fanta|Orange|Common|h:473626025|473626025|0
Knife|Fireplace_K_2023|Fireplace|Uncommon|h:15635558021|15635558021|0
Knife|Flames|Flames|Godly|h:585873746|585873746|0
Knife|Floral_K_2023|Floral|Rare|t:13944135218|13944134705|0
Knife|FlowerwoodKnife|Flowerwood|Godly|a:0|16963860501|0
Knife|Fragile_K_2023|Fragile|Common|h:12965294432|12965294432|0
Knife|Frostbite|Frostbite|Godly|a:4528373246|4528484880|0
Knife|Frosted_K_2019|Frosted|Common|h:4534853444|4534853444|0
Knife|Frostfade_K_2023|Frostfade|Legendary|h:15635565488|15635565488|0
Knife|Frostflame_K_2024|Frostflame|Rare|a:104988218477551|104988218477551|0
Knife|Frostsaber|Frostsaber|Godly|h:1268934541|1269580035|0
Knife|Frosty|Frosty|Uncommon|h:1268704507|1268704507|0
Knife|Frozen_K_2019|Frozen|Uncommon|h:4534857523|4534857523|0
Knife|Frozen_K_2022|Frozen|Common|h:11834404402|11834404402|0
Knife|Frozen_K_2023|Frozen|Common|h:15635556891|15635556891|0
Knife|Frozen_K_2025|Frozen|Legendary|a:108996627787763|108996627787763|0
Knife|Fusion|Fusion|Legendary|h:365569686|365569686|0
Knife|Future|Future|Uncommon|a:197639041|197638833|0
Knife|Galaxy|Galaxy|Rare|a:192480941|196750422|0
Knife|Gemstone|Gemstone|Godly|t:3183657748|3183598040|0
Knife|GemstoneChroma|Gemstone|Godly|t:3183657875|3183597816|1
Knife|Ghastly_K_2023|Ghastly|Rare|h:15091407068|15091407068|0
Knife|Ghostblade|Ghostblade|Godly|h:4217586790|4221789003|0
Knife|GhostK2018|Ghost|Legendary|h:2513732969|2513732969|0
Knife|GhostKnife|Ghost|Classic|a:144268841|473574401|0
Knife|GhostRbx_K_2022|Ghostly|Uncommon|h:11117375743|11117375743|0
Knife|Ghosts_K_2020|Ghosts|Uncommon|h:5866442790|5866442790|0
Knife|Ghosts_K_2021|Wraiths|Uncommon|h:7808362279|7808362279|0
Knife|Ghosts_K_2023|Ghosts|Common|h:15091326116|15091326116|0
Knife|Ghosts_K_2024|Ghosts|Common|a:0|134681523511387|0
Knife|Ghosty|Ghosty|Common|h:531873080|531873080|0
Knife|Gift_K_2020|Wrap|Uncommon|h:6121854816|6121854816|0
Knife|Giftbag_K_2020|Gift Bag|Common|h:6121847170|6121847170|0
Knife|Gifted|Gifted|Uncommon|a:197627734|197626358|0
Knife|Gifts_K_2019|Gifts|Common|h:4534856285|4534856285|0
Knife|Gifts_K_2024|Gifts|Common|a:129290011017110|129290011017110|0
Knife|Giftwrap_K_2021|Giftwrap|Common|h:8304754179|8304754179|0
Knife|Ginger|Ginger|Rare|h:331744703|331744703|0
Knife|Ginger_K_2018|Ginger|Legendary|h:2669638742|2669638742|0
Knife|Gingerblade|Gingerblade|Godly|h:2669336659|2669336659|0
Knife|GingerbladeChroma|Gingerblade|Godly|h:2672351679|2672349340|1
Knife|Gingerbread2017|Gingerbread|Rare|h:1268705527|1268705527|0
Knife|Gingerbread_K_2019|Gingerbread|Uncommon|h:4534856940|4534856940|0
Knife|Gingerbread_K_2020|Gingerbread|Uncommon|h:6121850031|6121850031|0
Knife|Gingerbread_K_2022|Gingerbread|Rare|h:11834399071|11834399071|0
Knife|Gingerbread_K_2025|Gingerbread|Uncommon|a:134478959354477|134478959354477|0
Knife|Gingercookie_K_2025|Gingercookie|Rare|a:111408683823094|111408683823094|0
Knife|Gingerheart_K_2024|Gingerheart|Uncommon|a:115273559455814|115273559455814|0
Knife|Gingermint_K|Cookiecane|Godly|h:11855306927|11855306927|0
Knife|Gingermint_KChroma|Cookiecane|Godly|t:11979596437|11873640255|1
Knife|Gingerscythe|Gingerscythe|Rare|h:15683138101|15683138101|0
Knife|Gingerscythe_Ancient|Gingerscythe|Ancient|h:15683188776|15683188776|0
Knife|Gingerscythe_Blue|Blue Gingerscythe|Unique|a:0|16964448042|0
Knife|Gingerscythe_Bronze|Bronze Gingerscythe|Unique|a:0|16964449392|0
Knife|Gingerscythe_Godly|Gingerscythe|Godly|h:15683175970|15683175970|0
Knife|Gingerscythe_Gold|Gold Gingerscythe|Unique|a:0|16964452491|0
Knife|Gingerscythe_Legendary|Gingerscythe|Legendary|h:15683140564|15683140564|0
Knife|Gingerscythe_Silver|Silver Gingerscythe|Unique|a:0|16964450895|0
Knife|Glowy_K_2023|Glowy|Uncommon|h:15091403551|15091403551|0
Knife|GoldCandy|Gold Candy|Unique|h:1520188792|1520188792|0
Knife|Golden_K_2026|Golden|Legendary|a:117280525154459|117280525154459|0
Knife|GoldHallow|Gold Hallow|Unique|h:2511340308|2511340308|0
Knife|GoldIcebreaker|Gold Icebreaker|Unique|h:6404115112|6404115112|0
Knife|GoldVampiresEdge|Gold Vamp\'s Edge|Unique|h:12253496571|6084838617|0
Knife|Goo|Goo|Common|h:237336076|237336076|0
Knife|Gothic_K_2021|Gothic|Uncommon|h:7800221141|7800221141|0
Knife|Graffiti|Graffiti|Uncommon|h:4659634630|4659634630|0
Knife|GraveK|Grave|Common|h:2513728474|2513728474|0
Knife|GreenCamo_K_2022|Zombie Camo|Common|h:11254145154|11254145154|0
Knife|GreenFire|Green Fire|Legendary|h:1268706374|1268706374|0
Knife|GreenMarble|Green Marble|Rare|h:1133366830|1133366830|0
Knife|Grind|Grind|Common|h:305503942|305503942|0
Knife|Hallow|Hallow\'s Edge|Godly|h:531878205|531878205|0
Knife|HallowsBlade|Hallow\'s Blade|Godly|h:1132775323|1132775323|0
Knife|Hallowscythe|Hallowscythe|Ancient|h:5877016863|5877016863|0
Knife|Handsaw|Handsaw|Godly|h:332042435|473572138|0
Knife|Hardened|Hardened|Common|h:3183605810|3183605810|0
Knife|Haunted_K_2021|Haunted|Common|h:7800222135|7800222135|0
Knife|HauntedHouse_K_2025|Haunted|Common|a:90194465176219|90194465176219|0
Knife|HauntedHouse_K_2026|Haunted House|Uncommon|a:88703397021163|88703397021163|0
Knife|HauntedK|Haunted|Common|h:2513733741|2513733741|0
Knife|Hazard_K_2022|Hazard|Uncommon|h:11254083234|11254083234|0
Knife|Hazmat|Hazmat|Uncommon|h:315501297|315501297|0
Knife|Heart_K_2023|Heart|Rare|h:12339327069|12339327069|0
Knife|Heartblade|Heartblade|Godly|a:6413214382|6413145922|0
Knife|Hearts|Hearts|Common|a:363362737|363352211|0
Knife|Hearts_K_2026|Hearts|Common|a:99939659856909|99939659856909|0
Knife|HeartWand|Heart Wand|Godly|a:118334707962654|118334707962654|0
Knife|HeartWandChroma|Heart Wand|Godly|t:99154743764163|78479059410850|1
Knife|Heat|Heat|Godly|t:3187444758|201238541|0
Knife|HeatChroma|Heat|Godly|t:3187444849|3187395238|1
Knife|Hexed_K_2026|Hexed|Common|a:131817568341292|131817568341292|0
Knife|HighTech|High Tech|Uncommon|h:4659635055|4659635055|0
Knife|Hive|Hive|Uncommon|h:315501434|315501434|0
Knife|Holly_K_2018|Holly|Uncommon|h:2669638990|2669638990|0
Knife|Hologram_K_2025|Hologram|Rare|a:77773918675860|77773918675860|0
Knife|HotChocolate_K_2024|Hot Chocolate|Common|a:133307062463653|133307062463653|0
Knife|Hunter_K_2022|Hunter|Common|h:11254154978|11254154978|0
Knife|Ice|Ice|Common|a:191976710|196750668|0
Knife|Icebreaker|Icebreaker|Ancient|h:6121572723|6125729383|0
Knife|Icecracker_K_2020|Icecracker|Legendary|h:6121848805|6121848805|0
Knife|Icecream|Icecream|Godly|a:87189663191639|87189663191639|0
Knife|IcecreamChroma|Icecream|Godly|t:71468636903740|87189663191639|1
Knife|IceDragon|Ice Dragon|Godly|h:585846454|585872642|0
Knife|Iceflake|Iceflake|Godly|h:8304818186|8304818186|0
Knife|IceHammer|Icecrusher|Rare|h:11855360152|11855360152|0
Knife|IceHammer_Ancient|Icecrusher|Ancient|h:11855274019|11855274019|0
Knife|IceHammer_Godly|Icecrusher|Godly|h:11855282546|11855282546|0
Knife|IceHammer_Legendary|Icecrusher|Legendary|h:11855361567|11855361567|0
Knife|IceHammerBronze|Bronze Icecrusher|Unique|h:12227148356|12227148356|0
Knife|IceHammerGold|Gold Icecrusher|Unique|h:12227137860|12227137860|0
Knife|IceHammerRed|Red Icecrusher|Unique|h:12227186408|12227186408|0
Knife|IceHammerSilver|Silver Icecrusher|Unique|h:12227142478|12227142478|0
Knife|IceShard|Ice Shard|Godly|h:1268710824|1268710824|0
Knife|Icewing|Icewing|Ancient|h:2669997196|3183085102|0
Knife|Icicles_K_2018|Icicles|Rare|h:2669639638|2669639638|0
Knife|Igloo_K_2024|Igloo|Common|a:73203940450745|73203940450745|0
Knife|Indy|Indy|Common|h:305506951|305506951|0
Knife|Infected|Infected|Common|h:200953094|200953094|0
Knife|Infected_K_2022|Infected|Common|h:11254175272|11254175272|0
Knife|Jack|Jack|Rare|h:315099010|315099010|0
Knife|Jack_K_2022|Lantern|Uncommon|h:11254093910|11254093910|0
Knife|JD|JD|Legendary|h:566867312|566867312|0
Knife|Jellyfish_K_2024|Jellyfish|Uncommon|a:0|18322181701|0
Knife|Jigsaw|Jigsaw|Uncommon|h:365569126|365569126|0
Knife|Knife1|Splitter|Classic|a:143820641|473574001|0
Knife|Kool|Yellow|Common|h:473625906|473625906|0
Knife|Korblox|Korblox|Rare|h:315501501|315501501|0
Knife|Kraken_K_2024|Kraken|Rare|a:0|116059045830205|0
Knife|Krypto|Krypto|Rare|a:198458841|198440414|0
Knife|Laser_K_2026|Laser|Rare|a:76785021563290|76785021563290|0
Knife|Latte_K_2023|Latte|Legendary|h:15413114703|15413114703|0
Knife|Lava_K_2025|Lava|Uncommon|a:131417913843701|131417913843701|0
Knife|Leaf|Leaf|Common|h:4659636452|4659636452|0
Knife|Leaves_K_2023|Leaves|Common|h:15091400883|15091400883|0
Knife|Leaves_K_2025|Leaves|Common|a:73486056426142|73486056426142|0
Knife|Lights_K_2019|Lights|Uncommon|h:4534858185|4534858185|0
Knife|Lights_K_2025|Lights|Common|a:71228862432065|71228862432065|0
Knife|Linked|Linked|Common|a:198453528|198433893|0
Knife|LMFAO|Pink|Uncommon|h:473626473|473626473|0
Knife|Log|Log|Common|h:365567962|365567962|0
Knife|Logchopper|Logchopper|Ancient|h:4528268775|4535644282|0
Knife|LogchopperBlue|Blue Logchopper|Unique|h:4753353471|4753353471|0
Knife|LogchopperBronze|Bronze Logchopper|Unique|h:4753354123|4753354123|0
Knife|LogchopperGold|Gold Logchopper|Unique|h:4753354638|4753354638|0
Knife|LogchopperSilver|Silver Logchopper|Unique|h:4753352581|4753352581|0
Knife|Logcutter_K_2024|Logcutter|Rare|a:71088901904009|71088901904009|0
Knife|Love|Love|Common|h:196750845|196750845|0
Knife|Love_K_2023|Love|Common|h:12339328595|12339328595|0
Knife|Lovely|Lovely|Common|h:4659635584|4659635584|0
Knife|Lucky|Lucky|Uncommon|h:365569265|365569265|0
Knife|Magma_K_2021|Magma|Rare|h:7800225996|7800225996|0
Knife|MagmaK|Magma|Rare|h:1133317890|1133317890|0
Knife|Marble_K_2023|Marble|Uncommon|h:12965302237|12965302237|0
Knife|Marley|Green|Common|h:473625785|473625785|0
Knife|Melon|Melon|Uncommon|h:315501369|315501369|0
Knife|Meltdown_K_2023|Meltdown|Uncommon|h:15091340751|15091340751|0
Knife|Midnight|Midnight|Legendary|a:197664126|197663897|0
Knife|Missing|Missing|Uncommon|a:198455936|198439692|0
Knife|Mistletoe_K_2022|Mistletoe|Uncommon|h:11834394793|11834394793|0
Knife|MLG|Shiny|Legendary|h:473626979|473626979|0
Knife|molten|TestItem|Common|h:11254158802|11254158802|0
Knife|MoltenKnife|Molten|Rare|h:235371809|235371809|0
Knife|Monster_K_2024|Monster|Uncommon|a:0|109292073070223|0
Knife|Moon_K_2021|Moon|Common|h:7800224197|7800224197|0
Knife|Moons|Moons|Uncommon|h:531873154|531873154|0
Knife|Moons_K_2024|Moons|Uncommon|a:0|91446990047399|0
Knife|Mortal|Mortal|Godly|a:72199828838672|72199828838672|0
Knife|MortalChroma|Mortal|Godly|t:85510985265018|72199828838672|1
Knife|Mummified|Mummified|Common|h:4210946577|4210946577|0
Knife|Mummy_K_2020|Mummy|Uncommon|h:5866447521|5866447521|0
Knife|MummyK|Mummy|Uncommon|h:1133352032|1133352032|0
Knife|MummyK2018|Mummy|Uncommon|h:2513733542|2513733542|0
Knife|Musical|Musical|Rare|h:365569566|365569566|0
Knife|Nebula|Nebula|Godly|h:6598123521|6598123521|0
Knife|Neon|Neon|Common|h:159746637|198566885|0
Knife|Neopolitan_K_2026|Neopolitan|Uncommon|a:73980008491741|73980008491741|0
Knife|Nether|Nether|Rare|a:197657098|197656593|0
Knife|Nightblade|Nightblade|Godly|h:475478854|475478854|0
Knife|NikKnife|Nik\'s Scythe|Ancient|h:2533350813|2533351841|0
Knife|Noodle_K_2023|Pool Noodle|Uncommon|t:13944133313|13944132845|0
Knife|Nova|Nova|Rare|h:235371686|235371686|0
Knife|Oily|Oily|Common|h:315501170|315501170|0
Knife|Ollie|Ollie|Common|h:305504399|305504399|0
Knife|OrangeMarble|Orange Marble|Rare|h:531873011|531873011|0
Knife|OrangeSeer|Orange Seer|Godly|t:3184139504|3184124504|0
Knife|Ornament1|Ornament|Common|h:331745428|331745428|0
Knife|Ornament2|Ornament2|Common|h:331745341|331745341|0
Knife|Ornaments_K_2020|Ornaments|Common|h:6121853160|6121853160|0
Knife|Ornaments_K_2025|Ornaments|Uncommon|a:132504094164819|132504094164819|0
Knife|OverseerKnife|Overseer|Legendary|a:198458910|198441413|0
Knife|Painted_K_2023|Painted|Rare|h:12965311567|12965311567|0
Knife|Palms_K_2024|Palms|Legendary|a:0|18322137551|0
Knife|Paper|Paper|Uncommon|h:235366870|235366870|0
Knife|Passion|Passion|Common|h:363150334|363150334|0
Knife|Patrick|Patrick|Common|h:383476085|383476085|0
Knife|Pearl_K|Pearl|Godly|a:0|18322621319|0
Knife|Penguin_K_2025|Penguin|Common|a:93320180084418|93320180084418|0
Knife|Pepper|Brown|Common|h:473625645|473625645|0
Knife|Peppermint|Peppermint|Godly|h:6076067750|6085035357|0
Knife|Peppermint_K_2025|Peppermint|Common|a:84605926178412|84605926178412|0
Knife|Phantom|Phantom|Common|h:1133332075|1133332075|0
Knife|Phantom2022|Phantom|Godly|h:11229732037|11229732037|0
Knife|Phaser_K_2026|Phaser|Rare|a:88433569053641|88433569053641|0
Knife|Pier_K_2026|Pier|Rare|a:127570773123670|127570773123670|0
Knife|Pine_K_2019|Pine|Common|h:4534855710|4534855710|0
Knife|Pixel|Pixel|Godly|h:365347166|473573054|0
Knife|Plasmablade|Plasmablade|Godly|h:10014680882|10014680882|0
Knife|Plasmite|Plasmite|Legendary|h:161369368|196750899|0
Knife|PolarBear_K_2025|Polar Bear|Uncommon|a:120422092957504|120422092957504|0
Knife|Pool_K_2025|Pool|Uncommon|a:112511843095202|112511843095202|0
Knife|PopArt_K_2025|Pop Art|Rare|a:123269723073737|123269723073737|0
Knife|Popsicle_K_2023|Popsicle|Uncommon|t:13944131578|13944131195|0
Knife|Portal_K_2020|Portal|Rare|h:5866444722|5866444722|0
Knife|Potion|Potion|Uncommon|h:1133366632|1133366632|0
Knife|PotionK2018|Potion|Uncommon|h:2513733987|2513733987|0
Knife|PredatorKnife|Predator|Legendary|h:235372015|235372015|0
Knife|Present|Present|Common|h:1268699212|1268699212|0
Knife|Present_K_2023|Present|Common|h:15635553149|15635553149|0
Knife|Prism|Prism|Common|h:306046703|306046703|0
Knife|Prismatic|Prismatic|Godly|h:5360359935|5360359935|0
Knife|Pumpkin_K_2020|Pumpkin|Uncommon|h:5872490600|5872490600|0
Knife|Pumpking|Pumpking|Godly|h:1133082421|1138143590|0
Knife|PumpkinPatch|Pumpkin|Common|h:4210931354|4210931354|0
Knife|PumpkinPatch_K_2025|Pumpkin|Uncommon|a:119626042140839|119626042140839|0
Knife|PumpkinPie_K_2023|Pumpkin Pie|Uncommon|h:15413117611|15413117611|0
Knife|PurpleSeer|Purple Seer|Godly|t:3184140119|3184125244|0
Knife|Rainbow|Rainbow|Rare|h:159747377|196750963|0
Knife|Rainbow_K|Rainbow|Godly|h:12966184630|12966184630|0
Knife|RandLuger|Glitch2|Common|h:196751515|196751515|0
Knife|Raven_K_2026|Raven|Rare|a:118998301681341|118998301681341|0
Knife|RBKnife|RB Knife|Common|h:5984754897|5984754897|0
Knife|RbxScary_K_2023|Ghoulish|Common|h:14967668214|14967668214|0
Knife|Reaver|Reaver|Rare|h:7791484774|7791484774|0
Knife|Reaver_Ancient|Reaver|Ancient|h:7791640819|7791640819|0
Knife|Reaver_Godly|Reaver|Godly|h:7791511648|7791511648|0
Knife|Reaver_Legendary|Reaver|Legendary|h:7791485669|7791485669|0
Knife|RedFire|Red Fire|Legendary|h:1269256860|1269256860|0
Knife|RedHallow|Red Hallow|Unique|h:2511343130|2511343130|0
Knife|RedIcebreaker|Red Icebreaker|Unique|h:6404129111|6404129111|0
Knife|RedSeer|Red Seer|Godly|t:3184139367|3184122829|0
Knife|Reindeer_K_2024|Reindeer|Common|a:109101361674956|109101361674956|0
Knife|Reindeer_K_2025|Reindeer|Common|a:122078592955794|122078592955794|0
Knife|Reptile|Reptile|Common|h:162672131|197499641|0
Knife|Retro_K_2025|Retro|Uncommon|a:85299848190695|85299848190695|0
Knife|Ribbon_K_2023|Ribbon|Common|h:15635552019|15635552019|0
Knife|Ribbons_K_2021|Ribbons|Common|h:8304754882|8304754882|0
Knife|Ripper_K_2020|Ripper|Legendary|h:5866441301|5866441301|0
Knife|Robot_K_2024|Robot|Rare|a:0|16959778188|0
Knife|Rose_K_2023|Rose|Uncommon|h:12339325736|12339325736|0
Knife|Roses|Roses|Common|h:363352002|363352002|0
Knife|Rune|Rune|Legendary|h:3183607894|3183607894|0
Knife|Runic_K_2022|Curse|Rare|h:11254123390|11254123390|0
Knife|Sakura_K|Sakura|Godly|h:12339366064|12339366064|0
Knife|Sand_K_2026|Sand|Common|a:138109619662236|138109619662236|0
Knife|Sandy|Sandy|Common|h:365568056|365568056|0
Knife|Santa|Santa|Common|h:331746096|331746096|0
Knife|Santa2017|Santa|Common|h:1268703618|1268703618|0
Knife|Santa_K_2018|Santa|Common|h:2669637780|2669637780|0
Knife|SantasMagic|Santa\'s Magic|Legendary|h:4535483042|4535483042|0
Knife|SantasSpirit|Santa\'s Spirit|Legendary|h:6123357775|6123357775|0
Knife|Saw|Saw|Godly|t:3187397991|235381341|0
Knife|SawChroma|Saw|Godly|t:3187398132|3187392992|1
Knife|Scarf_K_2023|Scarf|Common|h:15415482999|15415482999|0
Knife|Scarytree_K_2026|Scarytree|Common|a:111565010485529|111565010485529|0
Knife|Scratch|Scratch|Legendary|h:531873371|531873371|0
Knife|ScratchBlue|Scratch|Legendary|h:1133316381|1133316381|0
Knife|Scythe|Batwing|Ancient|h:375690925|2511791893|0
Knife|Season1TestKnife|S1 Test Knife|Common|a:191788694|196751515|0
Knife|SeerChroma|Seer|Godly|t:3184140321|3184125538|1
Knife|Serpent_K_2026|Serpent|Rare|a:134945464741168|134945464741168|0
Knife|Shaded|Shaded|Common|h:4659636085|4659636085|0
Knife|ShadowKnife|Shadow|Classic|a:144070096|474030882|0
Knife|Sharky_K_2024|Sharky|Rare|a:0|18322179563|0
Knife|Sidewinder|Sidewinder|Common|h:305503783|305503783|0
Knife|SilentNight_K_2020|Silent Night|Rare|h:6121851313|6121851313|0
Knife|SilverCandy|Silver Candy|Unique|h:1520190188|1520190188|0
Knife|SilverHallow|Silver Hallow|Unique|h:2511341094|2511341094|0
Knife|SilverIcebreaker|Silver Icebreaker|Unique|h:6404126280|6404126280|0
Knife|SilverVampiresEdge|Silver Vamp\'s Edge|Unique|h:12253494893|6084840560|0
Knife|Skelly_K_2026|Skelly|Uncommon|a:138633100901651|138633100901651|0
Knife|SketchYT|Sketchy|Common|h:546161470|546161470|0
Knife|Skool|Skool|Common|h:295269977|295269977|0
Knife|Skull_K_2023|Etched|Common|h:15091321393|15091321393|0
Knife|Skulls|Skulls|Legendary|h:4210915060|4210915060|0
Knife|Skulls_K_2021|Skulls|Uncommon|h:7800220325|7800220325|0
Knife|Skulls_K_2026|Skulls|Common|a:81097195353289|81097195353289|0
Knife|Skyline_K_2025|Skyline|Common|a:75608370390005|75608370390005|0
Knife|Slashed_K_2020|Slashed|Common|h:5929317433|5929317433|0
Knife|Slasher|Slasher|Godly|t:3187398274|315506122|0
Knife|SlasherChroma|Slasher|Godly|t:3187398385|3187393285|1
Knife|Slate|Slate|Common|a:198453556|198434520|0
Knife|Sleigh_K_2024|Sleigh|Rare|a:74917318027165|74917318027165|0
Knife|SlimeK|Slime|Common|h:2513734227|2513734227|0
Knife|SlimyK|Slimy|Common|h:4210932676|4210932676|0
Knife|SlouseClown|Clown|Unique|h:315501118|315501118|0
Knife|SnakebiteK|Snakebite|Rare|h:4210939388|4210939388|0
Knife|Snoop|Red|Uncommon|h:473626150|473626150|0
Knife|Snowball_K_2025|Snowball|Common|a:119914093248842|119914093248842|0
Knife|SnowDagger|Snow Dagger|Godly|a:95328449981238|95328449981238|0
Knife|SnowDaggerBronze|Bronze Snow Dagger|Unique|a:134312132943601|134312132943601|0
Knife|SnowDaggerChroma|Snow Dagger|Godly|t:128749805685925|95328449981238|1
Knife|SnowDaggerGold|Gold Snow Dagger|Unique|a:70701057041846|70701057041846|0
Knife|SnowDaggerRed|Red Snow Dagger|Unique|a:87617250559234|87617250559234|0
Knife|SnowDaggerSilver|Silver Snow Dagger|Unique|a:128427983277729|128427983277729|0
Knife|Snowfall_K_2023|Snowfall|Common|h:15635568751|15635568751|0
Knife|Snowflake|Snowflake|Godly|h:1268932977|1268932977|0
Knife|Snowflake_K_2018|Snowflake|Uncommon|h:2669639913|2669639913|0
Knife|Snowflake_K_2022|Snowflake|Uncommon|h:11834397133|11834397133|0
Knife|Snowflakes_K_2019|Snowflakes|Common|h:4534855045|4534855045|0
Knife|Snowflakes_K_2020|Snowflakes|Rare|h:6123338102|6123338102|0
Knife|Snowglobe_K_2023|Snowglobe|Rare|h:15635576863|15635576863|0
Knife|Snowman|Snowman|Uncommon|h:331745799|331745799|0
Knife|Snowman_K_2018|Snowman|Common|h:2669640152|2669640152|0
Knife|Snowman_K_2021|Snowman|Uncommon|h:8304753468|8304753468|0
Knife|Snowman_K_2022|Snowman|Common|h:11834391469|11834391469|0
Knife|Snowman_K_2024|Snowman|Uncommon|a:85751270338066|85751270338066|0
Knife|Snowstorm|Snowstorm|Godly|a:70973050894155|70973050894155|0
Knife|SnowstormChroma|Snowstorm|Godly|t:94202294092932|70973050894155|1
Knife|Snowy|Snowy|Uncommon|h:332011125|332011125|0
Knife|Snowy2017|Snowy|Rare|h:1268705947|1268705947|0
Knife|Soda_K_2025|Soda|Uncommon|a:89899263078420|89899263078420|0
Knife|Sorry|Corrupt|Unique|h:197879343|197879343|0
Knife|Space|Space|Rare|h:3183607442|3183607442|0
Knife|Sparkle1|Sparkle1|Common|h:310709709|310709709|0
Knife|Sparkle10|Sparkle10|Common|h:310715768|310715768|0
Knife|Sparkle2|Sparkle2|Common|h:310710191|310710191|0
Knife|Sparkle3|Sparkle3|Common|h:310710694|310710694|0
Knife|Sparkle4|Sparkle4|Common|h:310712788|310712788|0
Knife|Sparkle5|Sparkle5|Common|h:310713235|310713235|0
Knife|Sparkle6|Sparkle6|Common|h:310713648|310713648|0
Knife|Sparkle7|Sparkle7|Common|h:310714089|310714089|0
Knife|Sparkle8|Sparkle8|Common|h:310714407|310714407|0
Knife|Sparkle9|Sparkle9|Common|h:310715104|310715104|0
Knife|Spearmint_K_2025|Spearmint|Rare|a:98506456649552|98506456649552|0
Knife|Spectral_K_2021|Spectral|Legendary|h:7800226793|7800226793|0
Knife|Spectrum|Spectrum|Rare|a:198458862|198441038|0
Knife|Spider|Spider|Godly|h:315120760|473571549|0
Knife|Spider_K_2023|Spider|Common|h:15091399982|15091399982|0
Knife|Splash|Splash|Legendary|h:235371439|235371439|0
Knife|Splatter|Splatter|Common|h:16964346058|16964346058|0
Knife|Spring_K_2024|Spring|Rare|a:0|16959775902|0
Knife|Squire|Squire|Rare|h:315501560|315501560|0
Knife|Stainless|Stainless|Common|h:235366771|235366771|0
Knife|Stalker|Stalker|Uncommon|a:198455980|198439107|0
Knife|Starfish_K_2024|Starfish|Common|a:0|18322176343|0
Knife|Starry_K_2021|Starry|Rare|h:8304757707|8304757707|0
Knife|Starry_K_2026|Starry|Uncommon|a:130537925107449|130537925107449|0
Knife|Stars_K_2023|Stars|Uncommon|h:15635559978|15635559978|0
Knife|Static|Static|Common|h:365568163|365568163|0
Knife|Steel_K_2023|Steel|Uncommon|h:15091405483|15091405483|0
Knife|Stickers_K_2021|Stickers|Common|h:7800229084|7800229084|0
Knife|Stickers_K_2022|Stickers|Common|h:11254067158|11254067158|0
Knife|Stickers_K_2024|Stickers|Common|a:0|120248733900674|0
Knife|Stickers_K_2025|Stickers|Common|a:98868784444742|98868784444742|0
Knife|Stickers_X_K_2024|Stickers|Common|a:83843575465564|83843575465564|0
Knife|StickersH_K_2025|Stickers|Common|a:100461386281007|100461386281007|0
Knife|StickersT2025|Stickers|Common|a:115280072896190|115280072896190|0
Knife|StickersX25|Stickers|Common|a:115280072896190|115280072896190|0
Knife|StickersX_K_2022|Stickers|Common|h:11834387858|11834387858|0
Knife|StickersX_K_2025|Stickers|Common|a:102283625659356|102283625659356|0
Knife|Stockings_K_2020|Stockings|Common|h:6123335682|6123335682|0
Knife|Stockings_K_2022|Stockings|Uncommon|h:11834392930|11834392930|0
Knife|Storm_K_2024|Storm|Rare|a:0|97369825731567|0
Knife|Strawberries_K_2026|Strawberries|Common|a:73897192147749|73897192147749|0
Knife|Striped_K_2025|Striped|Common|a:136747578920542|136747578920542|0
Knife|Sub|Sub|Common|h:546159250|546159250|0
Knife|Summer_Stickers_K_2023|Stickers|Common|t:13944129977|13944129596|0
Knife|SunsetKnife|Sunset|Godly|a:103526268515240|103526268515240|0
Knife|SunsetKnifeChroma|Sunset|Godly|t:118232478609755|103526268515240|1
Knife|Survivors_K_2022|Makeshift|Rare|h:11254180750|11254180750|0
Knife|Sweater|Sweater|Uncommon|h:1268704902|1268704902|0
Knife|Sweater_K_2018|Sweater|Uncommon|h:2669640567|2669640567|0
Knife|Sweater_K_2025|Sweater|Uncommon|a:102130993592804|102130993592804|0
Knife|Sweet|Sweet|Godly|a:126937716954396|126937716954396|0
Knife|Sweet_K_2026|Yummy|Rare|a:113677688954146|113677688954146|0
Knife|SweetChroma|Sweet|Godly|t:90923771881248|126937716954396|1
Knife|Sweetheart|Sweetheart|Common|h:363150761|363150761|0
Knife|Swirl_K_2021|Swirl|Rare|h:8304757110|8304757110|0
Knife|SwirlyAxe|Swirly Axe|Ancient|h:8304801000|8304801000|0
Knife|SwirlyAxeBlue|Blue Swirly|Unique|h:9552048857|9552048857|0
Knife|SwirlyAxeBronze|Bronze Swirly|Unique|h:9552050165|9552050165|0
Knife|SwirlyAxeGold|Gold Swirly|Unique|h:9552054920|9552054920|0
Knife|SwirlyAxeSilver|Silver Swirly|Unique|h:9552051805|9552051805|0
Knife|SwirlyBlade|Swirly Blade|Godly|h:8304805693|8304805693|0
Knife|Synthwave|Synthwave|Rare|a:84935740002917|84935740002917|0
Knife|Synthwave_Ancient|Synthwave|Ancient|a:133828016595037|133828016595037|0
Knife|Synthwave_Blue|Blue Synthwave|Unique|a:0|122762984016505|0
Knife|Synthwave_Bronze|Bronze Synthwave|Unique|a:0|72230744607038|0
Knife|Synthwave_Godly|Synthwave|Godly|a:116075729415230|15683175970|0
Knife|Synthwave_Gold|Gold Synthwave|Unique|a:0|138834911796124|0
Knife|Synthwave_Legendary|Synthwave|Legendary|a:132040985617451|132040985617451|0
Knife|Synthwave_Silver|Silver Synthwave|Unique|a:0|103455022994358|0
Knife|Tailslide|Tailslide|Common|h:305506822|305506822|0
Knife|TheSeer|Seer|Godly|t:3184139765|198441783|0
Knife|Tides|Tides|Godly|t:3187398809|473569625|0
Knife|TidesChroma|Tides|Godly|t:3187398906|3187394934|1
Knife|Tiger|Tiger|Uncommon|h:3183606579|3183606579|0
Knife|TimeKnife|Prince|Classic|a:143917700|473575049|0
Knife|TNL|TNL|Common|h:201542790|201542790|0
Knife|Tourist_K_2026|Tourist|Common|a:135606903872678|135606903872678|0
Knife|ToxicK|Toxic|Rare|h:2513734535|2513734535|0
Knife|Toy_K_2023|Toy|Common|t:13944128440|13944127959|0
Knife|Traveler_K_2023|Traveler|Legendary|h:15091407901|15091407901|0
Knife|TravelerAxe|Traveler\'s Axe|Ancient|h:15070870271|15070870271|0
Knife|TravelerAxeBronze|Bronze Traveler\'s|Unique|h:15695407020|15695407020|0
Knife|TravelerAxeGold|Gold Traveler\'s|Unique|h:15695408631|15695408631|0
Knife|TravelerAxeRed|Red Traveler\'s|Unique|h:15695405379|15695405379|0
Knife|TravelerAxeSilver|Silver Traveler\'s|Unique|h:15695407742|15695407742|0
Knife|Treats_K_2025|Treats|Uncommon|a:115298865715727|115298865715727|0
Knife|Tree|Tree|Legendary|h:331745577|331745577|0
Knife|Tree2017|Tree|Uncommon|h:1268704124|1268704124|0
Knife|Tree_K_2021|Tree|Uncommon|h:8304756423|8304756423|0
Knife|Tree_K_2022|Tree|Rare|h:11834400185|11834400185|0
Knife|Tree_K_2023|Tree|Rare|h:15635563249|15635563249|0
Knife|TreeKnife2023|Evergreen|Godly|t:15694357137|15667157715|0
Knife|TreeKnife2023Chroma|Evergreen|Godly|t:15694192241|15694110573|1
Knife|Trees_K_2020|Trees|Common|h:6123336879|6123336879|0
Knife|Tropical_K_2025|Tropical|Rare|a:111291962899457|111291962899457|0
Knife|Tulip|Tulip|Common|h:387874661|387874661|0
Knife|Turkey2023|Turkey|Godly|t:15413162319|15413149176|0
Knife|Turtle_K_2024|Turtle|Uncommon|a:0|18322166908|0
Knife|Turtles_K_2026|Turtles|Uncommon|a:77271917200992|77271917200992|0
Knife|UFOKnife|Alienbeam|Godly|a:77607127867154|77607127867154|0
Knife|UFOKnifeChroma|Alienbeam|Godly|a:104256106059730|77607127867154|1
Knife|UFOs_K_2025|UFOs|Common|a:97641024072972|97641024072972|0
Knife|Valentine|Valentine|Common|a:363362726|363150149|0
Knife|Vampire|Vampire|Uncommon|h:531873248|531873248|0
Knife|Vampire_K_2022|Vampire|Legendary|h:11254125546|11254125546|0
Knife|VampireAxe|Vampire\'s Axe|Ancient|a:0|130837676383567|0
Knife|VampireAxe_Bronze|Vampire\'s Axe|Unique|a:0|130837676383567|0
Knife|VampireAxe_Gold|Vampire\'s Axe|Unique|a:0|130837676383567|0
Knife|VampireAxe_Purple|Vampire\'s Axe|Unique|a:0|130837676383567|0
Knife|VampireAxe_Silver|Vampire\'s Axe|Unique|a:0|130837676383567|0
Knife|VampireK2018|Vampire|Rare|h:2513734708|2513734708|0
Knife|VampiresEdge|Vampire\'s Edge|Godly|h:5873256998|5873256998|0
Knife|Vines_K_2023|Vines|Common|h:15091325210|15091325210|0
Knife|Virtual|Virtual|Godly|h:386276987|386276987|0
Knife|VoidRbx|Void|Uncommon|h:11548082732|11548082732|0
Knife|Vortex|Vortex|Rare|h:235371508|235371508|0
Knife|Wanwood|Wanwood|Uncommon|a:192132094|196751441|0
Knife|Watcher_K_2021|Watcher|Rare|h:7800227475|7800227475|0
Knife|Waves_K|Waves|Godly|t:13933066522|13945892398|0
Knife|Waves_K_2024|Waves|Rare|a:0|18322178053|0
Knife|Wavy_K_2024|Wavy|Common|a:0|16959755393|0
Knife|Web|Web|Legendary|h:315104004|315104004|0
Knife|WebbedK|Webbed|Common|h:4210949599|4210949599|0
Knife|Webs|Webs|Uncommon|h:1133325465|1133325465|0
Knife|Whiteout|Whiteout|Common|a:191788694|196751515|0
Knife|WintersEdge|Winter\'s Edge|Godly|h:1268708987|1268708987|0
Knife|Witch|Witch|Common|h:531873553|531873553|0
Knife|Witch_K_2022|Witchbrew|Uncommon|h:11254115609|11254115609|0
Knife|WitchBrew_K_2024|Witch\'s Brew|Uncommon|a:0|108331177567412|0
Knife|Witched|Witched|Legendary|h:4210938270|4210938270|0
Knife|Wolf|Wolf|Uncommon|h:531873487|531873487|0
Knife|Wood_K_2023|Wood|Common|h:15091401811|15091401811|0
Knife|Wraith_K_2022|Wraith|Rare|h:11254118399|11254118399|0
Knife|WraithKnife|Spirit|Godly|a:0|107190526940939|0
Knife|Wrapped|Wrapped|Uncommon|h:331745500|331745500|0
Knife|Wrapped_K_2018|Wrapped|Common|h:2669640357|2669640357|0
Knife|Wrapped_K_2022|Wrapped|Common|h:11834403282|11834403282|0
Knife|Wrapped_K_2024|Wrapped|Uncommon|a:72638846676083|72638846676083|0
Knife|Wreaths_K_2024|Wreaths|Uncommon|a:78432760615312|78432760615312|0
Knife|Xbox|Xbox|Common|h:439325100|439325100|0
Knife|Xeno_K_2025|Xeno|Rare|a:80492487454400|80492487454400|0
Knife|XenoKnife|Xenoknife|Godly|a:115021756767182|100576599313371|0
Knife|Xmas|Xmas|Godly|h:332077449|473572568|0
Knife|XmasStickers_K_2021|Stickers|Common|h:8304755417|8304755417|0
Knife|YellowSeer|Yellow Seer|Godly|t:3184139648|3184124768|0
Knife|Zombie|Zombie|Common|h:1133331875|1133331885|0
Knife|Zombie_K_2021|Zombie|Uncommon|h:7800222975|7800222975|0
Knife|Zombie_K_2023|Zombie|Uncommon|h:15091339932|15091339932|0
Knife|ZombieBat|Bat|Godly|h:11229814357|11229814357|0
Knife|ZombieK2018|Zombie|Uncommon|h:2513734908|2513734908|0
Knife|Zombified_K_2022|Zombified|Rare|h:11254182560|11254182560|0
Knife|ZombifiedK|Zombified|Uncommon|h:4210928053|4210928053|0
Gun|Ace|Ace|Rare|h:238546577|238546577|0
Gun|AduriteGun|Adurite|Uncommon|h:175668921|196752289|0
Gun|Aid|Juice|Common|h:203807397|203807397|0
Gun|Aliens_G_2021|Aliens|Common|h:7800250906|7800250906|0
Gun|AmericaGun|America|Classic|a:164676043|196751752|0
Gun|Amerilaser|Amerilaser|Godly|h:446050753|446050753|0
Gun|Apoc_G_2022|Apocalypse|Common|h:11255501940|11255501940|0
Gun|Aquarium_G_2025|Aquarium|Legendary|a:129460052425837|129460052425837|0
Gun|Arctic_G_2022|Arctic|Legendary|h:11834443783|11834443783|0
Gun|Asteroid|Asteroid|Common|h:476599365|476599365|0
Gun|Aurora_G_2019|Aurora|Rare|h:4534875165|4534875165|0
Gun|Aurora_G_2021|Aurora|Legendary|h:8304766165|8304766165|0
Gun|AuroraGun|Borealis|Godly|a:108635848059846|108635848059846|0
Gun|Bacon|Bacon|Rare|h:238546467|238546467|0
Gun|Bats_G_2024|Bats|Common|a:0|71258273720666|0
Gun|BatsG|Bats|Common|h:2513741174|2513741174|0
Gun|Bauble|Bauble|Godly|a:84481559639371|84481559639371|0
Gun|BaubleChroma|Bauble|Godly|a:137938731902685|84481559639371|1
Gun|BigKill|Big Kill|Common|h:162669041|196752330|0
Gun|Biogun|Biogun|Uncommon|h:4659627458|4659627458|0
Gun|Bit|Bit|Common|h:238549030|238549030|0
Gun|Blaster|Blaster|Godly|h:386277381|386277381|0
Gun|Bleed|Rupture|Legendary|h:315100702|315100702|0
Gun|Blizzard|Blizzard|Godly|a:88928894807422|88928894807422|0
Gun|BlizzardChroma|Blizzard|Godly|t:139495852635932|88928894807422|1
Gun|Blossom_G|Blossom|Godly|h:12339377105|12339377105|0
Gun|BlueHarvester|Blue Harvester|Unique|h:8194219645|8194219645|0
Gun|BluesteelGun|Bluesteel|Uncommon|h:162668203|196752379|0
Gun|BlueSugar|Blue Sugar|Unique|t:3215355152|3215262120|0
Gun|Bombs_G_2026|Bombs|Common|a:87044885626913|87044885626913|0
Gun|Bones2019|Bones|Uncommon|h:4210926347|4210926347|0
Gun|Brains_G_2022|Brains|Uncommon|h:11284145298|11284145298|0
Gun|Bramble_G_2026|Bramble|Common|a:100301080549948|100301080549948|0
Gun|BronzeHarvester|Bronze Harvester|Unique|h:8194221072|8194221072|0
Gun|BronzeIceblaster|Bronze Iceblaster|Unique|h:6404167442|6404167442|0
Gun|BronzeSugar|Bronze Sugar|Unique|t:3215355397|3215261913|0
Gun|Butterflies_G_2025|Butterflies|Rare|a:135662872427976|135662872427976|0
Gun|Camo|Camo|Uncommon|h:160024789|196752456|0
Gun|Candied_G_2022|Candied|Common|h:11834435627|11834435627|0
Gun|Candleflame_G_2024|Candleflame|Rare|a:0|90595111293037|0
Gun|CandyCorn_G_2020|Candy Corn|Common|h:5866454590|5866454590|0
Gun|CandyCorn_G_2022|Candy Corn|Common|h:11255558166|11255558166|0
Gun|CandyCorn_G_2024|Candy Corn|Common|a:0|117473869340749|0
Gun|CandyCorn_G_2025|Candy Corn|Common|a:129781304866793|129781304866793|0
Gun|CandyCorn_G_2026|CandyCorn|Common|a:129860191945341|129860191945341|0
Gun|CandySwirl_G_2019|Candy Swirl|Rare|h:4534874602|4534874602|0
Gun|Cane_G_2018|Cane|Rare|h:2669785546|2669785546|0
Gun|Cane_G_2021|Cane|Common|h:8304768700|8304768700|0
Gun|CaneGun|Cane|Rare|h:332497187|332497187|0
Gun|Canes_G_2023|Canes|Uncommon|h:15635558982|15635558982|0
Gun|Carrot_G_2024|Carrot|Uncommon|a:0|16960082652|0
Gun|Carved_G_2020|Carved|Common|h:5866457985|5866457985|0
Gun|Cat_G_2021|Cat|Common|h:7800253444|7800253444|0
Gun|Catseye_G_2026|Catseye|Rare|a:76987905535653|76987905535653|0
Gun|Caution|Caution|Uncommon|h:238546422|238546422|0
Gun|Cavern_G_2019|Cavern|Legendary|h:4534875511|4534875511|0
Gun|Cheddar|Cheddar|Uncommon|h:203808317|203808317|0
Gun|Cherries_G_2026|Cherries|Common|a:96164363513384|96164363513384|0
Gun|ChromaDarkbringer|Darkbringer|Godly|a:4751507011|4751501078|1
Gun|ChromaLightbringer|Lightbringer|Godly|a:4751507078|4751500761|1
Gun|Chromatic_G_2023|Chromatic|Legendary|h:12965339774|12965339774|0
Gun|Clown_G|Clown|Common|h:4659627976|4659627976|0
Gun|Clown_G_2024|Clown|Uncommon|a:0|71982363966070|0
Gun|Clownfish_G_2024|Clownfish|Common|a:0|18322197952|0
Gun|Coal_G_2018|Coal|Common|h:2669784920|2669784920|0
Gun|Coal_G_2021|Coal|Common|h:8304769409|8304769409|0
Gun|Coal_G_2022|Coal|Common|h:11834434264|11834434264|0
Gun|Cola|Soda|Uncommon|h:238546400|238546400|0
Gun|Cold|Cold|Common|h:161309889|196752499|0
Gun|Constellation|Constellation|Godly|a:114197436469014|114197436469014|0
Gun|Constellation_Bronze|Bronze Constellation|Unique|a:112811587103866|112811587103866|0
Gun|Constellation_G_2024|Nightsky|Legendary|a:94311965719769|94311965719769|0
Gun|Constellation_Gold|Gold Constellation|Unique|a:132975248521820|132975248521820|0
Gun|Constellation_Red|Red Constellation|Unique|a:85766514163212|85766514163212|0
Gun|Constellation_Silver|Silver Constellation|Unique|a:100747436297625|100747436297625|0
Gun|ConstellationChroma|Constellation|Godly|a:98517109155878|114197436469014|1
Gun|Cookie_G_2021|Cookie|Uncommon|h:8304771148|8304771148|0
Gun|Cracks_G_2021|Cracks|Common|h:7800254737|7800254737|0
Gun|Cursed_G_2024|Cursed|Legendary|a:0|122855768693454|0
Gun|Dark_G_2023|Darkgun|Rare|h:15091406343|15091406343|0
Gun|Darkbringer|Darkbringer|Godly|a:4751387674|4749071819|0
Gun|Darkness_G_2022|Darkness|Common|h:11255507374|11255507374|0
Gun|Darkshot|Darkshot|Godly|h:15080280688|15080280688|0
Gun|Dartbringer|Dartbringer|Unique|h:8626617523|8626617523|0
Gun|DefaultGun|Default Gun|Common|a:197518111|196751820|0
Gun|Disint|Laser|Classic|a:54798135|196751943|0
Gun|Drool_G_2026|Drool|Uncommon|a:127882805300276|127882805300276|0
Gun|Duckies_G_2026|Duckies|Common|a:124567820488562|124567820488562|0
Gun|ElderwoodGun|Elderwood Revolver|Godly|h:4468571736|4211142894|0
Gun|ElderwoodGunBlue|Blue Elderwood|Unique|h:4468574885|4468574885|0
Gun|ElderwoodGunBronze|Bronze Elderwood|Unique|h:4468585407|4468585407|0
Gun|ElderwoodGunGold|Gold Elderwood|Unique|h:4468584345|4468584345|0
Gun|ElderwoodGunSilver|Silver Elderwood|Unique|h:4468583758|4468583758|0
Gun|Elf_G_2023|Elf|Common|h:15635569893|15635569893|0
Gun|ElfGun|Elf|Common|h:332767999|332767999|0
Gun|Emberbow|Emberbow|Ancient|a:109700223945658|109700223945658|0
Gun|EmberbowBlue|Blue Emberbow|Unique|a:125978007268096|125978007268096|0
Gun|EmberbowBronze|Bronze Emberbow|Unique|a:139484096143931|139484096143931|0
Gun|EmberbowChroma|Emberbow|Ancient|t:116169547934994|109700223945658|1
Gun|EmberbowGold|Gold Emberbow|Unique|a:71825759088413|71825759088413|0
Gun|EmberbowSilver|Silver Emberbow|Unique|a:140351131077947|140351131077947|0
Gun|Embergun_G_2026|Embergun|Legendary|a:112181366049612|112181366049612|0
Gun|Emptybringer|???|Godly|a:4751388150|4749071819|0
Gun|EmptybringerChroma|???|Godly|a:4751388150|4749071819|1
Gun|Energized_G_2025|Energized|Legendary|a:114403390530326|114403390530326|0
Gun|Engraved|Engraved|Common|h:203807690|203807690|0
Gun|Eyes_G_2020|Watcher|Common|h:5866459380|5866459380|0
Gun|Eyes_G_2025|Eyes|Uncommon|a:90751163516480|90751163516480|0
Gun|Fall_G_2025|Fall|Common|a:78153346812503|78153346812503|0
Gun|FallCamo_G_2021|Fall Camo|Uncommon|h:7800257544|7800257544|0
Gun|Fallout|Fallout|Common|h:175668592|196752601|0
Gun|Floatie_G_2024|Floatie|Uncommon|a:0|18322194067|0
Gun|Flora|Flora|Godly|t:139276091458016|138204709945147|0
Gun|Floral_G_2024|Floral|Rare|a:0|18323751219|0
Gun|Floral_G_2026|Floral|Uncommon|a:107508982214346|107508982214346|0
Gun|FlowerwoodGun|Flowerwood Gun|Godly|a:0|16963894455|0
Gun|Forest_G_2024|Forest|Uncommon|a:78199422065424|78199422065424|0
Gun|Fragile_G_2023|Fragile|Common|h:12965349193|12965349193|0
Gun|Frosted_G_2019|Frosted|Common|h:4534866678|4534866678|0
Gun|Frostfade_G_2023|Frostfade|Legendary|h:15635577623|15635577623|0
Gun|Frostflame_G_2024|Frostflame|Rare|a:114781759936576|114781759936576|0
Gun|Frozen_G_2019|Frozen|Uncommon|h:4534873956|4534873956|0
Gun|Frozen_G_2022|Frozen|Common|h:11834445016|11834445016|0
Gun|Frozen_G_2023|Frozen|Common|h:15635571468|15635571468|0
Gun|Frozen_G_2025|Frozen|Legendary|a:90622014285727|90622014285727|0
Gun|Galactic|Galactic|Rare|h:173913533|196752683|0
Gun|Ghastly_G_2023|Ghastly|Rare|h:15091342564|15091342564|0
Gun|Ghost_G_2026|Ghost|Uncommon|a:120512330305244|120512330305244|0
Gun|Ghostfire_G_2022|Ghostfire|Rare|h:11284140034|11284140034|0
Gun|GhostG2018|Ghost|Legendary|h:2513741407|2513741407|0
Gun|Ghosts_G_2020|Ghosts|Rare|h:5866465099|5866465099|0
Gun|Ghosts_G_2021|Wraiths|Uncommon|h:7800251557|7800251557|0
Gun|Gift_G_2020|Wrap|Uncommon|h:6121867603|6121867603|0
Gun|Giftbag_G_2020|Gift Bag|Common|h:6121864813|6121864813|0
Gun|Gifts_G_2019|Gifts|Common|h:4534867381|4534867381|0
Gun|Ginger_G_2018|Ginger|Legendary|h:2669785821|2669785821|0
Gun|Gingerbread_G_2019|Gingerbread|Uncommon|h:4534872116|4534872116|0
Gun|Gingerbread_G_2020|Gingerbread|Uncommon|h:6121860619|6121860619|0
Gun|Gingerbread_G_2021|Gingerbread|Uncommon|h:8304772140|8304772140|0
Gun|Gingerbread_G_2022|Gingerbread|Rare|h:11834442414|11834442414|0
Gun|Gingerbread_G_2025|Gingerbread|Uncommon|a:74908113882525|74908113882525|0
Gun|Gingercookie_G_2025|Gingercookie|Rare|a:99160839686845|99160839686845|0
Gun|GingerGun|Ginger|Rare|h:332497038|332497038|0
Gun|GingerLuger|Ginger Luger|Godly|h:2674983099|2674983099|0
Gun|Gingermint_G|Gingermint|Godly|h:11872179646|11872179646|0
Gun|Gingerscope|Gingerscope|Ancient|h:15666596216|15666469505|0
Gun|Gingerscope_Blue|Blue Gingerscope|Unique|a:0|16964462231|0
Gun|Gingerscope_Bronze|Bronze Gingerscope|Unique|a:0|16964465320|0
Gun|Gingerscope_Gold|Gold Gingerscope|Unique|a:0|16964471890|0
Gun|Gingerscope_Silver|Silver Gingerscope|Unique|a:0|16964468980|0
Gun|Glow_G_2026|Glow|Uncommon|a:103256722738134|103256722738134|0
Gun|GoldenGun|Golden|Classic|a:147835357|196751989|0
Gun|GoldHarvester|Gold Harvester|Unique|h:8194222523|8194222523|0
Gun|GoldIceblaster|Gold Iceblaster|Unique|h:6404165933|6404165933|0
Gun|GoldSugar|Gold Sugar|Unique|t:3215355797|3215260149|0
Gun|Gothic_G_2021|Gothic|Uncommon|h:7800253970|7800253970|0
Gun|GraveG|Grave|Common|h:2513731746|2513731746|0
Gun|GreenLuger|Green Luger|Godly|h:332044679|332044679|0
Gun|Gun1|Cowboy|Classic|a:144290769|196752052|0
Gun|Hacker|Hacker|Rare|h:203819271|203819271|0
Gun|Hallowgun|Hallowgun|Godly|h:5877089721|5878721461|0
Gun|Harvester|Harvester|Ancient|h:7800847534|7800847534|0
Gun|HauntedG|Haunted|Common|h:2513741901|2513741901|0
Gun|Hazard_G_2022|Hazard|Uncommon|h:11255505449|11255505449|0
Gun|Heartbreak_G_2026|Heartbreak|Rare|a:79235438948261|79235438948261|0
Gun|HL2|HL2|Common|h:238546100|238546100|0
Gun|Holly_G_2018|Holly|Uncommon|h:2669786261|2669786261|0
Gun|Hologram_G_2025|Hologram|Rare|a:108751717527377|108751717527377|0
Gun|Icebeam|Icebeam|Godly|h:8305000161|8311005531|0
Gun|Iceblaster|Iceblaster|Godly|h:6121579464|6125814417|0
Gun|IceCamo_G_2021|Ice Camo|Rare|h:8304767724|8304767724|0
Gun|Icedriller_G_2020|Icedriller|Legendary|h:6121866490|6121866490|0
Gun|Icepiercer|Icepiercer|Ancient|h:11874071041|11874071041|0
Gun|IcepiercerBronze|Bronze Icepiercer|Unique|h:12226920195|12226920195|0
Gun|IcepiercerGold|Gold Icepiercer|Unique|h:12226688172|12226688172|0
Gun|IcepiercerRed|Red Icepiercer|Unique|h:12227133450|12227133450|0
Gun|IcepiercerSilver|Silver Icepiercer|Unique|h:12226843957|12226843957|0
Gun|Icicles_G_2018|Icicles|Rare|h:2669786044|2669786044|0
Gun|Igloo_G_2024|Igloo|Common|a:95517099886712|95517099886712|0
Gun|Imbued|Imbued|Rare|h:162668312|196752718|0
Gun|Immortal|Immortal|Godly|a:112675577042738|112675577042738|0
Gun|ImmortalChroma|Immortal|Godly|t:134963780553700|112675577042738|1
Gun|Infected_G_2022|Infected|Common|h:11255502768|11255502768|0
Gun|Infiltrator|Infiltrator|Common|h:203806022|203806022|0
Gun|iRevolver|iRevolver|Rare|h:203809168|203809168|0
Gun|Iron|Iron|Common|h:160201541|196752812|0
Gun|Jinglegun|Jinglegun|Godly|h:6121678262|6125742758|0
Gun|Laser|Laser|Godly|t:3187422496|238546983|0
Gun|LaserChroma|Laser|Godly|t:3187422628|3187395952|1
Gun|Latte_G_2023|Latte|Legendary|h:15413116029|15413116029|0
Gun|Lava_G_2025|Lava|Uncommon|a:90170220549489|90170220549489|0
Gun|Leaves_G_2024|Leaves|Uncommon|a:0|129970927613267|0
Gun|Lightbringer|Lightbringer|Godly|a:4751387063|4749070432|0
Gun|Lights_G_2019|Lights|Uncommon|h:4534872673|4534872673|0
Gun|Lights_G_2025|Lights|Common|a:104258636970738|104258636970738|0
Gun|LoveGun|Love|Uncommon|h:203867650|203867650|0
Gun|Luger|Luger|Godly|t:3187399148|198042673|0
Gun|Lugercane|Lugercane|Godly|h:4535482609|4535482609|0
Gun|LugerChroma|Luger|Godly|t:3187399258|3187395551|1
Gun|Magma_G_2021|Magma|Rare|h:7800252572|7800252572|0
Gun|Makeshift|Makeshift|Godly|h:11229837140|11229837140|0
Gun|Marina|Marina|Uncommon|h:203808190|203808190|0
Gun|Meadow_G_2025|Meadow|Uncommon|a:107321881182350|107321881182350|0
Gun|Melon_G_2023|Melon|Uncommon|t:13944154336|13944153861|0
Gun|Minty|Minty|Godly|h:4528291487|4535408229|0
Gun|MintyBlue|Blue Minty|Unique|h:4753347062|4753347062|0
Gun|MintyBronze|Bronze Minty|Unique|h:4753348263|4753348263|0
Gun|MintyGold|Gold Minty|Unique|h:4753347636|4753347636|0
Gun|MintySilver|Silver Minty|Unique|h:4753346087|4753346087|0
Gun|Mistletoe_G_2022|Mistletoe|Uncommon|h:11834438982|11834438982|0
Gun|Molten|Molten|Rare|h:203869308|203869308|0
Gun|Monster|Monster|Rare|h:4210941474|4210941474|0
Gun|Moonlight_G_2022|Moonlight|Uncommon|h:11284143055|11284143055|0
Gun|Mummy|Mummy|Rare|h:315155591|315155591|0
Gun|Mummy_G_2020|Mummy|Uncommon|h:5866463755|5866463755|0
Gun|MummyG2018|Mummy|Uncommon|h:2513741663|2513741663|0
Gun|Neon_G_2023|Neon|Rare|h:15635560825|15635560825|0
Gun|Neon_G_2025|Neon|Rare|a:134429631587448|134429631587448|0
Gun|News|News|Common|h:238546032|238546032|0
Gun|Night|Night|Uncommon|h:159971385|197829003|0
Gun|Nightfire|Nightfire|Rare|h:4659626966|4659626966|0
Gun|Nuke_G_2023|Nuke|Rare|h:12965335931|12965335931|0
Gun|Nutcracker|Nutcracker|Uncommon|h:332497657|332497657|0
Gun|Ocean_G|Ocean|Godly|t:13933165014|13945898892|0
Gun|Ornament1Gun|Ornament1|Common|h:332497144|332497144|0
Gun|Ornament2Gun|Ornament2|Common|h:332497550|332497550|0
Gun|Ornaments_G_2020|Ornaments|Common|h:6121863515|6121863515|0
Gun|Overseer|Overseer|Legendary|h:175668680|197830043|0
Gun|Painted_G_2023|Painted|Uncommon|h:12965344675|12965344675|0
Gun|Palms_G_2024|Palms|Legendary|a:0|18322192817|0
Gun|Paws_G_2026|Paws|Uncommon|a:120089556380493|120089556380493|0
Gun|Pea|Pea|Common|h:238545971|238545971|0
Gun|Pearl_G|Pearlshine|Godly|a:0|18322646152|0
Gun|Peppermint_G_2025|Peppermint|Common|a:73148873488539|73148873488539|0
Gun|Phaser|Phaser|Classic|a:144325423|196752144|0
Gun|Pine_G_2019|Pine|Common|h:4534871260|4534871260|0
Gun|Pirate|Pirate|Uncommon|h:3183639867|3183639867|0
Gun|Plaid_G_2026|Plaid|Common|a:121681210724670|121681210724670|0
Gun|Plasmabeam|Plasmabeam|Godly|h:10014717343|10014717343|0
Gun|PopArt_G_2025|Pop Art|Rare|a:90526048501163|90526048501163|0
Gun|Popsicle_G_2024|Popsicle|Uncommon|a:0|18322191060|0
Gun|Portal_G_2020|Portal|Uncommon|h:5866461926|5866461926|0
Gun|PotionG2018|Potion|Uncommon|h:2513742133|2513742133|0
Gun|Predator|Predator|Legendary|h:203810176|203810176|0
Gun|Prince_G_2026|Prince|Rare|a:87296563281923|87296563281923|0
Gun|Pumpkin_G_2023|Pumpkin|Common|h:15091327743|15091327743|0
Gun|PumpkinPatch_G_2025|Pumpkin Patch|Uncommon|a:117088166092009|117088166092009|0
Gun|Rainbow_G|Rainbow Gun|Godly|h:12966354606|12966354606|0
Gun|RainbowGun|Rainbow|Rare|h:3183640145|3183640145|0
Gun|Raygun|Raygun|Godly|a:139431943195380|139431943195380|0
Gun|RaygunBronze|Bronze Raygun|Unique|a:138881346504998|138881346504998|0
Gun|RaygunChroma|Raygun|Godly|a:83259634072260|139431943195380|1
Gun|RaygunGold|Gold Raygun|Unique|a:76250851065456|76250851065456|0
Gun|RaygunRed|Red Raygun|Unique|a:132354489228618|132354489228618|0
Gun|RaygunSilver|Silver Raygun|Unique|a:71511736314707|71511736314707|0
Gun|RedIceblaster|Red Iceblaster|Unique|h:6404168049|6404168049|0
Gun|RedLuger|Red Luger|Godly|h:332044583|332044583|0
Gun|RIP|RIP|Common|h:4210947993|4210947993|0
Gun|Ripper_G_2020|Ripper|Legendary|h:5866460591|5866460591|0
Gun|Ritual_G_2024|Ritual|Rare|a:0|122021199074749|0
Gun|Sands|Sands|Godly|a:119213058412452|119213058412452|0
Gun|SandsChroma|Sands|Godly|t:87010945460323|119213058412452|1
Gun|Sandy_G_2024|Sandy|Common|a:0|18323752709|0
Gun|Santa_G_2018|Elf|Common|h:2669785184|2669785184|0
Gun|Santa_G_2023|Santa|Common|h:15635550625|15635550625|0
Gun|SantaGun|Santa|Common|h:332496861|332496861|0
Gun|Shadow_G_2026|Shadow|Legendary|a:131289807674112|131289807674112|0
Gun|Shark|Shark|Godly|t:3187421705|203858533|0
Gun|SharkChroma|Shark|Godly|t:3187421856|3187395738|1
Gun|SharkSeeker|SharkSeeker|Unique|h:6967771328|6967771328|0
Gun|SilentNight_G_2020|Silent Night|Rare|h:6121862034|6121862034|0
Gun|SilverHarvester|Silver Harvester|Unique|h:8194217388|8194217388|0
Gun|SilverIceblaster|Silver Iceblaster|Unique|h:6404166698|6404166698|0
Gun|SilverSugar|Silver Sugar|Unique|t:3215355602|3215261680|0
Gun|Sketch|Sketch|Uncommon|h:203808108|203808108|0
Gun|SlimeG|Slime|Common|h:2513742319|2513742319|0
Gun|SlouseClownGun|Clown|Unique|h:4659627976|4659627976|0
Gun|SnakebiteG|Snakebite|Rare|h:4210925026|4210925026|0
Gun|Snowball_G_2025|Snowball|Common|a:104416405402940|104416405402940|0
Gun|Snowcannon|Snowcannon|Godly|a:129186939023729|129186939023729|0
Gun|SnowcannonBronze|Bronze Snowcannon|Unique|a:84743767811732|84743767811732|0
Gun|SnowcannonChroma|Snowcannon|Godly|t:110767110638211|129186939023729|1
Gun|SnowcannonGold|Gold Snowcannon|Unique|a:115609046800090|115609046800090|0
Gun|SnowcannonRed|Red Snowcannon|Unique|a:110812086479763|110812086479763|0
Gun|SnowcannonSilver|Silver Snowcannon|Unique|a:83838802472095|83838802472095|0
Gun|Snowflake_G_2018|Snowflake|Uncommon|h:2669786515|2669786515|0
Gun|Snowflake_G_2022|Snowflake|Uncommon|h:11834437796|11834437796|0
Gun|Snowflake_G_2023|Snowflake|Rare|h:15635575718|15635575718|0
Gun|Snowflakes_G_2019|Snowflakes|Common|h:4534866065|4534866065|0
Gun|Snowman_G_2018|Snowman|Common|h:2669786846|2669786846|0
Gun|Snowman_G_2021|Snowman|Uncommon|h:8304766932|8304766932|0
Gun|Snowman_G_2022|Snowman|Common|h:11834436620|11834436620|0
Gun|Snowman_G_2023|Snowman|Uncommon|h:15635572427|15635572427|0
Gun|SnowmanGun|Snowman|Uncommon|h:332497603|332497603|0
Gun|Soda_G_2025|Soda|Uncommon|a:132525981806780|132525981806780|0
Gun|Sparkle|Sparkle|Legendary|h:203869110|203869110|0
Gun|Spearmint_G_2025|Spearmint|Rare|a:81352860339620|81352860339620|0
Gun|Spectral_G_2021|Spectral|Legendary|h:7800255531|7800255531|0
Gun|Spectre2022|Spectre|Godly|h:11229779932|11229779932|0
Gun|Spitfire|Spitfire|Rare|h:159971321|197829561|0
Gun|Splash_G|Splash|Legendary|h:4659626370|4659626370|0
Gun|Splat|Splat|Common|h:3183639522|3183639522|0
Gun|Star|Star|Common|h:203807904|203807904|0
Gun|Starfish_G_2024|Starfish|Common|a:0|18322189584|0
Gun|Starry_G_2020|Starry|Common|h:5930731295|5930731295|0
Gun|Starry_G_2021|Starry|Rare|h:8304772774|8304772774|0
Gun|Stars_G_2023|Stars|Uncommon|h:15635574031|15635574031|0
Gun|Steel_G_2023|Steel|Uncommon|h:15091341552|15091341552|0
Gun|Stickers_G_2021|Stickers|Common|h:7800257010|7800257010|0
Gun|Stickers_G_2024|Stickers|Common|a:0|108122054293502|0
Gun|Stickers_G_2025|Stickers|Common|a:75123474631661|75123474631661|0
Gun|Stickers_X_G_2024|Stickers|Common|a:91224254479440|91224254479440|0
Gun|StickersX_G_2022|Stickers|Common|h:11834432971|11834432971|0
Gun|StickersX_G_2025|Stickers|Common|a:127489830827583|127489830827583|0
Gun|Stockings_G_2022|Stockings|Uncommon|h:11834440319|11834440319|0
Gun|Stockings_G_2024|Stockings|Common|a:76288270695961|76288270695961|0
Gun|Strawberries_G_2026|Strawberries|Common|a:128646835922561|128646835922561|0
Gun|Striped_G_2025|Striped|Common|a:118530164125152|118530164125152|0
Gun|Sugar|Sugar|Godly|t:3215356000|332848695|0
Gun|Summer_Stickers_G_2023|Stickers|Common|t:13944151909|13944151514|0
Gun|Sunny_G_2025|Sunny|Rare|a:93906279038399|93906279038399|0
Gun|Sunset_G_2023|Sun|Rare|t:13944156090|13944155639|0
Gun|Sunset_G_2026|Sunset|Rare|a:120907601916735|120907601916735|0
Gun|SunsetGun|Sunrise|Godly|a:129480661108374|129480661108374|0
Gun|SunsetGunChroma|Sunrise|Godly|a:124766755976937|129480661108374|1
Gun|Sweater_G_2018|Sweater|Uncommon|h:2669787088|2669787088|0
Gun|Sweater_G_2025|Sweater|Uncommon|a:118557229750245|118557229750245|0
Gun|SwirlyGun|Swirly Gun|Godly|h:8305002569|8305264097|0
Gun|SwirlyGunBlue|Blue Swirly|Unique|h:9552060741|9552060741|0
Gun|SwirlyGunBronze|Bronze Swirly|Unique|h:9552063524|9552063524|0
Gun|SwirlyGunChroma|Swirly Gun|Godly|a:8311453396|8311393414|1
Gun|SwirlyGunGold|Gold Swirly|Unique|h:9552065167|9552065167|0
Gun|SwirlyGunSilver|Silver Swirly|Unique|h:9552064240|9552064240|0
Gun|ToxicG|Toxic|Rare|h:2513742519|2513742519|0
Gun|Toy_G_2023|Toy|Common|t:13944153112|13944152795|0
Gun|Traveler_G_2023|Traveler|Legendary|h:15091344462|15091344462|0
Gun|TravelerGun|Traveler\'s Gun|Godly|h:15091442039|15091442039|0
Gun|TravelerGunChroma|Traveler\'s Gun|Godly|t:15097920149|15097897227|1
Gun|Treat|Treat|Godly|a:131626924640663|131626924640663|0
Gun|TreatChroma|Treat|Godly|t:98449489175264|131626924640663|1
Gun|Treats_G_2025|Treats|Uncommon|a:76537883908961|76537883908961|0
Gun|Tree_G_2022|Tree|Rare|h:11834441321|11834441321|0
Gun|TreeGun|Tree|Legendary|h:332497688|332497688|0
Gun|TreeGun2023|Evergun|Godly|t:15694357721|15682703596|0
Gun|TreeGun2023Chroma|Evergun|Godly|t:15694208971|15682703596|1
Gun|UFOs_G_2025|UFOs|Common|a:84030107970606|84030107970606|0
Gun|Universe|Universe|Legendary|h:238546660|238546660|0
Gun|Vampire_G_2022|Vampire|Legendary|h:11255503583|11255503583|0
Gun|VampireG2018|Vampire|Rare|h:2513742751|2513742751|0
Gun|VampireGun|Vampire\'s Gun|Godly|a:0|90274872705656|0
Gun|VampireGunChroma|Vampire\'s Gun|Godly|a:0|90274872705656|1
Gun|Vines_G_2023|Vines|Common|h:15091402817|15091402817|0
Gun|Viper|Viper|Legendary|h:160299600|196752926|0
Gun|Watcher_G_2021|Watcher|Rare|h:7800256309|7800256309|0
Gun|WaterBalloons_G_2024|Balloons|Common|a:0|18323751962|0
Gun|Watergun|Watergun|Godly|a:0|18351388416|0
Gun|WatergunChroma|Watergun|Godly|t:18351465514|18351401528|1
Gun|Wavy_G_2024|Wavy|Common|a:0|16960077712|0
Gun|WebbedG|Webbed|Common|h:4210936652|4210936652|0
Gun|Webs_G_2022|Webs|Common|h:11284147880|11284147880|0
Gun|Wolf_G_2026|Wolf|Common|a:137524176709656|137524176709656|0
Gun|Wooden|Wooden|Uncommon|h:238546356|238546356|0
Gun|Wraith_G_2022|Wraith|Rare|h:11255504462|11255504462|0
Gun|WraithGun|Soul|Godly|a:0|75233248021696|0
Gun|Wrapped_G_2018|Wrapped|Common|h:2669787533|2669787533|0
Gun|Wrapped_G_2024|Wrapped|Uncommon|a:109929760056853|109929760056853|0
Gun|WrappedGun|Wrapped|Uncommon|h:332497103|332497103|0
Gun|Xeno_G_2025|Xeno|Rare|a:139755862211442|139755862211442|0
Gun|XenoGun|Xenoshot|Godly|a:96859273002742|79722325448464|0
Gun|XmasStickers_G_2021|Stickers|Common|h:8304770115|8304770115|0
Gun|ZombieG2018|Zombie|Uncommon|h:2513743298|2513743298|0
Gun|ZombifiedG|Zombified|Uncommon|h:4210944924|4210944924|0
]==]

local RARITY_COLOR = {
	Common = C(106, 106, 106),
	Uncommon = C(0, 235, 235),
	Rare = C(0, 200, 0),
	Legendary = C(220, 0, 5),
	Godly = C(255, 0, 179),
	Ancient = C(120, 60, 255),
	Classic = C(230, 200, 0),
	Unique = C(250, 140, 0),
	Christmas = C(30, 195, 190),
	Halloween = C(180, 70, 0),
}
Skins.rarity_color = RARITY_COLOR

local function img_url(code)
	local kind, id = string.match(code or "", "^(%a):(%d+)$")
	if not kind then return "" end
	if kind == "t" then
		return "rbxthumb://type=Asset&w=150&h=150&id=" .. id
	elseif kind == "h" then
		return "http://www.roblox.com/Thumbs/Asset.ashx?format=png&width=150&height=150&assetId=" .. id
	end
	return "http://www.roblox.com/asset/?id=" .. id
end

local function parse_skins()
	local db = { Knife = {}, Gun = {} }
	for line in string.gmatch(SKIN_DATA, "[^\r\n]+") do
		local kind, key, name, rarity, img, id, chroma = string.match(line, "^([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)$")
		if kind and db[kind] then
			db[kind][#db[kind] + 1] = {
				type = kind,
				key = key,
				name = name,
				rarity = rarity,
				img = img,
				url = img_url(img),
				id = id,
				chroma = chroma == "1",
				lower = string.lower(name .. " " .. key),
			}
		end
	end
	Skins.db = db
	Skins.by_key = {}
	-- reverse map: mesh asset id -> weapon kind, built from the full skin DB.
	-- Used to identify tools / ToolHandleVisuals clones even when the player
	-- has a non-default skin equipped.
	Skins.id_kind = {}
	for _, kind in ipairs({ "Knife", "Gun" }) do
		for i = 1, #db[kind] do
			local it = db[kind][i]
			Skins.by_key[kind .. ":" .. it.key] = it
			if it.id ~= nil and it.id ~= "" then
				Skins.id_kind[it.id] = kind
			end
		end
	end
	Skins.count = #db.Knife + #db.Gun
	State.skin_db = db
	State.data_ok = true
end
parse_skins()

function Skins.find(kind, key)
	return Skins.by_key[kind .. ":" .. key]
end

local function asset_key(meshid)
	if not meshid then return "" end
	local id = string.match(meshid, "(%d+)")
	return id or meshid
end

local function mesh_like(inst)
	if not inst or not inst.IsA then return false end
	local ok, res = pcall(function()
		return inst:IsA("MeshPart") or inst:IsA("SpecialMesh") or inst:IsA("FileMesh")
	end)
	return ok and res == true
end

-- Collect EVERY swappable mesh inside a root (the root itself + descendants).
-- MM2 tools are not uniform: a handle can carry a SpecialMesh/FileMesh named
-- "Mesh", be a MeshPart itself, and/or own a "VH" (visual handle) part that is
-- the actually visible one (ThrowingKnifeVisuals hides Handle and shows VH).
-- ToolHandleVisuals clones the whole Handle subtree, so VH is carried too.
local function collect_meshes(root, out, seen)
	if not root then return end
	if mesh_like(root) and not seen[root] then
		seen[root] = true
		out[#out + 1] = root
	end
	local ok, desc = pcall(function() return root:GetDescendants() end)
	if not ok or not desc then return end
	for i = 1, #desc do
		local d = desc[i]
		if mesh_like(d) and not seen[d] then
			seen[d] = true
			out[#out + 1] = d
		end
	end
end

local function get_mesh_of(part)
	local list, seen = {}, {}
	collect_meshes(part, list, seen)
	return list[1], list
end

local function has_tag(inst, tag)
	local ok, r = pcall(function() return CollectionService:HasTag(inst, tag) end)
	if ok and r == true then return true end
	local ok2, r2 = pcall(function() return inst:HasTag(tag) end)
	return ok2 and r2 == true
end

-- Returns kind ("Knife"/"Gun") and how it was detected ("tag"/"child"/
-- "attr"/"name"/"mesh") or nil. Real MM2 tools are tagged Weapon_Knife /
-- Weapon_Gun, but every extra signal is checked so a tool is still found
-- if a tag is missing, stripped by an executor or renamed by the game.
local function tool_kind(tool)
	if not tool or not tool:IsA("Tool") then return nil end
	if has_tag(tool, "Weapon_Knife") then return "Knife", "tag" end
	if has_tag(tool, "Weapon_Gun") then return "Gun", "tag" end
	local okc, kids = pcall(function() return tool:GetChildren() end)
	if okc and kids then
		for i = 1, #kids do
			local c = kids[i]
			local n = c.Name
			if has_tag(c, "Weapon_Knife") or n == "KnifeClient" or n == "KnifeServer" or n == "KnifeLocal" then
				return "Knife", "child"
			end
			if has_tag(c, "Weapon_Gun") or n == "GunClient" or n == "GunServer" or n == "GunLocal" then
				return "Gun", "child"
			end
		end
	end
	local okat, at = pcall(function()
		return tool:GetAttribute("ItemType") or tool:GetAttribute("WeaponType") or tool:GetAttribute("Type")
	end)
	if okat and type(at) == "string" then
		local la = string.lower(at)
		if string.find(la, "knife", 1, true) then return "Knife", "attr" end
		if string.find(la, "gun", 1, true) then return "Gun", "attr" end
	end
	local n = string.lower(tool.Name or "")
	if string.find(n, "knife", 1, true) or string.find(n, "blade", 1, true) or string.find(n, "dagger", 1, true) then
		return "Knife", "name"
	end
	if string.find(n, "gun", 1, true) or string.find(n, "pistol", 1, true) or string.find(n, "revolver", 1, true) then
		return "Gun", "name"
	end
	-- last resort: one of the tool's mesh ids (current or already swapped)
	-- belongs to a known skin of the full 1024-item catalog
	local _, list = get_mesh_of(tool)
	for i = 1, #list do
		local k = Skins.id_kind[asset_key(list[i].MeshId or "")]
		if k then return k, "mesh" end
		local b = State.skin_backup[list[i]]
		if b and b.mesh_id then
			local bk = Skins.id_kind[asset_key(b.mesh_id)]
			if bk then return bk, "mesh" end
		end
	end
	return nil
end
State.tool_kind = tool_kind

local function set_skin_mesh(mesh, asset_id, kind, seed_mesh_id, seed_tex_id)
	if not mesh or not mesh.Parent then return false end
	local is_meshpart = mesh:IsA("MeshPart")
	local backup = State.skin_backup[mesh]
	if not backup then
		backup = {}
		pcall(function()
			backup.mesh_id = mesh.MeshId
			if is_meshpart then
				backup.tex_id = mesh.TextureID or ""
			else
				backup.tex_id = mesh.TextureId or ""
				if mesh:IsA("SpecialMesh") then
					backup.mesh_type = mesh.MeshType
				end
			end
		end)
		-- a clone spawned from an already-swapped handle starts with the
		-- target asset; the caller passes the real original asset for restore
		if seed_mesh_id and seed_mesh_id ~= "" then
			backup.mesh_id = seed_mesh_id
			backup.tex_id = seed_tex_id or ""
		end
		State.skin_backup[mesh] = backup
		if backup.mesh_id then
			local ok = string.match(backup.mesh_id, "(%d+)")
			if ok and kind and not Skins.id_kind[ok] then
				Skins.id_kind[ok] = kind
			end
		end
	end
	if kind then
		Skins.id_kind[asset_id] = kind
	end
	local ok = pcall(function()
		if is_meshpart then
			mesh.MeshId = "rbxassetid://" .. asset_id
			mesh.TextureID = ""
		else
			if mesh:IsA("SpecialMesh") and mesh.MeshType ~= Enum.MeshType.FileMesh then
				mesh.MeshType = Enum.MeshType.FileMesh
			end
			mesh.MeshId = "rbxassetid://" .. asset_id
			mesh.TextureId = ""
		end
	end)
	return ok
end

local function restore_mesh(mesh)
	local b = State.skin_backup[mesh]
	if not b then return end
	local is_meshpart = mesh:IsA("MeshPart")
	pcall(function()
		if is_meshpart then
			mesh.MeshId = b.mesh_id or ""
			mesh.TextureID = b.tex_id or ""
		else
			if b.mesh_type then
				mesh.MeshType = b.mesh_type
			end
			mesh.MeshId = b.mesh_id or ""
			mesh.TextureId = b.tex_id or ""
		end
	end)
	State.skin_backup[mesh] = nil
end

--============================================================ clones
local function is_clone_part(inst)
	if not inst or not inst:IsA("BasePart") then return false end
	local list, seen = {}, {}
	collect_meshes(inst, list, seen)
	return #list > 0
end

-- Top-level workspace visuals that mirror a weapon: ToolHandleVisuals clones
-- (named "Handle" with a VisualConstraint, created for GlowTool weapons) and
-- thrown-knife visuals (named "KnifeVisual").
local function clone_part_candidates()
	local out = {}
	for _, inst in ipairs(Workspace:GetChildren()) do
		if inst:IsA("BasePart") and is_clone_part(inst) then
			local n = inst.Name
			if n == "Handle" or n == "KnifeVisual" or inst:FindFirstChild("VisualConstraint") ~= nil then
				out[#out + 1] = inst
			end
		end
	end
	return out
end

local function nearest_clone(candidates, origin, maxd)
	local best, best_d = nil, maxd or 15
	for i = 1, #candidates do
		local c = candidates[i]
		local d = (c.Position - origin).Magnitude
		if d < best_d then
			best, best_d = c, d
		end
	end
	return best
end

-- A ToolHandleVisuals clone carries RigidConstraint "VisualConstraint" whose
-- Attachment0 lives on the source tool's Handle: that gives the exact tool.
local function linked_tool_of_clone(clone)
	local ok, vc = pcall(function() return clone:FindFirstChild("VisualConstraint") end)
	if not ok or not vc then return nil end
	local att
	pcall(function() att = vc.Attachment0 end)
	local handle = att and att.Parent
	local par = handle and handle.Parent
	if par and par:IsA("Tool") then return par end
	return nil
end

local function clone_kind(clone)
	local tool = linked_tool_of_clone(clone)
	if tool then
		local k = tool_kind(tool)
		if k then return k end
	end
	local list, seen = {}, {}
	collect_meshes(clone, list, seen)
	for i = 1, #list do
		local k = Skins.id_kind[asset_key(list[i].MeshId)]
		if k then return k end
	end
	return nil
end

-- For a clone whose source tool was already swapped, recover the original
-- asset id from the source tool's mesh backup (or its current MeshId).
local function original_of_source(clone_part)
	local tool = linked_tool_of_clone(clone_part)
	if not tool then return nil end
	local list, seen = {}, {}
	collect_meshes(tool, list, seen)
	for i = 1, #list do
		local b = State.skin_backup[list[i]]
		if b and b.mesh_id then return b.mesh_id, b.tex_id end
	end
	for i = 1, #list do
		if list[i].MeshId and list[i].MeshId ~= "" then return list[i].MeshId, "" end
	end
	return nil
end

local function add_clone_meshes(clone, out, seen, hints)
	local before = #out
	collect_meshes(clone, out, seen)
	if hints then
		for i = before + 1, #out do
			hints[out[i]] = clone
		end
	end
end

-- Thrown knife copies ("KnifeVisual") are tracked through DescendantAdded so
-- the 5 Hz enforcement never has to walk the whole Workspace tree (MM2 maps
-- are huge; Workspace:GetDescendants() every 0.2 s caused mobile lag spikes).
State.knife_visuals = setmetatable({}, { __mode = "k" })
State.knife_scan_done = false
State.knife_watch = false

local function scan_knife_visuals()
	local ok, desc = pcall(function() return Workspace:GetDescendants() end)
	if ok and desc then
		for i = 1, #desc do
			local d = desc[i]
			if d:IsA("BasePart") and d.Name == "KnifeVisual" then
				State.knife_visuals[d] = true
			end
		end
	end
	State.knife_scan_done = true
end

do
	local c = bind(Workspace.DescendantAdded, function(d)
		if d:IsA("BasePart") and d.Name == "KnifeVisual" then
			State.knife_visuals[d] = true
		end
	end)
	State.knife_watch = c ~= nil
end

local function add_knife_visuals(out, seen)
	if not State.knife_scan_done then
		scan_knife_visuals()
	end
	for part in pairs(State.knife_visuals) do
		if part.Parent then
			collect_meshes(part, out, seen)
		else
			State.knife_visuals[part] = nil
		end
	end
end

--============================================================ targets
local WEAPON_PART_NAMES = {
	Handle = true, VH = true, KnifeVisual = true, Blade = true, BladePosition = true,
	GunVisual = true, Knife = true, Gun = true, Weapon = true, WeaponHandle = true,
}

local function under_accessory(inst, char)
	local p = inst.Parent
	while p and p ~= char do
		if p:IsA("Accessory") then return true end
		p = p.Parent
	end
	return false
end

-- Weapon parts that are attached to the character WITHOUT a Tool wrapper
-- (some game modes / viewmodels mount the blade or gun directly on the rig).
-- Only parts with a weapon-part name or a mesh id from the weapon catalog are
-- touched; body parts, accessories and hats are never included.
local function add_character_weapon_parts(char, kind, out, seen, hints)
	if not char then return end
	local ok, desc = pcall(function() return char:GetDescendants() end)
	if not ok or not desc then return end
	for i = 1, #desc do
		local part = desc[i]
		if part:IsA("BasePart") and not under_accessory(part, char) then
			local list, lseen = {}, {}
			collect_meshes(part, list, lseen)
			if #list > 0 then
				local take = WEAPON_PART_NAMES[part.Name] == true
				if not take then
					for j = 1, #list do
						local k = Skins.id_kind[asset_key(list[j].MeshId or "")]
						if k == kind then take = true break end
					end
				end
				if take then
					for j = 1, #list do
						local m = list[j]
						if not seen[m] then
							seen[m] = true
							out[#out + 1] = m
							if hints then hints[m] = part end
						end
					end
				end
			end
		end
	end
end

local function local_skin_targets(kind, equipped_kind, info)
	local out, seen = {}, {}
	local hints = {}
	local lpchar = LocalPlayer.Character
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	local unknown = {}
	local other = false
	local equipped_unknown = false

	-- 1) equipped tool(s): everything in hand. A tool whose kind cannot be
	--    determined at all is still swapped (it is what the player holds).
	if lpchar then
		for _, tool in ipairs(lpchar:GetChildren()) do
			if tool:IsA("Tool") then
				local k, how = tool_kind(tool)
				if k == kind or k == nil then
					collect_meshes(tool, out, seen)
					if info then
						info[#info + 1] = string.format("%s=%s(%s)", tostring(tool.Name), k or "?", how or "fallback")
					end
					if k == nil then equipped_unknown = true end
				else
					other = true
				end
			end
		end
	end
	-- 2) backpack tools of this kind; unknown ones are queued
	if bp then
		for _, tool in ipairs(bp:GetChildren()) do
			if tool:IsA("Tool") then
				local k, how = tool_kind(tool)
				if k == kind then
					collect_meshes(tool, out, seen)
					if info then
						info[#info + 1] = string.format("%s=%s(%s)", tostring(tool.Name), k, how or "?")
					end
				elseif k == nil then
					unknown[#unknown + 1] = tool
				else
					other = true
				end
			end
		end
	end
	-- unknown-kind backpack tools are swapped when the held tool is unknown or
	-- when no tool of the opposite kind exists (covers renamed mystery tools)
	if equipped_unknown or not other then
		for i = 1, #unknown do
			collect_meshes(unknown[i], out, seen)
			if info then
				info[#info + 1] = string.format("%s=?(fallback)", tostring(unknown[i].Name))
			end
		end
	end
	-- 3) weapon parts mounted on the character without a Tool wrapper
	add_character_weapon_parts(lpchar, kind, out, seen, hints)
	-- 4) GlowTool clones parked in PlayerScripts.ToolHandleVisuals
	local ps = LocalPlayer:FindFirstChild("PlayerScripts")
	local thv = ps and ps:FindFirstChild("ToolHandleVisuals")
	if thv then
		for _, inst in ipairs(thv:GetChildren()) do
			if is_clone_part(inst) then
				local k = clone_kind(inst)
				if k == nil then
					-- clone of a tool whose kind is unknown (or an orphan clone):
					-- treat it as the selected kind when that weapon is in hand
					local tool = linked_tool_of_clone(inst)
					if tool == nil or tool.Parent == nil or equipped_kind == kind or equipped_kind == "?" then
						k = kind
					end
				end
				if k == kind then
					add_clone_meshes(inst, out, seen, hints)
				end
			end
		end
	end
	-- 5) GlowTool clones moved to workspace while the tool is equipped. They
	--    are glued to the equipped tool's Handle, so match by Handle position.
	if lpchar and (equipped_kind == kind or equipped_kind == "?") then
		local handle = nil
		for _, tool in ipairs(lpchar:GetChildren()) do
			if tool:IsA("Tool") then
				local k = tool_kind(tool)
				if k == kind or k == nil then
					handle = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
					if handle then break end
				end
			end
		end
		local ref = handle or lpchar:FindFirstChild("HumanoidRootPart") or lpchar:FindFirstChild("Head")
		local rp = ref and ref.Position
		if rp then
			local cands = clone_part_candidates()
			local near = nearest_clone(cands, rp, handle and 8 or 4)
			if near then
				local k = clone_kind(near)
				if k == nil or k == kind then
					add_clone_meshes(near, out, seen, hints)
				end
			end
		end
	end
	-- 6) thrown knife copies anywhere in the workspace
	if kind == "Knife" then
		add_knife_visuals(out, seen)
	end
	return out, hints
end

local function other_skin_targets(kind)
	local out, seen = {}, {}
	local hints = {}
	local cands = clone_part_candidates()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			local equipped_kind = nil
			local equipped_ref = nil
			local containers = {}
			if char then containers[#containers + 1] = char end
			local bp = plr:FindFirstChildOfClass("Backpack")
			if bp then containers[#containers + 1] = bp end
			for ci = 1, #containers do
				for _, tool in ipairs(containers[ci]:GetChildren()) do
					if tool:IsA("Tool") then
						local k = tool_kind(tool)
						if k == kind then
							collect_meshes(tool, out, seen)
						end
						if containers[ci] == char and k then
							equipped_kind = k
							equipped_ref = tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
						end
					end
				end
			end
			if char and equipped_kind == kind then
				local ref = equipped_ref or char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
				local rp = ref and ref.Position
				if rp then
					local near = nearest_clone(cands, rp, 8)
					if near and near.Name ~= "KnifeVisual" then
						local k = clone_kind(near)
						if k == nil or k == kind then
							add_clone_meshes(near, out, seen, hints)
						end
					end
				end
			end
		end
	end
	if kind == "Knife" then
		add_knife_visuals(out, seen)
	end
	return out, hints
end

local function apply_target(m, asset_id, asset, kind, hint)
	if not m or not m.Parent then return false end
	if m.MeshId ~= asset then
		set_skin_mesh(m, asset_id, kind)
		return true
	elseif hint and not State.skin_backup[m] then
		-- clone of a handle that was already swapped: remember the original
		local om, ot = original_of_source(hint)
		if om and om ~= asset then
			State.skin_backup[m] = {
				mesh_id = om,
				tex_id = ot or "",
				mesh_type = m:IsA("SpecialMesh") and Enum.MeshType.FileMesh or nil,
			}
		end
	end
	return false
end

local function enforce_skins_inner()
	local kind = cfg.skin.type
	local item = Skins.find(kind, cfg.skin.key)
	if not item then return end
	local asset_id = item.id
	local asset = "rbxassetid://" .. asset_id
	Skins.last_applied = { kind = kind, asset_id = asset_id }

	-- which kind is in hand right now ("?" = a tool with an unknown kind).
	-- If several tools are in the character, the selected kind wins.
	local equipped_kind = nil
	local lpchar = LocalPlayer.Character
	if lpchar then
		for _, tool in ipairs(lpchar:GetChildren()) do
			if tool:IsA("Tool") then
				local k = tool_kind(tool)
				if k == kind then
					equipped_kind = kind
					break
				elseif k == nil then
					equipped_kind = "?"
				elseif equipped_kind == nil then
					equipped_kind = k
				end
			end
		end
	end

	local info = {}
	local changed = 0
	local targets, hints = local_skin_targets(kind, equipped_kind, info)
	for i = 1, #targets do
		local m = targets[i]
		local hint = hints[m]
		-- clones of an already-swapped handle arrive with the target asset and
		-- no backup; the hint recovers the real original for RESTORE
		if apply_target(m, asset_id, asset, kind, hint) then
			changed = changed + 1
		end
	end
	if cfg.skin.others then
		local others, ohints = other_skin_targets(kind)
		for i = 1, #others do
			local m = others[i]
			if apply_target(m, asset_id, asset, kind, ohints[m]) then
				changed = changed + 1
			end
		end
	end
	State.skins_patched = changed
	-- how many target meshes are showing the skin right now (for the UI)
	local active = 0
	for i = 1, #targets do
		local m = targets[i]
		if m.Parent and m.MeshId == asset then active = active + 1 end
	end
	-- live diagnostics shown on the SKINS page and in MISC
	State.skin_diag = {
		kind = kind, key = cfg.skin.key, asset = asset_id,
		tools = info, targets = #targets, patched = active, changed = changed,
	}
end

-- Never let a failed swap die silently inside pcall: the error text is kept
-- in State.skin_error and shown in the UI, so "skin changer does nothing" is
-- always visible as either "patched N" or an exact error message.
local function enforce_skins()
	if not cfg.skin.enabled then
		State.skin_diag = nil
		State.skin_error = nil
		return
	end
	local ok, err = pcall(enforce_skins_inner)
	if ok then
		State.skin_error = nil
	else
		State.skin_error = tostring(err)
	end
end
State.enforce_skins = enforce_skins

local function reset_to_default(mesh, default_asset_id)
	local is_meshpart = mesh:IsA("MeshPart")
	pcall(function()
		if is_meshpart then
			mesh.MeshId = "rbxassetid://" .. default_asset_id
			mesh.TextureID = ""
		else
			mesh.MeshId = "rbxassetid://" .. default_asset_id
			mesh.TextureId = ""
		end
	end)
end

function Skins.restore_all()
	for mesh, _ in pairs(State.skin_backup) do
		pcall(restore_mesh, mesh)
	end
	-- clones created after the swap carry no backup: reset the ones still
	-- showing our target asset to the default asset of that weapon kind
	local last = Skins.last_applied
	if last then
		local applied = "rbxassetid://" .. last.asset_id
		for _, kind in ipairs({ "Knife", "Gun" }) do
			local default_asset = kind == "Knife" and "196750384" or "196751820"
			local targets = local_skin_targets(kind, kind)
			for i = 1, #targets do
				local m = targets[i]
				if m.Parent and not State.skin_backup[m] and m.MeshId == applied then
					reset_to_default(m, default_asset)
				end
			end
		end
		Skins.last_applied = nil
	end
	State.skins_patched = 0
	State.skin_diag = nil
end

function Skins.server_equip(kind, key)
	pcall(function()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local inv = remotes and remotes:FindFirstChild("Inventory")
		local eq = inv and inv:FindFirstChild("Equip")
		if eq and eq.FireServer then
			eq:FireServer(key, "Weapons")
		end
	end)
end

function Skins.apply(kind, key)
	cfg.skin.type = kind
	cfg.skin.key = key
	cfg.skin.enabled = true
	enforce_skins()
	if cfg.skin.server then
		Skins.server_equip(kind, key)
	end
end

function Skins.reset_kind(kind)
	Skins.restore_all()
	cfg.skin.key = kind == "Knife" and "DefaultKnife" or "DefaultGun"
	if cfg.skin.server then
		Skins.server_equip(kind, cfg.skin.key)
	end
end

end -- skin changer core do-block

--============================================================ toast + helpers
local toast = mk("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(230, 30),
	BackgroundColor3 = Theme.panel, BackgroundTransparency = 0.08, Text = "", Font = F_BOLD, TextSize = 11,
	TextColor3 = Theme.text, ZIndex = 60, Visible = false,
}, gui)
corner(toast, 6)
stroke(toast, Theme.accent, 1, 0.15)
local toast_token = 0
function State.toast(msg)
	toast_token = toast_token + 1
	local my = toast_token
	toast.Text = msg
	toast.Visible = true
	task.delay(1.6, function()
		if toast_token == my then
			toast.Visible = false
		end
	end)
end

local function note_row(parent, text)
	local r = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, parent)
	corner(r, 6)
	mk("TextLabel", {
		Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 1, -8), BackgroundTransparency = 1,
		Text = text, Font = F_MONO, TextSize = 9, TextColor3 = Theme.dim, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}, r)
	return r
end

--============================================================ ESP page
do
	local p = add_page("esp")
	section(p, "Targets")
	toggle_row(p, "ESP Enabled", nil, function() return cfg.esp.enabled end, function(v) cfg.esp.enabled = v end)
	toggle_row(p, "Team Check", "Hide players on your team", function() return cfg.esp.team_check end, function(v) cfg.esp.team_check = v end)
	slider_row(p, "Max Distance", 50, 3000, 50, function() return cfg.esp.max_dist end, function(v) cfg.esp.max_dist = v end, function(v)
		return string.format("%d studs", v)
	end)
	section(p, "Elements")
	toggle_row(p, "Boxes", nil, function() return cfg.esp.boxes end, function(v) cfg.esp.boxes = v end)
	toggle_row(p, "Box Fill", nil, function() return cfg.esp.fill end, function(v) cfg.esp.fill = v end)
	toggle_row(p, "Names", nil, function() return cfg.esp.names end, function(v) cfg.esp.names = v end)
	toggle_row(p, "Role Tag", "MURDERER / SHERIFF / INNOCENT", function() return cfg.esp.role end, function(v) cfg.esp.role = v end)
	toggle_row(p, "Health Bar", nil, function() return cfg.esp.health end, function(v) cfg.esp.health = v end)
	toggle_row(p, "Skeleton", "R15 + R6 rigs", function() return cfg.esp.skeleton end, function(v) cfg.esp.skeleton = v end)
	toggle_row(p, "Distance + HP", nil, function() return cfg.esp.distance end, function(v) cfg.esp.distance = v end)
	toggle_row(p, "Tracer Lines", "Line from screen bottom to each target", function() return cfg.esp.tracers end, function(v) cfg.esp.tracers = v end)
	toggle_row(p, "Head Circle", "Ring around every target's head", function() return cfg.esp.head_circle end, function(v) cfg.esp.head_circle = v end)
	note_row(p, "Roles come from CurrentRoundClient.PlayerData. Colors: red = murderer, blue = sheriff, green = innocent.")
end

--============================================================ CHAMS page
do
	local p = add_page("chams")
	section(p, "Enemies")
	toggle_row(p, "Enemy Chams", "Highlight every enemy model", function() return cfg.chams.enemies end, function(v) cfg.chams.enemies = v end)
	color_row(p, "Fill Color", function() return cfg.chams.enemy_fill end, function(c) cfg.chams.enemy_fill = c end)
	color_row(p, "Outline Color", function() return cfg.chams.enemy_outline end, function(c) cfg.chams.enemy_outline = c end)
	toggle_row(p, "Through Walls", nil, function() return cfg.chams.through_walls end, function(v) cfg.chams.through_walls = v end)
	slider_row(p, "Fill Transparency", 0, 1, 0.05, function() return cfg.chams.fill_trans end, function(v) cfg.chams.fill_trans = v end, function(v)
		return string.format("%d%%", math.floor(v * 100 + 0.5))
	end)
	slider_row(p, "Outline Transparency", 0, 1, 0.05, function() return cfg.chams.outline_trans end, function(v) cfg.chams.outline_trans = v end, function(v)
		return string.format("%d%%", math.floor(v * 100 + 0.5))
	end)
	section(p, "Local")
	toggle_row(p, "Self Chams", "Highlight on your whole character", function() return cfg.chams.self_chams end, function(v) cfg.chams.self_chams = v end)
	color_row(p, "Self Fill Color", function() return cfg.chams.self_fill end, function(c) cfg.chams.self_fill = c end)
	color_row(p, "Self Outline Color", function() return cfg.chams.self_outline end, function(c) cfg.chams.self_outline = c end)
	toggle_row(p, "My Hands", "Chams on your own arms", function() return cfg.chams.hands end, function(v) cfg.chams.hands = v end)
	color_row(p, "Hands Color", function() return cfg.chams.hands_color end, function(c) cfg.chams.hands_color = c end)
	toggle_row(p, "My Weapon", "Chams on the equipped knife / gun", function() return cfg.chams.weapon end, function(v) cfg.chams.weapon = v end)
	color_row(p, "Weapon Color", function() return cfg.chams.weapon_color end, function(c) cfg.chams.weapon_color = c end)
	note_row(p, "Chams use Highlight with AlwaysOnTop depth mode, so they render through walls and work on mobile.")
end

--============================================================ AIM page
do
	local p = add_page("aim")
	local MODES = { { l = "ALWAYS", v = "Always" }, { l = "TOUCH HOLD", v = "Touch Hold" }, { l = "HOLD RMB", v = "RMB" }, { l = "HOLD E", v = "Key E" } }
	local PARTS = { { l = "HEAD", v = "Head" }, { l = "TORSO", v = "Torso" }, { l = "RANDOM", v = "Random" } }
	section(p, "Aimbot // Camera Lock")
	toggle_row(p, "Aimbot", "Moves the camera onto the closest target in FOV", function() return cfg.aim.enabled end, function(v) cfg.aim.enabled = v end)
	select_row(p, "Activation", MODES, function() return cfg.aim.mode end, function(v) cfg.aim.mode = v end)
	slider_row(p, "FOV Radius", 20, 600, 5, function() return cfg.aim.fov end, function(v) cfg.aim.fov = v end, function(v)
		return string.format("%d px", v)
	end)
	slider_row(p, "Speed", 2, 100, 1, function() return cfg.aim.speed end, function(v) cfg.aim.speed = v end, function(v)
		return string.format("%d%%", v)
	end)
	select_row(p, "Target Part", PARTS, function() return cfg.aim.part end, function(v) cfg.aim.part = v end)
	toggle_row(p, "Wall Check", "Only aim at visible targets", function() return cfg.aim.wall_check end, function(v) cfg.aim.wall_check = v end)
	toggle_row(p, "Team Check", nil, function() return cfg.aim.team_check end, function(v) cfg.aim.team_check = v end)
	toggle_row(p, "Show FOV Circle", nil, function() return cfg.aim.show_fov end, function(v) cfg.aim.show_fov = v end)

	section(p, "Silent Aim // Shot Redirect")
	toggle_row(p, "Silent Aim", "Hooks WeaponService target functions", function() return cfg.silent.enabled end, function(v) cfg.silent.enabled = v end)
	slider_row(p, "FOV Radius", 20, 600, 5, function() return cfg.silent.fov end, function(v) cfg.silent.fov = v end, function(v)
		return string.format("%d px", v)
	end)
	select_row(p, "Target Part", PARTS, function() return cfg.silent.part end, function(v) cfg.silent.part = v end)
	toggle_row(p, "Wall Check", "Only redirect to visible targets", function() return cfg.silent.wall_check end, function(v) cfg.silent.wall_check = v end)
	toggle_row(p, "Team Check", nil, function() return cfg.silent.team_check end, function(v) cfg.silent.team_check = v end)
	toggle_row(p, "Knife Throws", "Also redirects GetTargetPosition", function() return cfg.silent.knife end, function(v) cfg.silent.knife = v end)
	toggle_row(p, "Show FOV Circle", nil, function() return cfg.silent.show_fov end, function(v) cfg.silent.show_fov = v end)
	note_row(p, "Silent aim replaces GetMouseTargetCFrame / GetTargetPosition on the required WeaponService module table. Your camera stays where you look; the gun or knife target goes to the enemy. Regular aimbot uses camera lock and redirects shots through the camera-center ray while locked.")

	section(p, "Triggerbot // Auto Swing")
	local TRIG_MODES = { { l = "ALWAYS", v = "Always" }, { l = "HOLD RMB", v = "Hold RMB" }, { l = "HOLD E", v = "Hold E" } }
	toggle_row(p, "Triggerbot", "Auto-activates your weapon when a target enters the trigger FOV", function() return cfg.trigger.enabled end, function(v) cfg.trigger.enabled = v end)
	select_row(p, "Trigger Mode", TRIG_MODES, function() return cfg.trigger.mode end, function(v) cfg.trigger.mode = v end)
	slider_row(p, "Trigger FOV", 10, 400, 5, function() return cfg.trigger.fov end, function(v) cfg.trigger.fov = v end, function(v)
		return string.format("%d px", v)
	end)
	select_row(p, "Trigger Part", PARTS, function() return cfg.trigger.part end, function(v) cfg.trigger.part = v end)
	slider_row(p, "Trigger Delay", 0.02, 0.5, 0.02, function() return cfg.trigger.delay end, function(v) cfg.trigger.delay = v end, function(v)
		return string.format("%d ms", math.floor(v * 1000 + 0.5))
	end)
	toggle_row(p, "Trigger Wall Check", "Only trigger on visible targets", function() return cfg.trigger.wall_check end, function(v) cfg.trigger.wall_check = v end)
	toggle_row(p, "Trigger Team Check", nil, function() return cfg.trigger.team_check end, function(v) cfg.trigger.team_check = v end)
	toggle_row(p, "Auto Equip Weapon", "Equip a backpack weapon before triggering", function() return cfg.trigger.auto_equip end, function(v) cfg.trigger.auto_equip = v end)
	note_row(p, "Triggerbot finds the closest valid target inside the trigger FOV, arms a short aim window, then calls Tool:Activate(). While the window is open the WeaponService hooks resolve shots and knife swings straight onto the target.")
end

--============================================================ VISUALS page
do
	local p = add_page("visuals")
	section(p, "Lighting")
	toggle_row(p, "Fullbright", "Custom ambient light color", function() return cfg.visuals.fullbright end, function(v)
		cfg.visuals.fullbright = v
		State.apply_lighting()
	end)
	color_row(p, "Fullbright Color", function() return cfg.visuals.fb_color end, function(c)
		cfg.visuals.fb_color = c
		State.apply_lighting()
	end)
	toggle_row(p, "Custom Fog", nil, function() return cfg.visuals.fog end, function(v)
		cfg.visuals.fog = v
		State.apply_lighting()
	end)
	slider_row(p, "Fog Start", 0, 2000, 10, function() return cfg.visuals.fog_start end, function(v)
		cfg.visuals.fog_start = v
		State.apply_lighting()
	end, function(v)
		return string.format("%d", v)
	end)
	slider_row(p, "Fog End", 0, 4000, 25, function() return cfg.visuals.fog_end end, function(v)
		cfg.visuals.fog_end = v
		State.apply_lighting()
	end, function(v)
		return string.format("%d", v)
	end)
	color_row(p, "Fog Color", function() return cfg.visuals.fog_color end, function(c)
		cfg.visuals.fog_color = c
		State.apply_lighting()
	end)

	section(p, "Colliders")
	toggle_row(p, "Show Colliders", "Wireframe outlines of nearby collision parts, invisible walls included", function() return cfg.visuals.colliders end, function(v)
		cfg.visuals.colliders = v
		State.update_colliders()
	end)
	toggle_row(p, "Colliders X-Ray", "AlwaysOnTop", function() return cfg.visuals.colliders_top end, function(v)
		cfg.visuals.colliders_top = v
		State.update_colliders()
	end)
	slider_row(p, "Range", 20, 400, 5, function() return cfg.visuals.collider_range end, function(v)
		cfg.visuals.collider_range = v
		State.update_colliders()
	end, function(v)
		return string.format("%d studs", v)
	end)
	slider_row(p, "Max Parts", 20, 400, 10, function() return cfg.visuals.collider_max end, function(v)
		cfg.visuals.collider_max = v
		State.update_colliders()
	end, function(v)
		return tostring(v)
	end)
	color_row(p, "Collider Color", function() return cfg.visuals.collider_color end, function(c)
		cfg.visuals.collider_color = c
		State.update_colliders()
	end)

	section(p, "Bullet Tracers")
	toggle_row(p, "Bullet Tracers", "Lines for every gunshot on the server", function() return cfg.visuals.tracers end, function(v) cfg.visuals.tracers = v end)
	color_row(p, "Tracer Color", function() return cfg.visuals.tracer_color end, function(c) cfg.visuals.tracer_color = c end)
	note_row(p, "Tracers read WeaponService.GunFired (tool, origin, hit, color) and draw a screen-space line that fades in 0.3s.")

	section(p, "HUD")
	toggle_row(p, "Crosshair", "Static center crosshair with a dot", function() return cfg.visuals.crosshair end, function(v) cfg.visuals.crosshair = v end)
	color_row(p, "Crosshair Color", function() return cfg.visuals.crosshair_color end, function(c) cfg.visuals.crosshair_color = c end)
	toggle_row(p, "FPS + Module HUD", "Top-left watermark with FPS and active modules", function() return cfg.hud.enabled end, function(v) cfg.hud.enabled = v end)
	note_row(p, "Colliders are scanned around YOUR character (HumanoidRootPart), not the camera, so wires appear on walls and props right next to you. SelectionBoxes include invisible parts and never touch the real geometry.")
end

--============================================================ MOTION page
do
	local p = add_page("motion")
	section(p, "Spinner // Spinbot + Knife Orbit")
	toggle_row(p, "Spinner (Spinbot)", "Spins your character on the Y axis every frame", function() return cfg.spin.enabled end, function(v) cfg.spin.enabled = v end)
	slider_row(p, "Spin Speed", 60, 1440, 30, function() return cfg.spin.speed end, function(v) cfg.spin.speed = v end, function(v)
		return string.format("%d deg/s", v)
	end)
	toggle_row(p, "Knife Orbit", "Spawns orbiting knife copies from the selected skin", function() return cfg.spin.orbit end, function(v)
		cfg.spin.orbit = v
		if not v then Game.clear_orbit() end
	end)
	slider_row(p, "Orbit Blades", 1, 8, 1, function() return cfg.spin.orbit_count end, function(v) cfg.spin.orbit_count = v end, function(v)
		return tostring(v)
	end)
	slider_row(p, "Orbit Radius", 2, 12, 0.5, function() return cfg.spin.orbit_radius end, function(v) cfg.spin.orbit_radius = v end, function(v)
		return string.format("%.1f studs", v)
	end)
	slider_row(p, "Orbit Height", -2, 6, 0.5, function() return cfg.spin.orbit_height end, function(v) cfg.spin.orbit_height = v end, function(v)
		return string.format("%.1f studs", v)
	end)
	slider_row(p, "Orbit Speed", 30, 720, 30, function() return cfg.spin.orbit_speed end, function(v) cfg.spin.orbit_speed = v end, function(v)
		return string.format("%d deg/s", v)
	end)

	section(p, "Anti-Fling")
	toggle_row(p, "Anti-Fling", "Cancels launch velocity, spin and position jumps on your character", function() return cfg.antifling.enabled end, function(v) cfg.antifling.enabled = v end)
	slider_row(p, "Speed Threshold", 100, 2000, 50, function() return cfg.antifling.threshold end, function(v) cfg.antifling.threshold = v end, function(v)
		return string.format("%d studs/s", v)
	end)
	toggle_row(p, "Anchor On Launch", "Temporarily anchors your root for 0.2s when a fling is detected", function() return cfg.antifling.anchor end, function(v) cfg.antifling.anchor = v end)

	section(p, "Fling")
	local FLING_MODES = {
		{ l = "BUTTON", v = "Button" }, { l = "KEY F", v = "Key F" },
		{ l = "TOUCH", v = "Touch" }, { l = "BOTH", v = "Both" },
	}
	toggle_row(p, "Fling", "Launches the nearest enemy (or anyone who touches you)", function() return cfg.fling.enabled end, function(v) cfg.fling.enabled = v end)
	select_row(p, "Fling Mode", FLING_MODES, function() return cfg.fling.mode end, function(v) cfg.fling.mode = v end)
	slider_row(p, "Fling Power", 5000, 100000, 5000, function() return cfg.fling.power end, function(v) cfg.fling.power = v end, function(v)
		return tostring(v)
	end)
	slider_row(p, "Fling Radius", 5, 80, 1, function() return cfg.fling.radius end, function(v) cfg.fling.radius = v end, function(v)
		return string.format("%d studs", v)
	end)
	toggle_row(p, "Fling Team Check", "Never fling players on your team", function() return cfg.fling.team_check end, function(v) cfg.fling.team_check = v end)
	note_row(p, "Fling: BUTTON = floating FLING button on screen, KEY F = hold F, TOUCH = fling players whose character touches yours, BOTH = all three. Client-side velocities work best on enemies near you. Anti-Fling watches your own character and zeroes any velocity above the threshold.")
end

--============================================================ SKINS page
do
	local p = add_page("skins")
	local skin_state = { page = 1, selected = nil, cards = {} }
	local render_all, refresh_preview, render_grid, apply_selected

	local function current_list()
		local list = Skins.db[cfg.skin.type] or {}
		local out = {}
		local q = string.lower(cfg.skin.search or "")
		local rar = cfg.skin.rarity
		for i = 1, #list do
			local it = list[i]
			local ok = true
			if rar == "Chroma" then
				ok = it.chroma
			elseif rar == "Event" then
				ok = (it.rarity == "Christmas" or it.rarity == "Halloween")
			elseif rar ~= "All" then
				ok = (it.rarity == rar)
			end
			if ok and q ~= "" then
				ok = string.find(it.lower, q, 1, true) ~= nil
			end
			if ok then
				out[#out + 1] = it
			end
		end
		return out
	end

	toggle_row(p, "Skin Changer", "Tap a skin card below to apply it instantly to your weapon", function() return cfg.skin.enabled end, function(v)
		cfg.skin.enabled = v
		if not v then
			Skins.restore_all()
		end
	end)
	toggle_row(p, "Apply To Others", "Also swaps enemy weapon meshes", function() return cfg.skin.others end, function(v) cfg.skin.others = v end)
	toggle_row(p, "Server Equip", "Equip owned item via Remotes.Inventory.Equip", function() return cfg.skin.server end, function(v) cfg.skin.server = v end)

	select_row(p, "Weapon Type", { { l = "KNIFE", v = "Knife" }, { l = "GUN", v = "Gun" } }, function() return cfg.skin.type end, function(v)
		cfg.skin.type = v
		cfg.skin.key = v == "Knife" and "DefaultKnife" or "DefaultGun"
		skin_state.page = 1
		skin_state.selected = Skins.find(v, cfg.skin.key) or Skins.db[v][1]
		if render_all then render_all() end
	end)
	select_row(p, "Rarity Filter", {
		{ l = "ALL", v = "All" }, { l = "CHROMA", v = "Chroma" }, { l = "GODLY", v = "Godly" },
		{ l = "ANCIENT", v = "Ancient" }, { l = "LEGENDARY", v = "Legendary" }, { l = "UNIQUE", v = "Unique" },
		{ l = "RARE", v = "Rare" }, { l = "UNCOMMON", v = "Uncommon" }, { l = "COMMON", v = "Common" },
		{ l = "CLASSIC", v = "Classic" }, { l = "EVENT", v = "Event" },
	}, function() return cfg.skin.rarity end, function(v)
		cfg.skin.rarity = v
		skin_state.page = 1
		if render_grid then render_grid() end
	end)
	text_row(p, "Search skins by name or key...", function() return cfg.skin.search end, function(v) cfg.skin.search = v end, function()
		skin_state.page = 1
		if render_grid then render_grid() end
	end)

	local preview = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 190), BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, p)
	corner(preview, 6)
	stroke(preview, Theme.border, 1, 0.4)
	local pv_img_bg = mk("Frame", {
		Size = UDim2.fromOffset(92, 92), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0,
	}, preview)
	corner(pv_img_bg, 8)
	local pv_img = mk("ImageLabel", {
		Size = UDim2.new(1, -8, 1, -8), Position = UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit,
	}, pv_img_bg)
	local pv_name = mk("TextLabel", {
		Position = UDim2.fromOffset(6, 104), Size = UDim2.new(1, -12, 0, 18), BackgroundTransparency = 1,
		Text = "", Font = F_BLACK, TextSize = 14, TextColor3 = Theme.text, TextTruncate = Enum.TextTruncate.AtEnd,
	}, preview)
	local pv_rar = mk("TextLabel", {
		Position = UDim2.fromOffset(6, 122), Size = UDim2.new(1, -12, 0, 14), BackgroundTransparency = 1,
		Text = "", Font = F_BOLD, TextSize = 10, TextColor3 = Theme.dim, TextTruncate = Enum.TextTruncate.AtEnd,
	}, preview)
	local pv_meta = mk("TextLabel", {
		Position = UDim2.fromOffset(6, 137), Size = UDim2.new(1, -12, 0, 12), BackgroundTransparency = 1,
		Text = "", Font = F_MONO, TextSize = 9, TextColor3 = Theme.dim, TextTruncate = Enum.TextTruncate.AtEnd,
	}, preview)
	local pv_apply = mk("TextButton", {
		Position = UDim2.fromOffset(8, 156), Size = UDim2.new(0.58, -12, 0, 28),
		BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Text = "APPLY SKIN", Font = F_BLACK,
		TextSize = 10, TextColor3 = C(255, 255, 255), AutoButtonColor = false,
	}, preview)
	corner(pv_apply, 6)
	local pv_restore = mk("TextButton", {
		Position = UDim2.new(0.58, 0, 0, 156), Size = UDim2.new(0.42, -8, 0, 28),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0, Text = "RESTORE", Font = F_BLACK,
		TextSize = 10, TextColor3 = Theme.text, AutoButtonColor = false,
	}, preview)
	corner(pv_restore, 6)

	-- Live diagnostics: always says whether a tool/mesh was found and how many
	-- meshes carry the skin right now (or the exact error if enforcement failed).
	local sk_diag = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Theme.card, BorderSizePixel = 0,
		Text = "LIVE  waiting for skin changer...", Font = F_MONO, TextSize = 9, TextColor3 = Theme.dim,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}, p)
	corner(sk_diag, 5)
	do
		local padl = Instance.new("UIPadding")
		padl.PaddingLeft = UDim.new(0, 6)
		padl.PaddingRight = UDim.new(0, 6)
		padl.PaddingTop = UDim.new(0, 2)
		padl.Parent = sk_diag
	end

	local page_row = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1,
	}, p)
	local prev_btn = mk("TextButton", {
		Size = UDim2.new(0.28, 0, 1, 0), BackgroundColor3 = Theme.card2, BorderSizePixel = 0,
		Text = "< PREV", Font = F_BLACK, TextSize = 10, TextColor3 = Theme.text, AutoButtonColor = false,
	}, page_row)
	corner(prev_btn, 5)
	local page_lbl = mk("TextLabel", {
		Position = UDim2.new(0.28, 0, 0, 0), Size = UDim2.new(0.44, 0, 1, 0), BackgroundTransparency = 1,
		Text = "1 / 1", Font = F_MONO, TextSize = 10, TextColor3 = Theme.dim,
	}, page_row)
	local next_btn = mk("TextButton", {
		Position = UDim2.new(0.72, 0, 0, 0), Size = UDim2.new(0.28, 0, 1, 0),
		BackgroundColor3 = Theme.card2, BorderSizePixel = 0, Text = "NEXT >", Font = F_BLACK,
		TextSize = 10, TextColor3 = Theme.text, AutoButtonColor = false,
	}, page_row)
	corner(next_btn, 5)

	local grid = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
	}, p)

	refresh_preview = function()
		local it = skin_state.selected
		if not it then
			pv_name.Text = "NO ITEM SELECTED"
			pv_img.Image = ""
			pv_rar.Text = ""
			pv_meta.Text = ""
			return
		end
		pv_img.Image = it.url
		pv_name.Text = it.name
		local rc = Skins.rarity_color[it.rarity] or Theme.dim
		pv_rar.Text = string.upper(it.rarity or "?") .. (it.chroma and " // CHROMA" or "")
		pv_rar.TextColor3 = rc
		pv_meta.Text = string.upper(it.type) .. " // " .. it.key .. " // ID " .. it.id
	end

	render_grid = function()
		for i = 1, #skin_state.cards do
			skin_state.cards[i]:Destroy()
		end
		skin_state.cards = {}
		local items = current_list()
		local total = #items
		local page_w = p.AbsoluteSize.X
		local inner_w = page_w > 40 and (page_w - 22) or 280
		-- Wide horizontal panel: use more columns instead of giant cards.
		-- Mock/portrait width (278) gives 3 columns like before; a ~700px
		-- landscape page gives 6 columns x 4 rows = the same 24 cards/page.
		local cols = clamp(math.floor((inner_w + 6) / 106), 3, 8)
		local rows_per_page = math.ceil(24 / cols)
		local page_size = cols * rows_per_page
		local pages = math.max(1, math.ceil(total / page_size))
		if skin_state.page > pages then skin_state.page = pages end
		if skin_state.page < 1 then skin_state.page = 1 end
		page_lbl.Text = string.format("%d / %d  (%d)", skin_state.page, pages, total)
		local cw = math.floor((inner_w - 6 * (cols - 1)) / cols)
		if cw < 60 then cw = 60 end
		local s = cw - 8
		local ch = cw + 20
		local start_i = (skin_state.page - 1) * page_size + 1
		local end_i = math.min(start_i + page_size - 1, total)
		local n = 0
		for i = start_i, end_i do
			local it = items[i]
			local col = n % cols
			local row = math.floor(n / cols)
			n = n + 1
			local card = mk("TextButton", {
				Size = UDim2.fromOffset(cw, ch), Position = UDim2.fromOffset(col * (cw + 6), row * (ch + 6)),
				BackgroundColor3 = Theme.card, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
			}, grid)
			corner(card, 6)
			local selected = (skin_state.selected and skin_state.selected.type == it.type and skin_state.selected.key == it.key)
			stroke(card, selected and Theme.accent or Theme.border, selected and 2 or 1, selected and 0 or 0.3)
			local img = mk("ImageLabel", {
				Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(s, s),
				BackgroundColor3 = Theme.card2, BorderSizePixel = 0, BackgroundTransparency = 0,
				Image = it.url, ScaleType = Enum.ScaleType.Fit,
			}, card)
			corner(img, 4)
			mk("TextLabel", {
				Position = UDim2.fromOffset(3, s + 5), Size = UDim2.fromOffset(cw - 6, 11),
				BackgroundTransparency = 1, Text = it.name, Font = F_MED, TextSize = 9, TextColor3 = Theme.text,
				TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
			}, card)
			mk("Frame", {
				Position = UDim2.new(0, 4, 1, -5), Size = UDim2.new(1, -8, 0, 3),
				BackgroundColor3 = Skins.rarity_color[it.rarity] or Theme.dim, BorderSizePixel = 0,
			}, card)
			-- One tap on a card selects AND applies the skin immediately. The
			-- separate APPLY SKIN button higher up the page is now optional, so
			-- nothing depends on scrolling back to the preview.
			bind(card.Activated, function()
				skin_state.selected = it
				refresh_preview()
				render_grid()
				if apply_selected then apply_selected(false) end
			end)
			skin_state.cards[#skin_state.cards + 1] = card
		end
		local rows = math.max(1, math.ceil(math.max(n, 1) / cols))
		grid.Size = UDim2.new(1, 0, 0, rows * (ch + 6))
	end

	render_all = function()
		refresh_preview()
		render_grid()
	end

	apply_selected = function(silent)
		local it = skin_state.selected
		if not it then return end
		Skins.apply(it.type, it.key)
		for i = 1, #State.refreshers do
			pcall(State.refreshers[i])
		end
		if not silent then
			State.toast("skin applied: " .. it.name)
		end
	end
	bind(pv_apply.Activated, function()
		apply_selected(false)
	end)
	bind(pv_restore.Activated, function()
		Skins.reset_kind(cfg.skin.type)
		refresh_preview()
		for i = 1, #State.refreshers do
			pcall(State.refreshers[i])
		end
		State.toast("default skin restored")
	end)
	bind(prev_btn.Activated, function()
		skin_state.page = math.max(1, skin_state.page - 1)
		render_grid()
	end)
	bind(next_btn.Activated, function()
		skin_state.page = skin_state.page + 1
		render_grid()
	end)
	bind(Camera:GetPropertyChangedSignal("ViewportSize"), function()
		if p.Visible then
			render_grid()
		end
	end)

	skin_state.selected = Skins.find(cfg.skin.type, cfg.skin.key) or Skins.db[cfg.skin.type][1]
	State.skins_page = { render = render_all, state = skin_state, diag = sk_diag }
	State.tab_open_cb["skins"] = function()
		task.wait(0.05)
		render_all()
	end

	task.spawn(function()
		while not State.unloaded do
			if State.skin_error and cfg.skin.enabled then
				sk_diag.Text = "SKIN ERROR: " .. tostring(State.skin_error)
				sk_diag.TextColor3 = Theme.accent
			elseif not cfg.skin.enabled then
				sk_diag.Text = "LIVE  changer off вЂ” tap any skin card to apply it instantly"
				sk_diag.TextColor3 = Theme.dim
			else
				local d = State.skin_diag
				if d then
					local names = (#d.tools > 0) and table.concat(d.tools, ", ") or "NO local tool found вЂ” equip your knife/gun"
					sk_diag.Text = "LIVE  " .. names .. "  //  meshes " .. tostring(d.targets or 0) .. "  //  patched " .. tostring(d.patched or 0) .. "/" .. tostring(d.targets or 0)
					sk_diag.TextColor3 = ((d.patched or 0) > 0) and Theme.good or Theme.amber
				end
			end
			task.wait(0.5)
		end
	end)
end

--============================================================ reset / restore
local function reset_settings()
	for sec, tbl in pairs(DEFAULTS) do
		if type(tbl) == "table" then
			for k, v in pairs(tbl) do
				if typeof(v) == "Color3" then
					cfg[sec][k] = Color3.new(v.R, v.G, v.B)
				else
					cfg[sec][k] = v
				end
			end
		end
	end
	Skins.restore_all()
	Game.release_dynamics()
	Game.clear_orbit()
	State.apply_lighting()
	State.update_colliders()
	State.update_crosshair()
	State.update_hud()
	for i = 1, #State.refreshers do
		pcall(State.refreshers[i])
	end
	if State.skins_page then
		State.skins_page.state.page = 1
		State.skins_page.state.selected = Skins.find(cfg.skin.type, cfg.skin.key) or Skins.db[cfg.skin.type][1]
		pcall(State.skins_page.render)
	end
	State.toast("settings reset")
end

local function restore_visuals()
	cfg.esp.enabled = false
	cfg.chams.enemies = false
	cfg.chams.self_chams = false
	cfg.chams.hands = false
	cfg.chams.weapon = false
	cfg.aim.enabled = false
	cfg.silent.enabled = false
	cfg.trigger.enabled = false
	cfg.spin.enabled = false
	cfg.spin.orbit = false
	cfg.visuals.fullbright = false
	cfg.visuals.fog = false
	cfg.visuals.colliders = false
	cfg.visuals.tracers = false
	cfg.visuals.crosshair = false
	cfg.skin.enabled = false
	Skins.restore_all()
	Game.release_dynamics()
	Game.clear_orbit()
	State.apply_lighting()
	State.update_colliders()
	State.update_crosshair()
	State.update_hud()
	State.clear_highlights()
	State.clear_esp()
	for i = 1, #State.refreshers do
		pcall(State.refreshers[i])
	end
	if State.skins_page then
		pcall(State.skins_page.render)
	end
	State.toast("visuals restored")
end

--============================================================ MISC page
do
	local p = add_page("misc")
	section(p, "Status")
	local st_card = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Theme.card, BorderSizePixel = 0,
	}, p)
	corner(st_card, 6)
	local st_hook = mk("TextLabel", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Text = "HOOK  ...", Font = F_MONO, TextSize = 10, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, st_card)
	local st_roles = mk("TextLabel", {
		Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Text = "ROLES ...", Font = F_MONO, TextSize = 10, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, st_card)
	local st_skins = mk("TextLabel", {
		Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Text = "SKINS ...", Font = F_MONO, TextSize = 10, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, st_card)
	local st_skin = mk("TextLabel", {
		Position = UDim2.fromOffset(10, 57), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Text = "SKIN  ...", Font = F_MONO, TextSize = 10, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, st_card)
	local st_events = mk("TextLabel", {
		Position = UDim2.fromOffset(10, 74), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1,
		Text = "EVENTS ...", Font = F_MONO, TextSize = 10, TextColor3 = Theme.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, st_card)
	task.spawn(function()
		while not State.unloaded do
			st_hook.Text = "HOOK  " .. (State.hook_ok and "OK" or "FAILED")
			st_hook.TextColor3 = State.hook_ok and Theme.good or Theme.accent
			st_roles.Text = "ROLES " .. (State.roles_ok and "OK" or "WAITING")
			st_roles.TextColor3 = State.roles_ok and Theme.good or Theme.amber
			st_skins.Text = "SKINS " .. tostring(Skins.count or 0) .. " (KNIFE " .. tostring(Skins.db and #Skins.db.Knife or 0) .. " / GUN " .. tostring(Skins.db and #Skins.db.Gun or 0) .. ")"
			st_skins.TextColor3 = Theme.text
			if cfg.skin.enabled and State.skin_error then
				st_skin.Text = "SKIN  ERROR " .. string.sub(tostring(State.skin_error), 1, 70)
				st_skin.TextColor3 = Theme.accent
			else
				st_skin.Text = "SKIN  " .. (cfg.skin.enabled and (cfg.skin.type .. ":" .. cfg.skin.key .. "  patched " .. tostring(State.skins_patched or 0)) or "off")
				st_skin.TextColor3 = cfg.skin.enabled and Theme.good or Theme.dim
			end
			st_events.Text = string.format("EVENTS triggers %d // flings %d // anti-fling %d // fps %d", State.triggers or 0, State.flings or 0, State.af_count or 0, math.floor((State.fps or 60) + 0.5))
			st_events.TextColor3 = Theme.dim
			task.wait(1)
		end
	end)

	section(p, "Actions")
	button_row(p, "RESET SETTINGS", false, function()
		reset_settings()
	end)
	button_row(p, "RESTORE VISUALS + SKINS", false, function()
		restore_visuals()
	end)
	button_row(p, "UNLOAD SCRIPT", true, function()
		State.unload()
	end)

	section(p, "Info")
	note_row(p, "MOBILE: drag the red umbrella button anywhere; tap it to open. Drag the header to move the window. Sliders follow your finger. Tap a color swatch for RGB + presets. PC: RightShift toggles the menu.")
	note_row(p, "SILENT AIM: hooks GetMouseTargetCFrame and GetTargetPosition on the shared WeaponService module. Knife throws are redirected too while Knife Throws is on.")
	note_row(p, "SKINS: swaps every mesh of the tool (Handle + VH visual handle + MeshPart / SpecialMesh / FileMesh), all GlowTool clones (PlayerScripts.ToolHandleVisuals and the copy that follows the equipped Handle) and thrown KnifeVisual copies. Weapon kind is detected by tag, name or mesh id from the full 1024 item DB. Server Equip fires Remotes.Inventory.Equip(key, 'Weapons') for items you actually own.")
	note_row(p, "EXTRAS: floating FLING button (MOTION tab), HUD watermark with FPS + active modules, crosshair, knife orbit that mirrors your selected skin, and a skin catalog regenerated from the live Item database (1024 items, 67 weapons the old list missed).")
end

--============================================================ render loop
local function on_render_aim(dt)
	if State.unloaded then return end
	State.aim_active = false
	if Workspace.CurrentCamera then Camera = Workspace.CurrentCamera end
	if not cfg.aim.enabled then return end
	if not Game.aim_key_active() then return end
	local _, pos = Game.pick_target(cfg.aim)
	if not pos then return end
	State.aim_active = true
	State.aim_pos = pos
	local cam = Camera
	local want = CFrame.lookAt(cam.CFrame.Position, pos)
	local s = clamp(cfg.aim.speed / 100, 0.01, 1)
	local alpha = 1 - (1 - s) ^ (clamp(dt, 0.001, 0.1) * 60)
	cam.CFrame = cam.CFrame:Lerp(want, alpha)
end

local function on_render_esp(dt)
	if State.unloaded then return end
	dt = clamp(dt or 0, 0, 0.25)
	State.clock = State.clock + dt
	State.fps_frames = State.fps_frames + 1
	State.fps_time = State.fps_time + dt
	if State.fps_time >= 0.5 then
		State.fps = State.fps_frames / State.fps_time
		State.fps_frames = 0
		State.fps_time = 0
	end
	local cam = Workspace.CurrentCamera
	if cam and cam ~= Camera then
		Camera = cam
	end
	State.update_fov_circles()
	State.animate_brand(dt)
	pcall(State.update_esp)
	State.update_tracers(dt)
	-- gameplay modules
	pcall(Game.trigger_step, dt)
	pcall(Game.anti_fling_step, dt)
	if cfg.fling.enabled and (cfg.fling.mode == "Key F" or cfg.fling.mode == "Both") then
		if UserInputService:IsKeyDown(Enum.KeyCode.F) then
			pcall(Game.fling_nearest)
		end
	end
	pcall(Game.orbit_step, dt)
	pcall(Game.spin_step, dt)
	State.timers.hud = State.timers.hud + dt
	if State.timers.hud >= 0.25 then
		State.timers.hud = 0
		pcall(State.update_hud)
		pcall(State.update_crosshair)
	end
	State.timers.chams = State.timers.chams + dt
	if State.timers.chams >= 0.2 then
		State.timers.chams = 0
		pcall(State.refresh_highlights)
		if cfg.visuals.fullbright or cfg.visuals.fog then
			pcall(State.apply_lighting)
		end
	end
	State.timers.colliders = State.timers.colliders + dt
	if State.timers.colliders >= 0.7 then
		State.timers.colliders = 0
		pcall(State.update_colliders)
	end
	State.timers.skins = State.timers.skins + dt
	if State.timers.skins >= 0.2 then
		State.timers.skins = 0
		pcall(State.enforce_skins)
	end
end

local unload_fn
unload_fn = function()
	if State.unloaded then return end
	State.unloaded = true
	pcall(function()
		RunService:UnbindFromRenderStep("UmbrellaAim")
		RunService:UnbindFromRenderStep("UmbrellaESP")
	end)
	for i = 1, #State.conns do
		pcall(function()
			State.conns[i]:Disconnect()
		end)
	end
	State.conns = {}
	pcall(Game.restore_hooks)
	pcall(Game.reset_runtime)
	pcall(State.clear_highlights)
	pcall(State.clear_colliders)
	pcall(State.clear_esp)
	pcall(Skins.restore_all)
	cfg.visuals.fullbright = false
	cfg.visuals.fog = false
	pcall(State.apply_lighting)
	pcall(function()
		gui:Destroy()
	end)
	if ENV and ENV.UmbrellaMM2_Unload == unload_fn then
		ENV.UmbrellaMM2_Unload = nil
	end
end
State.unload = unload_fn
ENV.UmbrellaMM2_Unload = unload_fn

--============================================================ input + start
bind(UserInputService.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		toggle_panel()
	end
end)

RunService:BindToRenderStep("UmbrellaAim", Enum.RenderPriority.Camera.Value + 1, on_render_aim)
RunService:BindToRenderStep("UmbrellaESP", Enum.RenderPriority.Camera.Value + 2, on_render_esp)

set_tab("esp")
layout_panel()
State.build_splash()

