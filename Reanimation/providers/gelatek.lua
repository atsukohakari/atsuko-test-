local ctx = nil

local SETTINGS = {
	{ key = "PermanentDeath", type = "toggle", label = "Permadeath", desc = "Waits out the respawn time, then breaks your joints for good so you stop respawning", default = true, group = "Body", applies = "next" },
	{ key = "ServerBreakJoints", type = "toggle", label = "Break joints on the server", desc = "Other players see your limbs move. Without permadeath you respawn after a few seconds", default = true, group = "Body", applies = "next" },
	{ key = "Headless", type = "toggle", label = "Headless", desc = "Removes your head. Permadeath only", default = false, group = "Body", applies = "next" },
	{ key = "DontBreakHairWelds", type = "toggle", label = "Keep hair on head", desc = "Hair and face hats stay on your head. Not with permadeath", default = false, group = "Body", applies = "next" },
	{ key = "AnimationsDisabled", type = "toggle", label = "No animations", desc = "No walk or idle animations when you use it on its own", default = false, group = "Body", applies = "next" },
	{ key = "R15ToR6", type = "toggle", label = "R15 to R6", desc = "Puts an R15 body on an R6 rig", default = true, group = "Body", applies = "next" },
	{ key = "AlignReanimate", type = "toggle", label = "Align mode", desc = "Moves limbs with AlignPosition and AlignOrientation instead of CFrame", default = false, group = "Movement", applies = "next" },
	{ key = "FullForceAlign", type = "toggle", label = "Full force align", desc = "Adds a second AlignPosition in align mode", default = false, group = "Movement", applies = "next" },
	{ key = "FasterHeartbeat", type = "toggle", label = "Faster heartbeat", desc = "Moves limbs four times a frame. Can lower fps", default = false, group = "Movement", applies = "next" },
	{ key = "DynamicalVelocity", type = "toggle", label = "Moving velocity", desc = "The velocity follows how you move", default = false, group = "Movement", applies = "next" },
	{ key = "OldVelocityMethod", type = "toggle", label = "Old velocity", desc = "Gelatek's older way of moving velocity", default = false, group = "Movement", applies = "next" },
	{ key = "TeleportBackWhenVoided", type = "toggle", label = "Back from the void", desc = "Falling into the void takes you to spawn instead of stopping", default = true, group = "Movement", applies = "next" },
	{ key = "DisableTweaks", type = "toggle", label = "No physics tweaks", desc = "Skips the network and physics tweaks", default = false, group = "Movement", applies = "next" },
	{ key = "Fling", type = "choice", label = "Fling", desc = "Torso flings people you walk into. Bullet sends your left arm to your mouse while you hold click", options = { "Off", "Torso", "Bullet" }, default = "Off", group = "Fling", applies = "next" },
	{ key = "LockBulletOnTorso", type = "toggle", label = "Bullet locks on", desc = "The bullet goes for the torso of the player under your mouse", default = false, group = "Fling", applies = "next" },
	{ key = "OptimizeGame", type = "toggle", label = "Game optimizer", desc = "Runs L8X's game optimizer once", default = false, group = "Extra", applies = "next" },
	{ key = "LoadLibrary", type = "toggle", label = "LoadLibrary", desc = "Adds LoadLibrary for old scripts", default = false, group = "Extra", applies = "next" },
	{ key = "DetailedCredits", type = "toggle", label = "Credits screen", desc = "Shows Gelatek's credits when it starts", default = false, group = "Extra", applies = "next" },
}

local Provider = {
	AtsukoReanimProvider = true,
	id = "gelatek",
	kind = "limb",
	name = "Gelatek",
	credit = "Gelatek, ProductionTakeOne, MyWorld, Mizt, 4eyedfool",
	caps = { fdApi = false, emotes = true, bodyCommands = false, fling = true, bullet = true, stoppable = true, respawnSafe = true, needsR6 = false },
	settings = SETTINGS,
	keep = { GelatekReanimateRun = true, GelatekReanimateConfig = true, TableOfEvents = true, PartDisconnected = true, Stopped = true, RealChar = true, GenesisFDless = true, AtsukoHatFd = true, AtsukoScriptAligns = true, LumenReanim = true },
	FILE = "Reanimation/Limb/Gelatek.lua",
	stopWarning = "Stopping respawns you. Continue?",
	LOAD_LIMIT = 15,
	NEED = 11,
}

local state = {
	mode = nil,
	run = nil,
	source = nil,
	prior = nil,
	linked = false,
	options = nil,
}

local function firstLine(text)
	text = tostring(text)
	return (string.match(text, "^[^\r\n]*")) or text
end

local function holders()
	local list = {}
	local first = ctx and ctx.RG
	local second = ctx and ctx.G
	if type(first) == "table" then
		list[1] = first
	end
	if type(second) == "table" and second ~= first then
		list[#list + 1] = second
	end
	return list
end

local function snapshotFd()
	local out = {}
	for _, t in ipairs(holders()) do
		local okG, g = pcall(function()
			return t.GenesisFDless
		end)
		local okH, h = pcall(function()
			return t.AtsukoHatFd
		end)
		out[#out + 1] = { t = t, g = okG and g or nil, h = okH and h or nil }
	end
	return out
end

local function restoreFd(snap)
	for _, item in ipairs(snap or {}) do
		pcall(function()
			item.t.GenesisFDless = item.g
			item.t.AtsukoHatFd = item.h
		end)
	end
end

local function putFd(value)
	for _, t in ipairs(holders()) do
		pcall(function()
			t.GenesisFDless = value
			t.AtsukoHatFd = value
		end)
	end
end

local function lumen()
	local L = state.lib or (ctx and ctx.genv and ctx.genv.LumenReanim)
	if type(L) == "table" and type(L.isReanimated) == "function" then
		return L
	end
	return nil
end

local function liveRun()
	local r = ctx and ctx.genv and ctx.genv.GelatekReanimateRun
	if type(r) == "table" then
		return r
	end
	return nil
end

function Provider.init(context)
	ctx = context
end

function Provider.available(X)
	if type(X) ~= "table" or not X.loadstring then
		return false, "your executor has no loadstring"
	end
	return true
end

function Provider.config(options)
	options = options or {}
	local cfg = {}
	for _, def in ipairs(SETTINGS) do
		local value = options[def.key]
		if value == nil then
			value = def.default
		end
		cfg[def.key] = value
	end
	local fling = cfg.Fling
	cfg.Fling = nil
	cfg.TorsoFling = fling == "Torso"
	cfg.BulletEnabled = fling == "Bullet"
	cfg.BulletConfig = { RunAfterReanimate = fling == "Bullet", LockBulletOnTorso = cfg.LockBulletOnTorso == true }
	cfg.LockBulletOnTorso = nil
	return cfg
end

function Provider.source()
	if type(state.source) == "string" then
		return state.source
	end
	local src, err = ctx.loadFile(Provider.FILE)
	if type(src) ~= "string" or #src < 200 then
		return nil, err or "couldn't read the Gelatek file"
	end
	state.source = src
	return src
end

function Provider.launch(cfg)
	local src, err = Provider.source()
	if not src then
		return false, err
	end
	local f, cerr = ctx.loadstring(src, "=Gelatek")
	if type(f) ~= "function" then
		return false, firstLine(cerr or "Gelatek would not compile")
	end
	local genv = ctx.genv
	local before = genv.GelatekReanimateRun
	genv.GelatekReanimateConfig = cfg
	local failed = nil
	ctx.spawn(function()
		local ok, e = pcall(f)
		if not ok then
			failed = firstLine(e)
		end
	end)
	local t0 = ctx.now()
	while ctx.now() - t0 < Provider.LOAD_LIMIT do
		local r = genv.GelatekReanimateRun
		if failed then
			return false, failed
		end
		if type(r) == "table" and r ~= before then
			if r.Ready then
				state.run = r
				return true, r
			end
			if r.Stopped then
				return false, "it stopped while starting"
			end
		end
		ctx.wait(0.05)
	end
	return false, failed or "it did not start in time"
end

function Provider.hook(options)
	local hook = {}
	function hook.attach(char, api)
		local cfg = Provider.config(options)
		cfg.HubRig = api.rig
		cfg.HubCharacter = char
		cfg.HubHats = api.hats
		cfg.DetailedCredits = cfg.DetailedCredits and state.run == nil
		local prev = state.run
		if prev and not prev.Stopped and type(prev.Stop) == "function" then
			pcall(prev.Stop)
		end
		local ok, why = Provider.launch(cfg)
		if not ok and ctx.notify then
			pcall(ctx.notify, "Gelatek", "Couldn't move your body: " .. tostring(why), "error", 5)
		end
		return ok
	end
	function hook.detach()
		local r = state.run
		if r and type(r.Stop) == "function" then
			pcall(r.Stop)
		end
	end
	return hook
end

function Provider.lib()
	local L = lumen()
	if L and (tonumber(L.version) or 0) >= Provider.NEED then
		return L
	end
	local lib, err = ctx.loadLib("Reanimate", "LumenReanim", Provider.NEED)
	if type(lib) ~= "table" then
		return nil, err or "couldn't load the script rig"
	end
	return lib
end

function Provider.prepare(entry, run)
	local L, err = Provider.lib()
	if not L then
		return false, err
	end
	if not ctx.world.character() then
		return false, "your character isn't loaded yet"
	end
	local options = run and run.options or {}
	if not (run and run.swap and state.linked) then
		state.prior = snapshotFd()
	end
	state.linked = true
	state.lib = L
	state.mode = "script"
	state.options = options
	local ok, rig = pcall(L.rig, { limb = Provider.hook(options), placeholders = false, hideHealthGui = true, simrad = false, ctrltp = true })
	if not ok or type(rig) ~= "table" then
		state.linked = false
		state.mode = nil
		return false, firstLine(rig or "the rig could not be made")
	end
	putFd(rig)
	return true
end

function Provider.start(run)
	local genv = ctx.genv
	local r = liveRun()
	if r and not r.Stopped then
		return false, "Gelatek is already running"
	end
	if not ctx.world.character() then
		return false, "your character isn't loaded yet"
	end
	state.mode = "solo"
	local ok, why = Provider.launch(Provider.config(run and run.options))
	if not ok then
		Provider.stop(true)
		return false, why
	end
	genv.Reanimated = true
	return true
end

function Provider.isRunning()
	if not ctx then
		return false
	end
	if state.mode == "script" then
		local L = lumen()
		if not L then
			return false
		end
		local ok, on = pcall(L.isReanimated)
		return ok and on == true
	end
	local r = state.run or liveRun()
	return r ~= nil and r.Ready == true and r.Stopped ~= true
end

function Provider.clone()
	local r = state.run or liveRun()
	if r and state.mode == "solo" and typeof(r.Rig) == "Instance" then
		return r.Rig
	end
	return nil
end

function Provider.stop(quiet)
	if not ctx then
		return true
	end
	local hadRun = state.mode ~= nil
	if state.mode == "script" then
		local L = lumen()
		if L and L.isReanimated() then
			pcall(L.stopreanimate)
			local t0 = ctx.now()
			while ctx.now() - t0 < 6 and L.isReanimated() do
				ctx.wait(0.1)
			end
		end
	end
	local r = state.run or liveRun()
	if r and type(r.Stop) == "function" and not r.Stopped then
		pcall(r.Stop)
	end
	ctx.genv.Reanimated = false
	state.mode = nil
	if hadRun then
		pcall(ctx.world.restoreCamera)
		if not quiet then
			local ok, e = pcall(ctx.world.respawn)
			if not ok then
				return false, firstLine(e)
			end
		end
	end
	return true
end

function Provider.reset()
	if not ctx then
		return
	end
	if state.linked then
		restoreFd(state.prior)
	end
	if ctx.genv.Reanimated ~= true then
		ctx.genv.Reanimated = nil
	end
	state.linked = false
	state.prior = nil
	state.run = nil
	state.mode = nil
	state.options = nil
	state.lib = nil
end

function Provider.forget()
	Provider.reset()
	state.source = nil
end

return Provider
