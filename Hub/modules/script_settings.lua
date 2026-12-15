local Mod = {}

local KINDS = { switch = true, slider = true, choice = true, button = true, info = true }
local MAX_ITEMS = 40
local MAX_OPTIONS = 24

local state = { hooked = false, key = nil, renders = {} }

local function trim(text)
	return (string.gsub(tostring(text), "^%s*(.-)%s*$", "%1"))
end

function Mod.clean(list)
	local out = {}
	for _, d in ipairs(type(list) == "table" and list or {}) do
		if type(d) == "table" and type(d.name) == "string" and trim(d.name) ~= "" and KINDS[d.kind] and #out < MAX_ITEMS then
			local item = { name = string.sub(trim(d.name), 1, 60), kind = d.kind }
			local ok = false
			if d.kind == "button" then
				if type(d.press) == "function" then
					item.press = d.press
					ok = true
				end
			elseif d.kind == "info" then
				if type(d.get) == "function" then
					item.get = d.get
					ok = true
				end
			elseif type(d.get) == "function" and type(d.set) == "function" then
				item.get, item.set = d.get, d.set
				if d.kind == "slider" then
					local mn, mx, st = tonumber(d.min), tonumber(d.max), tonumber(d.step) or 1
					if mn and mx and mx > mn then
						item.min, item.max, item.step = mn, mx, st > 0 and st or 1
						ok = true
					end
				elseif d.kind == "choice" then
					local opts = {}
					for _, o in ipairs(type(d.options) == "table" and d.options or {}) do
						if (type(o) == "string" or type(o) == "number") and #opts < MAX_OPTIONS then
							opts[#opts + 1] = tostring(o)
						end
					end
					if #opts > 0 then
						item.options = opts
						ok = true
					end
				else
					ok = true
				end
			end
			if ok then
				out[#out + 1] = item
			end
		end
	end
	return out
end

local function callerRec(ctx)
	local X, SHARED = ctx.X, ctx.SHARED
	if X.getfenv then
		for level = 2, 9 do
			local ok, env = pcall(X.getfenv, level)
			local rec = ok and type(env) == "table" and SHARED.owners[env] or nil
			if rec and SHARED.running[rec.path] == rec then
				return rec
			end
		end
	end
	local rec = SHARED.last
	if rec and SHARED.running[rec.path] == rec and ctx.Runner.isActive(rec) then
		return rec
	end
	return nil
end

function Mod.hook(ctx)
	if state.hooked then
		return
	end
	state.hooked = true
	local Bus, Detail = ctx.Bus, ctx.Detail
	Bus.on("scriptSettings", function(path)
		if Detail.isOpen and Detail.entry and Detail.entry.path == path then
			Mod.build(ctx)
		end
	end)
	Bus.on("running", function()
		if Detail.isOpen and Detail.entry then
			Mod.build(ctx)
		end
	end)
end

function Mod.register(ctx, rec, list)
	Mod.hook(ctx)
	rec = rec or callerRec(ctx)
	if not rec or rec.stopping then
		return nil
	end
	local out = Mod.clean(list)
	if #out == 0 then
		return nil
	end
	local Bus, path = ctx.Bus, rec.path
	rec.settings = out
	rec.settingsRev = (rec.settingsRev or 0) + 1
	local p = ctx.Core.perScript(path)
	if not p.hasSettings then
		p.hasSettings = true
		ctx.save()
	end
	if not rec.settingsHooked then
		rec.settingsHooked = true
		rec.cleanups[#rec.cleanups + 1] = function()
			rec.settings = nil
			Bus.fire("scriptSettings", path)
		end
	end
	Bus.fire("scriptSettings", path)
	return {
		changed = function()
			Bus.fire("scriptSettings", path)
		end,
	}
end

function Mod.live(ctx, path)
	local rec = ctx.SHARED.running[path]
	if rec and ctx.Runner.isActive(rec) and type(rec.settings) == "table" and #rec.settings > 0 then
		return rec.settings, rec
	end
	return nil, rec
end

function Mod.row(ctx, parent, order, s)
	local UI, Ctl, T, Log, Util = ctx.UI, ctx.Ctl, ctx.T, ctx.Log, ctx.Util
	local function read(fallback)
		local ok, v = pcall(s.get)
		if ok and v ~= nil then
			return v
		end
		return fallback
	end
	local function report(err)
		Log.add("warn", "Settings", s.name .. ": " .. Util.firstLine(tostring(err)))
	end
	local function write(v)
		local ok, err = pcall(s.set, v)
		if not ok then
			report(err)
		end
	end
	if s.kind == "switch" then
		local t = Ctl.toggle(parent, order, s.name, nil, function()
			return read(false) == true
		end, write)
		t.row.Name = "Setting"
		return t.render
	elseif s.kind == "slider" then
		local step = s.step
		local function fmt(v)
			if step % 1 == 0 then
				return tostring(math.floor(v + 0.5))
			end
			return string.format("%.2f", v)
		end
		local sl = Ctl.slider(parent, order, s.name, s.min, s.max, step, function()
			return math.clamp(tonumber(read(s.min)) or s.min, s.min, s.max)
		end, function(v)
			write(v)
		end, fmt, false)
		sl.row.Name = "Setting"
		return sl.render
	elseif s.kind == "choice" then
		local row = UI.button(parent, { Name = "Setting", BackgroundColor3 = T.card, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = order })
		UI.corner(row, 12)
		UI.label(row, {
			Text = s.name,
			TextSize = 12,
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -150, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local val = UI.label(row, {
			Name = "Value",
			Font = ctx.FONT_B,
			TextSize = 12,
			TextColor3 = T.sub,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 0),
			Size = UDim2.new(0, 130, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local function render()
			val.Text = tostring(read(s.options[1]))
		end
		row.Activated:Connect(function()
			local cur, idx = tostring(read(s.options[1])), 0
			for i, o in ipairs(s.options) do
				if o == cur then
					idx = i
				end
			end
			write(s.options[idx % #s.options + 1])
			render()
		end)
		Ctl.hoverable(row)
		render()
		return render
	elseif s.kind == "info" then
		local box = UI.new("Frame", {
			Name = "Setting",
			BackgroundColor3 = T.card,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, parent)
		UI.corner(box, 12)
		UI.pad(box, 12, 12, 9, 10)
		UI.list(box, 3)
		UI.label(box, { Text = string.upper(s.name), Font = ctx.FONT_B, TextSize = 10, TextColor3 = T.dim, Size = UDim2.new(1, 0, 0, 13), LayoutOrder = 1 })
		local val = UI.label(box, {
			Name = "Value",
			TextSize = 12,
			TextColor3 = T.text,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
		})
		local function render()
			val.Text = tostring(read(""))
		end
		render()
		return render
	elseif s.kind == "button" then
		local b = Ctl.action(parent, order, s.name, "zap", false, function()
			local ok, err = pcall(s.press)
			if not ok then
				report(err)
			end
		end)
		b.Name = "Setting"
	end
	return nil
end

function Mod.build(ctx)
	Mod.hook(ctx)
	local Detail, D, UI = ctx.Detail, ctx.D, ctx.UI
	local e = Detail.entry
	local box = D.settings
	if not e or not box then
		return
	end
	local list, rec = Mod.live(ctx, e.path)
	local p = ctx.S.perScript[e.path]
	local known = type(p) == "table" and p.hasSettings == true
	local key = e.path .. "|" .. (list and (tostring(rec.seq) .. ":" .. tostring(rec.settingsRev or 0)) or (known and "hint" or "none"))
	if key == state.key and box:FindFirstChildOfClass("UIListLayout") then
		for _, r in ipairs(state.renders) do
			pcall(r, false)
		end
		return
	end
	state.key = key
	state.renders = {}
	for _, c in ipairs(box:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	if not box:FindFirstChildOfClass("UIListLayout") then
		UI.list(box, 6)
	end
	if not list and not known then
		box.Visible = false
		return
	end
	box.Visible = true
	UI.label(box, {
		Name = "Header",
		Text = "SETTINGS",
		Font = ctx.FONT_B,
		TextSize = 10,
		TextColor3 = ctx.T.dim,
		Size = UDim2.new(1, 0, 0, 14),
		LayoutOrder = 0,
	})
	if not list then
		ctx.Ctl.note(box, 1, "Reanimate it first, then its settings show up here.")
		return
	end
	for i, s in ipairs(list) do
		local r = Mod.row(ctx, box, i, s)
		if r then
			state.renders[#state.renders + 1] = r
		end
	end
end

return Mod
