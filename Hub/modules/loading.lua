local Mod = {}

Mod.DIR = "Hub/halos/"
Mod.HALOS = { "pink.png", "cyan.png" }
Mod.W = 272
Mod.H = 78
Mod.SMALL_W = 150
Mod.SMALL_H = 26
Mod.ROUND = 26
Mod.HALO = 38
Mod.HALO_X = 26
Mod.HALO_Y = -2
Mod.GUESS = 30
Mod.QUIET = 25
Mod.HOLD = 0.75
Mod.DEMO = 2.4
Mod.MOVE = 0.55
Mod.ORDER = 1001
Mod.UNIT = 10
Mod.SPOT_FILE = "intro.json"
Mod.TITLE = "Loading.. Please wait!"
Mod.DONE = "Loaded!"

local ctx
local st = { alive = false }
local ids = {}

local function tween(o, t, goal, style, dir)
	if not o then
		return nil
	end
	return ctx.UI.tween(o, t, goal, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
end

local function after(tw, f)
	if ctx.UI.done then
		ctx.UI.done(tw, f)
	else
		f()
	end
end

local function isImage(data)
	return type(data) == "string" and #data > 16 and string.sub(data, 1, 8) == "\137PNG\r\n\26\n"
end

local function localDir()
	local Core = ctx.Core
	return (Core and Core.LOCAL_DIR) or "Atsuko Hub"
end

local function countFile()
	return localDir() .. "/cache/loading.txt"
end

local function accent()
	if ctx.accentColor then
		local ok, c = pcall(ctx.accentColor)
		if ok and typeof and typeof(c) == "Color3" then
			return c
		end
	end
	return Color3.new(1, 1, 1)
end

function Mod.label(url)
	local path = string.match(tostring(url or ""), "^[^?#]*") or ""
	local name = string.match(path, "([^/]+)/*$") or ""
	name = string.gsub(name, "%%(%x%x)", function(h)
		return string.char(tonumber(h, 16))
	end)
	name = string.gsub(name, "%.lua$", "")
	if name == "" then
		return "files"
	end
	return name
end

function Mod.scaleFor(sz)
	local S = ctx.S or {}
	local fit = math.min(sz.Y / 330, sz.X / 340)
	local auto = math.clamp(math.min((sz.Y - 10) / 410, (sz.X - 10) / 380), 0.6, 1.25)
	return math.max(0.45, math.min(auto * (tonumber(S.uiScale) or 1), fit))
end

local function screen()
	local ok, sz = pcall(function()
		return st.gui.AbsoluteSize
	end)
	if ok and sz and sz.X and sz.X >= 50 and sz.Y >= 50 then
		return sz
	end
	local ok2, cam = pcall(function()
		return workspace.CurrentCamera.ViewportSize
	end)
	if ok2 and cam and cam.X >= 50 and cam.Y >= 50 then
		return cam
	end
	return Vector2.new(1280, 720)
end

local function fit()
	local sz = screen()
	local s = Mod.scaleFor(sz)
	st.scale = s
	st.screen = sz
	st.uiScale.Scale = s
	st.root.Size = UDim2.fromScale(1 / s, 1 / s)
end

local function place(gui)
	local X = ctx.X or {}
	if X.gethui then
		local ok, h = pcall(X.gethui)
		if ok and h then
			local placed = pcall(function()
				gui.Parent = h
			end)
			if placed and gui.Parent ~= nil then
				return
			end
		end
	end
	if X.protectgui then
		pcall(X.protectgui, gui)
	end
	local placed = pcall(function()
		gui.Parent = game:GetService("CoreGui")
	end)
	if placed and gui.Parent ~= nil then
		return
	end
	pcall(function()
		gui.Parent = ctx.LP:WaitForChild("PlayerGui")
	end)
end

function Mod.pickHalo()
	local ok, i = pcall(function()
		return Random.new():NextInteger(1, #Mod.HALOS)
	end)
	if not ok or type(i) ~= "number" then
		i = math.random(1, #Mod.HALOS)
	end
	return Mod.HALOS[i]
end

function Mod.progress()
	local total = math.max(st.total, st.n + 2)
	return math.min(0.92, st.n / total)
end

function Mod.saw(url)
	if not st.alive or st.done then
		return
	end
	st.n = st.n + 1
	st.idle = 0
	st.item = Mod.label(url)
	local origin = ctx.Origin
	local verb = (origin and origin.root) and "Opening " or "Downloading "
	st.sub.Text = verb .. st.item
end

local function wrapNet()
	local Net = ctx.Net
	if type(Net) ~= "table" or type(Net.get) ~= "function" then
		return
	end
	local orig = Net.get
	st.netOrig = orig
	st.netWrap = function(url, ...)
		Mod.saw(url)
		return orig(url, ...)
	end
	Net.get = st.netWrap
end

local function unwrapNet()
	local Net = ctx.Net
	if type(Net) == "table" and st.netOrig and Net.get == st.netWrap then
		Net.get = st.netOrig
	end
	st.netOrig = nil
end

local function haloAsset(file)
	local FS, X, Core = ctx.FS, ctx.X, ctx.Core
	if not (ctx.HAS_FS and FS and X and X.getcustomasset) then
		return nil
	end
	local path
	local origin = ctx.Origin
	if origin and origin.root then
		path = origin.root .. "/" .. Mod.DIR .. file
		if not isImage(FS.read(path)) then
			return nil
		end
	else
		path = localDir() .. "/cache/halo_" .. file
		if not isImage(FS.read(path)) then
			local ok, data = pcall(Core.fileSource, Mod.DIR .. file)
			if not ok or not isImage(data) then
				return nil
			end
			FS.write(path, data)
		end
	end
	local ok, id = pcall(X.getcustomasset, path)
	if ok and type(id) == "string" and id ~= "" then
		return id
	end
	return nil
end

function Mod.haloImage(file)
	if ids[file] then
		return ids[file]
	end
	local id = haloAsset(file)
	ids[file] = id
	return id
end

function Mod.keyOf(file)
	return (string.gsub(tostring(file), "%.png$", ""))
end

function Mod.spotFile()
	return localDir() .. "/" .. Mod.SPOT_FILE
end

function Mod.defaultSpot()
	return { v = { 0, 0, 0, 0, 0, 0 }, size = Mod.HALO }
end

function Mod.cleanSpot(raw)
	local out = Mod.defaultSpot()
	if type(raw) ~= "table" then
		return out
	end
	if type(raw.v) == "table" then
		for k = 1, 6 do
			local n = tonumber(raw.v[k])
			if n and n == n and math.abs(n) < 1e4 then
				out.v[k] = n
			end
		end
	end
	local size = tonumber(raw.size)
	if size and size >= 8 and size <= 200 then
		out.size = size
	end
	return out
end

function Mod.readSpots()
	local data
	if ctx.HAS_FS and ctx.FS and ctx.jsonDecode then
		local ok, text = pcall(ctx.FS.read, Mod.spotFile())
		if ok and type(text) == "string" then
			local ok2, d = pcall(ctx.jsonDecode, text)
			data = ok2 and d or nil
		end
	end
	local out = {}
	for _, file in ipairs(Mod.HALOS) do
		local key = Mod.keyOf(file)
		out[key] = Mod.cleanSpot(type(data) == "table" and data[key] or nil)
	end
	return out
end

function Mod.writeSpots(spots)
	if not (ctx.HAS_FS and ctx.FS and ctx.jsonEncode) then
		return false, "Your executor can't save files"
	end
	local ok, text = pcall(ctx.jsonEncode, spots)
	if not ok or type(text) ~= "string" then
		return false, "Couldn't save it"
	end
	local ok2, err = pcall(ctx.FS.write, Mod.spotFile(), text)
	if not ok2 then
		return false, tostring(err)
	end
	return true
end

function Mod.shape(v)
	local x, y, z = math.rad(v[4]), math.rad(v[5]), math.rad(v[6])
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	local ux, uy = cy * cz, cx * sz + sx * sy * cz
	local wx, wy = -cy * sz, cx * cz - sx * sy * sz
	local rx, ry = ux, -uy
	local dx, dy = -wx, wy
	local w = math.sqrt(rx * rx + ry * ry)
	local h = w > 1e-4 and math.abs(rx * dy - ry * dx) / w or math.sqrt(dx * dx + dy * dy)
	local turn = w > 1e-4 and math.deg(math.atan2(ry, rx)) or 0
	local depth = math.clamp(1 + v[3] * 0.1, 0.1, 5)
	return w * depth, h * depth, math.floor(turn * 100 + 0.5) / 100
end

function Mod.placeHalo(halo, spot, t)
	spot = spot or Mod.defaultSpot()
	local v = spot.v
	local w, h, turn = Mod.shape(v)
	halo.Size = UDim2.fromOffset(spot.size * w, spot.size * h)
	halo.Position = UDim2.fromOffset(Mod.HALO_X + v[1] * Mod.UNIT, Mod.HALO_Y - v[2] * Mod.UNIT + math.sin((t or 0) * 2.4) * 2)
	halo.Rotation = turn
	halo.ZIndex = v[3] < 0 and 0 or 3
end

function Mod.showHalo()
	if not st.alive or st.done or not st.halo then
		return
	end
	local id = Mod.haloImage(st.haloFile)
	if not id or not st.alive or st.done then
		return
	end
	st.halo.Image = id
	st.halo.Visible = true
	st.haloPop.Scale = 0.4
	tween(st.halo, 0.35, { ImageTransparency = 0 })
	tween(st.haloPop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

function Mod.step(dt)
	if not st.alive then
		return
	end
	dt = tonumber(dt) or 0
	st.t = st.t + dt
	if st.gradient then
		st.gradient.Rotation = (st.gradient.Rotation + dt * 360) % 360
	end
	if st.halo then
		Mod.placeHalo(st.halo, st.spot, st.t)
	end
	if st.done then
		return
	end
	local want = Mod.progress()
	st.shown = st.shown + (want - st.shown) * math.min(1, dt * 5)
	st.fill.Size = UDim2.fromScale(st.shown, 1)
	st.pct.Text = math.floor(st.shown * 100 + 0.5) .. "%"
	st.idle = st.idle + dt
	if st.idle > Mod.QUIET then
		Mod.finish()
	end
end

function Mod.draw(parent)
	local UI = ctx.UI
	local FONT = ctx.FONT_B or Enum.Font.GothamBold
	local p = {}
	local isl = UI.new("Frame", {
		Name = "Island",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Mod.SMALL_W, Mod.SMALL_H),
	}, parent)
	p.island = isl
	p.pop = UI.new("UIScale", { Name = "Pop", Scale = 0.5 }, isl)
	local card = UI.new("Frame", {
		Name = "Card",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
	}, isl)
	p.card = card
	p.corner = UI.new("UICorner", { CornerRadius = UDim.new(0, Mod.SMALL_H / 2) }, card)
	local body = UI.new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromOffset(Mod.W, Mod.H) }, card)
	p.body = body
	local ring = UI.new("Frame", { Name = "Ring", BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 15), Size = UDim2.fromOffset(28, 28) }, body)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	p.track = UI.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Transparency = 1 }, ring)
	local arcHolder = UI.new("Frame", { Name = "Arc", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, ring)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, arcHolder)
	p.arc = UI.new("UIStroke", { Color = accent(), Thickness = 3, Transparency = 1 }, arcHolder)
	pcall(function()
		p.gradient = UI.new("UIGradient", {
			Rotation = 0,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.45, 0),
				NumberSequenceKeypoint.new(0.55, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, p.arc)
	end)
	p.ring = ring
	if UI.icon then
		p.check = UI.icon("check", 14, Color3.new(1, 1, 1), ring, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1 })
		pcall(function()
			p.checkPop = UI.new("UIScale", { Scale = 0.3 }, p.check)
		end)
	end
	p.title = UI.new("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = Mod.TITLE,
		TextSize = 14,
		TextColor3 = Color3.new(1, 1, 1),
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(58, 13),
		Size = UDim2.fromOffset(Mod.W - 58 - 18, 18),
	}, body)
	p.sub = UI.new("TextLabel", {
		Name = "Sub",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "Starting",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(160, 160, 168),
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(58, 32),
		Size = UDim2.fromOffset(Mod.W - 58 - 18 - 44, 14),
	}, body)
	p.pct = UI.new("TextLabel", {
		Name = "Percent",
		BackgroundTransparency = 1,
		Font = FONT,
		Text = "0%",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(160, 160, 168),
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(Mod.W - 18, 32),
		Size = UDim2.fromOffset(44, 14),
	}, body)
	local bar = UI.new("Frame", {
		Name = "Bar",
		BackgroundColor3 = Color3.fromRGB(44, 44, 48),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(18, 57),
		Size = UDim2.fromOffset(Mod.W - 36, 5),
	}, body)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
	p.bar = bar
	p.fill = UI.new("Frame", { Name = "Fill", BackgroundColor3 = accent(), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, bar)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, p.fill)
	p.halo = UI.new("ImageLabel", {
		Name = "Halo",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(Mod.HALO_X, Mod.HALO_Y),
		Size = UDim2.fromOffset(Mod.HALO, Mod.HALO),
		ImageTransparency = 1,
		Visible = false,
		ZIndex = 3,
	}, isl)
	p.haloPop = UI.new("UIScale", { Scale = 0.4 }, p.halo)
	return p
end

local function build()
	local UI = ctx.UI
	local gui = UI.new("ScreenGui", {
		Name = "AtsukoLoading",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = Mod.ORDER,
		IgnoreGuiInset = true,
	})
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	st.gui = gui
	st.root = UI.new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	st.uiScale = UI.new("UIScale", {}, st.root)
	for k, v in pairs(Mod.draw(st.root)) do
		st[k] = v
	end
end

function Mod.still(p, pct, item)
	p.pop.Scale = 1
	p.island.Size = UDim2.fromOffset(Mod.W, Mod.H)
	p.card.BackgroundTransparency = 0
	p.corner.CornerRadius = UDim.new(0, Mod.ROUND)
	for _, o in ipairs({ p.title, p.sub, p.pct }) do
		o.TextTransparency = 0
	end
	p.bar.BackgroundTransparency = 0
	p.fill.BackgroundTransparency = 0
	p.fill.Size = UDim2.fromScale(pct, 1)
	p.pct.Text = math.floor(pct * 100 + 0.5) .. "%"
	p.sub.Text = "Downloading " .. tostring(item)
	p.track.Transparency = 0.85
	p.arc.Transparency = 0
	p.halo.Visible = true
	p.halo.ImageTransparency = 0
	p.haloPop.Scale = 1
	return p
end

local function content(t, on)
	local v = on and 0 or 1
	tween(st.title, t, { TextTransparency = v })
	tween(st.sub, t, { TextTransparency = v })
	tween(st.pct, t, { TextTransparency = v })
	tween(st.bar, t, { BackgroundTransparency = v })
	tween(st.fill, t, { BackgroundTransparency = v })
	tween(st.track, t, { Transparency = on and 0.85 or 1 })
	tween(st.arc, t, { Transparency = v })
end

local function open()
	tween(st.card, 0.25, { BackgroundTransparency = 0 })
	local tw = tween(st.pop, 0.4, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	after(tw, function()
		if not st.alive or st.done then
			return
		end
		tween(st.island, 0.5, { Size = UDim2.fromOffset(Mod.W, Mod.H) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tween(st.corner, 0.5, { CornerRadius = UDim.new(0, Mod.ROUND) })
		task.delay(0.15, function()
			if st.alive then
				content(0.3, true)
			end
		end)
		task.spawn(Mod.showHalo)
	end)
end

function Mod.target()
	local L, Pill = ctx.L, ctx.Pill
	local s = st.scale
	local hs = (L and tonumber(L.scale)) or s
	local pf = Pill and Pill.frame
	if not (pf and L and L.W and L.H) then
		local w, h = Mod.SMALL_W, Mod.SMALL_H
		return st.screen.X / s / 2, (6 + h / 2) * hs / s, w * hs / s, h * hs / s, false
	end
	local pos, ap, sz = pf.Position, pf.AnchorPoint, pf.Size
	local w = sz.X.Offset + sz.X.Scale * L.W
	local h = sz.Y.Offset + sz.Y.Scale * L.H
	local x = pos.X.Scale * L.W + pos.X.Offset - ap.X * w
	local y = pos.Y.Scale * L.H + pos.Y.Offset - ap.Y * h
	local k = hs / s
	return (x + w / 2) * k, (y + h / 2) * k, w * k, h * k, pf.Visible ~= false, pf
end

local function handOff(cb)
	local HUB = ctx.HUB
	if HUB and HUB.gui and st.hid then
		pcall(function()
			HUB.gui.Enabled = true
		end)
		st.hid = false
	end
	local tw = tween(st.card, 0.22, { BackgroundTransparency = 1 })
	after(tw, function()
		Mod.destroy()
		if cb then
			task.spawn(cb)
		end
	end)
end

local function morph(cb)
	if not st.alive then
		return
	end
	fit()
	local cx, cy, w, h, shown, pf = Mod.target()
	content(0.15, false)
	if st.check then
		tween(st.check, 0.15, { ImageTransparency = 1 })
	end
	if st.halo then
		tween(st.halo, 0.25, { ImageTransparency = 1 })
		tween(st.haloPop, 0.3, { Scale = 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	local goal = { BackgroundTransparency = 0 }
	if pf and shown then
		goal.BackgroundColor3 = pf.BackgroundColor3
		goal.BackgroundTransparency = pf.BackgroundTransparency
	end
	tween(st.card, Mod.MOVE, goal)
	tween(st.corner, Mod.MOVE, { CornerRadius = UDim.new(0, h / 2) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	local tw = tween(st.island, Mod.MOVE, { Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	st.moving = true
	after(tw, function()
		st.moving = false
		handOff(cb)
	end)
end

function Mod.finish(cb)
	if not st.alive or st.done then
		if cb then
			task.spawn(cb)
		end
		return
	end
	st.done = true
	unwrapNet()
	if not st.demo and ctx.HAS_FS and ctx.FS and st.n >= 5 then
		pcall(ctx.FS.write, countFile(), tostring(st.n))
	end
	st.shown = 1
	tween(st.pop, 0.3, { Scale = 1 })
	tween(st.card, 0.2, { BackgroundTransparency = 0 })
	tween(st.island, 0.35, { Size = UDim2.fromOffset(Mod.W, Mod.H) })
	tween(st.corner, 0.35, { CornerRadius = UDim.new(0, Mod.ROUND) })
	tween(st.fill, 0.35, { Size = UDim2.fromScale(1, 1) })
	st.pct.Text = "100%"
	st.title.Text = Mod.DONE
	st.sub.Text = st.n == 1 and "1 file ready" or (st.n .. " files ready")
	content(0.2, true)
	tween(st.arc, 0.25, { Transparency = 1 })
	tween(st.track, 0.25, { Transparency = 0, Color = accent() })
	if st.check then
		tween(st.check, 0.25, { ImageTransparency = 0 })
		if st.checkPop then
			tween(st.checkPop, 0.4, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end
	task.delay(Mod.HOLD, function()
		morph(cb)
	end)
end

function Mod.parts()
	return { gui = st.gui, root = st.root, island = st.island, card = st.card, corner = st.corner, title = st.title, sub = st.sub, pct = st.pct, fill = st.fill, halo = st.halo, ring = st.ring, check = st.check }
end

function Mod.state()
	return { alive = st.alive, done = st.done == true, n = st.n, total = st.total, shown = st.shown, item = st.item, halo = st.haloFile, spot = st.spot, demo = st.demo == true, scale = st.scale, hid = st.hid == true, moving = st.moving == true }
end

local function start(c, demo)
	if st.alive then
		Mod.destroy()
	end
	ctx = c
	local saved
	if c.HAS_FS and c.FS then
		local ok, text = pcall(c.FS.read, countFile())
		saved = ok and tonumber(text) or nil
	end
	st = {
		alive = true,
		conns = {},
		n = 0,
		total = (saved and saved >= 5) and saved or Mod.GUESS,
		shown = 0,
		idle = 0,
		t = 0,
		haloFile = Mod.pickHalo(),
		demo = demo == true,
	}
	st.spot = Mod.readSpots()[Mod.keyOf(st.haloFile)]
	build()
	fit()
	local HUB = c.HUB
	if not demo and HUB and HUB.gui then
		local ok = pcall(function()
			HUB.gui.Enabled = false
		end)
		st.hid = ok
	end
	if not demo then
		wrapNet()
	end
	place(st.gui)
	local RS = c.RunService
	if not RS then
		pcall(function()
			RS = game:GetService("RunService")
		end)
	end
	if RS and RS.Heartbeat then
		st.conns[#st.conns + 1] = RS.Heartbeat:Connect(Mod.step)
	end
	open()
end

function Mod.init(c)
	start(c, false)
	return Mod
end

function Mod.demo(cb, names, file, spot)
	if not ctx or st.alive then
		return false
	end
	names = type(names) == "table" and names or {}
	start(ctx, true)
	if file and table.find(Mod.HALOS, file) then
		st.haloFile = file
		st.spot = Mod.readSpots()[Mod.keyOf(file)]
	end
	if type(spot) == "table" then
		st.spot = Mod.cleanSpot(spot)
	end
	st.total = math.max(#names, 1)
	local gap = Mod.DEMO / math.max(#names, 1)
	task.spawn(function()
		task.wait(0.9)
		for _, name in ipairs(names) do
			if not st.alive or st.done then
				return
			end
			Mod.saw(name)
			task.wait(gap)
		end
		task.wait(0.3)
		Mod.finish(cb)
	end)
	return true
end

function Mod.destroy()
	if not st.alive then
		return
	end
	st.alive = false
	unwrapNet()
	local HUB = ctx and ctx.HUB
	if st.hid and HUB and HUB.gui then
		pcall(function()
			HUB.gui.Enabled = true
		end)
		st.hid = false
	end
	for _, conn in ipairs(st.conns or {}) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	st.conns = {}
	if st.gui then
		pcall(function()
			st.gui:Destroy()
		end)
	end
end

return Mod
