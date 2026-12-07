local Registry = loadmodule("Reanimation/providers/registry.lua")
local Gelatek = loadmodule("Reanimation/providers/gelatek.lua")
local Atsuko = loadmodule("Reanimation/providers/atsuko.lua")

local toasts = {}
local function note(title, text, kind)
	toasts[#toasts + 1] = title .. "|" .. text .. "|" .. tostring(kind)
end

local function world(over)
	local w = {
		calls = {},
		r15 = false,
		accessories = { ["Pal Hair"] = true },
		hasChar = true,
	}
	w.isR15 = function()
		return w.r15
	end
	w.hasAccessory = function(name)
		return w.accessories[name] == true
	end
	w.character = function()
		return w.hasChar and { Name = "Character" } or nil
	end
	w.workspace = function()
		return { Name = "Workspace" }
	end
	w.restoreCamera = function()
		w.calls[#w.calls + 1] = "camera"
	end
	w.respawn = function()
		w.calls[#w.calls + 1] = "respawn"
		return true
	end
	for k, v in pairs(over or {}) do
		w[k] = v
	end
	return w
end

local function newCtx(over)
	local ctx = {
		G = {},
		genv = {},
		X = {},
		world = world(),
		vec3 = function(x, y, z)
			return { x = x, y = y, z = z }
		end,
		loadFile = function(rel)
			return string.rep("-- fake source\n", 20)
		end,
		loadstring = function(src, name)
			return function() end
		end,
		notify = note,
		wait = task.wait,
		now = time,
		spawn = task.spawn,
		delay = task.delay,
		log = function() end,
	}
	for k, v in pairs(over or {}) do
		ctx[k] = v
	end
	return ctx
end

local function flat(t)
	return table.concat(t, ",")
end

local function run(options)
	return { options = options or {}, notify = note }
end

local FULL = {}
for _, n in ipairs({ "loadstring", "request", "getcustomasset", "readfile", "writefile", "delfile", "isfile", "isfolder", "makefolder", "listfiles", "firetouchinterest", "getobjects" }) do
	FULL[n] = true
end

T.section("prov_limb: the providers pass the registry's validation")
for _, P in ipairs({ Gelatek, Atsuko }) do
	T.eq(#Registry.validate(P), 0, P.id .. ": " .. table.concat(Registry.validate(P), ";"))
end
T.eq(Gelatek.kind .. Atsuko.kind, "limbhat")
T.eq(Gelatek.caps.fdApi, false, "a limb provider does not claim an FDless API")
T.eq(Gelatek.caps.bullet, true)
T.eq(Gelatek.caps.respawnSafe, true, "a script on Gelatek takes the new body after a respawn")
T.eq(Gelatek.stopWarning, "Stopping respawns you. Continue?")
T.eq(Gelatek.FILE, "Reanimation/Limb/Gelatek.lua")
T.eq(#Gelatek.settings, 18)
T.eq(#Atsuko.settings, 5)
for _, P in ipairs({ Gelatek, Atsuko }) do
	T.ok(P.blurb == nil or (type(P.blurb) == "string" and #P.blurb > 10), P.id .. " has no blurb or a real one")
	for _, def in ipairs(P.settings) do
		T.ok(def.label ~= nil and def.desc ~= nil and def.group ~= nil, P.id .. "." .. def.key .. " has a label, a description and a group")
	end
end
T.ok(string.find(Gelatek.credit, "Gelatek", 1, true) ~= nil, "Gelatek's credit stays")

T.section("prov_limb: Gelatek turns the hub options into GelatekReanimateConfig")
do
	Gelatek.init(newCtx())
	local cfg = Gelatek.config({})
	T.eq(cfg.PermanentDeath, true)
	T.eq(cfg.ServerBreakJoints, true)
	T.eq(cfg.R15ToR6, true)
	T.eq(cfg.TorsoFling, false)
	T.eq(cfg.BulletEnabled, false)
	T.eq(cfg.Fling, nil, "the hub's own key is not passed on")
	T.eq(cfg.BulletConfig.RunAfterReanimate, false)
	cfg = Gelatek.config({ Fling = "Torso" })
	T.eq(cfg.TorsoFling, true)
	T.eq(cfg.BulletEnabled, false)
	cfg = Gelatek.config({ Fling = "Bullet", LockBulletOnTorso = true, Headless = true })
	T.eq(cfg.BulletEnabled, true)
	T.eq(cfg.BulletConfig.RunAfterReanimate, true, "the bullet follows the mouse")
	T.eq(cfg.BulletConfig.LockBulletOnTorso, true)
	T.eq(cfg.LockBulletOnTorso, nil)
	T.eq(cfg.Headless, true)
	for _, key in ipairs({ "AnimationsDisabled", "DontBreakHairWelds", "AlignReanimate", "FullForceAlign", "FasterHeartbeat", "DynamicalVelocity", "OldVelocityMethod", "TeleportBackWhenVoided", "DisableTweaks", "OptimizeGame", "LoadLibrary", "DetailedCredits" }) do
		T.ok(cfg[key] ~= nil, key .. " is passed to Gelatek")
	end
end

local function gelatekCtx(over)
	local ctx = newCtx(over)
	ctx.loadFile = function()
		return string.rep("x", 300)
	end
	ctx.loadstring = function()
		return function()
			local cfg = ctx.genv.GelatekReanimateConfig
			local r = { Ready = false, Stopped = false, cfg = cfg }
			r.Stop = function()
				r.Stopped = true
				ctx.stops = (ctx.stops or 0) + 1
			end
			ctx.genv.GelatekReanimateRun = r
			task.wait(0.1)
			r.Ready = true
		end
	end
	return ctx
end

T.section("prov_limb: Gelatek on its own starts, runs and stops")
do
	local ctx = gelatekCtx()
	Gelatek.init(ctx)
	Gelatek.reset()
	T.eq(Gelatek.available({ loadstring = true }), true)
	T.eq(Gelatek.available({}), false)
	local ok, why = Gelatek.start(run({ Fling = "Torso" }))
	T.eq(ok, true, tostring(why))
	T.eq(ctx.genv.Reanimated, true)
	T.eq(Gelatek.isRunning(), true)
	T.eq(ctx.genv.GelatekReanimateConfig.TorsoFling, true, "the options reach the file")
	T.eq(ctx.genv.GelatekReanimateConfig.HubRig, nil, "on its own it makes its own rig")
	local again, whyAgain = Gelatek.start(run({}))
	T.eq(again, false)
	T.eq(whyAgain, "Gelatek is already running")
	T.eq(Gelatek.stop(), true)
	T.eq(ctx.stops, 1, "the file's own stop runs")
	T.eq(Gelatek.isRunning(), false)
	T.eq(flat(ctx.world.calls), "camera,respawn", "stopping gives the camera back and respawns")
	Gelatek.reset()
end

T.section("prov_limb: Gelatek start failures")
do
	local ctx = gelatekCtx()
	ctx.loadFile = function()
		return nil, "no network"
	end
	Gelatek.init(ctx)
	Gelatek.forget()
	local ok, why = Gelatek.start(run({}))
	T.eq(ok, false)
	T.eq(why, "no network")
	ctx = gelatekCtx()
	ctx.loadstring = function()
		return nil, "line 3: oops\nmore"
	end
	Gelatek.init(ctx)
	Gelatek.forget()
	ok, why = Gelatek.start(run({}))
	T.eq(ok, false)
	T.eq(why, "line 3: oops", "only the first line of the error")
	ctx = gelatekCtx()
	ctx.loadstring = function()
		return function()
			error("boom")
		end
	end
	Gelatek.init(ctx)
	Gelatek.forget()
	ok, why = Gelatek.start(run({}))
	T.eq(ok, false)
	T.ok(string.find(tostring(why), "boom", 1, true) ~= nil, "a crash in the file is reported")
	ctx = gelatekCtx()
	ctx.loadstring = function()
		return function() end
	end
	Gelatek.init(ctx)
	Gelatek.forget()
	local limit = Gelatek.LOAD_LIMIT
	Gelatek.LOAD_LIMIT = 0.3
	ok, why = Gelatek.start(run({}))
	Gelatek.LOAD_LIMIT = limit
	T.eq(ok, false)
	T.eq(why, "it did not start in time")
	ctx = gelatekCtx()
	ctx.world.hasChar = false
	Gelatek.init(ctx)
	Gelatek.forget()
	ok, why = Gelatek.start(run({}))
	T.eq(ok, false)
	T.eq(why, "your character isn't loaded yet")
	Gelatek.reset()
end

T.section("prov_limb: a script on Gelatek gets the script rig in limb mode")
do
	local ctx = gelatekCtx()
	local live = false
	local made = {}
	local lib = {
		version = 11,
		isReanimated = function()
			return live
		end,
		stopreanimate = function()
			live = false
		end,
		rig = function(cfg)
			local r = { cfg = cfg, marker = "limbrig" }
			made[#made + 1] = r
			return r
		end,
	}
	ctx.RG = ctx.G
	ctx.loadLib = function()
		return lib
	end
	ctx.G.GenesisFDless = "before"
	ctx.G.AtsukoHatFd = "hat before"
	Gelatek.init(ctx)
	Gelatek.forget()
	local ok, why = Gelatek.prepare({ name = "R6", path = "Scripts/Hat/R6.lua" }, run({ Headless = true }))
	T.eq(ok, true, tostring(why))
	T.eq(ctx.G.GenesisFDless.marker, "limbrig", "FDless scripts get the limb rig")
	T.eq(ctx.G.AtsukoHatFd.marker, "limbrig", "and so do the hub's own scripts")
	local cfg = made[1].cfg
	T.eq(type(cfg.limb), "table", "the rig is told to hand the body to Gelatek")
	T.eq(cfg.placeholders, false)
	T.eq(cfg.simrad, false, "Gelatek keeps the simulation radius itself")
	live = true
	T.eq(Gelatek.isRunning(), true, "running follows the rig")
	local handed = {}
	local okA = cfg.limb.attach({ Name = "Body" }, { rig = "RIG", hats = function(list)
		handed[#handed + 1] = list
	end })
	T.eq(okA, true)
	local sent = ctx.genv.GelatekReanimateConfig
	T.eq(sent.HubRig, "RIG", "Gelatek moves the body on the script's rig")
	T.eq(sent.HubCharacter.Name, "Body")
	T.eq(type(sent.HubHats), "function", "freed hats go back to the rig")
	T.eq(sent.Headless, true)
	local first = ctx.genv.GelatekReanimateRun
	cfg.limb.attach({ Name = "Respawned" }, { rig = "RIG", hats = function() end })
	T.eq(first.Stopped, true, "a new body stops the old run first")
	T.eq(ctx.genv.GelatekReanimateConfig.HubCharacter.Name, "Respawned")
	T.eq(ctx.genv.GelatekReanimateConfig.DetailedCredits, false, "the credits only show the first time")
	cfg.limb.detach()
	T.eq(ctx.genv.GelatekReanimateRun.Stopped, true, "the rig stopping stops Gelatek")
	T.eq(Gelatek.stop(true), true)
	T.eq(live, false, "stopping stops the rig")
	Gelatek.reset()
	T.eq(ctx.G.GenesisFDless, "before", "the old values come back")
	T.eq(ctx.G.AtsukoHatFd, "hat before")
end

T.section("prov_limb: Gelatek needs the newer script rig")
do
	local ctx = gelatekCtx()
	local old = { version = 10, isReanimated = function() return false end, rig = function() return {} end }
	ctx.genv.LumenReanim = old
	local asked = nil
	ctx.loadLib = function(name, key, need)
		asked = need
		return nil, "no network"
	end
	Gelatek.init(ctx)
	Gelatek.forget()
	local ok, why = Gelatek.prepare({ name = "R6" }, run({}))
	T.eq(ok, false)
	T.eq(why, "no network")
	T.eq(asked, 11, "version 10 has no limb mode")
	Gelatek.reset()
end

T.section("prov_limb: Atsuko prepare, start and stop")
do
	local rigs = {}
	local live = false
	local readyAt = nil
	local lib = {
		version = 10,
		isReanimated = function()
			return live
		end,
		stopreanimate = function()
			live = false
		end,
		reanimate = function(cfg)
			live = true
			readyAt = time() + 1
			lib.lastCfg = cfg
			return { isReady = function() return time() >= readyAt end }
		end,
		rig = function(cfg)
			local r = { cfg = cfg, marker = "rig" }
			rigs[#rigs + 1] = r
			return r
		end,
		driver = function()
			return { name = "driver" }
		end,
		commands = { { id = "fly" } },
	}
	local ctx = newCtx()
	ctx.genv.LumenReanim = lib
	ctx.loadLib = function(name, key, need)
		return lib
	end
	Atsuko.init(ctx)
	T.eq(Atsuko.available({ loadstring = true }), true)
	T.eq(Atsuko.available({}), false)
	ctx.G.GenesisFDless = "previous"
	local ok = Atsuko.prepare({ name = "Last Star" }, run({ placeholders = false, ghostTransparency = 0.9 }))
	T.eq(ok, true)
	T.eq(ctx.G.GenesisFDless.marker, "rig", "the rig is preseeded for the script")
	T.eq(ctx.G.GenesisFDless.cfg.placeholders, false)
	T.eq(ctx.G.GenesisFDless.cfg.ghostTransparency, 0.9)
	T.eq(ctx.G.GenesisFDless.cfg.ctrltp, true, "unset options use the defaults")
	Atsuko.reset()
	T.eq(ctx.G.GenesisFDless, "previous", "the previous value comes back")
	ctx.G.GenesisFDless = nil
	ctx.genv.AtsukoHatFd = "left over"
	ok = Atsuko.prepare({ name = "Dubstep Gun", native = true }, run({}))
	T.eq(ok, true)
	T.eq(ctx.G.GenesisFDless.marker, "rig", "the hub's own scripts get the rig in the guard too, they just don't use it")
	T.eq(ctx.genv.AtsukoHatFd, nil, "and AtsukoHatFd is empty, so they take Script Reanimate")
	Atsuko.reset()
	T.eq(ctx.G.GenesisFDless, nil)

	T.eq(Atsuko.isRunning(), false)
	local t0 = time()
	ok = Atsuko.start(run({}))
	T.eq(ok, true)
	T.ok(time() - t0 >= 1, "start waited for ready")
	T.eq(Atsuko.isRunning(), true)
	T.eq(Atsuko.driver().name, "driver")
	T.eq(Atsuko.commands()[1].id, "fly")
	T.eq(Atsuko.stop(), true)
	T.eq(Atsuko.isRunning(), false)
	T.eq(Atsuko.stop(), true)

	lib.isReanimated = function()
		return live
	end
	lib.reanimate = function()
		live = true
		return { isReady = function() return false end }
	end
	ok = Atsuko.start(run({}))
	T.eq(ok, false, "never ready gives a clear failure")
	Atsuko.stop()

	lib.reanimate = function()
		error("no character\nmore", 0)
	end
	local _, why = Atsuko.start(run({}))
	T.eq(why, "no character")
	ctx.loadLib = function()
		return nil, "couldn't download Reanimate"
	end
	ctx.genv.LumenReanim = nil
	ok, why = Atsuko.prepare({ name = "x" }, run({}))
	T.eq(ok, false)
	T.eq(why, "couldn't download Reanimate")
	T.eq(Atsuko.isRunning(), false)
	T.eq(Atsuko.driver(), nil)
	T.eq(Atsuko.commands(), nil)
end


T.section("prov_limb: Atsuko takes the library only at the right version")
do
	local oldLib = { version = 9, isReanimated = function() return false end, rig = function() return { marker = "old" } end }
	local newLib = { version = 10, isReanimated = function() return false end, rig = function() return { marker = "new" } end }
	local ctx = newCtx()
	ctx.genv.LumenReanim = oldLib
	local args = nil
	ctx.loadLib = function(name, key, need)
		args = name .. "|" .. key .. "|" .. tostring(need)
		return newLib
	end
	Atsuko.init(ctx)
	local lib = Atsuko.lib()
	T.eq(lib, newLib, "an older copy is too old, so the real one is loaded")
	T.eq(args, "Reanimate|LumenReanim|10")
	args = nil
	ctx.genv.LumenReanim = newLib
	T.eq(Atsuko.lib(), newLib)
	T.eq(args, nil, "a current library is not loaded again")
	ctx.genv.LumenReanim = { isReanimated = function() return false end }
	T.eq(Atsuko.lib() ~= nil, true)
	T.eq(args, "Reanimate|LumenReanim|10", "a library with no version is not trusted")
	ctx.genv.LumenReanim = nil
	ctx.loadLib = function()
		return nil
	end
	local none, why = Atsuko.lib()
	T.eq(none, nil)
	T.eq(why, "couldn't load Script Reanimate")
end

T.section("prov_limb: Atsuko when the rig cannot be built or the reanimate is stale")
do
	local live = true
	local stopped = 0
	local lib = {
		version = 10,
		isReanimated = function()
			return live
		end,
		stopreanimate = function()
			stopped = stopped + 1
			live = false
		end,
		rig = function()
			error("rig broke\nmore", 0)
		end,
		reanimate = function()
			live = true
			return { isReady = function() return true end }
		end,
	}
	local ctx = newCtx()
	ctx.genv.LumenReanim = lib
	ctx.G.GenesisFDless = "previous"
	Atsuko.init(ctx)
	local ok, why = Atsuko.prepare({ name = "x" }, run({}))
	T.eq(ok, false)
	T.eq(why, "rig broke")
	T.eq(ctx.G.GenesisFDless, "previous", "a failed rig leaves the global as it was")
	ctx.G.GenesisFDless = "changed later"
	Atsuko.reset()
	T.eq(ctx.G.GenesisFDless, "changed later", "a failed prepare claimed nothing, so reset leaves the global alone")
	ctx.G.GenesisFDless = "previous"
	T.eq(Atsuko.start(run({})), true)
	T.eq(stopped, 1, "a stale reanimate is stopped before the new one starts")
	Atsuko.stop()

	lib.reanimate = function()
		live = true
		return { isReady = function() return false end }
	end
	lib.isReanimated = function()
		return live
	end
	local calls = 0
	local liveObj = { isReady = function()
		calls = calls + 1
		if calls == 3 then
			live = false
		end
		return false
	end }
	lib.reanimate = function()
		live = true
		return liveObj
	end
	ok, why = Atsuko.start(run({}))
	T.eq(ok, false)
	T.eq(why, "it stopped while getting ready")
	lib.reanimate = function()
		return nil
	end
	ok, why = Atsuko.start(run({}))
	T.eq(why, "Script Reanimate could not start")
end

T.section("prov_limb: a hub-native script gets the rig and the library is ensured")
do
	local loads = 0
	local lib = { version = 10, isReanimated = function() return false end, rig = function() return { marker = "rig" } end }
	local ctx = newCtx()
	ctx.loadLib = function()
		loads = loads + 1
		return lib
	end
	Atsuko.init(ctx)
	T.eq(Atsuko.prepare({ native = true }, run({})), true)
	T.eq(loads, 1, "the library is made ready for the script")
	T.eq(ctx.G.GenesisFDless.marker, "rig")
	Atsuko.reset()
	ctx.loadLib = function()
		return nil, "no network"
	end
	local ok, why = Atsuko.prepare({ native = true }, run({}))
	T.eq(ok, false)
	T.eq(why, "no network")
end


T.section("prov_limb: with nothing saved every shipped provider uses its defaults")
do
	local Fdless = loadmodule("Reanimation/providers/fdless.lua")
	local reg = Registry.new({ S = {}, X = FULL, settle = 0 })
	local all = { Atsuko, Fdless, Gelatek }
	T.eq(#Registry.validate(Fdless), 0, table.concat(Registry.validate(Fdless), ";"))
	T.ok(Fdless.blurb == nil or (type(Fdless.blurb) == "string" and #Fdless.blurb > 10), "fdless has no blurb or a real one")
	for _, P in ipairs(all) do
		T.eq(reg:register(P), true, P.id .. " registers")
	end
	local checked = 0
	for _, P in ipairs(all) do
		local got = reg:optionsOf(P.id)
		for _, def in ipairs(P.settings) do
			T.eq(got[def.key], def.default, P.id .. "." .. def.key .. " starts at its default")
			checked = checked + 1
		end
	end
	T.eq(checked, 5 + 15 + 18, "every option of every provider was looked at")
	T.eq(reg:optionsOf("fdless").fling, true, "fling is on out of the box")
	T.eq(reg:optionsOf("fdless").flingtargetting, 3)
	local ok, clean = reg:setOption("fdless", "fling", false)
	T.eq(ok, true)
	T.eq(clean, false)
	T.eq(reg:optionsOf("fdless").fling, false)
	T.eq(reg:optionsOf("fdless").clickfling, false, "other options are untouched")
end
