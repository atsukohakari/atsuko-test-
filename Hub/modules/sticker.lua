local Mod = {}

Mod.DIR = "Hub/stickers/"
Mod.GAP = 8
Mod.EDGE = 8
Mod.BOX_W = 240
Mod.BOX_H = 220
Mod.MIN = 96
Mod.PAD = 6
Mod.CLOSED_PAD = 4
Mod.ROUND = 28
Mod.GROW = 0.45
Mod.SHRINK = 0.3
Mod.POP = 0.3
Mod.FOLLOW = 12
Mod.FLOAT = 3
Mod.FLOAT_SPEED = 1.6
Mod.Z = 4000
Mod.Z_OPEN = 4002
Mod.Z_CATCH = 3985
Mod.LIST = {
	{ id = "bell", name = "1", w = 240, h = 240, fps = 25, frames = 12, cols = 4, rows = 3, sheets = { "bell.png" } },
	{ id = "typing", name = "2", w = 300, h = 300, fps = 20, frames = 6, cols = 3, rows = 2, sheets = { "typing.png" } },
	{ id = "giggle", name = "3", w = 248, h = 236, fps = 12, frames = 24, cols = 4, rows = 4, sheets = { "giggle_1.jpg", "giggle_2.jpg" } },
	{ id = "s4", name = "4", w = 250, h = 250, fps = 20, frames = 12, cols = 4, rows = 3, sheets = { "sticker4.png" } },
	{ id = "s5", name = "5", w = 200, h = 200, fps = 25, frames = 19, cols = 5, rows = 4, sheets = { "sticker5.png" } },
	{ id = "s6", name = "6", w = 248, h = 248, fps = 12, frames = 31, cols = 4, rows = 4, sheets = { "sticker6_1.png", "sticker6_2.png" } },
	{ id = "s7", name = "7", w = 240, h = 240, fps = 25, frames = 9, cols = 3, rows = 3, sheets = { "sticker7.png" } },
	{ id = "s8", name = "8", w = 200, h = 200, fps = 12, frames = 23, cols = 5, rows = 5, sheets = { "sticker8.png" } },
}
Mod.COLS = 5
Mod.CELL = 34
Mod.VIDEO = { mp4 = true, webm = true, mov = true }
Mod.PICTURE = { png = true, jpg = true, jpeg = true }

local ctx
local st = { alive = false, conns = {}, ids = {} }

local function black()
	return Color3.new(0, 0, 0)
end

local function trim(text)
	return (string.gsub(tostring(text or ""), "^%s+", ""):gsub("%s+$", ""))
end

local function isImage(data)
	if type(data) ~= "string" or #data < 16 then
		return false
	end
	return string.sub(data, 1, 8) == "\137PNG\r\n\26\n" or string.sub(data, 1, 3) == "\255\216\255"
end

local function tween(o, t, goal, style, dir)
	return ctx.UI.tween(o, t, goal, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
end

function Mod.find(id)
	for _, e in ipairs(Mod.LIST) do
		if e.id == id then
			return e
		end
	end
	return nil
end

function Mod.pick()
	local S = ctx and ctx.S or {}
	local v = S.sticker
	if v == "own" or Mod.find(v) then
		return v
	end
	return Mod.LIST[1].id
end

function Mod.choices()
	local out = {}
	for _, e in ipairs(Mod.LIST) do
		out[#out + 1] = { e.id, e.name }
	end
	out[#out + 1] = { "own", "Your own" }
	return out
end

function Mod.ownDir()
	local Core = ctx and ctx.Core
	return ((Core and Core.LOCAL_DIR) or "Atsuko Hub") .. "/stickers"
end

function Mod.parse(text)
	text = trim(text)
	if text == "" then
		return nil
	end
	local id = string.match(text, "^rbxassetid://(%d+)$") or string.match(text, "^(%d%d%d%d%d+)$")
	if id then
		return { kind = "image", image = "rbxassetid://" .. id }
	end
	local name = string.gsub(text, "\\", "/")
	if string.find(name, "..", 1, true) or string.find(name, "%c") or #name > 200 then
		return nil, "That file name isn't allowed"
	end
	local dir = Mod.ownDir()
	local path = string.sub(name, 1, #dir + 1) == dir .. "/" and name or dir .. "/" .. name
	local ext = string.lower(string.match(name, "%.(%w+)$") or "")
	if ext == "gif" then
		return nil, "GIFs can't move in Roblox. Save it as an MP4 or WebM instead"
	end
	if Mod.VIDEO[ext] then
		return { kind = "video", path = path, ext = ext }
	end
	if Mod.PICTURE[ext] then
		return { kind = "picture", path = path, ext = ext }
	end
	return nil, "Use a PNG, JPG, MP4 or WebM file"
end

function Mod.cardSize(aspect)
	aspect = tonumber(aspect) or 1
	if aspect <= 0 then
		aspect = 1
	end
	local w, h = Mod.BOX_W, Mod.BOX_W / aspect
	if h > Mod.BOX_H then
		h = Mod.BOX_H
		w = h * aspect
	end
	w = math.clamp(w, Mod.MIN, Mod.BOX_W)
	h = math.clamp(h, Mod.MIN, Mod.BOX_H)
	return math.floor(w + Mod.PAD * 2 + 0.5), math.floor(h + Mod.PAD * 2 + 0.5)
end

local function customAsset(path)
	local X = ctx.X
	if not (ctx.HAS_FS and X and X.getcustomasset) then
		return nil, "Your executor can't load files"
	end
	local ok, id = pcall(X.getcustomasset, path)
	if ok and type(id) == "string" and id ~= "" then
		return id
	end
	return nil, "Your executor couldn't open that file"
end

function Mod.sheet(file)
	if st.ids[file] then
		return st.ids[file]
	end
	local FS, Core = ctx.FS, ctx.Core
	if not (ctx.HAS_FS and FS) then
		return nil, "Your executor can't load files"
	end
	local path
	local origin = ctx.Origin
	if origin and origin.root then
		path = origin.root .. "/" .. Mod.DIR .. file
		if not isImage(FS.read(path)) then
			return nil, "Couldn't find " .. Mod.DIR .. file
		end
	else
		path = ((Core and Core.LOCAL_DIR) or "Atsuko Hub") .. "/cache/sticker_" .. file
		if not isImage(FS.read(path)) then
			local ok, data = pcall(Core.fileSource, Mod.DIR .. file)
			if not ok or not isImage(data) then
				return nil, "Couldn't download the sticker"
			end
			FS.write(path, data)
		end
	end
	local id, err = customAsset(path)
	if id then
		st.ids[file] = id
	end
	return id, err
end

local function pillRect()
	local pf, L = ctx.Pill.frame, ctx.L
	local pos, ap, sz = pf.Position, pf.AnchorPoint, pf.Size
	local w = sz.X.Offset + sz.X.Scale * L.W
	local h = sz.Y.Offset + sz.Y.Scale * L.H
	return pos.X.Scale * L.W + pos.X.Offset - ap.X * w, pos.Y.Scale * L.H + pos.Y.Offset - ap.Y * h, w, h
end

function Mod.rect()
	local px, py, pw, ph = pillRect()
	local L = ctx.L
	local left = ctx.Pill.frame.AnchorPoint.X > 0.99
	local d = math.max(1, ph)
	local x = left and (px - Mod.GAP - d) or (px + pw + Mod.GAP)
	x = math.clamp(x, Mod.EDGE, math.max(Mod.EDGE, L.W - Mod.EDGE - d))
	local low = ctx.Core.barLow ~= nil and ctx.Core.barLow() == true
	return x, py, d, left, low
end

local function anchorFor(left, low)
	return Vector2.new(left and 1 or 0, low and 1 or 0)
end

local function closedPlace()
	local x, y, d, left, low = Mod.rect()
	local ap = anchorFor(left, low)
	local pos = UDim2.fromOffset(left and x + d or x, low and y + d or y)
	return pos, UDim2.fromOffset(d, d), ap, d
end

local function openPlace()
	local x, y, d, left, low = Mod.rect()
	local L = ctx.L
	local cw, ch = Mod.cardSize(st.aspect)
	local ax = left and x + d or x
	if left then
		ax = math.min(math.max(ax, Mod.EDGE + cw), L.W - Mod.EDGE)
	else
		ax = math.clamp(ax, Mod.EDGE, math.max(Mod.EDGE, L.W - Mod.EDGE - cw))
	end
	local ay = low and y + d or y
	if low then
		ay = math.max(ay, Mod.EDGE + ch)
	else
		ay = math.min(ay, math.max(Mod.EDGE, L.H - Mod.EDGE - ch))
	end
	return UDim2.fromOffset(ax, ay), UDim2.fromOffset(cw, ch), anchorFor(left, low), cw, ch
end

local function setCorners(r)
	st.corner.CornerRadius = UDim.new(0, r)
end

local function mediaCorners(r, t)
	for _, c in ipairs(st.mediaCorners) do
		if t and t > 0 then
			tween(c, t, { CornerRadius = UDim.new(0, r) })
		else
			c.CornerRadius = UDim.new(0, r)
		end
	end
end

local function held()
	local D = ctx.Core.DynBar
	return D ~= nil and type(D.held) == "function" and D.held() == true
end

function Mod.wanted()
	local S = ctx.S
	if S.stickerOn == false or not st.media then
		return false
	end
	local pf = ctx.Pill.frame
	if not pf.Visible or (ctx.HUB and ctx.HUB.hidden) then
		return false
	end
	return not held()
end

local function snapClosed()
	local pos, size, ap, d = closedPlace()
	local b = st.bubble
	b.AnchorPoint = ap
	b.Position = pos
	st.bx, st.by = pos.X.Offset, pos.Y.Offset
	b.Size = size
	setCorners(math.floor(d / 2))
	st.holder.Size = UDim2.new(1, -Mod.CLOSED_PAD * 2, 1, -Mod.CLOSED_PAD * 2)
	mediaCorners(math.max(0, math.floor(d / 2) - Mod.CLOSED_PAD))
	b.ZIndex = Mod.Z
	st.moving = false
end

function Mod.close(instant)
	if not st.open then
		return
	end
	st.open = false
	st.tk += 1
	st.catcher.Visible = false
	local S = ctx.S
	if instant or not S.animations then
		snapClosed()
		return
	end
	local my = st.tk
	st.moving = true
	local pos, size, ap, d = closedPlace()
	st.bubble.AnchorPoint = ap
	local tw = tween(st.bubble, Mod.SHRINK, { Position = pos, Size = size }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	tween(st.corner, Mod.SHRINK, { CornerRadius = UDim.new(0, math.floor(d / 2)) })
	tween(st.holder, Mod.SHRINK, { Size = UDim2.new(1, -Mod.CLOSED_PAD * 2, 1, -Mod.CLOSED_PAD * 2) })
	mediaCorners(math.max(0, math.floor(d / 2) - Mod.CLOSED_PAD), Mod.SHRINK)
	ctx.UI.done(tw, function()
		if st.alive and st.tk == my and not st.open then
			snapClosed()
		end
	end)
end

function Mod.openCard()
	if st.open or not st.shown or not st.media then
		return
	end
	st.open = true
	st.moving = false
	st.tk += 1
	local pos, size, ap = openPlace()
	local b = st.bubble
	local S = ctx.S
	local t = S.animations and Mod.GROW or 0
	st.catcher.Visible = true
	b.ZIndex = Mod.Z_OPEN
	b.AnchorPoint = ap
	tween(b, t, { Position = pos, Size = size }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(st.corner, t, { CornerRadius = UDim.new(0, Mod.ROUND) })
	tween(st.holder, t, { Size = UDim2.new(1, -Mod.PAD * 2, 1, -Mod.PAD * 2) })
	mediaCorners(Mod.ROUND - Mod.PAD, t)
end

function Mod.tap()
	if st.open then
		Mod.close()
	else
		Mod.openCard()
	end
end

local function setShown(on)
	if st.shown == on then
		return
	end
	st.shown = on
	st.tk += 1
	local my = st.tk
	local b, pop = st.bubble, st.pop
	local S = ctx.S
	if on then
		snapClosed()
		b.Visible = true
		if S.animations then
			pop.Scale = 0
			tween(pop, Mod.POP, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else
			pop.Scale = 1
		end
		return
	end
	if st.open then
		st.open = false
		st.catcher.Visible = false
	end
	if not S.animations then
		b.Visible = false
		pop.Scale = 1
		return
	end
	local tw = tween(pop, Mod.POP * 0.6, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	ctx.UI.done(tw, function()
		if st.alive and st.tk == my and not st.shown then
			b.Visible = false
			snapClosed()
		end
	end)
end

local function showFrame(i)
	local a = st.anim
	if not a then
		return
	end
	local per = a.cols * a.rows
	local s = math.floor(i / per) + 1
	local j = i % per
	local lab = st.labels[s]
	if not lab then
		return
	end
	lab.ImageRectOffset = Vector2.new((j % a.cols) * a.w, math.floor(j / a.cols) * a.h)
	if st.sheetOn ~= s then
		for k, other in ipairs(st.labels) do
			other.Visible = k == s
		end
		st.sheetOn = s
	end
end

function Mod.step(dt)
	if not st.alive then
		return
	end
	local want = Mod.wanted()
	if want ~= st.shown then
		if st.open and not want then
			Mod.close(true)
		end
		setShown(want)
	end
	if not st.shown then
		return
	end
	if not st.open and not st.moving then
		local pos, size, ap = closedPlace()
		local _, _, _, left, low = Mod.rect()
		local b = st.bubble
		local still = ctx.S and ctx.S.animations == false
		b.AnchorPoint = ap
		if still or st.left ~= left or st.low ~= low then
			st.bx, st.by = pos.X.Offset, pos.Y.Offset
		else
			local a = math.min(1, (tonumber(dt) or 0) * Mod.FOLLOW)
			st.bx = (st.bx or pos.X.Offset) + (pos.X.Offset - (st.bx or pos.X.Offset)) * a
			st.by = (st.by or pos.Y.Offset) + (pos.Y.Offset - (st.by or pos.Y.Offset)) * a
		end
		st.left, st.low = left, low
		local fx, fy = 0, 0
		if not still then
			st.ft = (st.ft or 0) + (tonumber(dt) or 0)
			fy = math.sin(st.ft * Mod.FLOAT_SPEED) * Mod.FLOAT
			fx = math.cos(st.ft * Mod.FLOAT_SPEED * 0.7) * (Mod.FLOAT * 0.5)
		end
		b.Position = UDim2.fromOffset(st.bx + fx, st.by + fy)
		if b.Size ~= size then
			b.Size = size
			setCorners(math.floor(size.X.Offset / 2))
			mediaCorners(math.max(0, math.floor(size.X.Offset / 2) - Mod.CLOSED_PAD))
		end
	end
	local a = st.anim
	if a then
		st.t = (st.t or 0) + (tonumber(dt) or 0)
		local i = math.floor(st.t * a.fps) % a.frames
		if i ~= st.frame then
			st.frame = i
			showFrame(i)
		end
	end
end

local function clearMedia()
	for _, o in ipairs(st.mediaParts or {}) do
		if o.ClassName == "VideoFrame" then
			pcall(function()
				o:Pause()
			end)
		end
		pcall(function()
			o:Destroy()
		end)
	end
	st.mediaParts, st.mediaCorners, st.labels = {}, {}, {}
	st.anim, st.media, st.sheetOn, st.frame, st.t = nil, nil, nil, -1, 0
end

local function addPart(class, props)
	local UI = ctx.UI
	local o = UI.new(class, props, st.holder)
	o.BackgroundTransparency = 1
	o.Size = UDim2.fromScale(1, 1)
	o.ZIndex = 2
	local c = UI.new("UICorner", { CornerRadius = UDim.new(0, 15) }, o)
	st.mediaParts[#st.mediaParts + 1] = o
	st.mediaCorners[#st.mediaCorners + 1] = c
	return o
end

function Mod.setMedia(m)
	if st.open then
		Mod.close(true)
	end
	clearMedia()
	if not m then
		return
	end
	if m.kind == "sheet" then
		local def = m.def
		for i, id in ipairs(m.ids) do
			st.labels[i] = addPart("ImageLabel", {
				Name = "Sheet" .. i,
				Image = id,
				ImageRectSize = Vector2.new(def.w, def.h),
				ImageRectOffset = Vector2.new(0, 0),
				ScaleType = Enum.ScaleType.Crop,
				Visible = i == 1,
			})
		end
		st.anim = def
		st.sheetOn = 1
		st.aspect = def.w / def.h
		showFrame(0)
		st.frame = 0
	elseif m.kind == "image" then
		addPart("ImageLabel", { Name = "Picture", Image = m.image, ScaleType = Enum.ScaleType.Crop })
		st.aspect = m.aspect or 1
	elseif m.kind == "video" then
		local vf = addPart("VideoFrame", { Name = "Video" })
		pcall(function()
			vf.Video = m.video
			vf.Looped = true
			vf.Volume = 0
		end)
		pcall(function()
			vf:Play()
		end)
		st.aspect = m.aspect or 1
	end
	st.media = m
	if st.shown then
		snapClosed()
	end
end

local function pictureAspect(data)
	local Core = ctx.Core
	local Sniff = Core.loadModule and Core.loadModule("imgsniff")
	if Sniff and type(Sniff.sniff) == "function" then
		local ok, info = pcall(Sniff.sniff, data)
		if ok and type(info) == "table" and info.width and info.height and info.height > 0 then
			return info.width / info.height
		end
	end
	return 1
end

local function watchVideo(vf, my)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 10 do
			task.wait(0.25)
			if not st.alive or st.loadTk ~= my or not vf.Parent then
				return
			end
			local ok, res = pcall(function()
				return vf.Resolution
			end)
			if ok and typeof(res) == "Vector2" and res.X > 0 and res.Y > 0 then
				st.aspect = res.X / res.Y
				if st.media then
					st.media.aspect = st.aspect
				end
				return
			end
		end
	end)
end

function Mod.resolve()
	local S = ctx.S
	local pick = Mod.pick()
	if pick ~= "own" then
		local def = Mod.find(pick)
		local ids = {}
		for i, file in ipairs(def.sheets) do
			local id, err = Mod.sheet(file)
			if not id then
				return nil, err
			end
			ids[i] = id
		end
		return { kind = "sheet", def = def, ids = ids }
	end
	local p, err = Mod.parse(S.stickerOwn)
	if not p then
		return nil, err
	end
	if p.kind == "image" then
		return p
	end
	local FS = ctx.FS
	if not (ctx.HAS_FS and FS) then
		return nil, "Your executor can't load files"
	end
	local data = FS.read(p.path)
	if type(data) ~= "string" or data == "" then
		return nil, "Put the file in " .. Mod.ownDir() .. " first"
	end
	local id, aerr = customAsset(p.path)
	if not id then
		return nil, aerr
	end
	if p.kind == "video" then
		return { kind = "video", video = id, aspect = 1 }
	end
	return { kind = "image", image = id, aspect = pictureAspect(data) }
end

function Mod.reload(quiet)
	if not st.alive then
		return
	end
	st.loadTk = (st.loadTk or 0) + 1
	local my = st.loadTk
	task.spawn(function()
		local ok, m, err = pcall(Mod.resolve)
		if not st.alive or st.loadTk ~= my then
			return
		end
		if not ok then
			m, err = nil, tostring(m)
		end
		Mod.setMedia(m)
		if m and m.kind == "video" and st.mediaParts[1] then
			watchVideo(st.mediaParts[1], my)
		end
		if not m and err and not quiet and ctx.notify then
			ctx.notify("Sticker", err, "error", 3)
		end
	end)
end

function Mod.picker(v, order, set)
	local UI, T = ctx.UI, ctx.T or {}
	local list = Mod.choices()
	local cols, cell = Mod.COLS, Mod.CELL
	local lines = math.ceil(#list / cols)
	local gridH = lines * (cell + 6) - 6
	local row = UI.new("Frame", { Name = "StickerPick", BackgroundColor3 = T.card, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 32 + gridH + 12), LayoutOrder = order }, v)
	UI.corner(row, 12)
	UI.label(row, { Text = "Which one", TextSize = 12, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18) })
	local grid = UI.new("Frame", { Name = "Grid", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, gridH) }, row)
	local cells = {}
	local function render(anim)
		local on = Mod.pick()
		for _, c in ipairs(cells) do
			local sel = c.key == on
			UI.tween(c.btn, anim and 0.2 or 0, { BackgroundColor3 = sel and T.tabSel or T.card2, TextColor3 = sel and T.text or T.sub })
		end
	end
	for i, o in ipairs(list) do
		local col, line = (i - 1) % cols, math.floor((i - 1) / cols)
		local span = i == #list and cols - col or 1
		local b = UI.button(grid, {
			Name = o[1],
			BackgroundColor3 = T.card2,
			Size = UDim2.new(span / cols, -4, 0, cell),
			Position = UDim2.new(col / cols, 2, 0, line * (cell + 6)),
			Text = o[2],
			TextSize = 12,
			TextColor3 = T.sub,
		})
		UI.corner(b, 9)
		if UI.pressable then
			UI.pressable(b, 0.95)
		end
		b.Activated:Connect(function()
			if Mod.pick() ~= o[1] then
				set(o[1])
				render(true)
			end
		end)
		cells[#cells + 1] = { key = o[1], btn = b }
	end
	render(false)
	return { row = row, render = render, cells = cells }
end

function Mod.settings(v, order)
	local Ctl, S = ctx.Ctl, ctx.S
	local reg = ctx.reg or function(c)
		return c
	end
	local save = ctx.saveSettings or function() end
	if ctx.section then
		ctx.section(v, "Sticker", order)
	end
	reg(Ctl.toggle(v, order, "Sticker next to the island", nil, function()
		return S.stickerOn ~= false
	end, function(x)
		S.stickerOn = x
		save()
	end))
	local own
	local choice = reg(Mod.picker(v, order, function(x)
		S.sticker = x
		save()
		Mod.reload(x == "own" and trim(S.stickerOwn) == "")
		if own then
			own.render()
		end
	end))
	own = reg(Ctl.input(v, order, "Your own sticker", "Image ID, or a file in " .. Mod.ownDir(), function()
		return S.stickerOwn or ""
	end, function(x)
		if x == (S.stickerOwn or "") and Mod.pick() == "own" then
			return
		end
		S.stickerOwn = x
		if x ~= "" then
			S.sticker = "own"
		end
		save()
		Mod.reload(x == "")
		choice.render(true)
		own.render()
	end))
	local drawOwn = own.render
	own.render = function(...)
		own.row.Visible = Mod.pick() == "own"
		return drawOwn(...)
	end
	own.render()
	st.rows = { choice = choice, own = own }
	return st.rows
end

function Mod.parts()
	return { bubble = st.bubble, holder = st.holder, catcher = st.catcher, pop = st.pop, corner = st.corner, labels = st.labels, media = st.mediaParts }
end

function Mod.state()
	return { shown = st.shown == true, open = st.open == true, aspect = st.aspect, frame = st.frame, media = st.media, sheet = st.sheetOn }
end

function Mod.init(c)
	if st.alive then
		Mod.destroy()
	end
	ctx = c
	local UI, Root = c.UI, c.Root
	st = { alive = true, conns = {}, ids = {}, shown = false, open = false, tk = 0, moving = false, loadTk = 0, aspect = 1, mediaParts = {}, mediaCorners = {}, labels = {}, frame = -1, t = 0 }
	local b = UI.button(Root, {
		Name = "StickerIsland",
		BackgroundColor3 = black(),
		BackgroundTransparency = 0,
		Size = UDim2.fromOffset(30, 30),
		ZIndex = Mod.Z,
		Visible = false,
		Text = "",
	})
	st.bubble = b
	st.corner = UI.new("UICorner", { CornerRadius = UDim.new(0, 15) }, b)
	st.stroke = UI.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Transparency = 0.6 }, b)
	st.pop = UI.new("UIScale", { Name = "Pop", Scale = 1 }, b)
	st.holder = UI.new("Frame", {
		Name = "Media",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, b)
	st.catcher = UI.button(Root, { Name = "StickerCatcher", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = Mod.Z_CATCH, Text = "" })
	st.conns[#st.conns + 1] = b.Activated:Connect(Mod.tap)
	st.conns[#st.conns + 1] = st.catcher.Activated:Connect(function()
		Mod.close()
	end)
	st.conns[#st.conns + 1] = c.Pill.frame.Activated:Connect(function()
		Mod.close()
	end)
	local RS = c.RunService
	if RS and RS.Heartbeat then
		st.conns[#st.conns + 1] = RS.Heartbeat:Connect(Mod.step)
	end
	if c.HAS_FS and c.FS and c.FS.folder then
		pcall(c.FS.folder, Mod.ownDir())
	end
	if c.view and c.Ctl then
		Mod.settings(c.view, c.order or 39)
	end
	Mod.reload(true)
	return Mod
end

function Mod.destroy()
	if not st.alive then
		return
	end
	st.alive = false
	for _, conn in ipairs(st.conns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	clearMedia()
	for _, o in ipairs({ st.bubble, st.catcher }) do
		pcall(function()
			o:Destroy()
		end)
	end
	st.conns = {}
end

return Mod
