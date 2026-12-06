local Bar = {}

Bar.REST_H = 28
Bar.TALL_H = 34
Bar.MAX_W = 300
Bar.SWAP = 6
Bar.TWEEN = 0.38
Bar.BARS = 4
Bar.BAR_MAX = { 9, 15, 11, 6 }
Bar.ART = 24
Bar.BADGE = 22
Bar.COLORS = { BLACK = { 0, 0, 0 }, WHITE = { 245, 245, 247 }, GRAY = { 142, 142, 147 }, GREEN = { 48, 209, 88 }, RED = { 255, 69, 58 }, KEY = { 44, 44, 46 } }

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

function Bar.mode(info, now, since)
	if type(info) ~= "table" then return "rest" end
	if type(info.aiko) == "table" and Bar.AIKO_WORDS[info.aiko.state] then return "aiko" end
	local music = type(info.song) == "string" and info.song ~= ""
	local script = type(info.scripts) == "table" and #info.scripts > 0
	if music and script then
		local turn = math.floor(((now or 0) - (since or 0)) / Bar.SWAP) % 2
		return turn == 0 and "music" or "script"
	end
	if music then return "music" end
	if script then return "script" end
	return "rest"
end

local ctx
local bar = { alive = false, mode = "rest", info = nil, since = 0, parts = {}, beat = 0 }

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
		ZIndex = (ctx.Pill.frame.ZIndex or 4000) + 1,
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

local function tweenSize(w, h)
	local f = ctx.Pill.frame
	local goal = UDim2.fromOffset(w, h)
	if bar.size and bar.size.X.Offset == w and bar.size.Y.Offset == h then return end
	bar.size = goal
	local TS = ctx.TweenService
	if TS and not (ctx.S and ctx.S.animations == false) then
		local ok = pcall(function()
			TS:Create(f, TweenInfo.new(Bar.TWEEN, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = goal }):Play()
		end)
		if ok then return end
	end
	f.Size = goal
end

local function paint()
	local f = ctx.Pill.frame
	if f.BackgroundColor3 ~= Bar.BLACK then f.BackgroundColor3 = Bar.BLACK end
	if f.BackgroundTransparency ~= 0 then f.BackgroundTransparency = 0 end
	local st = bar.parts.stroke
	if st and st.Transparency ~= 1 then st.Transparency = 1 end
end

local function build()
	local f = ctx.Pill.frame
	local P = bar.parts
	local z = (f.ZIndex or 4000) + 1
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
	P.dot = new("Frame", { Name = "BarDot", BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0, 0.5), ZIndex = z + 1 }, f)
	corner(P.dot, 4)
	P.badge = new("Frame", { Name = "BarBadge", BorderSizePixel = 0, Size = UDim2.fromOffset(Bar.BADGE, Bar.BADGE), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Bar.GREEN, ZIndex = z + 1, Visible = false }, f)
	corner(P.badge, Bar.BADGE // 2)
	if ctx.UI and ctx.UI.icon then
		local okB, ic = pcall(ctx.UI.icon, "play", 11, Bar.BLACK, P.badge, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 1, 0.5, 0) })
		if okB then P.badgeIcon = ic end
	end
	P.halo = new("Frame", { Name = "BarHalo", BorderSizePixel = 0, Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.78, ZIndex = z, Visible = false }, f)
	corner(P.halo, 8)
	P.title = label(f, "BarTitle", 12, ctx.FONT_B, Bar.WHITE)
	P.sub = label(f, "BarSub", 12, ctx.FONT_B, Bar.GRAY)
	P.sub.RichText = true
	P.bars = {}
	for i = 1, Bar.BARS do
		local b = new("Frame", { Name = "BarBeat" .. i, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(3, 3), ZIndex = z + 1, Visible = false }, f)
		corner(b, 2)
		P.bars[i] = b
	end
	P.stop = new("TextButton", { Name = "BarStop", Text = "", AutoButtonColor = true, BorderSizePixel = 0, Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(1, 0.5), ZIndex = z + 2, Visible = false, BackgroundColor3 = Bar.KEY }, f)
	corner(P.stop, 12)
	P.square = new("Frame", { Name = "Square", BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Bar.RED, ZIndex = z + 3 }, P.stop)
	corner(P.square, 2)
	P.art = new("ImageLabel", { Name = "BarArt", BorderSizePixel = 0, Size = UDim2.fromOffset(Bar.ART, Bar.ART), AnchorPoint = Vector2.new(0, 0.5), ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = Bar.KEY, Image = "", ZIndex = z + 1, Visible = false }, f)
	corner(P.art, 7)
	if ctx.UI and ctx.UI.icon then
		local okI, ic = pcall(ctx.UI.icon, "music", 12, Bar.GRAY, P.art, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		if okI then P.artNote = ic end
	end
	local logo = ctx.Pill.logo
	if logo then
		logo.Visible = false
	end
	P.stop.Activated:Connect(function()
		local s = bar.shown
		if s and ctx.onStop then pcall(ctx.onStop, s) end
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

local function barsWidth()
	return Bar.BARS * 3 + (Bar.BARS - 1) * 2
end

local function layoutBars(x, color)
	local P = bar.parts
	for i, b in ipairs(P.bars) do
		b.Visible = true
		b.BackgroundColor3 = color or accent()
		b.Position = UDim2.new(0, x + (i - 1) * 5, 0.5, 0)
	end
	return x + barsWidth()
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
	P.dot.Position = UDim2.new(0, 12, 0.5, 0)
	if clock == "" then return 32, h end
	local cw = width(clock, 12, ctx.FONT_B) + 2
	P.title.Visible = true
	P.title.Text = clock
	P.title.TextColor3 = Bar.WHITE
	place(P.title, 27, cw, h)
	return 27 + cw + 13, h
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
	x += Bar.ART + 9
	local title = tostring(info.song or "")
	local room = Bar.MAX_W - x - barsWidth() - 26
	local tw = math.min(room, width(title, 12, ctx.FONT_B) + 2)
	P.title.Visible = true
	P.title.Text = title
	P.title.TextColor3 = info.playing and Bar.WHITE or Bar.GRAY
	place(P.title, x, tw, h)
	x += tw + 12
	x = layoutBars(x, info.playing and accent() or Bar.GRAY)
	return x + 14, h
end

local function script(info)
	local P = bar.parts
	local h = Bar.TALL_H
	local rec = info.scripts[1]
	bar.shown = rec
	local x = 6
	if P.badgeIcon then
		P.badge.Visible = true
		P.badge.Position = UDim2.new(0, x, 0.5, 0)
		x += Bar.BADGE + 8
	else
		x = orb(13, Bar.GREEN)
	end
	local name = tostring(rec.name or "Script")
	if #info.scripts > 1 then name = name .. " +" .. (#info.scripts - 1) end
	local nw = math.min(120, width(name, 12, ctx.FONT_B) + 2)
	P.title.Visible = true
	P.title.Text = name
	P.title.TextColor3 = Bar.WHITE
	place(P.title, x, nw, h)
	x += nw + 10
	local time = Bar.elapsed((info.now or os.clock()) - (tonumber(rec.since) or info.now or os.clock()))
	local plain = time
	local rich = time
	if info.reanim and info.reanim ~= "" then
		plain = info.reanim .. "  ·  " .. time
		rich = '<font color="' .. hex(Bar.GRAY) .. '">' .. info.reanim .. "  ·</font>  " .. time
	end
	local sw = width(plain, 12, ctx.FONT_B) + 2
	P.sub.Visible = true
	P.sub.Text = rich
	P.sub.TextColor3 = Bar.GREEN
	place(P.sub, x, sw, h)
	x += sw + 8
	P.stop.Visible = true
	x += 24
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
	P.title.TextColor3 = Bar.WHITE
	place(P.title, x, nw, h)
	x += nw + 10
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

function Bar.update(info)
	if not bar.alive then return end
	info = info or {}
	info.now = info.now or os.clock()
	bar.info = info
	local mode = Bar.mode(info, info.now, bar.since)
	if mode ~= bar.mode then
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
	w = math.min(Bar.MAX_W, math.max(h, math.floor(w + 0.5)))
	local c = bar.parts.corner
	if c then c.CornerRadius = UDim.new(0, math.floor(h / 2)) end
	tweenSize(w, h)
	return mode, w, h
end

function Bar.beat(dt, level)
	if not bar.alive then return end
	local P = bar.parts
	bar.beat = (bar.beat + (dt or 0)) % 1000
	local live = (bar.mode == "music" and bar.info and bar.info.playing) or (bar.mode == "aiko" and bar.info and bar.info.aiko and bar.info.aiko.state == "speaking")
	if P.halo and P.halo.Visible then
		local pulse = 0.5 + 0.5 * math.sin(bar.beat * 4)
		P.halo.Size = UDim2.fromOffset(12 + math.floor(pulse * 8 + 0.5), 12 + math.floor(pulse * 8 + 0.5))
		P.halo.BackgroundTransparency = 0.62 + pulse * 0.3
	end
	if not live then
		for _, b in ipairs(P.bars) do
			b.Size = UDim2.fromOffset(3, 3)
		end
		return
	end
	local lv = math.clamp(tonumber(level) or 0.5, 0.12, 1)
	for i, b in ipairs(P.bars) do
		local wave = 0.55 + 0.45 * math.sin(bar.beat * (5 + i * 1.7) + i * 1.3)
		local hgt = math.max(3, math.floor(Bar.BAR_MAX[i] * lv * wave + 0.5))
		b.Size = UDim2.fromOffset(3, hgt)
	end
end

function Bar.state()
	return { mode = bar.mode, size = bar.size, shown = bar.shown, parts = bar.parts }
end

function Bar.init(c)
	ctx = c
	Bar.palette()
	bar.alive = true
	bar.since = os.clock()
	bar.parts = {}
	bar.size = nil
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
