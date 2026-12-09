local DATA_FILE = "Reanimation/data/hina_poses.lua"
local IDLE_MAX = 2
local WALK_MAX = 14

local cloneref = cloneref or function(o)
	return o
end

local genv = (typeof(getgenv) == "function" and getgenv()) or _G

local function hubRead(path)
	local base = type(genv.AtsukoHubRaw) == "string" and genv.AtsukoHubRaw or "https://raw.githubusercontent.com/atsukohakari/atsuko-test-/main/"
	local ok, src = pcall(function()
		if type(genv.AtsukoHubRead) == "function" then
			local got = genv.AtsukoHubRead(path)
			if got or genv.AtsukoHubLocal then
				return got
			end
		end
		return game:HttpGet(base .. path)
	end)
	if ok and type(src) == "string" then
		return src
	end
	return nil
end

local Uhh = genv.AtsukoUhh
if type(Uhh) ~= "table" or (tonumber(Uhh.version) or 0) < 1 then
	local src = hubRead("Hub/UhhMoveset.lua")
	local fn = type(src) == "string" and loadstring(src, "=UhhMoveset")
	Uhh = fn and select(2, pcall(fn)) or nil
	if type(Uhh) ~= "table" then
		warn("[Hina] couldn't load Hub/UhhMoveset.lua")
		return
	end
end

local POSES
do
	local src = hubRead(DATA_FILE)
	local fn = type(src) == "string" and loadstring(src, "=HinaPoses")
	POSES = fn and select(2, pcall(fn)) or nil
	if type(POSES) ~= "table" or type(POSES.clips) ~= "table" then
		warn("[Hina] couldn't load the pose data")
		return
	end
end

local U = Uhh.new({
	title = "Hina (moves)",
	short = "hina",
	hint = "Start a limb reanimate, then run this to move like Sorasaki Hina.",
	global = "AtsukoHinaMoves",
})
if not U then
	return
end

local CF = CFrame.new
local IDENT = CFrame.identity
local FPS = tonumber(POSES.fps) or 30
local ORDER = { "Neck", "RightShoulder", "LeftShoulder", "RightHip", "LeftHip" }

local CONV = {
	Neck = IDENT,
	RightShoulder = IDENT,
	LeftShoulder = IDENT,
	RightHip = IDENT,
	LeftHip = IDENT,
}

local function lumen()
	local L = genv.LumenReanim
	if type(L) == "table" and type(L.setPose) == "function" then
		return L
	end
	return nil
end

local function quatSlerp(a0, a1, a2, a3, b0, b1, b2, b3, t)
	local d = a0 * b0 + a1 * b1 + a2 * b2 + a3 * b3
	if d < 0 then
		b0, b1, b2, b3, d = -b0, -b1, -b2, -b3, -d
	end
	local x, y, z, w = a0 + t * (b0 - a0), a1 + t * (b1 - a1), a2 + t * (b2 - a2), a3 + t * (b3 - a3)
	local n = math.sqrt(x * x + y * y + z * z + w * w)
	if n < 1e-6 then
		return 0, 0, 0, 1
	end
	return x / n, y / n, z / n, w / n
end

local function jointCF(clip, joint, f0, f1, fr)
	local arr = clip[joint]
	if type(arr) ~= "table" then
		return IDENT
	end
	local i0, i1 = f0 * 4, f1 * 4
	local x, y, z, w = quatSlerp(arr[i0 + 1], arr[i0 + 2], arr[i0 + 3], arr[i0 + 4], arr[i1 + 1], arr[i1 + 2], arr[i1 + 3], arr[i1 + 4], fr)
	local raw = CF(0, 0, 0, x, y, z, w)
	local c = CONV[joint]
	if c and c ~= IDENT then
		return c * raw * c:Inverse()
	end
	return raw
end

local Play = { clock = 0, state = "idle", lastPos = nil }

local function speedOf(dt)
	local L = lumen()
	local cf = L and type(L.rootCF) == "function" and L.rootCF() or nil
	if typeof(cf) ~= "CFrame" or not dt or dt <= 0 then
		return 0
	end
	local p = cf.Position
	local sp = 0
	if Play.lastPos then
		local d = p - Play.lastPos
		sp = Vector3.new(d.X, 0, d.Z).Magnitude / dt
	end
	Play.lastPos = p
	return sp
end

local function pickState(dt)
	local sp = speedOf(dt)
	if sp < IDLE_MAX then
		return "idle"
	elseif sp < WALK_MAX then
		return "walk"
	end
	return "run"
end

local function poser(dt)
	dt = tonumber(dt) or (1 / 60)
	local want = pickState(dt)
	if want ~= Play.state then
		Play.state = want
		Play.clock = 0
	end
	local clip = POSES.clips[Play.state] or POSES.clips.idle
	if type(clip) ~= "table" then
		return nil
	end
	Play.clock = Play.clock + dt
	local frames = clip.frames or 1
	local pos = Play.clock * FPS
	if clip.loop then
		pos = pos % frames
	else
		pos = math.min(pos, frames - 1)
	end
	local f0 = math.floor(pos)
	local fr = pos - f0
	local f1 = f0 + 1
	if clip.loop then
		f1 = f1 % frames
	else
		f1 = math.min(f1, frames - 1)
	end
	local out = { IDENT }
	for i, joint in ipairs(ORDER) do
		out[i + 1] = jointCF(clip, joint, f0, f1, fr)
	end
	out.w = 1
	return out
end

U.poser = poser

U.add(function()
	local m = {}
	m.ModuleType = "MOVESET"
	m.Name = "Hina (moves)"
	m.InternalName = "HINAMOVES"
	m.Description = ""
	m.Assets = {}
	local prev = nil
	local installed = false
	m.Init = function()
		local L = lumen()
		if not L then
			U.K.say("Start a limb reanimate first, then run Hina", "info", 5)
			return
		end
		prev = type(L.getPose) == "function" and L.getPose() or nil
		Play.clock = 0
		Play.state = "idle"
		Play.lastPos = nil
		L.setPose(poser)
		installed = true
	end
	m.Update = function()
		if not installed then
			local L = lumen()
			if L then
				prev = type(L.getPose) == "function" and L.getPose() or nil
				L.setPose(poser)
				installed = true
			end
		end
	end
	m.Destroy = function()
		local L = lumen()
		if L and installed then
			L.setPose(prev)
		end
		installed = false
	end
	return m
end)

U.run()
