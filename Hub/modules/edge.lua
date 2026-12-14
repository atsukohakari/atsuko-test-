local Module = {}

local M = { alive = false, conns = {}, tk = 0 }

Module.THICK = 38
Module.LONG = 66
Module.PEEK = 26
Module.GLIDE = 0.35
Module.FADE = 0.25

Module.CHEVRON = {
	left = { shown = "chevron-left", hidden = "chevron-right" },
	right = { shown = "chevron-right", hidden = "chevron-left" },
	top = { shown = "chevron-up", hidden = "chevron-down" },
	bottom = { shown = "chevron-down", hidden = "chevron-up" },
}

Module.ICON = {
	["chevron-left"] = { name = "chevron-left", rotation = 0 },
	["chevron-right"] = { name = "chevron-right", rotation = 0 },
	["chevron-down"] = { name = "chevron-down", rotation = 0 },
	["chevron-up"] = { name = "chevron-down", rotation = 180 },
}

Module.RESERVED = {
	top = { low = 110, high = 20 },
	bottom = { low = 170, high = 150 },
	left = { low = 70, high = 170 },
	right = { low = 20, high = 150 },
}

local VALID = { left = true, right = true, top = true, bottom = true }

Module.OPENERS = {
	tab = { w = 14, h = 76, radius = 7, at = "left" },
	dot = { w = 48, h = 48, radius = 24, icon = "picture-in-picture-2", at = "bl" },
	grid = { w = 44, h = 44, radius = 12, icon = "layout-grid", at = "tl" },
	pause = { w = 44, h = 44, radius = 12, icon = "pause", at = "tl" },
	orb = { w = 52, h = 52, radius = 26, icon = "orbit", at = "br" },
	deck = { w = 48, h = 48, radius = 14, icon = "layers", at = "br" },
	pull = { w = 64, h = 14, radius = 7, at = "top" },
	row = { w = 72, h = 12, radius = 6, at = "bottom" },
	grid_p = { w = 56, h = 56, radius = 16, icon = "layout-grid", at = "rmid" },
	tab_p = { w = 22, h = 104, radius = 11, at = "lmid" },
	dot_p = { w = 56, h = 56, radius = 28, icon = "picture-in-picture-2", at = "rmid" },
	sliver = { w = 14, h = 132, radius = 7, at = "lmid" },
	orb_p = { w = 60, h = 60, radius = 30, icon = "orbit", at = "rmid" },
	pull_p = { w = 104, h = 30, radius = 15, icon = "chevron-down", at = "under" },
	deck_p = { w = 56, h = 56, radius = 16, icon = "layers", at = "rmid" },
	pause_p = { w = 44, h = 44, radius = 22, icon = "pause", at = "tbar", skin = "roblox", points = true },
	row_p = { w = 124, h = 32, radius = 16, icon = "chevron-up", at = "low" },
}
Module.PHONE = { top = 66, right = 12, stick = 230, jump = 210, bar = 256, barNoVoice = 212, barTop = 12, gap = 8 }
Module.SKIN = { rgb = { 0, 0, 0 }, alpha = 0.3, icon = 24 }

function Module.topbar(gs)
	if not gs then
		return nil
	end
	local ok, r = pcall(function()
		return gs.TopbarInset
	end)
	if not ok or r == nil or (typeof and typeof(r) ~= "Rect") then
		return nil
	end
	local w, h = r.Max.X - r.Min.X, r.Max.Y - r.Min.Y
	if w <= 0 or h <= 0 then
		return nil
	end
	return { x = r.Min.X, y = r.Min.Y, w = w, h = h }
end
Module.MARGIN = 16
Module.HIDDEN = { strip = true, island = true }

function Module.edgeFor(layoutMode, dockPos)
	if layoutMode == "sidebar" then
		return "left"
	end
	if layoutMode == "window" then
		if dockPos == "left" then
			return "left"
		end
		return "right"
	end
	if VALID[dockPos] then
		return dockPos
	end
	return "bottom"
end

local function clamp(v, lo, hi)
	if hi < lo then
		return (lo + hi) / 2
	end
	return math.max(lo, math.min(hi, v))
end

Module.BAR_SIDE = {
	top = { "top", 0.5 },
	left = { "top", 0 },
	right = { "top", 1 },
	bottom = { "bottom", 0.5 },
	bottomleft = { "bottom", 0 },
	bottomright = { "bottom", 1 },
}

function Module.place(layoutMode, dockPos, barPos, hidden, viewport, safeInsets, opts)
	opts = opts or {}
	safeInsets = safeInsets or {}
	local W, H = viewport.w, viewport.h
	local edge = Module.edgeFor(layoutMode, dockPos)
	local vertical = edge == "left" or edge == "right"
	local w = vertical and Module.THICK or Module.LONG
	local h = vertical and Module.LONG or Module.THICK
	local res = Module.RESERVED[edge]
	local insetLow, insetHigh
	if vertical then
		insetLow, insetHigh = safeInsets.t or 0, safeInsets.b or 0
	else
		insetLow, insetHigh = safeInsets.l or 0, safeInsets.r or 0
	end
	local length = vertical and H or W
	local half = Module.LONG / 2
	local lo = math.max(insetLow, res.low) + half + 4
	local hi = length - math.max(insetHigh, res.high) - half - 4
	local along
	if opts.dock then
		if vertical then
			along = opts.dock.y + opts.dock.h / 2
		else
			along = opts.dock.x + opts.dock.w / 2
		end
	else
		along = length / 2
	end
	if vertical then
		along = along + (opts.along or 0)
	end
	local bar = Module.BAR_SIDE[barPos]
	if not vertical and bar and bar[1] == edge then
		local pw = opts.pillW or 340
		local p1 = (bar[2] == 0 and 12) or (bar[2] == 1 and W - 12 - pw) or (W / 2 - pw / 2)
		local p2 = p1 + pw
		if along + half + 8 > p1 and along - half - 8 < p2 then
			local right = p2 + half + 16
			local left = p1 - half - 16
			if right <= hi then
				along = right
			elseif left >= lo then
				along = left
			else
				along = right
			end
		end
	end
	along = clamp(along, lo, hi)
	local cx, cy, ox, oy, ix, iy
	local P = Module.PEEK
	if edge == "left" then
		cx, cy = P - w / 2, along
		ox, oy = -w / 2 - 12, along
		ix, iy = w - P / 2, h / 2
	elseif edge == "right" then
		cx, cy = W - P + w / 2, along
		ox, oy = W + w / 2 + 12, along
		ix, iy = P / 2, h / 2
	elseif edge == "top" then
		cx, cy = along, P - h / 2
		ox, oy = along, -h / 2 - 12
		ix, iy = w / 2, h - P / 2
	else
		cx, cy = along, H - P + h / 2
		ox, oy = along, H + h / 2 + 12
		ix, iy = w / 2, P / 2
	end
	local chevron = Module.CHEVRON[edge][hidden and "hidden" or "shown"]
	local icon = Module.ICON[chevron]
	return {
		edge = edge,
		anchor = { x = 0.5, y = 0.5 },
		position = { x = cx, y = cy },
		offPosition = { x = ox, y = oy },
		size = { w = w, h = h },
		chevron = chevron,
		icon = icon.name,
		rotation = icon.rotation,
		iconPosition = { x = ix, y = iy },
		along = along,
	}
end

function Module.opener(kind, viewport, along, topInset, bar)
	local base = Module.OPENERS[kind]
	if not base then
		return nil
	end
	local W, H, m = viewport.w, viewport.h, Module.MARGIN
	local s = viewport.s or 1
	local top = topInset or 0
	local ph = Module.PHONE
	local o = base
	if base.points then
		local size = (bar and bar.h < 50) and 32 or base.w
		o = { w = size / s, h = size / s, radius = size / 2 / s, icon = base.icon, at = base.at, skin = base.skin }
	end
	local reserve = ph.top
	if bar then
		reserve = math.max(reserve, (bar.y + bar.h + 8) / s)
	end
	local x, y, ox, oy
	if o.at == "rmid" then
		x = W - ph.right - o.w / 2
		y = clamp(H * 0.34 + (along or 0), reserve + o.h / 2 + 6, H - ph.jump - o.h / 2)
		ox, oy = W + o.w, y
	elseif o.at == "lmid" then
		x = o.w / 2
		y = clamp(H * 0.36 + (along or 0), reserve + o.h / 2 + 6, H - ph.stick - o.h / 2)
		ox, oy = -o.w, y
	elseif o.at == "tbar" then
		local size = o.h * s
		local left, topPt = viewport.voice == false and ph.barNoVoice or ph.bar, ph.barTop
		if bar then
			left = bar.x + ph.gap
			topPt = math.max(4, bar.y + bar.h - size - 2)
		end
		x, y = left / s + o.w / 2, (topPt + size / 2) / s
		ox, oy = x, -o.h
	elseif o.at == "under" then
		x, y = W / 2, top + 10 + o.h / 2
		ox, oy = x, -o.h
	elseif o.at == "low" then
		x, y = W / 2, H - 10 - o.h / 2
		ox, oy = x, H + o.h
	elseif o.at == "left" then
		y = clamp(H / 2 + (along or 0), o.h / 2 + 8, H - o.h / 2 - 8)
		x, ox, oy = o.w / 2, -o.w, y
	elseif o.at == "bl" then
		x, y = m + o.w / 2, H - m - o.h / 2
		ox, oy = x, H + o.h
	elseif o.at == "br" then
		x, y = W - m - o.w / 2, H - m - o.h / 2
		ox, oy = x, H + o.h
	elseif o.at == "tl" then
		x, y = m + o.w / 2, top + m + o.h / 2
		ox, oy = -o.w, y
	elseif o.at == "top" then
		x, y = W / 2, top + 6 + o.h / 2
		ox, oy = x, -o.h
	else
		x, y = W / 2, H - 6 - o.h / 2
		ox, oy = x, H + o.h
	end
	return {
		edge = o.at,
		kind = kind,
		anchor = { x = 0.5, y = 0.5 },
		position = { x = x, y = y },
		offPosition = { x = ox, y = oy },
		size = { w = o.w, h = o.h },
		radius = o.radius,
		icon = o.icon,
		rotation = 0,
		iconPosition = { x = o.w / 2, y = o.h / 2 },
		skin = o.skin,
		iconSize = o.skin and (Module.SKIN.icon / s) or nil,
		along = (o.at == "left" or o.at == "lmid" or o.at == "rmid") and y or x,
	}
end

function Module.init(ctx)
	if M.alive then
		Module.destroy()
	end
	M.alive = true
	M.ctx = ctx
	local Core, UI, S, L, Bus, Panel, HUB, Pill, Shell = ctx.Core, ctx.UI, ctx.S, ctx.L, ctx.Bus, ctx.Panel, ctx.HUB, ctx.Pill, ctx.Shell
	local Edge, EdgeIcon = ctx.Edge, ctx.EdgeIcon
	local skin, skinIcon
	if UI.new and UI.icon then
		skin = UI.new("Frame", { Name = "RobloxSkin", BackgroundColor3 = Color3.fromRGB(Module.SKIN.rgb[1], Module.SKIN.rgb[2], Module.SKIN.rgb[3]), BackgroundTransparency = Module.SKIN.alpha, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = Edge.ZIndex + 1 }, Edge)
		UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, skin)
		skinIcon = UI.icon("pause", Module.SKIN.icon, Color3.new(1, 1, 1), skin, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = Edge.ZIndex + 2 })
		M.skin = skin
	end

	local function dockRect()
		local Dock = ctx.Dock
		if not Dock or not Dock.frame or not Dock.posOn then
			return nil
		end
		if S.layout == "window" then
			return nil
		end
		local sz, pos, ap = Dock.frame.Size, Dock.posOn, Dock.frame.AnchorPoint
		local w = sz.X.Offset + sz.X.Scale * L.W
		local h = sz.Y.Offset + sz.Y.Scale * L.H
		local x = pos.X.Scale * L.W + pos.X.Offset - ap.X * w
		local y = pos.Y.Scale * L.H + pos.Y.Offset - ap.Y * h
		return { x = x, y = y, w = w, h = h }
	end

	function Module.update(animate)
		if not M.alive then
			return
		end
		local touch = Core.mobile()
		local hubShown = Panel.mode ~= nil and Panel.mode ~= "closed"
		local mode = Shell.mode or S.layout
		local pillW = math.max(Pill.frame.Size.X.Offset, 340)
		local moved = Core.moved("edge")
		local shape = Core.designShape and Core.designShape() or {}
		local opener = shape.opener
		local topInset = (S.statsBar and not HUB.hidden and S.barPos == "top") and 40 or 0
		local res = Module.opener(opener, { w = L.W, h = L.H, s = L.scale or 1, voice = M.voice }, moved.Y.Offset, topInset, Module.topbar(ctx.GuiService))
			or Module.place(mode, Core.dockSpot and Core.dockSpot() or S.dockPos, S.barPos, not hubShown, { w = L.W, h = L.H }, { l = 0, t = 0, r = 0, b = 0 }, {
				dock = dockRect(),
				pillW = pillW,
				along = moved.Y.Offset,
			})
		Shell.edgeRes = res
		local showIt = (res.kind ~= nil or touch) and not Module.HIDDEN[opener]
		local visible = showIt and not HUB.hidden and not hubShown
		local goal = visible and res.position or res.offPosition
		local time = (animate and S.animations) and Module.GLIDE or 0
		if not visible then
			time = (animate and S.animations) and Module.FADE or 0
		end
		M.tk += 1
		local tk = M.tk
		Edge.AnchorPoint = Vector2.new(0.5, 0.5)
		if visible then
			Edge.Visible = true
		end
		if Core.edgeCorner then
			Core.edgeCorner.CornerRadius = UDim.new(0, res.radius or 14)
		end
		local rbx = res.skin == "roblox" and skin ~= nil
		if skin then
			skin.Visible = rbx
		end
		Edge.BackgroundTransparency = rbx and 1 or S.opacity
		if Core.edgeStroke then
			Core.edgeStroke.Enabled = not rbx
		end
		if rbx then
			UI.setIcon(skinIcon, res.icon)
			skinIcon.Size = UDim2.fromOffset(res.iconSize, res.iconSize)
		end
		EdgeIcon.Visible = res.icon ~= nil and not rbx
		if res.icon then
			UI.setIcon(EdgeIcon, res.icon)
		end
		EdgeIcon.Rotation = res.rotation
		EdgeIcon.Position = UDim2.fromOffset(res.iconPosition.x, res.iconPosition.y)
		Shell.edgeOn = UDim2.fromOffset(res.position.x, res.position.y)
		Shell.edgeOff = UDim2.fromOffset(res.offPosition.x, res.offPosition.y)
		local tw = UI.tween(Edge, time, {
			Position = UDim2.fromOffset(goal.x, goal.y),
			Size = UDim2.fromOffset(res.size.w, res.size.h),
		}, Enum.EasingStyle.Quint)
		if not visible then
			UI.done(tw, function()
				if M.tk == tk then
					Edge.Visible = false
				end
			end)
		end
	end

	Core.edgeUpdate = Module.update

	local function onMode()
		Module.update(true)
	end
	Bus.on("inputmode", onMode)
	M.bus = onMode
	task.spawn(function()
		local ok, on = pcall(function()
			local vc = game:GetService("VoiceChatService")
			return vc:IsVoiceEnabledForUserIdAsync(ctx.LP.UserId)
		end)
		if ok and type(on) == "boolean" and M.alive then
			M.voice = on
			Module.update(false)
		end
	end)
	if ctx.GuiService then
		pcall(function()
			M.barConn = ctx.GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
				Module.update(false)
			end)
		end)
	end
	Module.update(false)
	return Module
end

function Module.destroy()
	if not M.alive then
		return
	end
	M.alive = false
	local ctx = M.ctx
	if ctx and ctx.Bus and M.bus then
		ctx.Bus.off("inputmode", M.bus)
	end
	if M.barConn then
		pcall(function()
			M.barConn:Disconnect()
		end)
		M.barConn = nil
	end
	if M.skin then
		pcall(function()
			M.skin:Destroy()
		end)
		M.skin = nil
	end
	if ctx and ctx.Core and ctx.Core.edgeUpdate == Module.update then
		ctx.Core.edgeUpdate = nil
	end
end

return Module
