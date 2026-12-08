local Halo = {}

Halo.SPEEDS = { { 1, "Slow" }, { 4, "Normal" }, { 8, "Fast" }, { 16, "Turbo" } }
Halo.DIRS = { { 1, "Normal" }, { -1, "Reverse" } }
Halo.AXES = { { "z", "Windmill" }, { "y", "Turntable" }, { "x", "Flip" } }
Halo.OPTS = {
	{ "haloSpin", "Halo spins" },
	{ "haloSpeed", "Halo speed", "choice", Halo.SPEEDS },
	{ "haloDir", "Halo direction", "choice", Halo.DIRS },
	{ "haloAxis", "Halo spins like a", "choice", Halo.AXES },
}
Halo.KEYS = { haloSpin = "on", haloSpeed = "speed", haloDir = "dir", haloAxis = "axis" }
Halo.HINT = "Move and turn the halo, and pick how it spins. Save keeps it for next time."

local ctx, Spin
local wraps = setmetatable({}, { __mode = "k" })
local alone

local function num(v, lo, hi)
	v = tonumber(v)
	if not v or v ~= v then return nil end
	return math.clamp(v, lo, hi)
end

local function okChoice(list, v)
	for _, c in ipairs(list) do
		if c[1] == v then return true end
	end
	return false
end

function Halo.cfg()
	return Spin.cfg
end

function Halo.clean(saved)
	local c = Spin.cfg
	if type(saved) ~= "table" then return c end
	if type(saved.on) == "boolean" then c.on = saved.on end
	c.speed = num(saved.speed, 0, 40) or c.speed
	if saved.dir == 1 or saved.dir == -1 then c.dir = saved.dir end
	if okChoice(Halo.AXES, saved.axis) then c.axis = saved.axis end
	if type(saved.p) == "table" then
		for k = 1, 6 do
			c.p[k] = num(saved.p[k], -1e4, 1e4) or c.p[k]
		end
	end
	return c
end

function Halo.load()
	local raw = ctx.FS.read(Spin.SAVE)
	if not raw then return false, "Nothing saved for the halo yet" end
	local ok, saved = pcall(ctx.jsonDecode, raw)
	if not ok or type(saved) ~= "table" then return false, "The saved halo file couldn't be read" end
	Halo.clean(saved)
	Halo.dirty = false
	return true
end

function Halo.save()
	local c = Spin.cfg
	local ok = ctx.FS.write(Spin.SAVE, ctx.jsonEncode({ on = c.on, speed = c.speed, dir = c.dir, axis = c.axis, p = { c.p[1], c.p[2], c.p[3], c.p[4], c.p[5], c.p[6] } }))
	if not ok then return false, "your executor can't write files" end
	Halo.dirty = false
	return true
end

function Halo.get()
	local p = Spin.cfg.p
	return { p[1], p[2], p[3], p[4], p[5], p[6] }
end

function Halo.set(k, v)
	v = num(v, -1e4, 1e4)
	if not v or k < 1 or k > 6 then return end
	Spin.cfg.p[k] = v
	Halo.dirty = true
end

function Halo.put(v)
	if type(v) ~= "table" then return end
	for k = 1, 6 do
		Halo.set(k, v[k])
	end
end

function Halo.reset()
	Halo.put({ 0, 0, 0, 0, 0, 0 })
end

function Halo.opts(into)
	local c = Spin.cfg
	into = into or {}
	into.haloSpin, into.haloSpeed, into.haloDir, into.haloAxis = c.on, c.speed, c.dir, c.axis
	return into
end

function Halo.setOpt(key, v)
	local field = Halo.KEYS[key]
	if not field then return false end
	local c = Spin.cfg
	if field == "on" then
		c.on = v == true
	elseif field == "speed" then
		c.speed = num(v, 0, 40) or c.speed
	elseif field == "dir" then
		if v == 1 or v == -1 then c.dir = v end
	elseif okChoice(Halo.AXES, v) then
		c.axis = v
	end
	Halo.save()
	return true
end

function Halo.found()
	local c = Spin.cfg
	return "Halo  ·  " .. (c.on and ("spinning like a " .. string.lower(Halo.AXES[c.axis == "y" and 2 or c.axis == "x" and 3 or 1][2])) or "standing still")
end

function Halo.worn()
	return Spin.want ~= nil and Spin.seen ~= nil and os.clock() - Spin.seen < 3
end

function Halo.alone()
	if alone then return alone end
	local cur = 1
	alone = setmetatable({
		title = "Halo",
		tabs = { "Halo" },
		hint = Halo.HINT,
		marker = false,
		optList = Halo.OPTS,
		optTitle = "Spin",
		get = function() return Halo.get() end,
		set = function(_, k, v) Halo.set(k, v) end,
		put = function(_, v) Halo.put(v) end,
		reset = function() Halo.reset() end,
		save = function() return Halo.save() end,
		load = function() return Halo.load() end,
		opts = function() return Halo.opts() end,
		setOpt = function(k, v) return Halo.setOpt(k, v) end,
		found = function() return Halo.found() end,
		focus = function(tab) cur = tab end,
		alive = function() return Halo.worn() end,
		watch = function(fn)
			local live = true
			task.spawn(function()
				while live and ctx.HUB.alive do
					task.wait(0.5)
					if live and ctx.Core.Align.api() ~= alone then
						live = false
						pcall(fn, "stop")
					end
				end
			end)
			return function() live = false end
		end,
	}, { __index = function(_, k) if k == "dirty" then return Halo.dirty == true end end })
	return alone
end

function Halo.wrap(inner)
	if not Halo.worn() then return inner end
	if inner == nil then return Halo.alone() end
	local w = wraps[inner]
	if w then return w end
	local tabs = {}
	for i, name in ipairs(type(inner.tabs) == "table" and inner.tabs or { "Gun", "Screen", "Muzzle" }) do
		tabs[i] = name
	end
	tabs[#tabs + 1] = "Halo"
	local me = #tabs
	local cur = 1
	local hasOpts = type(inner.optList) == "table" and type(inner.opts) == "function"
	local list = {}
	for _, o in ipairs(hasOpts and inner.optList or {}) do
		list[#list + 1] = o
	end
	for _, o in ipairs(Halo.OPTS) do
		list[#list + 1] = o
	end
	w = {
		tabs = tabs,
		optList = list,
		get = function(s)
			if s == me then return Halo.get() end
			return inner.get(s)
		end,
		set = function(s, k, v)
			if s == me then return Halo.set(k, v) end
			return inner.set(s, k, v)
		end,
		put = function(s, v)
			if s == me then return Halo.put(v) end
			if type(inner.put) == "function" then return inner.put(s, v) end
		end,
		reset = function(s)
			if s == me then return Halo.reset() end
			if type(inner.reset) == "function" then return inner.reset(s) end
		end,
		save = function()
			local ok, e = true, nil
			if Halo.dirty or cur == me then ok, e = Halo.save() end
			if cur ~= me or inner.dirty then
				if type(inner.save) ~= "function" then return ok, e end
				return inner.save()
			end
			return ok, e
		end,
		load = function()
			if cur == me then return Halo.load() end
			if type(inner.load) == "function" then return inner.load() end
			return false, "Nothing to load"
		end,
		focus = function(s)
			cur = s
			if s ~= me and type(inner.focus) == "function" then return inner.focus(s) end
		end,
		rows = function(s)
			if s == me or type(inner.rows) ~= "function" then return nil end
			return inner.rows(s)
		end,
		found = function()
			if cur == me then return Halo.found() end
			if type(inner.found) == "function" then return inner.found() end
			return ""
		end,
		opts = function()
			local base = {}
			if hasOpts then
				local x = inner.opts()
				if type(x) == "table" then
					for k, v in pairs(x) do
						base[k] = v
					end
				end
			end
			return Halo.opts(base)
		end,
		setOpt = function(k, v)
			if Halo.KEYS[k] then return Halo.setOpt(k, v) end
			return inner.setOpt(k, v)
		end,
		gun = function()
			if cur == me or type(inner.gun) ~= "function" then return nil end
			return inner.gun()
		end,
	}
	if type(inner.hat) == "function" then
		w.hat = function(s)
			if s == me then return nil end
			return inner.hat(s)
		end
	end
	setmetatable(w, {
		__index = function(_, k)
			if k == "dirty" then return inner.dirty or Halo.dirty == true end
			return inner[k]
		end,
		__newindex = function(_, k, v)
			inner[k] = v
		end,
	})
	wraps[inner] = w
	return w
end

function Halo.init(context)
	ctx = context
	Spin = ctx.Core.Halo
	Halo.load()
end

return Halo
