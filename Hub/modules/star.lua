local Star = {}

Star.SPEEDS = { { 1, "Slow" }, { 4, "Normal" }, { 8, "Fast" }, { 16, "Turbo" } }
Star.DIRS = { { 1, "Normal" }, { -1, "Reverse" } }
Star.AXES = { { "z", "Windmill" }, { "y", "Turntable" }, { "x", "Flip" } }
Star.OPTS = {
	{ "starSpin", "Star spins" },
	{ "starSpeed", "Star speed", "choice", Star.SPEEDS },
	{ "starDir", "Star direction", "choice", Star.DIRS },
	{ "starAxis", "Star spins like a", "choice", Star.AXES },
}
Star.KEYS = { starSpin = "on", starSpeed = "speed", starDir = "dir", starAxis = "axis" }
Star.HINT = "Move and turn the star, and pick how it spins. Save keeps it for next time."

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

function Star.cfg()
	return Spin.cfg
end

function Star.clean(saved)
	local c = Spin.cfg
	if type(saved) ~= "table" then return c end
	if type(saved.on) == "boolean" then c.on = saved.on end
	c.speed = num(saved.speed, 0, 40) or c.speed
	if saved.dir == 1 or saved.dir == -1 then c.dir = saved.dir end
	if okChoice(Star.AXES, saved.axis) then c.axis = saved.axis end
	if type(saved.p) == "table" then
		for k = 1, 6 do
			c.p[k] = num(saved.p[k], -1e4, 1e4) or c.p[k]
		end
	end
	return c
end

function Star.load()
	local raw = ctx.FS.read(Spin.SAVE)
	if not raw then return false, "Nothing saved for the star yet" end
	local ok, saved = pcall(ctx.jsonDecode, raw)
	if not ok or type(saved) ~= "table" then return false, "The saved star file couldn't be read" end
	Star.clean(saved)
	Star.dirty = false
	return true
end

function Star.save()
	local c = Spin.cfg
	local ok = ctx.FS.write(Spin.SAVE, ctx.jsonEncode({ on = c.on, speed = c.speed, dir = c.dir, axis = c.axis, p = { c.p[1], c.p[2], c.p[3], c.p[4], c.p[5], c.p[6] } }))
	if not ok then return false, "your executor can't write files" end
	Star.dirty = false
	return true
end

function Star.get()
	local p = Spin.cfg.p
	return { p[1], p[2], p[3], p[4], p[5], p[6] }
end

function Star.set(k, v)
	v = num(v, -1e4, 1e4)
	if not v or k < 1 or k > 6 then return end
	Spin.cfg.p[k] = v
	Star.dirty = true
end

function Star.put(v)
	if type(v) ~= "table" then return end
	for k = 1, 6 do
		Star.set(k, v[k])
	end
end

function Star.reset()
	Star.put({ 0, 0, 0, 0, 0, 0 })
end

function Star.opts(into)
	local c = Spin.cfg
	into = into or {}
	into.starSpin, into.starSpeed, into.starDir, into.starAxis = c.on, c.speed, c.dir, c.axis
	return into
end

function Star.setOpt(key, v)
	local field = Star.KEYS[key]
	if not field then return false end
	local c = Spin.cfg
	if field == "on" then
		c.on = v == true
	elseif field == "speed" then
		c.speed = num(v, 0, 40) or c.speed
	elseif field == "dir" then
		if v == 1 or v == -1 then c.dir = v end
	elseif okChoice(Star.AXES, v) then
		c.axis = v
	end
	Star.save()
	return true
end

function Star.found()
	local c = Spin.cfg
	return "Star  ·  " .. (c.on and ("spinning like a " .. string.lower(Star.AXES[c.axis == "y" and 2 or c.axis == "x" and 3 or 1][2])) or "standing still")
end

function Star.worn()
	return Spin.want ~= nil and Spin.seen ~= nil and os.clock() - Spin.seen < 3
end

function Star.alone()
	if alone then return alone end
	local cur = 1
	alone = setmetatable({
		title = "Star",
		tabs = { "Star" },
		hint = Star.HINT,
		marker = false,
		optList = Star.OPTS,
		optTitle = "Spin",
		get = function() return Star.get() end,
		set = function(_, k, v) Star.set(k, v) end,
		put = function(_, v) Star.put(v) end,
		reset = function() Star.reset() end,
		save = function() return Star.save() end,
		load = function() return Star.load() end,
		opts = function() return Star.opts() end,
		setOpt = function(k, v) return Star.setOpt(k, v) end,
		found = function() return Star.found() end,
		focus = function(tab) cur = tab end,
		alive = function() return Star.worn() end,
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
	}, { __index = function(_, k) if k == "dirty" then return Star.dirty == true end end })
	return alone
end

function Star.wrap(inner)
	if not Star.worn() then return inner end
	if inner == nil then return Star.alone() end
	local w = wraps[inner]
	if w then return w end
	local tabs = {}
	for i, name in ipairs(type(inner.tabs) == "table" and inner.tabs or { "Gun", "Screen", "Muzzle" }) do
		tabs[i] = name
	end
	tabs[#tabs + 1] = "Star"
	local me = #tabs
	local cur = 1
	local hasOpts = type(inner.optList) == "table" and type(inner.opts) == "function"
	local list = {}
	for _, o in ipairs(hasOpts and inner.optList or {}) do
		list[#list + 1] = o
	end
	for _, o in ipairs(Star.OPTS) do
		list[#list + 1] = o
	end
	w = {
		tabs = tabs,
		optList = list,
		get = function(s)
			if s == me then return Star.get() end
			return inner.get(s)
		end,
		set = function(s, k, v)
			if s == me then return Star.set(k, v) end
			return inner.set(s, k, v)
		end,
		put = function(s, v)
			if s == me then return Star.put(v) end
			if type(inner.put) == "function" then return inner.put(s, v) end
		end,
		reset = function(s)
			if s == me then return Star.reset() end
			if type(inner.reset) == "function" then return inner.reset(s) end
		end,
		save = function()
			local ok, e = true, nil
			if Star.dirty or cur == me then ok, e = Star.save() end
			if cur ~= me or inner.dirty then
				if type(inner.save) ~= "function" then return ok, e end
				return inner.save()
			end
			return ok, e
		end,
		load = function()
			if cur == me then return Star.load() end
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
			if cur == me then return Star.found() end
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
			return Star.opts(base)
		end,
		setOpt = function(k, v)
			if Star.KEYS[k] then return Star.setOpt(k, v) end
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
			if k == "dirty" then return inner.dirty or Star.dirty == true end
			return inner[k]
		end,
		__newindex = function(_, k, v)
			inner[k] = v
		end,
	})
	wraps[inner] = w
	return w
end

function Star.init(context)
	ctx = context
	Spin = ctx.Core.Spin
	Star.load()
end

return Star
