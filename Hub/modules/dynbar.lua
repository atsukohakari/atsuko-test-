local Bar = {}

Bar.REST_H = 30
Bar.TALL_H = 36
Bar.MAX_W = 320
Bar.TWEEN = 0.55
Bar.FADE = 0.24
Bar.GAP = 22
Bar.BARS = 5
Bar.BAR_MAX = { 7, 13, 17, 13, 7 }
Bar.BAR_W = 3
Bar.BAR_GAP = 2
Bar.ART = 26
Bar.BADGE = 26
Bar.SIDE = 36
Bar.SPIN = 40
Bar.HUE = 0.05
Bar.COLORS = { BLACK = { 0, 0, 0 }, WHITE = { 245, 245, 247 }, GRAY = { 142, 142, 147 }, GREEN = { 48, 209, 88 }, RED = { 255, 69, 58 }, KEY = { 38, 38, 40 } }

function Bar.palette()
	if not (Color3 and Color3.fromRGB) then return end
	for k, c in pairs(Bar.COLORS) do
		Bar[k] = Color3.fromRGB(c[1], c[2], c[3])
	end
end
Bar.palette()
Bar.AIKO_WORDS = { thinking = "thinking", listening = "listening", speaking = "speaking" }

function Bar.elapsed(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	local h, m, s = math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end

local function has(info)
	local music = type(info.song) == "string" and info.song ~= ""
	local script = type(info.scripts) == "table" and #info.scripts > 0
	return music, script
end

function Bar.mode(info, flip)
	if type(info) ~= "table" then return "rest" end
	if type(info.aiko) == "table" and Bar.AIKO_WORDS[info.aiko.state] then return "aiko" end
	local music, script = has(info)
	if music and script then return flip and "script" or "music" end
	if music then return "music" end
	if script then return "script" end
	return "rest"
end

function Bar.side(info, mode)
	if type(info) ~= "table" then return nil end
	local music, script = has(info)
	if music and mode ~= "music" then return "music" end
	if script and mode ~= "script" then return "script" end
	return nil
end

function Bar.waveWidth()
	return Bar.BARS * Bar.BAR_W + (Bar.BARS - 1) * Bar.BAR_GAP
end

local ctx
local bar = { alive = false, mode = "rest", info = nil, parts = {}, beat = 0, flip = false, side = nil, cap = Bar.MAX_W }

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function zOf()
	return (ctx.Pill.frame.ZIndex or 4000) + 1
end

local function label(parent, name, size, font, color)
	return new("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Font = font,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.fromOffset(40, Bar.TALL_H),
		ZIndex = zOf(),
		Text = "",
	}, parent)
end

local function width(text, size, font)
	if ctx.textWidth then
		local ok, w = pcall(ctx.textWidth, text, size, font)
		if ok and tonumber(w) then return math.ceil(w) end
	end
	return math.ceil(#tostring(text) * size * 0.55)
end

local function accent()
	if ctx.accentColor then
		local ok, c = pcall(ctx.accentColor)
		if ok and c then return c end
	end
	return ctx.T.accent or Color3.fromRGB(200, 168, 255)
end

local function hex(c)
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function shade(c, i)
	local ok, out = pcall(function()
		local h, s, v = c:ToHSV()
		local step = (i - (Bar.BARS + 1) / 2) * Bar.HUE
		return Color3.fromHSV((h + step) % 1, math.clamp(s + 0.08, 0, 1), math.clamp(v + 0.04, 0, 1))
	end)
	return ok and out or c
end

local function moving()
	return not (ctx.S and ctx.S.animations == false) and ctx.TweenService ~= nil
end

local function tween(o, t, goal, style, dir)
	if moving() then
		local ok = pcall(function()
			ctx.TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal):Play()
		end)
		if ok then return end
	end
	for k, v in pairs(goal) do
		o[k] = v
	end
end

local function tweenSize(w, h)
	local goal = UDim2.fromOffset(w, h)
	if bar.size and bar.size.X.Offset == w and bar.size.Y.Offset == h then return end
	bar.size = goal
	tween(ctx.Pill.frame, Bar.TWEEN, { Size = goal }, Enum.EasingStyle.Back)
end

local function paint()
	local f = ctx.Pill.frame
	if f.BackgroundColor3 ~= Bar.BLACK then f.BackgroundColor3 = Bar.BLACK end
	if f.BackgroundTransparency ~= 0 then f.BackgroundTransparency = 0 end
	local st = bar.parts.stroke
	if st and st.Transparency ~= 1 then st.Transparency = 1 end
end

local function iconIn(parent, name, size, color, offX)
	if not (ctx.UI and ctx.UI.icon) then return nil end
	local ok, ic = pcall(ctx.UI.icon, name, size, color, parent, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, offX or 0, 0.5, 0) })
	return ok and ic or nil
end

local function disc(parent, name, size, z)
	local a = new("ImageLabel", { Name = name, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0, 0.5), ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = Bar.KEY, Image = "", ZIndex = z, Visible = false }, parent)
	corner(a, size // 2)
	return a
end

local function badge(parent, name, size, z)
	local b = new("Frame", { Name = name, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Bar.GREEN, ZIndex = z, Visible = false }, parent)
	corner(b, size // 2)
	return b, iconIn(b, "play", math.floor(size * 0.42), Bar.BLACK, 1)
end

local function build()
	local f = ctx.Pill.frame
	local P = bar.parts
	local z = zOf()
	for _, key in ipairs({ "fps", "ping", "run", "dot1", "dot2", "dot3", "dot4", "note", "song", "clock" }) do
		local old = ctx.Pill[key]
		if old then
			pcall(function()
				old.Visible = false
			end)
		end
	end
	P.corner = f:FindFirstChildOfClass("UICorner")
	P.stroke = f:FindFirstChildOfClass("UIStroke")
	paint()
	P.scale = new("UIScale", { Name = "BarPop", Scale = 1 }, f)
	P.dot = new("Frame", { Name = "BarDot", BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0, 0.5), ZIndex = z + 1 }, f)
	corner(P.dot, 4)
	P.badge, P.badgeIcon = badge(f, "BarBadge", Bar.BADGE, z + 1)
	P.halo = new("Frame", { Name = "BarHalo", BorderSizePixel = 0, Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.78, ZIndex = z, Visible = false }, f)
	corner(P.halo, 8)
	P.title = label(f, "BarTitle", 12, ctx.FONT_B, Bar.WHITE)
	P.sub = label(f, "BarSub", 12, ctx.FONT_B, Bar.GRAY)
	P.sub.RichText = true
	P.bars = {}
	for i = 1, Bar.BARS do
		local b = new("Frame", { Name = "BarBeat" .. i, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(Bar.BAR_W, 3), ZIndex = z + 1, Visible = false }, f)
		corner(b, 2)
		P.bars[i] = b
	end
	P.stop = new("TextButton", { Name = "BarStop", Text = "", AutoButtonColor = true, BorderSizePixel = 0, Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0.5), ZIndex = z + 2, Visible = false, BackgroundColor3 = Bar.KEY }, f)
	corner(P.stop, 13)
	P.square = new("Frame", { Name = "Square", BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Bar.RED, ZIndex = z + 3 }, P.stop)
	corner(P.square, 2)
	P.art = disc(f, "BarArt", Bar.ART, z + 1)
	P.artNote = iconIn(P.art, "music", 12, Bar.GRAY)
	P.hole = new("Frame", { Name = "Hole", BorderSizePixel = 0, Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Bar.BLACK, BackgroundTransparency = 0.2, ZIndex = z + 2 }, P.art)
	corner(P.hole, 3)
	P.side = new("TextButton", { Name = "BarSide", Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.fromOffset(Bar.SIDE, Bar.SIDE), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 6, 0.5, 0), BackgroundColor3 = Bar.BLACK, ZIndex = z, Visible = false }, f)
	corner(P.side, Bar.SIDE // 2)
	P.sidePop = new("UIScale", { Scale = 1 }, P.side)
	P.sideArt = disc(P.side, "SideArt", Bar.ART, z + 1)
	P.sideArt.AnchorPoint = Vector2.new(0.5, 0.5)
	P.sideArt.Position = UDim2.fromScale(0.5, 0.5)
	P.sideNote = iconIn(P.sideArt, "music", 11, Bar.GRAY)
	P.sideBadge = badge(P.side, "SideBadge", Bar.BADGE, z + 1)
	P.sideBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	P.sideBadge.Position = UDim2.fromScale(0.5, 0.5)
	local logo = ctx.Pill.logo
	if logo then
		logo.Visible = false
	end
	P.stop.Activated:Connect(function()
		local s = bar.shown
		if s and ctx.onStop then pcall(ctx.onStop, s) end
	end)
	P.side.Activated:Connect(function()
		bar.flip = not bar.flip
		if bar.info then Bar.update(bar.info) end
	end)
end

local function hideAll()
	local P = bar.parts
	P.dot.Visible, P.halo.Visible, P.stop.Visible, P.badge.Visible = false, false, false, false
	P.title.Visible, P.sub.Visible = false, false
	for _, b in ipairs(P.bars) do
		b.Visible = false
	end
	P.art.Visible = false
end

local function place(o, x, w, h)
	o.Position = UDim2.new(0, x, 0.5, 0)
	o.AnchorPoint = Vector2.new(0, 0.5)
	o.Size = UDim2.fromOffset(w, h or Bar.TALL_H)
end

local function layoutBars(x, color)
	local P = bar.parts
	local base = color or accent()
	for i, b in ipairs(P.bars) do
		b.Visible = true
		b.BackgroundColor3 = color == Bar.GRAY and Bar.GRAY or shade(base, i)
		b.Position = UDim2.new(0, x + (i - 1) * (Bar.BAR_W + Bar.BAR_GAP), 0.5, 0)
	end
	return x + Bar.waveWidth()
end

local function orb(x, color)
	local P = bar.parts
	P.dot.Visible, P.halo.Visible = true, true
	P.dot.BackgroundColor3, P.halo.BackgroundColor3 = color, color
	P.dot.Position = UDim2.new(0, x, 0.5, 0)
	P.halo.Position = UDim2.new(0, x + 4, 0.5, 0)
	return x + 18
end

local function rest(info)
	local P = bar.parts
	local h = Bar.REST_H
	local clock = tostring(info.clock or "")
	P.dot.Visible = true
	P.dot.BackgroundColor3 = accent()
	if clock == "" then
		P.dot.Position = UDim2.new(0, (h - 8) / 2, 0.5, 0)
		return h, h
	end
	local cw = width(clock, 13, ctx.FONT_B) + 2
	P.title.Visible = true
	P.title.Text = clock
	P.title.TextSize = 13
	P.title.TextColor3 = Bar.WHITE
	place(P.title, 14, cw, h)
	local x = 14 + cw + 10
	P.dot.Position = UDim2.new(0, x, 0.5, 0)
	return x + 8 + 11, h
end

local function music(info)
	local P = bar.parts
	local h = Bar.TALL_H
	local x = 5
	local art = type(info.art) == "string" and info.art or ""
	P.art.Visible = true
	P.art.Image = art
	P.art.Position = UDim2.new(0, x, 0.5, 0)
	if P.artNote then P.artNote.Visible = art == "" end
	P.hole.Visible = art ~= ""
	x += Bar.ART + 10
	local title = tostring(info.song or "")
	local room = bar.cap - x - Bar.GAP - Bar.waveWidth() - 14
	local tw = math.min(room, width(title, 12, ctx.FONT_B) + 2)
	P.title.Visible = true
	P.title.Text = title
	P.title.TextSize = 12
	P.title.TextColor3 = info.playing and Bar.WHITE or Bar.GRAY
	place(P.title, x, tw, h)
	x += tw + Bar.GAP
	x = layoutBars(x, info.playing and accent() or Bar.GRAY)
	return x + 14, h
end

local function script(info)
	local P = bar.parts
	local h = Bar.TALL_H
	local rec = info.scripts[1]
	bar.shown = rec
	local x = 5
	if P.badgeIcon then
		P.badge.Visible = true
		P.badge.Position = UDim2.new(0, x, 0.5, 0)
		x += Bar.BADGE + 10
	else
		x = orb(13, Bar.GREEN)
	end
	local name = tostring(rec.name or "Script")
	if #info.scripts > 1 then name = name .. " +" .. (#info.scripts - 1) end
	local time = Bar.elapsed((info.now or os.clock()) - (tonumber(rec.since) or info.now or os.clock()))
	local plain = time
	local rich = time
	if info.reanim and info.reanim ~= "" then
		plain = info.reanim .. "  ·  " .. time
		rich = '<font color="' .. hex(Bar.GRAY) .. '">' .. info.reanim .. "  ·</font>  " .. time
	end
	local sw = math.min(140, width(plain, 12, ctx.FONT_B) + 2)
	local nw = math.min(120, width(name, 12, ctx.FONT_B) + 2, math.max(30, bar.cap - x - Bar.GAP - sw - 39))
	P.title.Visible = true
	P.title.Text = name
	P.title.TextSize = 12
	P.title.TextColor3 = Bar.WHITE
	place(P.title, x, nw, h)
	x += nw + Bar.GAP
	P.sub.Visible = true
	P.sub.Text = rich
	P.sub.TextColor3 = Bar.GREEN
	place(P.sub, x, sw, h)
	x += sw + 8
	P.stop.Visible = true
	x += 26
	P.stop.Position = UDim2.new(0, x, 0.5, 0)
	return x + 5, h
end

local function aiko(info)
	local P = bar.parts
	local h = Bar.TALL_H
	local x = orb(13, accent())
	local name = ctx.aikoName or "Aiko"
	local nw = width(name, 12, ctx.FONT_B) + 2
	P.title.Visible = true
	P.title.Text = name
	P.title.TextSize = 12
	P.title.TextColor3 = Bar.WHITE
	place(P.title, x, nw, h)
	x += nw + Bar.GAP
	local word = Bar.AIKO_WORDS[info.aiko.state]
	if info.aiko.state == "speaking" then
		P.sub.Text = word
		x = layoutBars(x) + 14
	else
		local sw = width(word, 12, ctx.FONT_B) + 2
		P.sub.Visible = true
		P.sub.Text = word
		P.sub.TextColor3 = accent()
		place(P.sub, x, sw, h)
		x += sw + 14
	end
	return x, h
end

local function sideOnRight()
	local pos = ctx.S and ctx.S.barPos
	return pos ~= "right" and pos ~= "bottomright"
end

local function showSide(kind, info)
	local P = bar.parts
	local was = bar.side
	bar.side = kind
	if not kind then
		P.side.Visible = false
		return
	end
	local right = sideOnRight()
	P.side.AnchorPoint = Vector2.new(right and 0 or 1, 0.5)
	P.side.Position = UDim2.new(right and 1 or 0, right and 6 or -6, 0.5, 0)
	P.side.Visible = true
	P.sideArt.Visible = kind == "music"
	P.sideBadge.Visible = kind == "script"
	if kind == "music" then
		local art = type(info.art) == "string" and info.art or ""
		P.sideArt.Image = art
		if P.sideNote then P.sideNote.Visible = art == "" end
	end
	if was ~= kind then
		P.sidePop.Scale = 0.2
		tween(P.sidePop, Bar.TWEEN, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

local function fadeIn()
	local P = bar.parts
	if not moving() then return end
	for _, o in ipairs({ P.title, P.sub }) do
		if o.Visible then
			o.TextTransparency = 1
			tween(o, Bar.FADE, { TextTransparency = 0 })
		end
	end
	if P.art.Visible then
		P.art.ImageTransparency = 1
		tween(P.art, Bar.FADE, { ImageTransparency = 0 })
	end
	P.scale.Scale = 0.92
	tween(P.scale, Bar.TWEEN, { Scale = 1 }, Enum.EasingStyle.Back)
end

function Bar.update(info)
	if not bar.alive then return end
	info = info or {}
	info.now = info.now or os.clock()
	bar.info = info
	local mode = Bar.mode(info, bar.flip)
	local side = Bar.side(info, mode)
	bar.cap = Bar.MAX_W - (side and Bar.SIDE + 6 or 0)
	local changed = mode ~= bar.mode
	if changed then
		bar.mode = mode
		if mode ~= "script" then bar.shown = nil end
	end
	paint()
	hideAll()
	local w, h
	if mode == "aiko" then
		w, h = aiko(info)
	elseif mode == "script" then
		w, h = script(info)
	elseif mode == "music" then
		w, h = music(info)
	else
		w, h = rest(info)
	end
	w = math.min(bar.cap, math.max(h, math.floor(w + 0.5)))
	local c = bar.parts.corner
	if c then c.CornerRadius = UDim.new(0, math.floor(h / 2)) end
	showSide(side, info)
	tweenSize(w, h)
	if changed then fadeIn() end
	return mode, w, h
end

function Bar.beat(dt, level)
	if not bar.alive then return end
	local P = bar.parts
	bar.beat = (bar.beat + (dt or 0)) % 1000
	local info = bar.info
	local playing = info and info.playing
	local live = (bar.mode == "music" and playing) or (bar.mode == "aiko" and info and info.aiko and info.aiko.state == "speaking")
	if playing then
		local turn = (dt or 0) * Bar.SPIN
		if P.art.Visible and P.art.Image ~= "" then P.art.Rotation = (P.art.Rotation + turn) % 360 end
		if P.side.Visible and P.sideArt.Visible and P.sideArt.Image ~= "" then P.sideArt.Rotation = (P.sideArt.Rotation + turn) % 360 end
	end
	if P.halo and P.halo.Visible then
		local pulse = 0.5 + 0.5 * math.sin(bar.beat * 4)
		P.halo.Size = UDim2.fromOffset(12 + math.floor(pulse * 8 + 0.5), 12 + math.floor(pulse * 8 + 0.5))
		P.halo.BackgroundTransparency = 0.62 + pulse * 0.3
	end
	if bar.mode == "rest" and P.dot.Visible then
		P.dot.BackgroundTransparency = 0.25 + 0.25 * math.sin(bar.beat * 2)
	elseif P.dot.BackgroundTransparency ~= 0 then
		P.dot.BackgroundTransparency = 0
	end
	if not live then
		for _, b in ipairs(P.bars) do
			b.Size = UDim2.fromOffset(Bar.BAR_W, 3)
		end
		return
	end
	local lv = math.clamp(tonumber(level) or 0.5, 0.12, 1)
	for i, b in ipairs(P.bars) do
		local wave = 0.55 + 0.45 * math.sin(bar.beat * (5 + i * 1.7) + i * 1.3)
		local hgt = math.max(3, math.floor(Bar.BAR_MAX[i] * lv * wave + 0.5))
		b.Size = UDim2.fromOffset(Bar.BAR_W, hgt)
	end
end

function Bar.state()
	return { mode = bar.mode, size = bar.size, shown = bar.shown, parts = bar.parts, side = bar.side, flip = bar.flip }
end

function Bar.init(c)
	ctx = c
	Bar.palette()
	bar.alive = true
	bar.parts = {}
	bar.size = nil
	bar.side = nil
	bar.flip = false
	build()
	if ctx.RunService and ctx.RunService.Heartbeat then
		bar.conn = ctx.RunService.Heartbeat:Connect(function(dt)
			if not bar.alive then return end
			local level = ctx.level and ctx.level(bar.mode) or nil
			pcall(Bar.beat, dt, level)
		end)
	end
	return Bar
end

function Bar.destroy()
	bar.alive = false
	if bar.conn then
		pcall(function() bar.conn:Disconnect() end)
		bar.conn = nil
	end
	for key, o in pairs(bar.parts) do
		if key ~= "corner" and key ~= "stroke" and typeof(o) == "Instance" then pcall(function() o:Destroy() end) end
	end
	for _, b in ipairs(bar.parts.bars or {}) do
		pcall(function() b:Destroy() end)
	end
	bar.parts = {}
end

return Bar
