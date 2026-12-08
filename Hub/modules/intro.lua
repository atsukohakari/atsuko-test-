local Mod = {}

Mod.TAB = "Intro"
Mod.TABS = { "Pink", "Cyan" }
Mod.FILES = { "pink.png", "cyan.png" }
Mod.SIZES = { 26, 30, 34, 38, 42, 46, 52 }
Mod.ROWS = { 1, 2, 6 }
Mod.PREVIEW_H = 160
Mod.WELCOME = "Thank you for using my script! <3"

local ctx
local st = { alive = false }

local function copy(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = v
	end
	return out
end

local function Ld()
	return ctx and ctx.Core and ctx.Core.Loading
end

local function keyAt(s)
	local file = Mod.FILES[s]
	return file and Ld().keyOf(file) or nil
end

local function spotOf(s)
	local key = keyAt(s)
	return key and st.spots[key] or nil
end

local function fmt(n, rot)
	local A = ctx.Core and ctx.Core.Align
	if A and A.fmt then
		return A.fmt(n, rot)
	end
	return tostring(n)
end

function Mod.text()
	local out = {}
	for i = 1, #Mod.FILES do
		local sp = spotOf(i)
		local v = sp.v
		out[#out + 1] = string.format("%s halo: move %s, %s / turn %s / size %s", Mod.TABS[i], fmt(v[1]), fmt(v[2]), fmt(v[6], true), tostring(sp.size))
	end
	return table.concat(out, "\n")
end

local function showImage()
	local p = st.preview
	if not p then
		return
	end
	local file = Mod.FILES[st.cur]
	st.imgTk = (st.imgTk or 0) + 1
	local my = st.imgTk
	task.spawn(function()
		local id = Ld().haloImage(file)
		if st.alive and st.imgTk == my and st.preview == p then
			p.halo.Image = id or ""
			p.halo.Visible = id ~= nil
		end
	end)
end

function Mod.paint()
	if not st.alive then
		return
	end
	if st.preview and st.shownFile ~= Mod.FILES[st.cur] then
		st.shownFile = Mod.FILES[st.cur]
		showImage()
	end
	if st.pick then
		pcall(st.pick.render, true)
	end
end

local function makeApi()
	local a = { version = 1, title = "Intro halo", tabs = Mod.TABS, file = Ld().SPOT_FILE, dirty = false, open = false, hint = "Line up the halo, then Save", optTitle = "Halo", optsSaved = false }
	local watchers = {}
	local sizes = {}
	for i, n in ipairs(Mod.SIZES) do
		sizes[i] = { n, tostring(n) }
	end
	a.optList = { { "size", "Size", "choice", sizes } }
	function a.alive()
		return st.alive and st.aligning == true
	end
	function a.focus(s)
		if Mod.TABS[s] then
			st.cur = s
			Mod.paint()
		end
	end
	function a.rows()
		return Mod.ROWS
	end
	function a.get(s)
		local sp = spotOf(s)
		return sp and copy(sp.v) or nil
	end
	function a.set(s, k, n)
		local sp = spotOf(s)
		n = tonumber(n)
		if not sp or not n or n ~= n or math.abs(n) >= 1e4 then
			return nil
		end
		if k > 3 then
			n = ((n + 180) % 360) - 180
			n = math.floor(n * 10 + 0.5) / 10
		else
			n = math.floor(n * 1000 + 0.5) / 1000
		end
		sp.v[k] = n
		a.dirty = true
		Mod.paint()
		return n
	end
	function a.put(s, vals)
		local sp = spotOf(s)
		if not sp or type(vals) ~= "table" then
			return
		end
		for k = 1, 6 do
			sp.v[k] = tonumber(vals[k]) or 0
		end
		a.dirty = true
		Mod.paint()
	end
	function a.reset(s)
		a.put(s, { 0, 0, 0, 0, 0, 0 })
		local sp = spotOf(s)
		if sp then
			sp.size = Ld().HALO
		end
	end
	function a.save()
		local ok, err = Ld().writeSpots(st.spots)
		if ok then
			a.dirty = false
		end
		return ok, err
	end
	function a.load()
		st.spots = Ld().readSpots()
		a.dirty = false
		Mod.paint()
		for _, f in ipairs(watchers) do
			pcall(f, "load")
		end
		return true
	end
	function a.watch(f)
		watchers[#watchers + 1] = f
		return function()
			for i = #watchers, 1, -1 do
				if watchers[i] == f then
					table.remove(watchers, i)
				end
			end
		end
	end
	function a.found()
		local sp = spotOf(st.cur)
		return tostring(Mod.TABS[st.cur]) .. " halo  ·  size " .. tostring(sp and sp.size or "?")
	end
	function a.opts()
		local sp = spotOf(st.cur)
		return { size = sp and sp.size or nil }
	end
	function a.setOpt(key, v)
		local sp = spotOf(st.cur)
		if key ~= "size" or not sp then
			return
		end
		for _, n in ipairs(Mod.SIZES) do
			if n == v then
				sp.size = n
				a.dirty = true
				Mod.paint()
			end
		end
	end
	return a
end

local function stopAligning()
	if not st.aligning then
		return
	end
	st.aligning = false
	local G = ctx.GENV
	if G and G.AtsukoAlign == st.api then
		G.AtsukoAlign = st.prev
	end
	st.prev = nil
end

function Mod.align()
	local A = ctx.Core and ctx.Core.Align
	local G = ctx.GENV
	if not (A and A.open and G) then
		ctx.notify("Intro", "The Alignment window isn't ready", "info", 3)
		return
	end
	local Win = ctx.Win
	if st.aligning and Win and Win.isOpen and Win.isOpen("align") then
		return
	end
	if Win and Win.isOpen and Win.isOpen("align") then
		Win.close("align")
	end
	if G.AtsukoAlign ~= st.api then
		st.prev = G.AtsukoAlign
	end
	G.AtsukoAlign = st.api
	st.aligning = true
	st.api.open = true
	A.cur = st.cur
	A.open()
end

function Mod.play()
	local names = {}
	for name in pairs((ctx.Core and ctx.Core.mods) or {}) do
		names[#names + 1] = name
	end
	table.sort(names)
	local LP = ctx.LP
	local ok = Ld().demo(function()
		ctx.notify("Welcome " .. tostring(LP and LP.DisplayName or ""), Mod.WELCOME, "ok")
	end, names, Mod.FILES[st.cur], spotOf(st.cur))
	if not ok then
		ctx.notify("Intro", "It's already playing", "info", 2)
	end
	return ok
end

function Mod.copy()
	local text = Mod.text()
	if ctx.copyText then
		ctx.copyText(text, "Intro")
	end
	return text
end

function Mod.step(dt)
	local p = st.preview
	if not (st.alive and p and st.view and st.view.Visible) then
		return
	end
	dt = tonumber(dt) or 0
	st.t = st.t + dt
	if p.gradient then
		p.gradient.Rotation = (p.gradient.Rotation + dt * 360) % 360
	end
	Ld().placeHalo(p.halo, spotOf(st.cur), st.t)
	local ok, cw, sw = pcall(function()
		return st.card.AbsoluteSize.X, st.stage.AbsoluteSize.X
	end)
	if ok and cw and sw and cw > 0 and sw > 0 then
		local natural = sw / math.max(st.fit.Scale, 0.01)
		st.fit.Scale = math.clamp((cw - 12) / natural, 0.4, 1)
	end
end

local function build(v)
	local UI, T, Ctl = ctx.UI, ctx.T or {}, ctx.Ctl
	local L = Ld()
	if ctx.section then
		ctx.section(v, "Intro", 1)
	end
	local card = UI.new("Frame", { Name = "IntroPreview", BackgroundColor3 = T.card, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, Mod.PREVIEW_H), LayoutOrder = 2, ClipsDescendants = true }, v)
	UI.corner(card, 12)
	local stage = UI.new("Frame", { Name = "Stage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(L.W + 40, Mod.PREVIEW_H) }, card)
	st.fit = UI.new("UIScale", { Scale = 1 }, stage)
	local p = L.still(L.draw(stage), 0.38, "dynbar")
	p.island.Position = UDim2.new(0.5, 0, 0.5, 18)
	p.halo.Visible = false
	st.card, st.stage, st.preview = card, stage, p
	local halos = {}
	for i, name in ipairs(Mod.TABS) do
		halos[i] = { i, name }
	end
	st.pick = Ctl.choice(v, 3, "Halo", halos, function()
		return st.cur
	end, function(x)
		st.cur = x
		Mod.paint()
	end)
	st.buttons = Ctl.buttons(v, 4, {
		{ "move-3d", "Align", Mod.align },
		{ "play", "Play", Mod.play },
		{ "copy", "Copy", Mod.copy },
	})
	if Ctl.note then
		Ctl.note(v, 5, "Only you can see this tab for now")
	end
	Mod.paint()
end

function Mod.parts()
	return { view = st.view, preview = st.preview, pick = st.pick, buttons = st.buttons, api = st.api, fit = st.fit }
end

function Mod.state()
	return { alive = st.alive, cur = st.cur, aligning = st.aligning == true, idx = st.idx, spots = st.spots }
end

function Mod.init(c)
	if st.alive then
		Mod.destroy()
	end
	ctx = c
	st = { alive = false, conns = {}, cur = 1, t = 0 }
	local Core = c.Core
	if not (Core and Core.Loading) then
		return Mod
	end
	if c.LP and Core.OWNER_ID and c.LP.UserId ~= Core.OWNER_ID then
		return Mod
	end
	local pg = c.page
	if not (pg and type(pg.tabs) == "table" and type(pg.views) == "table") then
		return Mod
	end
	st.alive = true
	st.spots = Ld().readSpots()
	st.api = makeApi()
	st.idx = #pg.tabs + 1
	pg.tabs[st.idx] = Mod.TAB
	local v = pg.views[st.idx]
	if not v then
		v = c.UI.new("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false,
		}, pg.frame)
		if c.UI.list then
			c.UI.list(v, 6)
		end
		pg.views[st.idx] = v
		st.madeView = true
	end
	st.view = v
	build(v)
	if c.Panel and c.Panel.buildTabs then
		pcall(c.Panel.buildTabs, pg, true)
	end
	if c.Bus and c.Bus.on then
		st.onAlign = function()
			if st.aligning and (not st.api or st.api.open ~= true) then
				stopAligning()
			end
		end
		c.Bus.on("align", st.onAlign)
	end
	local RS = c.RunService
	if not RS then
		pcall(function()
			RS = game:GetService("RunService")
		end)
	end
	if RS and RS.Heartbeat then
		st.conns[#st.conns + 1] = RS.Heartbeat:Connect(Mod.step)
	end
	return Mod
end

function Mod.destroy()
	if not st.alive then
		return
	end
	st.alive = false
	if st.aligning and ctx.Win and ctx.Win.isOpen and ctx.Win.isOpen("align") then
		pcall(ctx.Win.close, "align")
	end
	stopAligning()
	for _, conn in ipairs(st.conns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	if st.onAlign and ctx.Bus and ctx.Bus.off then
		ctx.Bus.off("align", st.onAlign)
	end
	local pg = ctx.page
	if pg and st.idx and pg.tabs[st.idx] == Mod.TAB then
		if pg.tab == st.idx and ctx.Panel and ctx.Panel.setTab then
			pcall(ctx.Panel.setTab, pg, 1)
		end
		pg.tabs[st.idx] = nil
		if ctx.Panel and ctx.Panel.buildTabs then
			pcall(ctx.Panel.buildTabs, pg, true)
		end
	end
	if st.view then
		pcall(function()
			for _, ch in ipairs(st.view:GetChildren()) do
				if ch:IsA("GuiObject") then
					ch:Destroy()
				end
			end
			st.view.Visible = false
			if st.madeView then
				st.view:Destroy()
				pg.views[st.idx] = nil
			end
		end)
	end
end

return Mod
