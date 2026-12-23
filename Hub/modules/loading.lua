local Mod = {}

Mod.HALOS = { "halo" }
Mod.DIR = "Hub/halos/"
Mod.PIC = "halo.png"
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
Mod.DEFAULT = { -2.25, -1.25, 1.25, 45, 30, 0 }
Mod.SAMPLES = { { -0.25, -0.25 }, { 0.25, 0.25 }, { 0.25, -0.25 }, { -0.25, 0.25 } }
Mod.LAYER = 0.4
Mod.BOB = 2
Mod.BLUR = 10
Mod.W = 316
Mod.H = 104
Mod.SMALL_W = 150
Mod.SMALL_H = 26
Mod.ROUND = 32
Mod.HALO = 38
Mod.HALO_X = 26
Mod.HALO_Y = -2
Mod.GUESS = 30
Mod.QUIET = 25
Mod.HOLD = 0.75
Mod.MOVE = 0.55
Mod.ORDER = 1001
Mod.UNIT = 10
Mod.TITLE = "Atsuko Hub"
Mod.DONE = "Done!"
Mod.STEPS = {
	{ key = "files", text = "Downloading Available Files..." },
	{ key = "reanim", text = "Checking Files..." },
	{ key = "commands", text = "Loading..." },
	{ key = "gui", text = "Still loading..." },
	{ key = "done", text = "Done!" },
}
Mod.STAGE_OF = { files = 1, reanim = 2, commands = 3, packs = 3, pack = 3, hook = 3, gui = 4, bar = 4, repo = 4 }
Mod.EASE = 0.35
Mod.START = 0.15
Mod.SEG_GAP = 3
Mod.SAME_INTRO = true
Mod.LOOKS = { original = true, strip = true, drawers = true, pocket = true, tiles = true, island = true, radial = true, shade = true, deck = true, pause = true, carousel = true }
Mod.CORNERS = { pocket = "bl", radial = "br", deck = "br", tiles = "tl", carousel = "bottom", pause = "left" }
Mod.ENDS = { pocket = { 48, 48, 24 }, radial = { 52, 52, 26 }, tiles = { 44, 44, 12 } }
Mod.PHONE_CORNERS = { pocket = "rmid", radial = "rmid", deck = "rmid", tiles = "rmid", carousel = "bottom", pause = "tbar" }
Mod.PHONE_ENDS = { pocket = { 56, 56, 28 }, radial = { 60, 60, 30 }, tiles = { 56, 56, 16 } }
Mod.STRIP_W = 12
Mod.DRAWER_PAD = 24
Mod.DOT = 48
Mod.EDGE_GAP = 16

local ctx
local st = { alive = false }
local rigs = setmetatable({}, { __mode = "k" })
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

local function localDir()
	local Core = ctx.Core
	return (Core and Core.LOCAL_DIR) or "Atsuko Hub"
end

local function setBlur(on)
	local okL, Lighting = pcall(function()
		return game:GetService("Lighting")
	end)
	if not okL or not Lighting then
		return
	end
	if on then
		if st.blur and st.blur.Parent then
			return
		end
		pcall(function()
			local old = Lighting:FindFirstChild("AtsukoLoadingBlur")
			if old then
				old:Destroy()
			end
		end)
		local ok, fx = pcall(function()
			return ctx.UI.new("BlurEffect", { Name = "AtsukoLoadingBlur", Size = 0 }, Lighting)
		end)
		if ok and fx then
			st.blur = fx
			tween(fx, 0.35, { Size = Mod.BLUR }, Enum.EasingStyle.Quad)
		end
	else
		local fx = st.blur
		st.blur = nil
		if fx and fx.Parent then
			local tw = tween(fx, 0.3, { Size = 0 }, Enum.EasingStyle.Quad)
			after(tw, function()
				pcall(function()
					fx:Destroy()
				end)
			end)
		end
	end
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
	local N = #Mod.STEPS
	local step = math.clamp(st.step or 1, 1, N)
	local lo, hi = (step - 1) / N, step / N - 0.015
	local within = Mod.START + (1 - Mod.START) * (1 - 1 / (1 + Mod.EASE * (st.inStep or 0)))
	local byFiles = (st.total or 0) > 0 and st.n / st.total or 0
	local p = math.max(lo + (hi - lo) * within, math.min(hi, byFiles))
	return math.min(0.96, math.clamp(p, lo, hi))
end

function Mod.stepOf(key)
	key = tostring(key or "")
	return Mod.STAGE_OF[key] or Mod.STAGE_OF[string.match(key, "^(%a+)") or ""]
end

local function setText(label, text)
	if label and label.Text ~= text then
		label.Text = text
	end
end

local function caption()
	local n = st.n
	setText(st.caption, "Step " .. st.step .. " of " .. #Mod.STEPS .. "  \194\183  " .. (n == 1 and "1 file" or (n .. " files")))
end

function Mod.stage(key)
	if not st.alive or st.done then
		return false
	end
	local i = Mod.stepOf(key)
	if not i or i <= st.step then
		return false
	end
	st.step = i
	st.inStep = 0
	st.idle = 0
	setText(st.sub, Mod.STEPS[i].text)
	caption()
	return true
end

function Mod.saw(url)
	if not st.alive or st.done then
		return
	end
	st.idle = 0
	local name = Mod.label(url)
	if st.seen[name] then
		return
	end
	st.seen[name] = true
	st.n = st.n + 1
	st.inStep = st.inStep + 1
	caption()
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
	if not st.done and st.pulse and (ctx.S or {}).animations ~= false then
		for i, bar in ipairs(st.pulse) do
			local wave = 0.5 + 0.5 * math.sin(st.t * 6 - i * 0.9)
			local height = math.floor(4 + (13 - 4 * math.abs(i - 3)) * wave + 0.5)
			if bar.Size.Y.Offset ~= height then bar.Size = UDim2.fromOffset(3, height) end
		end
	end
	if st.gradient and not st.done and (ctx.S or {}).animations ~= false then
		st.gradient.Rotation = (st.gradient.Rotation + dt * 180) % 360
	end
	if st.halo then
		Mod.placeHalo(st.halo, st.spot, st.t)
	end
	if st.done then
		return
	end
	local want = Mod.progress()
	st.shown = st.shown + (want - st.shown) * math.min(1, dt * 5)
	Mod.paintSteps(st.shown)
	setText(st.pct, math.floor(st.shown * 100 + 0.5) .. "%")
	st.idle = st.idle + dt
	if st.idle > Mod.QUIET then
		Mod.finish()
	end
end

function Mod.segFill(p, i)
	local N = #Mod.STEPS
	local f = math.clamp(((tonumber(p) or 0) - (i - 1) / N) * N, 0, 1)
	if f > 0.995 then
		return 1
	elseif f < 0.005 then
		return 0
	end
	return f
end

function Mod.paintSteps(p)
	for i, seg in ipairs(st.segs or {}) do
		seg.fill.Size = UDim2.fromScale(Mod.segFill(p, i), 1)
	end
end

local function versionText()
	local HUB = ctx.HUB
	local v = HUB and HUB.version
	if type(v) == "string" and v ~= "" then
		return "v" .. v
	end
	return ""
end

function Mod.draw(parent)
	local UI = ctx.UI
	local FONT = ctx.FONT_B or Enum.Font.GothamBold
	local FONT_M = ctx.FONT_M or FONT
	local GRAY = Color3.fromRGB(192, 193, 202)
	local DIM = Color3.fromRGB(154, 155, 166)
	local p = {}
	local isl = UI.new("Frame", {
		Name = "Island",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(Mod.SMALL_W, Mod.SMALL_H),
	}, parent)
	p.island = isl
	p.pop = UI.new("UIScale", { Name = "Pop", Scale = 0.86 }, isl)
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
	p.edge = UI.new("UIStroke", { Name = "Edge", Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 1 }, card)
	local tint = accent()
	p.wash = UI.new("Frame", {
		Name = "Tint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = tint,
		BorderSizePixel = 0, BackgroundTransparency = 1,
	}, card)
	UI.new("UICorner", { CornerRadius = UDim.new(0, Mod.ROUND) }, p.wash)
	pcall(function()
		UI.new("UIGradient", {
			Rotation = 22,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.74, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, p.wash)
	end)
	p.signal = UI.new("Frame", {
		Name = "Signal", BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(23, 18),
	}, card)
	p.pulse = {}
	for i = 1, 5 do
		local bar = UI.new("Frame", {
			Name = "Beat" .. i, BackgroundColor3 = tint, BackgroundTransparency = 1, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, (i - 1) * 5, 0.5, 0),
			Size = UDim2.fromOffset(3, 16 - math.abs(3 - i) * 5),
		}, p.signal)
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
		p.pulse[i] = bar
	end
	local body = UI.new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromOffset(Mod.W, Mod.H) }, card)
	p.body = body
	local ring = UI.new("Frame", { Name = "Ring", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 17), Size = UDim2.fromOffset(38, 38) }, body)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	p.track = UI.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 1 }, ring)
	local arcHolder = UI.new("Frame", { Name = "Arc", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, ring)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, arcHolder)
	p.arc = UI.new("UIStroke", { Color = accent(), Thickness = 2, Transparency = 1 }, arcHolder)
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
		p.check = UI.icon("check", 15, Color3.new(1, 1, 1), ring, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1 })
		pcall(function()
			p.checkPop = UI.new("UIScale", { Scale = 0.3 }, p.check)
		end)
	end
	local function text(name, props)
		props.Name = name
		props.BackgroundTransparency = 1
		props.TextTransparency = 1
		props.TextTruncate = Enum.TextTruncate.AtEnd
		return UI.new("TextLabel", props, body)
	end
	p.title = text("Title", {
		Font = FONT,
		Text = Mod.TITLE,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(71, 14),
		Size = UDim2.fromOffset(Mod.W - 155, 23),
	})
	p.version = text("Version", {
		Font = FONT_M,
		Text = versionText(),
		TextSize = 10,
		TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(Mod.W - 23, 78),
		Size = UDim2.fromOffset(80, 14),
	})
	p.sub = text("Sub", {
		Font = FONT_M,
		Text = Mod.STEPS[1].text,
		TextSize = 11,
		TextColor3 = GRAY,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(71, 38),
		Size = UDim2.fromOffset(Mod.W - 155, 16),
	})
	p.pct = text("Percent", {
		Font = FONT,
		Text = "0%",
		TextSize = 19,
		TextColor3 = tint,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(Mod.W - 22, 23),
		Size = UDim2.fromOffset(60, 26),
	})
	local steps = UI.new("Frame", { Name = "Steps", BackgroundTransparency = 1, Position = UDim2.fromOffset(23, 66), Size = UDim2.fromOffset(Mod.W - 46, 4) }, body)
	p.bar = steps
	p.segs = {}
	local N = #Mod.STEPS
	local segW = (Mod.W - 46 - Mod.SEG_GAP * (N - 1)) / N
	for i = 1, N do
		local bg = UI.new("Frame", {
			Name = "Step" .. i,
			BackgroundColor3 = Color3.fromRGB(44, 44, 48),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset((i - 1) * (segW + Mod.SEG_GAP), 0),
			Size = UDim2.fromOffset(segW, 4),
			ClipsDescendants = true,
		}, steps)
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bg)
		local fill = UI.new("Frame", { Name = "Fill", BackgroundColor3 = accent(), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, bg)
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fill)
		p.segs[i] = { bg = bg, fill = fill }
	end
	p.fill = p.segs[1].fill
	p.caption = text("Caption", {
		Font = FONT_M,
		Text = "Step 1 of " .. N,
		TextSize = 10,
		TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(23, 78),
		Size = UDim2.fromOffset(Mod.W - 132, 14),
	})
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
	tween(st.wash, t, { BackgroundTransparency = on and 0.84 or 1 })
	for _, bar in ipairs(st.pulse) do
		tween(bar, t, { BackgroundTransparency = on and not st.done and 0 or 1 })
	end
	for _, o in ipairs({ st.title, st.sub, st.pct, st.version, st.caption }) do
		tween(o, t, { TextTransparency = v })
	end
	for _, seg in ipairs(st.segs or {}) do
		tween(seg.bg, t, { BackgroundTransparency = v })
		tween(seg.fill, t, { BackgroundTransparency = v })
	end
	tween(st.track, t, { Transparency = on and 0.85 or 1 })
	tween(st.arc, t, { Transparency = v })
	tween(st.edge, t, { Transparency = on and 0.86 or 1 })
end

function Mod.lookName()
	if Mod.SAME_INTRO then
		return "original"
	end
	local Core, S = ctx.Core, ctx.S or {}
	local owner = Core and Core.designOwner and Core.designOwner()
	local id = owner and S.uiDesign or "original"
	if id == "studio" then return "deck" end
	if id == "wing" then return "tiles" end
	if id == "skyline" then return "carousel" end
	if Mod.LOOKS[id] then
		return id
	end
	return "original"
end

function Mod.phone()
	local Core = ctx.Core
	if not (Core and Core.mobile) then
		return false
	end
	local ok, v = pcall(Core.mobile)
	return ok and v == true
end

function Mod.cornerOf(look)
	return (Mod.phone() and Mod.PHONE_CORNERS[look]) or Mod.CORNERS[look]
end

function Mod.endOf(look)
	if Mod.phone() then
		return Mod.PHONE_ENDS[look]
	end
	return Mod.ENDS[look]
end

local function cornerSpot(look)
	local c, g = Mod.cornerOf(look), Mod.EDGE_GAP
	if c == "rmid" then
		return Vector2.new(1, 0.5), UDim2.new(1, -g, 0.34, 0), UDim2.new(1, Mod.W / 2, 0.34, 0)
	elseif c == "tbar" then
		local k = 1 / math.max(0.1, st.scale or 1)
		return Vector2.new(0, 0), UDim2.new(0, 256 * k, 0, 12 * k), UDim2.new(0, 256 * k, 0, -30)
	elseif c == "bl" then
		return Vector2.new(0, 1), UDim2.new(0, g, 1, -g), UDim2.new(0, g, 1, 28 - g)
	elseif c == "br" then
		return Vector2.new(1, 1), UDim2.new(1, -g, 1, -g), UDim2.new(1, -g, 1, 28 - g)
	elseif c == "tl" then
		return Vector2.new(0, 0), UDim2.new(0, g, 0, g), UDim2.new(0, g, 0, g - 20)
	elseif c == "bottom" then
		return Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -g), UDim2.new(0.5, 0, 1, 60 - g)
	end
	return Vector2.new(0, 0.5), UDim2.new(0, 48, 0.5, 0), UDim2.new(0, 8, 0.5, 0)
end

function Mod.setLook()
	local look = st.look
	if look == "original" then
		return
	end
	local isl = st.island
	if st.halo then
		st.halo.Visible = false
	end
	st.pop.Scale = 1
	st.corner.CornerRadius = UDim.new(0, Mod.ROUND)
	if look == "strip" then
		local phone = Mod.phone()
		isl.AnchorPoint = Vector2.new(0, 0.5)
		isl.Position = UDim2.new(0, phone and 2 or Mod.EDGE_GAP, phone and 0.36 or 0.5, 0)
		isl.Size = UDim2.fromOffset(Mod.STRIP_W, Mod.H)
		st.corner.CornerRadius = UDim.new(0, Mod.STRIP_W / 2)
	elseif look == "drawers" then
		isl.AnchorPoint = Vector2.new(0, 0.5)
		isl.Size = UDim2.new(0, Mod.W + Mod.DRAWER_PAD * 3, 1, 0)
		isl.Position = UDim2.new(0, -(Mod.W + Mod.DRAWER_PAD * 5), 0.5, 0)
		st.body.Position = UDim2.new(0, Mod.DRAWER_PAD * 2, 0.5, -Mod.H / 2)
	elseif look == "shade" then
		isl.AnchorPoint = Vector2.new(0.5, 0)
		isl.Size = UDim2.new(1, -24, 0, Mod.H + Mod.ROUND + 12)
		isl.Position = UDim2.new(0.5, 0, 0, -(Mod.H + Mod.ROUND * 3))
		st.body.Position = UDim2.new(0.5, -Mod.W / 2, 0, Mod.ROUND + 6)
	elseif look == "island" then
		isl.AnchorPoint = Vector2.new(0.5, 0)
		isl.Position = UDim2.new(0.5, 0, 0, 6)
		isl.Size = UDim2.fromOffset(Mod.SMALL_W, Mod.SMALL_H)
		st.corner.CornerRadius = UDim.new(0, Mod.SMALL_H / 2)
	else
		local ap, _, from = cornerSpot(look)
		isl.AnchorPoint = ap
		isl.Size = UDim2.fromOffset(Mod.W, Mod.H)
		isl.Position = from
		st.pop.Scale = (look == "tiles" or look == "radial") and 0.6 or 0.9
		if look == "deck" then
			isl.Position = Mod.phone() and UDim2.new(1, Mod.W, 0.34, 0) or UDim2.new(1, Mod.W, 1, -Mod.EDGE_GAP)
			isl.Rotation = 10
		end
	end
end

function Mod.openLook()
	local look = st.look
	tween(st.card, 0.25, { BackgroundTransparency = 0 })
	local goal
	if look == "strip" then
		goal = { Size = UDim2.fromOffset(Mod.W, Mod.H) }
		tween(st.corner, 0.5, { CornerRadius = UDim.new(0, Mod.ROUND) })
	elseif look == "drawers" then
		goal = { Position = UDim2.new(0, -Mod.DRAWER_PAD, 0.5, 0) }
	elseif look == "shade" then
		goal = { Position = UDim2.new(0.5, 0, 0, -Mod.ROUND) }
	elseif look == "island" then
		goal = { Size = UDim2.fromOffset(Mod.W, Mod.H) }
		tween(st.corner, 0.5, { CornerRadius = UDim.new(0, Mod.ROUND) })
	else
		local _, at = cornerSpot(look)
		goal = { Position = at, Rotation = 0 }
		tween(st.pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	local tw = tween(st.island, 0.5, goal, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	after(tw, function()
		if st.alive and not st.done then
			content(0.3, true)
		end
	end)
end

local function dockSignal(t)
	tween(st.signal, t, { Position = UDim2.fromOffset(39, 36) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end

local function open()
	local session = st
	if st.look ~= "original" then
		dockSignal(0)
		Mod.openLook()
		return
	end
	tween(st.card, 0.25, { BackgroundTransparency = 0 })
	for _, bar in ipairs(st.pulse) do tween(bar, 0.18, { BackgroundTransparency = 0 }) end
	local tw = tween(st.pop, 0.32, { Scale = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	after(tw, function()
		if session ~= st or not st.alive or st.done then
			return
		end
		dockSignal(0.5)
		tween(st.island, 0.5, { Size = UDim2.fromOffset(Mod.W, Mod.H) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tween(st.corner, 0.5, { CornerRadius = UDim.new(0, Mod.ROUND) })
		task.delay(0.15, function()
			if session == st and st.alive and not st.done then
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

function Mod.leaveLook(cb)
	content(0.15, false)
	if st.check then
		tween(st.check, 0.15, { ImageTransparency = 1 })
	end
	local look = st.look
	local goal
	if look == "strip" then
		goal = { Size = UDim2.fromOffset(Mod.STRIP_W, Mod.H) }
		tween(st.corner, Mod.MOVE, { CornerRadius = UDim.new(0, Mod.STRIP_W / 2) })
	elseif look == "drawers" then
		goal = { Position = UDim2.new(0, -(Mod.W + Mod.DRAWER_PAD * 5), 0.5, 0) }
	elseif look == "shade" then
		goal = { Position = UDim2.new(0.5, 0, 0, -(Mod.H + Mod.ROUND * 3)) }
	elseif look == "island" then
		goal = { Size = UDim2.fromOffset(Mod.SMALL_W, Mod.SMALL_H) }
		tween(st.corner, Mod.MOVE, { CornerRadius = UDim.new(0, Mod.SMALL_H / 2) })
	elseif look == "deck" then
		goal = { Position = UDim2.new(1, Mod.W + 80, 1, -Mod.EDGE_GAP), Rotation = 12 }
	elseif Mod.endOf(look) then
		local e = Mod.endOf(look)
		goal = { Size = UDim2.fromOffset(e[1], e[2]) }
		tween(st.corner, Mod.MOVE, { CornerRadius = UDim.new(0, e[3]) })
	else
		local _, _, from = cornerSpot(look)
		goal = { Position = from }
		tween(st.card, Mod.MOVE, { BackgroundTransparency = 1 })
	end
	local tw = tween(st.island, Mod.MOVE, goal, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	st.moving = true
	after(tw, function()
		st.moving = false
		handOff(cb)
	end)
end

local function morph(cb)
	if not st.alive then
		return
	end
	fit()
	setBlur(false)
	if st.look ~= "original" then
		Mod.leaveLook(cb)
		return
	end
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
	dockSignal(0.2)
	unwrapNet()
	if ctx.HAS_FS and ctx.FS and st.n >= 5 then
		pcall(ctx.FS.write, countFile(), tostring(st.n))
	end
	st.shown = 1
	tween(st.pop, 0.3, { Scale = 1 })
	tween(st.card, 0.2, { BackgroundTransparency = 0 })
	if st.look ~= "drawers" and st.look ~= "shade" then
		tween(st.island, 0.35, { Size = UDim2.fromOffset(Mod.W, Mod.H) })
		tween(st.corner, 0.35, { CornerRadius = UDim.new(0, Mod.ROUND) })
	end
	for _, seg in ipairs(st.segs or {}) do
		tween(seg.fill, 0.35, { Size = UDim2.fromScale(1, 1) })
	end
	st.pct.Text = "100%"
	st.step = #Mod.STEPS
	st.title.Text = Mod.DONE
	st.sub.Text = "Loaded in " .. string.format("%.1f", st.t) .. "s"
	st.caption.Text = (st.n == 1 and "1 file" or (st.n .. " files")) .. " checked  \194\183  all set"
	content(0.2, true)
	tween(st.arc, 0.25, { Transparency = 1 })
	tween(st.track, 0.25, { Transparency = 0, Color = accent() })
	if st.check then
		tween(st.check, 0.25, { ImageTransparency = 0 })
		if st.checkPop then
			tween(st.checkPop, 0.4, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end
	local session = st
	task.delay(Mod.HOLD, function()
		if st == session then morph(cb) end
	end)
end

function Mod.parts()
	return { gui = st.gui, root = st.root, island = st.island, card = st.card, corner = st.corner, edge = st.edge, title = st.title, version = st.version, sub = st.sub, pct = st.pct, fill = st.fill, segs = st.segs, caption = st.caption, halo = st.halo, ring = st.ring, check = st.check }
end

function Mod.state()
	return { alive = st.alive, look = st.look, done = st.done == true, n = st.n, total = st.total, shown = st.shown, step = st.step, halo = st.haloName, spot = st.spot, scale = st.scale, hid = st.hid == true, moving = st.moving == true }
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
		step = 1,
		inStep = 0,
		seen = {},
		total = (saved and saved >= 5) and saved or Mod.GUESS,
		shown = 0,
		idle = 0,
		t = 0,
		haloName = Mod.pickHalo(),
		spot = Mod.defaultSpot(),
	}
	build()
	fit()
	st.look = Mod.lookName()
	Mod.setLook()
	local HUB = c.HUB
	if HUB and HUB.gui then
		local ok = pcall(function()
			HUB.gui.Enabled = false
		end)
		st.hid = ok
	end
	wrapNet()
	place(st.gui)
	setBlur(true)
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
	setBlur(false)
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
