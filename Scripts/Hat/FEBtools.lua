local OWNER = 10959525032
local HAT_ID = "136882730235990"

local cloneref = cloneref or function(o)
	return o
end
local Players = cloneref(game:GetService("Players"))
local Player = Players.LocalPlayer
if not Player or Player.UserId ~= OWNER then
	warn("[FE Btools] this script is private")
	return
end

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
local Uhh = genv.AtsukoUhh
if type(Uhh) ~= "table" or (tonumber(Uhh.version) or 0) < 1 then
	local base = type(genv.AtsukoHubRaw) == "string" and genv.AtsukoHubRaw or "https://raw.githubusercontent.com/atsukohakari/atsuko-test-/main/"
	local ok, src = pcall(function()
		if type(genv.AtsukoHubRead) == "function" then
			local got = genv.AtsukoHubRead("Hub/UhhMoveset.lua")
			if got or genv.AtsukoHubLocal then
				return got
			end
		end
		return game:HttpGet(base .. "Hub/UhhMoveset.lua")
	end)
	local fn = ok and type(src) == "string" and loadstring(src, "=UhhMoveset")
	Uhh = fn and select(2, pcall(fn)) or nil
	if type(Uhh) ~= "table" then
		warn("[FE Btools] couldn't load Hub/UhhMoveset.lua")
		return
	end
end

local U = Uhh.new({
	title = "FE Btools",
	short = "btools",
	jobs = { { "btools", "Btools" } },
	groups = { Btools = "btools" },
	hint = "Btools is the F3X hat on your head.",
	global = "AtsukoFEBtools",
})
if not U then
	return
end

local HttpService = cloneref(game:GetService("HttpService"))
local HatReanimator = U.HatReanimator
local CF, ANG = CFrame.new, CFrame.Angles
local CFI = CF()
local TAU = math.pi * 2

local Hat = {
	FILE = "FEBtoolsHat.json",
	SPEEDS = { { 0, "Stop" }, { 2, "Slow" }, { 6, "Normal" }, { 12, "Fast" }, { 24, "Vortex" } },
	WORDS = { "f3x", "btool" },
	speed = 6,
	ax = 0,
	ay = 0,
	YRATE = 0.6,
	LAY = ANG(math.pi / 2, 0, 0),
	GAP = 0.15,
	want = nil,
	alive = true,
}
Hat.over = { Group = "Btools", Limb = "Head", Offset = CF(0, 1.5, 0), C1 = CFI }
U.Hat = Hat

function Hat.setSpeed(v)
	v = tonumber(v)
	for _, s in ipairs(Hat.SPEEDS) do
		if s[1] == v then
			Hat.speed = v
			return true
		end
	end
	return false
end

local function meshOf(part)
	if part:IsA("MeshPart") then
		return Uhh.digits(part.MeshId), Uhh.digits(part.TextureID)
	end
	local sm = part:FindFirstChildOfClass("SpecialMesh")
	if sm then
		return Uhh.digits(sm.MeshId), Uhh.digits(sm.TextureId)
	end
	return "", ""
end

function Hat.resolve()
	local okR, raw = pcall(function()
		return isfile and isfile(Hat.FILE) and readfile(Hat.FILE)
	end)
	if okR and type(raw) == "string" then
		local okD, saved = pcall(HttpService.JSONDecode, HttpService, raw)
		if okD and type(saved) == "table" and saved.asset == HAT_ID and type(saved.mesh) == "string" then
			Hat.want = saved
			return true
		end
	end
	local ok, objs = pcall(function()
		return game:GetObjects("rbxassetid://" .. HAT_ID)
	end)
	if not ok or type(objs) ~= "table" then
		return false
	end
	for _, o in ipairs(objs) do
		local h = typeof(o) == "Instance" and (o:IsA("BasePart") and o or o:FindFirstChild("Handle", true))
		if h and h:IsA("BasePart") and not Hat.want then
			local mesh, tex = meshOf(h)
			if mesh ~= "" then
				Hat.want = { asset = HAT_ID, mesh = mesh, tex = tex, name = o.Name }
			end
		end
		pcall(function()
			o:Destroy()
		end)
	end
	if Hat.want and writefile then
		pcall(writefile, Hat.FILE, HttpService:JSONEncode(Hat.want))
	end
	return Hat.want ~= nil
end

function Hat.match(rec)
	local w = Hat.want
	if w then
		if w.mesh ~= "" and Uhh.idMatch(rec.MeshId, w.mesh) and (w.tex == "" or rec.TextureId == "" or Uhh.idMatch(rec.TextureId, w.tex)) then
			return true
		end
		if type(w.name) == "string" and w.name ~= "" and rec.Name == w.name then
			return true
		end
	end
	local low = string.lower(rec.Name or "")
	for _, word in ipairs(Hat.WORDS) do
		if string.find(low, word, 1, true) then
			return true
		end
	end
	return false
end

function Hat.tag()
	for _, rec in ipairs(U.records) do
		if rec.Group ~= "Btools" and Hat.match(rec) then
			rec.Group = "Btools"
			rec.weak = nil
			rec.C1 = CFI
			rec.rest = nil
			rec.extra = nil
		end
	end
end

function Hat.reach()
	local rec = U.firstOf("btools")
	local ok, size = pcall(function()
		return rawget(rec.e, "p").Size
	end)
	if ok and typeof(size) == "Vector3" then
		return math.clamp(size.Magnitude / 2, 0.1, 3)
	end
	return 0.8
end

function Hat.turn()
	return ANG(0, Hat.ay, 0) * ANG(Hat.ax, 0, 0) * Hat.LAY
end

function Hat.align()
	local K = U.K
	local ok, c = pcall(function()
		return K.offset("btools")
	end)
	if ok and typeof(c) == "CFrame" then
		return c
	end
	return CFI
end

function Hat.place(dt)
	local step = (tonumber(dt) or 0) * Hat.speed
	Hat.ax = (Hat.ax + step) % TAU
	Hat.ay = (Hat.ay + step * Hat.YRATE) % TAU
	local up = 0.5 + Hat.reach() + Hat.GAP
	local al = Hat.align()
	Hat.over.Offset = CF(0, up, 0) * al * Hat.turn() * al:Inverse()
end

function Hat.options()
	local AL = U.K and U.K.AL
	if not AL then
		return
	end
	AL.optTitle = "Btools"
	AL.optsSaved = true
	AL.optList = { { "spin", "Spin speed", "choice", Hat.SPEEDS } }
	function AL.opts()
		return { spin = Hat.speed }
	end
	function AL.setOpt(key, value)
		if key == "spin" then
			Hat.setSpeed(value)
		end
	end
end

U.add(function()
	local m = {}
	m.ModuleType = "MOVESET"
	m.Name = "FE Btools"
	m.InternalName = "FEBTOOLS"
	m.Description = ""
	m.Assets = {}

	m.LoadConfig = function(save)
		if type(save) == "table" then
			Hat.setSpeed(save.Spin)
		end
	end
	m.SaveConfig = function()
		return { Spin = Hat.speed }
	end

	local hstatechange, hrun, hclim = nil, nil, nil
	local hum = nil
	local justdanced = false
	local pose = "Standing"
	local currentAnim = ""
	local currentAnimInstance = nil
	local currentAnimTrack = nil
	local currentAnimKeyframeHandler = nil
	local currentAnimSpeed = 1.0
	local function resetAnimate()
		if currentAnimTrack then
			currentAnimTrack:Destroy()
		end
		if currentAnimKeyframeHandler then
			currentAnimKeyframeHandler:Disconnect()
		end
		currentAnim = ""
		currentAnimInstance = nil
		currentAnimTrack = nil
		currentAnimKeyframeHandler = nil
		currentAnimSpeed = 1.0
	end
	local animTable = {}
	local animNames = {
		idle = {
			{ id = "http://www.roblox.com/asset/?id=180435571", weight = 9 },
			{ id = "http://www.roblox.com/asset/?id=180435792", weight = 1 },
		},
		walk = { { id = "http://www.roblox.com/asset/?id=180426354", weight = 10 } },
		run = { { id = "http://www.roblox.com/asset/?id=180426354", weight = 10 } },
		jump = { { id = "http://www.roblox.com/asset/?id=125750702", weight = 10 } },
		fall = { { id = "http://www.roblox.com/asset/?id=180436148", weight = 10 } },
		climb = { { id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } },
		sit = { { id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } },
	}

	local function configureAnimationSet(name)
		local fileList = animNames[name]
		animTable[name] = { count = 0, totalWeight = 0, connections = {} }
		for idx, anim in ipairs(fileList) do
			local a = Instance.new("Animation")
			a.Name = name
			a.AnimationId = anim.id
			animTable[name][idx] = { anim = a, weight = anim.weight }
			animTable[name].count += 1
			animTable[name].totalWeight += anim.weight
		end
	end
	for name in pairs(animNames) do
		configureAnimationSet(name)
	end
	local function setAnimationSpeed(speed)
		if speed ~= currentAnimSpeed and currentAnimTrack then
			currentAnimSpeed = speed
			currentAnimTrack:AdjustSpeed(currentAnimSpeed)
		end
	end
	local playAnimation
	local function keyFrameReachedFunc(frameName)
		if frameName == "End" then
			local animSpeed = currentAnimSpeed
			playAnimation(currentAnim, 0.0, hum)
			setAnimationSpeed(animSpeed)
		end
	end
	playAnimation = function(animName, transitionTime, humanoid)
		if justdanced or not animTable[animName] then
			return
		end
		local roll = math.random(1, animTable[animName].totalWeight)
		local idx = 1
		while roll > animTable[animName][idx].weight do
			roll -= animTable[animName][idx].weight
			idx += 1
		end
		local anim = animTable[animName][idx].anim
		if anim ~= currentAnimInstance then
			if currentAnimTrack ~= nil then
				currentAnimTrack:Stop(transitionTime)
				currentAnimTrack:Destroy()
			end
			currentAnimSpeed = 1.0
			currentAnimTrack = humanoid:LoadAnimation(anim)
			currentAnimTrack.Priority = Enum.AnimationPriority.Core
			currentAnimTrack:Play(transitionTime)
			currentAnim = animName
			currentAnimInstance = anim
			if currentAnimKeyframeHandler ~= nil then
				currentAnimKeyframeHandler:Disconnect()
			end
			currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:Connect(keyFrameReachedFunc)
		end
	end
	local function map(x, inMin, inMax, outMin, outMax)
		return (x - inMin) * (outMax - outMin) / (inMax - inMin) + outMin
	end
	local sndpoint = nil

	m.Init = function(figure)
		Hat.alive = true
		table.insert(HatReanimator.HatCFrameOverride, Hat.over)
		Hat.options()
		task.spawn(function()
			Hat.resolve()
			Hat.tag()
		end)
		task.delay(4, function()
			if Hat.alive and U.K.alive and not U.firstOf("btools") then
				U.K.say("Wear the F3X hat (" .. HAT_ID .. ") and it spins on your head", "info", 5)
			end
		end)
		hum = figure:FindFirstChild("Humanoid")
		hum.AutoRotate = true
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		resetAnimate()
		playAnimation("fall", 0.3, hum)
		sndpoint = Instance.new("Attachment")
		sndpoint.Name = "rbxcharactersounds"
		sndpoint.Parent = figure:FindFirstChild("Torso") or hum.RootPart
		local function makesound(name, id)
			local sound = Instance.new("Sound")
			sound.SoundId = id
			sound.Parent = sndpoint
			sound.RollOffMinDistance = 5
			sound.RollOffMaxDistance = 150
			sound.Volume = 0.85
			sound.Name = name
			return sound
		end
		local run = makesound("Running", "rbxasset://sounds/action_footsteps_plastic.mp3")
		run.Looped = true
		run.PlaybackSpeed = 2
		run.Volume = 1
		local swim = makesound("Swimming", "rbxasset://sounds/action_swim.mp3")
		swim.Looped = true
		swim.PlaybackSpeed = 1.6
		local clim = makesound("Climbing", "rbxasset://sounds/action_footsteps_plastic.mp3")
		clim.Looped = true
		makesound("GettingUp", "rbxasset://sounds/action_get_up.mp3")
		makesound("FallingDown", "rbxasset://sounds/splat.wav")
		makesound("Jumping", "rbxasset://sounds/action_jump.mp3")
		makesound("Landing", "rbxasset://sounds/action_jump_land.mp3")
		makesound("Splash", "rbxasset://sounds/impact_water.mp3")
		hrun = hum.Running:Connect(function(speed)
			speed /= figure:GetScale()
			if speed > 0.01 then
				playAnimation("walk", 0.1, hum)
				setAnimationSpeed(speed / 14.5)
				pose = "Running"
			else
				playAnimation("idle", 0.1, hum)
				pose = "Standing"
			end
		end)
		hclim = hum.Climbing:Connect(function(speed)
			speed /= figure:GetScale()
			playAnimation("climb", 0.1, hum)
			setAnimationSpeed(speed / 12.0)
			pose = "Climbing"
		end)
		local stateid = 0
		hstatechange = hum.StateChanged:Connect(function(old, new)
			local verticalSpeed = math.abs(hum.RootPart.AssemblyLinearVelocity.Y)
			local state = new.Name
			local id = stateid
			if state ~= "Freefall" then
				id = math.random(-65536, 65536)
				stateid = id
			end
			run.Playing = false
			swim.Playing = false
			clim.Playing = false
			if state == "Jumping" then
				pose = "Jumping"
				playAnimation("jump", 0.1, hum)
				task.delay(0.3, function()
					if stateid == id then
						playAnimation("fall", 0.3, hum)
					end
				end)
				sndpoint.Jumping:Play()
			elseif state == "Seated" then
				pose = "Seated"
			elseif state == "Swimming" then
				if verticalSpeed > 0.1 then
					sndpoint.Splash.Volume = math.clamp(map(verticalSpeed, 100, 350, 0.28, 1), 0, 1)
					sndpoint.Splash:Play()
				end
				swim.Playing = true
				playAnimation("walk", 0.1, hum)
				pose = "Swimming"
			elseif state == "PlatformStand" then
				pose = "Standing"
			elseif state == "GettingUp" then
				pose = "GettingUp"
				sndpoint.GettingUp:Play()
			elseif state == "Ragdoll" then
				pose = "Running"
			elseif state == "FallingDown" then
				pose = "FallingDown"
			elseif state == "Freefall" then
				pose = "Freefall"
				if old.Name ~= "Jumping" then
					playAnimation("fall", 0.3, hum)
				end
			elseif state == "Landed" then
				if verticalSpeed > 75 then
					sndpoint.Landing.Volume = math.clamp(map(verticalSpeed, 50, 100, 0, 1), 0, 1)
					sndpoint.Landing:Play()
				end
				pose = "Landed"
			elseif state == "Running" then
				run.Playing = true
				pose = "Running"
			elseif state == "Climbing" then
				clim.Playing = verticalSpeed > 0.1
				pose = "Climbing"
			else
				pose = "Standing"
			end
		end)
	end
	local function animUpdate(figure)
		hum = figure:FindFirstChild("Humanoid")
		if not hum or not figure:FindFirstChild("HumanoidRootPart") then
			return
		end
		if figure:GetAttribute("IsDancing") then
			for _, v in ipairs(hum:GetPlayingAnimationTracks()) do
				v:Stop(0)
				v:Destroy()
			end
			justdanced = true
			return
		end
		if justdanced then
			task.delay(0.1, function()
				playAnimation("idle", 0, hum)
			end)
			justdanced = false
		end
		if pose == "Seated" then
			playAnimation("sit", 0.5, hum)
		elseif pose == "Running" then
			sndpoint.Running.Playing = hum.MoveDirection.Magnitude > 0.5
		elseif pose == "Standing" then
			sndpoint.Running.Playing = false
		elseif pose == "Climbing" then
			sndpoint.Climbing.Playing = math.abs(hum.RootPart.AssemblyLinearVelocity.Y) > 0.1
		end
	end
	m.Update = function(dt, figure)
		Hat.tag()
		Hat.place(dt)
		animUpdate(figure)
	end
	m.Destroy = function()
		Hat.alive = false
		for _, c in ipairs({ hstatechange, hrun, hclim, currentAnimKeyframeHandler }) do
			pcall(function()
				c:Disconnect()
			end)
		end
		if sndpoint then
			sndpoint:Destroy()
		end
	end
	return m
end)

U.run()
