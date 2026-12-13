local Mod = {}

local M = { alive = false, cards = {}, trial = 0, run = 0 }

Mod.LIST = {
	{ id = "original", name = "Original", desc = "Side panels and a dock" },
	{ id = "tiles", name = "Tiles", desc = "Windows snap into a grid" },
	{ id = "drawers", name = "Drawers", desc = "Panels slide from the edge" },
	{ id = "island", name = "Island", desc = "The island is the menu" },
	{ id = "pocket", name = "Pocket", desc = "One small window" },
	{ id = "strip", name = "Strip", desc = "A slim bar with a flyout" },
	{ id = "radial", name = "Radial", desc = "A ring of icons" },
}

Mod.SIZES = { { "normal", "Normal" }, { "small", "Small" }, { "xsmall", "Extra small" } }
Mod.SPEEDS = { { "off", "Off" }, { "normal", "Normal" }, { "fast", "Fast" } }
Mod.FAST = 1.4
Mod.TRY = 10
Mod.LOOP = 3.2
Mod.GROW = 0.5
Mod.CARD_H = 118
Mod.BOX_W = 166
Mod.BOX_H = 72
Mod.COLORS = {
	k = { 10, 10, 10 },
	w = { 255, 255, 255 },
	g = { 38, 38, 42 },
}
Mod.BOUNCY = { pop = true, fly = true }

Mod.RAW = {
	original = { { 6, 8, 40, 50, 5, "k", "left" }, { 120, 8, 40, 50, 5, "k", "right" }, { 56, 60, 54, 7, 4, "w", "rise" } },
	tiles = { { 5, 5, 50, 62, 4, "k" }, { 59, 38, 50, 29, 4, "k", "pop" }, { 113, 5, 48, 30, 4, "k" }, { 113, 38, 48, 29, 4, "k", "pop" } },
	drawers = { { 38, 0, 36, 72, 0, "g", "under" }, { 0, 0, 44, 72, 0, "k" }, { 158, 18, 8, 22, 2, "w" }, { 158, 44, 8, 16, 2, "g" } },
	island = { { 53, 4, 60, 11, 6, "k", "widen" }, { 35, 18, 96, 44, 8, "k", "drop" }, { 150, 56, 11, 11, 6, "w" } },
	pocket = { { 12, 10, 56, 56, 9, "k", "rise" }, { 18, 56, 22, 5, 3, "w", "rise" } },
	strip = { { 6, 8, 13, 58, 7, "k" }, { 23, 8, 62, 48, 6, "k", "unfold" }, { 8, 30, 9, 9, 5, "w" } },
}

function Mod.find(id)
	for _, d in ipairs(Mod.LIST) do
		if d.id == id then return d end
	end
	return nil
end

function Mod.nameOf(id)
	local d = Mod.find(id)
	return d and d.name or "Original"
end

function Mod.isReady(shapes, id)
	return type(shapes) == "table" and shapes[id] ~= nil
end

function Mod.speedOf(S)
	if S.animations == false then return "off" end
	if (tonumber(S.animSpeed) or 1) >= 1.3 then return "fast" end
	return "normal"
end

function Mod.setSpeed(S, v)
	if v == "off" then
		S.animations = false
	elseif v == "fast" then
		S.animations = true
		S.animSpeed = Mod.FAST
	else
		S.animations = true
		S.animSpeed = 1
	end
end

function Mod.preview(id)
	local raw = Mod.RAW[id]
	if id == "radial" then
		raw = { { 76, 29, 14, 14, 7, "w" } }
		for i = 0, 5 do
			local a = math.rad(-90 + i * 60)
			local x, y = 83 + 24 * math.cos(a), 36 + 24 * math.sin(a)
			raw[#raw + 1] = { x - 5, y - 5, 10, 10, 5, "k", "fly", i * 0.03 }
		end
	end
	local out = {}
	for _, r in ipairs(raw or {}) do
		out[#out + 1] = {
			x = r[1] / Mod.BOX_W,
			y = r[2] / Mod.BOX_H,
			w = r[3] / Mod.BOX_W,
			h = r[4] / Mod.BOX_H,
			r = r[5],
			c = r[6],
			kind = r[7],
			delay = r[8] or 0,
		}
	end
	return out
end

function Mod.from(p)
	local k = p.kind
	if k == "left" then return { x = p.x - 0.35, y = p.y, w = p.w, h = p.h } end
	if k == "right" then return { x = p.x + 0.35, y = p.y, w = p.w, h = p.h } end
	if k == "under" then return { x = p.x - 0.22, y = p.y, w = p.w, h = p.h } end
	if k == "rise" then return { x = p.x, y = p.y + 0.12, w = p.w, h = p.h, fade = true } end
	if k == "pop" then return { x = p.x + p.w * 0.2, y = p.y + p.h * 0.2, w = p.w * 0.6, h = p.h * 0.6, fade = true } end
	if k == "widen" then return { x = p.x + p.w * 0.3, y = p.y, w = p.w * 0.4, h = p.h } end
	if k == "drop" then return { x = p.x, y = p.y, w = p.w, h = 0 } end
	if k == "unfold" then return { x = p.x, y = p.y, w = 0, h = p.h } end
	if k == "fly" then return { x = 83 / Mod.BOX_W - p.w / 2, y = 36 / Mod.BOX_H - p.h / 2, w = p.w, h = p.h, fade = true } end
	return nil
end

function Mod.current()
	local Core, S = M.ctx.Core, M.ctx.S
	return Core.designTrial or S.uiDesign or "original"
end

function Mod.ready(id)
	return Mod.isReady(M.ctx.Core.DESIGN_SHAPES, id)
end

local function tell(text, kind, dur)
	if M.ctx.notify then M.ctx.notify("UI Designs", text, kind or "info", dur or 2.5) end
end

local function color(key)
	local c = Mod.COLORS[key] or Mod.COLORS.k
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Mod.card(parent, d, order)
	local ctx = M.ctx
	local UI, T = ctx.UI, ctx.T
	local font = (ctx.Core and ctx.Core.FONT_B) or ctx.FONT_B
	local b = UI.button(parent, { Name = "Design_" .. d.id, BackgroundColor3 = T.card, LayoutOrder = order, Text = "", AutoButtonColor = false })
	UI.corner(b, 14)
	local stroke = UI.stroke(b, T.stroke, 1.5, 1)
	local box = UI.new("Frame", { Name = "Preview", BackgroundColor3 = Color3.fromRGB(92, 124, 156), BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 64) }, b)
	UI.corner(box, 9)
	UI.new("Frame", { Name = "Ground", BackgroundColor3 = Color3.fromRGB(107, 112, 119), BorderSizePixel = 0, Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5) }, box)
	local parts = {}
	for i, p in ipairs(Mod.preview(d.id)) do
		local f = UI.new("Frame", { Name = "Part" .. i, BackgroundColor3 = color(p.c), BorderSizePixel = 0, Position = UDim2.fromScale(p.x, p.y), Size = UDim2.fromScale(p.w, p.h), ZIndex = 2 }, box)
		if p.r > 0 then UI.corner(f, p.r) end
		parts[#parts + 1] = { f = f, p = p }
	end
	local name = UI.label(b, { Name = "Title", Text = d.name, Font = font, TextSize = 12, Position = UDim2.fromOffset(10, 78), Size = UDim2.new(1, -20, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
	local desc = UI.label(b, { Name = "Desc", Text = d.desc, TextSize = 10, TextColor3 = T.sub, Position = UDim2.fromOffset(10, 95), Size = UDim2.new(1, -20, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd })
	local chip = UI.label(b, { Name = "Soon", Text = "SOON", Font = font, TextSize = 9, TextColor3 = T.sub, BackgroundColor3 = T.card2 or T.card, BackgroundTransparency = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(40, 16), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 3 })
	UI.corner(chip, 6)
	local check = UI.new("Frame", { Name = "InUse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(20, 20), Visible = false, ZIndex = 3, BackgroundColor3 = T.text }, b)
	UI.corner(check, 10)
	if UI.accent then UI.accent(check, "BackgroundColor3") end
	if UI.icon then UI.icon("check", 12, T.ink or T.card, check, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4 }) end
	if UI.pressable then UI.pressable(b, 0.97) end
	b.Activated:Connect(function()
		Mod.pick(d.id)
	end)
	return { id = d.id, btn = b, stroke = stroke, chip = chip, check = check, parts = parts, name = name, desc = desc }
end

function Mod.render(anim)
	if not M.alive then return end
	local ctx = M.ctx
	local T = ctx.T
	local live = Mod.current()
	if not M.picked or not Mod.ready(M.picked) then M.picked = live end
	local acc = (ctx.accentColor and ctx.accentColor()) or T.text
	local t = anim and 0.2 or 0
	for _, c in ipairs(M.cards) do
		local ready = Mod.ready(c.id)
		local picked = c.id == M.picked
		c.stroke.Color = picked and acc or T.stroke
		ctx.UI.tween(c.stroke, t, { Transparency = picked and 0 or 1 })
		c.check.Visible = c.id == live
		c.chip.Visible = not ready
		c.name.TextTransparency = ready and 0 or 0.45
		c.desc.TextTransparency = ready and 0 or 0.45
	end
	if M.useLabel then
		M.useLabel.Text = (M.picked == (ctx.S.uiDesign or "original")) and ("Using " .. Mod.nameOf(M.picked)) or ("Use " .. Mod.nameOf(M.picked))
	end
	if M.tryLabel then
		M.tryLabel.Text = (ctx.Core.designTrial ~= nil) and ("Trying " .. Mod.nameOf(ctx.Core.designTrial) .. "...") or "Try it for " .. Mod.TRY .. " seconds"
	end
end

function Mod.pick(id)
	local d = Mod.find(id)
	if not d then return end
	if not Mod.ready(id) then
		tell(d.name .. " is coming soon")
		return
	end
	M.picked = id
	Mod.render(true)
end

local function apply()
	local Core = M.ctx.Core
	if Core.applyDesign then Core.applyDesign() end
end

function Mod.try(id)
	id = id or M.picked
	local Core, S = M.ctx.Core, M.ctx.S
	if not Mod.ready(id) then return false end
	if id == (S.uiDesign or "original") and Core.designTrial == nil then
		tell("You're already using " .. Mod.nameOf(id))
		return false
	end
	M.trial += 1
	local tk = M.trial
	Core.designTrial = id
	apply()
	Mod.render(true)
	tell("Trying " .. Mod.nameOf(id) .. " for " .. Mod.TRY .. " seconds")
	task.delay(Mod.TRY, function()
		if not M.alive or M.trial ~= tk or Core.designTrial ~= id then return end
		Core.designTrial = nil
		apply()
		Mod.render(true)
		tell("Back to " .. Mod.nameOf(S.uiDesign))
	end)
	return true
end

function Mod.use(id)
	id = id or M.picked
	local Core, S = M.ctx.Core, M.ctx.S
	if not Mod.ready(id) then return false end
	M.trial += 1
	Core.designTrial = nil
	S.uiDesign = id
	if M.ctx.saveSettings then M.ctx.saveSettings() end
	apply()
	Mod.render(true)
	tell(Mod.nameOf(id) .. " is on", "success")
	return true
end

function Mod.play()
	local UI = M.ctx.UI
	for _, c in ipairs(M.cards) do
		for _, part in ipairs(c.parts) do
			local p = part.p
			local s = p.kind and Mod.from(p)
			if s then
				local f = part.f
				f.Position = UDim2.fromScale(s.x, s.y)
				f.Size = UDim2.fromScale(s.w, s.h)
				f.BackgroundTransparency = s.fade and 1 or 0
				local style = Mod.BOUNCY[p.kind] and Enum.EasingStyle.Back or Enum.EasingStyle.Quint
				local goal = { Position = UDim2.fromScale(p.x, p.y), Size = UDim2.fromScale(p.w, p.h), BackgroundTransparency = 0 }
				if p.delay > 0 then
					task.delay(p.delay, function()
						if M.alive then UI.tween(f, Mod.GROW, goal, style, Enum.EasingDirection.Out) end
					end)
				else
					UI.tween(f, Mod.GROW, goal, style, Enum.EasingDirection.Out)
				end
			end
		end
	end
end

function Mod.visible()
	local f = M.ctx.visible
	return f == nil or f() == true
end

function Mod.build(v)
	local ctx = M.ctx
	local UI, S, Ctl = ctx.UI, ctx.S, ctx.Ctl
	local reg = ctx.reg or function(c)
		return c
	end
	if ctx.section then ctx.section(v, "UI Designs", 1) end
	if Ctl and Ctl.note then Ctl.note(v, 2, "Only you can see this tab while the designs are being tested. Tiles, Island and Radial are still being built.") end
	local grid = UI.new("Frame", { Name = "Designs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, v)
	UI.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, Mod.CARD_H), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	M.grid = grid
	for i, d in ipairs(Mod.LIST) do
		M.cards[#M.cards + 1] = Mod.card(grid, d, i)
	end
	if Ctl then
		reg(Ctl.choice(v, 4, "Size", Mod.SIZES, function()
			return S.uiSize or "normal"
		end, function(x)
			S.uiSize = x
			if ctx.saveSettings then ctx.saveSettings() end
			apply()
		end))
		reg(Ctl.choice(v, 5, "Animations", Mod.SPEEDS, function()
			return Mod.speedOf(S)
		end, function(x)
			Mod.setSpeed(S, x)
			if ctx.saveSettings then ctx.saveSettings() end
		end))
		local _, tryLabel = Ctl.action(v, 6, "Try it for " .. Mod.TRY .. " seconds", "timer", false, function()
			Mod.try(M.picked)
		end)
		local _, useLabel = Ctl.action(v, 7, "Use this design", "check", false, function()
			Mod.use(M.picked)
		end)
		M.tryLabel, M.useLabel = tryLabel, useLabel
	end
	reg({ render = function(anim)
		Mod.render(anim)
	end })
	Mod.render(false)
end

function Mod.shown()
	if M.alive then
		Mod.render(false)
		Mod.play()
	end
end

function Mod.init(ctx)
	if M.alive then Mod.destroy() end
	M.alive = true
	M.ctx = ctx
	M.cards = {}
	M.picked = nil
	M.run += 1
	local run = M.run
	if ctx.view then Mod.build(ctx.view) end
	task.spawn(function()
		while M.alive and M.run == run do
			if Mod.visible() then Mod.play() end
			task.wait(Mod.LOOP)
		end
	end)
	return Mod
end

function Mod.destroy()
	M.alive = false
	M.run += 1
	M.trial += 1
	if M.ctx and M.ctx.Core then M.ctx.Core.designTrial = nil end
	if M.grid then pcall(function() M.grid:Destroy() end) end
	M.grid = nil
	M.cards = {}
end

function Mod.parts()
	return { cards = M.cards, grid = M.grid, tryLabel = M.tryLabel, useLabel = M.useLabel, picked = M.picked }
end

return Mod
