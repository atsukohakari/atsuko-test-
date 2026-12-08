local Mod = {}

Mod.HALOS = { "halo" }
Mod.DIR = "Hub/halos/"
Mod.PIC = "halo.png"
Mod.SHEET = { file = "halo_spin.png", cols = 8, frames = 64, cell = 80 }
Mod.CROP = 0.6
Mod.TINT = { halo = Color3.fromRGB(189, 255, 230) }
Mod.SHAPE = {
	{ 1.584, 1.312, -0.087, 6.833, 6.822, 0.862 },
	{ -2.243, -0.18, 0.391, 5.514, 5.729, 0.586 },
	{ 1.379, -2.684, -0.391, 3.997, 4.078, 0.497 },
	{ -3.468, 3.671, 0.171, 2.112, 1.278, 0.497 },
	{ 0.747, 3.741, 0.178, 1.717, 0.546, 0 },
}
Mod.THICK = 0.177
Mod.SPAN = 10
Mod.FILL = 0.84
Mod.ROOM = 2
Mod.FOV = 20
Mod.SPIN = { size = 22, tilt = -65, speed = 120 }
Mod.DEFAULT = { -2.25, -1.25, 1.25, 45, 30, 0 }
Mod.SAMPLES = { { -0.25, -0.25 }, { 0.25, 0.25 }, { 0.25, -0.25 }, { -0.25, 0.25 } }
Mod.LAYER = 0.4
Mod.BOB = 2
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
Mod.MOVE = 0.55
Mod.ORDER = 1001
Mod.UNIT = 10
Mod.TITLE = "Loading.. Please wait!"
Mod.DONE = "Loaded!"

local ctx
local st = { alive = false }
local rigs = setmetatable({}, { __mode = "k" })
local ids = {}
local mus = { alive = false }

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

local function isImage(data)
	return type(data) == "string" and #data > 16 and string.sub(data, 1, 8) == "\137PNG\r\n\26\n"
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
	if ids[file] == nil then
		ids[file] = haloAsset(file) or false
	end
	return ids[file] or nil
end

function Mod.defaultSpot()
	local d = Mod.DEFAULT
	return { v = { d[1], d[2], d[3], d[4], d[5], d[6] }, size = Mod.HALO }
end

function Mod.bars(s)
	local x, y, z, w, h, b = s[1], s[2], s[3], s[4], s[5], s[6]
	if b <= 0 then
		return { { x, y, z, w, h } }
	end
	return {
		{ x, y + (h - b) / 2, z, w, b },
		{ x, y - (h - b) / 2, z, w, b },
		{ x - (w - b) / 2, y, z, b, h - 2 * b },
		{ x + (w - b) / 2, y, z, b, h - 2 * b },
	}
end

function Mod.camDist()
	return Mod.SPAN * Mod.ROOM / (2 * math.tan(math.rad(Mod.FOV) / 2) * Mod.FILL)
end

function Mod.turnOf(v)
	return CFrame.Angles(math.rad(v[4]), math.rad(v[5]), math.rad(v[6]))
end

local function setZ(halo, z)
	halo.ZIndex = z
	local rig = rigs[halo]
	for _, l in ipairs(rig and rig.layers or {}) do
		l.vp.ZIndex = z
	end
	if rig and rig.pic then
		rig.pic.ZIndex = z
	end
end

function Mod.makeHalo(parent)
	local box = ctx.UI.new("Frame", {
		Name = "Halo",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(Mod.HALO_X, Mod.HALO_Y - Mod.HALO / 2),
		Size = UDim2.fromOffset(Mod.HALO * Mod.ROOM, Mod.HALO * Mod.ROOM),
		Visible = false,
		ZIndex = 3,
	}, parent)
	rigs[box] = { layers = {}, parts = {} }
	return box
end

local function build3d(box)
	local UI = ctx.UI
	local rig = rigs[box]
	for i, j in ipairs(Mod.SAMPLES) do
		local vp = UI.new("ViewportFrame", {
			Name = "Layer" .. i,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ImageTransparency = 1,
			ImageColor3 = Mod.TINT.halo,
			Ambient = Color3.fromRGB(235, 235, 235),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(0, 0, -1),
			ZIndex = box.ZIndex,
		}, box)
		local cam = UI.new("Camera", { FieldOfView = Mod.FOV, CFrame = CFrame.new(0, 0, Mod.camDist()) }, vp)
		vp.CurrentCamera = cam
		rig.layers[i] = { vp = vp, cam = cam, jx = j[1], jy = j[2] }
		for _, s in ipairs(Mod.SHAPE) do
			for _, b in ipairs(Mod.bars(s)) do
				local at = CFrame.new(b[1], b[2], b[3])
				local part = UI.new("Part", {
					Name = "Bar",
					Anchored = true,
					CanCollide = false,
					CastShadow = false,
					Material = Enum.Material.SmoothPlastic,
					Color = Color3.new(1, 1, 1),
					Size = Vector3.new(b[4], b[5], Mod.THICK),
					CFrame = at,
				}, vp)
				rig.parts[#rig.parts + 1] = { part = part, at = at }
			end
		end
	end
end

function Mod.dress(halo, file, sheet)
	local rig = rigs[halo]
	if not rig or rig.kind then
		return rig and rig.kind
	end
	local id = file and Mod.haloImage(file)
	if rigs[halo] ~= rig or rig.kind then
		return rig.kind
	end
	if id then
		rig.pic = ctx.UI.new("ImageLabel", {
			Name = "Pic",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(Mod.CROP, Mod.CROP),
			Image = id,
			ImageTransparency = 1,
			ZIndex = halo.ZIndex,
		}, halo)
		if sheet then
			rig.sheet = sheet
			rig.pic.ImageRectSize = Vector2.new(sheet.cell, sheet.cell)
			rig.pic.ImageRectOffset = Vector2.new(0, 0)
		end
		rig.kind = "pic"
	else
		build3d(halo)
		rig.kind = "3d"
	end
	rig.key, rig.aim = nil, nil
	return rig.kind
end

function Mod.frame(halo, angle)
	local rig = rigs[halo]
	local sh = rig and rig.sheet
	if not (rig and rig.pic and sh) then
		return nil
	end
	local f = math.floor((angle % 360) / 360 * sh.frames + 0.5) % sh.frames
	rig.pic.ImageRectOffset = Vector2.new((f % sh.cols) * sh.cell, math.floor(f / sh.cols) * sh.cell)
	return f
end

function Mod.rigOf(halo)
	return rigs[halo]
end

function Mod.tint(halo, name)
	local rig = rigs[halo]
	for _, l in ipairs(rig and rig.layers or {}) do
		l.vp.ImageColor3 = Mod.TINT[name] or Mod.TINT.halo
	end
end

function Mod.fade(halo, t, on)
	local rig = rigs[halo]
	local list = {}
	for _, l in ipairs(rig and rig.layers or {}) do
		list[#list + 1] = { l.vp, on and Mod.LAYER or 1 }
	end
	if rig and rig.pic then
		list[#list + 1] = { rig.pic, on and 0 or 1 }
	end
	for _, o in ipairs(list) do
		if t and t > 0 then
			tween(o[1], t, { ImageTransparency = o[2] })
		else
			o[1].ImageTransparency = o[2]
		end
	end
end

function Mod.turnRig(halo, turn)
	local rig = rigs[halo]
	for _, r in ipairs(rig and rig.parts or {}) do
		r.part.CFrame = turn * r.at
	end
end

function Mod.aim(halo, bob)
	local rig = rigs[halo]
	if not rig then
		return
	end
	bob = bob or 0
	if rig.pic then
		rig.pic.Position = UDim2.new(0.5, 0, 0.5, bob)
		return
	end
	if #rig.layers == 0 then
		return
	end
	local px = 0
	pcall(function()
		px = halo.AbsoluteSize.Y
	end)
	if type(px) ~= "number" or px <= 0 then
		px = halo.Size.Y.Offset
	end
	if px <= 0 then
		return
	end
	local key = math.floor(px * 100 + 0.5) .. ":" .. math.floor(bob * 1000 + 0.5)
	if rig.aim == key then
		return
	end
	rig.aim = key
	local d = Mod.camDist()
	local spp = 2 * d * math.tan(math.rad(Mod.FOV) / 2) / px
	for _, l in ipairs(rig.layers) do
		l.cam.CFrame = CFrame.new(l.jx * spp, (l.jy + bob) * spp, d)
	end
end

function Mod.placeHalo(halo, spot, t)
	spot = spot or Mod.defaultSpot()
	local v = spot.v
	local size = spot.size * math.clamp(1 + v[3] * 0.1, 0.1, 5)
	halo.Size = UDim2.fromOffset(size * Mod.ROOM, size * Mod.ROOM)
	halo.Position = UDim2.fromOffset(Mod.HALO_X + v[1] * Mod.UNIT, Mod.HALO_Y - v[2] * Mod.UNIT - size / 2)
	setZ(halo, v[3] < 0 and 0 or 3)
	local rig = rigs[halo]
	local key = v[4] .. "," .. v[5] .. "," .. v[6]
	if rig and rig.key ~= key then
		rig.key = key
		Mod.turnRig(halo, Mod.turnOf(v))
	end
	Mod.aim(halo, math.sin((t or 0) * 2.4) * Mod.BOB)
end

function Mod.showHalo()
	if not st.alive or st.done or not st.halo then
		return
	end
	local halo = st.halo
	Mod.dress(halo, Mod.PIC)
	if not st.alive or st.done or st.halo ~= halo then
		return
	end
	Mod.tint(st.halo, st.haloName)
	st.halo.Visible = true
	st.haloPop.Scale = 0.4
	Mod.fade(st.halo, 0.35, true)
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
	p.halo = Mod.makeHalo(isl)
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
		Mod.fade(st.halo, 0.25, false)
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
	if ctx.HAS_FS and ctx.FS and st.n >= 5 then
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
	return { alive = st.alive, done = st.done == true, n = st.n, total = st.total, shown = st.shown, item = st.item, halo = st.haloName, spot = st.spot, scale = st.scale, hid = st.hid == true, moving = st.moving == true }
end

local function runService()
	local RS = ctx.RunService
	if not RS then
		pcall(function()
			RS = game:GetService("RunService")
		end)
	end
	return RS
end

local function start(c)
	if st.alive then
		Mod.destroy()
	end
	ctx = c
	ids = {}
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
		haloName = Mod.pickHalo(),
		spot = Mod.defaultSpot(),
	}
	build()
	fit()
	local HUB = c.HUB
	if HUB and HUB.gui then
		local ok = pcall(function()
			HUB.gui.Enabled = false
		end)
		st.hid = ok
	end
	wrapNet()
	place(st.gui)
	local RS = runService()
	if RS and RS.Heartbeat then
		st.conns[#st.conns + 1] = RS.Heartbeat:Connect(Mod.step)
	end
	open()
end

function Mod.init(c)
	start(c)
	return Mod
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

function Mod.musicStep(dt)
	if not mus.alive then
		return
	end
	dt = tonumber(dt) or 0
	local ok, s = pcall(mus.bar.state)
	local art = ok and type(s) == "table" and type(s.parts) == "table" and s.parts.art
	if not (art and s.mode == "music" and art.Parent ~= nil) then
		if mus.halo then
			mus.halo.Visible = false
		end
		mus.speed = 0
		return
	end
	if mus.art ~= art then
		if mus.halo then
			pcall(function()
				mus.halo:Destroy()
			end)
		end
		local size = Mod.SPIN.size * Mod.ROOM
		local halo = Mod.makeHalo(art)
		mus.art, mus.halo, mus.ready = art, halo, false
		halo.Position = UDim2.fromScale(0.5, 0)
		halo.Size = UDim2.fromOffset(size, size)
		setZ(halo, (tonumber(art.ZIndex) or 1) + 1)
		task.spawn(function()
			Mod.dress(halo, Mod.SHEET.file, Mod.SHEET)
			if mus.halo == halo then
				Mod.tint(halo, Mod.HALOS[1])
				Mod.fade(halo, 0, true)
				mus.ready = true
			end
		end)
	end
	mus.halo.Visible = mus.ready == true
	local want = s.playing and Mod.SPIN.speed or 0
	mus.speed = mus.speed + (want - mus.speed) * math.min(1, dt * 3)
	mus.angle = (mus.angle + mus.speed * dt) % 360
	if not mus.ready then
		return
	end
	if Mod.frame(mus.halo, mus.angle) == nil then
		Mod.turnRig(mus.halo, CFrame.Angles(math.rad(Mod.SPIN.tilt), 0, 0) * CFrame.Angles(0, 0, math.rad(mus.angle)))
		Mod.aim(mus.halo, 0)
	end
end

function Mod.stopMusic()
	if mus.conn then
		pcall(function()
			mus.conn:Disconnect()
		end)
	end
	if mus.halo then
		pcall(function()
			mus.halo:Destroy()
		end)
	end
	mus = { alive = false }
end

function Mod.music(bar)
	Mod.stopMusic()
	if not (ctx and type(bar) == "table" and type(bar.state) == "function") then
		return false
	end
	mus = { alive = true, bar = bar, angle = 0, speed = 0 }
	local RS = runService()
	if RS and RS.Heartbeat then
		mus.conn = RS.Heartbeat:Connect(Mod.musicStep)
	end
	return true
end

function Mod.musicState()
	return { alive = mus.alive, halo = mus.halo, angle = mus.angle, speed = mus.speed }
end

return Mod
