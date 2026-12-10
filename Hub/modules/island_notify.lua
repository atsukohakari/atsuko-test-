local Mod = {}

Mod.MAX_W = 360
Mod.H = 68
Mod.PAD = 14
Mod.ICON = 40
Mod.SUM_H = 36
Mod.SUM_ICON = 24
Mod.SUMMARY = 0.9
Mod.MORPH = 0.22
Mod.KEEP = 30
Mod.QUEUE = 20
Mod.ERROR_MAX = 30
Mod.BUTTON_MAX = 60
Mod.HOLD = 0.5
Mod.GROW = 0.5
Mod.FOLD = 0.3
Mod.ICON_ROUND = 12
Mod.PEEK = 6
Mod.PEEKS = 2
Mod.RIPPLE = 0.55
Mod.SHINE = 0.9
Mod.ICONS = { ok = "check", error = "circle-x", warn = "triangle-alert", info = "info" }
Mod.GLYPHS = { ok = "\226\156\147", error = "!", warn = "!", info = "i" }

local M = { alive = false, conns = {} }

local function now()
	return os.clock()
end

local function plainOf(text)
	return (string.gsub(tostring(text or ""), "</?b>", ""))
end

function Mod.kindOf(kind)
	if kind == "ok" or kind == "error" or kind == "warn" then
		return kind
	end
	return "info"
end

function Mod.init(ctx)
	if M.alive then
		Mod.destroy()
	end
	Mod.ctx = ctx
	M = { alive = true, conns = {}, queue = {}, history = {}, cur = nil, seq = 0, downAt = nil }
	local UI, T, S, L, Root, Pill, Core = ctx.UI, ctx.T, ctx.S, ctx.L, ctx.Root, ctx.Pill, ctx.Core or {}
	local FONT_B, FONT_M = ctx.FONT_B, ctx.FONT_M
	local TextService = ctx.TextService
	local Island = ctx.Island
	local TOUCH, MOUSE1 = ctx.TOUCH, ctx.MOUSE1

	local function track(conn)
		M.conns[#M.conns + 1] = conn
		return conn
	end

	local function color(kind)
		if type(Core.kindColor) == "function" then
			local ok, c = pcall(Core.kindColor, kind)
			if ok and c then
				return c
			end
		end
		return (kind == "ok" and T.green) or (kind == "error" and T.red) or (kind == "warn" and T.yellow) or T.text
	end

	local BLACK = Color3.new(0, 0, 0)
	local WHITE = Color3.fromRGB(245, 245, 247)
	local GRAY = Color3.fromRGB(161, 161, 166)
	local KEY = Color3.fromRGB(44, 44, 46)
	local TX = Mod.PAD + Mod.ICON + 12
	local SIDE = 60

	local function hold(on)
		local D = Core.DynBar
		if D and type(D.hold) == "function" then
			pcall(D.hold, "notice", on)
		end
	end
	M.hold = hold

	local function fill(kind)
		if kind == "info" and type(ctx.accentColor) == "function" then
			local ok, c = pcall(ctx.accentColor)
			if ok and c then
				return c
			end
		end
		return color(kind)
	end

	local f = UI.new("Frame", {
		Name = "IslandNotice",
		BackgroundColor3 = BLACK,
		BorderSizePixel = 0,
		Visible = false,
		ClipsDescendants = true,
		Active = true,
		ZIndex = 4100,
	}, Root)
	local corner = UI.corner(f, Mod.H / 2)
	local ring = UI.stroke(f, T.stroke, 1, 1)
	local hit = UI.button(f, { Name = "Hit", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4101, Text = "" })
	local mark = UI.new("Frame", { Name = "Mark", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(Mod.ICON, Mod.ICON), Position = UDim2.fromOffset(Mod.PAD + Mod.ICON / 2, Mod.PAD + Mod.ICON / 2), ZIndex = 4102 }, f)
	local markCorner = UI.corner(mark, Mod.ICON_ROUND)
	local pop = UI.new("UIScale", { Scale = 1 }, mark)
	local ripple = UI.new("Frame", { Name = "Ripple", BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(Mod.ICON, Mod.ICON), Position = UDim2.fromOffset(Mod.PAD + Mod.ICON / 2, Mod.PAD + Mod.ICON / 2), Visible = false, ZIndex = 4101 }, f)
	UI.corner(ripple, Mod.ICON_ROUND + 4)
	local rippleLine = UI.stroke(ripple, WHITE, 2, 1)
	local sweep = nil
	pcall(function()
		sweep = UI.new("UIGradient", {
			Name = "Shine",
			Rotation = 15,
			Enabled = false,
			Offset = Vector2.new(-1, 0),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.4, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.6, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, ring)
	end)
	local edgeT = 1
	local peeks = {}
	for i = 1, Mod.PEEKS do
		local shade = 32 - i * 8
		local layer = UI.new("Frame", { Name = "Peek" .. i, BackgroundColor3 = Color3.fromRGB(shade, shade, shade + 2), BorderSizePixel = 0, Visible = false, ZIndex = 4100 - i }, Root)
		UI.corner(layer, 12)
		peeks[i] = layer
	end
	local icon
	local glyph
	if type(UI.icon) == "function" then
		icon = UI.icon("info", 20, BLACK, mark, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4103 })
	else
		glyph = UI.label(mark, { Name = "Glyph", Font = FONT_B, TextSize = 17, TextColor3 = BLACK, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4103 })
	end
	local title = UI.label(f, {
		Name = "Title",
		Font = FONT_B,
		TextSize = 14,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(TX, 15),
		Size = UDim2.new(1, -(TX + SIDE), 0, 18),
		ZIndex = 4102,
	})
	local body = UI.label(f, {
		Name = "Text",
		Font = FONT_M,
		TextSize = 12,
		TextColor3 = GRAY,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(TX, 35),
		Size = UDim2.new(1, -(TX + SIDE), 0, 16),
		ZIndex = 4102,
	})
	local stamp = UI.label(f, {
		Name = "Stamp",
		Font = FONT_M,
		TextSize = 10,
		TextColor3 = GRAY,
		Text = "now",
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 16),
		Size = UDim2.fromOffset(40, 14),
		ZIndex = 4102,
	})
	local count = UI.label(f, {
		Name = "Count",
		Font = FONT_B,
		TextSize = 10,
		TextColor3 = WHITE,
		BackgroundColor3 = KEY,
		BackgroundTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 34),
		Size = UDim2.fromOffset(30, 18),
		Visible = false,
		ZIndex = 4102,
	})
	UI.corner(count, 9)
	local timer = UI.new("Frame", { Name = "Timer", BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Position = UDim2.new(0, TX, 1, -11), Size = UDim2.new(1, -(TX + 18), 0, 3), Visible = false, ZIndex = 4102 }, f)
	UI.corner(timer, 2)
	local left = UI.new("Frame", { Name = "Fill", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4103 }, timer)
	UI.corner(left, 2)
	local row = UI.new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Visible = false, ZIndex = 4103 }, f)
	M.frame, M.title, M.body, M.count, M.row, M.ring, M.mark, M.hit, M.stamp, M.timer = f, title, body, count, row, ring, mark, hit, stamp, timer
	M.peeks, M.ripple, M.shine, M.markCorner = peeks, ripple, sweep, markCorner

	local function stack()
		local n = #(M.queue or {})
		local on = M.alive and f.Visible and M.cur ~= nil and M.full == true and n > 0
		local pos, size = f.Position, f.Size
		local x, y, w, h = pos.X.Offset, pos.Y.Offset, size.X.Offset, size.Y.Offset
		local down = f.AnchorPoint.Y < 0.5
		for i, layer in ipairs(peeks) do
			local show = on and n >= i
			layer.Visible = show
			if show then
				local drop = Mod.PEEK * i
				layer.AnchorPoint = Vector2.new(0.5, down and 1 or 0)
				layer.Position = UDim2.fromOffset(x, down and (y + h + drop) or (y - h - drop))
				layer.Size = UDim2.fromOffset(math.max(40, w - 28 * i), 24)
			end
		end
	end
	M.stack = stack
	if ctx.RunService and ctx.RunService.Heartbeat then
		track(ctx.RunService.Heartbeat:Connect(function()
			if M.alive and (f.Visible or peeks[1].Visible) then
				stack()
			end
		end))
	end

	local function arrive(item)
		if S.animations == false then
			return
		end
		local c = fill(item.kind)
		ripple.Visible = true
		ripple.Size = UDim2.fromOffset(Mod.ICON, Mod.ICON)
		rippleLine.Color = c
		rippleLine.Transparency = 0.15
		local grow = Mod.ICON + 22
		local tw = UI.tween(ripple, Mod.RIPPLE, { Size = UDim2.fromOffset(grow, grow) }, Enum.EasingStyle.Quint)
		UI.tween(rippleLine, Mod.RIPPLE, { Transparency = 1 }, Enum.EasingStyle.Quint)
		local mine = M.seq
		UI.done(tw, function()
			if M.seq == mine then
				ripple.Visible = false
			end
		end)
		if sweep then
			sweep.Enabled = true
			sweep.Offset = Vector2.new(-1, 0)
			ring.Transparency = 0
			local sw = UI.tween(sweep, Mod.SHINE, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			UI.done(sw, function()
				if M.seq == mine then
					sweep.Enabled = false
					ring.Transparency = edgeT
				end
			end)
		end
	end

	local function width()
		return math.max(200, math.min(Mod.MAX_W, (L.W or 800) - 16))
	end

	local function pillRect()
		local pf = Pill and Pill.frame
		if not pf then
			return (L.W or 800) / 2 - 75, 10, 150, 26
		end
		local pos, ap, sz = pf.Position, pf.AnchorPoint, pf.Size
		local w = sz.X.Offset + sz.X.Scale * L.W
		local h = sz.Y.Offset + sz.Y.Scale * L.H
		local x = pos.X.Scale * L.W + pos.X.Offset - ap.X * w
		local y = pos.Y.Scale * L.H + pos.Y.Offset - ap.Y * h
		return x, y, w, h
	end

	local function anchor(w)
		local px, py, pw, ph = pillRect()
		local down = not (type(Core.barLow) == "function" and Core.barLow())
		local cx = math.clamp(px + pw / 2, w / 2 + 8, L.W - w / 2 - 8)
		local edge = down and py or (py + ph)
		if Island and Island.open and type(Island.rect) == "function" then
			local ok, ix, iy, iw, ih = pcall(Island.rect)
			if ok and ix then
				edge = down and (iy + ih + 8) or (iy - 8)
			end
		end
		return cx, edge, down, px, py, pw, ph
	end
	M.anchor = anchor

	local function textH(text, w)
		if type(Core.wrapH) == "function" then
			local ok, h = pcall(Core.wrapH, text, 12, FONT_M, w)
			if ok and type(h) == "number" then
				return math.ceil(h)
			end
		end
		local ok, v = pcall(function()
			return TextService:GetTextSize(text, 12, FONT_M, Vector2.new(w, 10000)).Y
		end)
		if ok and type(v) == "number" then
			return math.ceil(v)
		end
		return 16
	end

	local function stage(name, t)
		local full = name ~= "summary"
		M.full = full
		local mid = Mod.SUM_H / 2
		UI.tween(mark, t, { Position = full and UDim2.fromOffset(Mod.PAD + Mod.ICON / 2, Mod.PAD + Mod.ICON / 2) or UDim2.fromOffset(mid + 2, mid) }, Enum.EasingStyle.Quint)
		UI.tween(pop, t, { Scale = full and 1 or Mod.SUM_ICON / Mod.ICON }, Enum.EasingStyle.Quint)
		UI.tween(title, t, { Position = full and UDim2.fromOffset(TX, 15) or UDim2.fromOffset(Mod.SUM_H + 6, (Mod.SUM_H - 18) / 2) }, Enum.EasingStyle.Quint)
		UI.tween(body, full and 0 or math.min(t, 0.12), { TextTransparency = full and body.TextTransparency or 1 })
		if not full then
			UI.tween(title, math.min(t, 0.12), { TextTransparency = 1 })
		end
		stamp.Visible = full
		if not full then
			count.Visible = false
			timer.Visible = false
		end
		stack()
	end

	local function updateCount()
		local n = #M.queue
		count.Visible = n > 0 and M.cur ~= nil and not M.cur.expanded
		count.Text = "+" .. n
		stack()
	end

	local function paint(item)
		local c = fill(item.kind)
		local ink = item.kind == "error" and WHITE or BLACK
		mark.BackgroundColor3 = c
		mark.BackgroundTransparency = 0
		if icon then
			if type(UI.setIcon) == "function" then
				pcall(UI.setIcon, icon, Mod.ICONS[item.kind])
			end
			icon.ImageColor3 = ink
		elseif glyph then
			glyph.Text = Mod.GLYPHS[item.kind]
			glyph.TextColor3 = ink
		end
		ring.Color = fill(item.kind)
		edgeT = item.kind == "error" and 0.2 or 0.6
		ring.Transparency = edgeT
		if sweep then
			sweep.Enabled = false
		end
		f.BackgroundColor3 = BLACK
		title.Text = item.title ~= "" and item.title or "Atsuko Hub"
		body.Text = item.rich and item.text or item.plain
		body.RichText = item.rich == true
		body.TextTruncate = Enum.TextTruncate.AtEnd
		body.Size = UDim2.new(1, -(TX + SIDE), 0, 16)
		title.Size = UDim2.new(1, -(TX + SIDE), 0, 18)
		stamp.Text = "now"
	end

	local made = {}
	M.made = function()
		return made
	end
	local function clearButtons()
		for _, b in ipairs(made) do
			pcall(function()
				b:Destroy()
			end)
		end
		made = {}
		row.Visible = false
	end

	local finish

	local function arm(item, seconds)
		item.seq = (item.seq or 0) + 1
		local my = item.seq
		item.untilAt = now() + seconds
		local timed = not item.expanded and not item.buttons and item.kind ~= "error" and S.animations ~= false
		timer.Visible = timed
		if timed then
			left.BackgroundColor3 = fill(item.kind)
			left.Size = UDim2.fromScale(1, 1)
			UI.tween(left, seconds, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
		end
		task.delay(seconds, function()
			if M.alive and M.cur == item and item.seq == my then
				finish(item)
			end
		end)
	end

	local function stayFor(item)
		if item.buttons then
			return Mod.BUTTON_MAX
		end
		if item.kind == "error" then
			return Mod.ERROR_MAX
		end
		return item.dur
	end

	local function show(item)
		M.cur = item
		M.seq += 1
		item.expanded = false
		clearButtons()
		local w = width()
		local cx, edge, down, px, _, pw, ph = anchor(w)
		f.AnchorPoint = Vector2.new(0.5, down and 0 or 1)
		local morph = f.Visible
		if not morph then
			local sx, sy, sw, sh, r = px + pw / 2, edge, pw, ph, math.floor(ph / 2)
			if Island and Island.open and type(Island.rect) == "function" then
				local ok, ix, iy, iw, ih = pcall(Island.rect)
				if ok and ix then
					sx, sy, sw, sh, r = ix + iw / 2, down and iy or (iy + ih), iw, ih, 32
				end
			end
			hold(true)
			if Island and Island.open and type(Island.hide) == "function" then
				pcall(Island.hide, true)
			end
			cx, edge = anchor(w)
			f.Position = UDim2.fromOffset(sx, sy)
			f.Size = UDim2.fromOffset(sw, sh)
			corner.CornerRadius = UDim.new(0, r)
			f.Visible = true
		end
		paint(item)
		stage("full", morph and Mod.MORPH or 0)
		arrive(item)
		title.TextTransparency, body.TextTransparency = 1, 1
		UI.tween(title, Mod.MORPH, { TextTransparency = 0 })
		UI.tween(body, Mod.MORPH + 0.08, { TextTransparency = 0 })
		pop.Scale = 0.35
		UI.tween(pop, Mod.GROW, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		updateCount()
		UI.tween(f, Mod.GROW, { Position = UDim2.fromOffset(cx, edge), Size = UDim2.fromOffset(w, Mod.H) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		UI.tween(corner, Mod.GROW, { CornerRadius = UDim.new(0, Mod.H / 2) })
		if ctx.Sfx and type(ctx.Sfx.play) == "function" then
			pcall(ctx.Sfx.play, "ping")
		end
		arm(item, stayFor(item))
	end

	local function nextOne()
		if not M.alive or M.cur then
			return
		end
		local item = table.remove(M.queue, 1)
		if item then
			show(item)
		else
			updateCount()
		end
	end

	local function fold(mySeq)
		if not M.alive or M.seq ~= mySeq then
			return
		end
		local _, edge, _, px, _, pw, ph = anchor(width())
		UI.tween(title, Mod.FOLD * 0.6, { TextTransparency = 1 })
		UI.tween(pop, Mod.FOLD, { Scale = 0.3 }, Enum.EasingStyle.Quint)
		local tw = UI.tween(f, Mod.FOLD, { Position = UDim2.fromOffset(px + pw / 2, edge), Size = UDim2.fromOffset(pw, ph) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		UI.tween(corner, Mod.FOLD, { CornerRadius = UDim.new(0, math.floor(ph / 2)) })
		UI.done(tw, function()
			if not M.alive or M.seq ~= mySeq then
				return
			end
			if M.cur == nil then
				f.Visible = false
				M.full = false
				clearButtons()
				hold(false)
				stack()
			end
			nextOne()
		end)
	end

	finish = function(item)
		if not M.alive or M.cur ~= item then
			return
		end
		item.seq = (item.seq or 0) + 1
		item.done = true
		M.cur = nil
		M.seq += 1
		local mySeq = M.seq
		timer.Visible = false
		if #M.queue > 0 then
			nextOne()
			return
		end
		clearButtons()
		body.TextTruncate = Enum.TextTruncate.AtEnd
		local pw = select(6, anchor(width()))
		local w = math.max(Mod.SUM_H, tonumber(pw) or Mod.SUM_H)
		local cx, edge = anchor(w)
		stage("summary", Mod.FOLD)
		local tw = UI.tween(f, Mod.FOLD, { Position = UDim2.fromOffset(cx, edge), Size = UDim2.fromOffset(w, Mod.SUM_H) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		UI.tween(corner, Mod.FOLD, { CornerRadius = UDim.new(0, Mod.SUM_H / 2) })
		UI.done(tw, function()
			task.delay(Mod.SUMMARY, function()
				fold(mySeq)
			end)
		end)
	end

	local function expand(item)
		if item.expanded then
			return
		end
		item.expanded = true
		timer.Visible = false
		local w = width()
		local inner = w - TX - 18
		local th = math.min(260, math.max(16, textH(item.plain, inner)))
		body.Size = UDim2.new(1, -(TX + 18), 0, th)
		body.TextTruncate = Enum.TextTruncate.None
		title.Size = UDim2.new(1, -(TX + SIDE), 0, 18)
		count.Visible = false
		local h = math.max(Mod.H, 35 + th + Mod.PAD)
		if item.buttons then
			clearButtons()
			row.Position = UDim2.fromOffset(Mod.PAD, h)
			row.Size = UDim2.new(1, -Mod.PAD * 2, 0, 40)
			local n = #item.buttons
			for i, b in ipairs(item.buttons) do
				local primary = i == n
				local btn = UI.button(row, {
					Name = "Button" .. i,
					Text = tostring(b.text),
					Font = primary and FONT_B or FONT_M,
					TextSize = 13,
					TextColor3 = primary and BLACK or WHITE,
					BackgroundColor3 = primary and fill("info") or KEY,
					AutoButtonColor = true,
					Size = UDim2.new(1 / n, i < n and -5 or 0, 1, 0),
					Position = UDim2.new((i - 1) / n, i > 1 and 5 or 0, 0, 0),
					ZIndex = 4104,
				})
				UI.corner(btn, 20)
				made[#made + 1] = btn
				track(btn.Activated:Connect(function()
					if M.cur ~= item then
						return
					end
					if type(b.fn) == "function" then
						pcall(b.fn)
					end
					finish(item)
				end))
			end
			row.Visible = true
			h += 40 + Mod.PAD
		end
		local cx, edge = anchor(w)
		UI.tween(f, 0.42, { Position = UDim2.fromOffset(cx, edge), Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		UI.tween(corner, 0.3, { CornerRadius = UDim.new(0, 30) })
		if item.kind ~= "error" and not item.buttons then
			arm(item, math.max(item.dur, 6 + #item.plain / 30))
		end
	end
	M.expand = expand

	function Mod.tap()
		local item = M.cur
		if not item then
			return nil
		end
		if item.expandable and not item.expanded then
			expand(item)
			return "expand"
		end
		if item.buttons then
			return "wait"
		end
		finish(item)
		return "dismiss"
	end

	track(hit.InputBegan:Connect(function(input)
		if input.UserInputType == MOUSE1 or input.UserInputType == TOUCH then
			M.downAt = now()
		end
	end))
	track(hit.Activated:Connect(function()
		local held = M.downAt and (now() - M.downAt) >= Mod.HOLD
		M.downAt = nil
		if held then
			Mod.openHistory()
			return
		end
		Mod.tap()
	end))

	function Mod.push(t, text, kind, dur, opts)
		if not M.alive then
			return nil
		end
		opts = type(opts) == "table" and opts or {}
		t = tostring(t or "")
		text = tostring(text or "")
		kind = Mod.kindOf(kind)
		local plain = plainOf(text)
		local key = t .. "\0" .. text
		table.insert(M.history, 1, { title = t, text = plain, kind = kind, at = os.time() })
		while #M.history > Mod.KEEP do
			table.remove(M.history)
		end
		local buttons = nil
		if type(opts.buttons) == "table" then
			for _, b in ipairs(opts.buttons) do
				if type(b) == "table" and b.text ~= nil and tostring(b.text) ~= "" then
					buttons = buttons or {}
					if #buttons < 2 then
						buttons[#buttons + 1] = { text = tostring(b.text), fn = b.fn }
					end
				end
			end
		end
		local cur = M.cur
		if cur and cur.key == key and not buttons and not cur.buttons then
			if not cur.expanded then
				arm(cur, stayFor(cur))
			end
			return cur
		end
		for _, q in ipairs(M.queue) do
			if q.key == key and not buttons then
				return q
			end
		end
		local base = tonumber(dur)
		if not base then
			local okT, td = pcall(function()
				return ctx.Toast and ctx.Toast.time and ctx.Toast.time()
			end)
			base = okT and tonumber(td) or nil
		end
		base = math.clamp(base or 3.2, 1.5, 12)
		local long = textH(plain, width() - Mod.PAD - Mod.ICON - 72) > 18
		local item = {
			title = t,
			text = text,
			plain = plain,
			rich = text ~= plain,
			kind = kind,
			dur = base,
			key = key,
			buttons = buttons,
			expandable = long or buttons ~= nil,
		}
		if cur then
			M.queue[#M.queue + 1] = item
			while #M.queue > Mod.QUEUE do
				table.remove(M.queue, 1)
			end
			updateCount()
			return item
		end
		show(item)
		return item
	end

	function Mod.openHistory()
		local Win = ctx.Win
		if not (Win and type(Win.show) == "function") then
			return false
		end
		local list = Mod.history()
		local ok = pcall(Win.show, "notices", {
			title = "Recent notifications",
			icon = "bell",
			w = 320,
			h = 380,
			minW = 260,
			minH = 220,
			maxW = 460,
			maxH = 560,
			build = function(_, box)
				local clear = UI.button(box, {
					Name = "Clear",
					Text = "Clear",
					Font = FONT_B,
					TextSize = 12,
					TextColor3 = T.sub,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 28),
					TextXAlignment = Enum.TextXAlignment.Right,
					LayoutOrder = 0,
				})
				track(clear.Activated:Connect(function()
					Mod.clearHistory()
					pcall(Win.close, "notices")
				end))
				if #list == 0 then
					UI.label(box, { Name = "Empty", Text = "Nothing yet", TextSize = 12, TextColor3 = T.sub, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 1 })
					return
				end
				for i, e in ipairs(list) do
					local r = UI.new("Frame", { Name = "Notice" .. i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = i }, box)
					local dot = UI.new("Frame", { Name = "Dot", BackgroundColor3 = color(e.kind), BorderSizePixel = 0, Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(2, 9) }, r)
					UI.corner(dot, 4)
					UI.label(r, { Name = "Title", Text = e.title ~= "" and e.title or "Atsuko Hub", Font = FONT_B, TextSize = 12, Position = UDim2.fromOffset(18, 2), Size = UDim2.new(1, -66, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
					UI.label(r, { Name = "Text", Text = e.text, TextSize = 11, TextColor3 = T.sub, Position = UDim2.fromOffset(18, 19), Size = UDim2.new(1, -18, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
					UI.label(r, { Name = "Ago", Text = Mod.ago(e.at), TextSize = 10, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 3), Size = UDim2.fromOffset(46, 14) })
				end
			end,
		})
		return ok
	end

	function Mod.place()
		local item = M.cur
		if not item or not f.Visible then
			return
		end
		local w = width()
		local cx, edge, down = anchor(w)
		f.AnchorPoint = Vector2.new(0.5, down and 0 or 1)
		f.Position = UDim2.fromOffset(cx, edge)
		f.Size = UDim2.fromOffset(w, f.Size.Y.Offset)
		stack()
	end
end

function Mod.ago(at)
	local d = math.max(0, os.time() - (tonumber(at) or os.time()))
	if d < 60 then
		return "now"
	elseif d < 3600 then
		return math.floor(d / 60) .. "m"
	elseif d < 86400 then
		return math.floor(d / 3600) .. "h"
	end
	return math.floor(d / 86400) .. "d"
end

function Mod.current()
	return M.cur
end

function Mod.queued()
	local out = {}
	for i, q in ipairs(M.queue or {}) do
		out[i] = q
	end
	return out
end

function Mod.history()
	local out = {}
	for i, e in ipairs(M.history or {}) do
		out[i] = { title = e.title, text = e.text, kind = e.kind, at = e.at }
	end
	return out
end

function Mod.clearHistory()
	M.history = {}
end

function Mod.frame()
	return M.frame
end

function Mod.parts()
	return { frame = M.frame, title = M.title, body = M.body, count = M.count, row = M.row, ring = M.ring, mark = M.mark, hit = M.hit, stamp = M.stamp, timer = M.timer, peeks = M.peeks or {}, ripple = M.ripple, shine = M.shine, markCorner = M.markCorner, buttons = M.made and M.made() or {} }
end

function Mod.alive()
	return M.alive == true
end

function Mod.destroy()
	M.alive = false
	if M.hold then
		pcall(M.hold, false)
	end
	for _, c in ipairs(M.conns or {}) do
		pcall(function()
			c:Disconnect()
		end)
	end
	M.conns = {}
	for _, layer in ipairs(M.peeks or {}) do
		pcall(function()
			layer:Destroy()
		end)
	end
	M.peeks = {}
	if M.frame then
		pcall(function()
			M.frame:Destroy()
		end)
	end
	M.frame = nil
	M.cur = nil
	M.queue = {}
end

return Mod
