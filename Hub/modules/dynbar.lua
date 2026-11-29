local Bar = {}

Bar.REST_H = 30
Bar.TALL_H = 36
Bar.MAX_W = 300
Bar.SWAP = 6
Bar.TWEEN = 0.28
Bar.BARS = 4
Bar.BAR_MAX = { 9, 16, 6, 12 }
Bar.BUBBLE_GAP = 6
Bar.ART = 26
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

local function tweenSize(w, h)
	local f = ctx.Pill.frame
	local goal = UDim2.fromOffset(w, h)
	if bar.size and bar.size.X.Offset == w and bar.size.Y.Offset == h then return end
	bar.size = goal
	local TS = ctx.TweenService
	if TS and not (ctx.S and ctx.S.animations == false) then
		local ok = pcall(function()
			TS:Create(f, TweenInfo.new(Bar.TWEEN, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = goal }):Play()
		end)
		if ok then return end
	end
	f.Size = goal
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
	P.dot = new("Frame", { Name = "BarDot", BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0, 0.5), ZIndex = z + 1 }, f)
	corner(P.dot, 4)
	P.halo = new("Frame", { Name = "BarHalo", BorderSizePixel = 0, Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 0.82, ZIndex = z, Visible = false }, f)
	corner(P.halo, 8)
	P.title = label(f, "BarTitle", 12, ctx.FONT_B, ctx.T.text)
	P.sub = label(f, "BarSub", 12, ctx.FONT_M or ctx.FONT_B, ctx.T.sub)
	P.bars = {}
	for i = 1, Bar.BARS do
		local b = new("Frame", { Name = "BarBeat" .. i, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(3, 4), ZIndex = z + 1, Visible = false }, f)
		corner(b, 2)
		P.bars[i] = b
	end
	P.stop = new("TextButton", { Name = "BarStop", Text = "", AutoButtonColor = true, BorderSizePixel = 0, Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0.5), ZIndex = z + 2, Visible = false, BackgroundColor3 = ctx.T.card2 or ctx.T.card }, f)
	corner(P.stop, 13)
	P.square = new("Frame", { Name = "Square", BorderSizePixel = 0, Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = ctx.T.red or Color3.fromRGB(255, 102, 118), ZIndex = z + 3 }, P.stop)
	corner(P.square, 2)
	P.art = new("ImageLabel", { Name = "BarArt", BorderSizePixel = 0, Size = UDim2.fromOffset(Bar.ART, Bar.ART), AnchorPoint = Vector2.new(0, 0.5), ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = ctx.T.card2 or ctx.T.card, Image = "", ZIndex = z + 1, Visible = false }, f)
	corner(P.art, Bar.ART // 2)
	if ctx.UI and ctx.UI.icon then
		local okI, ic = pcall(ctx.UI.icon, "music", 13, ctx.T.sub, P.art, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		if okI then P.artNote = ic end
	end
	local logo = ctx.Pill.logo
	if logo and f.Parent then
		P.bubble = new("Frame", { Name = "BarLogo", BorderSizePixel = 0, BackgroundColor3 = f.BackgroundColor3, BackgroundTransparency = f.BackgroundTransparency, Size = UDim2.fromOffset(Bar.REST_H, Bar.REST_H), ZIndex = f.ZIndex, Visible = false }, f.Parent)
		corner(P.bubble, Bar.TALL_H)
		new("UIStroke", { Color = ctx.T.stroke or Color3.fromRGB(60, 60, 70), Thickness = 1, Transparency = 0.45 }, P.bubble)
		logo.Parent = P.bubble
		logo.AnchorPoint = Vector2.new(0.5, 0.5)
		logo.Position = UDim2.fromScale(0.5, 0.5)
		logo.Size = UDim2.new(1, -8, 1, -8)
		logo.Visible = true
		logo.ZIndex = f.ZIndex + 1
		local lc = logo:FindFirstChildOfClass("UICorner")
		if lc then lc.CornerRadius = UDim.new(1, 0) end
		P.bubbleHit = new("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex + 2 }, P.bubble)
		P.bubbleHit.Activated:Connect(function()
			if ctx.onLogo then pcall(ctx.onLogo) end
		end)
	end
	P.stop.Activated:Connect(function()
		local s = bar.shown
		if s and ctx.onStop then pcall(ctx.onStop, s) end
	end)
end

local function hideAll()
	local P = bar.parts
	P.dot.Visible, P.halo.Visible, P.stop.Visible = false, false, false
	P.title.Visible, P.sub.Visible = false, false
	for _, b in ipairs(P.bars) do
		b.Visible = false
	end
	P.art.Visible = false
end

function Bar.placeBubble()
	local b = bar.parts.bubble
	if not b then return end
	local f = ctx.Pill.frame
	local show = f.Visible and not (ctx.Island and ctx.Island.open)
	b.Visible = show
	if not show then return end
	pcall(function()
		local parent = b.Parent
		local pa = parent and parent.AbsolutePosition or Vector2.new(0, 0)
		local ap, as = f.AbsolutePosition, f.AbsoluteSize
		local size = math.max(Bar.REST_H, as.Y)
		b.Size = UDim2.fromOffset(size, size)
		b.Position = UDim2.fromOffset(ap.X - pa.X - size - Bar.BUBBLE_GAP, ap.Y - pa.Y)
		b.BackgroundColor3 = f.BackgroundColor3
	end)
end

local function place(o, x, w, h)
	o.Position = UDim2.new(0, x, 0.5, 0)
	o.AnchorPoint = Vector2.new(0, 0.5)
	o.Size = UDim2.fromOffset(w, h or Bar.TALL_H)
end

local function layoutBars(x, h)
	local P = bar.parts
	for i, b in ipairs(P.bars) do
		b.Visible = true
		b.BackgroundColor3 = accent()
		b.Position = UDim2.new(0, x + (i - 1) * 6, 0.5, math.floor(h / 2) - 2)
	end
	return x + Bar.BARS * 6 - 3
end

local function rest(info)
	local P = bar.parts
	local h = Bar.REST_H
	local x = 10
	P.dot.Visible = true
	P.dot.BackgroundColor3 = accent()
	P.dot.Position = UDim2.new(0, x, 0.5, 0)
	x += 16
	local name = "Atsuko Hub"
	local tw = width(name, 12, ctx.FONT_B)
	P.title.Visible = true
	P.title.Text = name
	place(P.title, x, tw + 2, h)
	x += tw + 8
	local clock = info.clock or ""
	if clock ~= "" then
		local cw = width(clock, 12, ctx.FONT_M or ctx.FONT_B)
		P.sub.Visible = true
		P.sub.Text = clock
		P.sub.TextColor3 = ctx.T.sub
		place(P.sub, x, cw + 2, h)
		x += cw
	end
	return x + 14, h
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
	x += Bar.ART + 10
	local title = tostring(info.song or "")
	local room = Bar.MAX_W - x - 12 - (Bar.BARS * 6) - 10
	local tw = math.min(room, width(title, 12, ctx.FONT_B) + 2)
	P.title.Visible = true
	P.title.Text = title
	P.title.TextColor3 = info.playing and ctx.T.text or ctx.T.sub
	place(P.title, x, tw, h)
	x += tw + 10
	x = layoutBars(x, h)
	return x + 12, h
end

local function script(info)
	local P = bar.parts
	local h = Bar.TALL_H
	local rec = info.scripts[1]
	bar.shown = rec
	local green = ctx.T.green or Color3.fromRGB(88, 214, 141)
	local x = 12
	P.dot.Visible, P.halo.Visible = true, true
	P.dot.BackgroundColor3, P.halo.BackgroundColor3 = green, green
	P.dot.Position = UDim2.new(0, x, 0.5, 0)
	P.halo.Position = UDim2.new(0, x + 4, 0.5, 0)
	x += 18
	local name = tostring(rec.name or "Script")
	if #info.scripts > 1 then name = name .. " +" .. (#info.scripts - 1) end
	local nw = math.min(130, width(name, 12, ctx.FONT_B) + 2)
	P.title.Visible = true
	P.title.Text = name
	P.title.TextColor3 = ctx.T.text
	place(P.title, x, nw, h)
	x += nw + 8
	local sub = Bar.elapsed((info.now or os.clock()) - (tonumber(rec.since) or info.now or os.clock()))
	if info.reanim and info.reanim ~= "" then sub = info.reanim .. "  " .. sub end
	local sw = width(sub, 12, ctx.FONT_M or ctx.FONT_B) + 2
	P.sub.Visible = true
	P.sub.Text = sub
	P.sub.TextColor3 = ctx.T.sub
	place(P.sub, x, sw, h)
	x += sw + 10
	P.stop.Visible = true
	x += 26
	P.stop.Position = UDim2.new(0, x, 0.5, 0)
	return x + 6, h
end

local function aiko(info)
	local P = bar.parts
	local h = Bar.TALL_H
	local x = 12
	P.dot.Visible, P.halo.Visible = true, true
	P.dot.BackgroundColor3, P.halo.BackgroundColor3 = accent(), accent()
	P.dot.Position = UDim2.new(0, x, 0.5, 0)
	P.halo.Position = UDim2.new(0, x + 4, 0.5, 0)
	x += 18
	local name = ctx.aikoName or "Aiko"
	local nw = width(name, 12, ctx.FONT_B) + 2
	P.title.Visible = true
	P.title.Text = name
	P.title.TextColor3 = ctx.T.text
	place(P.title, x, nw, h)
	x += nw + 8
	local word = Bar.AIKO_WORDS[info.aiko.state]
	local sw = width(word, 12, ctx.FONT_M or ctx.FONT_B) + 2
	P.sub.Visible = true
	P.sub.Text = word
	P.sub.TextColor3 = ctx.T.sub
	place(P.sub, x, sw, h)
	x += sw + 10
	x = layoutBars(x, h)
	return x + 12, h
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
	Bar.placeBubble()
	return mode, w, h
end

function Bar.beat(dt, level)
	if not bar.alive then return end
	local P = bar.parts
	if not (bar.mode == "music" or (bar.mode == "aiko" and bar.info and bar.info.aiko and bar.info.aiko.state == "speaking")) then
		for i, b in ipairs(P.bars) do
			b.Size = UDim2.fromOffset(3, 4)
		end
		return
	end
	bar.beat = (bar.beat + (dt or 0)) % 1000
	local lv = math.clamp(tonumber(level) or 0.5, 0.12, 1)
	for i, b in ipairs(P.bars) do
		local wave = 0.55 + 0.45 * math.sin(bar.beat * (5 + i * 1.7) + i * 1.3)
		local hgt = math.max(4, math.floor(Bar.BAR_MAX[i] * lv * wave + 0.5))
		b.Size = UDim2.fromOffset(3, hgt)
	end
end

function Bar.state()
	return { mode = bar.mode, size = bar.size, shown = bar.shown, parts = bar.parts }
end

function Bar.init(c)
	ctx = c
	bar.alive = true
	bar.since = os.clock()
	bar.parts = {}
	build()
	if ctx.RunService and ctx.RunService.Heartbeat then
		bar.conn = ctx.RunService.Heartbeat:Connect(function(dt)
			if not bar.alive then return end
			local level = ctx.level and ctx.level(bar.mode) or nil
			pcall(Bar.beat, dt, level)
			Bar.placeBubble()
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
		if key ~= "corner" and typeof(o) == "Instance" then pcall(function() o:Destroy() end) end
	end
	for _, b in ipairs(bar.parts.bars or {}) do
		pcall(function() b:Destroy() end)
	end
	bar.parts = {}
end

return Bar
