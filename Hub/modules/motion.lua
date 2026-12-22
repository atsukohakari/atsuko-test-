local Mod = {}

local M = { alive = false }
local ctx

Mod.OPEN = 0.42
Mod.CLOSE = 0.26
Mod.STAGGER = 0.028
Mod.SLIVER = 14
Mod.RECIPES = {
	studio = { win = "folio", items = "slide" },
	wing = { dock = "bloom", card = "tile", head = "left", tools = "right", items = "pop", cardDelay = 0.08 },
	skyline = { dock = "bottom", card = "bottom", head = "bottom", tools = "bottom", items = "wave", cardDelay = 0.045 },
	tiles = { win = "grow", items = "pop" },
	pocket = { win = "spring", items = "pop" },
	drawers = { dock = "left", card = "left", head = "left", tools = "left", cardDelay = 0.03 },
	strip = { dock = "unfold", card = "left", head = "left", tools = "left", items = "pop", cardDelay = 0.08 },
	island = { dock = "island", card = "top", head = "top", tools = "top", items = "pop", cardDelay = 0.06 },
	radial = { dock = "bloom", card = "right", head = "right", tools = "right", items = "pop", cardDelay = 0.08 },
	shade = { dock = "top", card = "top", head = "top", tools = "top", cardDelay = 0.05 },
	deck = { dock = "bottom", card = "deal", head = "right", tools = "right", items = "pop", cardDelay = 0.04 },
	pause = { dock = "left", card = "right", head = "right", tools = "right", items = "words", cardDelay = 0.06 },
	carousel = { dock = "bottom", card = "bottom", head = "top", tools = "top", items = "slide", cardDelay = 0.06 },
}

local function tween(o, t, props, style, dir)
	return ctx.UI.tween(o, t, props, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
end

local function later(t, f)
	if t <= 0 then
		f()
		return
	end
	task.delay(t / math.max(0.5, ctx.S.animSpeed or 1), f)
end

function Mod.recipe()
	if not M.alive then
		return nil
	end
	local Core, S = ctx.Core, ctx.S
	if not S.animations then
		return nil
	end
	local shape = Core.designShape()
	if not shape.isPhone and not shape.style then
		return nil
	end
	return Mod.RECIPES[Core.designTrial or S.uiDesign]
end

function Mod.cardOff(dir)
	local P, L, Core = ctx.P, ctx.L, ctx.Core
	local hx, hy = P.holder.Position.X.Offset, P.holder.Position.Y.Offset
	local w, h = P.card.Size.X.Offset, P.card.Size.Y.Offset
	if dir == "tile" then
		return UDim2.fromOffset(4 - math.floor(w * 0.28), 4 + math.floor(h * 0.28))
	end
	if dir == "left" then
		return UDim2.fromOffset(-(Core.stageX + hx + w + 40), 4)
	elseif dir == "right" or dir == "deal" then
		return UDim2.fromOffset(L.W - (Core.stageX + hx) + 40, dir == "deal" and 34 or 4)
	elseif dir == "top" then
		return UDim2.fromOffset(4, -(Core.stageY + hy + h + 40))
	elseif dir == "bottom" then
		return UDim2.fromOffset(4, L.H - (Core.stageY + hy) + 40)
	end
	return UDim2.fromOffset(4, 4)
end

function Mod.headOff(dir)
	local Head, L, Core = ctx.Head, ctx.L, ctx.Core
	local f = Head.frame
	local w, h = f.Size.X.Offset, f.Size.Y.Offset
	local x, y = Head.x, Head.y
	if dir == "left" then
		return UDim2.fromOffset(-(Core.stageX + w + 40), y)
	elseif dir == "right" then
		return UDim2.fromOffset(L.W - Core.stageX + 40, y)
	elseif dir == "top" then
		return UDim2.fromOffset(x, -(Core.stageY + h + 40))
	elseif dir == "bottom" then
		return UDim2.fromOffset(x, L.H - Core.stageY + 40)
	end
	return UDim2.fromOffset(x, y)
end

function Mod.toolsOff(dir)
	local Tools, L, Core, Shell = ctx.Tools, ctx.L, ctx.Core, ctx.Shell
	local pos = Tools.pos or Tools.frame.Position
	local w = math.max(Shell.toolsW or 0, 120)
	if dir == "left" then
		return UDim2.fromOffset(-(Core.stageX + 40), pos.Y.Offset)
	elseif dir == "right" then
		return UDim2.fromOffset(L.W - Core.stageX + w + 40, pos.Y.Offset)
	elseif dir == "top" then
		return UDim2.fromOffset(pos.X.Offset, -(Core.stageY + 90))
	elseif dir == "bottom" then
		return UDim2.fromOffset(pos.X.Offset, L.H - Core.stageY + 40)
	end
	return pos
end

function Mod.dockRect()
	local Dock, L = ctx.Dock, ctx.L
	local pos, ap = Dock.posOn or Dock.frame.Position, Dock.frame.AnchorPoint
	local w = Dock.w or Dock.frame.Size.X.Offset
	local h = Dock.h or Dock.frame.Size.Y.Offset
	local x = pos.X.Scale * L.W + pos.X.Offset - ap.X * w
	local y = pos.Y.Scale * L.H + pos.Y.Offset - ap.Y * h
	return x, y, w, h
end

function Mod.dockOff(dir)
	local Dock, L = ctx.Dock, ctx.L
	local x, y, w, h = Mod.dockRect()
	local on = Dock.posOn or Dock.frame.Position
	if dir == "left" then
		return on + UDim2.fromOffset(-(x + w + 40), 0)
	elseif dir == "right" then
		return on + UDim2.fromOffset(L.W - x + 40, 0)
	elseif dir == "top" then
		return on + UDim2.fromOffset(0, -(y + h + 40))
	elseif dir == "bottom" then
		return on + UDim2.fromOffset(0, L.H - y + 40)
	end
	return on
end

local function dockScale()
	local Dock = ctx.Dock
	if not M.scale or M.scale.Parent ~= Dock.frame then
		M.scale = ctx.UI.new("UIScale", {}, Dock.frame)
	end
	return M.scale
end

local function cardScale()
	local P = ctx.P
	if not M.card or M.card.Parent ~= P.card then
		M.card = ctx.UI.new("UIScale", {}, P.card)
	end
	return M.card
end

local function ids()
	local Dock, list = ctx.Dock, {}
	for _, id in ipairs(Dock.order) do
		local ref = Dock.items[id]
		if ref and ref.btn and ref.btn.Visible ~= false then
			list[#list + 1] = ref
		end
	end
	return list
end

function Mod.items(kind, tk, wait)
	local Dock = ctx.Dock
	local list = ids()
	for i, ref in ipairs(list) do
		local d = (wait or 0.08) + i * Mod.STAGGER
		if kind == "wave" then
			local goal = ref.btn.Position
			ref.btn.Position = goal + UDim2.fromOffset(0, 42)
			later(0.06 + math.abs(i - (#list + 1) / 2) * 0.025, function()
				if Dock.token == tk then tween(ref.btn, 0.32, { Position = goal }, Enum.EasingStyle.Back) end
			end)
		elseif kind == "pop" then
			ref.scale.Scale = 0.3
			later(d, function()
				if Dock.token == tk then
					tween(ref.scale, 0.38, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end)
		elseif kind == "slide" or kind == "words" then
			local goal = ref.btn.Position
			ref.btn.Position = goal + (kind == "slide" and UDim2.fromOffset(90, 0) or UDim2.fromOffset(-70, 0))
			later(d, function()
				if Dock.token == tk then
					tween(ref.btn, 0.4, { Position = goal })
				end
			end)
		end
	end
end

local function settle(Dock)
	if M.scale then
		M.scale.Scale = 1
	end
	if M.anchor then
		Dock.frame.AnchorPoint = M.anchor
		M.anchor = nil
	end
end

function Mod.dock(on, was, tk)
	local r = Mod.recipe()
	if not r or not r.dock then
		return false
	end
	local Dock = ctx.Dock
	local style = r.dock
	Dock.moving = true
	local function finish()
		if Dock.token ~= tk then
			return
		end
		Dock.moving = false
		settle(Dock)
		if on then
			Dock.frame.Position = Dock.posOn or Dock.frame.Position
			Dock.frame.Size = UDim2.fromOffset(Dock.w or Dock.frame.Size.X.Offset, Dock.h or Dock.frame.Size.Y.Offset)
		else
			Dock.frame.Visible = false
			for _, ref in pairs(Dock.items) do
				ref.scale.Scale = 1
			end
		end
	end
	local x, y, w, h = Mod.dockRect()
	if on then
		Dock.frame.Visible = true
		if was then
			ctx.UI.done(tween(Dock.frame, Mod.OPEN, { Position = Dock.posOn }), finish)
			return true
		end
		local tw
		if style == "unfold" then
			Dock.frame.Size = UDim2.fromOffset(Mod.SLIVER, h)
			Dock.frame.Position = UDim2.new(0, 0, Dock.posOn.Y.Scale, Dock.posOn.Y.Offset)
			tw = tween(Dock.frame, 0.46, { Size = UDim2.fromOffset(w, h), Position = Dock.posOn }, Enum.EasingStyle.Back)
		elseif style == "island" then
			local sc = dockScale()
			sc.Scale = 0.2
			Dock.frame.Position = UDim2.new(0.5, 0, 0, 8)
			tween(sc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			tw = tween(Dock.frame, 0.46, { Position = Dock.posOn })
		elseif style == "bloom" then
			local sc = dockScale()
			M.anchor = M.anchor or Dock.frame.AnchorPoint
			Dock.frame.AnchorPoint = Vector2.new(0.5, 0.5)
			Dock.frame.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
			sc.Scale = 0.15
			tw = tween(sc, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			Dock.frame.Position = Mod.dockOff(style)
			tw = tween(Dock.frame, Mod.OPEN, { Position = Dock.posOn })
		end
		ctx.UI.done(tw, finish)
		if r.items then
			Mod.items(r.items, tk, style == "bloom" and 0.12 or 0.06)
		end
		return true
	end
	local tw
	if style == "unfold" then
		tw = tween(Dock.frame, Mod.CLOSE, { Size = UDim2.fromOffset(Mod.SLIVER, h), Position = UDim2.new(0, 0, Dock.posOn.Y.Scale, Dock.posOn.Y.Offset) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	elseif style == "island" then
		tween(dockScale(), Mod.CLOSE, { Scale = 0.2 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		tw = tween(Dock.frame, Mod.CLOSE, { Position = UDim2.new(0.5, 0, 0, 8) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	elseif style == "bloom" then
		M.anchor = M.anchor or Dock.frame.AnchorPoint
		Dock.frame.AnchorPoint = Vector2.new(0.5, 0.5)
		Dock.frame.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
		tw = tween(dockScale(), Mod.CLOSE, { Scale = 0.15 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	else
		tw = tween(Dock.frame, Mod.CLOSE, { Position = Mod.dockOff(style) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	end
	ctx.UI.done(tw, finish)
	return true
end

function Mod.show()
	local r = Mod.recipe()
	if not r or not r.card then
		return false
	end
	local P, Head, Tools, Panel, Aside, Shell = ctx.P, ctx.Head, ctx.Tools, ctx.Panel, ctx.Aside, ctx.Shell
	local tk = Panel.token
	local keepOff = Aside.open and Shell.narrow
	P.card.Position = Mod.cardOff(r.card)
	if r.card == "tile" and not keepOff then
		cardScale().Scale = 0.44
	elseif r.card == "deal" then
		cardScale().Scale = 0.86
	elseif M.card then
		M.card.Scale = 1
	end
	Head.frame.Position = Mod.headOff(r.head)
	Head.frame.Visible = true
	Tools.frame.Position = Mod.toolsOff(r.tools)
	Tools.frame.Visible = true
	local wait = r.cardDelay or 0
	local run = M.run
	local function alive()
		return Panel.token == tk and Panel.open and M.run == run
	end
	later(wait, function()
		if not alive() then
			return
		end
		if not keepOff then
			if r.card == "tile" then
				tween(P.card, 0.38, { Position = UDim2.fromOffset(4, 4) })
				tween(cardScale(), 0.42, { Scale = 1 }, Enum.EasingStyle.Back)
			elseif r.card == "deal" then
				tween(P.card, 0.5, { Position = UDim2.fromOffset(4, 4) })
				tween(cardScale(), 0.55, { Scale = 1 }, Enum.EasingStyle.Back)
			else
				tween(P.card, Mod.OPEN + 0.04, { Position = UDim2.fromOffset(4, 4) })
			end
		end
	end)
	later(wait + 0.03, function()
		if alive() then
			tween(Head.frame, Mod.OPEN, { Position = UDim2.fromOffset(Head.x, Head.y) })
		end
	end)
	later(wait + 0.05, function()
		if alive() then
			tween(Tools.frame, Mod.OPEN, { Position = Tools.pos or Tools.frame.Position })
		end
	end)
	return true
end

function Mod.hide(tk)
	local r = Mod.recipe()
	if not r or not r.card then
		return false
	end
	local P, Head, Tools, Panel = ctx.P, ctx.Head, ctx.Tools, ctx.Panel
	local away = r.card == "deal" and "right" or r.card
	local tw = tween(P.card, Mod.CLOSE, { Position = Mod.cardOff(away) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	if r.card == "tile" then
		tween(cardScale(), Mod.CLOSE, { Scale = 0.44 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	elseif r.card == "deal" then
		tween(cardScale(), Mod.CLOSE, { Scale = 0.9 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	end
	ctx.UI.done(tw, function()
		if M.card and not Panel.open then
			M.card.Scale = 1
		end
		if Panel.token == tk then
			P.holder.Visible = false
		end
	end)
	local off = Mod.toolsOff(r.tools)
	Tools.posOff = off
	ctx.UI.done(tween(Head.frame, Mod.CLOSE, { Position = Mod.headOff(r.head) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In), function()
		if Panel.token == tk then
			Head.frame.Visible = false
		end
	end)
	ctx.UI.done(tween(Tools.frame, Mod.CLOSE, { Position = off }, Enum.EasingStyle.Quint, Enum.EasingDirection.In), function()
		if Panel.token == tk then
			Tools.frame.Visible = false
		end
	end)
	return true
end

function Mod.winStart(r)
	local Core, Shell, L = ctx.Core, ctx.Shell, ctx.L
	if r.win == "folio" then
		return UDim2.new(0.5, Core.stageX + math.floor(L.W * 0.16), 0.5, Core.stageY + 16), 0.72
	end
	local res = Shell.edgeRes
	local wr = Shell.winRect
	if not (res and res.position and wr) then
		return nil
	end
	local s0 = r.win == "spring" and 0.12 or 0.25
	local cx, cy = L.W / 2, L.H / 2
	local wx, wy = wr.x + wr.w / 2, wr.y + wr.h / 2
	local ox = res.position.x - cx - (wx - cx) * s0
	local oy = res.position.y - cy - (wy - cy) * s0
	return UDim2.new(0.5, ox, 0.5, oy), s0
end

function Mod.showWindow()
	local r = Mod.recipe()
	if not r or not r.win then
		return false
	end
	local Core, Dock = ctx.Core, ctx.Dock
	local from, s0 = Mod.winStart(r)
	if not from then
		return false
	end
	local home = UDim2.new(0.5, Core.stageX, 0.5, Core.stageY)
	Core.Stage.Position = from
	Core.stageScale.Scale = s0
	local spring = r.win == "spring"
	tween(Core.Stage, spring and 0.5 or 0.46, { Position = home }, spring and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)
	tween(Core.stageScale, spring and 0.5 or 0.46, { Scale = 1 }, spring and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)
	if r.items then
		Mod.items(r.items, Dock.token, 0.14)
	end
	return true
end

function Mod.hideWindow(done)
	local r = Mod.recipe()
	if not r or not r.win then
		return false
	end
	local Core = ctx.Core
	local to, s0 = Mod.winStart(r)
	if not to then
		return false
	end
	tween(Core.Stage, Mod.CLOSE - 0.02, { Position = to }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	local tw = tween(Core.stageScale, Mod.CLOSE - 0.02, { Scale = s0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	ctx.UI.done(tw, function()
		done()
		Mod.home()
	end)
	return true
end

function Mod.home()
	local Core, Panel = ctx.Core, ctx.Panel
	if Panel.open then
		return
	end
	Core.Stage.Position = UDim2.new(0.5, Core.stageX, 0.5, Core.stageY)
	Core.stageScale.Scale = 1
end

function Mod.interrupt()
	M.run = (M.run or 0) + 1
	local Dock, Core, UI = ctx.Dock, ctx.Core, ctx.UI
	Dock.token += 1
	Dock.moving = false
	settle(Dock)
	if M.scale then UI.tween(M.scale, 0, { Scale = 1 }) end
	if M.card then UI.tween(M.card, 0, { Scale = 1 }) end
	for _, ref in pairs(Dock.items) do
		UI.tween(ref.scale, 0, { Scale = 1 })
	end
	UI.tween(Dock.frame, 0, { Position = Dock.frame.Position, Size = Dock.frame.Size })
	UI.tween(Core.stageScale, 0, { Scale = 1 })
	UI.tween(Core.Stage, 0, { Position = UDim2.new(0.5, Core.stageX, 0.5, Core.stageY) })
end

function Mod.reset()
	if not ctx then
		return
	end
	local Dock, Panel = ctx.Dock, ctx.Panel
	if M.card and not Panel.open then
		M.card.Scale = 1
	end
	if not Dock.moving then
		settle(Dock)
	end
	Mod.home()
end

function Mod.deckWait(on)
	if on and Mod.recipe() then
		return 0.24
	end
	return 0
end

function Mod.init(c)
	ctx = c
	M.alive = true
	ctx.Core.Motion = Mod
	return Mod
end

function Mod.destroy()
	M.alive = false
	if ctx and ctx.Core and ctx.Core.Motion == Mod then
		ctx.Core.Motion = nil
	end
	for _, k in ipairs({ "scale", "card" }) do
		if M[k] then
			pcall(function()
				M[k]:Destroy()
			end)
			M[k] = nil
		end
	end
end

return Mod
