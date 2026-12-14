local TITLE = "Energy Blade"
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
	return ok and type(src) == "string" and src or nil
end

local Uhh = genv.AtsukoUhh
if type(Uhh) ~= "table" or (tonumber(Uhh.version) or 0) < 1 then
	local src = hubRead("Hub/UhhMoveset.lua")
	local fn = src and loadstring(src, "=UhhMoveset")
	Uhh = fn and select(2, pcall(fn)) or nil
	if type(Uhh) ~= "table" then
		warn("[" .. TITLE .. "] couldn't load Hub/UhhMoveset.lua")
		return
	end
end

local U = Uhh.new({
	title = TITLE,
	short = "eb",
	jobs = { { "blade", "Blade" }, { "hilt", "Hilt" } },
	groups = { Sword = "blade", Hilt = "hilt" },
	need = "blade",
	hint = "Blade is the hat that becomes your Energy Blade. Hilt is an optional second hat for the handle, if your blade comes in two pieces. Everything else, the glow, the sparks and the skills, only you can see.",
	global = "AtsukoEnergyBlade",
})
if not U then
	return
end

local DATA = nil

local cloneref = cloneref or function(o)
	return o
end
local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local TweenService = cloneref(game:GetService("TweenService"))
local Debris = cloneref(game:GetService("Debris"))
local Lighting = cloneref(game:GetService("Lighting"))
local SoundService = cloneref(game:GetService("SoundService"))
local Player = Players.LocalPlayer

local EBStops = {}
local function EBOnStop(fn)
	EBStops[#EBStops + 1] = fn
end

local function EBEvent()
	local s = Uhh.signal()
	return {
		Event = s,
		Fire = function(_, ...)
			s.fire(...)
		end,
		Destroy = function() end,
	}
end

local EBRemotes = {}
local function EBRemote(name)
	local r = EBRemotes[name]
	if not r then
		local s = Uhh.signal()
		r = { Name = name, OnClientEvent = s, Event = s }
		EBRemotes[name] = r
	end
	return r
end
local function EBFire(name, ...)
	EBRemote(name).OnClientEvent.fire(...)
end

local function EBChar()
	return U.model
end

local function EBHumanoidModels()
	local list, seen = {}, {}
	local function add(model)
		if typeof(model) == "Instance" and not seen[model] and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
			seen[model] = true
			list[#list + 1] = model
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		add(player.Character)
	end
	for _, item in ipairs(workspace:GetChildren()) do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then
			add(item)
		elseif item:IsA("Folder") or item:IsA("Model") then
			for _, inner in ipairs(item:GetChildren()) do
				if inner:IsA("Model") then
					add(inner)
				end
			end
		end
	end
	return list
end

local EBSlideLines = nil
local EBBladeModel = nil
local EBEffects = nil
local function EBEffectsFolder()
	if not EBEffects or not EBEffects.Parent then
		EBEffects = Instance.new("Folder")
		EBEffects.Name = "EnergyBladeEffects"
		EBEffects.Parent = workspace
	end
	return EBEffects
end
local EBFlags = { lighter = false, noCooldown = false }
pcall(function()
	EBFlags.lighter = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end)
local EBJoints = { Torso = true, Head = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, Handle = true }

local function EBQuat(x, y, z, qx, qy, qz, qw)
	return CFrame.new(
		x, y, z,
		1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy - qz * qw), 2 * (qx * qz + qy * qw),
		2 * (qx * qy + qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz - qx * qw),
		2 * (qx * qz - qy * qw), 2 * (qy * qz + qx * qw), 1 - 2 * (qx * qx + qy * qy)
	)
end

local Assets = {}
do
	local function keypoints(v, step, make)
		local list = {}
		for i = 2, #v, step do
			list[#list + 1] = make(i)
		end
		return list
	end
	function Assets.decode(v)
		if type(v) ~= "table" then
			return v
		end
		local tag = v[1]
		if tag == "v" then
			return Vector3.new(v[2], v[3], v[4])
		elseif tag == "v2" then
			return Vector2.new(v[2], v[3])
		elseif tag == "c" then
			return Color3.new(v[2], v[3], v[4])
		elseif tag == "c8" then
			return Color3.fromRGB(v[2], v[3], v[4])
		elseif tag == "cf" then
			if #v >= 13 then
				return CFrame.new(v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11], v[12], v[13])
			end
			return CFrame.new(v[2], v[3], v[4])
		elseif tag == "ns" then
			return NumberSequence.new(keypoints(v, 3, function(i)
				return NumberSequenceKeypoint.new(v[i], v[i + 1], v[i + 2])
			end))
		elseif tag == "cs" then
			return ColorSequence.new(keypoints(v, 4, function(i)
				return ColorSequenceKeypoint.new(v[i], Color3.new(v[i + 1], v[i + 2], v[i + 3]))
			end))
		elseif tag == "nr" then
			return NumberRange.new(v[2], v[3])
		elseif tag == "u2" then
			return UDim2.new(v[2], v[3], v[4], v[5])
		elseif tag == "u" then
			return UDim.new(v[2], v[3])
		elseif tag == "bc" then
			return BrickColor.new(v[2])
		elseif tag == "r" then
			return Rect.new(v[2], v[3], v[4], v[5])
		end
		return nil
	end

	local enumCache = {}
	local function enumItem(current, n)
		local kind = current.EnumType
		local map = enumCache[kind]
		if not map then
			map = {}
			for _, item in ipairs(kind:GetEnumItems()) do
				map[item.Value] = item
			end
			enumCache[kind] = map
		end
		return map[n]
	end

	local function setProp(inst, k, v)
		if type(v) == "table" and v[1] == "e" then
			local ok, current = pcall(function()
				return inst[k]
			end)
			if ok and typeof(current) == "EnumItem" then
				local item = enumItem(current, v[2])
				if item then
					pcall(function()
						inst[k] = item
					end)
				end
			end
			return
		end
		if type(v) == "table" and v[1] == "f" then
			pcall(function()
				inst[k] = Font.new(v[2])
			end)
			return
		end
		local value = Assets.decode(v)
		if value ~= nil then
			pcall(function()
				inst[k] = value
			end)
		end
	end

	local function build(node, ids, later)
		local ok, inst = pcall(Instance.new, node[1])
		if not ok or not inst then
			return nil
		end
		inst.Name = node[2]
		for k, v in pairs(node[3] or {}) do
			if type(v) == "table" and v[1] == "ref" then
				later[#later + 1] = { inst, k, v[2] }
			else
				setProp(inst, k, v)
			end
		end
		if node.mesh then
			local mesh = Instance.new("SpecialMesh")
			pcall(function()
				mesh.MeshType = Enum.MeshType.FileMesh
			end)
			mesh.MeshId = node.mesh.id or ""
			mesh.TextureId = node.mesh.tex or ""
			mesh.Scale = Assets.decode(node.mesh.scale) or Vector3.new(1, 1, 1)
			mesh.Parent = inst
		end
		if node.attrs then
			for k, v in pairs(node.attrs) do
				pcall(function()
					inst:SetAttribute(k, Assets.decode(v))
				end)
			end
		end
		if node.id then
			ids[node.id] = inst
		end
		for _, child in ipairs(node[4] or {}) do
			local made = build(child, ids, later)
			if made then
				made.Parent = inst
			end
		end
		return inst
	end

	local TREE = nil
	local function tree()
		if TREE == nil then
			local src = hubRead("Scripts/_data/EnergyBladeTree.lua")
			local fn = src and loadstring(src, "=EnergyBladeTree")
			local ok, got = false, nil
			if fn then
				ok, got = pcall(fn)
			end
			TREE = ok and type(got) == "table" and type(got.tree) == "table" and got.tree or false
		end
		return TREE or nil
	end

	local built = {}
	function Assets.get(key)
		if built[key] == nil then
			local all = tree()
			local node = all and all[key]
			local inst = nil
			if node then
				local ids, later = {}, {}
				inst = build(node, ids, later)
				for _, ref in ipairs(later) do
					local target = ids[ref[3]]
					if target then
						pcall(function()
							ref[1][ref[2]] = target
						end)
					end
				end
			end
			built[key] = inst or false
		end
		return built[key] or nil
	end
end

local MODEL_FILE = "Atsuko Hub/assets/EnergyBlade2.rbxm"
local function loadModel()
	if typeof(getcustomasset) ~= "function" or typeof(writefile) ~= "function" then
		return nil
	end
	local ok, objects = pcall(function()
		local has = typeof(isfile) == "function" and isfile(MODEL_FILE)
		if not has then
			if typeof(makefolder) == "function" then
				pcall(makefolder, "Atsuko Hub")
				pcall(makefolder, "Atsuko Hub/assets")
			end
			local bytes = hubRead("Scripts/_data/EnergyBlade.rbxm")
			if type(bytes) ~= "string" or string.sub(bytes, 1, 8) ~= "<roblox!" then
				return nil
			end
			writefile(MODEL_FILE, bytes)
		end
		return game:GetObjects(getcustomasset(MODEL_FILE))
	end)
	local root = ok and type(objects) == "table" and objects[1] or nil
	if typeof(root) ~= "Instance" or not root:FindFirstChild("RSAssets") then
		return nil
	end
	for _, item in ipairs(root:GetDescendants()) do
		if item:IsA("Script") or item:IsA("LocalScript") then
			pcall(function()
				item.Disabled = true
			end)
		end
	end
	return root
end

local EBAssetsRoot, EBFolder, EBGeneral, EBBladeFolder, EBSounds, EBStompSounds, EBBladeTool = nil, nil, nil, nil, nil, nil, nil
local EBModel = loadModel()
if EBModel then
	local rs = EBModel:FindFirstChild("RSAssets")
	EBFolder = rs:FindFirstChild("ENERGYBLADEVFXLOL")
	EBGeneral = rs:FindFirstChild("COMBATGENERALVFXLOL")
	EBBladeFolder = EBFolder and EBFolder:FindFirstChild("EnergyBlade")
	local eb = EBModel:FindFirstChild("EnergyBlade")
	EBSounds = eb and eb:FindFirstChild("EBSounds")
	EBBladeTool = eb and eb:FindFirstChild("Energy Blade")
	local general = EBModel:FindFirstChild("GeneralSounds")
	if general and EBGeneral then
		general.Parent = EBGeneral
	end
	local stomp = EBModel:FindFirstChild("Stomp")
	EBStompSounds = stomp and stomp:FindFirstChild("Sounds")
	EBAssetsRoot = EBModel
	if not (EBFolder and EBGeneral and EBBladeFolder and EBSounds and EBBladeTool and EBBladeTool:FindFirstChild("Handle")) then
		EBModel:Destroy()
		EBModel = nil
	end
end
if not EBModel then
	EBAssetsRoot = Instance.new("Folder")
	EBAssetsRoot.Name = "EnergyBladeAssets"
	EBFolder = Instance.new("Folder")
	EBFolder.Name = "ENERGYBLADEVFXLOL"
	EBFolder.Parent = EBAssetsRoot
	EBGeneral = Instance.new("Folder")
	EBGeneral.Name = "COMBATGENERALVFXLOL"
	EBGeneral.Parent = EBAssetsRoot
	EBBladeFolder = Assets.get("EB") or Instance.new("Folder")
	EBBladeFolder.Name = "EnergyBlade"
	EBBladeFolder.Parent = EBFolder
	for _, key in ipairs({ "Crater", "Parry", "DashLinesContainer", "LungeVFXPart", "MeleeBasePartHitEffect", "IFrameLandedVfx", "LandVisuals", "RunVisuals", "GeneralSounds", "Blood", "LimbDismemberment", "BodyFlicker" }) do
		local item = Assets.get(key)
		if item then
			item.Parent = EBGeneral
		end
	end
	EBSounds = Assets.get("EBSounds")
	EBStompSounds = Assets.get("StompSounds")
	EBBladeTool = Assets.get("Blade")
end
U.fromModel = EBModel ~= nil

do
	local keep = { Blood = true, LimbDismemberment = true }
	local function calm(root)
		for _, item in ipairs(root:GetDescendants()) do
			if item:IsA("BasePart") then
				item.CanCollide = false
				item.CanTouch = false
			end
		end
	end
	if EBBladeFolder then
		calm(EBBladeFolder)
	end
	if EBGeneral then
		for _, child in ipairs(EBGeneral:GetChildren()) do
			if not keep[child.Name] then
				calm(child)
			end
		end
	end
	if EBModel then
		local used = {
			EBAnims = { Equip = true, Flourish = true, Idle = true, IdlePose = true, IdlePoseTransition = true, Slash1 = true, Slash2 = true, Slash3 = true, GKAttacker = true, Finish = true, Parry = true },
			Anims = { Idle = true, Jump = true, Sprint = true, Walk = true, Falling = true, Land = true, Sliding = true, Stomp = true },
			Dash = { FDash = true, BDash = true, LDash = true, RDash = true },
			Crouched = { CrouchedIdle = true, CrouchedWalk = true, CrouchedLand = true },
			Parkour = { ParkourIdle = true, ParkourLeft = true, ParkourRight = true, ParkourPullUp = true },
		}
		local skills = { BallShot = true, ThunderStrikes = true, ZigZag = true, BallSlam = true }
		for _, item in ipairs(EBModel:GetDescendants()) do
			if item:IsA("KeyframeSequence") and item.Parent then
				local folder = item.Parent.Name
				local list = used[folder]
				if not skills[folder] and not (list and list[item.Name]) then
					pcall(function()
						item:Destroy()
					end)
				end
			end
		end
	end
end

if EBModel then
	local cache = {}
	local function modelSequence(key)
		local group, name = string.match(key, "^([^%.]+)%.(.+)$")
		if not group then
			return nil
		end
		local folder
		if group == "EB" then
			local eb = EBModel:FindFirstChild("EnergyBlade")
			folder = eb and eb:FindFirstChild("EBAnims")
		elseif group == "Move" then
			local cm = EBModel:FindFirstChild("CustomMovement")
			folder = cm and cm:FindFirstChild("Anims")
		else
			folder = EBBladeFolder:FindFirstChild(group)
		end
		local seq = folder and folder:FindFirstChild(name, true)
		if seq and seq:IsA("KeyframeSequence") then
			return seq
		end
		return nil
	end
	local backup = nil
	local function backupSequence(key)
		if backup == nil then
			local src = hubRead("Scripts/_data/EnergyBlade.lua")
			local fn = src and loadstring(src, "=EnergyBladeData")
			local ok, got = false, nil
			if fn then
				ok, got = pcall(fn)
			end
			backup = ok and type(got) == "table" and type(got.anims) == "table" and got.anims or false
		end
		return backup and backup[key] or nil
	end
	DATA = { anims = setmetatable({}, { __index = function(_, key)
		if cache[key] == nil then
			cache[key] = modelSequence(key) or backupSequence(key) or false
		end
		return cache[key] or nil
	end }) }
else
	local src = hubRead("Scripts/_data/EnergyBlade.lua")
	local fn = src and loadstring(src, "=EnergyBladeData")
	local ok, got = false, nil
	if fn then
		ok, got = pcall(fn)
	end
	DATA = ok and type(got) == "table" and type(got.anims) == "table" and got or nil
end
if not DATA then
	U.K.say("Couldn't load the Energy Blade's effects", "error", 5)
	U.K.stop()
	return
end

EBOnStop(function()
	EBAssetsRoot:Destroy()
end)

local EBConns = {}
local EBRunService = nil
do
	local function wrapSignal(sig)
		local w = {}
		function w.Connect(_, fn)
			local c = sig:Connect(fn)
			EBConns[#EBConns + 1] = c
			return c
		end
		w.connect = w.Connect
		function w.Once(_, fn)
			local c
			c = sig:Connect(function(...)
				c:Disconnect()
				fn(...)
			end)
			EBConns[#EBConns + 1] = c
			return c
		end
		function w.Wait()
			return sig:Wait()
		end
		return w
	end
	local signals = {}
	local bound = {}
	EBRunService = setmetatable({}, {
		__index = function(_, k)
			if k == "Heartbeat" or k == "RenderStepped" or k == "Stepped" or k == "PreSimulation" or k == "PostSimulation" or k == "PreRender" then
				if not signals[k] then
					signals[k] = wrapSignal(RunService[k])
				end
				return signals[k]
			elseif k == "BindToRenderStep" then
				return function(_, name, priority, fn)
					bound[name] = true
					RunService:BindToRenderStep(name, priority, fn)
				end
			elseif k == "UnbindFromRenderStep" then
				return function(_, name)
					bound[name] = nil
					pcall(function()
						RunService:UnbindFromRenderStep(name)
					end)
				end
			end
			local v = RunService[k]
			if type(v) == "function" then
				return function(_, ...)
					return v(RunService, ...)
				end
			end
			return v
		end,
	})
	EBOnStop(function()
		for _, c in ipairs(EBConns) do
			pcall(function()
				c:Disconnect()
			end)
		end
		table.clear(EBConns)
		for name in pairs(bound) do
			pcall(function()
				RunService:UnbindFromRenderStep(name)
			end)
		end
	end)
end

local EBAnimatorModule = (function()
	local RunService = EBRunService
	local TweenService = game:GetService("TweenService")
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local CollectionService = game:GetService("CollectionService")

	local Animator = {}
	Animator.__index = Animator

	local Server = {}

	local RestAttribute = "CWRestC0"
	local BodyAngleAttributes = { Head = "CWBodyHead", ["Left Arm"] = "CWBodyLeftArm", ["Right Arm"] = "CWBodyRightArm", Torso = "CWBodyTorso" }

	function Animator.TrueRest(motor)
		local rest = motor:GetAttribute(RestAttribute)
		if typeof(rest) == "CFrame" then
			return rest
		end
		return motor.C0
	end
	Animator.Server = Server

	local Track = {}
	Track.__index = Track

	local function ease(alpha, styleName, dirName, ignoreEasing)
		if ignoreEasing then
			return alpha
		end
		if styleName == "Constant" then
			return 0
		end
		if styleName == "Linear" then
			return alpha
		end
		local ok, value = pcall(function()
			return TweenService:GetValue(alpha, Enum.EasingStyle[styleName], Enum.EasingDirection[dirName])
		end)
		return ok and value or alpha
	end

	local function sample(poses, t, ignoreEasing)
		local first = poses[1]
		if t <= first.t then
			return first.cf
		end
		local last = poses[#poses]
		if t >= last.t then
			return last.cf
		end
		local lo, hi = 1, #poses
		while hi - lo > 1 do
			local mid = math.floor((lo + hi) / 2)
			if poses[mid].t <= t then
				lo = mid
			else
				hi = mid
			end
		end
		local k0, k1 = poses[lo], poses[hi]
		local span = k1.t - k0.t
		local alpha = span > 0 and (t - k0.t) / span or 0
		return k0.cf:Lerp(k1.cf, ease(alpha, k1.style, k1.dir, ignoreEasing))
	end

	local function readSequence(sequence)
		if typeof(sequence) == "Instance" then
			local keyframes = sequence:GetKeyframes()
			table.sort(keyframes, function(a, b)
				return a.Time < b.Time
			end)
			local poses, marks = {}, {}
			for _, kf in ipairs(keyframes) do
				if kf.Name ~= "Keyframe" then
					table.insert(marks, { time = kf.Time, name = kf.Name })
				end
				for _, d in ipairs(kf:GetDescendants()) do
					if d:IsA("Pose") and d.Weight > 0 and EBJoints[d.Name] then
						local list = poses[d.Name]
						if not list then
							list = {}
							poses[d.Name] = list
						end
						table.insert(list, { t = kf.Time, cf = d.CFrame, style = "Linear", dir = "In" })
					end
				end
			end
			return poses, marks, #keyframes > 0 and keyframes[#keyframes].Time or 0
		end
		local poses = {}
		for name, flat in pairs(sequence.joints or {}) do
			local list = {}
			for i = 1, #flat, 8 do
				list[#list + 1] = {
					t = flat[i],
					cf = EBQuat(flat[i + 1], flat[i + 2], flat[i + 3], flat[i + 4], flat[i + 5], flat[i + 6], flat[i + 7]),
					style = "Linear",
					dir = "In",
				}
			end
			if #list > 0 then
				poses[name] = list
			end
		end
		local marks = {}
		for _, m in ipairs(sequence.marks or {}) do
			marks[#marks + 1] = { time = m[1], name = m[2] }
		end
		return poses, marks, sequence.len or 0
	end

	function Track.new(owner, name, sequence)
		local poses, marks, length = readSequence(sequence)

		local completed = EBEvent()
		local reached = EBEvent()

		local self = setmetatable({}, Track)
		self.Name = name
		self._epoch = 0
		self.Length = length
		self.Looped = if typeof(sequence) == "Instance" then sequence.Loop else sequence.loop == true
		self.Speed = 1
		self.TimePosition = 0
		self.IsPlaying = false
		self.HoldOnEnd = false
		self.Priority = 0
		self.FadeOut = 0
		self.EndFade = 0.1
		self.InertialEnd = 0
		self.PlayWhileFading = true
		self._fading = false
		self.LinearBlend = true
		self.InertialLead = 0
		self._handed = false
		self.Weight = 0
		self.Completed = completed.Event
		self.KeyframeReached = reached.Event

		self._owner = owner
		self._poses = poses
		self._marks = marks
		self._target = 0
		self._rate = math.huge
		self._held = false
		self._order = 0
		self._mask = nil
		self._completedEvent = completed
		self._reachedEvent = reached
		return self
	end

	function Track:Play(fadeTime, weight, speed)
		fadeTime = fadeTime or 0.25
		if speed then
			self.Speed = speed
		end
		local finished = not self.Looped and self.Length > 0 and self.TimePosition >= self.Length
		if not self.IsPlaying and (finished or (self.Weight <= 0 and not self._held)) then
			self.TimePosition = 0
		end
		self.IsPlaying = true
		self._held = false
		self._handed = false
		self._fading = false
		if self.InertialEnd > 0 then
			for name in self._poses do
				self._owner._offsets[name] = nil
			end
		end
		self._target = weight or 1
		if fadeTime > 0 then
			self._rate = 1 / fadeTime
		else
			self.Weight = self._target
			self._rate = math.huge
		end
		self._epoch += 1
		self._owner._ops += 1
		self._owner:_activate(self)
		self._owner:_sendTrack(self, true)
	end

	function Track:Stop(fadeTime)
		fadeTime = fadeTime or 0.25
		self._epoch += 1
		self._owner._ops += 1
		self.IsPlaying = false
		self._held = false
		self._target = 0
		self._fading = fadeTime > 0 and self.PlayWhileFading
		if fadeTime > 0 then
			self._rate = 1 / fadeTime
		else
			self.Weight = 0
			self._rate = math.huge
		end
		self._owner:_sendTrack(self, false)
	end

	function Track:AdjustWeight(weight, fadeTime)
		weight = weight or 1
		fadeTime = fadeTime or 0.1
		self._target = weight
		self._owner._ops += 1
		if fadeTime > 0 then
			self._rate = 1 / fadeTime
		else
			self.Weight = weight
			self._rate = math.huge
		end
		self._owner:_sendTrack(self, false)
	end

	function Track:SetMask(parts)
		self._owner._ops += 1
		if not parts then
			self._mask = nil
		else
			local set = {}
			for _, partName in parts do
				set[partName] = true
			end
			self._mask = set
		end
		if table.find(self._owner._active, self) then
			self._owner:_sendTrack(self, false)
		end
	end

	function Track:SetInstant(parts)
		self._owner._ops += 1
		if not parts then
			self._instant = nil
		else
			local set = {}
			for _, partName in parts do
				set[partName] = true
			end
			self._instant = set
		end
		if table.find(self._owner._active, self) then
			self._owner:_sendTrack(self, false)
		end
	end

	function Track:AdjustSpeed(speed)
		self.Speed = speed or self.Speed
	end

	function Track:_fireMarks(from, to)
		for _, m in self._marks do
			if m.time > from and m.time <= to then
				self._reachedEvent:Fire(m.name)
			end
		end
	end

	function Track:_finish()
		self._owner._ops += 1
		self.IsPlaying = false
		if self.HoldOnEnd then
			self._held = true
		else
			self._target = 0
			if self._handed then
				self._handed = false
			elseif self.InertialEnd > 0 then
				self.Weight = 0
				self._rate = math.huge
				table.insert(self._owner._pendingInertia, self)
			else
				self._rate = 1 / math.max(self.EndFade, 0.01)
			end
		end
		self._completedEvent:Fire()
	end

	function Track:_advance(dt)
		if self.Weight ~= self._target then
			local delta = self._rate * dt
			if self.Weight < self._target then
				self.Weight = math.min(self.Weight + delta, self._target)
			else
				self.Weight = math.max(self.Weight - delta, self._target)
			end
		end

		if not self.IsPlaying and not (self._fading and self.Weight > 0) then
			return
		end

		if not self.IsPlaying and not self.Looped then
			if self.Length > 0 then
				self.TimePosition = math.min(self.TimePosition + dt * math.max(self.Speed, 0), self.Length)
			end
			return
		end

		local len = self.Length
		if len <= 0 then
			if not self.Looped then
				self:_finish()
			end
			return
		end

		local prev = self.TimePosition
		local nextT = math.max(prev + dt * self.Speed, 0)

		if nextT >= len then
			if self.Looped then
				self:_fireMarks(prev, len)
				nextT %= len
				self.TimePosition = nextT
				self:_fireMarks(-1, nextT)
			else
				self:_fireMarks(prev, len)
				self.TimePosition = len
				self:_finish()
			end
			return
		end

		self:_fireMarks(prev, nextT)
		self.TimePosition = nextT

		if self.InertialEnd > 0 and self.InertialLead > 0 and not self._handed and not self.Looped and not self.HoldOnEnd then
			local lead = math.min(self.InertialLead, len * 0.5)
			if (len - nextT) / math.max(self.Speed, 0.01) <= lead then
				self._handed = true
				self.Weight = 0
				self._target = 0
				self._rate = math.huge
				table.insert(self._owner._pendingInertia, self)
			end
		end

		if not self.Looped and not self.HoldOnEnd and self.FadeOut > 0 and self._target ~= 0 then
			local fo = math.min(self.FadeOut, len * 0.5)
			local remaining = (len - nextT) / math.max(self.Speed, 0.01)
			if remaining <= fo then
				self._target = 0
				self._rate = 1 / math.max(fo, 0.01)
			end
		end
	end

	function Animator.new(character, folders, options)
		options = options or {}

		if not options.AnyRig then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R6 then
				return nil
			end
			if character:FindFirstChild("Remotes") then
				return nil
			end
		end

		local self = setmetatable({}, Animator)
		self.Character = character
		self._ops = 0
		self._publish = options.Publish == true and Server.Running
		self._mirror = options.Mirror == true
		self._quiet = false
		self._holding = false
		self._sent = {}
		self._lastWatch = 0
		self._lastResync = 0
		self._trueRest = {}
		self.UseC0 = options.UseC0 ~= false
		self.IgnoreEasing = options.IgnoreEasing ~= false
		self.DefaultMask = options.DefaultMask
		self.RestoreOnDestroy = options.RestoreOnDestroy ~= false
		self.Tracks = {}

		self._active = {}
		self._joints = {}
		self._defaults = {}
		self._last = {}
		self._animated = {}
		self._destroyed = false
		self._covering = nil
		self._clashing = false
		self._pose = {}
		self._pendingInertia = {}
		self._offsets = {}

		for _, m in character:GetDescendants() do
			if m:IsA("Motor6D") and m.Part1 then
				local name = m.Part1.Name
				local existing = self._joints[name]
				if not existing or (m.Part1.Parent == character and existing.Part1.Parent ~= character) then
					self._joints[name] = m
				end
			end
		end
		for name, m in self._joints do
			if self._mirror then
				self._trueRest[name] = Animator.TrueRest(m)
				self._defaults[name] = self._trueRest[name]
			else
				self._defaults[name] = m.C0
				if self._publish then
					m:SetAttribute(RestAttribute, m.C0)
				end
			end
			self._last[name] = CFrame.identity
		end

		if typeof(folders) == "Instance" then
			folders = { folders }
		end
		for _, folder in folders or {} do
			for _, child in folder:GetDescendants() do
				if child:IsA("KeyframeSequence") then
					if not self.Tracks[child.Name] then
						if self._publish then
							Server.PublishSequence(child.Name, child)
						end
						local track = Track.new(self, child.Name, child)
						if self.DefaultMask then
							track:SetMask(self.DefaultMask)
						end
						self.Tracks[child.Name] = track
						for poseName in track._poses do
							self._animated[poseName] = true
						end
					end
				end
			end
		end

		if not self._mirror then
			self._conn = RunService.Heartbeat:Connect(function(dt)
				self:_step(dt)
			end)
		end
		character.Destroying:Once(function()
			self:Destroy()
		end)

		if self._publish then
			Server.Register(self)
		end

		return self
	end

	function Animator:_activate(track)
		self._ops += 1
		self._holding = false
		local i = table.find(self._active, track)
		if i then
			table.remove(self._active, i)
		end
		table.insert(self._active, track)
	end

	function Animator:AddSequence(sequence, name)
		name = name or sequence.Name
		local existing = self.Tracks[name]
		if existing then
			return existing
		end
		if self._publish then
			Server.PublishSequence(name, sequence)
		end
		local track = Track.new(self, name, sequence)
		if self.DefaultMask then
			track:SetMask(self.DefaultMask)
		end
		self.Tracks[name] = track
		for poseName in track._poses do
			if self._joints[poseName] then
				self._animated[poseName] = true
			end
		end
		return track
	end

	function Animator:ResetPose()
		table.clear(self._offsets)
		table.clear(self._pendingInertia)
		for name, motor in self._joints do
			if self.UseC0 then
				motor.C0 = self._defaults[name]
			else
				motor.Transform = CFrame.identity
			end
			self._last[name] = CFrame.identity
		end
	end

	function Animator:StopAll()
		self._quiet = true
		for _, track in self.Tracks do
			track:Stop(0)
		end
		self._quiet = false
		table.clear(self._active)
		self._covering = nil
		self._holding = false
		self:ResetPose()
		self:_send({ o = "stopall" })
	end

	function Animator:HoldPose()
		table.clear(self._offsets)
		table.clear(self._pendingInertia)
		self._quiet = true
		for _, track in self.Tracks do
			track:Stop(0)
		end
		self._quiet = false
		table.clear(self._active)
		self._covering = nil
		self._holding = true
		self:_send({ o = "hold" })
	end

	function Animator:Play(trackName, fadeTime, weight, speed)
		local track = self.Tracks[trackName]
		if not track then
			return nil
		end
		if self.Character:GetAttribute("CWBodyFrozen") and not self._clashing then
			return nil
		end
		track:Play(fadeTime, weight, speed)
		return track
	end

	function Animator:Takeover(trackName, fadeTime, speed)
		local track = self.Tracks[trackName]
		if not track then
			return nil
		end
		self._clashing = true
		track:SetMask(nil)
		self._covering = track
		track:Play(fadeTime or 0.1, 1, speed)
		return track
	end

	function Animator:_step(dt)
		if self._destroyed then
			return
		end

		local held = self.Character:GetAttribute("CWBodyFrozen")
		if held and not self._clashing then
			if #self._active > 0 then
				self:StopAll()
			end
			return
		end
		if not held then
			self._clashing = false
		end

		if self._holding and #self._active == 0 then
			return
		end

		for _, tr in table.clone(self._active) do
			tr:_advance(dt)
		end

		if self._covering and self._covering.Weight >= 1 then
			local covering = self._covering
			self._covering = nil
			for _, tr in self._active do
				if tr ~= covering then
					tr:Stop(0)
				end
			end
		end

		for i = #self._active, 1, -1 do
			local tr = self._active[i]
			if tr.Weight <= 0 and not tr.IsPlaying and not tr._held then
				table.remove(self._active, i)
			end
		end

		local order = table.clone(self._active)
		for i, tr in order do
			tr._order = i
		end
		table.sort(order, function(a, b)
			if a.Priority ~= b.Priority then
				return a.Priority > b.Priority
			end
			return a._order > b._order
		end)

		local acc = {}
		local ignoreEasing = self.IgnoreEasing
		for name in self._animated do
			local result, total, rem = nil, 0, 1
			for _, tr in order do
				local poses = tr._poses[name]
				local instant = tr._instant ~= nil and tr._instant[name] == true and tr._target > 0
				if poses and (tr.Weight > 0 or instant) and (not tr._mask or tr._mask[name]) then
					local raw = if instant then 1 else math.clamp(tr.Weight, 0, 1)
					local w = math.min(tr.LinearBlend and raw or raw * raw * (3 - 2 * raw), rem)
					if w > 0 then
						local cf = sample(poses, tr.TimePosition, ignoreEasing)
						if result then
							total += w
							result = result:Lerp(cf, w / total)
						else
							result = cf
							total = w
						end
						rem -= w
						if rem <= 0 then
							break
						end
					end
				end
			end
			if result then
				acc[name] = total >= 1 and result or CFrame.identity:Lerp(result, total)
			end
		end

		for _, tr in self._pendingInertia do
			for name in tr._poses do
				local old = self._pose[name]
				if old then
					local new = acc[name] or CFrame.identity
					self._offsets[name] = { base = old * new:Inverse(), time = 0, duration = math.max(tr.InertialEnd, 0.01) }
				end
			end
		end
		table.clear(self._pendingInertia)

		for name, offset in self._offsets do
			offset.time += dt
			local x = math.clamp(offset.time / offset.duration, 0, 1)
			local amount = 1 - x * x * (3 - 2 * x)
			if x >= 1 then
				self._offsets[name] = nil
			else
				acc[name] = CFrame.identity:Lerp(offset.base, amount) * (acc[name] or CFrame.identity)
			end
		end

		if self._mirror then
			self:_updateRest()
			for name in self._animated do
				self._pose[name] = acc[name] or CFrame.identity
			end
			self:Reapply()
			return
		end

		for name in self._animated do
			local motor = self._joints[name]
			if motor then
				local t = acc[name] or CFrame.identity
				self._pose[name] = t
				if self._last[name] ~= t or self._force then
					self._last[name] = t
					if self.UseC0 then
						motor.C0 = (name == "Torso" and self.RootOffset or CFrame.identity) * self._defaults[name] * t
					else
						motor.Transform = t
					end
				end
			end
		end

		self._force = nil
		if self._publish then
			self:_watchChanges()
		end
	end


	function Animator:_send() end
	function Animator:_sendTrack() end
	function Animator:_watchChanges() end
	function Animator:_updateRest() end
	function Animator:Reapply() end
	function Animator:Destroy()
		if self._destroyed then
			return
		end
		self._destroyed = true
		if self._conn then
			self._conn:Disconnect()
			self._conn = nil
		end
		for _, track in pairs(self.Tracks) do
			track.IsPlaying = false
			track.Weight = 0
		end
		table.clear(self._active)
		pcall(function()
			self:ResetPose()
		end)
	end

	return Animator
end)()

local EBKeyframeEvents = (function()
	local RunService = EBRunService

	local Module = {}

	Module.Global = {
		Events = {
			On = "BladeOn",
			Off = "BladeOff",
			StartTrail = "TrailsOn",
			StopTrail = "TrailsOff",
			StartSlash = { "TrailsOn", "Sound:Slashes" },
			StopSlash = "TrailsOff",
		},
		OnEnd = { "TrailsOff", "HitboxOff", "BladeRestore" },
	}

	local function slash(number)
		return {
			OnStart = "Sound:Slashes." .. number,
			Events = {
				HitboxOn = { "HitboxOn", "TrailsOn" },
				HitboxOff = { "HitboxOff", "TrailsOff" },
			},
			Fallbacks = { HitboxOn = 0.12, HitboxOff = 0.37 },
		}
	end

	Module.Animations = {
		Equip = {
			Fallbacks = { On = 0.5 },
		},

		Slash1 = slash(1),
		Slash2 = slash(2),
		Slash3 = slash(3),

		Finish = {
			Events = {
				startHitDetection = { "HitboxOn", "Sound:Slashes.2" },
				stopHitDetection = "HitboxOff",
				createExplosion = "FinishExplosion",
				createPullOutExplosion = "FinishPullOut",
				startTeleport = "FinishTeleport",
				startDash = "FinishDash",
			},
			OnEnd = "ExecutionEnd",
		},

		GKAttacker = {
			Events = {
				Dash = "GKDash",
				Dash2 = "GKDash2",
				StabHit = "GKStab",
				StabHitKick = "GKStabKick",
				FinalHit = { "GKFinalHit", "KillTarget" },
				Kill = "KillTarget",
				Hit1 = "GKArmCut",
				Hit2 = "GKStab",
				Hit3 = "GKStabKick",
				["Hit3.5"] = "GKLightningHit",
				Hit4 = "GKLightningHit",
				["Hit4.5"] = "GKLeftArmCut",
				Hit5 = { "GKFinalHit", "KillTarget" },
			},
			Fallbacks = { Kill = 1 },
			OnEnd = "ExecutionEnd",
		},

		Flourish = {
			OnStart = "Sound:Flourish",
			OnEnd = "StopSounds",
		},

		BallShotStart = {
			Events = {
				bodyWind = "BodyWind",
			},
		},
		BallShotIdle = {
			Events = {
				bodyWind = "BodyWind",
			},
		},
		BallSlam = {
			Events = {
				bodyWind = "BodyWind",
				footStep = "FootStep",
			},
		},
		ZigZagStart = {
			Events = {
				crouch = "Crouch",
			},
		},
		ThunderStrikesStart = {
			Events = {
				footStep = "FootStep",
			},
		},
		BallShotShoot = {
			Events = {
				bodyWind = "BodyWind",
			},
		},

		IdlePoseTransition = {
			Events = {
				StartTrail = { "TrailsOn", "Sound:TCI" },
			},
		},
	}

	local function asList(value)
		if value == nil then
			return {}
		end
		return type(value) == "table" and value or { value }
	end

	local function fire(effects, names, context, keyframe)
		for _, entry in asList(names) do
			local name, word = string.match(entry, "^([^:]+):(.+)$")
			name = name or entry
			local effect = effects[name]
			if effect then
				local ok, err = pcall(effect, context, word)
			end
		end
	end

	function Module.Watch(track, animationName, effects, isCurrent, context, overrides)
		if not track then
			return
		end
		context = context or {}
		local own = Module.Animations[animationName] or {}

		local playOn = {}
		for keyframe, effect in Module.Global.Events or {} do
			playOn[string.lower(keyframe)] = effect
		end
		for keyframe, effect in own.Events or {} do
			playOn[string.lower(keyframe)] = effect
		end

		local fired = {}
		local over = false
		local function play(key, keyframeName)
			if over then
				return
			end
			fired[key] = true
			fire(effects, playOn[key], context, keyframeName)
		end

		local connection
		connection = track.KeyframeReached:Connect(function(name)
			if not isCurrent() then
				connection:Disconnect()
				return
			end
			local key = string.lower(name)
			if playOn[key] then
				play(key, name)
			end
		end)

		local has = {}
		for _, mark in track._marks do
			local key = string.lower(mark.name)
			has[key] = true
			if mark.time <= 0 and playOn[key] then
				play(key, mark.name)
			end
		end

		for keyframe, seconds in own.Fallbacks or {} do
			local key = string.lower(keyframe)
			if playOn[key] and not has[key] then
				local delay = overrides and overrides[keyframe] or seconds
				task.delay(delay, function()
					if isCurrent() and not fired[key] then
						fired[key] = true
						fire(effects, playOn[key], context, keyframe .. " (fallback)")
					end
				end)
			end
		end

		if own.OnStart then
			fire(effects, own.OnStart, context, "the start")
		end

		local watcher
		watcher = RunService.Heartbeat:Connect(function()
			if track.IsPlaying and isCurrent() then
				return
			end
			over = true
			watcher:Disconnect()
			connection:Disconnect()
			if Module.Global.OnEnd then
				fire(effects, Module.Global.OnEnd, context, "the end")
			end
			if own.OnEnd then
				fire(effects, own.OnEnd, context, "the end")
			end
		end)
	end

	return Module
end)()

local EBLightningBolt = (function()
	local RunService = EBRunService

	local clock = os.clock
	local noise = math.noise

	local container = workspace:FindFirstChild("EBBoltParts")
	if not container then
		container = Instance.new("Folder")
		container.Name = "EBBoltParts"
		container.Parent = workspace
	end

	local freeParts = {}

	local function getPart()
		local part = table.remove(freeParts)
		if not part then
			part = Instance.new("Part")
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Locked = true
			part.CastShadow = false
			part.Shape = Enum.PartType.Cylinder
			part.Name = "BoltPart"
			part.Material = Enum.Material.Neon
			part.Color = Color3.new(1, 1, 1)
			part.Transparency = 1
		end
		part.Parent = container
		return part
	end

	local function returnPart(part)
		part.Transparency = 1
		table.insert(freeParts, part)
	end

	local function CubicBezier(t, p0, p1, p2, p3)
		return p0 * (1 - t) ^ 3 + p1 * 3 * (1 - t) ^ 2 * t + p2 * 3 * (1 - t) * t ^ 2 + p3 * t ^ 3
	end

	local function DiscretePulse(position, time, speed, length, fade, minValue, maxValue)
		local top = math.max(maxValue, minValue)
		return math.clamp(length / (2 * fade) - math.abs((position - time * speed + 0.5 * length) / fade), minValue, top)
	end

	local function ExtrudeCenter(t)
		return math.exp(-5000 * (t - 0.5) ^ 10)
	end

	local fromX = CFrame.lookAt(Vector3.new(), Vector3.new(1, 0, 0)):Inverse()
	local bolts = {}

	local LightningBolt = {}
	LightningBolt.__index = LightningBolt

	function LightningBolt.createMockAttachment(cframe)
		return {
			WorldPosition = cframe.Position,
			WorldAxis = cframe.RightVector,
		}
	end

	function LightningBolt.new(attachment0, attachment1, partCount)
		local self = setmetatable({}, LightningBolt)
		partCount = partCount or 30
		self.Enabled = true
		self.Attachment0 = attachment0
		self.Attachment1 = attachment1
		self.CurveSize0 = 0
		self.CurveSize1 = 0
		self.MinRadius = 0
		self.MaxRadius = 2.4
		self.Frequency = 1
		self.AnimationSpeed = 7
		self.Thickness = 1
		self.MinThicknessMultiplier = 0.2
		self.MaxThicknessMultiplier = 1
		self.MinTransparency = 0
		self.MaxTransparency = 1
		self.PulseSpeed = 2
		self.PulseLength = 1e6
		self.FadeLength = 0.2
		self.ContractFrom = 0.5
		self.Color = Color3.new(1, 1, 1)
		self.ColorOffsetSpeed = 3
		self.SpaceCurveFunction = CubicBezier
		self.OpacityProfileFunction = DiscretePulse
		self.RadialProfileFunction = ExtrudeCenter
		self._Parts = {}
		for index = 1, partCount do
			self._Parts[index] = getPart()
		end
		self._PartsHidden = false
		self._DisabledTransparency = 1
		self._StartT = clock()
		self._RanNum = math.random() * 100
		self._Destroyed = false
		bolts[self] = true
		return self
	end

	function LightningBolt:Destroy()
		if self._Destroyed then
			return
		end
		self._Destroyed = true
		bolts[self] = nil
		for _, part in self._Parts do
			returnPart(part)
		end
	end

	function LightningBolt:DestroyDissipate(seconds, spread)
		seconds = seconds or 0.2
		spread = spread or 0.5
		local started = clock()
		local minTransparency, contractFrom = self.MinTransparency, self.ContractFrom
		local contractTo = self.ContractFrom + 1 / (#self._Parts * self.FadeLength)
		local maxRadius, minThickness = self.MaxRadius, self.MinThicknessMultiplier
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local elapsed = clock() - started
			self.MinThicknessMultiplier = minThickness + (-2 - minThickness) * elapsed / seconds
			if elapsed < seconds * 0.4 then
				self.MinTransparency = minTransparency + (contractFrom - minTransparency) * (elapsed / (seconds * 0.4))
			elseif elapsed < seconds then
				local progress = (elapsed - seconds * 0.4) / (seconds * 0.6)
				self.MinTransparency = contractFrom + (contractTo - contractFrom) * progress
				self.MaxRadius = maxRadius * (1 + spread * progress)
				self.MinRadius += (self.MaxRadius - self.MinRadius) * progress
			else
				self:Destroy()
				connection:Disconnect()
			end
		end)
	end

	function LightningBolt:_UpdateGeometry(part, position, time, thicknessMultiplier, from, to)
		local minValue = 1 - self.MaxTransparency
		local maxValue = 1 - self.MinTransparency
		local pulse = self.OpacityProfileFunction(position, time, self.PulseSpeed, self.PulseLength, self.FadeLength, minValue, maxValue)
		local thickness = self.Thickness * thicknessMultiplier * pulse
		if not (thickness > 0) or not pulse then
			pulse = 0
		end
		local contract = 1 - self.ContractFrom
		local count = #self._Parts
		if contract < pulse then
			part.Size = Vector3.new((to - from).Magnitude, thickness, thickness)
			part.CFrame = CFrame.lookAt((from + to) * 0.5, to) * fromX
			part.Transparency = 1 - pulse
		elseif contract - 1 / (count * self.FadeLength) < pulse then
			local side = (1 - (pulse - (contract - 1 / (count * self.FadeLength))) * count * self.FadeLength)
				* (if position < time * self.PulseSpeed - 0.5 * self.PulseLength then 1 else -1)
			part.Size = Vector3.new((1 - math.abs(side)) * (to - from).Magnitude, thickness, thickness)
			part.CFrame = CFrame.lookAt(from + (to - from) * (math.max(0, side) + (1 - math.abs(side)) * 0.5), to) * fromX
			part.Transparency = 1 - pulse
		else
			part.Transparency = 1
		end
	end

	function LightningBolt:_UpdateColor(part, position, time)
		if typeof(self.Color) == "Color3" then
			part.Color = self.Color
		else
			local wrapped = (self._RanNum + position - time * self.ColorOffsetSpeed) % 1
			local keypoints = self.Color.Keypoints
			for index = 1, #keypoints - 1 do
				if keypoints[index].Time < wrapped and wrapped < keypoints[index + 1].Time then
					part.Color = keypoints[index].Value:Lerp(
						keypoints[index + 1].Value,
						(wrapped - keypoints[index].Time) / (keypoints[index + 1].Time - keypoints[index].Time)
					)
					return
				end
			end
		end
	end

	function LightningBolt:_Disable()
		self.Enabled = false
		for _, part in self._Parts do
			part.Transparency = self._DisabledTransparency
		end
	end

	RunService.Heartbeat:Connect(function()
		for bolt in pairs(bolts) do
			if bolt.Enabled == true then
				bolt._PartsHidden = false
				local MinRadius, MaxRadius, parts = bolt.MinRadius, bolt.MaxRadius, bolt._Parts
				local partCount = #parts
				local RanNum, AnimationSpeed, Frequency, MinThickness = bolt._RanNum, bolt.AnimationSpeed, bolt.Frequency, bolt.MinThicknessMultiplier
				local MaxThickness = bolt.MaxThicknessMultiplier
				local elapsed = clock() - bolt._StartT
				local SpaceCurve, RadialProfile = bolt.SpaceCurveFunction, bolt.RadialProfileFunction
				local lifetime = (bolt.PulseLength + 1) / bolt.PulseSpeed
				local attachment0, attachment1, curve0, curve1 = bolt.Attachment0, bolt.Attachment1, bolt.CurveSize0, bolt.CurveSize1
				local p0 = attachment0.WorldPosition
				local p1 = attachment0.WorldPosition + attachment0.WorldAxis * curve0
				local p2 = attachment1.WorldPosition - attachment1.WorldAxis * curve1
				local p3 = attachment1.WorldPosition
				local lastPosition = SpaceCurve(0, p0, p1, p2, p3)

				if elapsed < lifetime then
					local previous = lastPosition
					for index = 1, partCount do
						local part = parts[index]
						local t = index / partCount
						local a = AnimationSpeed * -elapsed + Frequency * 10 * t - 0.2 + RanNum * 4
						local b = 5 * (AnimationSpeed * 0.01 * -elapsed / 10 + Frequency * t) + RanNum * 4
						local c = 5 * a
						local d = 1 * b
						local angle1 = 0 + 0.6283185307179586 * (noise(c, 1.5, d) + 0.5)
						local e = 0.5 * a
						local f = 0.1 * b
						local roll = angle1 + (0 + 5.654866776461628 * (noise(e, 1.5, f) + 0.5))
						local radius = (MinRadius + (MaxRadius - MinRadius) * (noise(3.4, b, a) + 0.5)) * RadialProfile(t)
						local thicknessMultiplier = MinThickness + (MaxThickness - MinThickness) * (noise(2.3, b, a) + 0.5)
						local onCurve = SpaceCurve(t, p0, p1, p2, p3)
						local isLast = index == partCount
						local moved = nil
						if not isLast then
							moved = (
								CFrame.new(previous, onCurve)
									* CFrame.Angles(0, 0, roll)
									* CFrame.Angles(math.acos(math.clamp(6.123233995736766e-17 + 0.9999999999999999 * (noise(b, a, 2.7) + 0.5), -1, 1)), 0, 0)
									* CFrame.new(0, 0, -radius)
							).Position
						end
						previous = onCurve
						local endPosition = if isLast or not moved then onCurve else moved
						bolt:_UpdateGeometry(part, t, elapsed, thicknessMultiplier, lastPosition, endPosition)
						bolt:_UpdateColor(part, t, elapsed)
						lastPosition = endPosition
					end
				else
					bolt:Destroy()
				end
			elseif bolt._PartsHidden == false then
				bolt._PartsHidden = true
				bolt:_Disable()
			end
		end
	end)

	return LightningBolt
end)()

local EBForbCrater = (function()
	local CollectionService = game:GetService("CollectionService")
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")

	local rng = Random.new()
	local FAR = CFrame.new(16777216, 16777216, 16777216)

	local container = workspace:FindFirstChild("EBCraterParts")
	if not container then
		container = Instance.new("Folder")
		container.Name = "EBCraterParts"
		container.Parent = workspace
	end

	local freeParts = {}

	local function getPart()
		local part = table.remove(freeParts)
		if not part then
			part = Instance.new("Part")
			part.Name = "ForbCraterPart"
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.CustomPhysicalProperties = PhysicalProperties.new(100, 1.5, 0.3, 100, 100)
			part.CanQuery = false
			part.CanTouch = false
		end
		part.Anchored = true
		part.CanCollide = false
		part.Size = Vector3.new(2, 2, 2)
		part.CFrame = FAR
		part.Parent = container
		return part
	end

	local function returnPart(part)
		for _, child in part:GetChildren() do
			if child:IsA("BodyMover") or child:IsA("NoCollisionConstraint") then
				child:Destroy()
			end
		end
		part.Anchored = true
		part.CanCollide = false
		part.CFrame = FAR
		table.insert(freeParts, part)
	end

	local function ignoreList()
		local list = {}
		for _, tagged in CollectionService:GetTagged("RANGED_CASTER_IGNORE_LIST") do
			table.insert(list, tagged)
		end
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(list, player.Character)
			end
		end
		for _, item in workspace:GetChildren() do
			if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then
				table.insert(list, item)
			end
		end
		table.insert(list, container)
		return list
	end

	local function between(range)
		return rng:NextNumber(range[1], range[2])
	end

	local function colorAndReflectance(instance, material)
		if instance:IsA("Terrain") then
			return workspace.Terrain:GetMaterialColor(material), 0
		end
		return instance.Color, instance.Reflectance
	end

	local function wait(value)
		if value == "Stepped" then
			task.wait()
		else
			task.wait(value)
		end
	end

	local Modes = {}

	local function infoFor(speed, style, direction)
		local seconds = typeof(speed) == "number" and speed or 1
		if typeof(speed) == "TweenInfo" then
			return speed
		end
		return TweenInfo.new(seconds, style, direction)
	end

	Modes.Shrink = function(part, speed, options)
		local info = infoFor(speed, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		local goal = nil
		if options then
			goal = options.GoalCFrame
			if not goal and options.BasePartCFrame then
				goal = part.CFrame + -options.BasePartCFrame.UpVector * (part.Size.Y * 0.25)
			end
		end
		TweenService:Create(part, info, { Size = Vector3.new(0, 0, 0), CFrame = goal }):Play()
		return goal
	end

	Modes.Melt = function(part, speed, options)
		local info = infoFor(speed, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		local size = options.PartSizeOverride or part.Size
		TweenService:Create(part, info, { CFrame = part.CFrame + -options.BasePartCFrame.UpVector * (size.Y * 0.75) }):Play()
	end

	Modes.FadeOut = function(part, speed)
		TweenService:Create(part, infoFor(speed, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	end

	Modes.Enlarge = function(part, speed, options)
		local info = infoFor(speed, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local size = part.Size
		part.Size = Vector3.new(0, 0, 0)
		if not options.TweenCFrame then
			part.CFrame = options.CFrame
		end
		TweenService:Create(part, info, { Size = size, CFrame = if options.TweenCFrame then options.CFrame else nil }):Play()
	end

	Modes.Grow = function(part, speed, options)
		part.CFrame *= CFrame.new(0, -part.Size.X / 1.5, 0)
		TweenService:Create(part, infoFor(speed, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { CFrame = options.CFrame }):Play()
	end

	Modes.None = function(part, _, options)
		local goal = options.CFrame or options.GoalCFrame
		if goal then
			part.CFrame = goal
		end
	end

	local function groundParams(ignore)
		local params = RaycastParams.new()
		params.IgnoreWater = true
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		return params
	end

	local function getPartFromRay(cframe, range, size, ignore, extraUp)
		extraUp = extraUp or 2
		local from = cframe * CFrame.new(0, extraUp, 0)
		local result = workspace:Raycast(from.Position, -from.UpVector * (range + extraUp), groundParams(ignore))
		if not (result and result.Instance.CanCollide and result.Instance.Transparency < 0.5) then
			return nil
		end
		local material = result.Material
		if material == Enum.Material.SmoothPlastic or material == Enum.Material.Plastic then
			material = Enum.Material.Sandstone
		end
		local color, reflectance = colorAndReflectance(result.Instance, result.Material)
		local part = getPart()
		part.Anchored = true
		part.CanCollide = false
		part.Material = material
		part.Size = size
		part.Color = color
		part.Reflectance = reflectance
		part.CFrame = CFrame.lookAlong(result.Position, result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
		return part, result.Position, material, result.Normal
	end

	local function getPartRayOffsets(cframe, radius, count, minAngle, maxAngle)
		local offsets = {}
		local up = cframe.UpVector
		for index = 1, count + 1 do
			local angle = index * (2 * math.pi / count)
			if not (minAngle and (angle < minAngle or maxAngle < angle)) then
				local turned = angle - math.pi / 2
				local moved = cframe * CFrame.new(math.cos(turned) * radius, 0, math.sin(turned) * radius)
				local right = (cframe.Position - moved.Position).Unit:Cross(up)
				offsets[index] = CFrame.fromMatrix(moved.Position, right, up)
			end
		end
		return offsets
	end

	local function findAnchor(cframe, range, ignore)
		local from = cframe * CFrame.new(0, 0.01, 0)
		local result = workspace:Raycast(from.Position, -from.UpVector * range, groundParams(ignore))
		if not result then
			return nil, nil
		end
		return CFrame.fromMatrix(result.Position, cframe.LookVector:Cross(result.Normal), result.Normal), result
	end

	local Styles = {}

	Styles.Crater = function(cframe, o)
		local sizeRange = o.PartSizeRanges or { 2, 3.5 }
		local ySizeRange = o.PartYSizeRanges or sizeRange
		local xSizeRange = o.PartXSizeRanges
		local count = o.PartCount or 10
		local radius = o.Radius or 8
		local rayRange = o.PartRayRange or 6
		local angleRange = o.AngleRanges or { 45, 65 }
		local heightRange = o.HeightRanges or { 0, 0 }
		local tiltRange = o.TiltRanges or { 0, 0 }
		local offsetRange = o.PartOffsetRanges or { 0, 0 }
		local flourish = o.FlourishTypes or {}
		local speeds = o.IterationSpeeds or {}
		local anchorRange = o.FindAnchorRayRange or 6
		local made = {}
		local ignore = ignoreList()

		local anchor, result = findAnchor(cframe, anchorRange, ignore)
		if anchor and o.AnchorOffset then
			anchor *= o.AnchorOffset
		end
		if o.AnchorResultCallback then
			task.spawn(o.AnchorResultCallback, anchor, result and result.Instance, result and result.Material)
		end
		if not result then
			return
		end

		local offsets = getPartRayOffsets(anchor, radius, count, o.RadiusAngleRangesToUse and o.RadiusAngleRangesToUse[1], o.RadiusAngleRangesToUse and o.RadiusAngleRangesToUse[2])
		local total = #offsets
		local n1 = 1
		for index = 1, total do
			local offset = offsets[index]
			local nextOffset = offsets[index + 1]
			if offset and nextOffset then
				local xSize = if xSizeRange then between(xSizeRange) else (offset.Position - nextOffset.Position).Magnitude
				local size = Vector3.new(xSize, between(ySizeRange), between(sizeRange))
				local part, _, _, normal = getPartFromRay(offset * CFrame.new(0, 0, between(offsetRange)), rayRange, size, ignore)
				if part then
					local unit = (anchor.Position - part.Position).Unit
					local base = CFrame.fromMatrix(part.Position, unit:Cross(normal), normal)
					table.insert(made, { Part = part, BasePartCFrame = base })
					part.CFrame = base
					local goal = base * CFrame.new(0, between(heightRange), 0)
						* CFrame.fromEulerAnglesXYZ(math.rad(between(angleRange)), math.rad(between(tiltRange)), 0)
					Modes[flourish.Entrance or "Enlarge"](part, flourish.EntranceSpeed or 0.15, { CFrame = goal, BasePartCFrame = base })

					if speeds.Entrance then
						if (speeds.EntranceDivision or 3) == "Iterate" then
							wait(speeds.Entrance)
						elseif math.floor((total - 1) * (n1 / (speeds.EntranceDivision or 3))) == index and index ~= total - 1 then
							wait(speeds.Entrance)
							n1 += 1
						end
					end
				end
			end
		end

		task.wait()

		local n2 = 1
		for index = 1, #made do
			task.delay(between(o.HoldTimeRanges), function()
				Modes[flourish.Exit or "Shrink"](made[index].Part, flourish.ExitSpeed or 0.75, { BasePartCFrame = made[index].BasePartCFrame })
				task.spawn(function()
					task.wait((flourish.ExitSpeed or 0.75) + 0.1)
					returnPart(made[index].Part)
				end)
			end)
			if speeds.Exit then
				if (speeds.ExitDivision or 6) == "Iterate" then
					wait(speeds.Exit)
				elseif math.floor(#made * (n2 / (speeds.ExitDivision or 6))) == index and index ~= #made then
					wait(speeds.Exit)
					n2 += 1
				end
			end
		end
	end

	Styles.Break = function(cframe, o)
		local sizeRange = o.PartSizeRanges or { 0.25, 0.5 }
		local count = o.PartCount or 10
		local rayRange = o.PartRayRange or 5
		local angleRange = o.AngleRanges or { -360, 360 }
		local flourish = o.FlourishTypes or {}
		local speeds = o.IterationSpeeds or {}
		local offsetRange = o.OffsetRanges or { Vector3.new(-5, 0, -5), Vector3.new(5, 5, 5) }
		local heightRange = o.HeightRanges or { 0, 0 }
		local widthRange = o.WidthRanges
		if not widthRange then
			widthRange = { 0, math.max(math.abs(offsetRange[2].X - offsetRange[1].X) * 1.5, math.abs(offsetRange[2].Z - offsetRange[1].Z) * 1.5) }
		end
		local getOutwardVelocity = o.GetOutwardVelocity
		local made = {}
		local ignore = ignoreList()

		local characterParts = {}
		for _, model in EBHumanoidModels() do
			do
				for _, bodyPart in model:GetChildren() do
					if bodyPart:IsA("BasePart") then
						table.insert(characterParts, bodyPart)
					end
				end
			end
		end

		local from = cframe * CFrame.new(0, 0.01, 0)
		local result = workspace:Raycast(from.Position, -from.UpVector * rayRange, groundParams(ignore))
		if not result then
			return
		end
		local position, normal, material = result.Position, result.Normal, result.Material
		local base = CFrame.fromMatrix(position, cframe.LookVector:Cross(normal), normal)
		local color = colorAndReflectance(result.Instance, material)

		local n1 = 1
		for index = 1, count do
			local size = Vector3.new(between(sizeRange), between(sizeRange), between(sizeRange))
			local at = base * CFrame.new(
				rng:NextNumber(offsetRange[1].X, offsetRange[2].X),
				rng:NextNumber(offsetRange[1].Y, offsetRange[2].Y),
				rng:NextNumber(offsetRange[1].Z, offsetRange[2].Z)
			)
			local part = getPart()
			part.Size = size
			part.CFrame = at * CFrame.new(0, part.Size.Y / 2, 0)
				* CFrame.fromEulerAnglesXYZ(math.rad(between(angleRange)), math.rad(between(angleRange)), math.rad(between(angleRange)))
			if material == Enum.Material.SmoothPlastic or material == Enum.Material.Plastic then
				part.Material = Enum.Material.Sandstone
			else
				part.Material = material
			end
			part.Anchored = false
			part.Color = color
			part.CanCollide = rng:NextInteger(0, 1) == 0
			for _, bodyPart in characterParts do
				local constraint = Instance.new("NoCollisionConstraint")
				constraint.Part0 = part
				constraint.Part1 = bodyPart
				constraint.Parent = part
			end
			table.insert(made, part)
			Modes[flourish.Entrance or "Enlarge"](part, flourish.EntranceSpeed or 0.15, { CFrame = part.CFrame })

			local outward = if getOutwardVelocity then getOutwardVelocity(part, base) else (part.Position - position).Unit
			local push = Instance.new("BodyVelocity")
			task.delay(0.25, function()
				push:Destroy()
			end)
			push.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
			push.P = 1e5
			push.Velocity = if not getOutwardVelocity
				then outward * between(widthRange) + normal * between(heightRange) + outward * between(widthRange)
				else outward
			push.Parent = part

			if speeds.Entrance then
				if (speeds.EntranceDivision or 3) == "Iterate" then
					wait(speeds.Entrance)
				elseif math.floor(count * (n1 / (speeds.EntranceDivision or 3))) == index and index ~= count then
					wait(speeds.Entrance)
					n1 += 1
				end
			end
		end

		local n2 = 1
		for index = 1, #made do
			task.delay(between(o.HoldTimeRanges) or 5, function()
				Modes[flourish.Exit or "Shrink"](made[index], flourish.ExitSpeed or 0.75)
				task.spawn(function()
					task.wait((flourish.ExitSpeed or 0.75) + 0.1)
					returnPart(made[index])
				end)
			end)
			if speeds.Exit then
				if (speeds.ExitDivision or 6) == "Iterate" then
					wait(speeds.Exit)
				elseif math.floor(#made * (n2 / (speeds.ExitDivision or 6))) == index and index ~= #made then
					wait(speeds.Exit)
					n2 += 1
				end
			end
		end
	end

	Styles.Path = function(cframe, o)
		local sizeRange = { o.PartSizeRanges and o.PartSizeRanges[1] or 1.5, o.PartSizeRanges and o.PartSizeRanges[2] or 2 }
		if type(sizeRange[1]) == "number" then
			sizeRange = { Vector3.new(sizeRange[1], sizeRange[1], sizeRange[1]), Vector3.new(sizeRange[2], sizeRange[2], sizeRange[2]) }
		end
		local step = o.StepSize or sizeRange[1].Z
		local distance = o.Distance or 15
		local widthRange = o.WidthRanges or { 1, 3 }
		local rayRange = o.PartRayRange or 5
		local angleRange = o.AngleRanges or { -360, 360 }
		local heightRange = o.HeightRanges or { 0, 0 }
		local tiltRange = o.TiltRanges or { -360, 360 }
		local yawRange = o.YawRanges or { 0, 0 }
		local rightCurve = o.RightCurve and -o.RightCurve or 0
		local leftCurve = o.LeftCurve or 0
		local rightOffset = o.RightOffset or 0
		local leftOffset = o.LeftOffset or 0
		local flourish = o.FlourishTypes or {}
		local speeds = o.IterationSpeeds or {}
		local anchorRange = o.FindAnchorRayRange or 6
		local faceTowardsAnchor = o.FaceTowardsAnchor
		if faceTowardsAnchor == nil then
			faceTowardsAnchor = true
		end
		local rightMade, leftMade = {}, {}
		local ignore = ignoreList()

		local anchor, result = findAnchor(cframe, anchorRange, ignore)
		if o.AnchorResultCallback then
			task.spawn(o.AnchorResultCallback, anchor, result and result.Instance, result and result.Material)
		end
		if not result then
			return
		end

		local rightStart = anchor * CFrame.new(widthRange[1], 0, 0)
		local rightEnd = anchor * CFrame.new(widthRange[2], 0, -distance)
		local leftStart = anchor * CFrame.new(-widthRange[1], 0, 0)
		local leftEnd = anchor * CFrame.new(-widthRange[2], 0, -distance)
		local rightMiddle = (rightStart.Position + rightEnd.Position) / 2
		local leftMiddle = (leftStart.Position + leftEnd.Position) / 2

		local n1 = 1
		for i = 0, distance, step do
			local alpha = i / distance
			local size = sizeRange[1] + (sizeRange[2] - sizeRange[1]) * alpha

			local rightControl = (CFrame.lookAt(rightMiddle, rightStart.Position) * CFrame.new(rightCurve, 0, rightOffset)).Position
			local rightPoint = (1 - alpha) ^ 2 * rightStart.Position + 2 * (1 - alpha) * alpha * rightControl + alpha ^ 2 * rightEnd.Position
			local rightPart, _, _, rightNormal = getPartFromRay(CFrame.new(rightPoint) * anchor.Rotation, rayRange, size, ignore)

			local leftControl = (CFrame.lookAt(leftMiddle, leftStart.Position) * CFrame.new(leftCurve, 0, leftOffset)).Position
			local leftPoint = (1 - alpha) ^ 2 * leftStart.Position + 2 * (1 - alpha) * alpha * leftControl + alpha ^ 2 * leftEnd.Position
			local leftPart, _, _, leftNormal = getPartFromRay(CFrame.new(leftPoint) * anchor.Rotation, rayRange, size, ignore)

			if rightPart then
				local direction = if faceTowardsAnchor then (anchor.Position - rightPart.Position).Unit else anchor.LookVector
				local base = CFrame.fromMatrix(rightPart.Position, direction:Cross(rightNormal), rightNormal)
				rightPart.CFrame = base
				local angle = between(angleRange)
				local tilt = -between(tiltRange)
				local yaw = -between(yawRange)
				local goal = base * CFrame.new(0, between(heightRange), 0) * CFrame.fromEulerAnglesXYZ(math.rad(angle), math.rad(tilt), math.rad(yaw))
				Modes[flourish.Entrance or "Enlarge"](rightPart, flourish.EntranceSpeed or 0.15, { CFrame = goal })
				table.insert(rightMade, { Part = rightPart, BasePartCFrame = base })
			end

			if leftPart then
				local direction = if faceTowardsAnchor then (anchor.Position - leftPart.Position).Unit else anchor.LookVector
				local base = CFrame.fromMatrix(leftPart.Position, direction:Cross(leftNormal), leftNormal)
				leftPart.CFrame = base
				local angle = between(angleRange)
				local tilt = between(tiltRange)
				local yaw = between(yawRange)
				local goal = base * CFrame.new(0, between(heightRange), 0) * CFrame.fromEulerAnglesXYZ(math.rad(angle), math.rad(tilt), math.rad(yaw))
				Modes[flourish.Entrance or "Enlarge"](leftPart, flourish.EntranceSpeed or 0.15, { CFrame = goal })
				table.insert(leftMade, { Part = leftPart, BasePartCFrame = base })
			end

			if speeds.Entrance then
				if (speeds.EntranceDivision or 3) == "Iterate" then
					wait(speeds.Entrance)
				elseif distance * (n1 / (speeds.EntranceDivision or 3)) <= i and i ~= distance then
					wait(speeds.Entrance)
					n1 += 1
				end
			end
		end

		local total = math.max(#rightMade, #leftMade)
		local n2 = 1
		for index = 1, total do
			for _, entry in { leftMade[index], rightMade[index] } do
				task.delay(between(o.HoldTimeRanges), function()
					Modes[flourish.Exit or "Shrink"](entry.Part, flourish.ExitSpeed or 0.75, { BasePartCFrame = entry.BasePartCFrame })
					task.spawn(function()
						task.wait((flourish.ExitSpeed or 0.75) + 0.1)
						returnPart(entry.Part)
					end)
				end)
			end
			if speeds.Exit then
				if (speeds.ExitDivision or 6) == "Iterate" then
					wait(speeds.Exit)
				elseif math.floor(total * (n2 / (speeds.ExitDivision or 6))) == index and index ~= total then
					wait(speeds.Exit)
					n2 += 1
				end
			end
		end
	end

	local ForbCrater = {}

	function ForbCrater.FromStyle(styleName, cframe, options)
		options = options or {}
		local style = Styles[styleName]
		if not style then
			return nil
		end
		local function run()
			return style(cframe, options)
		end
		if not options.CanYield then
			return task.spawn(run)
		end
		return run()
	end

	local renames = {
		BlockSize = "PartSizeRanges",
		Width = "WidthRanges",
		Height = "HeightRanges",
		Range = "PartRayRange",
		PartOffset = "PartOffsetRanges",
		HoldTime = "HoldTimeRanges",
		IterateSpeed = "IterationSpeeds",
	}

	function ForbCrater.new(styleName, cframe, options)
		for short, long in renames do
			options[long] = options[short]
			options[short] = nil
		end
		return ForbCrater.FromStyle(styleName, cframe, options)
	end

	return ForbCrater
end)()

local EBSoundEffects = (function()
	local RunService = EBRunService
	local SoundService = game:GetService("SoundService")

	local SoundEffects = {}

	local exp, cos, sin = math.exp, math.cos, math.sin

	local function positionVelocity(spring, now)
		local damper, speed = spring._damper, spring._speed
		local scaled = speed * (now - spring._time0)
		local damperSquared = damper * damper
		local height, cosine, sine
		if damperSquared < 1 then
			height = (1 - damperSquared) ^ 0.5
			local decay = exp(-damper * scaled) / height
			cosine = decay * cos(height * scaled)
			sine = decay * sin(height * scaled)
		elseif damperSquared == 1 then
			height = 1
			cosine = exp(-damper * scaled)
			sine = cosine * scaled
		else
			height = (damperSquared - 1) ^ 0.5
			local first = exp((-damper + height) * scaled) / (2 * height)
			local second = exp((-damper - height) * scaled) / (2 * height)
			cosine = first + second
			sine = first - second
		end
		local y = height * cosine
		local z = damper * sine
		local p1 = y + z
		local p2 = speed * sine
		local position = p1 * spring._position0 + (1 - p1) * spring._target + sine / speed * spring._velocity0
		local velocity = -p2 * spring._position0 + p2 * spring._target + (y - z) * spring._velocity0
		return position, velocity
	end

	local Spring = {}
	Spring.__index = function(spring, key)
		if key == "Position" or key == "Value" then
			return (positionVelocity(spring, tick()))
		elseif key == "Velocity" then
			local _, velocity = positionVelocity(spring, tick())
			return velocity
		elseif key == "Target" then
			return spring._target
		elseif key == "Damper" then
			return spring._damper
		elseif key == "Speed" then
			return spring._speed
		end
		error(("%q is not a valid member of Spring"):format(tostring(key)), 2)
	end
	Spring.__newindex = function(spring, key, value)
		local now = tick()
		if key == "Position" or key == "Value" then
			local _, velocity = positionVelocity(spring, now)
			spring._position0 = value
			spring._velocity0 = velocity
			spring._time0 = now
		elseif key == "Velocity" then
			spring._position0 = (positionVelocity(spring, now))
			spring._velocity0 = value
			spring._time0 = now
		elseif key == "Target" then
			local position, velocity = positionVelocity(spring, now)
			spring._position0 = position
			spring._velocity0 = velocity
			spring._target = value
			spring._time0 = now
		elseif key == "Damper" then
			local position, velocity = positionVelocity(spring, now)
			spring._position0 = position
			spring._velocity0 = velocity
			spring._damper = value
			spring._time0 = now
		elseif key == "Speed" then
			local position, velocity = positionVelocity(spring, now)
			spring._position0 = position
			spring._velocity0 = velocity
			spring._speed = if value < 0 then 0 else value
			spring._time0 = now
		else
			error(("%q is not a valid member of Spring"):format(tostring(key)), 2)
		end
	end

	function SoundEffects.newSpring(position)
		position = position or 0
		return setmetatable({
			_target = position,
			_position0 = position,
			_velocity0 = 0,
			_time0 = tick(),
			_damper = 1,
			_speed = 1,
		}, Spring)
	end

	local state = { equalizer = nil, group = nil }
	local mutators = {}
	local registered = {}
	local started = false

	local function resetProps()
		local equalizer = state.equalizer
		equalizer.HighGain = 0
		equalizer.MidGain = 0
		equalizer.LowGain = 0
		SoundService.AmbientReverb = Enum.ReverbType.NoReverb
	end

	local function ensure()
		if started then
			return
		end
		started = true
		local group = SoundService:FindFirstChild("Main")
		if not (group and group:IsA("SoundGroup")) then
			group = Instance.new("SoundGroup")
			group.Name = "Main"
			group.Volume = 1
			group.Parent = SoundService
		end
		local equalizer = group:FindFirstChildWhichIsA("EqualizerSoundEffect")
		if not equalizer then
			equalizer = Instance.new("EqualizerSoundEffect")
			equalizer.Parent = group
		end
		state.group = group
		state.equalizer = equalizer
		resetProps()
		RunService.Heartbeat:Connect(function()
			if #mutators > 0 then
				resetProps()
				for _, mutator in mutators do
					mutator.callback(state, SoundService)
				end
			end
		end)
	end

	local adopting = false
	function SoundEffects.adoptAllSounds()
		ensure()
		if adopting then
			return
		end
		adopting = true
		local group = state.group
		local function adopt(item)
			if item:IsA("Sound") and not item.SoundGroup then
				item.SoundGroup = group
			end
		end
		for _, item in game:GetDescendants() do
			adopt(item)
		end
		game.DescendantAdded:Connect(adopt)
	end

	function SoundEffects.getIsEffectMutatorCallbackRegistered(id)
		return registered[id] ~= nil
	end

	function SoundEffects.registerEffectMutatorCallback(id, executionOrder, callback)
		ensure()
		if registered[id] ~= nil then
			return
		end
		table.insert(mutators, { id = id, callback = callback, executionOrder = executionOrder })
		registered[id] = true
		table.sort(mutators, function(first, second)
			return first.executionOrder < second.executionOrder
		end)
	end

	function SoundEffects.removeEffectMutatorCallback(id)
		ensure()
		for index, mutator in mutators do
			if mutator.id == id then
				table.remove(mutators, index)
				break
			end
		end
		registered[id] = nil
		if #mutators <= 0 then
			resetProps()
		end
	end

	return SoundEffects
end)()

local EBScreenEffects = (function()
	local ContentProvider = game:GetService("ContentProvider")
	local Lighting = game:GetService("Lighting")
	local Players = game:GetService("Players")
	local RunService = EBRunService
	local SoundService = game:GetService("SoundService")
	local TweenService = game:GetService("TweenService")

	local ImpactFrames = true
	local RingingVolumeScale = 0.4
	local RingingAttack = 0.12

	local localPlayer = Players.LocalPlayer
	local rng = Random.new()

	local ScreenEffects = {}

	local env = {
		findSound = function()
			return nil
		end,
		shake = function() end,
	}

	function ScreenEffects.init(options)
		env.findSound = options.findSound or env.findSound
		env.shake = options.shake or env.shake
	end

	local springs = {}
	local loop = nil

	local function stepSpring(spring, dt)
		local steps = math.max(1, math.ceil(dt / 0.008))
		local h = dt / steps
		for _ = 1, steps do
			local acceleration = spring.speed * spring.speed * (spring.target - spring.position) - 2 * spring.damper * spring.speed * spring.velocity
			spring.velocity += acceleration * h
			spring.position += spring.velocity * h
		end
	end

	local function startLoop()
		if loop then
			return
		end
		loop = RunService.Heartbeat:Connect(function(dt)
			dt = math.min(dt, 0.05)
			for spring in pairs(springs) do
				stepSpring(spring, dt)
				if math.abs(spring.position - spring.target) < 1e-4 and math.abs(spring.velocity) < 1e-4 then
					spring.position = spring.target
					spring.velocity = 0
					springs[spring] = nil
					spring.callback(spring.target)
				else
					spring.callback(spring.position)
				end
			end
			if next(springs) == nil then
				loop:Disconnect()
				loop = nil
			end
		end)
	end

	local function newSpring(speed, damper, callback)
		return { speed = speed, damper = damper, position = 0, velocity = 0, target = 0, callback = callback }
	end

	local function tweenWithSpring(spring, target)
		spring.target = target
		springs[spring] = true
		startLoop()
	end

	local function shouldPlay(position, maxDistance, minDistance, characterToAlwaysPlayFor)
		if not ImpactFrames then
			return false
		end
		if characterToAlwaysPlayFor and localPlayer.Character == characterToAlwaysPlayFor then
			return true
		end
		if not position then
			return false
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return false
		end
		local distance = (camera.CFrame.Position - position).Magnitude
		if distance <= (minDistance or 0) then
			return true
		end
		return distance < (maxDistance or 50)
	end

	function ScreenEffects.distanceFromCharacter(position)
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			return (root.Position - position).Magnitude
		end
		return math.huge
	end

	local function unparentLighting()
		local moved = {}
		for _, child in Lighting:GetChildren() do
			table.insert(moved, child)
			child.Parent = nil
		end
		return function()
			for _, child in moved do
				pcall(function()
					child.Parent = Lighting
				end)
			end
		end
	end

	function ScreenEffects.impactFrameDefault(position, maxDistance, characterToAlwaysPlayFor)
		if not shouldPlay(position, maxDistance, 0, characterToAlwaysPlayFor) then
			return
		end
		local restore = unparentLighting()
		local correction = Instance.new("ColorCorrectionEffect")
		correction.Saturation = -1
		correction.Contrast = -5
		correction.Parent = Lighting
		task.delay(0.05, function()
			correction.Contrast = 0
			correction.Saturation = -1
			task.wait(0.05)
			local tween = TweenService:Create(correction, TweenInfo.new(0.05), { Saturation = 0, Contrast = 0 })
			tween:Play()
			tween.Completed:Once(function()
				correction:Destroy()
				restore()
			end)
		end)
	end

	function ScreenEffects.impactFrameBrightness(characterToAlwaysPlayFor, position, maxDistance, settings)
		if not shouldPlay(position, maxDistance, 0, characterToAlwaysPlayFor) then
			return
		end
		settings = settings or {}
		local multiplier = settings.mult or 1
		local scale = 1
		if position and maxDistance then
			local shouldScale = settings.shouldScale
			if shouldScale == nil then
				shouldScale = true
			end
			if shouldScale then
				local distance = ScreenEffects.distanceFromCharacter(position)
				scale = 1 - math.clamp(distance / maxDistance, 0, 1)
			end
		end
		local correction = Instance.new("ColorCorrectionEffect")
		correction.Brightness = 0.1 * multiplier * scale
		correction.Contrast = 0.2 * multiplier * scale
		correction.Parent = Lighting
		local tween = TweenService:Create(correction, TweenInfo.new(1), { Brightness = 0, Contrast = 0 })
		tween:Play()
		tween.Completed:Once(function()
			correction:Destroy()
		end)
	end

	local flashFrame, blurEffect, ringing
	local ringingSpring, brightnessSpring, blurSpring, ringingAttack

	local function setup()
		if flashFrame then
			return
		end
		local playerGui = localPlayer:WaitForChild("PlayerGui")
		local gui = Instance.new("ScreenGui")
		gui.Name = "EBExplosionEffects"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 100
		gui.Parent = playerGui
		flashFrame = Instance.new("Frame")
		flashFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		flashFrame.BorderSizePixel = 0
		flashFrame.Size = UDim2.new(1, 0, 1, 0)
		flashFrame.BackgroundTransparency = 1
		flashFrame.Parent = gui

		blurEffect = Instance.new("BlurEffect")
		blurEffect.Name = "ExplosionBlur"
		blurEffect.Size = 0
		blurEffect.Parent = Lighting

		local template = env.findSound("Ringing")
		if template and template:IsA("Sound") then
			ringing = template:Clone()
			ringing.Volume = 0
			ringing.Parent = SoundService
		end

		brightnessSpring = newSpring(36, 1, function(position)
			flashFrame.BackgroundTransparency = 1 - position
		end)
		blurSpring = newSpring(36, 1, function(position)
			blurEffect.Size = position
			blurEffect.Enabled = position > 0.05
		end)
		ringingAttack = Instance.new("NumberValue")
		ringingAttack.Value = 1
		ringingSpring = newSpring(1.33, 1, function(position)
			if ringing then
				ringing.Volume = position * RingingVolumeScale * ringingAttack.Value
				if position <= 0.0005 and ringing.IsPlaying then
					ringing:Stop()
				end
			end
		end)
	end

	function ScreenEffects.preload()
		setup()
		if ringing then
			pcall(function()
				ContentProvider:PreloadAsync({ ringing })
			end)
		end
	end

	local function setBrightness(value)
		tweenWithSpring(brightnessSpring, math.clamp(value, 0, rng:NextNumber(0.75, 0.8)))
	end

	local function setBlur(value)
		if EBFlags.lighter then
			value = value * 0.6
		end
		tweenWithSpring(blurSpring, math.clamp(value, 0, rng:NextNumber(6, 8)))
	end

	local SoundEffects = nil
	local muffleSpring = nil
	local function muffle(strength)
		if not SoundEffects then
			SoundEffects = EBSoundEffects
			muffleSpring = SoundEffects.newSpring()
		end
		muffleSpring.Position = strength * -15
		if not SoundEffects.getIsEffectMutatorCallbackRegistered("explosion") then
			SoundEffects.registerEffectMutatorCallback("explosion", 9, function(effectState, _)
				local equalizer = effectState.equalizer
				local position = muffleSpring.Position
				equalizer.HighGain = math.min(equalizer.HighGain, position)
				equalizer.MidGain = math.min(equalizer.MidGain, position)
				if position >= -0.1 then
					SoundEffects.removeEffectMutatorCallback("explosion")
				end
			end)
		end
	end

	function ScreenEffects.explosionDistance(distance, blastRadius, blastPressure, sound, options)
		setup()
		local reach = blastRadius * 4
		local factor = 1 - math.clamp(distance / reach, 0, 1)
		local strength = math.clamp(blastPressure / 50 * factor, 0, 1)
		if strength <= 0 then
			return
		end

		local contributed = 0
		local function setContribution(value)
			setBrightness(brightnessSpring.target - contributed + value)
			setBlur(blurSpring.target - contributed * 8 + value * 8)
			contributed = value
		end

		ringingSpring.position = math.clamp(ringingSpring.position + strength * 0.5, 0, 0.5)
		ringingAttack.Value = 0
		TweenService:Create(ringingAttack, TweenInfo.new(RingingAttack, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = 1 }):Play()
		tweenWithSpring(ringingSpring, 0)
		if ringing then
			ringing.Looped = true
			if not ringing.IsPlaying then
				ringing:Play()
			end
		end
		if options and options.includeMuffle then
			muffle(strength)
		end
		env.shake(strength * 35, 40, 0, 0.66)

		local connection
		connection = RunService.Heartbeat:Connect(function()
			if sound and sound.Parent and sound.IsPlaying then
				setContribution(sound.PlaybackLoudness / 1000 * rng:NextNumber(0.775, 0.8) * strength)
			else
				connection:Disconnect()
				setBrightness(brightnessSpring.target - contributed)
				setBlur(blurSpring.target - contributed * 8)
			end
		end)
	end

	return ScreenEffects
end)()

local EBCameraShake = (function()
	local RunService = EBRunService

	local rng = Random.new()
	local PositionInfluence = Vector3.new(0.15, 0.15, 0.15)
	local shakes = {}

	local CameraShake = {}

	function CameraShake.ShakeOnce(magnitude, roughness, _fadeIn, fadeOut)
		table.insert(shakes, {
			magnitude = magnitude,
			roughness = roughness,
			fadeOut = math.max(fadeOut or 0.25, 0.001),
			fade = 1,
			sustain = false,
			tick = rng:NextNumber(-100, 100),
			positionInfluence = PositionInfluence,
			rotationInfluence = Vector3.zero,
		})
	end

	function CameraShake.ShakeSustain(magnitude, roughness, fadeIn, _fadeOut, positionInfluence, rotationInfluence)
		fadeIn = fadeIn or 0
		local shake = {
			magnitude = magnitude,
			roughness = roughness,
			fadeIn = fadeIn,
			fadeOut = 0.001,
			fade = if fadeIn > 0 then 0 else 1,
			sustain = true,
			tick = rng:NextNumber(-100, 100),
			positionInfluence = positionInfluence or Vector3.zero,
			rotationInfluence = rotationInfluence or Vector3.zero,
		}
		table.insert(shakes, shake)
		local handle = {}
		function handle.StartFadeOut(_, seconds)
			seconds = seconds or shake.fadeIn
			if seconds == 0 then
				shake.fade = 0
			end
			shake.fadeOut = math.max(seconds, 0.001)
			shake.fadeIn = 0
			shake.sustain = false
		end
		return handle
	end

	RunService:BindToRenderStep("EBCameraShake", Enum.RenderPriority.Camera.Value + 100, function(dt)
		if #shakes == 0 then
			return
		end
		local position = Vector3.zero
		local rotation = Vector3.zero
		for index = #shakes, 1, -1 do
			local shake = shakes[index]
			if not shake.sustain and shake.fade <= 0 then
				table.remove(shakes, index)
			else
				local t = shake.tick
				local offset = Vector3.new(math.noise(t, 0) * 0.5, math.noise(0, t) * 0.5, math.noise(t, t) * 0.5)
				if shake.sustain then
					if shake.fadeIn and shake.fadeIn > 0 and shake.fade < 1 then
						shake.fade = math.min(shake.fade + dt / shake.fadeIn, 1)
					end
					shake.tick = t + dt * shake.roughness
				else
					shake.fade -= dt / shake.fadeOut
					shake.tick = t + dt * shake.roughness * shake.fade
				end
				local scaled = offset * shake.magnitude * shake.fade * (100 / 60)
				position += scaled * shake.positionInfluence
				rotation += scaled * shake.rotationInfluence
			end
		end
		local camera = workspace.CurrentCamera
		if camera then
			if rotation == Vector3.zero then
				camera.CFrame *= CFrame.new(position)
			else
				camera.CFrame *= CFrame.new(position) * CFrame.Angles(0, math.rad(rotation.Y), 0) * CFrame.Angles(math.rad(rotation.X), 0, math.rad(rotation.Z))
			end
		end
	end)

	return CameraShake
end)()

EBOnStop(function()
	if EBEffects then
		EBEffects:Destroy()
		EBEffects = nil
	end
	for _, name in ipairs({ "EBBoltParts", "EBCraterParts", "EffectsJunk", "EBGoreJunk", "IFrameLandedVfx" }) do
		local item = workspace:FindFirstChild(name)
		if item then
			item:Destroy()
		end
	end
	local blur = Lighting:FindFirstChild("ExplosionBlur")
	if blur then
		blur:Destroy()
	end
	local pg = Player:FindFirstChildOfClass("PlayerGui")
	local gui = pg and pg:FindFirstChild("EBExplosionEffects")
	if gui then
		gui:Destroy()
	end
	for _, name in ipairs({ "EnergyBladeBloodHitOverlayAttachment", "EnergyBladeBasePartHitOverlayAttachment", "EnergyBladeDustHitAttachment" }) do
		local item = workspace.Terrain:FindFirstChild(name)
		if item then
			item:Destroy()
		end
	end
end)

do
	local newBolt = EBLightningBolt.new
	EBLightningBolt.new = function(a0, a1, count, ...)
		if EBFlags.lighter and type(count) == "number" then
			count = math.max(3, math.floor(count * 0.75 + 0.5))
		end
		return newBolt(a0, a1, count, ...)
	end
	local function thinner(settings)
		if EBFlags.lighter and type(settings) == "table" and type(settings.PartCount) == "number" and not settings.EBThinned then
			local copy = table.clone(settings)
			copy.EBThinned = true
			copy.PartCount = math.max(3, math.floor(settings.PartCount * 0.75 + 0.5))
			return copy
		end
		return settings
	end
	local newCrater = EBForbCrater.new
	if type(newCrater) == "function" then
		EBForbCrater.new = function(style, cframe, settings, ...)
			return newCrater(style, cframe, thinner(settings), ...)
		end
	end
	local fromStyle = EBForbCrater.FromStyle
	if type(fromStyle) == "function" then
		EBForbCrater.FromStyle = function(style, cframe, settings, ...)
			return fromStyle(style, cframe, thinner(settings), ...)
		end
	end
end

local EBGeneralFx = (function()
	local Debris = game:GetService("Debris")
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local TweenService = game:GetService("TweenService")

	local LightningBolt, ForbCrater, ScreenEffects = EBLightningBolt, EBForbCrater, EBScreenEffects

	local localPlayer = Players.LocalPlayer
	local rng = Random.new()

	local MaxRenderDistance = 100
	local folder = EBFolder
	local energyBlade = EBBladeFolder
	local general = EBGeneral

	local LaunchDebrisEnabled = false
	local craterModule = nil
	local function launchDebris(position, radius)
		if not LaunchDebrisEnabled then
			return
		end
		if craterModule == nil then
			local module = general and general:FindFirstChild("CraterClient")
			craterModule = module and require(module) or false
		end
		if craterModule then
			craterModule.LaunchDebris(position, radius)
		end
	end

	local function findPath(path)
		local item = energyBlade
		for name in string.gmatch(path, "[^%.]+") do
			item = item and item:FindFirstChild(name)
		end
		return item
	end

	local function findSound(name)
		local found = general and general:FindFirstChild(name, true)
		if found and found:IsA("Sound") then
			return found
		end
		return nil
	end

	local AssetPaths = {
		GkDash = "General.GkDash",
		GkTeleport = "General.GkTeleport",
		GkExplosion = "General.GkExplosion",
		PullOut = "ZigZag.PullOut",
		WallHitFloor = "ZigZag.WallHitFloor",
		ZigZagSound = "ZigZag.ZigZagSound",
		ExplosionSound = "BallShot.ExplosionSound",
	}

	local function getAsset(name)
		local asset = findPath(AssetPaths[name])
		if not asset then
			return nil
		end
		return asset
	end

	local function asRoot(item)
		if item:IsA("BasePart") then
			return item
		end
		if item:IsA("Model") then
			return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
		end
		return nil
	end

	local function solid(item)
		local list = item:GetDescendants()
		table.insert(list, item)
		for _, part in list do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			end
		end
	end

	local function setCFrame(item, cframe)
		if item:IsA("Model") then
			item:PivotTo(cframe)
		else
			item.CFrame = cframe
		end
	end

	local function emitObject(item)
		local list = item:GetDescendants()
		table.insert(list, item)
		for _, emitter in list do
			if emitter:IsA("ParticleEmitter") then
				local count = emitter:GetAttribute("EmitCount")
				if count then
					local function fire()
						if not emitter.Parent then
							return
						end
						local duration = emitter:GetAttribute("EmitDuration")
						if type(duration) == "number" and duration > 0 then
							emitter.Enabled = true
							task.delay(duration, function()
								emitter.Enabled = false
							end)
						end
						emitter:Emit(count)
					end
					local delay = emitter:GetAttribute("EmitDelay")
					if type(delay) == "number" and delay > 0 then
						task.delay(delay, fire)
					else
						fire()
					end
				end
			end
		end
	end

	local function inRange(position)
		local camera = workspace.CurrentCamera
		return camera ~= nil and (camera.CFrame.Position - position).Magnitude < MaxRenderDistance
	end

	local function playFrom(template, parent, volumeMultiplier)
		if not template or not template:IsA("Sound") then
			return nil
		end
		local sound = template:Clone()
		sound.Volume *= volumeMultiplier or 1
		sound.Parent = parent
		sound:Play()
		sound.Ended:Once(function()
			sound:Destroy()
		end)
		Debris:AddItem(sound, math.max(sound.TimeLength, 1) / math.max(sound.PlaybackSpeed, 0.1) + 1)
		return sound
	end

	local function spawnEffect(name, cframe, seconds)
		local template = getAsset(name)
		if not template then
			return nil
		end
		local clone = template:Clone()
		solid(clone)
		setCFrame(clone, cframe)
		clone.Parent = EBEffectsFolder()
		Debris:AddItem(clone, seconds)
		return clone
	end

	local function bolt(startPoint, endPoint, parts, settings)
		local attachment0 = LightningBolt.createMockAttachment(startPoint)
		local attachment1 = LightningBolt.createMockAttachment(endPoint)
		local lightning = LightningBolt.new(attachment0, attachment1, parts)
		for key, value in settings do
			lightning[key] = value
		end
		return lightning
	end

	local BoltBlue = ColorSequence.new(Color3.fromRGB(62, 123, 255), Color3.fromRGB(62, 123, 255))
	local BoltLight = Color3.fromRGB(105, 155, 255)

	local function gkDash(startCFrame, endCFrame, attacker)
		if not inRange(startCFrame.Position) then
			return
		end
		local look = CFrame.lookAt(startCFrame.Position, endCFrame.Position)
		local clone = spawnEffect("GkDash", look, 2)
		if not clone then
			return
		end
		emitObject(clone)
		if clone:IsA("Model") then
			local alpha = Instance.new("NumberValue")
			alpha.Parent = clone
			alpha.Changed:Connect(function(value)
				clone:PivotTo(look + (endCFrame.Position - look.Position) * value)
			end)
			TweenService:Create(alpha, TweenInfo.new(1.5), { Value = 1 }):Play()
		else
			TweenService:Create(clone, TweenInfo.new(1.5), { Position = endCFrame.Position }):Play()
		end
		local root = asRoot(clone)
		local zigzag = getAsset("ZigZagSound")
		if zigzag and root then
			playFrom(zigzag, root)
		end

		for _ = 1, 4 do
			bolt(look, endCFrame, 6, {
				CurveSize0 = math.random(-3, 3),
				CurveSize1 = math.random(-3, 3),
				PulseSpeed = 6,
				PulseLength = 0.75,
				FadeLength = 0.2,
				MaxRadius = 9,
				Thickness = 0.2,
				AnimationSpeed = 0,
				Color = BoltBlue,
			})
		end
		ScreenEffects.impactFrameBrightness(attacker)
	end

	local function gkTeleport(cframe, attacker)
		if not inRange(cframe.Position) then
			return
		end
		local clone = spawnEffect("GkTeleport", cframe, 2)
		if not clone then
			return
		end
		emitObject(clone)
		local root = asRoot(clone)
		local zigzag = getAsset("ZigZagSound")
		if zigzag and root then
			playFrom(zigzag, root)
		end
		ScreenEffects.impactFrameBrightness(attacker)
	end

	local function gkExplosion(cframe, radius, pressure, withDecor, attacker)
		if not inRange(cframe.Position) then
			return
		end
		if withDecor == nil then
			withDecor = true
		end
		local isAttacker = attacker ~= nil and attacker == EBChar()
		if isAttacker then
			ScreenEffects.impactFrameDefault(cframe.Position, radius * 2, attacker)
		end

		local clone = spawnEffect("GkExplosion", cframe, 6)
		if not clone then
			return
		end
		emitObject(clone)
		local root = asRoot(clone)
		local sound = root and playFrom(getAsset("ExplosionSound"), root, 0.5)

		local center = root and root.CFrame or cframe
		local startPoint = LightningBolt.createMockAttachment(center)
		task.spawn(function()
			for index = 1, 8 do
				local endPoint = LightningBolt.createMockAttachment(center * CFrame.new(math.random(-60, 60), math.random(3, 60), math.random(-60, 60)))
				local lightning = LightningBolt.new(startPoint, endPoint, 16)
				lightning.CurveSize0 = math.random(-3, 3)
				lightning.CurveSize1 = math.random(-3, 3)
				lightning.PulseSpeed = index % 2 == 0 and 10 or 5
				lightning.PulseLength = 1
				lightning.FadeLength = 0.2
				lightning.MaxRadius = index % 2 == 0 and 14 or 4
				lightning.Thickness = 1
				lightning.AnimationSpeed = index % 2
				lightning.Frequency = index % 2 == 0 and 5 or 1
				lightning.Color = BoltLight
				task.wait()
			end
		end)
		task.spawn(function()
			task.wait(0.1)
			for _ = 1, 6 do
				local endPoint = LightningBolt.createMockAttachment(center * CFrame.new(math.random(-80, 80), math.random(10, 30), math.random(-80, 80)))
				local lightning = LightningBolt.new(startPoint, endPoint, 12)
				lightning.CurveSize0 = math.random(-3, 3)
				lightning.CurveSize1 = math.random(-3, 3)
				lightning.PulseSpeed = 4
				lightning.PulseLength = 0.5
				lightning.FadeLength = 0.2
				lightning.MaxRadius = 4
				lightning.Thickness = 1
				lightning.AnimationSpeed = 0
				lightning.Frequency = 1
				lightning.Color = BoltLight
				task.wait(math.random(1, 2) / 10)
			end
		end)

		ForbCrater.FromStyle("Crater", cframe, {
			PartCount = 15,
			Radius = 20,
			PartSizeRanges = { 2, 3 },
			WidthRanges = { 30, 40 },
			PartOffsetRanges = { -12.5, 0 },
			HoldTimeRanges = { 2, 2.75 },
			AnchorResultCallback = function(anchor)
				local ground = clone:FindFirstChild("Ground", true)
				if ground then
					if anchor then
						if ground:IsA("Attachment") then
							ground.WorldCFrame = anchor * CFrame.new(0, ground.Position.Y, 0) * CFrame.Angles(0, 0.017453292519943295, 0)
						elseif ground:IsA("BasePart") then
							ground.CFrame = anchor * CFrame.new(0, ground.Position.Y, 0) * CFrame.Angles(0, 0.017453292519943295, 0)
						end
					else
						ground:Destroy()
					end
				end
				if not withDecor or not anchor then
					return
				end
				local mark = spawnEffect("WallHitFloor", CFrame.new(anchor.Position) * cframe.Rotation * CFrame.new(0, 1, 0), 6)
				if mark then
					local floor = mark:FindFirstChild("EmitAttachment2", true)
					local floorEmitter = floor and floor:FindFirstChild("Floor")
					if floorEmitter and floorEmitter:IsA("ParticleEmitter") then
						floorEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 0, 0))
					end
					emitObject(mark)
				end
			end,
		})

		if withDecor then
			local pathStart = cframe * CFrame.new(0, 0, -4)
			local pathEnd = pathStart * CFrame.new(0, 0, -25)
			local length = math.clamp((pathStart.Position - pathEnd.Position).Magnitude, 0, 25)
			ForbCrater.new("Path", CFrame.lookAt(pathStart.Position, pathEnd.Position), {
				BlockSize = { 2, 3 },
				Distance = length,
				Width = { 4, 12 },
				IterateSpeed = { Entrance = 0.033, EntranceDivision = 6, EntranceSpeed = 1, Exit = 0.1 },
				FlourishTypes = { Exit = "Melt", ExitDivision = "Iterate", ExitSpeed = 1 },
				StepSize = length * 0.125,
				HoldTime = { 2, 2.75 },
			})
		else
			ForbCrater.new("Crater", cframe, {
				PartCount = 8,
				Radius = 2.5,
				Range = 15,
				BlockSize = { 1, 1.5 },
				PartXSizeRanges = { 1.5, 2 },
				Width = { 50, 70 },
				PartOffset = { -0.5, 0.5 },
				HoldTime = { 2, 2.75 },
			})
		end

		launchDebris(cframe.Position, radius)

		ForbCrater.FromStyle("Break", cframe, {
			PartCount = 15,
			PartSizeRanges = { 1.5, 2 },
			HeightRanges = { 50, 100 },
			OffsetRanges = { Vector3.new(-20, 0, -20), Vector3.new(20, 5, 20) },
			HoldTimeRanges = { 1.3, 1.8 },
		})
		ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
	end

	local function pullOutExplosion(cframe, radius, pressure, attacker)
		if not inRange(cframe.Position) then
			return
		end
		local clone = spawnEffect("PullOut", cframe, 6)
		if not clone then
			return
		end
		emitObject(clone)
		local root = asRoot(clone)
		local sound = root and playFrom(getAsset("ExplosionSound"), root, 0.5)
		launchDebris(cframe.Position, radius)
		ForbCrater.FromStyle("Break", cframe, {
			PartCount = 7.5,
			PartSizeRanges = { 1.5, 2 },
			HeightRanges = { 50, 100 },
			OffsetRanges = { Vector3.new(-10, 0, -10), Vector3.new(10, 5, 10) },
			HoldTimeRanges = { 1.3, 1.8 },
		})
		ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
	end

	local cameraShake = EBCameraShake

	ScreenEffects.init({
		findSound = findSound,
		shake = function(...)
			if cameraShake then
				cameraShake.ShakeOnce(...)
			end
		end,
	})


	task.spawn(function()
		local event = EBRemote("GKEffectEvent")
		if not event then
			return
		end
		event.OnClientEvent:Connect(function(kind, a, b, c, d, e)
			if kind == "dash" then
				if typeof(a) == "CFrame" and typeof(b) == "CFrame" then
					gkDash(a, b, c)
				end
			elseif kind == "teleport" then
				if typeof(a) == "CFrame" then
					gkTeleport(a, b)
				end
			elseif kind == "explosion" then
				if typeof(a) == "CFrame" and type(b) == "number" and type(c) == "number" then
					gkExplosion(a, b, c, d, e)
				end
			elseif kind == "pullOut" then
				if typeof(a) == "CFrame" and type(b) == "number" and type(c) == "number" then
					pullOutExplosion(a, b, c, d)
				end
			end
		end)
	end)

	return true
end)()

local EBSkillFx = (function()
	local Debris = game:GetService("Debris")
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = EBRunService
	local SoundService = game:GetService("SoundService")
	local TweenService = game:GetService("TweenService")

	local MaxRenderDistance = 400
	local BallSpeed = 285
	local BoltLight = Color3.fromRGB(105, 155, 255)
	local BoltDark = Color3.fromRGB(75, 125, 225)

	local LightningBolt, ForbCrater, ScreenEffects = EBLightningBolt, EBForbCrater, EBScreenEffects
	local folder = EBFolder
	local energyBlade = EBBladeFolder
	local localPlayer = Players.LocalPlayer

	local cameraShake = EBCameraShake

	local function getAsset(path)
		local item = energyBlade
		for part in string.gmatch(path, "[^%.]+") do
			item = item and item:FindFirstChild(part)
		end
		return item
	end

	local MainEqualizer = { LowGain = 0, MidGain = 0, HighGain = 0 }
	local mainGroup = SoundService:FindFirstChild("Main")
	if not (mainGroup and mainGroup:IsA("SoundGroup")) then
		mainGroup = Instance.new("SoundGroup")
		mainGroup.Name = "Main"
		mainGroup.Volume = 1
		local equalizer = Instance.new("EqualizerSoundEffect")
		for property, value in MainEqualizer or {} do
			equalizer[property] = value
		end
		equalizer.Parent = mainGroup
		mainGroup.Parent = SoundService
	end

	local junk = workspace:FindFirstChild("EffectsJunk")
	if not junk then
		junk = Instance.new("Folder")
		junk.Name = "EffectsJunk"
		junk.Parent = workspace
	end

	local function newMaid()
		local tasks = {}
		local maid = {}
		function maid.Give(item)
			table.insert(tasks, item)
			return item
		end
		function maid.Destroy()
			local list = table.clone(tasks)
			table.clear(tasks)
			for _, item in list do
				local kind = typeof(item)
				if kind == "function" then
					pcall(item)
				elseif kind == "Instance" then
					item:Destroy()
				elseif kind == "RBXScriptConnection" then
					item:Disconnect()
				end
			end
		end
		return maid
	end

	local function emitObject(item)
		local list = item:GetDescendants()
		table.insert(list, item)
		for _, emitter in list do
			if emitter:IsA("ParticleEmitter") then
				local count = emitter:GetAttribute("EmitCount")
				if count then
					emitter:Emit(count)
				end
			end
		end
	end

	local function toggleObject(item, on)
		for _, descendant in item:GetDescendants() do
			if descendant:IsA("ParticleEmitter") or descendant:IsA("Trail") or descendant:IsA("Beam") then
				descendant.Enabled = on
			end
		end
	end

	local function lightObject(item, seconds, holdSeconds)
		local lights = {}
		for _, descendant in item:GetDescendants() do
			if descendant:IsA("PointLight") or descendant:IsA("SpotLight") then
				table.insert(lights, descendant)
				local brightness = descendant.Brightness
				descendant.Brightness = 0
				descendant.Range = 0
				TweenService:Create(descendant, TweenInfo.new(seconds), { Brightness = brightness, Range = brightness }):Play()
			end
		end
		if holdSeconds then
			task.delay(holdSeconds, function()
				for _, light in lights do
					if light.Parent then
						TweenService:Create(light, TweenInfo.new(seconds), { Brightness = 0, Range = 0 }):Play()
					end
				end
			end)
		end
	end

	local function setPivot(item, cframe)
		if item:IsA("Model") then
			item:PivotTo(cframe)
		else
			item.CFrame = cframe
		end
	end

	local function inRange(position)
		local camera = workspace.CurrentCamera
		return camera ~= nil and (camera.CFrame.Position - position).Magnitude < MaxRenderDistance
	end

	local function playSoundOn(template, parent, keep)
		if not template or not template:IsA("Sound") then
			return nil
		end
		local sound = template:Clone()
		if not sound.SoundGroup then
			sound.SoundGroup = mainGroup
		end
		sound.Parent = parent
		sound:Play()
		if not keep then
			sound.Ended:Once(function()
				sound:Destroy()
			end)
			Debris:AddItem(sound, math.max(sound.TimeLength, 1) / math.max(sound.PlaybackSpeed, 0.1) + 1)
		end
		return sound
	end

	local function fadeOutSound(sound, seconds)
		if sound and sound.Parent then
			TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0 }):Play()
			Debris:AddItem(sound, seconds + 0.1)
		end
	end

	local function bladeOf(character)
		if character == EBChar() and EBBladeModel then
			return EBBladeModel
		end
		for _, child in character:GetChildren() do
			if child:IsA("Tool") and child:FindFirstChild("Energy", true) then
				return child
			end
		end
		return nil
	end

	local function dissipate(bolt)
		if bolt.DestroyDissipate then
			bolt:DestroyDissipate(0.2)
		elseif bolt.Destroy then
			bolt:Destroy()
		end
	end

	local balls = {}

	local function destroyBall(character)
		local state = balls[character]
		balls[character] = nil
		if state then
			state.maid.Destroy()
		end
	end

	local flyingBalls = {}

	local function destroyState(character, state)
		if balls[character] == state then
			destroyBall(character)
		else
			state.maid.Destroy()
		end
	end

	local function detachBall(character)
		local old = balls[character]
		if not old then
			return
		end
		if old.independent then
			flyingBalls[character] = flyingBalls[character] or {}
			table.insert(flyingBalls[character], old)
			balls[character] = nil
		else
			destroyBall(character)
		end
	end

	local function ballPreStart(character)
		if typeof(character) ~= "Instance" then
			return
		end
		detachBall(character)
		local tool = bladeOf(character)
		local handle = tool and tool:FindFirstChild("Handle", true)
		if not handle then
			return
		end
		local state = { tool = tool, maid = newMaid(), bolts = {} }
		balls[character] = state
		playSoundOn(getAsset("BallShot.StartSound"), handle)
		local charging = playSoundOn(getAsset("BallShot.ChargingSound"), handle, true)
		state.chargingSound = charging
		state.maid.Give(function()
			fadeOutSound(charging, 1)
		end)
	end

	local function lightningProps(maid, ball, rangeX, rangeY, rangeZ, worldRandom, parts)
		local from = { WorldAxis = Vector3.new(0, 1, 0), WorldPosition = ball.Position }
		local to = { WorldAxis = if worldRandom then Vector3.new(0, 0, 0) else Vector3.new(0, 1, 0), WorldPosition = ball.Position }
		local last = 0
		local function update()
			if os.clock() - last < Random.new():NextNumber(0.1, 0.15) then
				return
			end
			last = os.clock()
			from.WorldPosition = ball.Position
			local x, y, z = math.random(rangeX[1], rangeX[2]), math.random(rangeY[1], rangeY[2]), math.random(rangeZ[1], rangeZ[2])
			to.WorldPosition = if worldRandom then ball.Position + Vector3.new(x, y, z) else (ball.CFrame * CFrame.new(x, y, z)).Position
		end
		update()
		maid.Give(RunService.Heartbeat:Connect(update))
		return from, to, parts
	end

	local function ballStart(character, noShake)
		local state = balls[character]
		if not state or state.ball then
			return
		end
		local template = getAsset("BallSlam.Ball")
		local energy = state.tool:FindFirstChild("Energy", true)
		if not template or not energy then
			return
		end
		local ball = template:Clone()
		ball.Anchored = false
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.Massless = true
		ball.CFrame = energy.CFrame * CFrame.new(0, 0, -4)
		ball.Parent = junk
		state.ball = ball
		state.maid.Give(ball)

		local weld = Instance.new("Weld")
		weld.Part0 = energy
		weld.Part1 = ball
		weld.C0 = CFrame.new(0, 0, -4)
		weld.Parent = ball
		state.weld = weld

		if not noShake and character == EBChar() and cameraShake and cameraShake.ShakeSustain then
			state.shake = cameraShake.ShakeSustain(0.75, 20, 0, 1, Vector3.new(0.15, 0.15, 0.15))
			state.maid.Give(function()
				if state.shake then
					state.shake:StartFadeOut()
					state.shake = nil
				end
			end)
		end

		local bolts = {}
		state.maid.Give(function()
			for _, item in bolts do
				dissipate(item[1])
			end
		end)

		local function addBolt(rangeX, rangeY, rangeZ, worldRandom, parts, curve, fade, radius, thickness, speed, frequency, color)
			local bolt = LightningBolt.new(lightningProps(state.maid, ball, rangeX, rangeY, rangeZ, worldRandom, parts))
			table.insert(bolts, { bolt, curve })
			bolt.FadeLength = fade
			bolt.MaxRadius = radius
			bolt.Thickness = thickness
			bolt.AnimationSpeed = speed
			if frequency then
				bolt.Frequency = frequency
			end
			bolt.Color = color
			return bolt
		end
		for _ = 1, 3 do
			addBolt({ -10, 10 }, { -10, 10 }, { -10, 10 }, nil, 12, { -1, 1 }, 0.2, 2, 0.5, 16, 1, BoltLight)
		end
		addBolt({ -4, 4 }, { -4, 4 }, { -4, 4 }, true, 6, { -5, 5 }, 0.2, 3, 0.2, 8, nil, BoltLight)
		addBolt({ -4, 4 }, { -4, 4 }, { -4, 4 }, true, 12, { -40, 40 }, 0.8, 4, 0.2, 4, nil, BoltLight)
		addBolt({ -4, 4 }, { -4, 4 }, { -4, 4 }, true, 6, { -5, 5 }, 0.2, 3, 0.2, 8, nil, BoltDark)
		local last = addBolt({ -4, 4 }, { -4, 4 }, { -4, 4 }, true, 12, { -40, 40 }, 0.8, 4, 0.2, 4, nil, BoltDark)

		local nextCurve = 0
		state.maid.Give(RunService.Heartbeat:Connect(function()
			if os.clock() - nextCurve < 0.1 then
				return
			end
			nextCurve = os.clock()
			for _, item in bolts do
				last.CurveSize0 = math.random(item[2][1], item[2][2])
				last.CurveSize1 = math.random(item[2][1], item[2][2])
			end
		end))
	end

	local function ballBodyWind(character, lift)
		local state = balls[character]
		local torso = typeof(character) == "Instance" and character:FindFirstChild("Torso")
		local template = state and torso and getAsset("BallSlam.StartWind")
		if not template then
			return
		end
		local clone = template:Clone()
		clone.CFrame = torso.CFrame * CFrame.new(0, lift or 0, 0)
		clone.Parent = junk
		Debris:AddItem(clone, 6)
		emitObject(clone)
	end

	local function ballShot(character, origin, direction, distance, floorCFrame)
		local state = balls[character]
		if not state or not state.ball or typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" or type(distance) ~= "number" then
			return
		end
		state.independent = true
		local ball, energy = state.ball, state.tool:FindFirstChild("Energy", true)

		if state.chargingSound then
			state.chargingSound.Parent = ball
		end

		if state.shake then
			state.shake:StartFadeOut()
			state.shake = nil
		end
		ScreenEffects.impactFrameBrightness(character)

		local shoot = getAsset("BallShot.Shoot")
		if shoot and energy then
			local clone = shoot:Clone()
			clone.CFrame = energy.CFrame * CFrame.new(0, 0, -4)
			clone.Parent = junk
			Debris:AddItem(clone, 1)
			emitObject(clone)
			playSoundOn(getAsset("BallShot.ShootSound"), clone)
		end
		local dust = getAsset("BallShot.ShootFloorDust")
		if dust and typeof(floorCFrame) == "CFrame" then
			local clone = dust:Clone()
			setPivot(clone, floorCFrame)
			clone.Parent = junk
			Debris:AddItem(clone, 2)
			emitObject(clone)
		end

		ball.Anchored = true
		if state.weld then
			state.weld:Destroy()
		end

		direction = direction.Unit
		ball.CFrame = CFrame.lookAt(origin, origin + direction)
		local moved = 0
		local flight
		flight = state.maid.Give(RunService.Heartbeat:Connect(function(deltaTime)
			if not ball.Parent then
				flight:Disconnect()
				return
			end
			moved = math.min(moved + deltaTime * BallSpeed, distance)
			ball.CFrame = CFrame.lookAt(origin + direction * moved, origin + direction * (moved + 1))
			if moved >= distance then
				flight:Disconnect()
			end
		end))
		task.delay(distance / BallSpeed + 5, function()
			destroyState(character, state)
		end)
	end

	local slamKeys = {}

	local function ballExplosion(character, cframe, radius, pressure, slam)
		if typeof(cframe) ~= "CFrame" or type(radius) ~= "number" or type(pressure) ~= "number" then
			return
		end
		local state
		if not slam and flyingBalls[character] and #flyingBalls[character] > 0 then
			state = table.remove(flyingBalls[character], 1)
		else
			state = balls[character]
		end
		if state and state.ball then
			toggleObject(state.ball, false)
			if state.weld then
				state.weld:Destroy()
				state.weld = nil
			end
			state.ball.Anchored = true
			state.ball.CFrame = cframe
			task.delay(0.8, function()
				destroyState(character, state)
			end)
		end
		if not inRange(cframe.Position) then
			return
		end

		local template = getAsset(if slam then "BallSlam.Explosion" else "BallShot.Explosion")
		if not template then
			return
		end
		local clone = template:Clone()
		clone.CFrame = cframe
		clone.Parent = junk
		Debris:AddItem(clone, 6)
		local sound = playSoundOn(getAsset("BallShot.ExplosionSound"), clone)
		if slam then
			ScreenEffects.impactFrameDefault(cframe.Position, radius * 2, character)
		end
		if slam and state and state.shake then
			state.shake:StartFadeOut()
			state.shake = nil
		end
		emitObject(clone)

		local center = LightningBolt.createMockAttachment(cframe)
		task.spawn(function()
			for index = 1, 8 do
				local ending = LightningBolt.createMockAttachment(cframe * CFrame.new(math.random(-60, 60), math.random(3, 60), math.random(-60, 60)))
				local bolt = LightningBolt.new(center, ending, 16)
				bolt.CurveSize0 = math.random(-3, 3)
				bolt.CurveSize1 = math.random(-3, 3)
				bolt.PulseSpeed = if index % 2 == 0 then 10 else 5
				bolt.PulseLength = 1
				bolt.FadeLength = 0.2
				bolt.MaxRadius = if index % 2 == 0 then 14 else 4
				bolt.Thickness = 1
				bolt.AnimationSpeed = index % 2
				bolt.Frequency = if index % 2 == 0 then 5 else 1
				bolt.Color = BoltLight
				task.wait()
			end
		end)
		task.spawn(function()
			task.wait(0.1)
			for _ = 1, 6 do
				local ending = LightningBolt.createMockAttachment(cframe * CFrame.new(math.random(-80, 80), math.random(10, 30), math.random(-80, 80)))
				local bolt = LightningBolt.new(center, ending, 12)
				bolt.CurveSize0 = math.random(-3, 3)
				bolt.CurveSize1 = math.random(-3, 3)
				bolt.PulseSpeed = 4
				bolt.PulseLength = 0.5
				bolt.FadeLength = 0.2
				bolt.MaxRadius = 4
				bolt.Thickness = 1
				bolt.AnimationSpeed = 0
				bolt.Frequency = 1
				bolt.Color = BoltLight
				task.wait(math.random(1, 2) / 10)
			end
		end)

		ForbCrater.new("Crater", cframe, {
			PartCount = 8,
			Radius = 6,
			Range = 15,
			BlockSize = { 1, 2 },
			PartXSizeRanges = { 2, 4 },
			Width = { 50, 70 },
			PartOffset = { -2.5, 0 },
			HoldTime = { 2, 2.75 },
		})
		ForbCrater.FromStyle("Crater", cframe, {
			PartCount = 35,
			Radius = 50,
			PartSizeRanges = { 2.5, 4 },
			WidthRanges = { 50, 70 },
			PartOffsetRanges = { -30, 0 },
			HoldTimeRanges = { 2, 2.75 },
			AnchorResultCallback = function(anchor)
				local ground = clone:FindFirstChild("Ground", true)
				if ground then
					if anchor then
						ground.WorldCFrame = anchor * CFrame.new(0, ground.Position.Y, 0) * CFrame.Angles(0, 0.017453292519943295, 0)
					else
						ground:Destroy()
					end
				end
			end,
		})
		ForbCrater.FromStyle("Break", cframe, {
			PartCount = 15,
			PartSizeRanges = { 1.5, 2 },
			HeightRanges = { 50, 100 },
			OffsetRanges = { Vector3.new(-20, 0, -20), Vector3.new(20, 5, 20) },
			HoldTimeRanges = { 1.3, 1.8 },
		})
		ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
	end

	local function slamFootStep(character, cframe)
		if not slamKeys[character] or typeof(cframe) ~= "CFrame" or not inRange(cframe.Position) then
			return
		end
		local template = getAsset("ThunderStrikes.FootWind")
		if not template then
			return
		end
		local clone = template:Clone()
		clone.CFrame = cframe * CFrame.Angles(math.pi / 2, 0, 0)
		clone.Parent = junk
		Debris:AddItem(clone, 6)
		emitObject(clone)
	end

	local function slamPullOut(character, cframe, radius, pressure)
		if not slamKeys[character] or typeof(cframe) ~= "CFrame" or type(radius) ~= "number" or type(pressure) ~= "number" then
			return
		end
		slamKeys[character] = nil
		if not inRange(cframe.Position) then
			return
		end
		local template = getAsset("ZigZag.PullOut")
		if not template then
			return
		end
		local clone = template:Clone()
		clone.CFrame = cframe
		clone.Parent = junk
		Debris:AddItem(clone, 6)
		local sound = playSoundOn(getAsset("BallShot.ExplosionSound"), clone)
		if sound then
			sound.Volume *= 0.5
		end
		emitObject(clone)
		ForbCrater.FromStyle("Break", cframe, {
			PartCount = 7.5,
			PartSizeRanges = { 1.5, 2 },
			HeightRanges = { 50, 100 },
			OffsetRanges = { Vector3.new(-10, 0, -10), Vector3.new(10, 5, 10) },
			HoldTimeRanges = { 1.3, 1.8 },
		})
		ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
	end

	local thunders = {}

	local function destroyThunder(character)
		local state = thunders[character]
		thunders[character] = nil
		if state then
			state.maid.Destroy()
		end
	end

	local function thunderPreStart(character, replay)
		if typeof(character) ~= "Instance" or (thunders[character] and not replay) then
			return
		end
		local tool = bladeOf(character)
		local handle = tool and tool:FindFirstChild("Handle", true)
		local root = character:FindFirstChild("HumanoidRootPart")
		if not handle and not root then
			return
		end
		if not thunders[character] then
			thunders[character] = { tool = tool, maid = newMaid() }
		end
		playSoundOn(getAsset("BallShot.StartSound"), handle or root)
	end

	local function thunderStrike(character, cframe, radius, pressure, delay, windCFrame)
		if typeof(cframe) ~= "CFrame" or type(radius) ~= "number" or type(pressure) ~= "number" then
			return
		end
		if not thunders[character] then
			thunderPreStart(character)
		end
		local state = thunders[character]
		if not state or not inRange(cframe.Position) then
			return
		end
		local thunderTemplate = getAsset("ThunderStrikes.Thunder")
		local shootTemplate = getAsset("ThunderStrikes.Shoot")
		if not thunderTemplate then
			return
		end

		local maid = newMaid()
		task.delay(6 + (delay or 0), function()
			maid.Destroy()
		end)
		local tool = state.tool

		local thunder = thunderTemplate:Clone()
		maid.Give(thunder)
		setPivot(thunder, cframe)
		thunder.Parent = junk

		local shoot = shootTemplate and shootTemplate:Clone()
		if shoot then
			maid.Give(shoot)
			shoot.Parent = junk
			playSoundOn(getAsset("ThunderStrikes.ZapSound"), shoot)
		end

		local function doStrike()
			local lightning = thunder:FindFirstChild("Lightning", true)
			local floor = thunder:FindFirstChild("Floor", true)
			local clouds = thunder:FindFirstChild("Clouds", true)
			if lightning then
				playSoundOn(getAsset("ThunderStrikes.StrikeSound"), lightning)
			end

			local explosionSound = getAsset("ThunderStrikes.ExplosionSound")
			local sound = nil
			if explosionSound and floor then
				local copy = explosionSound:Clone()
				maid.Give(copy)
				local chorus = copy:FindFirstChild("ChorusSoundEffect")
				if chorus then
					chorus.Depth = Random.new():NextNumber(0, 0.3)
					chorus.Rate = Random.new():NextNumber(0, 0.4)
				end
				local flange = copy:FindFirstChild("FlangeSoundEffect")
				if flange then
					flange.Depth = Random.new():NextNumber(0, 1)
					flange.Rate = Random.new():NextNumber(0, 4)
				end
				copy.Parent = floor
				copy:Play()
				sound = copy
			end
			if floor then
				emitObject(floor)
			end
			if lightning then
				emitObject(lightning)
			end
			if clouds then
				lightObject(clouds, 0.2, 0.3)
			end

			local energy = if tool and tool.Parent == character then tool:FindFirstChild("Energy", true) else nil
			if shoot and energy then
				shoot.CFrame = energy.CFrame * CFrame.new(0, 0, -1.5) * CFrame.Angles(-math.pi / 2, 0, 0)
				emitObject(shoot)
			end

			local origin = (floor or thunder:FindFirstChildWhichIsA("BasePart", true) or { CFrame = cframe }).CFrame
			local center = LightningBolt.createMockAttachment(origin)
			task.spawn(function()
				for index = 1, 8 do
					local ending = LightningBolt.createMockAttachment(origin * CFrame.new(math.random(-40, 40), math.random(3, 40), math.random(-40, 40)))
					local bolt = LightningBolt.new(center, ending, 16)
					bolt.CurveSize0 = math.random(-1.5, 1.5)
					bolt.CurveSize1 = math.random(-1.5, 1.5)
					bolt.PulseSpeed = if index % 2 == 0 then 10 else 5
					bolt.PulseLength = 0.5
					bolt.FadeLength = 0.1
					bolt.MaxRadius = if index % 2 == 0 then 7 else 2
					bolt.Thickness = 1
					bolt.AnimationSpeed = index % 2
					bolt.Frequency = if index % 2 == 0 then 5 else 1
					bolt.Color = BoltLight
					task.wait()
				end
			end)

			ForbCrater.FromStyle("Crater", cframe, {
				PartCount = 35,
				Radius = 35,
				PartSizeRanges = { 1.5, 3 },
				WidthRanges = { 0, 100 },
				PartOffsetRanges = { -25, 0 },
				HoldTimeRanges = { 1.75, 2.5 },
				AnchorResultCallback = function(anchor)
					local ground = thunder:FindFirstChild("Ground", true)
					if ground then
						if anchor then
							ground.WorldCFrame = anchor * CFrame.new(0, ground.Position.Y, 0) * CFrame.Angles(0, 0.017453292519943295, 0)
						else
							ground:Destroy()
						end
					end
				end,
			})
			ForbCrater.FromStyle("Break", cframe, {
				PartCount = 11.25,
				PartSizeRanges = { 1.5, 2 },
				HeightRanges = { 50, 100 },
				OffsetRanges = { Vector3.new(-15, 0, -15), Vector3.new(15, 5, 15) },
				HoldTimeRanges = { 1.3, 1.8 },
			})
			ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
		end

		local clouds = thunder:FindFirstChild("Clouds", true)
		if delay and clouds then
			local scale = (1 + delay) / 0.65
			for _, child in clouds:GetChildren() do
				if child:IsA("ParticleEmitter") then
					child.Lifetime = NumberRange.new(child.Lifetime.Min * scale, child.Lifetime.Max * scale)
				end
			end
		end
		if clouds then
			emitObject(clouds)
		end
		if delay then
			task.delay(delay, doStrike)
		else
			doStrike()
		end

		if typeof(windCFrame) == "CFrame" then
			local windTemplate = getAsset("ThunderStrikes.ShootWind")
			if windTemplate then
				local wind = windTemplate:Clone()
				wind.CFrame = windCFrame
				wind.Parent = junk
				Debris:AddItem(wind, 6)
				emitObject(wind)
			end
		end
	end

	local zigs = {}
	local invisible = {}

	local function invisProps(item)
		if item:IsA("BasePart") then
			return { Transparency = 1 }
		elseif item:IsA("ParticleEmitter") then
			item:Clear()
			return { Enabled = false }
		elseif item:IsA("Texture") or item:IsA("Decal") then
			return { Transparency = 1 }
		elseif item:IsA("BillboardGui") or item:IsA("Beam") or item:IsA("Trail") or item:IsA("Light") then
			return { Enabled = false }
		elseif item:IsA("Humanoid") then
			return { DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None }
		end
		return nil
	end

	local function invisApply(record, item)
		local props = invisProps(item)
		if props and not record.saved[item] then
			local old = {}
			for name, value in props do
				old[name] = item[name]
				item[name] = value
			end
			record.saved[item] = old
		end
	end

	local function invisAdd(character)
		if typeof(character) ~= "Instance" then
			return
		end
		local record = invisible[character]
		if not record then
			record = { count = 0, saved = {} }
			invisible[character] = record
		end
		record.count += 1
		if record.count == 1 then
			for _, item in character:GetDescendants() do
				invisApply(record, item)
			end
			record.connection = character.DescendantAdded:Connect(function(item)
				invisApply(record, item)
			end)
		end
	end

	local function invisRemove(character)
		local record = invisible[character]
		if not record or record.count <= 0 then
			return
		end
		record.count -= 1
		if record.count == 0 then
			if record.connection then
				record.connection:Disconnect()
			end
			for item, old in record.saved do
				if item.Parent then
					for name, value in old do
						pcall(function()
							item[name] = value
						end)
					end
				end
			end
			invisible[character] = nil
		end
	end

	local function zigInvisAdd(state, character)
		state.invis += 1
		invisAdd(character)
	end

	local function zigRevertInvis(state, character)
		if state.invisHeld then
			state.invisHeld = false
			state.invis -= 1
			invisRemove(character)
		end
	end

	local function destroyBodyPressure(state)
		local pressure = state.pressure
		if pressure then
			state.pressure = nil
			toggleObject(pressure.clone, false)
			Debris:AddItem(pressure.clone, 2)
			pressure.connection:Disconnect()
		end
	end

	local function destroyZig(character)
		local state = zigs[character]
		zigs[character] = nil
		if state then
			while state.invis > 0 do
				state.invis -= 1
				invisRemove(character)
			end
			state.invisHeld = false
			destroyBodyPressure(state)
			state.maid.Destroy()
		end
	end

	local function doBodyFlicker(part, mode)
		local template = getAsset(if mode == "horizontal" then "ZigZag.BodyFlickerHorizontal" else "ZigZag.BodyFlicker")
		if not template or not part then
			return
		end
		local clone = template:Clone()
		Debris:AddItem(clone, 2)
		local function follow()
			if part.Parent then
				clone.CFrame = CFrame.new(part.Position)
			end
		end
		follow()
		local connection = RunService.Heartbeat:Connect(follow)
		task.delay(2, function()
			connection:Disconnect()
		end)
		clone.Parent = junk
		emitObject(clone)
	end

	local function shakeNear(character, position, magnitude, roughness, fadeIn, fadeOut, maxDistance)
		if not cameraShake then
			return
		end
		local strength = magnitude
		if character ~= EBChar() then
			local camera = workspace.CurrentCamera
			if not camera or not maxDistance then
				return
			end
			local distance = (camera.CFrame.Position - position).Magnitude
			if distance >= maxDistance then
				return
			end
			strength = magnitude * (1 - distance / maxDistance)
		end
		pcall(cameraShake.ShakeOnce, strength, roughness, fadeIn, fadeOut)
	end

	local function streakBolts(dash, target, pulseLength, fadeLength)
		for _ = 1, 4 do
			local from = LightningBolt.createMockAttachment(dash.CFrame)
			local to = LightningBolt.createMockAttachment(target * CFrame.new(math.random(-3, 3), math.random(-2, 2), 0))
			local bolt = LightningBolt.new(from, to, 6)
			bolt.CurveSize0 = math.random(-3, 3)
			bolt.CurveSize1 = math.random(-3, 3)
			bolt.PulseSpeed = 5
			bolt.PulseLength = pulseLength
			bolt.FadeLength = fadeLength
			bolt.MaxRadius = 4
			bolt.Thickness = 0.3
			bolt.Frequency = 2
			bolt.Color = BoltLight
		end
	end

	local function blastEffects(cframe, clone, radius, pressure, sound, pathFrom)
		local center = LightningBolt.createMockAttachment(cframe)
		task.spawn(function()
			for index = 1, 8 do
				local ending = LightningBolt.createMockAttachment(cframe * CFrame.new(math.random(-60, 60), math.random(3, 60), math.random(-60, 60)))
				local bolt = LightningBolt.new(center, ending, 16)
				bolt.CurveSize0 = math.random(-3, 3)
				bolt.CurveSize1 = math.random(-3, 3)
				bolt.PulseSpeed = if index % 2 == 0 then 10 else 5
				bolt.PulseLength = 1
				bolt.FadeLength = 0.2
				bolt.MaxRadius = if index % 2 == 0 then 14 else 4
				bolt.Thickness = 1
				bolt.AnimationSpeed = index % 2
				bolt.Frequency = if index % 2 == 0 then 5 else 1
				bolt.Color = BoltLight
				task.wait()
			end
		end)
		task.spawn(function()
			task.wait(0.1)
			for _ = 1, 6 do
				local ending = LightningBolt.createMockAttachment(cframe * CFrame.new(math.random(-80, 80), math.random(10, 30), math.random(-80, 80)))
				local bolt = LightningBolt.new(center, ending, 12)
				bolt.CurveSize0 = math.random(-3, 3)
				bolt.CurveSize1 = math.random(-3, 3)
				bolt.PulseSpeed = 4
				bolt.PulseLength = 0.5
				bolt.FadeLength = 0.2
				bolt.MaxRadius = 4
				bolt.Thickness = 1
				bolt.AnimationSpeed = 0
				bolt.Frequency = 1
				bolt.Color = BoltLight
				task.wait(math.random(1, 2) / 10)
			end
		end)
		ForbCrater.new("Crater", cframe, {
			PartCount = 8,
			Radius = 6,
			Range = 15,
			BlockSize = { 1, 2 },
			PartXSizeRanges = { 2, 4 },
			Width = { 50, 70 },
			PartOffset = { -2.5, 0 },
			HoldTime = { 2, 2.75 },
		})
		ForbCrater.FromStyle("Crater", cframe, {
			PartCount = 35,
			Radius = 50,
			PartSizeRanges = { 2.5, 4 },
			WidthRanges = { 50, 70 },
			PartOffsetRanges = { -30, 0 },
			HoldTimeRanges = { 2, 2.75 },
			AnchorResultCallback = function(anchor)
				local ground = clone:FindFirstChild("Ground", true)
				if ground then
					if anchor then
						ground.WorldCFrame = anchor * CFrame.new(0, ground.Position.Y, 0) * CFrame.Angles(0, 0.017453292519943295, 0)
					else
						ground:Destroy()
					end
				end
			end,
		})
		if pathFrom then
			local target = pathFrom * CFrame.new(0, 0, -25)
			local distance = math.clamp((pathFrom.Position - target.Position).Magnitude, 0, 25)
			ForbCrater.new("Path", CFrame.lookAt(pathFrom.Position, target.Position), {
				BlockSize = { 3, 4 },
				Distance = distance,
				Width = { 8, 16 },
				IterateSpeed = { Entrance = 0.033, EntranceDivision = 6, EntranceSpeed = 1, Exit = 0.1 },
				FlourishTypes = { Exit = "Melt", ExitDivision = "Iterate", ExitSpeed = 1 },
				StepSize = distance * 0.125,
				HoldTime = { 2, 2.75 },
			})
		end
		ForbCrater.FromStyle("Break", cframe, {
			PartCount = 15,
			PartSizeRanges = { 1.5, 2 },
			HeightRanges = { 50, 100 },
			OffsetRanges = { Vector3.new(-20, 0, -20), Vector3.new(20, 5, 20) },
			HoldTimeRanges = { 1.3, 1.8 },
		})
		ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
	end

	local function zigPreStart(character)
		if typeof(character) ~= "Instance" then
			return
		end
		if zigs[character] then
			destroyZig(character)
		end
		local tool = bladeOf(character)
		local handle = tool and tool:FindFirstChild("Handle", true)
		if not handle then
			return
		end
		local torso = character:FindFirstChild("Torso")
		zigs[character] = {
			tool = tool,
			maid = newMaid(),
			invis = 0,
			invisHeld = false,
			bodyColor = ColorSequence.new(if torso and torso:IsA("BasePart") then torso.Color else Color3.new(1, 1, 1)),
		}
		playSoundOn(getAsset("BallShot.StartSound"), handle)
	end

	local function zigCrouch(character, floorCFrame)
		local state = zigs[character]
		local torso = state and character:FindFirstChild("Torso")
		if not state or not torso then
			return
		end
		if typeof(floorCFrame) == "CFrame" and inRange(floorCFrame.Position) then
			local template = getAsset("ZigZag.CrouchStartup")
			if template then
				local clone = template:Clone()
				Debris:AddItem(clone, 2)
				emitObject(clone)
				clone.CFrame = floorCFrame
				clone.Parent = junk
			end
		end
		doBodyFlicker(torso, "vertical")
		if character == EBChar() then
			if cameraShake then
				pcall(cameraShake.ShakeOnce, 2, 40, 0, 0.25, Vector3.new(0, 1, 0))
			end
			invisAdd(character)
			task.delay(0.1, function()
				invisRemove(character)
			end)
		end
	end

	local function zigStart(character, floorCFrame)
		local state = zigs[character]
		local hrp = state and character:FindFirstChild("HumanoidRootPart")
		if not state or not hrp then
			return
		end
		local template = getAsset("ZigZag.Startup")
		if template then
			local clone = template:Clone()
			Debris:AddItem(clone, 3)
			clone.CFrame = hrp.CFrame * CFrame.new(0, -2.8, 0)
			clone.Parent = junk
			local ground = clone:FindFirstChild("Ground", true)
			if ground then
				if typeof(floorCFrame) == "CFrame" then
					ground.WorldCFrame = floorCFrame
				else
					ground:Destroy()
				end
			end
			emitObject(clone)
		end
		local dashTemplate = getAsset("ZigZag.Dash")
		if dashTemplate then
			local dash = dashTemplate:Clone()
			dash.Anchored = true
			dash.CanCollide = false
			dash.CanQuery = false
			state.maid.Give(function()
				Debris:AddItem(dash, 6)
			end)
			state.dash = dash
			dash.CFrame = hrp.CFrame * CFrame.new(-20, 0, 5)
			dash.Parent = junk
		end
		playSoundOn(getAsset("ZigZag.ZigZagStartSound"), hrp)
		zigInvisAdd(state, character)
		state.invisHeld = true
		if character == EBChar() then
			if cameraShake then
				pcall(cameraShake.ShakeOnce, 25, 40, 0, 0.2)
			end
			ScreenEffects.impactFrameBrightness(character)
		end
	end

	local function zigZag(character, flag, first)
		local state = zigs[character]
		local hrp = state and character:FindFirstChild("HumanoidRootPart")
		local dash = state and state.dash
		if not state or not hrp or not dash then
			return
		end
		local offset
		if first then
			offset = CFrame.new(if flag then -15 else 15, 0, -12)
		else
			offset = CFrame.new(if flag then -20 else 20, 0, -18)
		end
		local target = hrp.CFrame * offset
		local dashPosition = dash.Position
		if first then
			dashPosition = hrp.Position + hrp.CFrame.LookVector * 8 + hrp.CFrame.RightVector * 12 * (if flag then -1 else 1)
		end
		dash.CFrame = CFrame.lookAt(dashPosition, target.Position)
		TweenService:Create(dash, TweenInfo.new(0.25), { Position = target.Position }):Play()
		emitObject(dash)
		streakBolts(dash, target, 2.5, 0.4)
		playSoundOn(getAsset("ZigZag.ZigZagSound"), dash)
		shakeNear(character, target.Position, 10, 40, 0, 0.25, 75)
	end

	local function zigJumpPreStart(character)
		local state = zigs[character]
		local torso = state and character:FindFirstChild("Torso")
		if not state or not torso then
			return
		end
		local sound = playSoundOn(getAsset("ZigZag.JumpSound"), torso, true)
		state.jumpSound = sound
		state.maid.Give(function()
			if sound then
				Debris:AddItem(sound, 6)
			end
		end)
	end

	local function zigJumpStart(character)
		local state = zigs[character]
		local torso, hrp = character:FindFirstChild("Torso"), character:FindFirstChild("HumanoidRootPart")
		local dash = state and state.dash
		if not state or not torso or not hrp or not dash then
			return
		end
		zigRevertInvis(state, character)

		detachBall(character)
		if not balls[character] then
			balls[character] = { tool = state.tool, maid = newMaid(), bolts = {} }
			ballStart(character, true)
		end

		local dashPosition = dash.Position
		local target = CFrame.new(torso.Position) * CFrame.new(0, 5, 0)
		dash.CFrame = CFrame.lookAt(dashPosition, target.Position)
		TweenService:Create(dash, TweenInfo.new(0.25), { Position = target.Position }):Play()
		emitObject(dash)

		if character == EBChar() then
			task.delay(0.1, function()
				invisAdd(character)
				task.delay(0.1, function()
					invisRemove(character)
					doBodyFlicker(torso)
				end)
			end)
		else
			doBodyFlicker(torso)
		end

		local jumpTemplate = getAsset("ZigZag.Jump")
		if jumpTemplate then
			local clone = jumpTemplate:Clone()
			Debris:AddItem(clone, 6)
			clone.CFrame = CFrame.new(dashPosition)
			emitObject(clone)
			clone.Parent = junk
		end
		streakBolts(dash, target, 1, 0.2)
		playSoundOn(getAsset("ZigZag.ZigZagSound"), dash)

		task.delay(0.3, function()
			if zigs[character] ~= state or state.pressure then
				return
			end
			local template = getAsset("ZigZag.BodyPressure")
			if not template then
				return
			end
			local clone = template:Clone()
			local function follow()
				if torso.Parent and hrp.Parent then
					clone.CFrame = CFrame.lookAlong(torso.Position, hrp.CFrame.LookVector)
				end
			end
			follow()
			local connection = RunService.Heartbeat:Connect(follow)
			state.pressure = { clone = clone, connection = connection }
			local white, white2 = clone:FindFirstChild("White"), clone:FindFirstChild("White2")
			if white then
				white.Color = state.bodyColor
			end
			if white2 then
				white2.Color = state.bodyColor
			end
			clone.Parent = junk
			for _, child in clone:GetChildren() do
				if child:IsA("ParticleEmitter") then
					local rate = child.Rate
					child.Rate = 0
					TweenService:Create(child, TweenInfo.new(1), { Rate = rate }):Play()
				end
			end
		end)
	end

	local function zigJumpPreEnd(character)
		local state = zigs[character]
		local torso = state and character:FindFirstChild("Torso")
		local dash = state and state.dash
		if not state or not torso or not dash then
			return
		end
		local trails = {}
		for _, child in dash:GetChildren() do
			if child:IsA("Trail") and child.Enabled then
				child.Enabled = false
				table.insert(trails, child)
			end
		end
		task.delay(0, function()
			dash.Position = torso.Position
			for _, trail in trails do
				trail.Enabled = true
			end
		end)
	end

	local function zigJumpEnd(character)
		local state = zigs[character]
		local torso = state and character:FindFirstChild("Torso")
		local dash = state and state.dash
		if not state or not torso or not dash then
			return
		end
		destroyBodyPressure(state)
		local dashPosition = dash.Position
		local target = CFrame.new(torso.Position)
		dash.CFrame = CFrame.lookAt(dashPosition, target.Position)
		TweenService:Create(dash, TweenInfo.new(0.25), { Position = target.Position }):Play()
		playSoundOn(getAsset("ZigZag.ZigZagSound"), dash)
		emitObject(dash)
		streakBolts(dash, target, 1, 0.2)
	end

	local function zigJumpExplode(character, cframe, early, radius, pressure)
		local state = zigs[character]
		if not state or typeof(cframe) ~= "CFrame" or type(radius) ~= "number" or type(pressure) ~= "number" then
			return
		end
		destroyBodyPressure(state)
		zigRevertInvis(state, character)

		local ballState = balls[character]
		if ballState and ballState.ball then
			if ballState.weld then
				ballState.weld:Destroy()
				ballState.weld = nil
			end
			ballState.ball.Anchored = true
			ballState.ball.CFrame = cframe
			toggleObject(ballState.ball, false)
			task.delay(0.8, function()
				destroyState(character, ballState)
			end)
		end

		if inRange(cframe.Position) then
			local template = getAsset("ZigZag.Explosion")
			if template then
				local clone = template:Clone()
				Debris:AddItem(clone, 6)
				clone.CFrame = cframe
				clone.Parent = junk
				local sound = state.jumpSound
				if early then
					if sound then
						sound:Stop()
					end
					sound = playSoundOn(getAsset("BallShot.ExplosionSound"), clone)
				end
				emitObject(clone)
				blastEffects(cframe, clone, radius, pressure, sound)
			end
		end
		task.delay(1.5, function()
			if zigs[character] == state then
				destroyZig(character)
			end
		end)
	end

	local function zigWall(character, cframe, water, radius, pressure, floorCFrame)
		local state = zigs[character]
		local torso, hrp = character:FindFirstChild("Torso"), character:FindFirstChild("HumanoidRootPart")
		if not state or not torso or not hrp or typeof(cframe) ~= "CFrame" or type(radius) ~= "number" or type(pressure) ~= "number" then
			return
		end
		zigRevertInvis(state, character)
		if inRange(cframe.Position) then
			local template = getAsset("ZigZag.Explosion")
			if template then
				local clone = template:Clone()
				Debris:AddItem(clone, 4)
				clone.CFrame = cframe
				clone.Parent = junk
				local sound = playSoundOn(getAsset("BallShot.ExplosionSound"), clone)
				emitObject(clone)

				if character == EBChar() then
					task.delay(0.1, function()
						invisAdd(character)
						task.delay(0.1, function()
							invisRemove(character)
							doBodyFlicker(torso, "horizontal")
						end)
					end)
				else
					doBodyFlicker(torso, "horizontal")
				end

				if typeof(floorCFrame) == "CFrame" then
					local foot = getAsset("ZigZag.WallHitFoot")
					if foot then
						local footClone = foot:Clone()
						task.delay(1, function()
							toggleObject(footClone, false)
							Debris:AddItem(footClone, 2)
						end)
						footClone.Parent = junk
						local weld = Instance.new("Weld")
						weld.Part0 = hrp
						weld.Part1 = footClone
						weld.C0 = CFrame.new(0, -2.8, 0)
						weld.Parent = footClone
					end
					local floorTemplate = getAsset("ZigZag.WallHitFloor")
					if floorTemplate then
						local floorClone = floorTemplate:Clone()
						Debris:AddItem(floorClone, 6)
						floorClone.CFrame = floorCFrame * CFrame.new(0, floorClone.Size.Y / 2, 0)
						emitObject(floorClone)
						floorClone.Parent = junk
					end
				end
				blastEffects(cframe, clone, radius, pressure, sound, if typeof(floorCFrame) == "CFrame" then floorCFrame else nil)
			end
		end
		destroyZig(character)
	end

	local function zigPullOut(character, cframe, radius, pressure)
		local state = zigs[character]
		if not state or typeof(cframe) ~= "CFrame" or type(radius) ~= "number" or type(pressure) ~= "number" then
			return
		end
		if inRange(cframe.Position) then
			local template = getAsset("ZigZag.PullOut")
			if template then
				local clone = template:Clone()
				Debris:AddItem(clone, 6)
				clone.CFrame = cframe
				clone.Parent = junk
				local sound = playSoundOn(getAsset("BallShot.ExplosionSound"), clone)
				if sound then
					sound.Volume *= 0.75
				end
				emitObject(clone)
				ForbCrater.FromStyle("Break", cframe, {
					PartCount = 7.5,
					PartSizeRanges = { 1.5, 2 },
					HeightRanges = { 50, 100 },
					OffsetRanges = { Vector3.new(-10, 0, -10), Vector3.new(10, 5, 10) },
					HoldTimeRanges = { 1.3, 1.8 },
				})
				ScreenEffects.explosionDistance(ScreenEffects.distanceFromCharacter(cframe.Position), radius, pressure, sound)
			end
		end
		destroyZig(character)
	end

	task.spawn(function()
		local event = EBRemote("SkillEffectEvent")
		if not event then
			return
		end
		event.OnClientEvent:Connect(function(kind, character, a, b, c, d, e)
			if typeof(character) ~= "Instance" then
				return
			end
			if kind == "ballPreStart" then
				ballPreStart(character)
			elseif kind == "ballStart" then
				ballStart(character)
			elseif kind == "ballBodyWind" then
				ballBodyWind(character)
			elseif kind == "ballShot" then
				ballShot(character, a, b, c, d)
			elseif kind == "ballExplosion" then
				ballExplosion(character, a, b, c)
			elseif kind == "ballEnd" or kind == "slamEnd" then
				local state = balls[character]
				if state and not state.independent then
					destroyBall(character)
				end
			elseif kind == "slamPreStart" then
				slamKeys[character] = true
				ballPreStart(character)
			elseif kind == "slamBodyWind" then
				ballBodyWind(character, 1)
			elseif kind == "slamExplosion" then
				ballExplosion(character, a, b, c, true)
				task.delay(1.5, function()
					slamKeys[character] = nil
				end)
			elseif kind == "slamFootStep" then
				slamFootStep(character, a)
			elseif kind == "slamPullOut" then
				slamPullOut(character, a, b, c)
			elseif kind == "thunderPreStart" then
				thunderPreStart(character, a == true)
			elseif kind == "thunder" then
				thunderStrike(character, a, b, c, d, e)
			elseif kind == "thunderFootStep" then
				if thunders[character] and typeof(a) == "CFrame" and inRange(a.Position) then
					local template = getAsset("ThunderStrikes.FootWind")
					if template then
						local clone = template:Clone()
						clone.CFrame = a * CFrame.Angles(math.pi / 2, 0, 0)
						clone.Parent = junk
						Debris:AddItem(clone, 6)
						emitObject(clone)
					end
				end
			elseif kind == "zzPreStart" then
				zigPreStart(character)
			elseif kind == "zzCrouch" then
				zigCrouch(character, a)
			elseif kind == "zzStart" then
				zigStart(character, a)
			elseif kind == "zzZigZag" then
				zigZag(character, a, b)
			elseif kind == "zzJumpPreStart" then
				zigJumpPreStart(character)
			elseif kind == "zzJumpStart" then
				zigJumpStart(character)
			elseif kind == "zzJumpPreEnd" then
				zigJumpPreEnd(character)
			elseif kind == "zzJumpEnd" then
				zigJumpEnd(character)
			elseif kind == "zzJumpExplode" then
				zigJumpExplode(character, a, b, c, d)
			elseif kind == "zzWall" then
				zigWall(character, a, b, c, d, e)
			elseif kind == "zzPullOut" then
				zigPullOut(character, a, b, c)
			elseif kind == "zzEnd" then
				destroyZig(character)
			elseif kind == "thunderEnd" then
				destroyThunder(character)
			end
		end)
	end)

	return true
end)()

local EBVfx = (function()
	local TweenService = game:GetService("TweenService")
	local Debris = game:GetService("Debris")

	local home = EBFolder
	local folder = if home.Name == "ENERGYBLADEVFXLOL"
		then home
		else (home.Parent or game:GetService("ReplicatedStorage")):WaitForChild("ENERGYBLADEVFXLOL", math.huge)

	local function getGeneralFolder()
		if home.Name == "COMBATGENERALVFXLOL" then
			return home
		end
		return (folder.Parent and folder.Parent:FindFirstChild("COMBATGENERALVFXLOL")) or game:GetService("ReplicatedStorage"):FindFirstChild("COMBATGENERALVFXLOL")
	end

	local function findGeneral(name, waitSeconds)
		local deadline = os.clock() + (waitSeconds or 0)
		repeat
			local general = getGeneralFolder()
			local found = (general and general:FindFirstChild(name, true)) or folder:FindFirstChild(name, true)
			if found then
				return found
			end
			if (waitSeconds or 0) > 0 then
				task.wait(0.25)
			end
		until os.clock() >= deadline
		return nil
	end

	local function emitAll(root, multiplier)
		for _, item in { root, table.unpack(root:GetDescendants()) } do
			if item:IsA("ParticleEmitter") then
				local count = item:GetAttribute("EmitCount") or math.max(1, math.ceil(item.Rate * 0.2))
				count = math.max(1, math.floor(count * (multiplier or 1) + 0.5))
				local delay = item:GetAttribute("EmitDelay") or 0
				local function fire()
					local duration = item:GetAttribute("EmitDuration")
					if type(duration) == "number" and duration > 0 then
						item.Enabled = true
						task.delay(duration, function()
							item.Enabled = false
						end)
					end
					item:Emit(count)
				end
				if delay > 0 then
					task.delay(delay, fire)
				else
					fire()
				end
			end
		end
	end

	local function emitObject(root, extra, at)
		local camera = workspace.CurrentCamera
		local position = at or (root:IsA("Attachment") and root.WorldPosition or root.Position)
		local factor = 1
		if camera then
			local distance = (camera.CFrame.Position - position).Magnitude
			factor = math.clamp((distance - 50) * (0.1 - 1) / (250 - 50) + 1, 0.1, 1)
		end
		local list = root:GetDescendants()
		table.insert(list, root)
		for _, item in list do
			if item:IsA("ParticleEmitter") then
				local count = item:GetAttribute("EmitCount")
				if count then
					local amount = math.max(count * (extra or 1) * factor, 1)
					local function fire()
						if not item.Parent then
							return
						end
						local duration = item:GetAttribute("EmitDuration")
						if type(duration) == "number" and duration > 0 then
							item.Enabled = true
							task.delay(duration, function()
								item.Enabled = false
							end)
						end
						item:Emit(amount)
					end
					local delay = item:GetAttribute("EmitDelay")
					if type(delay) == "number" and delay > 0 then
						task.delay(delay, fire)
					else
						fire()
					end
				end
			end
		end
	end

	local overlays = {}

	local function findHolder(names)
		local deadline = os.clock() + 10
		repeat
			for _, name in names do
				local general = getGeneralFolder()
				local found = (general and general:FindFirstChild(name, true)) or folder:FindFirstChild(name, true)
				if found then
					return found
				end
			end
			task.wait(0.25)
		until os.clock() > deadline
		return nil
	end

	local function makeOverlay(kind, folderName, cloneName)
		local holder = findHolder({ folderName })
		if not holder then
			return
		end
		local template = holder:FindFirstChild("Attachment") or holder:WaitForChild("Attachment", 5) or holder
		local clone = template:Clone()
		clone.Name = cloneName
		if clone:IsA("Attachment") then
			clone.Parent = workspace.Terrain
		elseif clone:IsA("BasePart") then
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanQuery = false
			clone.CanTouch = false
			clone.Parent = workspace.Terrain
		else
			clone:Destroy()
			return
		end
		overlays[kind] = clone
	end

	task.spawn(makeOverlay, "start", "BloodHitOverlay", "EnergyBladeBloodHitOverlayAttachment")
	task.spawn(makeOverlay, "basePart", "BasePartHitOverlay", "EnergyBladeBasePartHitOverlayAttachment")
	task.spawn(makeOverlay, "dust", "MeleeBasePartHitEffect", "EnergyBladeDustHitAttachment")

	task.spawn(function()
		local hitEvent = EBRemote("HitOverlayEvent")
		hitEvent.OnClientEvent:Connect(function(kind, cframe, color, material, damage)
			if kind == "burst" then
				local burst = cframe
				if typeof(burst) == "Instance" and burst:IsA("Attachment") then
					local camera = workspace.CurrentCamera
					local own = burst:FindFirstAncestorOfClass("Model") == game:GetService("Players").LocalPlayer.Character
					if own or (camera and (camera.CFrame.Position - burst.WorldPosition).Magnitude <= 150) then
						emitObject(burst)
					end
				end
				return
			end
			local attachment = overlays[kind]
			if kind ~= "dust" and attachment and typeof(cframe) == "CFrame" then
				if attachment:IsA("Attachment") then
					attachment.WorldCFrame = cframe
				else
					attachment.CFrame = cframe
				end
				emitObject(attachment)
			end

			local dustEffect = kind == "dust" and overlays.dust
			if dustEffect and typeof(cframe) == "CFrame" then
				if dustEffect:IsA("Attachment") then
					dustEffect.WorldCFrame = cframe
				else
					dustEffect.CFrame = cframe
				end
				local tint = nil
				if material == "Grass" then
					tint = Color3.fromRGB(121, 85, 72)
				elseif typeof(color) == "Color3" then
					local dark = 35 / 255
					tint = Color3.new(math.max(color.R - dark, 0), math.max(color.G - dark, 0), math.max(color.B - dark, 0))
				end
				if tint then
					for _, item in { dustEffect, table.unpack(dustEffect:GetDescendants()) } do
						if item:IsA("ParticleEmitter") then
							item.Color = ColorSequence.new(tint)
						end
					end
				end
				local multiplier = typeof(damage) == "number" and math.clamp(damage / 15, 1, 2) or 1
				local dust = dustEffect:FindFirstChild("DustEmitter", true)
				local at = cframe.Position
				if dust and dust:IsA("ParticleEmitter") then
					emitObject(dust, multiplier, at)
				else
					emitObject(dustEffect, multiplier, at)
				end
			end
		end)
	end)

	local RunService = EBRunService

	local LungeMaxDistance = 50
	local LungeSeconds = 0.5

	local function lunge(root, cframe)
		local camera = workspace.CurrentCamera
		if typeof(root) ~= "Instance" or not root:IsA("BasePart") or typeof(cframe) ~= "CFrame" then
			return
		end
		if not camera or (camera.CFrame.Position - root.Position).Magnitude > LungeMaxDistance then
			return
		end
		local template = findGeneral("LungeVFXPart")
		if not (template and template:IsA("BasePart")) then
			return
		end

		local part = template:Clone()
		part.Anchored = false
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		local mesh = part:FindFirstChildWhichIsA("DataModelMesh")
		local startTransparency = template.Transparency

		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = part
		weld.C0 = cframe
		weld.Parent = part
		part.Parent = EBEffectsFolder()

		local began = os.clock()
		local connection
		connection = RunService.Heartbeat:Connect(function()
			local alpha = TweenService:GetValue(math.min((os.clock() - began) / LungeSeconds, 1), Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			part.Transparency = startTransparency + (1 - startTransparency) * alpha
			if mesh then
				mesh.Scale = Vector3.one:Lerp(Vector3.one * 5, alpha)
			end
			if alpha >= 1 or not root.Parent then
				connection:Disconnect()
				part:Destroy()
			end
		end)
	end

	task.spawn(function()
		local stompEvent = EBRemote("StompLungeEvent")
		stompEvent.OnClientEvent:Connect(lunge)
	end)

	local LocalPlayerForDash = game:GetService("Players").LocalPlayer
	local DashRunService = EBRunService
	local function characterLand(character)
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -60, 0), params)
		local landPosition = floor and floor.Position or (root.Position - Vector3.new(0, 3, 0))
		local visuals = findGeneral("LandVisuals")
		if not visuals then
			return
		end
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = landPosition
		attachment.Parent = workspace.Terrain
		local longest = 0
		for _, child in visuals:GetChildren() do
			local copy = child:Clone()
			copy.Parent = attachment
			for _, item in { copy, table.unpack(copy:GetDescendants()) } do
				if item:IsA("ParticleEmitter") then
					longest = math.max(longest, item.Lifetime.Max)
				end
			end
			emitAll(copy)
		end
		Debris:AddItem(attachment, longest + 0.5)
	end

	local flickers = setmetatable({}, { __mode = "k" })

	local function bodyFlicker(character, direction)
		local flickerHumanoid = character:FindFirstChildOfClass("Humanoid")
		if flickerHumanoid and flickerHumanoid.FloorMaterial ~= Enum.Material.Air then
			characterLand(character)
		end
		local root = findGeneral("BodyFlicker")
		local set = root and (root:FindFirstChild(direction) or root)
		local assets = set and set:FindFirstChild("CharacterPartAssets")
		if not assets then
			return
		end
		local cache = flickers[character]
		if not cache then
			cache = {}
			flickers[character] = cache
		end
		local perDirection = cache[direction]
		if not perDirection then
			perDirection = {}
			cache[direction] = perDirection
			for _, part in character:GetChildren() do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					local source = assets:FindFirstChild(part.Name)
					if source then
						perDirection[part] = {}
						for _, template in source:GetChildren() do
							if template:IsA("ParticleEmitter") then
								local copy = template:Clone()
								copy.Enabled = false
								copy.Color = ColorSequence.new(part.Color)
								copy.Parent = part
								table.insert(perDirection[part], copy)
							end
						end
					end
				end
			end
		end
		for _, emitters in perDirection do
			for _, emitter in emitters do
				if emitter.Parent then
					emitAll(emitter)
				end
			end
		end
	end

	local dashLines = setmetatable({}, { __mode = "k" })

	local function dashLinesStart(character)
		local state = dashLines[character]
		if state then
			state.count += 1
			if state.count > 0 then
				state.enabled = true
			end
			return
		end
		local template = findGeneral("DashLinesContainer")
		local root = character:FindFirstChild("HumanoidRootPart")
		local torso = character:FindFirstChild("Torso")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not (template and root and torso and humanoid) then
			return
		end
		state = { count = 1, enabled = true }
		dashLines[character] = state
		local container = template:Clone()
		container.Anchored = true
		container.CanCollide = false
		container.CanQuery = false
		container.CanTouch = false
		container.Parent = EBEffectsFolder()
		state.container = container

		local function place()
			local position = root.Position + Vector3.new(0, -0.5, 0)
			local velocity = root.AssemblyLinearVelocity
			local direction = if velocity.Magnitude >= 1 then velocity.Unit else humanoid.MoveDirection
			if direction.Magnitude < 0.001 then
				return
			end
			local pointing
			if direction.Y > Vector2.new(direction.X, direction.Z).Magnitude then
				pointing = Vector3.new(0, direction.Y, 0)
			else
				pointing = Vector3.new(direction.X, 0, direction.Z)
			end
			if pointing.Magnitude > 0.001 then
				container.CFrame = CFrame.lookAt(position, position + pointing)
			end
		end
		place()

		local connections = {}
		local longest = 0
		for _, item in container:GetDescendants() do
			if item:GetAttribute("DynamicColor") then
				item.Color = ColorSequence.new(torso.Color)
			end
			if item:IsA("ParticleEmitter") then
				item.Enabled = false
				longest = math.max(longest, item.Lifetime.Max)
				local last = 0
				table.insert(connections, DashRunService.Heartbeat:Connect(function()
					if state.enabled then
						local rate = item.Rate * (root.AssemblyLinearVelocity.Magnitude / 20)
						if rate > 0 and os.clock() - last >= 1 / rate / math.max(item.TimeScale, 0.01) then
							last = os.clock()
							item:Emit(1)
						end
					end
				end))
			end
		end
		table.insert(connections, DashRunService.Heartbeat:Connect(function()
			if not character:IsDescendantOf(workspace) then
				for _, connection in connections do
					connection:Disconnect()
				end
				dashLines[character] = nil
				Debris:AddItem(container, longest + 0.5)
				return
			end
			if state.enabled then
				place()
			end
		end))
	end

	local function dashLinesStop(character)
		local state = dashLines[character]
		if state then
			state.count -= 1
			if state.count <= 0 then
				state.enabled = false
			end
		end
	end

	task.spawn(function()
		local dashEvent = EBRemote("DashEffectEvent")
		dashEvent.OnClientEvent:Connect(function(character, seconds)
			if typeof(character) ~= "Instance" or character ~= EBChar() then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				return
			end
			bodyFlicker(character, "horizontal")
			dashLinesStart(character)
			task.delay(typeof(seconds) == "number" and seconds or 0.35, function()
				dashLinesStop(character)
			end)
		end)
	end)

	task.spawn(function()
		local slideLinesEvent = Instance.new("BindableEvent")
		slideLinesEvent.Name = "SlideLinesEvent"
		slideLinesEvent.Parent = nil
		EBSlideLines = slideLinesEvent
		slideLinesEvent.Event:Connect(function(character, on)
			if typeof(character) ~= "Instance" or character ~= EBChar() then
				return
			end
			if on then
				dashLinesStart(character)
			else
				dashLinesStop(character)
			end
		end)
	end)

	local UserInputServiceForDust = game:GetService("UserInputService")

	local function setupRunDust(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not (humanoid and root) then
			return
		end
		local runVisuals = findGeneral("RunVisuals", 10)
		local template = runVisuals and (runVisuals:WaitForChild("SmokeParticles", 10) or runVisuals:FindFirstChild("SmokeParticles", true))
		if not template then
			local found = {}
			for _, child in (runVisuals and runVisuals:GetChildren() or {}) do
				table.insert(found, child.Name .. " (" .. child.ClassName .. ")")
			end
			return
		end

		local part = Instance.new("Part")
		part.Name = "RunVisualsPart"
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.Size = Vector3.new(2, 0.5, 1)
		part.Parent = root

		local copy = template:Clone()
		local emitters = {}
		for _, item in { copy, table.unpack(copy:GetDescendants()) } do
			if item:IsA("ParticleEmitter") then
				item.Enabled = false
				table.insert(emitters, item)
			end
		end
		if #emitters == 0 then
			copy:Destroy()
			part:Destroy()
			return
		end
		copy.Parent = part

		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = part
		local function placePart()
			weld.C0 = CFrame.new(0, part.Size.Y / 2 - 3 - humanoid.HipHeight, 0)
		end
		placePart()
		weld.Parent = part
		local hipConnection = humanoid:GetPropertyChangedSignal("HipHeight"):Connect(placePart)

		local connection
		connection = DashRunService.Heartbeat:Connect(function()
			if not part.Parent or not character:IsDescendantOf(workspace) then
				connection:Disconnect()
				hipConnection:Disconnect()
				return
			end
			local blocked = humanoid.Health <= 0 or character:GetAttribute("CWRagdolled") == true or character:GetAttribute("CWBodyFrozen") ~= nil
			local wanted = false
			if not blocked and humanoid.FloorMaterial ~= Enum.Material.Air then
				if character:GetAttribute("CWOwnSliding") == true or character:GetAttribute("CWOwnDashing") == true then
					wanted = true
				else
					wanted = character:GetAttribute("CWEBSprinting") == true
				end
			end
			for _, emitter in emitters do
				if emitter.Enabled ~= wanted then
					emitter.Enabled = wanted
				end
			end
		end)
	end

	task.spawn(function()
		if EBChar() then
			task.spawn(setupRunDust, EBChar())
		end
	end)

	task.spawn(function()
		local landEvent = EBRemote("LandEffectEvent")
		landEvent.OnClientEvent:Connect(function(character)
			local camera = workspace.CurrentCamera
			local root = typeof(character) == "Instance" and character:FindFirstChild("HumanoidRootPart")
			if root and camera and (camera.CFrame.Position - root.Position).Magnitude <= 75 then
				characterLand(character)
			end
		end)
	end)

	task.spawn(function()
		local dodgeEvent = EBRemote("IFrameLandedEvent")
		local template = findGeneral("IFrameLandedVfx", 30)
		if not template or not template:IsA("BasePart") then
			return
		end
		local part = template:Clone()
		part.Name = "IFrameLandedVfx"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Parent = EBEffectsFolder()
		dodgeEvent.OnClientEvent:Connect(function(character)
			local torso = typeof(character) == "Instance" and character:FindFirstChild("Torso")
			if torso then
				part.CFrame = CFrame.new(torso.Position)
				emitObject(part)
			end
		end)
	end)
	return true
end)()

local EBParryFx = (function()
	local CollectionService = game:GetService("CollectionService")
	local Debris = game:GetService("Debris")
	local Lighting = game:GetService("Lighting")
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = EBRunService
	local TweenService = game:GetService("TweenService")

	local localPlayer = Players.LocalPlayer

	local ShieldOffset = CFrame.new(0, 0, 2.5)
	local ShieldOnTransparency = 0
	local ShieldOffTransparency = 1
	local SparkCount = 50
	local MinOffsetX, MinOffsetZ = 1.25, 1.25
	local OffsetYMin, OffsetYMax = -0.5, 0.75
	local FovSpeed = 24
	local FovDamper = 0.75
	local FovKick = 10
	local FovKickScale = 24
	local BlurSize = 15
	local FlashTransparency = 0.5
	local FadeSeconds = 3
	local ShockwaveDistance = 100
	local ShockwaveGroundDrop = 2.5
	local SoundLife = 10

	local general = EBGeneral
	local effects = EBFolder
	local parryEvent = EBRemote("ParryEvent")
	local parry = general:FindFirstChild("Parry") or Instance.new("Folder")

	local function find(root, ...)
		local item = root
		for _, name in { ... } do
			item = item and item:FindFirstChild(name)
		end
		return item
	end

	local function sound(name)
		local item = find(parry, "Sounds", name)
		return if item and item:IsA("Sound") then item else nil
	end

	local function particle(name)
		local item = find(parry, "VFX", name)
		return if item and item:IsA("ParticleEmitter") then item else nil
	end

	local function playSound(template, parent)
		if template and parent then
			local copy = template:Clone()
			copy.Parent = parent
			copy:Play()
			Debris:AddItem(copy, SoundLife)
		end
	end

	local function emit(emitter, count)
		local delay = emitter:GetAttribute("EmitDelay")
		if type(delay) == "number" and delay > 0 then
			task.delay(delay, function()
				if emitter.Parent then
					emitter:Emit(count)
				end
			end)
		else
			emitter:Emit(count)
		end
	end

	local function emitAll(root)
		for _, item in root:GetDescendants() do
			if item:IsA("ParticleEmitter") then
				emit(item, item:GetAttribute("EmitCount") or item.Rate)
			end
		end
	end

	local function nearCamera(position, distance)
		local camera = workspace.CurrentCamera
		return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= distance
	end

	local shields = {}

	local function configureShield(shield)
		for _, item in shield:GetDescendants() do
			if item:IsA("BasePart") then
				item.CanCollide = false
				item.Anchored = false
				item.Massless = true
				item.CanQuery = false
				item.CastShadow = false
				item.RootPriority = -127
			end
		end
	end

	local function setShield(character, on)
		local entry = shields[character]
		if not entry then
			return
		end
		entry.weld.Enabled = on
		entry.primary.Anchored = not on
		local own = character == EBChar()
		for _, item in entry.shield:GetDescendants() do
			if item:IsA("BasePart") then
				item.Transparency = if on then ShieldOnTransparency else ShieldOffTransparency
			elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") then
				item.Enabled = on
				if on and own and item:IsA("ParticleEmitter") then
					emit(item, item:GetAttribute("EmitCount") or item.Rate)
				end
			end
		end
		if on then
			playSound(sound("Parry"), entry.primary)
		end
	end

	local function makeShield(character)
		if shields[character] then
			return
		end
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local default = parry:FindFirstChild("Default")
		local template = default and (if default:IsA("Model") then default else default:FindFirstChildWhichIsA("Model", true))
		if not root or not template or shields[character] then
			return
		end
		local shield = template:Clone()
		if not shield.PrimaryPart then
			shield.PrimaryPart = shield:FindFirstChildWhichIsA("BasePart", true)
		end
		if not shield.PrimaryPart then
			shield:Destroy()
			return
		end
		configureShield(shield)
		shield.Parent = character

		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = shield.PrimaryPart
		weld.C1 = ShieldOffset
		weld.Parent = root

		shields[character] = { shield = shield, weld = weld, primary = shield.PrimaryPart }
		setShield(character, character:GetAttribute("CWParrying") == true)
		character:GetAttributeChangedSignal("CWParrying"):Connect(function()
			setShield(character, character:GetAttribute("CWParrying") == true)
		end)
		character.AncestryChanged:Connect(function()
			if not character:IsDescendantOf(game) then
				shields[character] = nil
				weld:Destroy()
			end
		end)
	end

	local function trackCharacter(character)
		if character:IsA("Model") then
			task.spawn(function()
				pcall(makeShield, character)
			end)
		end
	end

	local function trackPlayer(player)
		if player.Character then
			trackCharacter(player.Character)
		end
		player.CharacterAdded:Connect(trackCharacter)
	end

	trackCharacter(EBChar())

	local function setUpIndicator(character)
		local template = parry:FindFirstChild("Parrying3DIndicator")
		local torso = character:WaitForChild("Torso", 10)
		if not template or not torso then
			return
		end
		local indicator = template:Clone()
		indicator.Enabled = false
		indicator.Parent = torso
		character:GetAttributeChangedSignal("CWParrying"):Connect(function()
			indicator.Enabled = character:GetAttribute("CWParrying") == true
		end)
	end

	task.spawn(pcall, setUpIndicator, EBChar())

	local fovOffset, fovVelocity = 0, 0
	local fovApplied = 0
	local fovLast = nil

	local function fovKick()
		fovVelocity += FovKick * FovKickScale
	end

	RunService:BindToRenderStep("CWEBParryFOV", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		if not camera or (fovOffset == 0 and fovVelocity == 0 and fovApplied == 0) then
			fovLast = nil
			return
		end
		local steps = math.max(1, math.ceil(dt / 0.01))
		local h = dt / steps
		for _ = 1, steps do
			fovVelocity += (-FovSpeed * FovSpeed * fovOffset - 2 * FovDamper * FovSpeed * fovVelocity) * h
			fovOffset += fovVelocity * h
		end
		if math.abs(fovOffset) < 0.001 and math.abs(fovVelocity) < 0.01 then
			fovOffset, fovVelocity = 0, 0
		end
		local base = if fovLast ~= nil and camera.FieldOfView == fovLast then fovLast - fovApplied else camera.FieldOfView
		camera.FieldOfView = base + fovOffset
		fovApplied = fovOffset
		fovLast = camera.FieldOfView
	end)

	local flashGui = nil
	local flashFrame = nil

	local function screenHit()
		local old = Lighting:FindFirstChild("ParryBlur")
		if old then
			old:Destroy()
		end
		local blur = Instance.new("BlurEffect")
		blur.Name = "ParryBlur"
		blur.Size = BlurSize
		blur.Parent = Lighting
		local fade = TweenInfo.new(FadeSeconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local tween = TweenService:Create(blur, fade, { Size = 0 })
		tween.Completed:Once(function()
			blur:Destroy()
		end)
		tween:Play()

		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			return
		end
		if not flashGui or not flashGui.Parent then
			flashGui = Instance.new("ScreenGui")
			flashGui.Name = "CWEBParryFlash"
			flashGui.ResetOnSpawn = false
			flashGui.IgnoreGuiInset = true
			flashGui.DisplayOrder = 1000
			flashGui.Parent = playerGui
			flashFrame = Instance.new("Frame")
			flashFrame.Size = UDim2.fromScale(1, 1)
			flashFrame.BackgroundColor3 = Color3.new(1, 1, 1)
			flashFrame.BorderSizePixel = 0
			flashFrame.BackgroundTransparency = 1
			flashFrame.Active = false
			flashFrame.Parent = flashGui
		end
		flashFrame.BackgroundTransparency = FlashTransparency
		TweenService:Create(flashFrame, fade, { BackgroundTransparency = 1 }):Play()
	end

	local function hitEffect(parrier, position, facePosition)
		local root = parrier:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local offset = position - root.Position
		local out = Vector3.new(
			math.max(math.abs(offset.X), MinOffsetX) * math.sign(offset.X),
			math.clamp(offset.Y, OffsetYMin, OffsetYMax),
			math.max(math.abs(offset.Z), MinOffsetZ) * math.sign(offset.Z)
		)
		local point = root.Position + out

		local attachment = Instance.new("Attachment")
		attachment.Parent = workspace.Terrain
		attachment.WorldCFrame = if (facePosition - point).Magnitude > 0.01 then CFrame.lookAt(point, facePosition) else CFrame.new(point)

		playSound(sound("Parried"), attachment)
		local life = 1
		for name, count in { ParrySparks = SparkCount, ParryRingParticles = 1, ParryLargeSparkParticles = 1 } do
			local template = particle(name)
			if template then
				local copy = template:Clone()
				copy.Parent = attachment
				emit(copy, count)
				life = math.max(life, copy.Lifetime.Max + 1)
			end
		end
		Debris:AddItem(attachment, life)
	end

	local function shockwave(cframe)
		local template = find(parry, "VFX", "ShockwaveExplosion")
		if not template or not nearCamera(cframe.Position, ShockwaveDistance) then
			return
		end
		local clone = template:Clone()
		if clone:IsA("BasePart") then
			clone.CFrame = cframe
		elseif clone:IsA("Model") then
			clone:PivotTo(cframe)
		end
		for _, item in clone:GetDescendants() do
			if item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanQuery = false
			elseif item:IsA("Attachment") and item.Name == "Ground" then
				item.WorldCFrame = cframe * CFrame.new(0, -ShockwaveGroundDrop, 0)
			end
		end
		if clone:IsA("BasePart") then
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanQuery = false
		end
		clone.Parent = workspace:FindFirstChild("EffectsJunk") or workspace
		emitAll(clone)
		local anchor = if clone:IsA("BasePart") then clone else clone:FindFirstChildWhichIsA("BasePart", true)
		playSound(sound("ShockwaveExplosionSound"), anchor)
		Debris:AddItem(clone, 6)
	end

	parryEvent.OnClientEvent:Connect(function(kind, first, second, third)
		if kind == "Hit" then
			if typeof(first) == "Instance" and typeof(second) == "Instance" and typeof(third) == "Vector3" then
				local mine = EBChar()
				if first == mine then
					fovKick()
				elseif second == mine then
					screenHit()
				end
				local attackerRoot = second:FindFirstChild("HumanoidRootPart")
				pcall(hitEffect, first, third, if attackerRoot then attackerRoot.Position else third)
			end
		elseif kind == "Block" then
			if typeof(first) == "Instance" and typeof(second) == "Vector3" then
				if first == EBChar() then
					fovKick()
				end
				pcall(hitEffect, first, second, second)
			end
		elseif kind == "Shockwave" and typeof(first) == "CFrame" then
			pcall(shockwave, first)
		end
	end)

	return true
end)()

local EBGoreFx = (function()
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = EBRunService
	local TweenService = game:GetService("TweenService")
	local Debris = game:GetService("Debris")
	local Lighting = game:GetService("Lighting")

	local localPlayer = Players.LocalPlayer
	local rng = Random.new()

	local MaxBloodTrails = EBFlags.lighter and 12 or 25
	local MaxBloodPools = EBFlags.lighter and 80 or 250
	local RenderDistance = 50
	local LingerSeconds = 3
	local PoolSeconds = 10
	local WoundBleedSeconds = 4
	local WoundBleedDelay = { 0.1, 0.15 }
	local LingerBleedStart = 5
	local LimbSeconds = 12.5
	local FragmentSeconds = 10
	local FloorLimbKick = { 14, 24 }
	local DebugWounds = false

	local home = EBGeneral
	local general = if home.Name == "COMBATGENERALVFXLOL"
		then home
		else ReplicatedStorage:WaitForChild("COMBATGENERALVFXLOL", math.huge)


	local function find(name, waitSeconds)
		local deadline = os.clock() + (waitSeconds or 0)
		repeat
			local blade = EBFolder
			local found = general:FindFirstChild(name, true) or (blade and blade:FindFirstChild(name, true))
			if found then
				return found
			end
			if (waitSeconds or 0) > 0 then
				task.wait(0.25)
			end
		until os.clock() >= deadline
		return nil
	end

	local junk = Instance.new("Folder")
	junk.Name = "EBGoreJunk"
	junk.Parent = workspace

	local function untouchable(part)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end

	local function plainRed(size)
		local part = Instance.new("Part")
		part.Size = size
		part.Color = Color3.fromRGB(110, 8, 8)
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		return part
	end

	local T = {}

	local function asPart(item)
		if not item then
			return nil
		end
		if item:IsA("BasePart") then
			return item
		end
		if item:IsA("Model") then
			return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
		end
		return nil
	end

	local bloodFolder = find("Blood", 0)
	T.trail = asPart(find("BloodTrail"))
	T.pool = asPart(find("BloodPool"))
	T.cloud = find("BloodLiquidHitCloud")
	T.hit = asPart(find("BloodHit"))
	T.slashLine = find("SlashLineAttachmentPart")
	T.linger = find("BladeLingerVisuals")
	T.bits = find("WoundBits")
	T.bones = find("BoneFragments")
	T.limbDestroy = find("LegOrArmDestroyVfx")
	T.headDestroy = find("HeadDestroyVfx")
	T.floorSplatter = find("BloodFloorSplatterVfx")
	T.sparks = find("ArmorHitSparks")
	T.metalSounds = find("MetalHitSounds")
	T.woundSpray = find("WoundSpray")
	T.dismemberHit = find("DismembermentHit")
	T.drips = {}
	for _, name in { "BloodDrip", "BloodDrip2" } do
		local sound = find(name)
		if sound and sound:IsA("Sound") then
			table.insert(T.drips, sound)
		end
	end
	local woundsR6 = find("Wounds")
	woundsR6 = woundsR6 and woundsR6:FindFirstChild("R6")

	if T.trail then
		if T.trail:IsA("BasePart") then
			T.trail.CanCollide = false
			local trailObject = T.trail:FindFirstChildWhichIsA("Trail", true)
			if trailObject then
				trailObject.Enabled = false
			end
		else
			T.trail = nil
		end
	end
	if T.pool then
		if T.pool:IsA("BasePart") then
			T.pool.CanCollide = false
			T.pool.CanQuery = false
			T.pool.CanTouch = false
			T.pool.Anchored = true
		else
			T.pool = nil
		end
	end
	if T.hit then
		if T.hit:IsA("BasePart") then
			untouchable(T.hit)
		else
			T.hit = nil
		end
	end

	local function makeTrail()
		if T.trail then
			return T.trail:Clone()
		end
		local part = plainRed(Vector3.new(0.2, 0.2, 0.2))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.1, 0), Vector3.new(0, -0.1, 0)
		a0.Parent, a1.Parent = part, part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.25
		trail.Color = ColorSequence.new(Color3.fromRGB(120, 5, 5))
		trail.Transparency = NumberSequence.new(0, 1)
		trail.Enabled = false
		trail.Parent = part
		return part
	end

	local function makePool()
		if T.pool then
			return T.pool:Clone()
		end
		local part = plainRed(Vector3.new(0.05, 1, 1))
		part.Shape = Enum.PartType.Cylinder
		part:SetAttribute("CWRound", true)
		return part
	end

	local function shouldRender(position, maxDistance, minDistance, shouldSee)
		local camera = workspace.CurrentCamera
		if not camera then
			return false
		end
		local distance = (camera.CFrame.Position - position).Magnitude
		if distance > (maxDistance or RenderDistance) then
			return false
		end
		if minDistance and distance <= minDistance then
			return true
		end
		if shouldSee then
			local _, onScreen = camera:WorldToViewportPoint(position)
			return onScreen
		end
		return true
	end

	local function emitEmitter(item, amount)
		local function fire()
			if not item.Parent then
				return
			end
			local duration = item:GetAttribute("EmitDuration")
			if type(duration) == "number" and duration > 0 then
				item.Enabled = true
				task.delay(duration, function()
					item.Enabled = false
				end)
			end
			item:Emit(amount)
		end
		local delay = item:GetAttribute("EmitDelay")
		if type(delay) == "number" and delay > 0 then
			task.delay(delay, fire)
		else
			fire()
		end
	end

	local function emit(root, multiplier)
		multiplier = multiplier or 1
		local list = if root:IsA("ParticleEmitter") then { root } else root:GetDescendants()
		for _, item in list do
			if item:IsA("ParticleEmitter") then
				local count = item:GetAttribute("EmitCount")
				if count then
					emitEmitter(item, math.max(count * multiplier, 1))
				end
			end
		end
	end

	local function playSound(template, parent, props)
		if not template or not template:IsA("Sound") or not parent then
			return
		end
		local sound = template:Clone()
		for property, value in props or {} do
			sound[property] = value
		end
		sound.Parent = parent
		sound:Play()
		Debris:AddItem(sound, math.max(sound.TimeLength, 1) / math.max(sound.PlaybackSpeed, 0.1) + 1)
	end

	local function playDrip(parent)
		if #T.drips == 0 then
			return
		end
		playSound(T.drips[rng:NextInteger(1, #T.drips)], parent, {
			PlaybackSpeed = rng:NextNumber(0.8, 1.2),
			Volume = rng:NextNumber(0.1, 0.3),
		})
	end

	local function soundAt(position, template)
		if not template or not template:IsA("Sound") then
			return
		end
		local holder = Instance.new("Part")
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.Transparency = 1
		untouchable(holder)
		holder.Position = position
		holder.Parent = junk
		Debris:AddItem(holder, 6)
		playSound(template, holder)
	end

	local function emitAttachmentAt(attachment, cframe, multiplier)
		attachment.WorldCFrame = cframe
		emit(attachment, multiplier)
	end

	local drops = {}
	local trailCount, poolCount = 0, 0

	local function track(part, onHit)
		drops[part] = { prev = part.Position, born = os.clock(), onHit = onHit }
	end

	local function castDrop(from, to)
		local ignore = { junk }
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = false
		for _ = 1, 5 do
			params.FilterDescendantsInstances = ignore
			local result = workspace:Raycast(from, to - from, params)
			if not result then
				return nil
			end
			local model = result.Instance:FindFirstAncestorOfClass("Model")
			local isCharacter = model and model:FindFirstChildOfClass("Humanoid") ~= nil
			if result.Instance.Anchored and not isCharacter then
				return result
			end
			table.insert(ignore, result.Instance)
		end
		return nil
	end

	local lastCheck = 0
	RunService.Heartbeat:Connect(function()
		if os.clock() - lastCheck < 0.1 then
			return
		end
		lastCheck = os.clock()
		for part, info in table.clone(drops) do
			if not part.Parent then
				drops[part] = nil
				info.onHit(nil)
			elseif os.clock() - info.born >= 4 then
				drops[part] = nil
				info.onHit(nil)
			else
				local result = castDrop(info.prev, part.Position)
				if result then
					drops[part] = nil
					info.onHit(result)
				else
					info.prev = part.Position
				end
			end
		end
	end)

	local function floorSplatter(result)
		if not T.floorSplatter or result.Material == Enum.Material.Water then
			return
		end
		local attachment = T.floorSplatterClone
		if not attachment then
			attachment = (T.floorSplatter:IsA("Attachment") and T.floorSplatter or T.floorSplatter:FindFirstChildWhichIsA("Attachment", true))
			attachment = attachment and attachment:Clone()
			if not attachment then
				return
			end
			attachment.Parent = workspace.Terrain
			T.floorSplatterClone = attachment
		end
		emitAttachmentAt(attachment, CFrame.lookAlong(result.Position, result.Normal) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.01, 0))
	end

	local function inWater(position)
		local terrain = workspace.Terrain
		local ok, materials, occupancies = pcall(function()
			return terrain:ReadVoxels(Region3.new(position - Vector3.one * 0.5, position + Vector3.one * 0.5):ExpandToGrid(4), 4)
		end)
		if not ok or not materials then
			return false
		end
		local size = materials.Size
		for x = 1, size.X do
			for y = 1, size.Y do
				for z = 1, size.Z do
					if materials[x][y][z] == Enum.Material.Water and occupancies[x][y][z] > 0 then
						return true
					end
				end
			end
		end
		return false
	end

	local function bleedFromPosition(position, options)
		options = options or {}
		if trailCount >= MaxBloodTrails or poolCount >= MaxBloodPools then
			return
		end
		if options.checkRender ~= false and not shouldRender(position, RenderDistance) then
			return
		end

		local size = if options.damage
			then math.clamp(options.damage, 5, 35) * rng:NextNumber(0.025, 0.05)
			else rng:NextNumber(options.minSize or 1.25, options.maxSize or 2.25)
		local velocity = options.velocity or Vector3.new(rng:NextNumber(-20, 20), rng:NextNumber(0, 24), rng:NextNumber(-20, 20))
		if options.velocityMultiplier then
			velocity *= options.velocityMultiplier
		end

		local part = makeTrail()
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Anchored = false
		part.Position = position
		part.AssemblyLinearVelocity = velocity
		local trailObject = part:FindFirstChildWhichIsA("Trail", true)
		if trailObject then
			trailObject.Enabled = true
		end
		part.Parent = junk
		trailCount += 1

		local function landed(result)
			trailCount -= 1
			part.Anchored = true
			local lifetime = trailObject and trailObject.Lifetime or 0.3
			task.delay(lifetime, function()
				if trailObject then
					trailObject.Enabled = false
				end
				RunService.Heartbeat:Wait()
				RunService.Heartbeat:Wait()
				part:Destroy()
			end)
			if not result then
				return
			end

			if result.Material == Enum.Material.Water then
				if T.cloud then
					local cloud = (T.cloud:IsA("Attachment") and T.cloud or T.cloud:FindFirstChildWhichIsA("Attachment", true) or T.cloud):Clone()
					if cloud:IsA("Attachment") then
						cloud.Parent = workspace.Terrain
						cloud.WorldPosition = result.Position
					elseif cloud:IsA("BasePart") then
						untouchable(cloud)
						cloud.Position = result.Position
						cloud.Parent = workspace.Terrain
					end
					emit(cloud)
					Debris:AddItem(cloud, 2.5)
					poolCount += 1
					task.delay(2.5, function()
						poolCount -= 1
					end)
					playDrip(cloud)
				end
			else
				poolCount += 1
				local pool = makePool()
				local thin = math.clamp(size / 4, 0.05, 0.25)
				local round = pool:GetAttribute("CWRound") == true
				pool.Size = if round then Vector3.new(thin, size * 0.4, size * 0.4) else Vector3.new(size * 0.4, thin, size * 0.4)
				pool.CFrame = CFrame.new(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0) * (round and CFrame.Angles(0, 0, math.pi / 2) or CFrame.identity)
				pool.Parent = junk
				Debris:AddItem(pool, PoolSeconds)
				task.delay(PoolSeconds, function()
					poolCount -= 1
				end)
				TweenService:Create(pool, TweenInfo.new(rng:NextNumber(1.2, 1.8), Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
					Size = if round then Vector3.new(0.05, size, size) else Vector3.new(size, 0.05, size),
				}):Play()
				playDrip(pool)
			end

			if options.hitCallback then
				options.hitCallback(result)
			end
		end

		if inWater(position) then
			landed({ Position = position, Normal = part.CFrame.UpVector, Material = Enum.Material.Water })
		else
			track(part, landed)
		end
	end

	local hitClones = {}
	local slashClones = {}
	local sparksClone = nil

	local function isMetal(hitPart)
		for _, child in hitPart:GetChildren() do
			if child:GetAttribute("BundleId") then
				local config = child:FindFirstChild("BundlePieceConfig")
				if config and config:IsA("ModuleScript") then
					local ok, data = pcall(require, config)
					if ok and type(data) == "table" and data.isMetal then
						return true
					end
				end
			end
		end
		return false
	end

	local function rollChance(chance)
		return rng:NextNumber(0, 1) <= chance
	end

	local function hitEffect(position, swingDir, damage, hitPart, victim, attacker, noTrickle)
		if not (victim == EBChar() or attacker == localPlayer or shouldRender(position, RenderDistance)) then
			return
		end
		local multiplier = if type(damage) == "number" then math.clamp(damage / 28, 0.75, 1.5) else 1
		local speedMultiplier = if multiplier > 1 then 1 + multiplier * 0.5 else 0.5 + multiplier * 0.5

		if T.hit then
			local burst = hitClones[multiplier]
			if not burst then
				burst = T.hit:Clone()
				hitClones[multiplier] = burst
				burst.Size *= multiplier
				if multiplier ~= 1 then
					for _, item in burst:GetDescendants() do
						if item:IsA("ParticleEmitter") then
							local keys = {}
							for _, key in item.Size.Keypoints do
								table.insert(keys, NumberSequenceKeypoint.new(key.Time, key.Value * math.max(multiplier, 1), key.Envelope * math.max(multiplier, 1)))
							end
							item.Size = NumberSequence.new(keys)
							item.Speed = NumberRange.new(item.Speed.Min * speedMultiplier, item.Speed.Max * speedMultiplier)
							item.Drag *= speedMultiplier
							if multiplier < 1 then
								item:SetAttribute("EmitCount", (item:GetAttribute("EmitCount") or math.max(1, math.ceil(item.Rate * 0.2))) * multiplier)
							end
						end
					end
				end
			end
			burst.Position = position
			burst.Parent = junk
			emit(burst)
		end

		if hitPart and typeof(hitPart) == "Instance" and T.sparks and isMetal(hitPart) then
			if not sparksClone then
				sparksClone = (T.sparks:IsA("Attachment") and T.sparks or T.sparks:FindFirstChildWhichIsA("Attachment", true) or T.sparks):Clone()
				sparksClone.Parent = workspace.Terrain
			end
			if sparksClone:IsA("Attachment") then
				sparksClone.WorldPosition = position
				emit(sparksClone, multiplier)
			end
			if T.metalSounds then
				local sounds = T.metalSounds:GetChildren()
				if #sounds > 0 then
					soundAt(position, sounds[rng:NextInteger(1, #sounds)])
				end
			end
		end

		if T.slashLine and typeof(swingDir) == "Vector3" and swingDir.Magnitude > 0.001 then
			local line = slashClones[multiplier]
			if not line then
				local source = T.slashLine:IsA("Attachment") and T.slashLine or T.slashLine:FindFirstChildWhichIsA("Attachment", true)
				if source then
					line = source:Clone()
					slashClones[multiplier] = line
					for _, item in line:GetChildren() do
						if item:IsA("ParticleEmitter") then
							local keys = {}
							for _, key in item.Size.Keypoints do
								table.insert(keys, NumberSequenceKeypoint.new(key.Time, key.Value * multiplier, key.Envelope))
							end
							item.Size = NumberSequence.new(keys)
							item.Lifetime = NumberRange.new(item.Lifetime.Min * multiplier, item.Lifetime.Max * multiplier)
						end
					end
				end
			end
			if line then
				line.Parent = workspace.Terrain
				line.WorldCFrame = CFrame.lookAt(position, position + swingDir)
				for _, item in line:GetChildren() do
					if item:IsA("ParticleEmitter") then
						emitEmitter(item, item:GetAttribute("EmitCount") or 2)
					end
				end
			end
		end

		if not noTrickle and type(damage) == "number" and typeof(hitPart) == "Instance" and hitPart:IsA("BasePart") then
			local offset = hitPart.CFrame:PointToObjectSpace(position)
			local lastPosition = position
			local function dropFromHit(dropDamage)
				if hitPart.Parent then
					lastPosition = hitPart.CFrame:PointToWorldSpace(offset)
				end
				bleedFromPosition(lastPosition, { damage = dropDamage, checkRender = false })
			end
			task.spawn(function()
				for _ = 1, 10 do
					if rollChance(damage / 100 * 4) then
						dropFromHit(damage)
					end
					task.wait(rng:NextNumber(0.05, 0.1))
				end
				for _ = 1, 5 do
					task.wait(rng:NextNumber(0.825, 1.625))
					if rollChance(damage / 100 * 3.25) then
						dropFromHit(damage * 0.75)
					end
				end
			end)
		end
	end

	local lingering = {}

	local function linger(part)
		if not T.linger or typeof(part) ~= "Instance" or not part:IsA("BasePart") then
			return
		end
		local character = EBChar()
		if not character or not part:IsDescendantOf(character) then
			return
		end
		local state = lingering[part]
		if state then
			state.remaining = LingerSeconds
			return
		end
		state = { remaining = LingerSeconds, emitters = {} }
		lingering[part] = state
		local scale = math.max(part.Size.Magnitude / 4, 0.5)
		for _, child in T.linger:GetChildren() do
			if child:IsA("ParticleEmitter") then
				local clone = child:Clone()
				clone.Speed = NumberRange.new(clone.Speed.Min * scale, clone.Speed.Max * scale)
				clone.Acceleration *= scale
				clone.Rate *= scale
				clone.Drag *= scale
				clone.VelocityInheritance *= scale
				clone.Parent = part
				table.insert(state.emitters, clone)
			end
		end
		local connection
		connection = RunService.Heartbeat:Connect(function(dt)
			state.remaining -= dt
			if state.remaining <= 0 or not part.Parent then
				connection:Disconnect()
				lingering[part] = nil
				for _, emitter in state.emitters do
					emitter.Enabled = false
					Debris:AddItem(emitter, emitter.Lifetime.Max)
				end
			end
		end)
	end

	local TorsoWounds = {
		["Head"] = { "NeckRagdollAttachment", CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi) },
		["Left Arm"] = { "LeftShoulderRagdollAttachment", CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, 0, -math.pi / 2) },
		["Right Arm"] = { "RightShoulderRagdollAttachment", CFrame.new(1, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2) },
		["Left Leg"] = { "LeftHipRagdollAttachment", CFrame.new(-0.5, -1, 0) },
		["Right Leg"] = { "RightHipRagdollAttachment", CFrame.new(0.5, -1, 0) },
	}

	local RagdollFrames = {
		["Head"] = { CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0) },
		["Right Arm"] = {
			CFrame.fromMatrix(Vector3.new(1, 0.5, 0), Vector3.new(1, 0, 0), Vector3.new(0, 1, 0)),
			CFrame.fromMatrix(Vector3.new(-0.5, 0.5, 0), Vector3.new(0, -1, 0), Vector3.new(1, 0, 0)),
		},
		["Left Arm"] = {
			CFrame.fromMatrix(Vector3.new(-1, 0.5, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0)),
			CFrame.fromMatrix(Vector3.new(0.5, 0.5, 0), Vector3.new(0, -1, 0), Vector3.new(-1, 0, 0)),
		},
		["Right Leg"] = { CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0) },
		["Left Leg"] = { CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0) },
	}

	local function jointFrames(torso, limb, attachmentName)
		local spec = RagdollFrames[limb.Name]
		local torsoAttachment = torso:FindFirstChild(attachmentName)
		local torsoFrame
		if torsoAttachment and torsoAttachment:IsA("Attachment") then
			torsoFrame = torsoAttachment.CFrame
		else
			torsoFrame = CFrame.new(spec[1].Position * (torso.Size / Vector3.new(2, 2, 1))) * spec[1].Rotation
		end
		return torsoFrame, spec[2]
	end

	local function limbEnd(limb)
		if limb.Name == "Head" then
			return CFrame.new(0, -limb.Size.Y / 2, 0)
		end
		return CFrame.new(0, limb.Size.Y / 2, 0) * CFrame.Angles(0, 0, math.pi)
	end

	local function configureWound(part)
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		for _, item in part:GetDescendants() do
			if item:IsA("BasePart") then
				item.Anchored = false
				item.CanCollide = false
				item.CanQuery = false
				item.CanTouch = false
				item.Massless = true
			elseif item:IsA("ParticleEmitter") then
				item.Enabled = false
			end
		end
	end

	local function bleedFromWound(wound, options)
		options = options or {}
		local direction = -wound.CFrame.UpVector + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0, 1), rng:NextNumber(-1, 1))
		options.velocity = Vector3.new(direction.X, math.max(direction.Y, 0), direction.Z).Unit * rng:NextNumber(8, 32)
		bleedFromPosition((wound.CFrame * CFrame.new(0, 0.01, 0)).Position, options)
	end

	local function createWound(anchor, localCFrame, attachmentName, isLimbPiece, burst, isLocalVictim, jointCFrame)
		local root = nil
		if woundsR6 then
			local source = if isLimbPiece then woundsR6:FindFirstChild("LimbWounds") else woundsR6
			root = source and (source:FindFirstChild(attachmentName .. "DismembermentWound") or source:FindFirstChild(attachmentName))
		end
		local template = asPart(root)

		local wound, piece
		if template then
			piece = if root:IsA("Model") then root:Clone() else template:Clone()
			wound = asPart(piece)
			configureWound(wound)
			if piece ~= wound then
				for _, item in piece:GetDescendants() do
					if item:IsA("BasePart") then
						item.Anchored = false
						item.CanCollide = false
						item.CanQuery = false
						item.CanTouch = false
						item.Massless = true
					elseif item:IsA("ParticleEmitter") then
						item.Enabled = false
					end
				end
			end
		else
			wound = plainRed(Vector3.new(1, 0.15, 1))
			wound.Name = attachmentName .. "DismembermentWound"
			configureWound(wound)
			piece = wound
		end
		local target = anchor.CFrame * ((template and jointCFrame) or localCFrame) * (template and CFrame.identity or CFrame.new(0, -0.075, 0))
		local config = piece:FindFirstChild("WoundConfig", true)
		if config and config:IsA("ModuleScript") then
			local ok, data = pcall(require, config)
			if ok and type(data) == "table" and typeof(data.offset) == "CFrame" then
				target = target * data.offset
			end
		end
		local base = wound.CFrame
		local offsets = {}
		for _, item in piece:GetDescendants() do
			if item:IsA("BasePart") and item ~= wound then
				offsets[item] = base:ToObjectSpace(item.CFrame)
			end
		end
		wound.CFrame = target
		for item, offset in offsets do
			item.CFrame = target * offset
		end
		piece.Parent = junk
		if piece:IsA("Model") then
			for _, item in piece:GetDescendants() do
				if item:IsA("BasePart") and item ~= wound then
					local partWeld = Instance.new("WeldConstraint")
					partWeld.Part0 = anchor
					partWeld.Part1 = item
					partWeld.Parent = item
				end
			end
		end
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = anchor
		weld.Part1 = wound
		weld.Parent = wound
		if DebugWounds then
			for index, size in { Vector3.new(0.35, 0.35, 0.35), Vector3.new(0.1, 0.6, 0.1) } do
				local marker = Instance.new("Part")
				marker.Shape = if index == 1 then Enum.PartType.Ball else Enum.PartType.Block
				marker.Size = size
				marker.Material = Enum.Material.Neon
				marker.Color = if index == 1 then Color3.fromRGB(255, 0, 255) else Color3.fromRGB(0, 255, 255)
				marker.CanCollide = false
				marker.CanQuery = false
				marker.CanTouch = false
				marker.Massless = true
				marker.CFrame = wound.CFrame * CFrame.new(0, if index == 1 then 0 else 0.3, 0)
				local markerWeld = Instance.new("WeldConstraint")
				markerWeld.Part0 = wound
				markerWeld.Part1 = marker
				marker.Parent = wound
				markerWeld.Parent = marker
			end
		end
		anchor.Destroying:Once(function()
			task.wait(10)
			piece:Destroy()
		end)

		playSound(T.woundSpray, wound)
		if burst then
			local emitAttachment = piece:FindFirstChild("EmitAttachment", true)
			if emitAttachment then
				emit(emitAttachment)
			end
		end

		local emitters = {}
		for _, child in wound:GetChildren() do
			if child:IsA("ParticleEmitter") then
				local keep = isLocalVictim and (child:GetAttribute("EndRateMult") or 0) or 0
				table.insert(emitters, {
					particle = child,
					lastEmit = 0,
					originalRate = child.Rate,
					endRate = child.Rate * keep,
					delay = child:GetAttribute("RemovalDelay") or 0,
					duration = child:GetAttribute("RemovalDuration") or 1.5,
				})
			end
		end

		local born = os.clock()
		local nextDrop, nextAt = 0, 0
		local nextLinger, nextLingerAt = 0, 0
		local connection
		connection = RunService.Heartbeat:Connect(function()
			if not piece.Parent or not anchor:IsDescendantOf(workspace) then
				connection:Disconnect()
				return
			end
			local age = os.clock() - born

			for index = #emitters, 1, -1 do
				local item = emitters[index]
				local factor = math.clamp((age - item.delay) / math.max(item.duration, 0.01), 0, 1)
				local rate = item.endRate + (item.originalRate - item.endRate) * (1 - factor)
				if rate <= 0 then
					table.remove(emitters, index)
				elseif os.clock() - item.lastEmit >= 1 / rate / math.max(item.particle.TimeScale, 0.01) then
					item.lastEmit = os.clock()
					item.particle:Emit(1)
				end
			end

			if age < WoundBleedSeconds and os.clock() - nextDrop >= nextAt then
				nextDrop = os.clock()
				nextAt = rng:NextNumber(WoundBleedDelay[1], WoundBleedDelay[2])
				bleedFromWound(wound, { damage = rng:NextInteger(25, 35) })
			elseif age >= LingerBleedStart and age < LingerBleedStart + 10 and os.clock() - nextLinger >= nextLingerAt then
				nextLinger = os.clock()
				nextLingerAt = rng:NextNumber(1.75, 2.5)
				bleedFromWound(wound, { damage = rng:NextInteger(20, 25) })
			elseif age >= LingerBleedStart + 10 and #emitters == 0 then
				connection:Disconnect()
			end
		end)

		bleedFromWound(wound, { damage = rng:NextInteger(25, 35), hitCallback = floorSplatter })
		return wound
	end

	local function createWoundBit(position, velocity)
		if not T.bits then
			return
		end
		local templates = T.bits:GetChildren()
		if #templates == 0 then
			return
		end
		local template = asPart(templates[rng:NextInteger(1, #templates)])
		if not template then
			return
		end
		local part = template:Clone()
		local size = rng:NextNumber(0.575, 1.125)
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		part.Size = Vector3.new(size, size, size)
		part.Position = position
		part.Orientation = Vector3.new(rng:NextNumber(-360, 360), rng:NextNumber(-360, 360), rng:NextNumber(-360, 360))
		part.AssemblyLinearVelocity = velocity
		part.Parent = junk
		Debris:AddItem(part, 10)
		track(part, function(result)
			if not result or not part.Parent then
				part:Destroy()
				return
			end
			if result.Material == Enum.Material.Water then
				part.CanCollide = true
				part.Anchored = false
				part.CustomPhysicalProperties = PhysicalProperties.new(0.75, 2, 1)
			else
				part.CFrame = CFrame.new(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
				part.Anchored = true
				local wide, flat = rng:NextNumber(1.2, 1.4), rng:NextNumber(0.5, 0.7)
				TweenService:Create(part, TweenInfo.new(rng:NextNumber(0.8, 1.2), Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
					Size = Vector3.new(part.Size.X * wide, part.Size.Y * flat, part.Size.Z * wide),
				}):Play()
			end
			Debris:AddItem(part, 8)
		end)
	end

	local fragmentIndex = 1
	local function createBoneFragment(position, velocity)
		if not T.bones then
			return
		end
		local templates = T.bones:GetChildren()
		if #templates == 0 then
			return
		end
		local template = asPart(templates[fragmentIndex])
		fragmentIndex = fragmentIndex % #templates + 1
		if not template then
			return
		end
		local part = template:Clone()
		part.Anchored = false
		part.CastShadow = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Position = position
		part.Orientation = Vector3.new(rng:NextNumber(-360, 360), rng:NextNumber(-360, 360), rng:NextNumber(-360, 360))
		part.AssemblyLinearVelocity = velocity
		part.Parent = junk
		Debris:AddItem(part, FragmentSeconds)
		task.delay(0.3, function()
			if part.Parent then
				part.CanCollide = true
			end
		end)
	end

	local function randomThrow()
		return Vector3.new(rng:NextNumber(-24, 24), rng:NextNumber(12, 36), rng:NextNumber(-24, 24))
	end

	local shakeOnce

	local function victimFlash()
		if shakeOnce then
			shakeOnce(25, 25, 0, 0.25)
		end
		local correction = Instance.new("ColorCorrectionEffect")
		correction.Saturation = -2
		correction.Contrast = 1.5
		correction.Parent = Lighting
		local tween = TweenService:Create(correction, TweenInfo.new(3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Saturation = 0,
			Contrast = 0,
		})
		tween:Play()
		tween.Completed:Once(function()
			correction:Destroy()
		end)
	end

	local function makeFlyingLimb(victim, limb)
		local model = Instance.new("Model")
		model.Name = victim.Name
		local humanoid = Instance.new("Humanoid")
		humanoid.RigType = Enum.HumanoidRigType.R6
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.RequiresNeck = false
		humanoid.BreakJointsOnDeath = false
		humanoid.PlatformStand = true
		humanoid.AutoRotate = false
		humanoid.AutoJumpEnabled = false
		humanoid.AutomaticScalingEnabled = false
		humanoid.EvaluateStateMachine = false
		for _, state in { "FallingDown", "Running", "RunningNoPhysics", "Climbing", "StrafingNoPhysics", "Ragdoll", "GettingUp", "Jumping", "Landed", "Flying", "Freefall", "Seated", "PlatformStanding", "Dead", "Swimming" } do
			pcall(humanoid.SetStateEnabled, humanoid, Enum.HumanoidStateType[state], false)
		end
		pcall(humanoid.ChangeState, humanoid, Enum.HumanoidStateType.Physics)
		humanoid.Parent = model
		for _, item in victim:GetChildren() do
			if item:IsA("CharacterMesh") or item:IsA("BodyColors") or item:IsA("Clothing") or item:IsA("ShirtGraphic") then
				item:Clone().Parent = model
			end
		end

		local copy = limb:Clone()
		for _, item in copy:GetDescendants() do
			if item:IsA("JointInstance") or item:IsA("Constraint") or item:IsA("Attachment") or item:IsA("BaseScript") or item:IsA("BodyMover") or item:IsA("BasePart")
				or item:GetAttribute("CWEBShock") == true then
				item:Destroy()
			end
		end
		copy.Anchored = false
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.Massless = false
		copy.LocalTransparencyModifier = 0
		copy.CFrame = limb.CFrame
		copy.Parent = model

		if limb.Name == "Head" then
			for _, item in victim:GetChildren() do
				if item:IsA("Accessory") then
					local handle = item:FindFirstChild("Handle")
					local weld = handle and handle:FindFirstChild("AccessoryWeld")
					if weld and weld.Part1 == limb then
						local accessory = item:Clone()
						local newWeld = accessory.Handle:FindFirstChild("AccessoryWeld")
						if newWeld then
							newWeld.Part1 = copy
						end
						accessory.Parent = model
					end
				end
			end
		end

		local characters = { victim }
		for _, player in Players:GetPlayers() do
			if player.Character and player.Character ~= victim then
				table.insert(characters, player.Character)
			end
		end
		local collider = nil
		local mines = { copy }
		if limb.Name ~= "Head" then
			collider = Instance.new("Part")
			collider.Name = "LimbCollider"
			collider.Size = limb.Size
			collider.Transparency = 1
			collider.CanCollide = true
			collider.CanQuery = false
			collider.CanTouch = false
			collider.CastShadow = false
			collider.Massless = true
			collider.CustomPhysicalProperties = limb.CustomPhysicalProperties
			collider.CFrame = copy.CFrame
			local colliderWeld = Instance.new("WeldConstraint")
			colliderWeld.Part0 = copy
			colliderWeld.Part1 = collider
			colliderWeld.Parent = collider
			collider.Parent = model
			table.insert(mines, collider)
		end

		for _, character in characters do
			for _, item in character:GetDescendants() do
				if item:IsA("BasePart") and item ~= copy and item ~= collider then
					for _, mine in mines do
						local constraint = Instance.new("NoCollisionConstraint")
						constraint.Part0 = mine
						constraint.Part1 = item
						constraint.Parent = mine
					end
				end
			end
		end
		copy.CanCollide = true

		model.Parent = junk
		Debris:AddItem(model, LimbSeconds)
		return model, copy
	end

	local function hideReal(victim, limb)
		limb.LocalTransparencyModifier = 1
		if limb.Name == "Head" then
			for _, item in victim:GetChildren() do
				if item:IsA("Accessory") then
					local handle = item:FindFirstChild("Handle")
					if handle and handle:IsA("BasePart") then
						handle.LocalTransparencyModifier = 1
					end
				end
			end
		end
	end

	local function throwLimb(copy, velocity, victim)
		local throw = velocity
		if typeof(throw) ~= "Vector3" then
			throw = Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(14, 24), rng:NextNumber(-10, 10))
		end
		if FloorLimbKick[2] > 0 then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { copy.Parent, junk, victim }
			if workspace:Raycast(copy.Position + Vector3.new(0, 1.5, 0), Vector3.new(0, -4.5, 0), params) then
				copy.CFrame += Vector3.new(0, 0.6, 0)
				throw = Vector3.new(throw.X, math.max(throw.Y, rng:NextNumber(FloorLimbKick[1], FloorLimbKick[2])), throw.Z)
			end
		end
		copy.AssemblyLinearVelocity = throw
		copy.AssemblyAngularVelocity = Vector3.new(
			rng:NextNumber(8, 12) * (rng:NextInteger(0, 1) * 2 - 1),
			rng:NextNumber(8, 12) * (rng:NextInteger(0, 1) * 2 - 1),
			rng:NextNumber(8, 12) * (rng:NextInteger(0, 1) * 2 - 1)
		)
	end

	local function dismember(victim, limb, mode, velocity, fromExplosion)
		if typeof(victim) ~= "Instance" or typeof(limb) ~= "Instance" or not limb:IsA("BasePart") or not limb.Parent then
			return
		end
		local torso = victim:FindFirstChild("Torso")
		local joint = TorsoWounds[limb.Name]
		if not torso or not joint then
			return
		end

		local isLocalVictim = victim == EBChar()
		local cframe = limb.CFrame
		local near = isLocalVictim or shouldRender(cframe.Position, RenderDistance)

		local model, copy
		if mode == "detach" then
			model, copy = makeFlyingLimb(victim, limb)
		end
		hideReal(victim, limb)
		if not near then
			if copy then
				local _, limbFrame = jointFrames(torso, limb, joint[1])
				createWound(copy, limbEnd(limb), joint[1], true, false, false, limbFrame)
				throwLimb(copy, velocity, victim)
			end
			return
		end

		if isLocalVictim then
			victimFlash()
		end

		if mode == "destroy" then
			local vfx = if limb.Name == "Head" then T.headDestroy else T.limbDestroy
			if vfx then
				local source = if vfx:IsA("Model") then vfx else (asPart(vfx) or vfx)
				local clone = source:Clone()
				if clone:IsA("Model") then
					for _, item in clone:GetDescendants() do
						if item:IsA("BasePart") then
							untouchable(item)
						end
					end
					clone:PivotTo(cframe)
					clone.Parent = workspace.Terrain
				elseif clone:IsA("BasePart") then
					untouchable(clone)
					clone.CFrame = cframe
					clone.Parent = workspace.Terrain
				elseif clone:IsA("Attachment") then
					clone.Parent = workspace.Terrain
					clone.WorldCFrame = cframe
				end
				emit(clone)
				Debris:AddItem(clone, 5)
			else
				hitEffect(cframe.Position, nil, 60, nil, nil, localPlayer, true)
				for _ = 1, 6 do
					bleedFromPosition(cframe.Position, { damage = rng:NextInteger(25, 35), checkRender = false })
				end
			end
			for _ = 1, rng:NextInteger(4, 6) do
				createWoundBit(cframe.Position, randomThrow())
			end
		end
		for _ = 1, rng:NextInteger(3, 5) do
			createBoneFragment(cframe.Position, randomThrow())
		end
		local hitSounds = {}
		local hitSoundFolder = nil
		for _, root in { general, EBFolder } do
			if root and not hitSoundFolder then
				for _, item in root:GetDescendants() do
					if item.Name == "DismembermentHits" and item:FindFirstAncestor("IronSword") then
						hitSoundFolder = item
						break
					end
				end
			end
		end
		hitSoundFolder = hitSoundFolder or find("DismembermentHits")
		if hitSoundFolder then
			for _, item in hitSoundFolder:GetChildren() do
				if item:IsA("Sound") then
					table.insert(hitSounds, item)
				end
			end
		end
		local explosionSound = fromExplosion == true and find("ExplosionDismembermentHit") or nil
		if explosionSound and not explosionSound:IsA("Sound") then
			explosionSound = nil
		end
		soundAt(cframe.Position, explosionSound or (#hitSounds > 0 and hitSounds[rng:NextInteger(1, #hitSounds)]) or T.dismemberHit)

		local jointC0, jointC1 = jointFrames(torso, limb, joint[1])
		createWound(torso, joint[2], joint[1], false, mode ~= "destroy", isLocalVictim, jointC0)

		if mode == "detach" and copy then
			createWound(copy, limbEnd(limb), joint[1], true, false, false, jointC1)
			throwLimb(copy, velocity, victim)
		end
	end

	local flashGui = nil
	local function getFlashGui()
		if flashGui and flashGui.Parent then
			return flashGui
		end
		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			return nil
		end
		flashGui = Instance.new("ScreenGui")
		flashGui.Name = "EBHitFlash"
		flashGui.ResetOnSpawn = false
		flashGui.IgnoreGuiInset = true
		flashGui.DisplayOrder = 100
		flashGui.Parent = playerGui
		return flashGui
	end

	local function flash(fraction, strength)
		local gui = getFlashGui()
		if not gui then
			return
		end
		local frame = Instance.new("Frame")
		frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		frame.BorderSizePixel = 0
		frame.Size = UDim2.new(1, 0, 1, 0)
		frame.BackgroundTransparency = 1 - (1 - math.max(1 - fraction * 0.75, 0.5)) * (strength or 1)
		frame.Parent = gui
		local tween = TweenService:Create(frame, TweenInfo.new(2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		tween:Play()
		tween.Completed:Once(function()
			frame:Destroy()
		end)
	end

	local CameraShake = nil
	do
		CameraShake = EBCameraShake
	end

	function shakeOnce(magnitude, roughness, fadeIn, fadeOut)
		if CameraShake then
			CameraShake.ShakeOnce(magnitude, roughness, fadeIn, fadeOut)
		end
	end

	local UserInputService = game:GetService("UserInputService")
	local GuiService = game:GetService("GuiService")
	local hitmarker = nil
	local cursorHitmarker = nil
	task.spawn(function()
		local playerGui = localPlayer:WaitForChild("PlayerGui")
		local cursors = playerGui:WaitForChild("CustomCursors", 60)
		cursorHitmarker = cursors and cursors:WaitForChild("RangedHitmarker", 10)
		playerGui.ChildAdded:Connect(function(child)
			if child.Name == "CustomCursors" then
				task.spawn(function()
					cursorHitmarker = child:WaitForChild("RangedHitmarker", 10)
					hitmarker = nil
				end)
			end
		end)
	end)
	local hitmarkerTweens = {}
	local lastHitmarker = 0

	local function buildHitmarker()
		local gui = getFlashGui()
		if not gui then
			return nil
		end
		local template = cursorHitmarker or find("RangedHitmarker")
		local root
		local targets = {}
		if template and template:IsA("GuiObject") then
			root = if template == cursorHitmarker then template else template:Clone()
			local property = root:IsA("ImageLabel") and "ImageTransparency" or "BackgroundTransparency"
			table.insert(targets, { root, property, root:IsA("ImageLabel") and "ImageColor3" or "BackgroundColor3" })
		else
			root = Instance.new("Frame")
			root.BackgroundTransparency = 1
			root.Size = UDim2.fromOffset(44, 44)
			for _, corner in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
				local piece = Instance.new("Frame")
				piece.AnchorPoint = Vector2.new(0.5, 0.5)
				piece.BorderSizePixel = 0
				piece.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				piece.Size = UDim2.fromOffset(3, 12)
				piece.Position = UDim2.new(0.5, corner[1] * 13, 0.5, corner[2] * 13)
				piece.Rotation = (corner[1] * corner[2] > 0) and -45 or 45
				piece.Parent = root
				table.insert(targets, { piece, "BackgroundTransparency", "BackgroundColor3" })
			end
		end
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Visible = false
		local scale = root:FindFirstChildOfClass("UIScale")
		if not scale then
			scale = Instance.new("UIScale")
			scale.Parent = root
		end
		if root ~= cursorHitmarker then
			root.Parent = gui
		end
		hitmarker = { root = root, scale = scale, targets = targets }
		return hitmarker
	end

	RunService.RenderStepped:Connect(function()
		if hitmarker and hitmarker.root.Visible then
			local last = UserInputService:GetLastInputType()
			if last == Enum.UserInputType.Touch or last == Enum.UserInputType.Gamepad1 then
				hitmarker.root.Position = UDim2.new(0.5, 0, 0.5, 0)
			else
				local mouse = UserInputService:GetMouseLocation()
				local gui = hitmarker.root:FindFirstAncestorOfClass("ScreenGui")
				local inset = (gui and not gui.IgnoreGuiInset) and GuiService:GetGuiInset() or Vector2.zero
				hitmarker.root.Position = UDim2.fromOffset(mouse.X - inset.X, mouse.Y - inset.Y)
			end
		end
	end)

	local function registerHitmarker(color)
		if os.clock() - lastHitmarker < 0.05 then
			return
		end
		lastHitmarker = os.clock()
		local marker = (hitmarker and hitmarker.root.Parent) and hitmarker or buildHitmarker()
		if not marker then
			return
		end
		for _, tween in hitmarkerTweens do
			tween:Cancel()
		end
		table.clear(hitmarkerTweens)

		marker.scale.Scale = 1.5
		for _, target in marker.targets do
			target[1][target[3]] = color or Color3.fromRGB(255, 255, 255)
			target[1][target[2]] = 0
		end
		marker.root.Visible = true
		playSound(find("Hitmarker"), localPlayer, { Volume = 0.4 })

		local shrink = TweenService:Create(marker.scale, TweenInfo.new(1, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 0.75 })
		table.insert(hitmarkerTweens, shrink)
		shrink:Play()
		for index, target in marker.targets do
			local fade = TweenService:Create(target[1], TweenInfo.new(1.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { [target[2]] = 1 })
			table.insert(hitmarkerTweens, fade)
			fade:Play()
			if index == 1 then
				fade.Completed:Once(function(state)
					if state == Enum.PlaybackState.Completed then
						marker.root.Visible = false
					end
				end)
			end
		end
	end

	local kickId = 0
	local function attackerFeedback(damage, options)
		if type(damage) ~= "number" then
			return
		end
		options = type(options) == "table" and options or {}
		local fraction = math.clamp(damage / 100, 0, 1)
		if not options.noFlash then
			flash(fraction, options.flashScale)
		end
		if not options.noShake then
			shakeOnce(33 * fraction, 25, 0, 0.25)
		end
		registerHitmarker(options.crit and Color3.fromRGB(255, 0, 0) or nil)
		local character = EBChar()
		if character then
			kickId += 1
			character:SetAttribute("CWMeleeHitKick", type(options.fovImpulse) == "number" and options.fovImpulse or math.min(damage / 10, 5))
			character:SetAttribute("CWMeleeHitKickId", kickId)
		end
	end

	local function explosionBlur(damage)
		local intensity = math.clamp(damage / 66, 0, 1)
		local blur = Instance.new("BlurEffect")
		blur.Name = "ExplosionHitBlur"
		blur.Size = intensity * 20
		blur.Parent = Lighting
		local tween = TweenService:Create(blur, TweenInfo.new(math.max(intensity * 8, 0.05), Enum.EasingStyle.Linear), { Size = 0 })
		tween:Play()
		tween.Completed:Once(function()
			blur:Destroy()
		end)
	end

	local function explosionHit(victim, damage, partName, attacker)
		if typeof(victim) ~= "Instance" or type(damage) ~= "number" then
			return
		end
		local torso = victim:FindFirstChild("Torso")
		if not torso then
			return
		end
		local part = (type(partName) == "string" and victim:FindFirstChild(partName)) or torso
		local hitSound = find("ExplosionHit")
		if hitSound and hitSound:IsA("Sound") then
			playSound(hitSound, part)
		end
		if victim == EBChar() then
			explosionBlur(damage)
		end
		if not (victim == EBChar() or attacker == localPlayer or shouldRender(torso.Position, RenderDistance)) then
			return
		end

		hitEffect(torso.Position, nil, damage, torso, victim, attacker, true)

		local humanoid = victim:FindFirstChildOfClass("Humanoid")
		local ratio = damage / math.max(humanoid and humanoid.MaxHealth or 100, 1)
		local function drop()
			if part.Parent then
				bleedFromPosition(part.Position, { damage = damage * 0.66, checkRender = false })
			end
		end
		task.spawn(function()
			for _ = 1, 16 do
				if rollChance(ratio * 3) then
					drop()
					task.wait(rng:NextNumber(0.03, 0.06))
				end
			end
			for _ = 1, 8 do
				if rollChance(ratio * 3) then
					task.wait(rng:NextNumber(0.4, 0.8))
					drop()
				end
			end
		end)
	end

	task.spawn(function()
		local event = EBRemote("GoreEvent")
		event.OnClientEvent:Connect(function(kind, a, b, c, d, e, f)
			if kind == "Hit" then
				if typeof(a) == "Vector3" then
					hitEffect(a, b, c, d, e, f)
				end
			elseif kind == "Bleed" then
				if typeof(a) == "Vector3" then
					bleedFromPosition(a, { damage = type(b) == "number" and b or nil, velocity = typeof(c) == "Vector3" and c or nil })
				end
			elseif kind == "Feedback" then
				attackerFeedback(a, b)
			elseif kind == "ExplosionHit" then
				explosionHit(a, b, c, d)
			elseif kind == "Linger" then
				linger(a)
			elseif kind == "Fall" then
				if typeof(a) == "Instance" and type(b) == "number" then
					local craterModule = general:FindFirstChild("CraterClient")
					if craterModule then
						require(craterModule).FallEffects(a, b, c, d)
					end
				end
			elseif kind == "Dismember" then
				dismember(a, b, c, d, e)
			end
		end)
	end)

	return true
end)()

local EBExecutionCamera = (function()
	local Players = game:GetService("Players")
	local RunService = EBRunService
	local UserInputService = game:GetService("UserInputService")

	local AttackerFollowSpeed = 16
	local VictimFollowSpeed = 24
	local ZigZagFollowSpeed = 32
	local BlendSpeed = 8
	local FadeDone = 0.01
	local ClearScanInterval = 0.2
	local StayAfter = 3
	local LockZoom = true
	local IgnoreFolders = { "EBCraterParts", "EBGoreJunk", "EBBoltParts" }

	local localPlayer = Players.LocalPlayer
	local BindName = "EBExecutionCamera"

	local function spring(position, velocity, target, speed, dt)
		local offset = position - target
		local k = velocity + offset * speed
		local e = math.exp(-speed * dt)
		return target + (offset + k * dt) * e, (velocity - k * speed * dt) * e
	end

	local clearedParts = {}

	local function restoreOthers()
		for part in clearedParts do
			if part.Parent then
				part.CanCollide = true
			end
		end
		table.clear(clearedParts)
	end

	local function findOther(myCharacter, kind)
		for _, model in EBHumanoidModels() do
			if model:IsA("Model") and model ~= myCharacter
				and model:GetAttribute("CWExecuting") == true and model:GetAttribute("CWExecutionKind") == kind then
				return model
			end
		end
		return nil
	end

	local function clearOther(myCharacter, kind)
		local other = findOther(myCharacter, kind)
		if not other then
			return
		end
		for _, part in other:GetDescendants() do
			if part:IsA("BasePart") and part.CanCollide and not clearedParts[part] then
				clearedParts[part] = true
				part.CanCollide = false
			end
		end
	end

	local function ignoreEffectParts()
		for _, name in IgnoreFolders do
			local folder = workspace:FindFirstChild(name)
			if folder then
				for _, part in folder:GetDescendants() do
					if part:IsA("BasePart") and part.CanQuery then
						part.CanQuery = false
					end
				end
			end
		end
	end

	local ZoomFollowTime = 0.6
	local lastZoomInput = -math.huge
	local function noteZoomInput()
		lastZoomInput = os.clock()
	end
	pcall(function()
		EBConns[#EBConns + 1] = UserInputService.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseWheel then
				noteZoomInput()
			end
		end)
	end)
	pcall(function()
		EBConns[#EBConns + 1] = UserInputService.PointerAction:Connect(function(wheel, _, pinch)
			if wheel ~= 0 or pinch ~= 0 then
				noteZoomInput()
			end
		end)
	end)
	UserInputService.TouchPinch:Connect(noteZoomInput)
	local function isZooming()
		return os.clock() - lastZoomInput < ZoomFollowTime
			or UserInputService:IsKeyDown(Enum.KeyCode.I)
			or UserInputService:IsKeyDown(Enum.KeyCode.O)
	end

	local zoomParams = RaycastParams.new()
	zoomParams.FilterType = Enum.RaycastFilterType.Exclude
	zoomParams.RespectCanCollide = true
	zoomParams.IgnoreWater = true

	local function ignoreList(myCharacter)
		local list = { myCharacter }
		for _, item in EBHumanoidModels() do
			if item:IsA("Model") and item ~= myCharacter and item:GetAttribute("CWExecutionKind") ~= nil then
				table.insert(list, item)
			end
		end
		for _, name in IgnoreFolders do
			local folder = workspace:FindFirstChild(name)
			if folder then
				table.insert(list, folder)
			end
		end
		return list
	end

	local running = nil

	local function stop()
		if not running then
			return
		end
		RunService:UnbindFromRenderStep(BindName)
		restoreOthers()
		running = nil
	end

	local function targetPosition(state)
		if state.torsoFollow then
			return state.torso.Position
		end
		if state.head.Parent == state.character then
			return state.head.Position
		end
		return state.torso.Position
	end

	local function step(dt)
		local state = running
		if not state then
			return
		end
		local character = state.character
		local root = state.root
		if not (character.Parent and root.Parent) then
			stop()
			return
		end

		state.blend, state.blendVelocity = spring(state.blend, state.blendVelocity, state.blendTarget, BlendSpeed, dt)
		local lockActive = not state.torsoFollow and (state.blendTarget == 1 or (state.lockUntil ~= nil and os.clock() < state.lockUntil))
		local faded = state.blendTarget == 0 and state.blend < FadeDone
		if faded and not lockActive then
			stop()
			return
		end

		if lockActive and os.clock() >= state.nextScan then
			state.nextScan = os.clock() + ClearScanInterval
			ignoreEffectParts()
			if LockZoom then
				state.ignore = ignoreList(character)
			end
			if state.blendTarget == 1 and state.kind then
				clearOther(character, state.kind)
			end
		end

		local camera = workspace.CurrentCamera
		if not camera then
			return
		end

		if LockZoom and lockActive then
			local focus = camera.Focus.Position
			local cframe = camera.CFrame
			local depth = (focus - cframe.Position):Dot(cframe.LookVector)
			if depth > 1e-3 then
				if not state.zoom or depth > state.zoom or isZooming() then
					state.zoom = depth
				elseif depth < state.zoom - 0.01 then
					zoomParams.FilterDescendantsInstances = state.ignore or { character }
					local wanted = cframe * CFrame.new(0, 0, state.zoom - depth)
					if not workspace:Raycast(focus, wanted.Position - focus, zoomParams) then
						camera.CFrame = wanted
					end
				end
			end
		end

		if faded then
			return
		end

		state.position, state.velocity = spring(state.position, state.velocity, targetPosition(state), state.speed, dt)
		local rootPosition = root.Position
		local mixed = rootPosition:Lerp(state.position, math.clamp(state.blend, 0, 1))
		local offset = CFrame.new(rootPosition):ToObjectSpace(camera.CFrame)
		camera.CFrame = CFrame.new(mixed) * offset
	end

	local function start(character, speed, kind, torsoFollow)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local head = character:FindFirstChild("Head")
		local torso = character:FindFirstChild("Torso")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not (humanoid and head and torso and root) then
			return
		end

		if running and running.character == character then
			running.speed = speed
			running.kind = kind
			running.torsoFollow = torsoFollow
			running.blendTarget = 1
			running.lockUntil = nil
			return
		end

		stop()
		local startAt = head.Position
		running = {
			character = character,
			head = head,
			torso = torso,
			root = root,
			position = startAt,
			velocity = Vector3.zero,
			blend = 0,
			blendVelocity = 0,
			blendTarget = 1,
			speed = speed,
			kind = kind,
			torsoFollow = torsoFollow,
			nextScan = 0,
		}
		RunService:BindToRenderStep(BindName, Enum.RenderPriority.Camera.Value + 1, step)
	end

	local function wanted(character)
		if character:GetAttribute("CWEBZigZagCamera") == true then
			return ZigZagFollowSpeed, nil, true
		end
		if character:GetAttribute("CWBodyRotationDisabled") == true then
			return AttackerFollowSpeed, character:GetAttribute("CWExecutionKind")
		end
		if character:GetAttribute("CWExecuting") == true and character:GetAttribute("CWExecutionKind") == "glory kill" then
			return VictimFollowSpeed, nil
		end
		return nil, nil
	end

	local function check(character)
		local speed, kind, torsoFollow = wanted(character)
		if speed then
			start(character, speed, kind, torsoFollow)
		elseif running and running.character == character then
			running.blendTarget = 0
			running.lockUntil = os.clock() + StayAfter
		end
	end

	local function watch(character)
		stop()
		for _, attribute in { "CWBodyRotationDisabled", "CWExecuting", "CWExecutionKind", "CWEBZigZagCamera" } do
			character:GetAttributeChangedSignal(attribute):Connect(function()
				check(character)
			end)
		end
		character.AncestryChanged:Connect(function()
			if not character:IsDescendantOf(game) and running and running.character == character then
				stop()
			end
		end)
		check(character)
	end

	watch(EBChar())

	return true
end)()

local Settings = {
	Sounds = true,
	HitboxVisual = false,
	ClientBlade = false,
	LedgeGrab = true,
	StayOpen = true,
	NoCooldown = false,
	FlipBladeHat = false,
	ScreenShake = true,
	Lighter = false,
	Gore = true,
	ExecutionCamera = true,
	ShockDuration = 2,
	ShockTick = 0.2,
	SlashCooldown = 0.6,
	ComboWindow = 3,
	SlashHandoffLead = 0.5,
	SlashFadeFactor = 1,
	SlashFadeMinRemaining = 0.4,
	SlashEndStop = 0.1,
	HitStart = 0.12,
	HitTime = 0.25,
	HitboxMaxTime = 2,
	ParryTime = 0.4,
	ParryCooldown = 3,
	EquipFade = 0.2,
	UnequipFade = 0.1,
	EquipTime = 0.8,
	IgniteDelay = 0.5,
	IdlePoseDelay = 1,
	IdlePoseFade = 0.1,
	BurstTime = 0.2,
	Reach = 12,
	GridSpacing = 2.2,
	MaxGridPoints = 48,
	DrawEveryPoint = 4,
	DrawEveryFrame = 2,
	GKOffset = 3,
	GKBlastRadius = 25,
	GKBlastPressure = 60,
	FinishBlastRadius = 20,
	FinishBlastPressure = 60,
	FinishPullOutRadius = 6,
	FinishPullOutPressure = 60,
	StompBoxForward = 3.5,
	StompCooldown = 0.9,
	Damage = 43,
	DummyFight = true,
	DummyHard = false,
}

local touchOnly = false
pcall(function()
	touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end)
Settings.Lighter = touchOnly

local Blade = {
	touchOnly = touchOnly,
	equipped = false,
	ready = false,
	swinging = false,
	attackId = 0,
	parryId = 0,
	parryReady = true,
	frozen = 0,
	busy = false,
}

local EBDummy = nil

local MaterialSoundNames = { Concrete = "Concrete", Slate = "Concrete", Brick = "Concrete", Cobblestone = "Concrete", Granite = "Concrete", Basalt = "Concrete", Rock = "Concrete", Pavement = "Concrete" }

local function soundIn(folder, path)
	local found = folder
	if not found then
		return nil
	end
	for part in string.gmatch(path, "[^%.]+") do
		found = found and found:FindFirstChild(part)
	end
	if not found then
		found = folder:FindFirstChild(string.match(path, "[^%.]+$") or path, true)
	end
	if found and found:IsA("Folder") then
		local options = {}
		for _, child in ipairs(found:GetChildren()) do
			if child:IsA("Sound") then
				options[#options + 1] = child
			end
		end
		found = options[math.random(math.max(#options, 1))]
	end
	if found and found:IsA("Sound") then
		return found
	end
	return nil
end

local function playSound(template, parent, looped, volume)
	if not template or not Settings.Sounds or not parent then
		return nil
	end
	local copy = template:Clone()
	copy.Parent = parent
	if volume then
		copy.Volume = copy.Volume * volume
	end
	if looped then
		copy.Looped = true
	else
		copy.Ended:Once(function()
			copy:Destroy()
		end)
		Debris:AddItem(copy, 10)
	end
	copy:Play()
	return copy
end

local function emitObject(item)
	local list = item:GetDescendants()
	table.insert(list, item)
	for _, emitter in ipairs(list) do
		if emitter:IsA("ParticleEmitter") then
			local count = emitter:GetAttribute("EmitCount")
			if count then
				local function fire()
					if emitter.Parent then
						emitter:Emit(count)
					end
				end
				local delay = emitter:GetAttribute("EmitDelay")
				if type(delay) == "number" and delay > 0 then
					task.delay(delay, fire)
				else
					fire()
				end
			end
		end
	end
end

local fovBase = nil
local function fovKick(amount)
	local camera = workspace.CurrentCamera
	if not camera or not Settings.ScreenShake then
		return
	end
	if Blade.dropSlideFov then
		Blade.dropSlideFov()
	end
	fovBase = fovBase or camera.FieldOfView
	camera.FieldOfView = fovBase + amount
	local tween = TweenService:Create(camera, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = fovBase })
	tween.Completed:Connect(function()
		fovBase = nil
	end)
	tween:Play()
end

local function rayParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local ignore = { U.model }
	if Player.Character then
		ignore[#ignore + 1] = Player.Character
	end
	if U.K and U.K.fxFolder then
		ignore[#ignore + 1] = U.K.fxFolder
	end
	if Blade.model then
		ignore[#ignore + 1] = Blade.model
	end
	for _, name in ipairs({ "EBBoltParts", "EBCraterParts", "EffectsJunk" }) do
		local item = workspace:FindFirstChild(name)
		if item then
			ignore[#ignore + 1] = item
		end
	end
	params.FilterDescendantsInstances = ignore
	return params
end

local function groundCFrame(standing, lookOffset)
	local params = rayParams()
	params.RespectCanCollide = true
	local up, look, right = standing.UpVector, standing.LookVector, standing.RightVector
	local from = standing.Position + up * 2 + look * (lookOffset or 0)
	local result = workspace:Raycast(from, -up * 8, params)
	if not result then
		local under = workspace:Raycast(standing.Position, -up * 10, params)
		if under then
			up = under.Normal
			look = up:Cross(standing.RightVector)
			right = up:Cross(-standing.LookVector)
		end
		from = standing.Position + up * 2 + look * (lookOffset or 0)
		result = workspace:Raycast(from, -up * 8, params)
	end
	if result then
		return CFrame.fromMatrix(result.Position, look:Cross(result.Normal), result.Normal), result
	end
	return CFrame.fromMatrix(from + -up * 8, right, up), nil
end

local function materialName(result)
	local material = result and result.Material
	return typeof(material) == "EnumItem" and material.Name or "Plastic"
end

local function hitOverlay(kind, result, color, material)
	local cf = CFrame.lookAt(result.Position, result.Position + result.Normal)
	EBFire("HitOverlayEvent", kind, cf, color, material, Settings.Damage)
end

local function materialSound(result, at)
	local general = EBGeneral:FindFirstChild("GeneralSounds")
	local folder = general and general:FindFirstChild("MaterialsHit")
	if not folder then
		return
	end
	local material = materialName(result)
	local template = folder:FindFirstChild(MaterialSoundNames[material] or "Default") or folder:FindFirstChild("Default")
	if not template then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(at or result.Position)
	anchor.Parent = workspace
	playSound(template, anchor)
	Debris:AddItem(anchor, 6)
end

local shocked = {}
local function shock(model)
	if shocked[model] or not Settings.Gore then
		return
	end
	shocked[model] = true
	local made = {}
	local rig = EBBladeFolder and EBBladeFolder:FindFirstChild("StatusEffect")
	if rig then
		for _, rigPart in ipairs(rig:GetChildren()) do
			local part = model:FindFirstChild(rigPart.Name)
			if part and part:IsA("BasePart") then
				for _, item in ipairs(rigPart:GetChildren()) do
					if item:IsA("ParticleEmitter") or item:IsA("Attachment") then
						local copy = item:Clone()
						if copy:IsA("ParticleEmitter") then
							copy.Enabled = true
						end
						copy.Parent = part
						made[#made + 1] = copy
					end
				end
			end
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local loop = root and playSound(soundIn(EBSounds, "StatusEffect"), root, true)
	task.spawn(function()
		local ticks = math.max(1, math.floor(Settings.ShockDuration / Settings.ShockTick + 0.5))
		for _ = 1, ticks do
			local torso = model:FindFirstChild("Torso")
			if not model.Parent then
				break
			end
			if torso and Settings.Sounds then
				local s = Instance.new("Sound")
				s.SoundId = "rbxasset://sounds/uuhhh.mp3"
				s.Parent = torso
				s:Play()
				Debris:AddItem(s, 3)
			end
			task.wait(Settings.ShockTick)
		end
		for _, item in ipairs(made) do
			item:Destroy()
		end
		if loop then
			loop:Destroy()
		end
		shocked[model] = nil
	end)
end

local function charactersNear(position, radius)
	local list, seen = {}, {}
	local function consider(model)
		if seen[model] or model == U.model or model == Player.Character then
			return
		end
		seen[model] = true
		local torso = model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart")
		if torso and torso:IsA("BasePart") and model:FindFirstChildOfClass("Humanoid") and (torso.Position - position).Magnitude <= radius then
			list[#list + 1] = { model = model, torso = torso }
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			consider(player.Character)
		end
	end
	for _, item in ipairs(workspace:GetChildren()) do
		if item:IsA("Model") and item:FindFirstChildOfClass("Humanoid") then
			consider(item)
		end
	end
	return list
end

function Blade.explosionGore(position, radius, maxDamage)
	if typeof(position) == "Vector3" and EBDummy.api and not (Blade.executing and Blade.executing.dummy) then
		local okB, cf = pcall(EBDummy.api.botCFrame)
		if okB and typeof(cf) == "CFrame" then
			local d = (cf.Position - position).Magnitude
			if d <= (radius or 10) then
				local dmg = math.floor((maxDamage or 50) * (1 - math.clamp(d / math.max(radius or 10, 0.1), 0, 1)) * 0.5)
				if dmg > 1 then
					EBDummy.hit("blast", dmg, cf.Position - position, cf.Position, true, true)
				end
			end
		end
	end
	if not Settings.Gore or typeof(position) ~= "Vector3" then
		return
	end
	for _, hit in ipairs(charactersNear(position, radius or 10)) do
		local damage = (maxDamage or 50) * (1 - math.clamp((hit.torso.Position - position).Magnitude / math.max(radius or 10, 0.1), 0, 1))
		if damage > 1 then
			EBFire("GoreEvent", "ExplosionHit", hit.model, damage, hit.torso.Name, Player)
		end
	end
end

local function goreHit(model, result, delta)
	if not Settings.Gore then
		return
	end
	local dir = delta and delta.Magnitude > 0.001 and delta.Unit or nil
	local amount = Settings.Damage
	EBFire("GoreEvent", "Hit", result.Position, dir, amount, result.Instance, model, Player)
	EBFire("GoreEvent", "Feedback", Settings.Damage, nil)
	shock(model)
end

local function buildBlade()
	local tool = EBBladeTool
	if not tool then
		return
	end
	local model = Instance.new("Model")
	model.Name = "EnergyBladeLocal"
	local handle = tool:FindFirstChild("Handle"):Clone()
	handle.Parent = model
	local hitboxes = tool:FindFirstChild("Hitboxes")
	local hitbox = hitboxes and hitboxes:FindFirstChild("Hitbox")
	local hitWeld = hitbox and hitbox:FindFirstChildOfClass("Weld")
	Blade.hitboxOffset = hitWeld and (hitWeld.C0 * hitWeld.C1:Inverse()) or CFrame.new(0, 0, -2.48)
	Blade.hitboxSize = hitbox and hitbox.Size or Vector3.new(6, 6.6, 6)
	local box = Instance.new("Part")
	box.Name = "HitboxView"
	box.Size = Blade.hitboxSize
	box.Anchored = true
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	box.CastShadow = false
	box.Material = Enum.Material.Neon
	box.Color = Color3.fromRGB(255, 60, 60)
	box.Transparency = 1
	box.Parent = model
	Blade.hitView = box
	for _, item in ipairs(model:GetDescendants()) do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
			item.Massless = true
			item.Anchored = item == handle or item == box
		end
	end
	local holsterWeld = handle:FindFirstChild("Weld")
	Blade.boxToHandle = holsterWeld and holsterWeld.C1 or CFrame.new(0, 0.0015, 2.01021)
	Blade.model, Blade.handle = model, handle
	EBBladeModel = model
	Blade.trails, Blade.trailParticles, Blade.burst, Blade.burstSet, Blade.instantStop = {}, {}, nil, {}, {}
	for _, item in ipairs(handle:GetDescendants()) do
		if item:IsA("Trail") then
			item.Enabled = false
			table.insert(Blade.trails, item)
		end
	end
	for _, name in ipairs({ "LightningTrailParticles", "LightningTrailParticles2" }) do
		local emitter = handle:FindFirstChild(name, true)
		if emitter and emitter:IsA("ParticleEmitter") then
			emitter.Enabled = false
			table.insert(Blade.trailParticles, emitter)
		end
	end
	local burst = handle:FindFirstChild("ToggleVFXAttachment", true)
	if burst and burst:IsA("Attachment") then
		Blade.burst = burst
		for _, item in ipairs(burst:GetDescendants()) do
			if item:IsA("ParticleEmitter") then
				item.Enabled = false
				Blade.burstSet[item] = true
			end
		end
	end
	for _, item in ipairs(handle:GetDescendants()) do
		if item:IsA("ParticleEmitter") and not Blade.burstSet[item] then
			if table.find(Blade.trailParticles, item) or string.find(string.lower(item.Name), "lightning", 1, true) then
				table.insert(Blade.instantStop, item)
			end
		end
	end
	local size = Vector3.new(2, 2, 1)
	local bb = handle:FindFirstChild("BoundingBoxPart")
	local bx = bb and bb.Size.X or 0.41713
	local offset = CFrame.new(size.X / 2 + bx / 2, -(size.Y / 2) + bx / 2, 0) * CFrame.Angles(-1.0035643198967394, 0, math.pi)
	offset = offset * CFrame.Angles(2.8797932657906435, math.pi, 0)
	offset = offset + Vector3.new(-0.1, -1.7, -1.55)
	Blade.holster = offset * Blade.boxToHandle
	Blade.points = {}
	local hs = Blade.hitboxSize
	local nx = math.max(2, math.ceil(hs.X / Settings.GridSpacing) + 1)
	local ny = math.max(2, math.ceil(hs.Y / Settings.GridSpacing) + 1)
	local nz = math.max(2, math.ceil(hs.Z / Settings.GridSpacing) + 1)
	local maxPoints = Settings.Lighter and math.min(Settings.MaxGridPoints, 18) or Settings.MaxGridPoints
	while nx * ny * nz > maxPoints and (nx > 2 or ny > 2 or nz > 2) do
		if nx >= ny and nx >= nz and nx > 2 then
			nx -= 1
		elseif ny >= nz and ny > 2 then
			ny -= 1
		else
			nz -= 1
		end
	end
	for ix = 0, nx - 1 do
		for iy = 0, ny - 1 do
			for iz = 0, nz - 1 do
				table.insert(Blade.points, Vector3.new(-hs.X / 2 + hs.X * ix / (nx - 1), -hs.Y / 2 + hs.Y * iy / (ny - 1), -hs.Z / 2 + hs.Z * iz / (nz - 1)))
			end
		end
	end
	model.Parent = U.K.fxFolder or workspace
end

local hiddenParts = {}
local EffectClasses = { "ParticleEmitter", "Beam", "Fire", "Smoke", "Sparkles", "PointLight", "SpotLight", "SurfaceLight" }
local function hidePart(part)
	if hiddenParts[part] then
		return
	end
	local saved = { Transparency = part.Transparency, Items = {} }
	hiddenParts[part] = saved
	part.Transparency = 1
	for _, item in ipairs(part:GetDescendants()) do
		if table.find(Blade.trailParticles, item) or Blade.burstSet[item] then
			continue
		elseif item:IsA("BasePart") or item:IsA("Decal") or item:IsA("Texture") then
			saved.Items[item] = { "Transparency", item.Transparency }
			item.Transparency = 1
		else
			for _, className in ipairs(EffectClasses) do
				if item:IsA(className) then
					saved.Items[item] = { "Enabled", item.Enabled }
					item.Enabled = false
					break
				end
			end
		end
	end
end

local function unhidePart(part)
	local saved = hiddenParts[part]
	if not saved then
		return
	end
	hiddenParts[part] = nil
	part.Transparency = saved.Transparency
	for item, state in pairs(saved.Items) do
		pcall(function()
			item[state[1]] = state[2]
		end)
	end
end

local bladeOn = true
local trailsWanted = false
local idleHum = nil
local burstId = 0

local function applyTrails()
	local on = trailsWanted and bladeOn and Blade.equipped
	for _, trail in ipairs(Blade.trails or {}) do
		trail.Enabled = on
	end
	for _, emitter in ipairs(Blade.trailParticles or {}) do
		emitter.Enabled = on
	end
end

local function setTrails(on)
	trailsWanted = on
	applyTrails()
end

local function stopNow(emitter)
	emitter.Enabled = false
	local parent = emitter.Parent
	if not parent then
		return
	end
	emitter.Parent = nil
	task.delay(0.1, function()
		if parent.Parent then
			emitter.Parent = parent
		end
	end)
end

local function setIdleHum(on)
	if idleHum then
		idleHum:Destroy()
		idleHum = nil
	end
	if on and Blade.handle then
		idleHum = playSound(soundIn(EBSounds, "Idle"), Blade.handle, true)
	end
end

local function playBurst()
	if not Blade.burst then
		return
	end
	burstId += 1
	local id = burstId
	for emitter in pairs(Blade.burstSet) do
		emitter.Enabled = true
	end
	task.delay(Settings.BurstTime, function()
		if burstId == id then
			for emitter in pairs(Blade.burstSet) do
				emitter.Enabled = false
			end
		end
	end)
	EBFire("HitOverlayEvent", "burst", Blade.burst)
end

local function bladeParts()
	local list = {}
	for _, name in ipairs({ "Energy", "EnchantPart", "Glow" }) do
		local part = Blade.handle and Blade.handle:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			list[#list + 1] = part
		end
	end
	return list
end

local function setBlade(on, silent)
	if on == bladeOn or not Blade.handle then
		return
	end
	if not on and Settings.StayOpen then
		return
	end
	bladeOn = on
	if not on then
		applyTrails()
		setIdleHum(false)
		for _, part in ipairs(bladeParts()) do
			hidePart(part)
		end
		for _, emitter in ipairs(Blade.instantStop) do
			stopNow(emitter)
		end
		if not silent then
			playSound(soundIn(EBSounds, "BladeOff"), Blade.handle)
		end
		return
	end
	for _, part in ipairs(bladeParts()) do
		unhidePart(part)
	end
	applyTrails()
	setIdleHum(true)
	if not silent then
		playSound(soundIn(EBSounds, "BladeOn"), Blade.handle)
	end
	playBurst()
end

local function showRealBlade(on)
	if not Blade.model then
		return
	end
	for _, item in ipairs(Blade.model:GetDescendants()) do
		if item:IsA("BasePart") and item ~= Blade.hitView then
			item.LocalTransparencyModifier = on and 0 or 1
		end
	end
end

local anim = nil
local function track(key)
	if not anim then
		return nil
	end
	local t = anim.Tracks[key]
	if not t then
		local seq = DATA.anims[key]
		if not seq then
			return nil
		end
		t = anim:AddSequence(seq, key)
	end
	return t
end

local function playFromStart(t, fade)
	if not t then
		return
	end
	t:Stop(0)
	t.TimePosition = 0
	t:Play(fade)
end

local function setupTracks()
	local idle = track("EB.Idle")
	if idle then
		idle.Looped, idle.Priority = true, 1
	end
	local tr = track("EB.IdlePoseTransition")
	if tr then
		tr.Looped, tr.HoldOnEnd, tr.Priority, tr.EndFade = false, true, 2, 0.2
	end
	local pose = track("EB.IdlePose")
	if pose then
		pose.Looped, pose.Priority = true, 2
	end
	local equip = track("EB.Equip")
	if equip then
		equip.Looped, equip.Priority, equip.EndFade = false, 2, 0.2
		equip:SetInstant({ "Handle" })
	end
	for _, name in ipairs({ "Slash1", "Slash2", "Slash3", "Parry", "Finish", "Flourish", "GKAttacker" }) do
		local t = track("EB." .. name)
		if t then
			t.Looped = false
			t.EndFade = 0.3
			if string.sub(name, 1, 5) == "Slash" then
				t.FadeOut = Settings.SlashHandoffLead
				t.EndFade = 0
				t.LinearBlend = true
			end
			t.Priority = string.sub(name, 1, 5) == "Slash" and 4 or 3
		end
	end
end

local hitConn = nil
local function glowHitbox(on)
	if Blade.hitView then
		Blade.hitView.Transparency = on and 0.8 or 1
	end
end

local function stopHitbox()
	if hitConn then
		hitConn:Disconnect()
		hitConn = nil
		glowHitbox(false)
	end
end

EBDummy = { api = nil, bound = nil, checkAt = 0, hp = 100, player = nil, chain = nil, frozen = false, push = nil, pushLeft = 0, safeUntil = 0, bar = nil, practice = false }
EBDummy.MAX_HP = 100
EBDummy.JOINTS = { root = { "HumanoidRootPart", "RootJoint" }, neck = { "Torso", "Neck" }, rarm = { "Torso", "Right Shoulder" }, larm = { "Torso", "Left Shoulder" }, rleg = { "Torso", "Right Hip" }, lleg = { "Torso", "Left Hip" } }

function EBDummy.get()
	if genv.AtsukoEnergyBlade ~= U then
		return nil
	end
	if EBDummy.api then
		return EBDummy.api
	end
	local t = os.clock()
	if t < EBDummy.checkAt then
		return nil
	end
	EBDummy.checkAt = t + 1
	local hub = genv.AtsukoHub
	local fn = type(hub) == "table" and hub.DummyIfLoaded or nil
	if type(fn) ~= "function" then
		return nil
	end
	local ok, api = pcall(fn)
	if ok and type(api) == "table" then
		EBDummy.api = api
		EBDummy.bind()
	end
	return EBDummy.api
end

function EBDummy.bind()
	local api = EBDummy.api
	if not api then
		return
	end
	EBDummy.bound = {
		fight = Settings.DummyFight,
		handlesHits = true,
		target = function()
			return U.parts.HumanoidRootPart.CFrame
		end,
		onPlayerHit = function(info)
			return EBDummy.onPlayerHit(info)
		end,
		onDragBreak = function()
			EBDummy.onDragBreak()
		end,
		state = function()
			local since = os.clock() - (EBDummy.swingAt or -10)
			return {
				attacking = Blade.swinging == true,
				recovering = Blade.swinging == true and since > Settings.HitStart + Settings.HitTime,
				parrying = U.model:GetAttribute("CWParrying") == true,
				frozen = EBDummy.player ~= nil,
				executing = Blade.executing ~= nil,
			}
		end,
		ignore = function()
			return { U.model, Blade.model }
		end,
	}
	pcall(api.bind, EBDummy.bound)
	pcall(api.setLevel, Settings.DummyHard and "hard" or "normal")
end

function EBDummy.unbind()
	EBDummy.dragRelease("drop")
	EBDummy.setButton(false)
	local api = EBDummy.api
	if api and EBDummy.bound then
		pcall(api.unbind, EBDummy.bound)
	end
	if api and EBDummy.practice then
		pcall(api.remove)
		EBDummy.practice = false
	end
	EBDummy.bound = nil
end

function EBDummy.isDummy(model)
	local api = EBDummy.get()
	if not api or not model then
		return false
	end
	local ok, yes = pcall(api.isDummy, model)
	return ok and yes == true
end

function EBDummy.model()
	local api = EBDummy.api
	if not api then
		return nil
	end
	local ok, m = pcall(api.botModel)
	return ok and m or nil
end

function EBDummy.hit(kind, dmg, delta, point, heavy, launch)
	local api = EBDummy.get()
	if not api then
		return nil
	end
	local ok, res = pcall(api.hit, { kind = kind, dmg = dmg, dir = delta, from = U.parts.HumanoidRootPart.CFrame, heavy = heavy == true, launch = launch == true })
	res = ok and res or nil
	local bot = EBDummy.model()
	if bot and typeof(point) == "Vector3" then
		if res == "blocked" or res == "guardbreak" then
			EBFire("ParryEvent", "Block", bot, point)
		elseif res == "parried" then
			EBFire("ParryEvent", "Hit", bot, EBChar(), point)
			EBDummy.react("parried")
			Blade.attackId += 1
			Blade.swinging = false
		elseif res == "hurt" or res == "dead" then
			EBFire("GoreEvent", "Hit", point, delta and delta.Magnitude > 0.001 and delta.Unit or nil, dmg, bot:FindFirstChild("Torso"), bot, Player)
			if heavy or res == "dead" then
				EBFire("GoreEvent", "Feedback", dmg, nil)
			end
		end
	end
	return res
end

function EBDummy.incoming(kind)
	EBDummy.swingAt = os.clock()
	local api = EBDummy.get()
	if api then
		pcall(api.incoming, kind)
	end
end

function EBDummy.exec(kind, offset)
	local api = EBDummy.get()
	if not api then
		return false
	end
	local ok, got = pcall(api.victim, kind, U.parts.HumanoidRootPart.CFrame, offset, 16)
	return ok and got == true
end

function EBDummy.execHit(name)
	local exec = Blade.executing
	local api = EBDummy.api
	if exec and exec.dummy and api then
		pcall(api.react, name)
	end
end

function EBDummy.execEnd(exec)
	local api = EBDummy.api
	if exec and exec.dummy and api then
		pcall(api.victimEnd)
	end
end

function EBDummy.moves()
	local api = EBDummy.api
	if not api then
		return nil
	end
	local ok, m = pcall(api.moves)
	return ok and m or nil
end

function EBDummy.react(name)
	local Moves = EBDummy.moves()
	if not Moves then
		return
	end
	local pl = Moves.player()
	if not pl.play(name, { fade = 0 }) then
		return
	end
	EBDummy.player = pl
	EBDummy.playerName = name
	EBDummy.weight = 0
	if not EBDummy.frozen then
		EBDummy.frozen = true
		Blade.frozen += 1
	end
end

function EBDummy.healthBar()
	if not EBDummy.bar then
		local head = U.parts.Head
		local bill = Instance.new("BillboardGui")
		bill.Name = "EBHealth"
		bill.Size = UDim2.fromOffset(90, 8)
		bill.StudsOffset = Vector3.new(0, 2.2, 0)
		bill.AlwaysOnTop = true
		bill.Adornee = head
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
		back.BorderSizePixel = 0
		back.Parent = bill
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
		fill.BorderSizePixel = 0
		fill.Parent = back
		for _, f in ipairs({ back, fill }) do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = f
		end
		bill.Parent = head
		EBDummy.bar = { gui = bill, fill = fill }
	end
	local k = math.clamp(EBDummy.hp / EBDummy.MAX_HP, 0, 1)
	EBDummy.bar.fill.Size = UDim2.fromScale(k, 1)
	EBDummy.bar.gui.Enabled = k < 1
end

function EBDummy.onPlayerHit(info)
	info = type(info) == "table" and info or {}
	if EBDummy.drag then
		EBDummy.dragRelease("drop")
	end
	local root = U.parts.HumanoidRootPart
	local bot = EBDummy.model()
	if U.model:GetAttribute("CWParrying") == true then
		if bot then
			EBFire("ParryEvent", "Hit", EBChar(), bot, root.Position + root.CFrame.LookVector * 2)
		end
		return "parried"
	end
	if os.clock() < EBDummy.safeUntil then
		return "miss"
	end
	local dmg = math.max(1, tonumber(info.dmg) or 8)
	EBDummy.hp = math.max(0, EBDummy.hp - dmg)
	EBDummy.healthBar()
	local from = typeof(info.from) == "CFrame" and info.from or root.CFrame * CFrame.new(0, 0, -4)
	local rel = root.CFrame:PointToObjectSpace(from.Position)
	EBFire("GoreEvent", "Hit", root.Position + Vector3.new(0, 0.6, 0), from.LookVector, dmg, U.parts.Torso, EBChar(), bot)
	stopHitbox()
	Blade.attackId += 1
	Blade.swinging = false
	local name
	if EBDummy.hp <= 0 then
		name = "knockdown"
		EBDummy.chain = "getup"
		EBDummy.safeUntil = os.clock() + 3
	elseif info.launch then
		name = "launched"
		EBDummy.chain = "getup"
		EBDummy.safeUntil = os.clock() + 2.6
	elseif info.heavy then
		name = "stagger"
	elseif rel.X > 1.2 then
		name = "hurtRight"
	elseif rel.X < -1.2 then
		name = "hurtLeft"
	else
		name = "hurtFront"
	end
	EBDummy.react(name)
	EBDummy.push = from.LookVector * ((info.heavy or info.push) and 10 or 4)
	EBDummy.pushLeft = (info.heavy or info.push) and 0.3 or 0.15
	return "hit"
end

EBDummy.MOTION = { dragGrab = true, dragThrow = true, gripLost = true }
EBDummy.BLEND = { dragGrab = 0.12, dragThrow = 0.08, gripLost = 0.05 }
EBDummy.drag = nil
EBDummy.holdW = 0
EBDummy.holdT = 0

function EBDummy.hand()
	local arm = U.parts["Left Arm"]
	if not arm then
		return nil
	end
	return (arm.CFrame * CFrame.new(0, -1, 0)).Position
end

function EBDummy.dragBusy()
	local mv = U.Move
	return Blade.swinging == true or Blade.executing ~= nil or U.model:GetAttribute("CWEBSkillBusy") == true or U.model:GetAttribute("CWParrying") == true or (mv ~= nil and (mv.slide or mv.dash) and true or false)
end

function EBDummy.setDragSpeed(on)
	if on then
		local Moves = EBDummy.moves()
		local k = Moves and Moves.DRAG and Moves.DRAG.walk or 0.6
		local mv = U.Move
		EBDummy.speedSet = (mv and mv.WalkSpeed or 16) * k
		U.model:SetAttribute("CWEBSkillSpeed", EBDummy.speedSet)
	elseif EBDummy.speedSet then
		local mine = EBDummy.speedSet
		EBDummy.speedSet = nil
		if U.model:GetAttribute("CWEBSkillSpeed") == mine then
			U.model:SetAttribute("CWEBSkillSpeed", nil)
		end
	end
end

function EBDummy.dragPress()
	local d = EBDummy.drag
	if d then
		if d.phase == "hold" then
			EBDummy.throw()
		end
		return false
	end
	if Blade.frozen > 0 or EBDummy.dragBusy() then
		return false
	end
	local api = EBDummy.get()
	local bot = EBDummy.model()
	if not (api and bot) then
		return false
	end
	local okS, st = pcall(api.botState)
	if not okS or st == nil or st == "dead" or st == "victim" or st == "spawn" or st == "dragged" or st == "flying" or st == "falling" then
		return false
	end
	local torso = bot:FindFirstChild("Torso") or bot.PrimaryPart
	local root = U.parts.HumanoidRootPart
	if not torso then
		return false
	end
	local Moves = EBDummy.moves()
	local reach = Moves and Moves.DRAG and Moves.DRAG.reach or 6.5
	local flat = Vector3.new(torso.Position.X - root.Position.X, 0, torso.Position.Z - root.Position.Z)
	if flat.Magnitude > reach then
		U.K.say("Get closer to the dummy to grab it", "warn", 2)
		return false
	end
	if flat.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	end
	EBDummy.drag = { phase = "grab", gripped = false }
	EBDummy.react("dragGrab")
	if not EBDummy.player then
		EBDummy.drag = nil
		return false
	end
	return true
end

function EBDummy.throw()
	local d = EBDummy.drag
	if not d or d.phase ~= "hold" then
		return false
	end
	d.phase = "throw"
	EBDummy.holdW = 0
	EBDummy.setDragSpeed(false)
	EBDummy.react("dragThrow")
	if not EBDummy.player then
		EBDummy.dragRelease("drop")
		return false
	end
	return true
end

function EBDummy.dragRelease(kind)
	local d = EBDummy.drag
	EBDummy.drag = nil
	EBDummy.setDragSpeed(false)
	local api = EBDummy.api
	if d and d.gripped and api then
		pcall(api.release, kind or "drop", U.parts.HumanoidRootPart.CFrame)
	end
end

function EBDummy.onDragBreak()
	if not EBDummy.drag then
		return
	end
	EBDummy.drag = nil
	EBDummy.holdW = 0
	EBDummy.setDragSpeed(false)
	if not EBDummy.player then
		EBDummy.react("gripLost")
	end
end

function EBDummy.dragEvent(e)
	local d = EBDummy.drag
	local api = EBDummy.api
	if not d or not api then
		return
	end
	if e == "grip" and d.phase == "grab" then
		local ok, got = pcall(api.grab, EBDummy.hand)
		d.gripped = ok and got == true
	elseif e == "release" and d.phase == "throw" and d.gripped then
		d.gripped = false
		pcall(api.release, "throw", U.parts.HumanoidRootPart.CFrame)
	end
end

function EBDummy.dragTail(name, left)
	local d = EBDummy.drag
	if not d then
		return
	end
	if name == "dragGrab" and d.phase == "grab" and left < 0.16 then
		if d.gripped then
			d.phase = "hold"
			EBDummy.holdW = 1
			EBDummy.setDragSpeed(true)
		end
	end
end

function EBDummy.finished(name)
	local d = EBDummy.drag
	if not d then
		return
	end
	if name == "dragGrab" and d.phase == "grab" then
		EBDummy.drag = nil
	elseif name == "dragThrow" and d.phase == "throw" then
		EBDummy.drag = nil
	end
end

function EBDummy.holdStep(dt)
	local d = EBDummy.drag
	local holding = d ~= nil and d.phase == "hold"
	if holding then
		local api = EBDummy.api
		local okS, st = false, nil
		if api then
			okS, st = pcall(api.botState)
		end
		if not okS or st ~= "dragged" then
			EBDummy.drag = nil
			EBDummy.setDragSpeed(false)
			holding = false
		elseif EBDummy.dragBusy() then
			EBDummy.dragRelease("drop")
			holding = false
		end
	end
	if holding then
		EBDummy.holdW = 1
	else
		EBDummy.holdW = math.max(0, EBDummy.holdW - dt / 0.2)
	end
	local w = EBDummy.holdW
	local Moves = EBDummy.moves()
	if w <= 0 or not Moves then
		EBDummy.unlayer()
		return
	end
	EBDummy.holdT += dt
	local mv = U.state and U.state.move
	local spd = typeof(mv) == "Vector3" and mv.Magnitude or 0
	local sway = math.sin(EBDummy.holdT * 7.8) * math.clamp(spd / 10, 0, 1)
	local torso = U.parts.Torso
	local hrp = U.parts.HumanoidRootPart
	EBDummy.layer(torso and torso:FindFirstChild("Left Shoulder"), "larm", Moves.transform("larm", { -25 + sway * 7, 14, 0 }), w, true)
	if EBDummy.player then
		return
	end
	EBDummy.layer(hrp and hrp:FindFirstChild("RootJoint"), "root", Moves.transform("root", { 10, 0, -8, 0, 0, 0 }), w, false)
	EBDummy.layer(torso and torso:FindFirstChild("Neck"), "neck", Moves.transform("neck", { -4, 0, 8 + math.sin(EBDummy.holdT * 1.3) * 12 }), w, false)
end

EBDummy.layers = {}

local function sameCF(a, b)
	if not a or not b then
		return false
	end
	return (a.Position - b.Position).Magnitude < 1e-4 and a.LookVector:Dot(b.LookVector) > 0.99999 and a.UpVector:Dot(b.UpVector) > 0.99999
end

function EBDummy.layer(motor, key, cf, w, absolute)
	if not motor then
		return
	end
	local cur = motor.Transform
	local last = EBDummy.layers[key]
	local base = cur
	if last and last.motor == motor and sameCF(last.wrote, cur) then
		base = last.base
	end
	local goal = absolute and cf or base * cf
	local out = base:Lerp(goal, w)
	motor.Transform = out
	EBDummy.layers[key] = { motor = motor, base = base, wrote = out }
end

function EBDummy.unlayer()
	for key, last in pairs(EBDummy.layers) do
		local ok, cur = pcall(function()
			return last.motor.Transform
		end)
		if ok and sameCF(last.wrote, cur) then
			pcall(function()
				last.motor.Transform = last.base
			end)
		end
		EBDummy.layers[key] = nil
	end
end

function EBDummy.setButton(on)
	local CA = U.ContextActions
	if not CA then
		return
	end
	if on == (EBDummy.buttonOn == true) then
		return
	end
	EBDummy.buttonOn = on
	if on then
		pcall(function()
			CA:BindAction("EB_Drag", function(_, state)
				if state == Enum.UserInputState.Begin then
					EBDummy.dragPress()
				end
			end, true, Enum.KeyCode.H)
			CA:SetTitle("EB_Drag", "Drag")
			CA:SetPosition("EB_Drag", UDim2.new(1, -330, 1, -230))
		end)
		EBDummy.buttonTitle = "Drag"
	else
		pcall(function()
			CA:UnbindAction("EB_Drag")
		end)
		EBDummy.buttonTitle = nil
	end
end

function EBDummy.button()
	local on = EBDummy.model() ~= nil
	EBDummy.setButton(on)
	if on then
		local title = (EBDummy.drag and EBDummy.drag.phase == "hold") and "Throw" or "Drag"
		if title ~= EBDummy.buttonTitle and U.ContextActions then
			EBDummy.buttonTitle = title
			pcall(function()
				U.ContextActions:SetTitle("EB_Drag", title)
			end)
		end
	end
end

function EBDummy.step(dt)
	EBDummy.get()
	EBDummy.button()
	local pl = EBDummy.player
	if pl then
		local Moves = EBDummy.moves()
		local name = EBDummy.playerName
		local pose, events, moved = pl.step(dt)
		if type(moved) == "table" and EBDummy.MOTION[name] and (moved[1] ~= 0 or moved[3] ~= 0 or moved[4] ~= 0) then
			local hrp = U.parts.HumanoidRootPart
			hrp.CFrame = hrp.CFrame * CFrame.new(moved[3], 0, -moved[1]) * CFrame.Angles(0, math.rad(moved[4]), 0)
		end
		for _, ev in ipairs(type(events) == "table" and events or {}) do
			EBDummy.dragEvent(ev.e)
		end
		local len = pl.anim and Moves and Moves.length(pl.anim) or 0.4
		EBDummy.dragTail(name, len - pl.t)
		local w = math.min(1, pl.t / (EBDummy.BLEND[name] or 0.04))
		if pl.done then
			w = 0
		elseif len - pl.t < 0.15 and not EBDummy.chain then
			w = math.clamp((len - pl.t) / 0.15, 0, 1)
		end
		if Moves and w > 0 then
			for j, spec in pairs(EBDummy.JOINTS) do
				local parent = U.parts[spec[1]]
				local motor = parent and parent:FindFirstChild(spec[2])
				if motor then
					local want = Moves.transform(j, pose[j])
					motor.Transform = w >= 1 and want or motor.Transform:Lerp(want, w)
				end
			end
		end
		if pl.done then
			if EBDummy.chain then
				local nextName = EBDummy.chain
				EBDummy.chain = nil
				EBDummy.player = nil
				if nextName == "getup" and EBDummy.hp <= 0 then
					EBDummy.hp = EBDummy.MAX_HP
					EBDummy.healthBar()
				end
				EBDummy.react(nextName)
			else
				EBDummy.player = nil
				if EBDummy.frozen then
					EBDummy.frozen = false
					Blade.frozen = math.max(Blade.frozen - 1, 0)
				end
				EBDummy.finished(name)
			end
		end
	end
	EBDummy.holdStep(dt)
	if EBDummy.push and EBDummy.pushLeft > 0 then
		local root = U.parts.HumanoidRootPart
		local d = math.min(dt, EBDummy.pushLeft)
		EBDummy.pushLeft -= d
		local p = EBDummy.push
		root.CFrame = root.CFrame + Vector3.new(p.X, 0, p.Z) * d
	end
end

function EBDummy.practiceToggle(on)
	local api = EBDummy.get() or EBDummy.loadApi()
	if not api then
		return false
	end
	if on then
		local cf = U.parts.HumanoidRootPart.CFrame * CFrame.new(0, 0, -10) * CFrame.Angles(0, math.pi, 0)
		local ok = pcall(api.spawnLocal, cf)
		EBDummy.practice = ok
		return ok
	end
	pcall(api.remove)
	EBDummy.practice = false
	return true
end

function EBDummy.loadApi()
	local hub = genv.AtsukoHub
	if type(hub) == "table" and type(hub.Dummy) == "function" then
		local ok, api = pcall(hub.Dummy)
		if ok and type(api) == "table" then
			EBDummy.api = api
			EBDummy.bind()
			return api
		end
	end
	return nil
end

local function drawRay(from, to, hit)
	local length = (to - from).Magnitude
	if length < 0.01 then
		return
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = hit and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
	part.Transparency = 0.5
	part.Size = Vector3.new(0.05, 0.05, length)
	part.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	part.Parent = U.K.fxFolder or workspace
	Debris:AddItem(part, 0.3)
end

local function hitboxCFrame()
	return Blade.handle and Blade.handle.CFrame * Blade.hitboxOffset or nil
end

local function victimOf(part)
	local model = part:FindFirstAncestorOfClass("Model")
	if not model or model == U.model or model == Player.Character then
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		return model, humanoid
	end
	return nil
end

local function openHitbox(id)
	stopHitbox()
	local show = Settings.HitboxVisual and not touchOnly
	glowHitbox(show)
	local params = rayParams()
	local hits, hitParts = {}, {}
	local last = {}
	local base = hitboxCFrame()
	if not base then
		return
	end
	for i, p in ipairs(Blade.points) do
		last[i] = (base * CFrame.new(p)).Position
	end
	local frameCount = 0
	local worldHits = 0
	hitConn = RunService.Heartbeat:Connect(function()
		if Blade.attackId ~= id or not Blade.equipped then
			stopHitbox()
			return
		end
		local cf = hitboxCFrame()
		if not cf then
			return
		end
		frameCount += 1
		local drawFrame = frameCount % Settings.DrawEveryFrame == 0
		local root = U.parts.HumanoidRootPart
		for i, p in ipairs(Blade.points) do
			local from, to = last[i], (cf * CFrame.new(p)).Position
			last[i] = to
			local delta = to - from
			if delta.Magnitude > 0.001 then
				local accepted = false
				local result = workspace:Raycast(from, delta, params)
				if result and (result.Position - root.Position).Magnitude <= Settings.Reach then
					local model = victimOf(result.Instance)
					if model then
						if not hits[model] then
							hits[model] = true
							accepted = true
							if EBDummy.isDummy(model) then
								local heavy = Blade.flourishAttack == id
								local res = EBDummy.hit(heavy and "flourish" or "slash", heavy and 16 or 10, delta, result.Position, heavy, false)
								if res == "hurt" or res == "dead" then
									hitOverlay("start", result, result.Instance.Color, materialName(result))
									playSound(soundIn(EBSounds, "Hits"), Blade.handle)
								end
							else
								hitOverlay("start", result, result.Instance.Color, materialName(result))
								playSound(soundIn(EBSounds, "Hits"), Blade.handle)
								goreHit(model, result, delta)
							end
						end
					elseif not hitParts[result.Instance] then
						hitParts[result.Instance] = true
						worldHits += 1
						if worldHits <= 3 then
							accepted = true
							local color = result.Instance ~= workspace.Terrain and result.Instance.Color or nil
							hitOverlay("basePart", result, color, materialName(result))
							materialSound(result)
						end
					end
				end
				if show and (accepted or (drawFrame and i % Settings.DrawEveryPoint == 0)) then
					drawRay(from, to, accepted)
				end
			end
		end
	end)
end

local flickerId = 0
local function flourishFlicker()
	if not Blade.handle then
		return
	end
	flickerId += 1
	local id = flickerId
	local parts = bladeParts()
	for _, part in ipairs(parts) do
		hidePart(part)
	end
	local s = playSound(soundIn(EBSounds, "BladeOff"), Blade.handle, false, 0.55)
	if s then
		s.PlaybackSpeed = 1.35
	end
	task.delay(0.09, function()
		if flickerId ~= id or not bladeOn then
			return
		end
		for _, part in ipairs(parts) do
			unhidePart(part)
		end
	end)
end

local function flourishFlare()
	if not Blade.handle then
		return
	end
	flickerId += 1
	for _, part in ipairs(bladeParts()) do
		unhidePart(part)
	end
	playBurst()
	playSound(soundIn(EBSounds, "BladeOn"), Blade.handle, false, 0.75)
end

local Effects = {}
local bladeOffOwner = nil
local trailOwner = nil

function Effects.BladeOn(context)
	if Settings.StayOpen and bladeOn and type(context) == "table" and context.flourish then
		bladeOffOwner = nil
		flourishFlare()
		return
	end
	bladeOffOwner = nil
	setBlade(true)
end
function Effects.BladeReset()
	bladeOffOwner = nil
	setBlade(true, true)
end
function Effects.BladeOff(context)
	if Settings.StayOpen and type(context) == "table" and context.flourish then
		flourishFlicker()
		return
	end
	bladeOffOwner = context
	setBlade(false)
end
function Effects.BladeRestore(context)
	if bladeOffOwner ~= nil and bladeOffOwner == context then
		bladeOffOwner = nil
		if Blade.equipped then
			setBlade(true)
		end
	end
end
function Effects.TrailsOn(context)
	trailOwner = context
	setTrails(true)
end
function Effects.TrailsOff(context)
	if trailOwner == nil or trailOwner == context then
		trailOwner = nil
		setTrails(false)
	end
end
function Effects.HitboxOn(context)
	if context and context.id == Blade.attackId then
		openHitbox(context.id)
		local id = context.id
		task.delay(Settings.HitboxMaxTime, function()
			if Blade.attackId == id then
				stopHitbox()
			end
		end)
	end
end
function Effects.HitboxOff(context)
	if context and context.id == Blade.attackId then
		stopHitbox()
	end
end
function Effects.Sound(context, word)
	if word and Blade.handle then
		local copy = playSound(soundIn(EBSounds, word), Blade.handle)
		if copy and context then
			context.Sounds = context.Sounds or {}
			table.insert(context.Sounds, copy)
		end
	end
end
function Effects.StopSounds(context)
	if context and context.Sounds then
		for _, sound in ipairs(context.Sounds) do
			if sound.Parent then
				sound:Stop()
				sound:Destroy()
			end
		end
		context.Sounds = nil
	end
end

local function rootCF()
	return U.parts.HumanoidRootPart.CFrame
end

local function airTarget()
	return rootCF() * CFrame.new(0, 0, -Settings.GKOffset)
end

local function airHit(offset)
	local at = (airTarget() * (offset or CFrame.new())).Position
	local look = rootCF().LookVector
	EBFire("HitOverlayEvent", "start", CFrame.lookAt(at, at - look), nil, "Plastic", Settings.Damage)
	playSound(soundIn(EBSounds, "Hits"), Blade.handle)
	fovKick(5)
end

local function gkDash(from, to)
	EBFire("GKEffectEvent", "dash", from, to, U.model)
end

function Effects.GKDash()
	EBDummy.execHit("GKDash")
	local from = rootCF()
	gkDash(from, from * CFrame.new(0, 0, -8))
end
function Effects.GKDash2()
	EBDummy.execHit("GKDash2")
	local from = rootCF() * CFrame.new(0, 0, -8) * CFrame.Angles(0, math.pi, 0)
	gkDash(from, from * CFrame.new(0, 0, -8))
end
function Effects.GKStab()
	EBDummy.execHit("GKStab")
	airHit()
end
function Effects.GKStabKick()
	EBDummy.execHit("GKStabKick")
	airHit()
	local general = EBGeneral:FindFirstChild("GeneralSounds")
	playSound(soundIn(general and general:FindFirstChild("Kick"), "1") or soundIn(general, "Kick"), U.parts.Torso)
end
function Effects.GKHit()
	EBDummy.execHit("GKHit")
	airHit()
end
function Effects.GKLightningHit()
	EBDummy.execHit("GKLightningHit")
	airHit()
end
function Effects.GKArmCut()
	EBDummy.execHit("GKArmCut")
	airHit(CFrame.new(1, 0.5, 0))
end
function Effects.GKLeftArmCut()
	EBDummy.execHit("GKLeftArmCut")
	airHit(CFrame.new(-1, 0.5, 0))
end
function Effects.GKFinalHit()
	EBDummy.execHit("GKFinalHit")
	airHit(CFrame.new(0, 1.5, 0))
	local ground = groundCFrame(airTarget(), 0)
	EBFire("GKEffectEvent", "explosion", ground * CFrame.Angles(0, math.pi, 0), Settings.GKBlastRadius, Settings.GKBlastPressure, true, U.model)
	Blade.explosionGore(ground.Position, Settings.GKBlastRadius, 85)
end
function Effects.FinishExplosion()
	EBDummy.execHit("FinishExplosion")
	local ground = groundCFrame(rootCF(), 4)
	EBFire("GKEffectEvent", "explosion", ground, Settings.FinishBlastRadius, Settings.FinishBlastPressure, false, U.model)
	Blade.explosionGore(ground.Position, Settings.FinishBlastRadius, 60)
end
function Effects.FinishPullOut()
	EBDummy.execHit("FinishPullOut")
	local ground = groundCFrame(rootCF(), 4)
	EBFire("GKEffectEvent", "pullOut", ground, Settings.FinishPullOutRadius, Settings.FinishPullOutPressure, U.model)
	Blade.explosionGore(ground.Position, Settings.FinishPullOutRadius, 60)
end
function Effects.FinishTeleport()
	EBFire("GKEffectEvent", "teleport", rootCF(), U.model)
end
function Effects.FinishDash()
	EBDummy.execHit("FinishDash")
	gkDash(U.parts.Torso.CFrame, rootCF() * CFrame.new(0, 0, -2.5))
end
function Effects.KillTarget() end
function Effects.ExecutionEnd(context)
	if context and context.execution and not context.execution.ended then
		context.execution.ended = true
		EBDummy.execEnd(context.execution)
		Blade.frozen = math.max(Blade.frozen - 1, 0)
		Blade.executing = nil
		U.model:SetAttribute("CWBodyRotationDisabled", nil)
		U.model:SetAttribute("CWExecutionKind", nil)
	end
end

local comboUntil, slashReadyAt, swingCombo = 0, 0, 0
local lastSlash = nil
local slashMarkConn = nil
local flourishId = nil
local idleState, idleToken = "none", 0
local lastActive = os.clock()

local function isFlourishing()
	return Blade.swinging and flourishId ~= nil and flourishId == Blade.attackId
end

local function cancelFlourish()
	if not isFlourishing() then
		return
	end
	flourishId = nil
	Blade.swinging = false
	local t = track("EB.Flourish")
	if t then
		t:Stop(0.25)
	end
end

local function breakIdlePose(fade)
	idleToken += 1
	if idleState == "none" then
		return
	end
	idleState = "none"
	fade = fade or 0.25
	local tr, pose = track("EB.IdlePoseTransition"), track("EB.IdlePose")
	if tr then
		tr:Stop(fade)
	end
	if pose then
		pose:Stop(fade)
	end
end

local function enterIdlePose()
	local tr, pose = track("EB.IdlePoseTransition"), track("EB.IdlePose")
	if not (tr or pose) then
		return
	end
	local token = idleToken
	local function startPose(fade)
		if idleToken ~= token or not Blade.equipped then
			return
		end
		idleState = "pose"
		if pose then
			playFromStart(pose, fade or 0.25)
		end
		if tr then
			tr:Stop(0.25)
		end
	end
	if tr then
		idleState = "transition"
		playFromStart(tr, Settings.IdlePoseFade)
		EBKeyframeEvents.Watch(tr, "IdlePoseTransition", Effects, function()
			return idleToken == token
		end, {})
		tr.Completed:Once(function()
			startPose()
		end)
	else
		startPose(Settings.IdlePoseFade)
	end
end

function Blade.busyNow()
	return Blade.busy or Blade.frozen > 0 or U.model:GetAttribute("CWEBSkillBusy") == true
end

function Blade.markActive()
	lastActive = os.clock()
	breakIdlePose(0.25)
end

function Blade.slash()
	if not Blade.equipped or not Blade.ready or Blade.busyNow() then
		return
	end
	if Blade.swinging and not isFlourishing() then
		return
	end
	if os.clock() < slashReadyAt or U.model:GetAttribute("CWParrying") == true then
		return
	end
	local wasInIdlePose = idleState ~= "none"
	local parry, equip = track("EB.Parry"), track("EB.Equip")
	local fromPlainIdle = not isFlourishing() and not (lastSlash and (lastSlash.IsPlaying or lastSlash.Weight > 0)) and not (parry and (parry.IsPlaying or parry.Weight > 0)) and not (equip and (equip.IsPlaying or equip.Weight > 0))
	local slashFade = wasInIdlePose and 0.15 or fromPlainIdle and 0.05 or 0.1
	cancelFlourish()
	lastActive = os.clock()
	breakIdlePose(wasInIdlePose and 0.15 or 0.25)
	local now = os.clock()
	local stage = now < comboUntil and swingCombo % 3 + 1 or 1
	local t = track("EB.Slash" .. stage) or track("EB.Slash1")
	if not t then
		return
	end
	swingCombo = stage
	Blade.attackId += 1
	local myId = Blade.attackId
	Blade.swinging = true
	if lastSlash and lastSlash ~= t then
		lastSlash:Stop(0.25)
	end
	lastSlash = t
	setTrails(false)
	if equip then
		equip:Stop(0.25)
	end
	for _, name in ipairs({ "Move.FDash", "Move.BDash", "Move.LDash", "Move.RDash" }) do
		local dash = anim and anim.Tracks[name]
		if dash and dash.IsPlaying then
			dash:Stop(0.1)
		end
	end
	local hasHitboxOff = false
	for _, mark in ipairs(t._marks) do
		if string.lower(mark.name) == "hitboxoff" then
			hasHitboxOff = true
			break
		end
	end
	t.FadeOut = hasHitboxOff and 0 or Settings.SlashHandoffLead
	t.EndFade = hasHitboxOff and Settings.SlashEndStop or 0
	if slashMarkConn then
		slashMarkConn:Disconnect()
		slashMarkConn = nil
	end
	if hasHitboxOff then
		slashMarkConn = t.KeyframeReached:Connect(function(markName)
			if Blade.attackId ~= myId or string.lower(markName) ~= "hitboxoff" then
				return
			end
			local remaining = (t.Length - t.TimePosition) / math.max(t.Speed, 0.01)
			if remaining >= Settings.SlashFadeMinRemaining then
				t:AdjustWeight(0, remaining * Settings.SlashFadeFactor)
			else
				t.FadeOut = Settings.SlashHandoffLead
			end
		end)
	end
	playFromStart(t, slashFade)
	EBKeyframeEvents.Watch(t, "Slash" .. stage, Effects, function()
		return Blade.attackId == myId
	end, { id = myId }, { HitboxOn = Settings.HitStart, HitboxOff = Settings.HitStart + Settings.HitTime })
	comboUntil = now + Settings.ComboWindow
	slashReadyAt = now + Settings.SlashCooldown
	EBDummy.incoming("slash")
	task.delay(Settings.SlashCooldown, function()
		if Blade.attackId == myId then
			Blade.swinging = false
		end
	end)
end

function Blade.parry()
	if not Blade.equipped or not Blade.parryReady or Blade.busyNow() then
		return
	end
	cancelFlourish()
	if lastSlash then
		lastSlash:Stop(0.1)
	end
	stopHitbox()
	Blade.swinging = false
	local equip = track("EB.Equip")
	if equip then
		equip:Stop(0.1)
	end
	Blade.ready = true
	if not bladeOn then
		Effects.BladeOn()
	end
	Blade.parryReady = false
	lastActive = os.clock()
	breakIdlePose(0.25)
	Blade.attackId += 1
	setTrails(false)
	Blade.parryId += 1
	local myId = Blade.parryId
	U.model:SetAttribute("CWParrying", true)
	local t = track("EB.Parry")
	if t then
		t.Looped = true
		playFromStart(t, 0.05)
		EBKeyframeEvents.Watch(t, "Parry", Effects, function()
			return Blade.parryId == myId
		end, {})
	end
	task.delay(Settings.ParryTime, function()
		if Blade.parryId == myId then
			U.model:SetAttribute("CWParrying", nil)
			if t then
				t:Stop(0.1)
			end
		end
		task.delay(Settings.NoCooldown and 0 or Settings.ParryCooldown, function()
			Blade.parryReady = true
		end)
	end)
end

function Blade.flourish()
	if not Blade.equipped or Blade.busyNow() or U.model:GetAttribute("CWParrying") == true then
		return
	end
	local t = track("EB.Flourish")
	if not t then
		return
	end
	local flourishing = isFlourishing()
	lastActive = os.clock()
	breakIdlePose(0.25)
	if flourishing then
		Effects.BladeReset()
	end
	Blade.attackId += 1
	local myId = Blade.attackId
	flourishId = myId
	Blade.flourishAttack = myId
	Blade.swinging = true
	setTrails(false)
	stopHitbox()
	if lastSlash then
		lastSlash:Stop(0.25)
	end
	if not bladeOn then
		Effects.BladeOn()
	end
	local equip = track("EB.Equip")
	if equip then
		equip:Stop(0.25)
	end
	playFromStart(t, 0.1)
	EBKeyframeEvents.Watch(t, "Flourish", Effects, function()
		return Blade.attackId == myId
	end, { id = myId, flourish = true })
	task.delay(t.Length / math.max(t.Speed, 0.01), function()
		if Blade.attackId == myId then
			Blade.swinging = false
		end
	end)
end

local function beginExecution(kind)
	if not Blade.equipped or not Blade.ready or Blade.busyNow() or Blade.executing then
		return nil
	end
	cancelFlourish()
	stopHitbox()
	if lastSlash then
		lastSlash:Stop(0.1)
	end
	breakIdlePose(0.25)
	Blade.attackId += 1
	Blade.swinging = false
	if not bladeOn then
		Effects.BladeOn()
	end
	local exec = { Kind = kind, Id = Blade.attackId }
	Blade.executing = exec
	Blade.frozen += 1
	exec.dummy = EBDummy.exec(kind, kind == "finish" and 4 or (Settings.GKOffset + 1))
	if Settings.ExecutionCamera then
		U.model:SetAttribute("CWExecutionKind", kind)
		U.model:SetAttribute("CWBodyRotationDisabled", true)
	end
	return exec
end

function Blade.finish()
	local t = track("EB.Finish")
	local exec = t and beginExecution("finish")
	if not exec then
		return
	end
	local general = EBGeneral:FindFirstChild("GeneralSounds")
	playSound(general and general:FindFirstChild("FinishStart"), Blade.handle)
	playFromStart(t, 0.05)
	local context = { id = exec.Id, execution = exec }
	EBKeyframeEvents.Watch(t, "Finish", Effects, function()
		return Blade.attackId == exec.Id
	end, context)
	task.delay(t.Length / math.max(t.Speed, 0.01) + 0.5, function()
		Effects.ExecutionEnd(context)
	end)
end

function Blade.gloryKill()
	local t = track("EB.GKAttacker")
	local exec = t and beginExecution("glory kill")
	if not exec then
		return
	end
	playFromStart(t, 0.15)
	local length = t.Length / math.max(t.Speed, 0.01)
	local context = { id = exec.Id, execution = exec }
	EBKeyframeEvents.Watch(t, "GKAttacker", Effects, function()
		return Blade.attackId == exec.Id
	end, context, { Kill = length })
	task.delay(length + 0.5, function()
		Effects.ExecutionEnd(context)
	end)
end

local stompReadyAt = 0
function Blade.stomp()
	if Blade.busyNow() or os.clock() < stompReadyAt or U.model:GetAttribute("CWParrying") == true then
		return
	end
	local t = track("Move.Stomp")
	if not t then
		return
	end
	stompReadyAt = os.clock() + (Settings.NoCooldown and 0 or Settings.StompCooldown)
	t.Looped, t.Priority, t.EndFade = false, 3, 0.25
	breakIdlePose(0.2)
	lastActive = os.clock()
	playFromStart(t, 0.1)
	playSound(soundIn(EBStompSounds, "Stomps"), U.parts.Torso)
	local landed = false
	local function land()
		if landed then
			return
		end
		landed = true
		local box = rootCF() * CFrame.new(0, -1, -Settings.StompBoxForward)
		local params = rayParams()
		params.RespectCanCollide = true
		local result = workspace:Raycast(box.Position + Vector3.new(0, 2, 0), Vector3.new(0, -8, 0), params)
		if result then
			local color = result.Instance ~= workspace.Terrain and result.Instance.Color or nil
			EBFire("HitOverlayEvent", "dust", CFrame.lookAt(result.Position, result.Position + result.Normal), color, materialName(result), 18)
			materialSound(result)
		end
		if Settings.HitboxVisual and not touchOnly then
			local view = Instance.new("Part")
			view.Anchored = true
			view.CanCollide = false
			view.CanQuery = false
			view.CanTouch = false
			view.CastShadow = false
			view.Material = Enum.Material.ForceField
			view.Color = Color3.fromRGB(255, 60, 60)
			view.Size = Vector3.new(5, 6, 6)
			view.CFrame = box
			view.Parent = U.K.fxFolder or workspace
			Debris:AddItem(view, 0.4)
		end
	end
	local conn
	conn = t.KeyframeReached:Connect(function(name)
		local key = string.lower(name)
		if key == "hitboxon" or key == "stop" then
			conn:Disconnect()
			land()
		end
	end)
	task.delay(t.Length * 0.5, land)
end

local equipId = 0
function Blade.equip()
	if Blade.equipped or not anim then
		return
	end
	equipId += 1
	local id = equipId
	Blade.equipped, Blade.ready = true, false
	Blade.swinging = false
	local idle = track("EB.Idle")
	if idle then
		idle:Play(Settings.EquipFade)
	end
	local equip = track("EB.Equip")
	if equip then
		playFromStart(equip, Settings.EquipFade)
	end
	task.delay(Settings.EquipTime, function()
		if equipId == id then
			Blade.ready = true
		end
	end)
	setBlade(false, true)
	local equipContext = {}
	bladeOffOwner = equipContext
	if not Settings.StayOpen then
		playSound(soundIn(EBSounds, "BladeOff"), U.parts.HumanoidRootPart)
	end
	playSound(soundIn(EBSounds, "Equip"), U.parts.HumanoidRootPart)
	local function stillEquipping()
		return equipId == id and Blade.equipped
	end
	if equip then
		EBKeyframeEvents.Watch(equip, "Equip", Effects, stillEquipping, equipContext, { On = Settings.IgniteDelay })
	else
		task.delay(Settings.IgniteDelay, function()
			if stillEquipping() then
				setBlade(true)
			end
		end)
	end
	lastActive = os.clock()
end

function Blade.unequip()
	if not Blade.equipped then
		return
	end
	equipId += 1
	Blade.attackId += 1
	Blade.parryId += 1
	stopHitbox()
	setTrails(false)
	breakIdlePose(0.1)
	setBlade(false, true)
	Blade.equipped, Blade.ready, Blade.swinging = false, false, false
	U.model:SetAttribute("CWParrying", nil)
	playSound(soundIn(EBSounds, "Unequip"), U.parts.HumanoidRootPart)
	for _, key in ipairs({ "EB.Idle", "EB.IdlePose", "EB.IdlePoseTransition", "EB.Equip", "EB.Slash1", "EB.Slash2", "EB.Slash3", "EB.Parry", "EB.Flourish", "EB.Finish", "EB.GKAttacker" }) do
		local t = anim and anim.Tracks[key]
		if t then
			t:Stop(Settings.UnequipFade)
		end
	end
	if Blade.executing then
		Effects.ExecutionEnd({ execution = Blade.executing })
	end
end

function Blade.toggle()
	if Blade.equipped then
		Blade.unequip()
	else
		Blade.equip()
	end
end

function Blade.idleWatch(moving, airborne)
	if not Blade.equipped then
		return
	end
	if moving or airborne or Blade.swinging or not Blade.ready or Blade.busyNow() or U.model:GetAttribute("CWParrying") == true or Blade.dashing or Blade.sliding then
		lastActive = os.clock()
		if idleState ~= "none" then
			breakIdlePose(0.25)
		end
	elseif idleState == "none" and os.clock() - lastActive >= Settings.IdlePoseDelay then
		enterIdlePose()
	end
end

function Blade.handleCFrame()
	local motor = Blade.motor
	local arm = U.parts["Right Arm"]
	if Blade.equipped and motor and arm then
		return arm.CFrame * motor.C0 * motor.C1:Inverse(), "Right Arm", motor.C0 * motor.C1:Inverse()
	end
	local torso = U.parts.Torso
	return torso.CFrame * Blade.holster, "Torso", Blade.holster
end

function Blade.place()
	if not Blade.handle then
		return
	end
	local cf = Blade.handleCFrame()
	Blade.handle.CFrame = cf
	if Blade.hitView then
		Blade.hitView.CFrame = cf * Blade.hitboxOffset
	end
	local holstered = not Blade.equipped
	if holstered ~= Blade.holstered then
		Blade.holstered = holstered
		for _, part in ipairs(bladeParts()) do
			if holstered and not Settings.StayOpen then
				hidePart(part)
			elseif bladeOn then
				unhidePart(part)
			end
		end
	end
end

function Blade.start()
	buildBlade()
	if not Blade.model then
		return false
	end
	local handlePart = Instance.new("Part")
	handlePart.Name = "Handle"
	handlePart.Size = Vector3.new(0.2, 0.2, 0.2)
	handlePart.Transparency = 1
	handlePart.Anchored = true
	handlePart.CanCollide = false
	handlePart.CanQuery = false
	handlePart.CanTouch = false
	handlePart.Parent = U.model
	local motor = Instance.new("Motor6D")
	motor.Name = "Handle"
	motor.Part0 = U.parts["Right Arm"]
	motor.Part1 = handlePart
	motor.Parent = U.parts["Right Arm"]
	Blade.motor, Blade.motorPart = motor, handlePart
	anim = EBAnimatorModule.new(U.model, nil, { AnyRig = true })
	Blade.anim = anim
	setupTracks()
	setBlade(false, true)
	if Settings.StayOpen then
		setIdleHum(true)
	end
	task.spawn(function()
		local list = {}
		for _, item in ipairs({ EBSounds, EBGeneral and EBGeneral:FindFirstChild("GeneralSounds"), Blade.model }) do
			if typeof(item) == "Instance" then
				list[#list + 1] = item
			end
		end
		for _, name in ipairs({ "BloodHitOverlay", "BasePartHitOverlay", "MeleeBasePartHitEffect" }) do
			local found = EBGeneral and EBGeneral:FindFirstChild(name, true)
			if found then
				list[#list + 1] = found
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
	Blade.holstered = nil
	showRealBlade(true)
	return anim ~= nil
end

function Blade.stop()
	Blade.unequip()
	stopHitbox()
	setIdleHum(false)
	if anim then
		anim:Destroy()
		anim = nil
	end
	if Blade.model then
		Blade.model:Destroy()
		Blade.model = nil
	end
	EBBladeModel = nil
	if Blade.motor then
		Blade.motor:Destroy()
	end
	if Blade.motorPart then
		Blade.motorPart:Destroy()
	end
	Blade.handle = nil
end

function Blade.applyLighter()
	EBFlags.lighter = Settings.Lighter
	local factor = Settings.Lighter and 0.75 or 1
	local roots = { EBFolder, EBGeneral, EBBladeTool, Blade.model }
	for _, root in ipairs(roots) do
		if typeof(root) == "Instance" then
			for _, item in ipairs(root:GetDescendants()) do
				if item:IsA("ParticleEmitter") then
					local rate = item:GetAttribute("EBRate0")
					if rate == nil then
						rate = item.Rate
						item:SetAttribute("EBRate0", rate)
					end
					item.Rate = rate * factor
					local count = item:GetAttribute("EBEmit0")
					if count == nil then
						count = item:GetAttribute("EmitCount")
						if count then
							item:SetAttribute("EBEmit0", count)
						end
					end
					if type(count) == "number" then
						item:SetAttribute("EmitCount", math.max(1, math.floor(count * factor + 0.5)))
					end
				end
			end
		end
	end
end

Blade.Effects = Effects
Blade.track = track
Blade.playFromStart = playFromStart
Blade.setTrails = setTrails
Blade.setBlade = setBlade
Blade.showRealBlade = showRealBlade
function Blade.clearCooldowns()
	stompReadyAt = 0
	if U.model:GetAttribute("CWParrying") ~= true then
		Blade.parryReady = true
	end
	for _, id in ipairs({ "BallSlam", "BallShot", "ThunderStrikes", "ZigZag" }) do
		U.model:SetAttribute("CWEBSkillEnds_" .. id, nil)
	end
end
function Blade.setStayOpen(on)
	Settings.StayOpen = on == true
	if Settings.StayOpen then
		bladeOffOwner = nil
		setBlade(true, true)
		for _, part in ipairs(bladeParts()) do
			unhidePart(part)
		end
	elseif not Blade.equipped then
		setBlade(false, true)
		for _, part in ipairs(bladeParts()) do
			hidePart(part)
		end
	end
end
Blade.fovKick = fovKick
Blade.soundIn = soundIn
Blade.playSound = playSound
Blade.groundCFrame = groundCFrame
Blade.rayParams = rayParams
Blade.emitObject = emitObject
Blade.Settings = Settings
Blade.isBladeOn = function()
	return bladeOn
end

local EBSkillsServer = (function()
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = EBRunService

	local KeyframeEvents = EBKeyframeEvents

	local Skills = {}

	local Cooldown = 10
	local DamageTakenMultiplier = 0.1
	local DamageTakenMultipliers = { ZigZag = 0 }
	local ProtectionLinger = 1
	local lingering = {}
	local FinalStrikeLead = 0.4
	local AllParts = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

	local Definitions = {
		ZigZag = {
			minHold = 0.5,
			maxHold = 15,
			maxZigZags = 8,
			zigZagDamage = 150,
			jumpRadius = 50,
			jumpPressure = 80,
			jumpMaxDamage = 250,
			wallRadius = 50,
			wallPressure = 80,
			wallMaxDamage = 250,
			pullOutRadius = 6,
			pullOutPressure = 80,
			pullOutMaxDamage = 250,
			sweepRadius = 8,
			sweepGap = 0.1,
			animations = {
				{ "StartAnim", "Start", false, 4, 0.2 },
				{ "JumpAnim", "Jump", false, 5, 0.2 },
				{ "WallHitAnim", "WallHit", false, 5, 0.2 },
			},
		},
		ThunderStrikes = {
			minHold = 1,
			maxHold = 10,
			maxShots = 8,
			maxDistance = 250,
			firstStrike = 0.6,
			strikeGap = 0.5,
			endWait = 0.66,
			blastRadius = 30,
			blastPressure = 80,
			maxDamage = 250,
			animations = {
				{ "IdleAnim", "Idle", true, 3, 0.25 },
				{ "StartAnim", "Start", false, 4, 0.2 },
				{ "ShootAnim", "Shoot", false, 5, 0.2 },
				{ "EndAnim", "End", false, 6, 0.2 },
			},
		},
		BallSlam = {
			ballSeconds = 0.25,
			slamSeconds = 1.5,
			thunderWait = 0.5,
			pullOutWait = 0.64,
			endWait = 1.5,
			blastRadius = 50,
			blastPressure = 80,
			maxDamage = 250,
			pullOutRadius = 6,
			pullOutPressure = 80,
			pullOutMaxDamage = 50,
			thunderCount = 8,
			thunderRadius = 30,
			thunderPressure = 80,
			thunderMaxDamage = 150,
			thunderDelay = 0.5,
			thunderGap = 0.25,
			animations = {
				{ "SlamAnim", "Slam", false, 5, 0.3 },
			},
		},

		BallShot = {
			minHold = 1,
			maxHold = 15,
			chargeSeconds = 0.6,
			maxDistance = 450,
			ballSpeed = 285,
			blastRadius = 50,
			blastPressure = 80,
			maxDamage = 250,
			thunderCount = 5,
			thunderRadius = 30,
			thunderPressure = 80,
			thunderMaxDamage = 150,
			thunderDelay = 0.5,
			thunderGap = 0.25,
			animations = {
				{ "IdleAnim", "Idle", true, 3, 0.2 },
				{ "StartAnim", "Start", false, 4, 0.2 },
				{ "ShootAnim", "Shoot", false, 5, 0.3 },
			},
		},
	}

	local function effect(kind, ...)
		EBFire("SkillEffectEvent", kind, ...)
	end

	local function loadTracks(context, id)
		local controller = context.Controller()
		local folder = true
		if not controller then
			return nil
		end
		if not folder then
			return nil
		end
		local tracks = {}
		for _, spec in Definitions[id].animations do
			local sequence = DATA.anims[id .. "." .. spec[1]]
			if sequence then
				local track = controller.Animator:AddSequence(sequence, id .. "." .. spec[2])
				track.Looped = spec[3]
				track.Priority = spec[4]
				track.EndFade = spec[5]
				tracks[spec[2]] = track
			end
		end
		return tracks, controller
	end

	local function reduceDamage()
		return function() end
	end

	function Skills.End(context)
		local state = context.State
		if not state then
			return
		end
		context.State = nil
		if state.stopReduction then
			local stop = state.stopReduction
			local protectedCharacter = context.Character()
			if not protectedCharacter then
				stop()
			else
				lingering[protectedCharacter] = stop
				task.delay(ProtectionLinger, function()
					if lingering[protectedCharacter] == stop then
						lingering[protectedCharacter] = nil
						stop()
						if protectedCharacter and protectedCharacter:GetAttribute("CWEBSkillBusy") ~= true then
							protectedCharacter:SetAttribute("CWEBSkillProtected", nil)
						end
					end
				end)
			end
		end
		local character = context.Character()
		if character then
			character:SetAttribute("CWEBSkillBusy", nil)
			character:SetAttribute("CWEBSkillUsing", nil)
			character:SetAttribute("CWHeadLookDisabled", nil)
			effect("ballEnd", character)
			if state.id == "BallSlam" or state.id == "ThunderStrikes" then
				task.delay(10, function()
					effect("thunderEnd", character)
				end)
			end
		end
		local owner = context.Owner()
		if owner then
			owner:SetAttribute("CWEBSkillEnds_" .. state.id, workspace:GetServerTimeNow() + (EBFlags.noCooldown and 0 or Cooldown))
		end
		if state.noCollide then
			state.noCollide:Destroy()
		end
		if state.sweep then
			state.sweep:Disconnect()
			state.sweep = nil
		end
		if state.id == "ZigZag" and character then
			effect("zzEnd", character)
		end
		if state.collide then
			for part, value in state.collide do
				if part.Parent then
					part.CanCollide = value
				end
			end
		end
		if not state.fired then
			context.Trails(false)
		end

		local tracks, controller = state.tracks, state.controller
		if tracks then
			if tracks.Idle then
				tracks.Idle:Stop(0.25)
			end
			if tracks.Start then
				tracks.Start:Stop(0.25)
			end
			if tracks.Slam then
				tracks.Slam:Stop(0.25)
			end
			if tracks.End then
				tracks.End:Stop(0.25)
			end
			if tracks.Jump then
				tracks.Jump:Stop(0.25)
			end
			if tracks.WallHit then
				tracks.WallHit:Stop(0.25)
			end
			local given = false
			local function giveBack()
				if given then
					return
				end
				given = true
				if controller and controller.Alive ~= false and context.Controller() == controller then
					context.SetOwned(controller, context.Owned)
				end
			end
			if state.fired and tracks.Shoot and tracks.Shoot.IsPlaying then
				tracks.Shoot.Completed:Once(giveBack)
				task.delay(4, giveBack)
			else
				if tracks.Shoot then
					tracks.Shoot:Stop(0.25)
				end
				giveBack()
			end
		end
	end

	function Skills.Start(context, id)
		local definition = if type(id) == "string" then Definitions[id] else nil
		local character, humanoid = context.Character(), context.Humanoid()
		if not definition or context.State or not context.Ready() or not character or not humanoid or humanoid.Health <= 0 then
			return
		end
		if character:GetAttribute("CWDowned") == true or character:GetAttribute("CWRagdolled") == true or character:GetAttribute("CWExecuting") == true or character:GetAttribute("CWAfterParryStunned") == true or character:GetAttribute("CWParrying") == true then
			return
		end
		local owner = context.Owner()
		if owner and (owner:GetAttribute("CWEBSkillEnds_" .. id) or 0) > workspace:GetServerTimeNow() then
			return
		end
		local state = { id = id, startedAt = os.clock(), fired = false }
		context.State = state
		if context.LightBlade then
			context.LightBlade()
		end
		character:SetAttribute("CWEBSkillBusy", true)
		character:SetAttribute("CWEBSkillUsing", id)
		character:SetAttribute("CWHeadLookDisabled", true)
		if lingering[character] then
			local stop = lingering[character]
			lingering[character] = nil
			stop()
		end
		state.stopReduction = reduceDamage(character, humanoid, id)
		character:SetAttribute("CWEBSkillProtected", true)

		state.collide = {}
		if id ~= "BallSlam" and id ~= "ZigZag" then
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") then
					state.collide[part] = part.CanCollide
					part.CanCollide = false
				end
			end
		end

		task.delay(0.1, function()
			if context.State == state and context.Character() == character then
				context.Trails(true)
			end
		end)

		if id == "BallSlam" then
			Skills.StartSlam(context, state, definition)
			return
		end
		if id == "ThunderStrikes" then
			Skills.StartThunder(context, state, definition)
			return
		end
		if id == "ZigZag" then
			Skills.StartZigZag(context, state, definition)
			return
		end

		local tracks, controller = loadTracks(context, id)
		state.tracks, state.controller = tracks, controller
		local function stillGoing()
			return context.State == state and context.Character() == character
		end
		local effects
		effects = {
			BodyWind = function()
				if stillGoing() then
					effect("ballBodyWind", character)
				end
			end,
			CreateBall = function()
				if stillGoing() then
					effect("ballStart", character)
				end
			end,
			TrailsOff = function() end,
			HitboxOff = function() end,
			BladeRestore = function() end,
		}
		state.effects = effects
		if tracks and controller then
			context.SetOwned(controller, AllParts)
			if tracks.Idle then
				tracks.Idle:Play(0.1)
				KeyframeEvents.Watch(tracks.Idle, "BallShotIdle", effects, stillGoing, {})
			end
			if tracks.Start then
				tracks.Start:Play(0.1)
				KeyframeEvents.Watch(tracks.Start, "BallShotStart", effects, stillGoing, {})
			end
		end
		task.delay(definition.chargeSeconds, effects.CreateBall)

		effect("ballPreStart", character)
		task.delay(definition.maxHold + 3, function()
			if context.State == state then
				Skills.End(context)
			end
		end)
	end

	function Skills.Fire(context, origin, direction)
		local state = context.State
		local definition = state and Definitions[state.id]
		local character, hrp = context.Character(), context.Hrp()
		if not state or state.id ~= "BallShot" or state.fired or not character or not hrp or typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
			return
		end
		if os.clock() - state.startedAt < definition.minHold - 0.3 then
			return
		end
		state.fired = true
		if (origin - hrp.Position).Magnitude > 30 then
			origin = hrp.Position + Vector3.new(0, 3, 0)
		end
		direction = if direction.Magnitude > 0.01 then direction.Unit else hrp.CFrame.LookVector

		local tracks = state.tracks
		if tracks then
			if tracks.Idle then
				tracks.Idle:Stop(0.25)
			end
			if tracks.Start then
				tracks.Start:Stop(0.25)
			end
			if tracks.Shoot then
				tracks.Shoot:Play(0.1)
				KeyframeEvents.Watch(tracks.Shoot, "BallShotShoot", state.effects, function()
					return context.State == state or state.fired
				end, {})
			end
		end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		params.IgnoreWater = false
		local hit = workspace:Raycast(origin, direction * definition.maxDistance, params)
		local hitPosition = if hit then hit.Position else origin + direction * definition.maxDistance
		local normal = if hit then hit.Normal else Vector3.new(0, 1, 0)
		local distance = (hitPosition - origin).Magnitude
		local flight = distance / definition.ballSpeed

		local floor = nil
		local torso, humanoid = character:FindFirstChild("Torso"), context.Humanoid()
		if torso and humanoid then
			local ignore = { character }
			for _, tagged in CollectionService:GetTagged("RANGED_CASTER_IGNORE_LIST") do
				table.insert(ignore, tagged)
			end
			local floorParams = RaycastParams.new()
			floorParams.FilterType = Enum.RaycastFilterType.Exclude
			floorParams.FilterDescendantsInstances = ignore
			floorParams.IgnoreWater = true
			floorParams.RespectCanCollide = true
			floor = workspace:Raycast(torso.Position, Vector3.new(0, -torso.Size.Y / 2 - 12 - 2 - humanoid.HipHeight, 0), floorParams)
		end
		local floorCFrame = nil
		if floor then
			floorCFrame = CFrame.fromMatrix(floor.Position, hrp.CFrame.LookVector:Cross(floor.Normal), floor.Normal)
		end
		effect("ballShot", character, origin, direction, distance, floorCFrame)

		local blastCFrame = if hit then CFrame.lookAt(hitPosition, hitPosition + normal) * CFrame.Angles(-math.pi / 2, 0, 0) else CFrame.lookAt(hitPosition, hitPosition + direction)
		task.delay(flight, function()
			if not character.Parent then
				return
			end
			effect("ballExplosion", character, blastCFrame, definition.blastRadius, definition.blastPressure)
			if context.Character() == character then
				context.Trails(false)
				context.Hurt(hitPosition, definition.blastRadius, definition.maxDamage, nil, "ballShot", definition.blastPressure)
			end

			effect("thunderPreStart", character)
			task.wait(0.5)
			local order = {}
			for index = 1, definition.thunderCount do
				table.insert(order, index)
			end
			for index = #order, 2, -1 do
				local other = math.random(index)
				order[index], order[other] = order[other], order[index]
			end
			for index = 1, definition.thunderCount do
				local ring = definition.blastRadius + math.random() * 20
				local angle = order[index] / definition.thunderCount * math.pi * 2
				local top = hitPosition + Vector3.new(math.cos(angle) * ring, 25, math.sin(angle) * ring)
				local down = workspace:Raycast(top, Vector3.new(0, -50, 0), params)
				local position = if down then down.Position else top + Vector3.new(0, -50, 0)
				local strikeCFrame = if down then CFrame.lookAt(position, position + down.Normal) * CFrame.Angles(-math.pi / 2, 0, 0) else CFrame.new(position)
				effect("thunder", character, strikeCFrame, definition.thunderRadius, definition.thunderPressure, definition.thunderDelay)
				task.delay(definition.thunderDelay, function()
					if character.Parent and context.Character() == character then
						context.Hurt(position, definition.thunderRadius, definition.thunderMaxDamage, nil, "thunderStrike", definition.thunderPressure)
					end
				end)
				task.wait(definition.thunderGap)
			end
			task.delay(10, function()
				effect("thunderEnd", character)
			end)
		end)
	end

	local function slamRaycastParams()
		local ignore = CollectionService:GetTagged("RANGED_CASTER_IGNORE_LIST")
		for _, other in EBHumanoidModels() do
			table.insert(ignore, other)
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.IgnoreWater = false
		params.RespectCanCollide = false
		return params
	end

	local function raycastForSlam(standing, params)
		local up, look, right = standing.UpVector, standing.LookVector, standing.RightVector
		local origin = standing.Position + up * 2 + look * 5
		local direction = -up * 8
		local result = workspace:Raycast(origin, direction, params)
		if not result then
			local under = workspace:Raycast(standing.Position, -up * 10, params)
			if under then
				up = under.Normal
				look = up:Cross(standing.RightVector)
				right = up:Cross(-standing.LookVector)
			end
			origin = standing.Position + up * 2 + look * 5
			direction = -up * 8
			result = workspace:Raycast(origin, direction, params)
		end
		if result then
			return CFrame.fromMatrix(result.Position, look:Cross(result.Normal), result.Normal), params
		end
		return CFrame.fromMatrix(origin + direction, right, up), params
	end

	local function floorUnder(character, humanoid)
		local leg = character:FindFirstChild("Right Leg") or character:FindFirstChild("Torso")
		if not leg or not humanoid then
			return nil
		end
		local ignore = CollectionService:GetTagged("RANGED_CASTER_IGNORE_LIST")
		table.insert(ignore, character)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.IgnoreWater = true
		params.RespectCanCollide = true
		local result = workspace:Raycast(leg.Position, Vector3.new(0, -leg.Size.Y / 2 - 4 - 2 - humanoid.HipHeight, 0), params)
		if not result then
			return nil
		end
		return CFrame.lookAt(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
	end

	local function rayCFrame(origin, direction, result)
		if result then
			return CFrame.lookAt(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
		end
		return CFrame.new(origin + direction)
	end

	function Skills.StartSlam(context, state, definition)
		local character, humanoid = context.Character(), context.Humanoid()
		local function stillGoing()
			return context.State == state and context.Character() == character
		end

		local noCollide = Instance.new("Folder")
		noCollide.Name = "CWEBSlamNoCollide"
		local others = EBHumanoidModels()
		for _, mine in character:GetChildren() do
			if mine:IsA("BasePart") then
				for _, other in others do
					if other and other ~= character then
						for _, theirs in other:GetChildren() do
							if theirs:IsA("BasePart") then
								local constraint = Instance.new("NoCollisionConstraint")
								constraint.Part0 = mine
								constraint.Part1 = theirs
								constraint.Parent = noCollide
							end
						end
					end
				end
			end
		end
		noCollide.Parent = character
		state.noCollide = noCollide

		local effects = {
			BodyWind = function()
				if stillGoing() then
					effect("slamBodyWind", character)
				end
			end,
			FootStep = function()
				if stillGoing() then
					local floor = floorUnder(character, humanoid)
					if floor then
						effect("slamFootStep", character, floor)
					end
				end
			end,
			TrailsOff = function() end,
			HitboxOff = function() end,
			BladeRestore = function() end,
		}
		state.effects = effects
		local tracks, controller = loadTracks(context, state.id)
		state.tracks, state.controller = tracks, controller
		if tracks and controller then
			context.SetOwned(controller, AllParts)
			if tracks.Slam then
				tracks.Slam:Play(0.1)
				KeyframeEvents.Watch(tracks.Slam, "BallSlam", effects, stillGoing, {})
			end
		end

		effect("slamPreStart", character)
		task.delay(definition.ballSeconds, function()
			if stillGoing() then
				effect("ballStart", character)
			end
		end)

		task.delay(definition.slamSeconds, function()
			if not stillGoing() then
				return
			end
			local hrp = context.Hrp()
			if not hrp then
				return
			end
			local params = slamRaycastParams()
			local slam = raycastForSlam(hrp.CFrame, params)
			effect("slamExplosion", character, slam, definition.blastRadius, definition.blastPressure)
			context.Trails(false)
			context.Hurt(slam.Position, definition.blastRadius, definition.maxDamage, nil, "ballSlam", definition.blastPressure)

			effect("thunderPreStart", character)
			task.spawn(function()
				task.wait(definition.thunderWait)
				local order = {}
				for index = 1, definition.thunderCount do
					table.insert(order, index)
				end
				for index = #order, 2, -1 do
					local other = math.random(index)
					order[index], order[other] = order[other], order[index]
				end
				for index = 1, definition.thunderCount do
					local ring = Random.new():NextNumber(definition.blastRadius, definition.blastRadius + 30)
					local angle = order[index] / definition.thunderCount * math.pi * 2
					local top = slam.Position + Vector3.new(math.cos(angle) * ring, 25, math.sin(angle) * ring)
					local drop = Vector3.new(0, -50, 0)
					local strike = rayCFrame(top, drop, workspace:Raycast(top, drop, params))
					effect("thunder", character, strike, definition.thunderRadius, definition.thunderPressure, definition.thunderDelay)
					task.delay(definition.thunderDelay, function()
						if character.Parent and context.Character() == character then
							context.Hurt(strike.Position, definition.thunderRadius, definition.thunderMaxDamage, nil, "thunderStrike", definition.thunderPressure)
						end
					end)
					task.wait(definition.thunderGap)
				end
			end)

			task.delay(definition.pullOutWait, function()
				if not stillGoing() then
					return
				end
				local standing = context.Hrp()
				if not standing then
					return
				end
				local pullOut = raycastForSlam(standing.CFrame, params)
				effect("slamPullOut", character, pullOut, definition.pullOutRadius, definition.pullOutPressure)
				context.Hurt(pullOut.Position, definition.pullOutRadius, definition.pullOutMaxDamage, nil, "pullOut", definition.pullOutPressure)
			end)

			task.delay(definition.endWait, function()
				if stillGoing() then
					Skills.End(context)
				end
			end)
		end)

		task.delay(definition.slamSeconds + definition.endWait + 3, function()
			if context.State == state then
				Skills.End(context)
			end
		end)
	end

	function Skills.StartThunder(context, state, definition)
		local character, humanoid = context.Character(), context.Humanoid()
		local function stillGoing()
			return context.State == state and context.Character() == character
		end
		state.strikes = 0
		state.lastStrike = 0
		state.released = false

		local effects = {
			FootStep = function()
				if stillGoing() then
					local floor = floorUnder(character, humanoid)
					if floor then
						effect("thunderFootStep", character, floor)
					end
				end
			end,
			TrailsOff = function() end,
			HitboxOff = function() end,
			BladeRestore = function() end,
		}
		state.effects = effects
		local tracks, controller = loadTracks(context, state.id)
		state.tracks, state.controller = tracks, controller
		if tracks and controller then
			context.SetOwned(controller, AllParts)
			if tracks.Idle then
				tracks.Idle:Play(0.1)
			end
			if tracks.Start then
				tracks.Start:Play(0.1)
				KeyframeEvents.Watch(tracks.Start, "ThunderStrikesStart", effects, stillGoing, {})
			end
		end
		effect("thunderPreStart", character, true)

		task.delay(definition.maxHold + definition.endWait + 3, function()
			if context.State == state then
				Skills.End(context)
			end
		end)
	end

	function Skills.Strike(context, cframe, floorCFrame)
		local state = context.State
		local definition = state and Definitions[state.id]
		local character, hrp = context.Character(), context.Hrp()
		if not state or state.id ~= "ThunderStrikes" or state.released or not character or not hrp or typeof(cframe) ~= "CFrame" then
			return
		end
		local now = os.clock()
		if state.strikes >= definition.maxShots or now - state.startedAt < definition.firstStrike - 0.3 or now - state.lastStrike < definition.strikeGap - 0.15 then
			return
		end
		if (cframe.Position - hrp.Position).Magnitude > definition.maxDistance + 400 then
			return
		end
		state.strikes += 1
		state.lastStrike = now
		if typeof(floorCFrame) ~= "CFrame" then
			floorCFrame = nil
		end
		effect("thunder", character, cframe, definition.blastRadius, definition.blastPressure, nil, floorCFrame)
		context.Hurt(cframe.Position, definition.blastRadius, definition.maxDamage, nil, "thunderStrike", definition.blastPressure)
		local tracks = state.tracks
		if tracks and tracks.Shoot then
			tracks.Shoot:Stop(0)
			tracks.Shoot.TimePosition = 0
			tracks.Shoot:Play(0.05)
		end
	end

	function Skills.Release(context)
		local state = context.State
		if not state or state.id ~= "ThunderStrikes" or state.released then
			return
		end
		state.released = true
		if state.collide then
			for part, value in state.collide do
				if part.Parent then
					part.CanCollide = value
				end
			end
			state.collide = nil
		end
		local definition = Definitions[state.id]
		local tracks = state.tracks
		local wait = 0
		local final = false
		if tracks then
			if tracks.Idle then
				tracks.Idle:Stop(0.25)
			end
			if tracks.Shoot then
				if state.strikes >= definition.maxShots and tracks.Shoot.IsPlaying then
					final = true
					local speed = math.max(tracks.Shoot.Speed, 0.01)
					wait = math.max(FinalStrikeLead - tracks.Shoot.TimePosition / speed, 0)
				else
					tracks.Shoot:Stop(0.2)
				end
			end
			if tracks.End then
				if wait > 0 then
					task.delay(wait, function()
						if context.State == state then
							tracks.End:Play(0.1)
						end
					end)
				else
					tracks.End:Play(0.1)
				end
			end
		end
		if final then
			local endLength = if tracks and tracks.End then tracks.End.Length / math.max(tracks.End.Speed, 0.01) else definition.endWait
			state.endAt = os.clock() + wait + endLength
			task.delay(wait + endLength, function()
				if context.State == state then
					Skills.End(context)
				end
			end)
			return
		end
		state.endAt = os.clock() + wait + definition.endWait
		task.delay(wait + definition.endWait + 0.5, function()
			if context.State == state then
				Skills.End(context)
			end
		end)
	end

	function Skills.EndWhenDue(context)
		local state = context.State
		if state and state.endAt and os.clock() < state.endAt - 0.05 then
			task.delay(state.endAt - os.clock(), function()
				if context.State == state then
					Skills.End(context)
				end
			end)
		else
			Skills.End(context)
		end
	end

	local function noCollideFolder(character)
		local folder = Instance.new("Folder")
		folder.Name = "CWEBZigZagNoCollide"
		local others = EBHumanoidModels()
		for _, mine in character:GetChildren() do
			if mine:IsA("BasePart") then
				for _, other in others do
					if other and other ~= character then
						for _, theirs in other:GetChildren() do
							if theirs:IsA("BasePart") then
								local constraint = Instance.new("NoCollisionConstraint")
								constraint.Part0 = mine
								constraint.Part1 = theirs
								constraint.Parent = folder
							end
						end
					end
				end
			end
		end
		folder.Parent = character
		return folder
	end

	local function floorUnderTorso(character, humanoid)
		local torso = character:FindFirstChild("Torso")
		if not torso or not humanoid then
			return nil
		end
		local ignore = CollectionService:GetTagged("RANGED_CASTER_IGNORE_LIST")
		table.insert(ignore, character)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.IgnoreWater = true
		params.RespectCanCollide = true
		local result = workspace:Raycast(torso.Position, Vector3.new(0, -torso.Size.Y / 2 - 4 - 2 - humanoid.HipHeight, 0), params)
		if not result then
			return nil
		end
		return CFrame.lookAt(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
	end

	function Skills.StartZigZag(context, state, definition)
		local character, humanoid = context.Character(), context.Humanoid()
		local function stillGoing()
			return context.State == state and context.Character() == character
		end
		state.phase = "hold"
		state.steps = 0
		state.lastStep = 0
		state.hit = {}
		state.noCollide = noCollideFolder(character)

		local effects = {
			Crouch = function()
				if stillGoing() then
					effect("zzCrouch", character, floorUnderTorso(character, humanoid))
				end
			end,
			TrailsOff = function() end,
			HitboxOff = function() end,
			BladeRestore = function() end,
		}
		state.effects = effects
		local tracks, controller = loadTracks(context, state.id)
		state.tracks, state.controller = tracks, controller
		if tracks and controller then
			context.SetOwned(controller, AllParts)
			if tracks.Start then
				tracks.Start:Play(0.1)
				KeyframeEvents.Watch(tracks.Start, "ZigZagStart", effects, stillGoing, {})
			end
		end
		effect("zzPreStart", character)

		task.delay(definition.maxHold + 8, function()
			if context.State == state then
				Skills.End(context)
			end
		end)
	end

	local function isCFrame(value)
		return typeof(value) == "CFrame"
	end

	function Skills.Zig(context, goal, first, second)
		local state = context.State
		local definition = state and Definitions[state.id]
		local character, hrp = context.Character(), context.Hrp()
		if not state or state.id ~= "ZigZag" or not character or not hrp then
			return
		end
		local tracks = state.tracks

		if goal == "ZigStart" then
			if state.phase ~= "hold" then
				return
			end
			state.phase = "dash"
			effect("zzStart", character, if isCFrame(first) then first else nil)
			local last = 0
			state.sweep = RunService.Heartbeat:Connect(function()
				if os.clock() - last < definition.sweepGap or context.State ~= state or not hrp.Parent then
					return
				end
				last = os.clock()
				for _, part in workspace:GetPartBoundsInRadius(hrp.Position, definition.sweepRadius) do
					local model = part:FindFirstAncestorOfClass("Model")
					local humanoid = model and model:FindFirstChildOfClass("Humanoid")
					if model and humanoid and model ~= character and humanoid.Health > 0 and not state.hit[model] then
						state.hit[model] = true
						local torso = model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart")
						if torso then
							context.Hurt(torso.Position, 2, definition.zigZagDamage, nil, "zigZag", nil)
							if context.HitSound then
								context.HitSound(torso)
							end
						end
					end
				end
			end)
		elseif goal == "ZigStep" then
			local now = os.clock()
			if state.phase ~= "dash" or state.steps >= definition.maxZigZags or now - state.lastStep < 0.15 then
				return
			end
			state.steps += 1
			state.lastStep = now
			effect("zzZigZag", character, first == true, second == true)
		elseif goal == "ZigWall" then
			if state.phase ~= "dash" or type(first) ~= "table" or not isCFrame(first.cframe) then
				return
			end
			state.phase = "wall"
			if state.sweep then
				state.sweep:Disconnect()
				state.sweep = nil
			end
			local floor = if isCFrame(first.floor) then first.floor else nil
			effect("zzWall", character, first.cframe, first.water == true, definition.wallRadius, definition.wallPressure, floor)
			context.Hurt(first.cframe.Position, definition.wallRadius, definition.wallMaxDamage, nil, "zigZagWall", definition.wallPressure)
			if tracks and tracks.WallHit then
				tracks.WallHit:Play(0.1)
			end
		elseif goal == "ZigJump" then
			if state.phase ~= "dash" then
				return
			end
			state.phase = "jump"
			if state.sweep then
				state.sweep:Disconnect()
				state.sweep = nil
			end
			effect("zzJumpPreStart", character)
			if tracks and tracks.Jump then
				tracks.Jump:Play(0.1)
			end
			local function stillJumping()
				return context.State == state and state.phase == "jump" and context.Character() == character
			end
			task.delay(0.15, function()
				if stillJumping() then
					context.Trails(true)
					effect("zzJumpStart", character)
				end
			end)
			task.delay(0.7166, function()
				if stillJumping() then
					effect("zzJumpPreEnd", character)
				end
			end)
			task.delay(0.95, function()
				if stillJumping() then
					effect("zzJumpEnd", character)
				end
			end)
		elseif goal == "ZigJumpExplode" then
			if state.phase ~= "jump" or state.exploded or type(first) ~= "table" or not isCFrame(first.cframe) then
				return
			end
			state.exploded = true
			local early = first.early == true
			if early and tracks then
				if tracks.Jump then
					tracks.Jump:Stop(0)
				end
				if tracks.WallHit then
					tracks.WallHit:Play(0.05)
				end
			end
			effect("zzJumpExplode", character, first.cframe, early, definition.jumpRadius, definition.jumpPressure)
			context.Trails(false)
			context.Hurt(first.cframe.Position, definition.jumpRadius, definition.jumpMaxDamage, nil, "zigZagJump", definition.jumpPressure)
		elseif goal == "ZigPullOut" then
			if state.phase ~= "jump" or not state.exploded or not isCFrame(first) then
				return
			end
			effect("zzPullOut", character, first, definition.pullOutRadius, definition.pullOutPressure)
			context.Hurt(first.Position, definition.pullOutRadius, definition.pullOutMaxDamage, nil, "pullOut", definition.pullOutPressure)
		end
	end

	function Skills.Event(context, goal, first, second)
		if goal == "SkillStart" then
			Skills.Start(context, first)
		elseif goal == "SkillFire" then
			Skills.Fire(context, first, second)
		elseif type(goal) == "string" and string.sub(goal, 1, 3) == "Zig" then
			Skills.Zig(context, goal, first, second)
		elseif goal == "SkillStrike" then
			Skills.Strike(context, first, second)
		elseif goal == "SkillRelease" then
			Skills.Release(context)
		elseif goal == "SkillEnd" then
			Skills.EndWhenDue(context)
		else
			return false
		end
		return true
	end

	return Skills
end)()

local EBSkills = {}
do
	local controller = { Alive = true }
	local ctx = {
		State = nil,
		Owned = {},
	}
	function ctx.Character()
		return U.model
	end
	function ctx.Humanoid()
		return U.model:FindFirstChildOfClass("Humanoid")
	end
	function ctx.Hrp()
		return U.parts.HumanoidRootPart
	end
	function ctx.Controller()
		controller.Animator = Blade.anim
		return Blade.anim and controller or nil
	end
	function ctx.SetOwned() end
	function ctx.Trails(on)
		Blade.setTrails(on)
	end
	function ctx.LightBlade()
		if not Blade.isBladeOn() then
			Blade.Effects.BladeOn()
		end
	end
	function ctx.Ready()
		return Blade.equipped and Blade.ready and Blade.frozen == 0
	end
	function ctx.Owner()
		return U.model
	end
	function ctx.Hurt(position, radius, maxDamage)
		Blade.explosionGore(position, radius, maxDamage)
	end
	function ctx.HitSound(part)
		Blade.playSound(Blade.soundIn(EBSounds, "Hits"), part)
	end
	EBSkills.context = ctx

	local Defs = {
		BallShot = { minHold = 1, maxHold = 15, maxDistance = 450 },
		BallSlam = {},
		ThunderStrikes = { minHold = 1, maxHold = 10, maxDistance = 250, firstStrike = 0.6, strikeGap = 0.5 },
		ZigZag = { minHold = 0.5, maxHold = 15, maxZigZags = 8, dashSpeed = 70, stepGap = 0.25 },
	}
	local run = nil
	local NAMES = { BallShot = "Ball Shot", BallSlam = "Ball Slam", ThunderStrikes = "Thunder Strikes", ZigZag = "Zig Zag" }
	local HOLD = { BallShot = true, ThunderStrikes = true, ZigZag = true }
	local saidAt = 0
	local function tell(text)
		if os.clock() - saidAt < 1 then
			return
		end
		saidAt = os.clock()
		U.K.say(text, "info", 2)
	end

	local function aim(maxDistance)
		local camera = workspace.CurrentCamera
		local root = U.parts.HumanoidRootPart
		if not camera then
			return root.Position + root.CFrame.LookVector * 20, nil
		end
		local ray
		local ok = pcall(function()
			if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
				local size = camera.ViewportSize
				ray = camera:ViewportPointToRay(size.X * 0.5, size.Y * 0.4, 0)
			else
				local m = UserInputService:GetMouseLocation()
				ray = camera:ViewportPointToRay(m.X, m.Y, 0)
			end
		end)
		if not ok or not ray then
			return root.Position + root.CFrame.LookVector * 20, nil
		end
		local params = Blade.rayParams()
		local result = workspace:Raycast(ray.Origin, ray.Direction * (maxDistance or 500), params)
		if result then
			return result.Position, result
		end
		return ray.Origin + ray.Direction * (maxDistance or 500), nil
	end

	local function floorUnder()
		local torso = U.parts.Torso
		local params = Blade.rayParams()
		params.RespectCanCollide = true
		local result = workspace:Raycast(torso.Position, Vector3.new(0, -torso.Size.Y / 2 - 6, 0), params)
		if not result then
			return nil
		end
		return CFrame.lookAt(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
	end

	local function event(goal, a, b)
		pcall(EBSkillsServer.Event, ctx, goal, a, b)
	end

	local function setHidden(on)
		local anim = Blade.anim
		if not anim then
			return
		end
		local want = on and CFrame.new(0, -60, 0) or nil
		if anim.RootOffset ~= want then
			anim.RootOffset = want
			anim._force = true
		end
		Blade.hiddenBody = on and true or nil
	end
	EBSkills.setHidden = setHidden

	local function finish()
		setHidden(false)
		if run then
			run.finished = true
		end
		run = nil
		U.model:SetAttribute("CWEBSkillSpeed", nil)
		U.model:SetAttribute("CWEBZigZagCamera", nil)
		U.model:SetAttribute("CWEBZigZagSlam", nil)
	end

	local function faceTowards(position)
		if not run then
			return
		end
		run.face = position
	end

	local function startBallShot()
		event("SkillStart", "BallShot")
		if not ctx.State then
			return finish()
		end
		run.face = true
	end

	local function releaseBallShot()
		local held = os.clock() - run.started
		local root = U.parts.HumanoidRootPart
		if held < Defs.BallShot.minHold then
			event("SkillEnd")
			return finish()
		end
		local target = aim(Defs.BallShot.maxDistance)
		local origin = root.Position + Vector3.new(0, 1.5, 0) + root.CFrame.LookVector * 2
		local direction = target - origin
		event("SkillFire", origin, direction.Magnitude > 0.1 and direction.Unit or root.CFrame.LookVector)
		local mine = run
		task.delay(0.75, function()
			if run == mine then
				event("SkillEnd")
				finish()
			end
		end)
	end

	local function startThunder()
		event("SkillStart", "ThunderStrikes")
		if not ctx.State then
			return finish()
		end
		run.face = true
		run.nextStrike = os.clock() + Defs.ThunderStrikes.firstStrike
	end

	local function releaseThunder()
		event("SkillRelease")
		local mine = run
		task.delay(1.5, function()
			if run == mine then
				finish()
			end
		end)
		run.released = true
	end

	local function startSlam()
		event("SkillStart", "BallSlam")
		if not ctx.State then
			return finish()
		end
		local mine = run
		task.delay(5, function()
			if run == mine then
				finish()
			end
		end)
	end

	local function flatCameraLook(root)
		local camera = workspace.CurrentCamera
		local look = camera and camera.CFrame.LookVector or root.CFrame.LookVector
		look = Vector3.new(look.X, 0, look.Z)
		if look.Magnitude < 0.01 then
			look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		end
		return look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	end

	local function zigFinishSoon(mine, seconds)
		task.delay(seconds, function()
			if run == mine then
				event("SkillEnd")
				finish()
			end
		end)
	end

	local function zigJump()
		if not run or run.phase ~= "dash" then
			return
		end
		run.phase = "jump"
		run.jumpAt = os.clock()
		setHidden(false)
		U.model:SetAttribute("CWEBSkillSpeed", 12)
		event("ZigJump")
	end

	local function zigExplode(early)
		if not run or run.exploded then
			return
		end
		run.exploded = true
		U.model:SetAttribute("CWEBSkillSpeed", nil)
		U.model:SetAttribute("CWEBZigZagSlam", true)
		local root = U.parts.HumanoidRootPart
		local params = Blade.rayParams()
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -16, 0), params)
		local cf = hit and (CFrame.lookAt(hit.Position, hit.Position + hit.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)) or (CFrame.new(root.Position) * CFrame.new(0, -16, 0))
		event("ZigJumpExplode", { cframe = cf, early = early == true })
		local mine = run
		if not early then
			task.delay(0.7, function()
				if run == mine then
					event("ZigPullOut", Blade.groundCFrame(U.parts.HumanoidRootPart.CFrame, 2))
				end
			end)
		end
		zigFinishSoon(mine, 1.45)
	end

	local function startZig()
		event("SkillStart", "ZigZag")
		if not ctx.State then
			return finish()
		end
		run.phase = "hold"
		local mine = run
		task.delay(0.433, function()
			if run ~= mine then
				return
			end
			run.phase = "dash"
			if Blade.Settings.ExecutionCamera then
				U.model:SetAttribute("CWEBZigZagCamera", true)
			end
			event("ZigStart", floorUnder())
			U.model:SetAttribute("CWEBSkillSpeed", 96)
			setHidden(true)
			run.flag = math.random(0, 1) == 0
			run.steps = 0
			run.lastStep = 0
		end)
	end

	local function releaseZig()
		run.keyUp = true
	end

	local release

	function EBSkills.key(id, state)
		if state == Enum.UserInputState.Begin then
			if run and run.id == id and run.tapped and not run.releasedKey then
				run.releasedKey = true
				release(id)
				return
			end
			if run then
				return
			end
			if not Blade.equipped then
				tell("Take the blade out first, press 1")
				return
			end
			if not ctx.Ready() then
				return
			end
			local ends = U.model:GetAttribute("CWEBSkillEnds_" .. id)
			local left = type(ends) == "number" and ends - workspace:GetServerTimeNow() or 0
			if left > 0 then
				tell((NAMES[id] or id) .. " is ready in " .. math.ceil(left) .. "s")
				return
			end
			run = { id = id, started = os.clock(), finished = false }
			Blade.markActive()
			if id == "BallShot" then
				startBallShot()
			elseif id == "ThunderStrikes" then
				startThunder()
			elseif id == "BallSlam" then
				startSlam()
			elseif id == "ZigZag" then
				startZig()
			end
		elseif state == Enum.UserInputState.End then
			if not run or run.id ~= id or run.releasedKey or run.tapped then
				return
			end
			if HOLD[id] and os.clock() - run.started < 0.3 then
				run.tapped = true
				tell("Tap " .. (id == "BallShot" and "Y" or id == "ThunderStrikes" and "B" or "V") .. " again to let go")
				return
			end
			run.releasedKey = true
			release(id)
		end
	end

	release = function(id)
		if id == "BallShot" then
			releaseBallShot()
		elseif id == "ThunderStrikes" then
			releaseThunder()
		elseif id == "ZigZag" then
			releaseZig()
		end
	end

	local function isCharacterPart(part)
		local model = part and part:FindFirstAncestorOfClass("Model")
		return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
	end

	local function updateZig(root)
		local def = Defs.ZigZag
		local now = os.clock()
		if run.phase == "dash" then
			local look = flatCameraLook(root)
			root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
			if now - run.lastStep >= def.stepGap then
				run.steps += 1
				event("ZigStep", run.flag, run.steps == 1)
				run.flag = not run.flag
				run.lastStep = now
				if run.steps >= def.maxZigZags then
					zigJump()
					return
				end
			end
			local wall = workspace:Raycast(root.Position + Vector3.new(0, 0.5, 0), look * 3, Blade.rayParams())
			if wall and wall.Normal:Dot(Vector3.new(0, 1, 0)) < 0.5 and not isCharacterPart(wall.Instance) then
				run.phase = "wall"
				setHidden(false)
				U.model:SetAttribute("CWEBSkillSpeed", nil)
				U.model:SetAttribute("CWEBZigZagSlam", true)
				local cf = CFrame.lookAt(wall.Position, wall.Position + wall.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
				event("ZigWall", { cframe = cf, water = wall.Material == Enum.Material.Water, floor = floorUnder() })
				run.knockFrom = now
				run.knockDir = -look
				zigFinishSoon(run, 1.5)
				return
			end
			if run.keyUp and now - run.started >= def.minHold then
				zigJump()
			end
		elseif run.phase == "wall" then
			local x = math.clamp((now - run.knockFrom) / 1.5, 0, 1)
			local speed = 18 * 4 * (1 - x) ^ 3 / 1.5
			U.state.extra = Vector3.new(run.knockDir.X * speed, 0, run.knockDir.Z * speed)
		elseif run.phase == "jump" then
			if not run.exploded and now - run.jumpAt >= 1.05 then
				zigExplode(false)
			end
		elseif run.phase == "hold" and run.keyUp and now - run.started > def.maxHold then
			event("SkillEnd")
			finish()
		end
	end

	function EBSkills.moving()
		return run ~= nil and run.id == "ZigZag" and run.phase == "wall"
	end

	function EBSkills.update(dt, hum, root)
		if not run then
			return
		end
		if not ctx.State and run.id ~= "BallShot" then
			finish()
			return
		end
		if run.face then
			local target = aim(500)
			local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
			if flat.Magnitude > 0.5 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
			end
		end
		if run.id == "ThunderStrikes" and not run.released then
			local def = Defs.ThunderStrikes
			if os.clock() >= run.nextStrike then
				run.nextStrike = os.clock() + def.strikeGap
				local position, result = aim(def.maxDistance)
				local cf
				if result then
					cf = CFrame.lookAt(result.Position, result.Position + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
				else
					cf = CFrame.new(position)
				end
				event("SkillStrike", cf, floorUnder())
			end
			if os.clock() - run.started > def.maxHold then
				releaseThunder()
			end
		elseif run.id == "BallShot" and not run.releasedKey and os.clock() - run.started > Defs.BallShot.maxHold then
			run.releasedKey = true
			releaseBallShot()
		elseif run.id == "ZigZag" then
			updateZig(root)
		end
	end

	function EBSkills.start() end

	function EBSkills.stop()
		if ctx.State then
			pcall(EBSkillsServer.End, ctx)
		end
		finish()
	end
end

local HatReanimator = U.HatReanimator
local ContextActions = U.ContextActions
local Util_CreateSwitch = U.Util_CreateSwitch

local Move = {
	WalkSpeed = 16,
	RunSpeed = 24,
	CrouchMultiplier = 0.55,
	DashSeconds = 0.35,
	DashEase = 0.1,
	DashMultiplier = 2.75,
	DashCooldown = 3,
	DashFov = 7.7,
	SlideStartSpeed = 50,
	SlideDeceleration = 40,
	SlideSlopeBoost = 5,
	SlideMinSpeed = 5,
	SlideCooldown = 1,
	SlideWalk = 1,
	SlideFovBase = 70,
	SlideFovExtra = 0.33,
	SlideFovSpeed = 24,
	SlideWallDistance = 3,
	SlideLinesSpeed = 42,
	runStartedAt = 0,
	lastDashAt = -1000,
	slideEndedAt = -1000,
	slideFov = 0,
	slideFovV = 0,
	slideFovT = 0,
	JumpPower = 50,
	sprint = false,
	crouch = false,
	current = nil,
	airTime = 0,
	ground = true,
	dashReadyAt = 0,
	dash = nil,
	slide = nil,
	CrouchHipDrop = -1.2,
	SlideHipDrop = -1.4,
	HipSpeed = 32,
	hipCrouch = 0,
	hipCrouchV = 0,
	hipSlide = 0,
	hipSlideV = 0,
	hipApplied = nil,
}

local function springStep(position, velocity, target, speed, dt)
	local offset = position - target
	local k = velocity + offset * speed
	local decay = math.exp(-speed * dt)
	return target + (offset + k * dt) * decay, (velocity - k * speed * dt) * decay
end

function Move.applyHip(value)
	if Blade.hiddenBody then
		Move.hipApplied = nil
		return
	end
	if Move.hipApplied ~= nil and math.abs(Move.hipApplied - value) < 1e-3 then
		return
	end
	Move.hipApplied = value
	local fd = U.K and U.K.fd
	if type(fd) == "table" and type(fd.setHipHeight) == "function" then
		pcall(fd.setHipHeight, value)
		return
	end
	local anim = Blade.anim
	if anim then
		local want = math.abs(value) > 1e-3 and CFrame.new(0, value, 0) or nil
		if anim.RootOffset ~= want then
			anim.RootOffset = want
			anim._force = true
		end
	end
end

function Move.hipStep(dt)
	dt = math.min(dt, 0.05)
	Move.hipCrouch, Move.hipCrouchV = springStep(Move.hipCrouch, Move.hipCrouchV, Move.crouch and Move.CrouchHipDrop or 0, Move.HipSpeed, dt)
	if not Move.slide then
		Move.hipSlide, Move.hipSlideV = 0, 0
	else
		Move.hipSlide, Move.hipSlideV = springStep(Move.hipSlide, Move.hipSlideV, Move.SlideHipDrop, Move.HipSpeed, dt)
	end
	if not Move.crouch and math.abs(Move.hipCrouch) < 0.001 and math.abs(Move.hipCrouchV) < 0.001 then
		Move.hipCrouch, Move.hipCrouchV = 0, 0
	end
	Move.applyHip(Move.hipCrouch + Move.hipSlide)
end

function Move.fovStep(dt)
	if Move.slideFov ~= 0 or Move.slideFovV ~= 0 or Move.slideFovT ~= 0 then
		local before = Move.slideFov
		Move.slideFov, Move.slideFovV = springStep(Move.slideFov, Move.slideFovV, Move.slideFovT, Move.SlideFovSpeed, math.min(dt, 0.05))
		if Move.slideFovT == 0 and math.abs(Move.slideFov) < 0.01 and math.abs(Move.slideFovV) < 0.01 then
			Move.slideFov, Move.slideFovV = 0, 0
		end
		local camera = workspace.CurrentCamera
		if camera then
			camera.FieldOfView += Move.slideFov - before
		end
	end
end

function Move.dropSlideFov()
	local camera = workspace.CurrentCamera
	if camera and Move.slideFov ~= 0 then
		camera.FieldOfView -= Move.slideFov
	end
	Move.slideFov, Move.slideFovV, Move.slideFovT = 0, 0, 0
end
Blade.dropSlideFov = Move.dropSlideFov

local LOCO = { "Move.Idle", "Move.Walk", "Move.Sprint", "Move.Jump", "Move.Falling", "Move.CrouchedIdle", "Move.CrouchedWalk", "Move.Sliding", "Move.ParkourIdle", "Move.ParkourLeft", "Move.ParkourRight" }

local function setupMoveTracks()
	for _, key in ipairs(LOCO) do
		local t = Blade.track(key)
		if t then
			t.Priority = 0
			t.Looped = key ~= "Move.Jump"
			t.HoldOnEnd = key == "Move.Jump"
			t.EndFade = 0.2
		end
	end
	for _, key in ipairs({ "Move.Land", "Move.CrouchedLand" }) do
		local t = Blade.track(key)
		if t then
			t.Priority, t.Looped, t.EndFade = 0, false, 0.2
		end
	end
	for _, key in ipairs({ "Move.FDash", "Move.BDash", "Move.LDash", "Move.RDash" }) do
		local t = Blade.track(key)
		if t then
			t.Priority, t.Looped, t.EndFade = 2, false, 0.2
		end
	end
	for _, key in ipairs({ "Move.ParkourIdle", "Move.ParkourLeft", "Move.ParkourRight" }) do
		local t = Blade.track(key)
		if t then
			t.Priority = 3
		end
	end
	local pull = Blade.track("Move.ParkourPullUp")
	if pull then
		pull.Priority, pull.Looped, pull.EndFade = 3, false, 0.15
	end
end

local function generalSound(name)
	local general = EBGeneral:FindFirstChild("GeneralSounds")
	return general and general:FindFirstChild(name)
end

local function playLoco(key, speed)
	if Move.current ~= key then
		local old = Move.current and Blade.track(Move.current)
		if old then
			old:Stop(0.2)
		end
		Move.current = key
		local t = Blade.track(key)
		if t then
			if key == "Move.Jump" then
				Blade.playFromStart(t, 0.1)
			else
				t:Play(0.2)
			end
		end
	end
	local t = Blade.track(key)
	if t and speed then
		t:AdjustSpeed(speed)
	end
end

function Move.startDash()
	if os.clock() < Move.dashReadyAt or Blade.frozen > 0 or Move.slide or U.model:GetAttribute("CWEBSkillBusy") == true then
		return
	end
	local root = U.parts.HumanoidRootPart
	local dir = U.state.dir
	if not dir or dir.Magnitude < 0.1 then
		dir = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	end
	if dir.Magnitude < 0.01 then
		return
	end
	dir = dir.Unit
	local rel = root.CFrame:VectorToObjectSpace(dir)
	local name
	if math.abs(rel.Z) >= math.abs(rel.X) then
		name = rel.Z <= 0 and "Move.FDash" or "Move.BDash"
	else
		name = rel.X > 0 and "Move.RDash" or "Move.LDash"
	end
	Move.dashReadyAt = os.clock() + (Settings.NoCooldown and 0 or Move.DashCooldown)
	Move.lastDashAt = os.clock()
	local speed = (Move.sprint and Move.RunSpeed or Move.WalkSpeed) * Move.DashMultiplier
	Move.dash = { dir = dir, speed = speed, started = os.clock() }
	Blade.dashing = true
	Blade.markActive()
	local t = Blade.track(name)
	if t then
		Blade.playFromStart(t, 0.05)
	end
	Blade.playSound(generalSound("Dash"), U.parts.HumanoidRootPart)
	Blade.fovKick(Move.DashFov)
	EBFire("DashEffectEvent", U.model, Move.DashSeconds)
end

local function stopSlide()
	local s = Move.slide
	if not s then
		return
	end
	Move.slide = nil
	Move.slideEndedAt = os.clock()
	Move.slideFovT = 0
	Blade.sliding = false
	if U.state and U.state.extra then
		U.state.extra = Vector3.new(0, math.min(U.state.extra.Y, 0), 0)
	end
	U.model:SetAttribute("CWSliding", nil)
	U.model:SetAttribute("CWEBSlideAir", nil)
	if s.sound then
		local fading = s.sound
		s.sound = nil
		pcall(function()
			TweenService:Create(fading, TweenInfo.new(0.2, Enum.EasingStyle.Linear), { Volume = 0 }):Play()
		end)
		task.delay(0.2, function()
			fading:Destroy()
		end)
	end
	if s.lines and EBSlideLines then
		EBSlideLines:Fire(U.model, false)
	end
end
Move.stopSlide = stopSlide

function Move.flatLook()
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.001 then
		return nil
	end
	return flat.Unit
end

function Move.intent()
	local dir = U.state and U.state.dir
	if not dir then
		return nil
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	return flat.Magnitude > 0.1 and flat.Unit or nil
end

function Move.backwards()
	local look, move = Move.flatLook(), Move.intent()
	return look ~= nil and move ~= nil and move:Dot(look) <= -0.75
end

function Move.slideBlocked()
	if Blade.frozen > 0 or Blade.hiddenBody then
		return true
	end
	for _, name in ipairs({ "CWEBSkillBusy", "CWRagdolled", "CWExecuting", "CWBodyFrozen", "CWDowned", "CWParried", "CWAfterParryStunned", "CWParrying" }) do
		local v = U.model:GetAttribute(name)
		if v ~= nil and v ~= false then
			return true
		end
	end
	local P = Move.Parkour
	return P ~= nil and (P.hang ~= nil or P.pull ~= nil)
end

function Move.canSlide()
	if Move.slide or not Move.sprint or not Move.intent() then
		return false
	end
	if os.clock() - Move.slideEndedAt < (Settings.NoCooldown and 0 or Move.SlideCooldown) then
		return false
	end
	return not Move.slideBlocked() and not Move.backwards()
end

function Move.slidePower()
	local now = os.clock()
	return math.clamp((now - Move.runStartedAt) * 2 + math.max(1 - (now - Move.lastDashAt), 0), 0.25, 1)
end

function Move.startSlide()
	local root = U.parts.HumanoidRootPart
	local first = Move.flatLook()
	if not root or not first or not Move.canSlide() then
		return false
	end
	local ws = tonumber(U.hum and U.hum.WalkSpeed) or Move.RunSpeed
	local top = math.min(ws / Move.WalkSpeed, 1) * Move.SlideStartSpeed
	if Move.dash then
		Move.dash = nil
		Blade.dashing = false
	end
	Move.crouch = false
	Move.slide = { dir = first, speed = math.min(Move.SlideStartSpeed * Move.slidePower(), top), top = top, lastY = root.CFrame.Position.Y, started = os.clock(), lines = false, swinging = Blade.swinging == true, params = Blade.rayParams() }
	Move.slide.params.RespectCanCollide = true
	Blade.sliding = true
	U.model:SetAttribute("CWSliding", true)
	if not Move.ground then
		U.model:SetAttribute("CWEBSlideAir", os.clock())
	end
	Blade.markActive()
	local sound = Blade.playSound(generalSound("SlidingLoopedSound"), root, true)
	if sound then
		sound.Volume = 0
		Move.slide.sound = sound
	end
	return true
end

function Move.slideStep(dt, onground, root)
	local s = Move.slide
	if not s then
		return
	end
	local swung = Blade.swinging == true and not s.swinging
	s.swinging = Blade.swinging == true
	if swung or not root.Parent or Move.slideBlocked() or not Move.intent() or Move.backwards() then
		stopSlide()
		return
	end
	local at = root.CFrame.Position
	local y = at.Y
	local dropped = y - s.lastY
	s.lastY = y
	s.speed = math.min(s.speed + math.abs(math.min(dropped, 0)) * Move.SlideSlopeBoost - dt * Move.SlideDeceleration, s.top)
	if s.speed <= Move.SlideMinSpeed then
		stopSlide()
		return
	end
	local dir = Move.flatLook()
	if not dir then
		return
	end
	s.dir = dir
	local v = dir * s.speed
	U.state.extra = Vector3.new(v.X, U.state.extra.Y, v.Z)
	local fast = s.speed >= Move.SlideLinesSpeed
	if fast ~= s.lines then
		s.lines = fast
		if EBSlideLines then
			EBSlideLines:Fire(U.model, fast)
		end
	end
	if s.sound then
		if not onground then
			if s.sound.IsPlaying then
				s.sound:Pause()
			end
		else
			s.sound.Volume = math.clamp(s.speed / 5, 0, 8)
			if not s.sound.IsPlaying then
				s.sound:Resume()
			end
		end
	end
	for _, height in ipairs({ 0, -1.2 }) do
		local hit = workspace:Raycast(at + Vector3.new(0, height, 0), dir * Move.SlideWallDistance, s.params)
		if hit and hit.Instance ~= workspace.Terrain and hit.Instance.CanCollide and math.abs(hit.Normal.Y) < 0.75 and hit.Normal:Dot(dir) < -0.5 then
			stopSlide()
			return
		end
	end
	Move.slideFovT = Settings.ScreenShake and Move.SlideFovBase * Move.SlideFovExtra * (s.speed / Move.SlideStartSpeed) or 0
end

function Move.crouchKey()
	if Blade.frozen > 0 or U.model:GetAttribute("CWEBSkillBusy") == true then
		return
	end
	if Move.slide then
		stopSlide()
		return
	end
	if Move.startSlide() then
		return
	end
	if Move.parkourDrop and Move.parkourDrop() then
		return
	end
	Move.crouch = not Move.crouch
end

function Move.update(dt, hum, root)
	Move.fovStep(dt)
	if Move.parkourStep and Move.parkourStep(dt, hum) then
		return
	end
	local state = hum:GetState()
	local onground = state == Enum.HumanoidStateType.Running
	local vel = (U.state.move or Vector3.zero) + (U.state.extra or Vector3.zero)
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local speed = flat.Magnitude
	if not onground then
		Move.airTime += dt
	elseif not Move.ground then
		if Move.airTime > 0.35 then
			local t = Blade.track(Move.crouch and "Move.CrouchedLand" or "Move.Land")
			if t then
				Blade.playFromStart(t, 0.05)
			end
			Blade.playSound(generalSound("Land"), root)
			if Move.airTime > 0.7 then
				EBFire("LandEffectEvent", U.model)
			end
		end
		Move.airTime = 0
	end
	Move.ground = onground
	Move.slideStep(dt, onground, root)
	if Move.dash then
		local d = Move.dash
		local age = os.clock() - d.started
		if age >= Move.DashSeconds then
			Move.dash = nil
			Blade.dashing = false
			U.state.extra = Vector3.new(0, math.min(U.state.extra.Y, 0), 0)
		else
			local left = Move.DashSeconds - age
			local k = left < Move.DashEase and left / Move.DashEase or 1
			local v = d.dir * d.speed * k
			U.state.extra = Vector3.new(v.X, U.state.extra.Y, v.Z)
		end
	end
	if Move.crouch and Move.sprint then
		Move.crouch = false
	end
	Move.hipStep(dt)
	local busy = Blade.frozen > 0 or U.model:GetAttribute("CWEBSkillBusy") == true
	local walk = Move.sprint and Move.RunSpeed or Move.WalkSpeed
	if Move.crouch then
		walk *= Move.CrouchMultiplier
	end
	local forced = U.model:GetAttribute("CWEBSkillSpeed")
	if type(forced) == "number" then
		walk = forced
	end
	if busy and type(forced) ~= "number" then
		walk = 0
	end
	if Move.slide then
		walk = Move.SlideWalk
	end
	hum.WalkSpeed = walk
	local climbed = Move.Parkour and os.clock() < Move.Parkour.jumpAllowedAt
	hum.JumpPower = (busy or Move.crouch or Move.slide or climbed) and 0 or Move.JumpPower
	if busy then
		if not Move.dash and not Move.slide and type(forced) ~= "number" then
			U.state.extra = Vector3.new(0, U.state.extra.Y, 0)
		end
	end
	if Move.slide then
		playLoco("Move.Sliding")
	elseif not onground then
		playLoco(state == Enum.HumanoidStateType.Jumping and Move.current ~= "Move.Falling" and "Move.Jump" or "Move.Falling")
	elseif Move.crouch then
		if speed > 0.5 then
			playLoco("Move.CrouchedWalk", math.clamp(speed / (Move.WalkSpeed * Move.CrouchMultiplier), 0.5, 2))
		else
			playLoco("Move.CrouchedIdle")
		end
	elseif speed > 0.5 then
		if Move.sprint and speed > Move.WalkSpeed + 1 then
			playLoco("Move.Sprint", math.clamp(speed / Move.RunSpeed, 0.5, 2))
		else
			playLoco("Move.Walk", math.clamp(speed / Move.WalkSpeed, 0.5, 2))
		end
	else
		playLoco("Move.Idle")
	end
	local driving = Move.dash or Move.slide or (EBSkills and EBSkills.moving and EBSkills.moving())
	U.state.drive = driving and true or nil
	if not driving and U.state.extra then
		local e = U.state.extra
		local k = onground and 1 or math.exp(-6 * dt)
		U.state.extra = Vector3.new(e.X * k, math.min(e.Y, 0), e.Z * k)
	end
	local moving = (U.state.dir and U.state.dir.Magnitude > 0.1) or speed > 0.5
	Blade.idleWatch(moving, not onground)
end


local Parkour = nil
do
	Parkour = {
		ShimmySpeed = 5,
		PullUpSeconds = 0.4,
		Cooldown = 0.25,
		hang = nil,
		pull = nil,
		endedAt = -1000,
		jumpWas = false,
		jumpAllowedAt = 0,
	}
	Move.Parkour = Parkour
	local UP = Vector3.new(0, 1, 0)
	local ledgeParams = RaycastParams.new()
	ledgeParams.FilterType = Enum.RaycastFilterType.Exclude
	ledgeParams.IgnoreWater = true
	local blockParams = RaycastParams.new()
	blockParams.FilterType = Enum.RaycastFilterType.Exclude
	blockParams.IgnoreWater = true
	blockParams.RespectCanCollide = true
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	pcall(function()
		overlapParams.RespectCanCollide = true
		overlapParams.MaxParts = 1
	end)
	local probePart = Instance.new("Part")
	probePart.Anchored = true
	probePart.CanCollide = false
	probePart.CanQuery = false

	local function refreshLedgeParams()
		local ignore = { U.model }
		if U.K and U.K.fxFolder then
			ignore[#ignore + 1] = U.K.fxFolder
		end
		if Player.Character then
			ignore[#ignore + 1] = Player.Character
		end
		for _, model in ipairs(EBHumanoidModels()) do
			ignore[#ignore + 1] = model
		end
		for _, name in ipairs({ "EBBoltParts", "EBCraterParts", "EffectsJunk", "EBGoreJunk" }) do
			local item = workspace:FindFirstChild(name)
			if item then
				ignore[#ignore + 1] = item
			end
		end
		if EBEffects then
			ignore[#ignore + 1] = EBEffects
		end
		ledgeParams.FilterDescendantsInstances = ignore
		blockParams.FilterDescendantsInstances = ignore
		pcall(function()
			overlapParams.FilterDescendantsInstances = ignore
		end)
	end

	local function cast(origin, dir, params)
		local ok, hit = pcall(function()
			return workspace:Raycast(origin, dir, params)
		end)
		return ok and hit or nil
	end

	local function areaBlocked(cframe, size, offset)
		local ok, list = pcall(function()
			probePart.Size = size
			probePart.CFrame = cframe * CFrame.new(offset)
			return workspace:GetPartsInPart(probePart, overlapParams)
		end)
		return ok and type(list) == "table" and #list > 0
	end

	local function ledgeBlocked(torsoCFrame, cornerCFrame, grabCFrame)
		local ok, hit = pcall(function()
			return workspace:Blockcast(torsoCFrame, Vector3.new(2, 0, 1), -torsoCFrame.UpVector * 3.5, blockParams)
		end)
		if ok and hit then
			return true
		end
		if areaBlocked(cornerCFrame, Vector3.new(2, 0.2, 0.35), Vector3.new(-1, 0.05, -0.25):Lerp(Vector3.new(1, 0.25, 0.1), 0.5)) then
			return true
		end
		return areaBlocked(grabCFrame, Vector3.new(2, 5, 1.75), Vector3.new(-1, -5, 0.25):Lerp(Vector3.new(1, 0, 2), 0.5))
	end

	local function topCheck(forward)
		local normal = forward.Normal
		local alongWall = normal:Cross(-normal:Cross(UP))
		local origin = forward.Position + alongWall * 0.2 - normal * 0.1
		return cast(origin, -alongWall * 0.21, ledgeParams)
	end

	local function buildLedge(forward, top)
		local topNormal = top.Normal
		if topNormal:Dot(UP) < 0.7071067811865475 then
			return nil
		end
		local corner = forward.Position + topNormal * topNormal:Dot(top.Position - forward.Position)
		local away = topNormal:Cross(forward.Normal:Cross(topNormal))
		if away.Magnitude < 1e-3 then
			return nil
		end
		local cornerCFrame = CFrame.lookAt(corner, corner - away, topNormal)
		local grabCFrame = CFrame.lookAt(corner, corner - away * Vector3.new(1, 0, 1), topNormal)
		local torsoCFrame = grabCFrame * CFrame.new(0, -2.5, 1.5)
		if torsoCFrame ~= torsoCFrame or ledgeBlocked(torsoCFrame, cornerCFrame, grabCFrame) then
			return nil
		end
		return { cornerCFrame = cornerCFrame, grabCFrame = grabCFrame, torsoCFrame = torsoCFrame, forward = forward, top = top }
	end

	local function solidHit(hit)
		if not hit then
			return false
		end
		if hit.Instance == workspace.Terrain then
			return false
		end
		local ok, solid = pcall(function()
			return hit.Instance.CanCollide
		end)
		return ok and solid == true
	end

	local function detectLedge()
		local root = U.parts.HumanoidRootPart
		local cf = root.CFrame
		local velocity = (U.K and U.K.vel and U.K.vel() or Vector3.zero) + (U.state.extra or Vector3.zero)
		local steps = math.abs(math.floor((((velocity.Y > 0) and -1 or -4) - 4) / 0.2))
		local look = cf.LookVector
		local reach = math.max(velocity:Dot(look), 0) / 16 + 4
		for _, sideways in ipairs({ 0, 1, -1, 2, -2 }) do
			for i = 0, steps do
				local origin = cf * Vector3.new(sideways, i * -0.2 + 4, 0.5)
				local forward = cast(origin, look * reach, ledgeParams)
				if solidHit(forward) then
					local top = topCheck(forward)
					if top then
						local ledge = buildLedge(forward, top)
						if ledge then
							return ledge
						end
					end
				end
			end
		end
		return nil
	end

	local function ledgeAt(cframe, distance)
		distance = distance or 4
		for i = 1, 32 do
			local height = 4 - (i - 1) * (4 / 31)
			local origin = (cframe * CFrame.new(0, height, 0)).Position
			local forward = cast(origin, cframe.LookVector * distance, ledgeParams)
			if forward then
				local top = topCheck(forward)
				if top then
					local ledge = buildLedge(forward, top)
					if ledge then
						return ledge
					end
				end
			end
		end
		return nil
	end

	local controls = nil
	task.spawn(function()
		local ok, playerModule = pcall(function()
			return require(Player:WaitForChild("PlayerScripts", 5):WaitForChild("PlayerModule", 5))
		end)
		if ok and type(playerModule) == "table" then
			local okC, c = pcall(function()
				return playerModule:GetControls()
			end)
			if okC then
				controls = c
			end
		end
	end)

	function Parkour.moveVector()
		if Parkour.inputOverride then
			return Parkour.inputOverride()
		end
		if controls then
			local ok, vector = pcall(function()
				return controls:GetMoveVector()
			end)
			if ok and typeof(vector) == "Vector3" and vector.Magnitude > 0.01 then
				return vector
			end
		end
		local x, z = 0, 0
		pcall(function()
			if not UserInputService:GetFocusedTextBox() then
				x = (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
				z = (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
			end
		end)
		return Vector3.new(x, 0, z)
	end

	local function canGrab(hum)
		if not Settings.LedgeGrab or Parkour.hang or Parkour.pull or os.clock() - Parkour.endedAt < Parkour.Cooldown then
			return false
		end
		local state = hum:GetState()
		if state ~= Enum.HumanoidStateType.Jumping and state ~= Enum.HumanoidStateType.Freefall then
			return false
		end
		if Blade.frozen > 0 or Blade.executing or Blade.dashing or Blade.hiddenBody then
			return false
		end
		for _, name in ipairs({ "CWEBSkillBusy", "CWParrying" }) do
			if U.model:GetAttribute(name) then
				return false
			end
		end
		return true
	end

	local function hold(on)
		local fd = U.K and U.K.fd
		if type(fd) ~= "table" then
			return
		end
		if type(fd.setFrozen) == "function" then
			pcall(fd.setFrozen, on, "ebparkour")
			Parkour.frozenRig = on or nil
		end
		if not on then
			Move.hipApplied = nil
		end
	end

	local function holdHere(cframe)
		local fd = U.K and U.K.fd
		if type(fd) ~= "table" then
			return
		end
		if not Parkour.frozenRig and type(fd.setHipHeight) == "function" then
			local below = cast(cframe.Position, Vector3.new(0, -60, 0), blockParams)
			if below then
				pcall(fd.setHipHeight, (cframe.Position.Y - below.Position.Y) - 3)
				Move.hipApplied = nil
			end
		end
		if type(fd.setCfr) == "function" then
			pcall(fd.setCfr, cframe)
		end
		U.state.extra = Vector3.zero
	end

	local function hangAnim(state, speed)
		local key = state == "left" and "Move.ParkourLeft" or state == "right" and "Move.ParkourRight" or "Move.ParkourIdle"
		if Move.current ~= key then
			local old = Move.current and Blade.track(Move.current)
			if old then
				old:Stop(0.1)
			end
			Move.current = key
			local t = Blade.track(key)
			if t then
				t:Play(0.1)
			end
		end
		local t = Blade.track(key)
		if t then
			t:AdjustSpeed(speed or 1)
		end
		if Parkour.hang then
			Parkour.hang.anim = state
		end
	end

	local function startHang(ledge)
		Parkour.hang = { ledge = ledge, started = os.clock(), anim = nil, wasEquipped = Blade.equipped }
		Move.crouch = false
		Move.dash = nil
		Blade.dashing = false
		if Move.slide then
			stopSlide()
		end
		if Blade.equipped then
			Blade.unequip()
		end
		U.model:SetAttribute("CWParkour", "idle")
		hold(true)
		holdHere(ledge.torsoCFrame)
		hangAnim("idle")
	end

	local function finishHang(climb)
		local h = Parkour.hang
		if not h then
			return
		end
		Parkour.hang = nil
		Parkour.endedAt = os.clock()
		U.model:SetAttribute("CWParkour", nil)
		local old = Move.current and Blade.track(Move.current)
		if old then
			old:Stop(0.15)
		end
		Move.current = nil
		if climb then
			local ledge = h.ledge
			local from = ledge.torsoCFrame
			local inward = ledge.grabCFrame.LookVector * Vector3.new(1, 0, 1)
			inward = inward.Magnitude > 1e-3 and inward.Unit or from.LookVector
			local stand = ledge.grabCFrame.Position + inward * 1.25 + ledge.top.Normal * 3
			Parkour.pull = { from = from.Position, to = stand, facing = CFrame.lookAt(Vector3.zero, inward), started = os.clock(), wasEquipped = h.wasEquipped }
			Parkour.jumpAllowedAt = os.clock() + 0.3
			local t = Blade.track("Move.ParkourPullUp")
			if t then
				Blade.playFromStart(t, 0.05)
			end
			return
		end
		hold(false)
		if h.wasEquipped and not Blade.equipped then
			Blade.equip()
		end
	end
	Parkour.finish = finishHang

	local function shimmy(dt, move)
		local h = Parkour.hang
		local direction = move.X > 0.5 and "right" or move.X < -0.5 and "left" or nil
		if not direction then
			hangAnim("idle")
			return
		end
		local sign = direction == "right" and 1 or -1
		local moved = ledgeAt(h.ledge.torsoCFrame * CFrame.new(sign * Parkour.ShimmySpeed * dt, 0, 0))
		if moved then
			h.ledge = moved
			hangAnim(direction, 1.1111111111111112)
			return
		end
		local wall = cast(h.ledge.torsoCFrame.Position, h.ledge.torsoCFrame.RightVector * sign * 4, ledgeParams)
		local cornerCFrame = wall and CFrame.lookAt(wall.Position + wall.Normal, wall.Position) or h.ledge.torsoCFrame * CFrame.new(sign, 0, -2) * CFrame.fromOrientation(0, math.rad(90 * sign), 0)
		for i = 1, 3 do
			local nextLedge = ledgeAt(cornerCFrame * CFrame.new((i - 1) * -0.5, 0, 0))
			if nextLedge then
				h.ledge = nextLedge
				hangAnim(direction, 1.1111111111111112)
				return
			end
		end
		hangAnim("idle")
	end

	function Move.parkourDrop()
		if Parkour.hang then
			finishHang(false)
			return true
		end
		return false
	end

	function Move.parkourStep(dt, hum)
		local jumpNow = U.state.jump == true
		local pressed = jumpNow and not Parkour.jumpWas
		Parkour.jumpWas = jumpNow
		local p = Parkour.pull
		if p then
			local a = math.clamp((os.clock() - p.started) / Parkour.PullUpSeconds, 0, 1)
			local mid = Vector3.new(p.from.X, p.to.Y, p.from.Z)
			local rise = math.clamp(a / 0.6, 0, 1)
			local over = math.clamp((a - 0.6) / 0.4, 0, 1)
			rise = rise * rise * (3 - 2 * rise)
			over = over * over * (3 - 2 * over)
			local pos = p.from:Lerp(mid, rise):Lerp(p.to, over)
			hum.WalkSpeed, hum.JumpPower = 0, 0
			holdHere(CFrame.new(pos) * p.facing)
			if a >= 1 then
				Parkour.pull = nil
				Parkour.jumpAllowedAt = os.clock() + 0.25
				hold(false)
				Move.hipApplied = nil
				if p.wasEquipped and not Blade.equipped then
					Blade.equip()
				end
				return false
			end
			return true
		end
		local h = Parkour.hang
		if not h then
			if pressed and canGrab(hum) then
				refreshLedgeParams()
				local ledge = detectLedge()
				if ledge then
					startHang(ledge)
					return true
				end
			end
			return false
		end
		hum.WalkSpeed, hum.JumpPower = 0, 0
		if Blade.frozen > 0 or Blade.executing or U.model:GetAttribute("CWEBSkillBusy") == true or not Settings.LedgeGrab then
			finishHang(false)
			return false
		end
		if pressed and os.clock() - h.started > 0.15 then
			finishHang(true)
			return true
		end
		local move = Parkour.moveVector()
		if move.Magnitude > 0 then
			move = move.Unit
		end
		if move.Z >= 0.75 then
			finishHang(false)
			return false
		end
		shimmy(dt, move)
		holdHere(h.ledge.torsoCFrame)
		U.model:SetAttribute("CWParkour", h.anim or "idle")
		return true
	end

	function Parkour.stop()
		Parkour.pull = nil
		if Parkour.hang then
			Parkour.hang = nil
			U.model:SetAttribute("CWParkour", nil)
		end
		hold(false)
		pcall(function()
			probePart:Destroy()
		end)
	end
end

local bladeHat = { Group = "Sword", Limb = "Right Arm", Offset = CFrame.identity }
local hiltHat = { Group = "Hilt", Limb = "Right Arm", Offset = CFrame.identity }
local BLADE_CENTER = CFrame.new(0, -0.0015, -2.0102)

local function fitOf(size)
	local list = { { 1, size.X }, { 2, size.Y }, { 3, size.Z } }
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	local cols = { Vector3.new(), Vector3.new(), Vector3.new() }
	cols[list[1][1]] = Vector3.new(0, 0, 1)
	cols[list[2][1]] = Vector3.new(0, 1, 0)
	cols[list[3][1]] = Vector3.new(1, 0, 0)
	if cols[1]:Cross(cols[2]):Dot(cols[3]) < 0 then
		cols[list[3][1]] = Vector3.new(-1, 0, 0)
	end
	return CFrame.fromMatrix(Vector3.new(), cols[1], cols[2], cols[3])
end

local function bladeHatFit()
	local rec = U.firstOf and U.firstOf("blade")
	local part = rec and type(rec.e) == "table" and rawget(rec.e, "p") or nil
	local ok, size = pcall(function()
		return part.Size
	end)
	if not ok or typeof(size) ~= "Vector3" or typeof(rec.C1) ~= "CFrame" then
		return nil
	end
	local want = BLADE_CENTER * (Settings.FlipBladeHat and CFrame.identity or CFrame.Angles(0, math.pi, 0))
	return rec.C1:Inverse() * fitOf(size):Inverse() * want:Inverse()
end
local hiddenHat = nil
local hiddenHilt = nil
local function showHat(part, on)
	pcall(function()
		part.LocalTransparencyModifier = on and 0 or 1
	end)
end
local groundIgnored = {}
local groundCheckAt = 0
local function ignoreEffectsForGround(force)
	local now = os.clock()
	if not force and now < groundCheckAt then
		return
	end
	groundCheckAt = now + 2
	local fd = U.K and U.K.fd
	if type(fd) ~= "table" or type(fd.characters) ~= "table" then
		return
	end
	for _, item in ipairs({ U.K.fxFolder, EBEffects, workspace:FindFirstChild("EBBoltParts"), workspace:FindFirstChild("EBCraterParts"), workspace:FindFirstChild("EffectsJunk"), workspace:FindFirstChild("EBGoreJunk") }) do
		if typeof(item) == "Instance" and item.Parent then
			fd.characters[item] = item
			groundIgnored[item] = true
		end
	end
	if type(fd.refreshrayfilter) == "function" then
		pcall(fd.refreshrayfilter)
	end
end
local function forgetGroundIgnores()
	local fd = U.K and U.K.fd
	if type(fd) == "table" and type(fd.characters) == "table" then
		for item in pairs(groundIgnored) do
			if fd.characters[item] == item then
				fd.characters[item] = nil
			end
		end
		if type(fd.refreshrayfilter) == "function" then
			pcall(fd.refreshrayfilter)
		end
	end
	table.clear(groundIgnored)
end

local hatCheckAt = 0
local function hideBladeHat()
	local now = os.clock()
	if now < hatCheckAt then
		return
	end
	hatCheckAt = now + 0.25
	local rec = U.firstOf and U.firstOf("blade")
	local part = rec and type(rec.e) == "table" and rawget(rec.e, "p") or nil
	if typeof(part) ~= "Instance" then
		part = nil
	end
	local useHat = part ~= nil and Blade.model ~= nil and not Settings.ClientBlade
	if Blade.usingHat ~= useHat then
		Blade.usingHat = useHat
		Blade.showRealBlade(not useHat)
	end
	local want = (not useHat) and Blade.model ~= nil and part or nil
	if hiddenHat and hiddenHat ~= want then
		showHat(hiddenHat, true)
		hiddenHat = nil
	end
	if want then
		hiddenHat = want
		showHat(want, false)
	end
	local hrec = U.firstOf and U.firstOf("hilt")
	local hpart = hrec and type(hrec.e) == "table" and rawget(hrec.e, "p") or nil
	if typeof(hpart) ~= "Instance" then
		hpart = nil
	end
	local hwant = (not useHat) and Blade.model ~= nil and hpart or nil
	if hiddenHilt and hiddenHilt ~= hwant then
		showHat(hiddenHilt, true)
		hiddenHilt = nil
	end
	if hwant then
		hiddenHilt = hwant
		showHat(hwant, false)
	end
end
local holding = false
local runToggle = false
local BINDINGS = {
	{ "EB_Slash", "M1", Enum.UserInputType.MouseButton1, function(state)
		holding = state == Enum.UserInputState.Begin
		if holding then
			Blade.slash()
		end
	end },
	{ "EB_Equip", "1", Enum.KeyCode.One, function(state)
		if state == Enum.UserInputState.Begin then
			Blade.toggle()
		end
	end },
	{ "EB_Parry", "F", Enum.KeyCode.F, function(state)
		if state == Enum.UserInputState.Begin then
			Blade.parry()
		end
	end },
	{ "EB_Flourish", "X", Enum.KeyCode.X, function(state)
		if state == Enum.UserInputState.Begin then
			Blade.flourish()
		end
	end },
	{ "EB_GloryKill", "G", Enum.KeyCode.G, function(state)
		if state == Enum.UserInputState.Begin then
			Blade.gloryKill()
		end
	end },
	{ "EB_Finish", "T", Enum.KeyCode.T, function(state)
		if state == Enum.UserInputState.Begin then
			Blade.finish()
		end
	end },
	{ "EB_Stomp", "Q", Enum.KeyCode.Q, function(state)
		if state == Enum.UserInputState.Begin then
			Blade.stomp()
		end
	end },
	{ "EB_Dash", "E", Enum.KeyCode.E, function(state)
		if state == Enum.UserInputState.Begin then
			Move.startDash()
		end
	end },
	{ "EB_Crouch", "C", Enum.KeyCode.C, function(state)
		if state == Enum.UserInputState.Begin then
			Move.crouchKey()
		end
	end },
	{ "EB_Run", "Shift", { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonL3 }, function(state)
		if state == Enum.UserInputState.Begin then
			runToggle = not runToggle
			U.K.say(runToggle and "Running" or "Walking", "info", 1)
		end
	end },
	{ "EB_BallSlam", "R", Enum.KeyCode.R, function(state)
		if EBSkills then
			EBSkills.key("BallSlam", state)
		end
	end },
	{ "EB_BallShot", "Y", Enum.KeyCode.Y, function(state)
		if EBSkills then
			EBSkills.key("BallShot", state)
		end
	end },
	{ "EB_Thunder", "B", Enum.KeyCode.B, function(state)
		if EBSkills then
			EBSkills.key("ThunderStrikes", state)
		end
	end },
	{ "EB_ZigZag", "V", Enum.KeyCode.V, function(state)
		if EBSkills then
			EBSkills.key("ZigZag", state)
		end
	end },
}

local noCooldownSwitch = nil
local function setNoCooldown(on, fromSwitch)
	Settings.NoCooldown = on == true
	EBFlags.noCooldown = Settings.NoCooldown
	if Settings.NoCooldown then
		Move.dashReadyAt = 0
		Blade.clearCooldowns()
	end
	if not fromSwitch and noCooldownSwitch then
		noCooldownSwitch.value = Settings.NoCooldown
		if U.saveConfig then
			pcall(U.saveConfig)
		end
	end
end

U.add(function()
	local m = {}
	m.ModuleType = "MOVESET"
	m.Name = TITLE
	m.InternalName = "ENERGYBLADE"
	m.Description = "Lolbitter's Energy Blade, all on your side.\n1 - Blade\nM1 - Slash combo\nF - Parry\nX - Flourish\nG - Glory Kill\nT - Finish\nQ - Stomp\nR - Ball Slam\nY - Ball Shot\nB - Thunder Strikes\nV - Zig Zag\nE - Dash\nShift - Run\nC - Crouch\nHold Y, B or V, or tap once to start and tap again to let go. Shift turns running on and off. C while running slides.\nDummy: run Dummy on your alt, or turn on Practice dummy in the settings. It fights with its fists: it blocks, dodges, slips and punishes your misses.\nH - Drag: grab the dummy by the collar and drag it, press again to throw it. Attacking drops it."
	m.Assets = {}
	m.Config = function(parent)
		Util_CreateSwitch(parent, "Sounds", Settings.Sounds).Changed:Connect(function(val)
			Settings.Sounds = val
		end)
		if not Blade.touchOnly then
			Util_CreateSwitch(parent, "Hitbox Visual", Settings.HitboxVisual).Changed:Connect(function(val)
				Settings.HitboxVisual = val
			end)
		end
		Util_CreateSwitch(parent, "Blade stays open", Settings.StayOpen).Changed:Connect(function(val)
			Blade.setStayOpen(val)
		end)
		noCooldownSwitch = Util_CreateSwitch(parent, "No cooldown", Settings.NoCooldown)
		noCooldownSwitch.Changed:Connect(function(val)
			setNoCooldown(val, true)
		end)
		Util_CreateSwitch(parent, "Flip the blade hat", Settings.FlipBladeHat).Changed:Connect(function(val)
			Settings.FlipBladeHat = val
		end)
		Util_CreateSwitch(parent, "Ledge grab", Settings.LedgeGrab).Changed:Connect(function(val)
			Settings.LedgeGrab = val
		end)
		Util_CreateSwitch(parent, "Client blade over your accessory", Settings.ClientBlade).Changed:Connect(function(val)
			Settings.ClientBlade = val
			hatCheckAt = 0
		end)
		Util_CreateSwitch(parent, "Screen effects", Settings.ScreenShake).Changed:Connect(function(val)
			Settings.ScreenShake = val
		end)
		Util_CreateSwitch(parent, "Blood and shock on hits", Settings.Gore).Changed:Connect(function(val)
			Settings.Gore = val
		end)
		Util_CreateSwitch(parent, "Execution camera", Settings.ExecutionCamera).Changed:Connect(function(val)
			Settings.ExecutionCamera = val
		end)
		Util_CreateSwitch(parent, "Lighter effects", Settings.Lighter).Changed:Connect(function(val)
			Settings.Lighter = val
			Blade.applyLighter()
		end)
		Util_CreateSwitch(parent, "Dummy fights back", Settings.DummyFight).Changed:Connect(function(val)
			Settings.DummyFight = val
			local api = EBDummy.get()
			if api then
				pcall(api.setFight, val)
			end
		end)
		Util_CreateSwitch(parent, "Tough dummy", Settings.DummyHard).Changed:Connect(function(val)
			Settings.DummyHard = val
			local api = EBDummy.get()
			if api then
				pcall(api.setLevel, val and "hard" or "normal")
			end
		end)
		Util_CreateSwitch(parent, "Practice dummy (no alt needed)", EBDummy.practice).Changed:Connect(function(val)
			EBDummy.practiceToggle(val)
		end)
	end
	m.LoadConfig = function(save)
		Settings.Sounds = not save.Muted
		Settings.HitboxVisual = save.ShowHitbox == true and not Blade.touchOnly
		Settings.StayOpen = save.BladeCloses ~= true
		Settings.FlipBladeHat = save.FlipBladeHat == true
		Settings.NoCooldown = save.NoCooldown == true
		EBFlags.noCooldown = Settings.NoCooldown
		Settings.ClientBlade = save.ClientBlade == true
		Settings.LedgeGrab = save.NoLedgeGrab ~= true
		Settings.ScreenShake = save.NoShake ~= true
		Settings.Gore = save.NoGore ~= true
		Settings.ExecutionCamera = save.NoExecCam ~= true
		Settings.DummyFight = save.DummyCalm ~= true
		Settings.DummyHard = save.DummyHard == true
		local lighterKey = Blade.touchOnly and "LighterPhone" or "Lighter"
		if save[lighterKey] ~= nil then
			Settings.Lighter = save[lighterKey] == true
		end
	end
	m.SaveConfig = function()
		return { Muted = not Settings.Sounds, ShowHitbox = Settings.HitboxVisual, ClientBlade = Settings.ClientBlade, NoLedgeGrab = not Settings.LedgeGrab, BladeCloses = not Settings.StayOpen, FlipBladeHat = Settings.FlipBladeHat, NoCooldown = Settings.NoCooldown, NoShake = not Settings.ScreenShake, [Blade.touchOnly and "LighterPhone" or "Lighter"] = Settings.Lighter, NoGore = not Settings.Gore, NoExecCam = not Settings.ExecutionCamera, DummyCalm = not Settings.DummyFight, DummyHard = Settings.DummyHard }
	end
	m.Init = function(figure)
		Blade.applyLighter()
		if not Blade.start() then
			U.K.say("The Energy Blade couldn't be built", "error", 5)
			return
		end
		setupMoveTracks()
		table.insert(HatReanimator.HatCFrameOverride, bladeHat)
		table.insert(HatReanimator.HatCFrameOverride, hiltHat)
		for i, b in ipairs(BINDINGS) do
			local fn = b[4]
			ContextActions:BindAction(b[1], function(_, state)
				fn(state)
			end, true, table.unpack(typeof(b[3]) == "table" and b[3] or { b[3] }))
			ContextActions:SetTitle(b[1], b[2])
			ContextActions:SetPosition(b[1], UDim2.new(1, -130 - ((i - 1) % 5) * 50, 1, -130 - math.floor((i - 1) / 5) * 50))
		end
		if EBSkills then
			EBSkills.start()
		end
		U.Blade, U.Skills, U.Move, U.EBDummy = Blade, EBSkills, Move, EBDummy
		local AL = U.K and U.K.AL
		if AL then
			AL.optTitle = "Energy Blade"
			AL.optsSaved = true
			AL.optList = { { "nocooldown", "No cooldown" } }
			function AL.opts()
				return { nocooldown = Settings.NoCooldown == true }
			end
			function AL.setOpt(key, value)
				if key == "nocooldown" then
					setNoCooldown(value == true, false)
				end
			end
		end
		if U.fromModel then
			U.K.say("Using the real Energy Blade model", "ok", 3)
		else
			U.K.say("Your executor can't load models, so the blade uses its backup effects", "warn", 5)
		end
		Blade.equip()
		Blade.place()
		local conn = RunService.RenderStepped:Connect(function()
			Blade.place()
		end)
		EBOnStop(function()
			conn:Disconnect()
		end)
	end
	m.Update = function(dt, figure)
		local hum = figure:FindFirstChild("Humanoid")
		local root = figure:FindFirstChild("HumanoidRootPart")
		if not hum or not root then
			return
		end
		if runToggle and not Move.sprint then
			Move.runStartedAt = os.clock()
		end
		Move.sprint = runToggle
		if holding and Blade.equipped then
			Blade.slash()
		end
		Move.update(dt, hum, root)
		if EBSkills then
			EBSkills.update(dt, hum, root)
		end
		EBDummy.step(dt)
		local _, limb, offset = Blade.handleCFrame()
		bladeHat.Limb = limb
		bladeHat.Offset = offset
		hiltHat.Limb = limb
		hiltHat.Offset = offset
		bladeHat.Disable = false
		bladeHat.C1 = bladeHatFit()
		hideBladeHat()
		ignoreEffectsForGround(false)
	end
	m.Destroy = function(figure)
		EBDummy.unbind()
		if EBDummy.bar then
			pcall(function()
				EBDummy.bar.gui:Destroy()
			end)
			EBDummy.bar = nil
		end
		for _, b in ipairs(BINDINGS) do
			ContextActions:UnbindAction(b[1])
		end
		for _, entry in ipairs({ bladeHat, hiltHat }) do
			local i = table.find(HatReanimator.HatCFrameOverride, entry)
			if i then
				table.remove(HatReanimator.HatCFrameOverride, i)
			end
		end
		if EBSkills then
			EBSkills.stop()
		end
		stopSlide()
		Move.dropSlideFov()
		if hiddenHat then
			showHat(hiddenHat, true)
			hiddenHat = nil
		end
		if hiddenHilt then
			showHat(hiddenHilt, true)
			hiddenHilt = nil
		end
		forgetGroundIgnores()
		Parkour.stop()
		Move.hipApplied = nil
		Move.crouch, Move.hipCrouch, Move.hipSlide = false, 0, 0
		Move.applyHip(0)
		Blade.stop()
		for i = #EBStops, 1, -1 do
			pcall(EBStops[i])
		end
		table.clear(EBStops)
	end
	return m
end)

U.run()
