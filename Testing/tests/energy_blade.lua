local World = loadmodule("Testing/mocks/rbx_world.lua")
local env = World.install({})
CFrame = loadmodule("Testing/mocks/cframe_math.lua").make(Vector3)
local makeApi = loadmodule("Testing/mocks/fake_fd.lua").make
local genv = env.genv
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
os.clock = function()
	return time()
end

local warns = {}
warn = function(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[#parts + 1] = tostring((select(i, ...)))
	end
	warns[#warns + 1] = table.concat(parts, " ")
end

local reads = {}
genv.AtsukoHubRead = function(path)
	reads[#reads + 1] = path
	return readsource(path)
end
genv.AtsukoHubLocal = true

local files = {}
isfile = function(p)
	return files[p] ~= nil
end
isfolder = function()
	return true
end
makefolder = function() end
writefile = function(p, d)
	files[p] = d
end
readfile = function(p)
	return files[p]
end
getcustomasset = function(p)
	return "rbxasset://custom/" .. p
end
env.http = function(url)
	if string.find(tostring(url), "BanisherTheme.mp3", 1, true) then
		return "ID3 song"
	end
	return nil
end

local tracks = {}
local function loadAnimation(_, anim)
	local t = { Animation = anim, id = anim.AnimationId, playing = false, speed = 1, Priority = nil }
	t.KeyframeReached = game:GetService("RunService").Heartbeat
	function t.Play(me)
		me.playing = true
	end
	function t.Stop(me)
		me.playing = false
	end
	function t.Destroy(me)
		me.playing = false
		me.gone = true
	end
	function t.AdjustSpeed(me, s)
		me.speed = s
	end
	tracks[#tracks + 1] = t
	return t
end
function methods_playing()
	local out = {}
	for _, t in ipairs(tracks) do
		if t.playing then
			out[#out + 1] = t
		end
	end
	return out
end
local function playingTracks()
	local out = {}
	for _, t in ipairs(tracks) do
		if t.playing then
			out[#out + 1] = t
		end
	end
	return out
end
local function grounded(self)
	return self.Anchored == true
end
local realNew = Instance.new
Instance.new = function(class, parent)
	local o = realNew(class, parent)
	if class == "Animator" or class == "Humanoid" then
		o.LoadAnimation = loadAnimation
		o.GetPlayingAnimationTracks = playingTracks
	elseif class == "Part" then
		o.IsGrounded = grounded
	end
	return o
end

local mouse = { UnitRay = { Origin = Vector3.new(0, 3, 5), Direction = Vector3.new(0, 0, -1) } }
Players.LocalPlayer.GetMouse = function()
	return mouse
end

local dummy = Instance.new("Model")
dummy.Name = "Dummy"
local dummyRoot = Instance.new("Part")
dummyRoot.Name = "HumanoidRootPart"
dummyRoot.Parent = dummy
local dummyHum = Instance.new("Humanoid")
dummyHum.RootPart = dummyRoot
dummyHum.Parent = dummy
dummy.Parent = workspace
local floor = Instance.new("Part")
floor.Name = "Floor"
floor.Parent = workspace

local DUMMY_AT, DUMMY_R = Vector3.new(0, 3, -10), 2.5
workspace.Raycast = function(_, origin, dir)
	local len = dir.Magnitude
	if len > 1e-6 then
		local u = dir / len
		local along = (DUMMY_AT - origin):Dot(u)
		if along > 0 and along < len then
			local closest = origin + u * along
			if (closest - DUMMY_AT).Magnitude < DUMMY_R then
				return { Position = closest, Normal = -u, Instance = dummyRoot, Distance = along }
			end
		end
	end
	if dir.Y < 0 and origin.Y >= 0 and origin.Y + dir.Y <= 0 then
		local t = origin.Y / -dir.Y
		return { Position = origin + dir * t, Normal = Vector3.new(0, 1, 0), Instance = floor, Distance = t * len }
	end
	return nil
end
workspace.GetPartBoundsInBox = function()
	return { dummyRoot }
end

genv.AtsukoEmoteWeapons = { kind = function(mesh)
	if mesh == "111" then
		return "gun"
	elseif mesh == "333" then
		return "sword"
	end
	return nil
end }

genv.AtsukoAlignment = {
	match = function()
		return nil
	end,
	rows = function(script, slot)
		if slot == "bulletwords" then
			return { { words = { "golden", "shoulder", "bullet" } } }
		end
		return {}
	end,
}

local toasts, cmds, stops, ready = {}, {}, {}, 0
local settingLists, settingPings = {}, 0
genv.AtsukoHub = {
	Settings = { register = function(list)
		settingLists[#settingLists + 1] = list
		return { changed = function()
			settingPings += 1
		end }
	end },
	Notify = function(title, text)
		toasts[#toasts + 1] = tostring(title) .. "|" .. tostring(text)
	end,
	Commands = { register = function(list, opts)
		cmds[opts.short] = list
	end },
	OnStop = function(f)
		stops[#stops + 1] = f
	end,
	AlignReady = function()
		ready += 1
	end,
}

local function toastHas(text)
	for _, t in ipairs(toasts) do
		if string.find(t, text, 1, true) then
			return true
		end
	end
	return false
end

local function start(path, extra)
	toasts, stops, warns, tracks = {}, {}, {}, {}
	local api = makeApi()
	local flung = {}
	api.fling = function(p)
		flung[#flung + 1] = p
		return true
	end
	local w = { api = api, flung = flung }
	w.gun = { api.hat("Rifle", "111", "222", Vector3.new(0.4, 0.9, 3.2)) }
	w.sword = { api.hat("Blade", "333", "444", Vector3.new(0.3, 4, 0.8)) }
	w.arm = { api.hat("Arm Hat", "555", "", Vector3.new(1, 2, 1)) }
	w.arm[2].Part1 = api.V["Right Arm"]
	w.arm[2].C0, w.arm[2].C1 = CFrame.new(), CFrame.new()
	w.hair = { api.hat("Hair", "777", "", Vector3.new(1, 1, 1)) }
	w.bullet = { api.hat("Golden Shoulder Bullet", "888", "", Vector3.new(0.4, 0.4, 0.8)) }
	local on = true
	w.stopped = 0
	genv.AtsukoHatFd = {
		reanimate = function()
			on = true
			return api
		end,
		stopreanimate = function()
			on = false
			w.stopped += 1
		end,
		isReanimated = function()
			return on
		end,
	}
	if extra then
		extra(w, api)
	end
	local fn, err = loadstring(readsource(path), "=" .. path)
	T.ok(fn ~= nil, path .. " compiles: " .. tostring(err))
	task.spawn(function()
		local ok, e = pcall(fn)
		w.ended = { ok, e }
	end)
	env.run(0.5)
	return w
end

local function frames(w, kind, n, vel)
	w.api.vel = vel or Vector3.new()
	for _ = 1, n do
		local m = w.api.modes.default
		if m then
			m[kind or "idle"]()
		end
		env.frame()
	end
end

local press = nil
local function click(down)
	if down then
		press = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.Begin }
		UIS.InputBegan:Fire(press, false)
	else
		press = press or { UserInputType = Enum.UserInputType.MouseButton1 }
		press.UserInputState = Enum.UserInputState.End
		UIS.InputEnded:Fire(press, false)
		press = nil
	end
end

local function key(code)
	UIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, UserInputState = Enum.UserInputState.Begin }, false)
	UIS.InputEnded:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, UserInputState = Enum.UserInputState.End }, false)
end

local function stopAll(w)
	for _, f in ipairs(stops) do
		pcall(f)
	end
	frames(w, "idle", 2)
end

local function noWarns(label)
	T.eq(#warns, 0, label .. " runs without an error: " .. tostring(warns[1]))
end

local function hatWorld(w, e)
	local j = w.api.getPartJoint(e)
	return w.api.cframes[j.Part1] * j.C1 * j.C0:Inverse(), j
end

local function restOK(w)
	for _, j in ipairs(w.api.joints) do
		if j.Name == "Right Shoulder" then
			return j.C0 == CFrame.new(1, 0.5, 0)
		end
	end
	return false
end

local function cmdOf(short, id)
	for _, c in ipairs(cmds[short] or {}) do
		if c.id == id then
			return c
		end
	end
	return nil
end

local function playing(id)
	for _, t in ipairs(tracks) do
		if t.playing and string.find(t.id, id, 1, true) then
			return t
		end
	end
	return nil
end

local function fdJoint(w, name)
	for _, j in ipairs(w.api.joints) do
		if j.Name == name then
			return j
		end
	end
	return nil
end

math.noise = math.noise or function(x, y, z)
	return math.sin((x or 0) * 1.7 + (y or 0) * 2.3 + (z or 0) * 3.1) * 0.5
end

math.acos = math.acos or function(x)
	return math.pi / 2 - x - x * x * x / 6
end
math.asin = math.asin or function(x)
	return x + x * x * x / 6
end

workspace.GetPartBoundsInRadius = workspace.GetPartBoundsInRadius or function()
	return {}
end

local CollectionService = game:GetService("CollectionService")
CollectionService.GetTagged = CollectionService.GetTagged or function()
	return {}
end

local plainNew = Instance.new
Instance.new = function(class, parent)
	local o = plainNew(class, parent)
	if class == "ParticleEmitter" then
		o.Emit = function() end
		o.Clear = function() end
		o.Rate, o.TimeScale, o.Enabled = 20, 1, true
		o.Lifetime = NumberRange.new(5, 10)
	end
	if class == "Attachment" then
		o.WorldPosition = Vector3.new()
		o.Position = Vector3.new()
		o.CFrame = CFrame.new()
		o.WorldCFrame = CFrame.new()
	end
	return o
end

local function attr(name)
	return genv.AtsukoEnergyBlade.model:GetAttribute(name)
end

local function hold(code, seconds, w)
	UIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, UserInputState = Enum.UserInputState.Begin }, false)
	frames(w, "idle", math.floor(seconds * 60))
	UIS.InputEnded:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, UserInputState = Enum.UserInputState.End }, false)
end

T.section("energy_blade: it starts on the hub's hat reanimation with the blade in hand")
do
	local w = start("Scripts/Hat/EnergyBlade.lua")
	T.eq(w.ended and w.ended[1], true, "Energy Blade starts without an error: " .. tostring(w.ended and w.ended[2]))
	local U = genv.AtsukoEnergyBlade
	T.ok(type(U) == "table" and U.Blade ~= nil, "it publishes itself for the hub")
	frames(w, "idle", 90)
	noWarns("Energy Blade")
	T.eq(toastHas("Lolbitter's Energy Blade"), false, "no description pop-up when it starts")
	T.ok(toastHas("backup effects"), "it says when it can't load the model")
	T.same(genv.AtsukoAlign.tabs, { "Blade", "Hilt" }, "a hat job for the blade and one for an optional hilt")
	local sets = settingLists[#settingLists] or {}
	local byName = {}
	for _, s in ipairs(sets) do
		byName[s.name] = s
	end
	local pd = byName["Practice dummy (no alt needed)"]
	T.ok(pd ~= nil and pd.kind == "switch", "Practice dummy is a switch on the script's panel in the hub")
	T.ok(byName["No cooldown"] ~= nil and byName["Sounds"] ~= nil, "with the other Energy Blade settings")
	if pd then
		local was = pd.get()
		local pings = settingPings
		pd.set(not was)
		T.eq(pd.get(), not was, "flipping it from the panel changes the setting")
		T.ok(settingPings > pings, "and tells the panel to redraw")
		pd.set(was)
	end
	local blade, bj = hatWorld(w, w.sword[1])
	T.eq(bj.Part1, w.api.V.HumanoidRootPart, "the blade hat is in use")
	T.ok((blade.Position - U.world["Right Arm"].Position).Magnitude < 5, "in the right hand")
	local hcf = U.Blade.handleCFrame()
	local center = (hcf * CFrame.new(0, -0.0015, -2.0102)).Position
	T.ok((blade.Position - center).Magnitude < 0.05, "centred on the real blade: " .. tostring((blade.Position - center).Magnitude))
	T.ok(math.abs(blade.UpVector:Dot(hcf.LookVector)) > 0.999, "lying along its length")
	T.ok(math.abs(blade.LookVector:Dot(hcf.UpVector)) > 0.999, "with its width along the blade's width")
	local along = blade.UpVector:Dot(hcf.LookVector)
	cmdOf("eb", "flipthebladehat").run(nil, { state = true })
	frames(w, "idle", 2)
	local flipped = hatWorld(w, w.sword[1])
	hcf = U.Blade.handleCFrame()
	T.ok(flipped.UpVector:Dot(hcf.LookVector) * along < -0.99, "flip the blade hat turns it end to end")
	T.ok((flipped.Position - (hcf * CFrame.new(0, -0.0015, -2.0102)).Position).Magnitude < 0.05, "still centred")
	cmdOf("eb", "flipthebladehat").run(nil, { state = false })
	frames(w, "idle", 2)
	T.ok(U.Blade.equipped, "it starts held")
	T.ok(U.Blade.model ~= nil and U.Blade.model:FindFirstChild("Handle") ~= nil, "the real blade is built on your side")
	frames(w, "idle", 10)
	T.eq(U.Blade.usingHat, true, "with a blade accessory on, the accessory is your blade")
	local handle = U.Blade.model:FindFirstChild("Handle")
	T.eq(handle.LocalTransparencyModifier, 1, "the client sword itself is hidden on your screen")
	T.eq(rawget(w.sword[1], "p").LocalTransparencyModifier or 0, 0, "and your accessory shows")
	local emitters = 0
	for _, item in ipairs(U.Blade.model:GetDescendants()) do
		if item:IsA("ParticleEmitter") or item:IsA("Trail") then
			emitters += 1
		end
	end
	T.ok(emitters > 0, "its effects stay on, sitting on your accessory")
	cmdOf("eb", "clientbladeoveryouraccessory").run(nil, { state = true })
	frames(w, "idle", 10)
	T.eq(U.Blade.usingHat, false, "you can still pick the client blade instead")
	T.eq(handle.LocalTransparencyModifier, 0)
	T.eq(rawget(w.sword[1], "p").LocalTransparencyModifier, 1, "hiding the accessory on your screen")
	cmdOf("eb", "clientbladeoveryouraccessory").run(nil, { state = false })
	frames(w, "idle", 10)
	T.eq(U.Blade.usingHat, true)
	T.ok(U.Blade.anim ~= nil and U.Blade.anim.Tracks["EB.Idle"] ~= nil and U.Blade.anim.Tracks["EB.Idle"].IsPlaying, "its idle animation plays")

	local before = dummyHum.Health
	click(true)
	frames(w, "idle", 30)
	click(false)
	frames(w, "idle", 30)
	noWarns("slashing")
	T.ok(U.Blade.anim.Tracks["EB.Slash1"] ~= nil, "M1 slashes")
	T.eq(dummyHum.Health, before, "hits never hurt anyone")
	T.eq(#w.flung, 0, "or fling them")

	key(Enum.KeyCode.F)
	frames(w, "idle", 6)
	T.eq(attr("CWParrying"), true, "F parries")
	frames(w, "idle", 40)
	T.eq(attr("CWParrying"), nil, "and the parry ends")

	for _, code in ipairs({ Enum.KeyCode.X, Enum.KeyCode.G, Enum.KeyCode.T, Enum.KeyCode.Q }) do
		key(code)
		frames(w, "idle", 300)
	end
	noWarns("flourish, glory kill, finish and stomp")
	T.eq(U.Blade.frozen, 0, "glory kill and finish let you move again")
	T.eq(dummyHum.Health, before, "and never touch the dummy")

	frames(w, "walk", 40, Vector3.new(0, 0, -14))
	local walkTrack = U.Blade.anim.Tracks["Move.Walk"]
	T.ok(walkTrack ~= nil and walkTrack.IsPlaying, "walking plays the walk animation")
	key(Enum.KeyCode.LeftShift)
	frames(w, "walk", 5, Vector3.new(0, 0, -14))
	T.eq(U.Move.sprint, true, "Shift turns running on")
	key(Enum.KeyCode.LeftShift)
	frames(w, "idle", 5)
	T.eq(U.Move.sprint, false, "and off again")
	frames(w, "idle", 30)

	key(Enum.KeyCode.E)
	frames(w, "idle", 10)
	T.ok(U.Move.dash ~= nil, "E dashes")
	frames(w, "idle", 60)
	T.eq(U.Move.dash, nil, "and the dash ends")
	noWarns("dashing")

	key(Enum.KeyCode.R)
	frames(w, "idle", 20)
	T.eq(attr("CWEBSkillBusy"), true, "R starts Ball Slam")
	frames(w, "idle", 600)
	T.eq(attr("CWEBSkillBusy"), nil, "and it ends by itself")
	noWarns("Ball Slam")

	frames(w, "idle", 660)
	hold(Enum.KeyCode.Y, 1.5, w)
	frames(w, "idle", 400)
	T.eq(attr("CWEBSkillBusy"), nil, "Ball Shot fires and ends")
	noWarns("Ball Shot")

	frames(w, "idle", 660)
	key(Enum.KeyCode.Y)
	frames(w, "idle", 90)
	T.eq(attr("CWEBSkillBusy"), true, "a tap on Y starts charging Ball Shot")
	key(Enum.KeyCode.Y)
	frames(w, "idle", 400)
	T.eq(attr("CWEBSkillBusy"), nil, "and a second tap fires it")
	noWarns("Ball Shot by tapping")

	frames(w, "idle", 660)
	hold(Enum.KeyCode.B, 2, w)
	frames(w, "idle", 400)
	T.eq(attr("CWEBSkillBusy"), nil, "Thunder Strikes ends after you let go")
	noWarns("Thunder Strikes")

	frames(w, "idle", 660)
	UIS.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.V, UserInputState = Enum.UserInputState.Begin }, false)
	frames(w, "idle", 50)
	T.eq(attr("CWEBSkillSpeed"), 96, "Zig Zag dashes at its own speed while you steer")
	T.eq(attr("CWEBZigZagCamera"), true, "with its camera")
	T.ok(U.Blade.anim.RootOffset ~= nil, "and your body vanishes into the zig zag")
	frames(w, "idle", 40)
	UIS.InputEnded:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.V, UserInputState = Enum.UserInputState.End }, false)
	local highest = -math.huge
	for _ = 1, 120 do
		frames(w, "idle", 1)
		highest = math.max(highest, U.state.extra.Y)
	end
	T.ok(highest <= 0, "and never lifts you up: " .. tostring(highest))
	T.eq(U.Blade.anim.RootOffset, nil, "then comes back for the hit")
	frames(w, "idle", 400)
	T.eq(attr("CWEBSkillBusy"), nil, "Zig Zag ends")
	noWarns("Zig Zag")
	T.eq(dummyHum.Health, before, "skills never hurt anyone either")

	key(Enum.KeyCode.One)
	frames(w, "idle", 30)
	T.eq(U.Blade.equipped, false, "1 puts the blade away")
	T.eq(U.Blade.isBladeOn(), true, "and the blade stays open on your hip")
	key(Enum.KeyCode.One)
	frames(w, "idle", 30)
	T.eq(U.Blade.equipped, true, "and takes it out again")
	T.eq(U.Blade.isBladeOn(), true, "still open")
	local open = cmdOf("eb", "bladestaysopen")
	T.ok(open ~= nil, "blade stays open is a switch")
	open.run(nil, { state = false })
	key(Enum.KeyCode.One)
	frames(w, "idle", 30)
	T.eq(U.Blade.isBladeOn(), false, "turned off, putting it away closes it like the original")
	key(Enum.KeyCode.One)
	frames(w, "idle", 40)
	T.eq(U.Blade.isBladeOn(), true, "and it lights up again when you take it out")
	open.run(nil, { state = true })
	T.eq(U.Blade.isBladeOn(), true)

	local model = U.Blade.model
	stopAll(w)
	T.ok(model.Parent == nil, "stopping removes the blade")
	noWarns("stopping")
end

T.section("energy_blade: it uses the real model from the file when the executor can load it")
do
	local asked = nil
	game.GetObjects = function(_, id)
		asked = id
		local root = Instance.new("Model")
		root.Name = "MainModule"
		local rs = Instance.new("Folder")
		rs.Name = "RSAssets"
		rs.Parent = root
		local vfx = Instance.new("Folder")
		vfx.Name = "ENERGYBLADEVFXLOL"
		vfx.Parent = rs
		local inner = Instance.new("Folder")
		inner.Name = "EnergyBlade"
		inner.Parent = vfx
		local general = Instance.new("Folder")
		general.Name = "COMBATGENERALVFXLOL"
		general.Parent = rs
		local eb = Instance.new("Folder")
		eb.Name = "EnergyBlade"
		eb.Parent = root
		local sounds = Instance.new("Folder")
		sounds.Name = "EBSounds"
		sounds.Parent = eb
		local tool = Instance.new("Tool")
		tool.Name = "Energy Blade"
		tool.Parent = eb
		local movement = Instance.new("ModuleScript")
		movement.Name = "CustomMovement"
		movement.Parent = root
		local anims = Instance.new("Folder")
		anims.Name = "Anims"
		anims.Parent = movement
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(0.123, 1.5, 4)
		handle.Parent = tool
		return { root }
	end
	local w = start("Scripts/Hat/EnergyBlade.lua")
	T.eq(w.ended and w.ended[1], true, "it starts: " .. tostring(w.ended and w.ended[2]))
	local U = genv.AtsukoEnergyBlade
	frames(w, "idle", 90)
	T.eq(U.fromModel, true, "it loaded the model you sent")
	T.eq(toastHas("Using the real Energy Blade model"), false, "and doesn't make a pop-up about it")
	T.ok(type(asked) == "string" and string.find(asked, "EnergyBlade2.rbxm", 1, true) ~= nil, "through the file it saved: " .. tostring(asked))
	T.ok(files["Atsuko Hub/assets/EnergyBlade2.rbxm"] ~= nil and string.sub(files["Atsuko Hub/assets/EnergyBlade2.rbxm"], 1, 8) == "<roblox!", "and keeps that file for next time")
	local handle = U.Blade.model and U.Blade.model:FindFirstChild("Handle")
	T.ok(handle ~= nil and math.abs(handle.Size.X - 0.123) < 1e-6, "the blade you see is the model's own blade")
	T.ok(U.Blade.anim.Tracks["Move.Walk"] ~= nil, "animations the model doesn't have come from the backup, so walking always animates")
	T.ok(U.Blade.anim.Tracks["EB.Idle"] ~= nil and U.Blade.anim.Tracks["EB.Idle"].IsPlaying, "and the blade's idle plays")
	noWarns("Energy Blade from the model")
	stopAll(w)
	game.GetObjects = nil
end

T.section("energy_blade: its data never shows up as a second script")
do
	for _, path in ipairs({ "Scripts/_data/EnergyBlade.lua", "Scripts/_data/EnergyBladeTree.lua", "Scripts/_data/EnergyBlade.rbxm" }) do
		T.ok(readsource(path) ~= nil, path .. " is there")
	end
	local seen = 0
	for path in pairs(jsondecode(readsource("Scripts/manifest.json")).scripts) do
		if string.find(path, "EnergyBlade", 1, true) then
			seen += 1
		end
	end
	T.eq(seen, 1, "one Energy Blade in the script list")
	local src = readsource("Scripts/Hat/EnergyBlade.lua")
	T.eq(string.find(src, "Scripts/Data/", 1, true), nil, "the script reads its data from the hidden folder")
end

T.section("energy_blade: the rig's ground check ignores the blade's effects")
do
	local refreshed = 0
	local w = start("Scripts/Hat/EnergyBlade.lua", function(_, api)
		api.characters = {}
		api.refreshrayfilter = function()
			refreshed += 1
		end
	end)
	frames(w, "idle", 120)
	local U = genv.AtsukoEnergyBlade
	T.eq(w.api.characters[U.K.fxFolder], U.K.fxFolder, "the moveset folder is ignored like a character")
	T.ok(refreshed > 0, "and the rig is told to refresh its filter")
	stopAll(w)
	T.eq(w.api.characters[U.K.fxFolder], nil, "stopping takes it out again")
end

T.section("energy_blade: on a phone the hitbox view never shows and effects are lighter")
do
	local touch, keys = UIS.TouchEnabled, UIS.KeyboardEnabled
	UIS.TouchEnabled, UIS.KeyboardEnabled = true, false
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 90)
	local U = genv.AtsukoEnergyBlade
	T.eq(U.Blade.touchOnly, true, "it knows it's on a phone")
	T.eq(U.Blade.Settings.Lighter, true, "lighter effects are on")
	local ratio, seen = 0, 0
	for _, item in ipairs(U.Blade.model:GetDescendants()) do
		if item:IsA("ParticleEmitter") then
			local r0, e0 = item:GetAttribute("EBRate0"), item:GetAttribute("EBEmit0")
			if type(r0) == "number" and r0 >= 4 then
				ratio, seen = ratio + item.Rate / r0, seen + 1
			elseif type(e0) == "number" and e0 >= 8 then
				ratio, seen = ratio + item:GetAttribute("EmitCount") / e0, seen + 1
			end
		end
	end
	ratio = seen > 0 and ratio / seen or 0
	T.ok(seen > 0 and ratio > 0.7 and ratio < 0.8, "a phone keeps every effect, just a little less dense: " .. ratio .. " over " .. seen)
	U.Blade.Settings.HitboxVisual = true
	local made = 0
	local watch = U.K.fxFolder.DescendantAdded:Connect(function(item)
		if item.Name == "Part" and item.Material == Enum.Material.Neon then
			made += 1
		end
	end)
	click(true)
	frames(w, "idle", 30)
	click(false)
	frames(w, "idle", 30)
	watch:Disconnect()
	T.eq(U.Blade.hitView.Transparency, 1, "the red hitbox box stays hidden even if the setting was on")
	T.eq(made, 0, "and no hitbox lines are drawn")
	noWarns("slashing on a phone")
	local function findPad()
		for _, root in ipairs({ gethui and gethui() or nil, game:GetService("CoreGui"), Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") }) do
			local g = root and root:FindFirstChild("AtsukoMovesetPad")
			if g then
				return g
			end
		end
		return nil
	end
	local function touch(from, to, seconds)
		local input = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin, Position = Vector3.new(from.X, from.Y, 0) }
		UIS.InputBegan:Fire(input, false)
		if to then
			input.UserInputState = Enum.UserInputState.Change
			input.Position = Vector3.new(to.X, to.Y, 0)
			UIS.InputChanged:Fire(input, false)
		end
		if seconds then
			frames(w, "idle", math.floor(seconds * 30))
		end
		input.UserInputState = Enum.UserInputState.End
		UIS.InputEnded:Fire(input, false)
		frames(w, "idle", 30)
	end
	local id = U.Blade.attackId
	touch(Vector2.new(600, 300), Vector2.new(760, 340))
	T.eq(U.Blade.attackId, id, "dragging the camera with your finger never attacks")
	touch(Vector2.new(600, 300), nil, 1)
	T.eq(U.Blade.attackId, id, "neither does holding a finger on the screen")
	touch(Vector2.new(600, 300), Vector2.new(604, 302))
	T.eq(U.Blade.attackId, id + 1, "a quick tap still slashes")
	local pad = findPad()
	T.ok(pad ~= nil, "skill buttons show up on a touch screen")
	local labels = {}
	for _, b in ipairs(pad and pad:GetChildren() or {}) do
		if b:IsA("TextButton") then
			labels[b.Text] = b
		end
	end
	T.ok(labels.Attack and labels.Parry and labels["Zig Zag"] and labels["Ball Shot"] and labels.Dash and labels.Run, "one for every skill, with its name")
	local parry = labels.Parry
	if parry then
		local press = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin, Position = Vector3.new(10, 10, 0) }
		parry.InputBegan:Fire(press)
		frames(w, "idle", 2)
		T.eq(attr("CWParrying"), true, "pressing Parry parries")
		press.UserInputState = Enum.UserInputState.End
		UIS.InputEnded:Fire(press, true)
		frames(w, "idle", 60)
		T.ok(attr("CWParrying") ~= true, "and letting go ends it")
	end
	local attack = labels.Attack
	if attack then
		local before = U.Blade.attackId
		local press = { UserInputType = Enum.UserInputType.Touch, UserInputState = Enum.UserInputState.Begin }
		attack.InputBegan:Fire(press)
		frames(w, "idle", 60)
		T.ok(U.Blade.attackId >= before + 2, "holding Attack keeps slashing: " .. (U.Blade.attackId - before))
		press.UserInputState = Enum.UserInputState.End
		attack.InputEnded:Fire(press)
		local after = U.Blade.attackId
		frames(w, "idle", 40)
		T.eq(U.Blade.attackId, after, "and stops when you let go")
	end
	cmdOf("eb", "skillbuttons").run(nil, { state = false })
	T.eq(findPad(), nil, "skill buttons can be hidden")
	cmdOf("eb", "skillbuttons").run(nil, { state = true })
	T.ok(findPad() ~= nil, "and shown again")
	noWarns("touch controls")
	U.Blade.Settings.HitboxVisual = false
	stopAll(w)
	UIS.TouchEnabled, UIS.KeyboardEnabled = touch, keys
end

T.section("energy_blade: X keeps its beats with the blade open, original skill effects, and no cooldown")
do
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 90)
	local U = genv.AtsukoEnergyBlade
	local function findGui(name)
		for _, root in ipairs({ gethui and gethui() or nil, game:GetService("CoreGui"), Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") }) do
			local g = root and root:FindFirstChild(name)
			if g then
				return g
			end
		end
		return nil
	end
	local energy = U.Blade.handle and U.Blade.handle:FindFirstChild("Energy", true)
	T.ok(energy ~= nil, "the real blade has its energy part")
	local hidden, alwaysOn = 0, true
	key(Enum.KeyCode.X)
	for _ = 1, 75 do
		frames(w, "idle", 1)
		if energy and energy.Transparency >= 1 then
			hidden += 1
		end
		if not U.Blade.isBladeOn() then
			alwaysOn = false
		end
	end
	T.ok(hidden >= 1 and hidden <= 8, "X flickers the open blade on its off beat, just for a moment: " .. hidden)
	T.eq(alwaysOn, true, "and the blade never closes")
	T.ok(energy and energy.Transparency < 1, "it flares back lit")
	frames(w, "idle", 200)
	noWarns("Flourish with the blade open")

	local cam = workspace.CurrentCamera
	local fov = cam.FieldOfView
	local sawBusy = false
	key(Enum.KeyCode.R)
	for _ = 1, 150 do
		frames(w, "idle", 1)
		if attr("CWEBSkillBusy") == true then
			sawBusy = true
		end
	end
	T.eq(sawBusy, true, "R starts Ball Slam")
	T.eq(findGui("EBImpactFrame"), nil, "with the model's own effects and no added impact frames")
	T.eq(cam:FindFirstChild("EBImpactGrade"), nil)
	T.eq(findGui("EBCutsceneBars"), nil, "and no cutscenes")
	frames(w, "idle", 600)
	T.eq(attr("CWEBSkillBusy"), nil, "Ball Slam ends")

	local AL = genv.AtsukoAlign
	T.ok(AL and AL.optList and AL.optList[1] and AL.optList[1][1] == "nocooldown", "no cooldown is a toggle in the align window")
	T.eq(AL.opts().nocooldown, false)
	AL.setOpt("nocooldown", true)
	T.eq(U.Blade.Settings.NoCooldown, true, "turning it on there turns it on")
	T.eq(AL.opts().nocooldown, true)
	AL.setOpt("nocooldown", false)
	T.eq(U.Blade.Settings.NoCooldown, false, "and off")
	local open = cmdOf("eb", "nocooldown")
	T.ok(open ~= nil, "no cooldown is a switch")
	open.run(nil, { state = true })
	key(Enum.KeyCode.R)
	frames(w, "idle", 20)
	T.eq(attr("CWEBSkillBusy"), true, "with no cooldown Ball Slam goes again right away")
	frames(w, "idle", 600)
	T.ok((attr("CWEBSkillEnds_BallSlam") or 0) <= workspace:GetServerTimeNow(), "and leaves no cooldown behind")
	key(Enum.KeyCode.E)
	frames(w, "idle", 40)
	key(Enum.KeyCode.E)
	frames(w, "idle", 5)
	T.ok(U.Move.dash ~= nil, "dashes go back to back")
	frames(w, "idle", 60)

	open.run(nil, { state = false })
	noWarns("cutscenes and no cooldown")
	stopAll(w)
end

T.section("energy_blade: crouching sits on the floor, and ledges can be grabbed, shimmied, climbed and dropped")
do
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 90)
	local U = genv.AtsukoEnergyBlade
	local api = w.api
	T.ok(api.hip == nil or math.abs(api.hip) < 1e-3, "standing keeps the normal hip height")
	key(Enum.KeyCode.C)
	frames(w, "idle", 20)
	T.eq(U.Move.crouch, true, "C crouches")
	T.ok(math.abs((api.hip or 0) + 1.2) < 0.02, "and lowers the body 1.2 studs onto the floor like the original: " .. tostring(api.hip))
	key(Enum.KeyCode.E)
	frames(w, "idle", 4)
	T.ok(U.Move.dash ~= nil and math.abs((api.hip or 0) + 1.2) < 0.02, "a crouched dash stays down on the floor")
	frames(w, "idle", 60)
	key(Enum.KeyCode.C)
	frames(w, "idle", 20)
	T.eq(U.Move.crouch, false, "C again stands up")
	T.ok(math.abs(api.hip or 0) < 0.01, "back to the normal height")
	key(Enum.KeyCode.LeftShift)
	frames(w, "walk", 10, Vector3.new(0, 0, -24))
	key(Enum.KeyCode.C)
	frames(w, "walk", 8, Vector3.new(0, 0, -24))
	T.ok(U.Move.slide ~= nil, "C while running slides")
	T.ok(math.abs((api.hip or 0) + 1.4) < 0.05, "low on the floor: " .. tostring(api.hip))
	frames(w, "walk", 40, Vector3.new(0, 0, -24))
	T.eq(U.Move.slide, nil)
	key(Enum.KeyCode.LeftShift)
	frames(w, "idle", 20)
	T.ok(math.abs(api.hip or 0) < 0.01, "and up again after")

	api.wallMove = function(p, d)
		if d.Z < 0 and p.Z + d.Z < -3.2 then
			return Vector3.new(d.X, d.Y, math.min(0, -3.2 - p.Z))
		end
		return d
	end
	api.cframes[api.V.HumanoidRootPart] = CFrame.new(0, 3, 0)
	frames(w, "idle", 30)
	key(Enum.KeyCode.E)
	frames(w, "idle", 30)
	local afterDash = api.cframes[api.V.HumanoidRootPart].Position
	T.ok(afterDash.Z >= -3.25 and afterDash.Z <= -2.5, "a dash runs up to a wall and stops there instead of going through it: " .. tostring(afterDash.Z))
	api.wallMove = nil
	frames(w, "idle", 60)

	local ledgePart = Instance.new("Part")
	ledgePart.Name = "Ledge"
	ledgePart.CanCollide = true
	ledgePart.Parent = workspace
	local floorPart = Instance.new("Part")
	floorPart.Name = "GroundFloor"
	floorPart.Parent = workspace
	local BOX_MIN, BOX_MAX = Vector3.new(-10, 0, -12), Vector3.new(10, 7, -3)
	local realRay = workspace.Raycast
	workspace.Raycast = function(_, origin, dir)
		local best = nil
		local inside = origin.X > BOX_MIN.X and origin.X < BOX_MAX.X and origin.Y > BOX_MIN.Y and origin.Y < BOX_MAX.Y and origin.Z > BOX_MIN.Z and origin.Z < BOX_MAX.Z
		if not inside then
			local tmin, tmax, normal = 0, 1, nil
			local ok = true
			for _, ax in ipairs({ "X", "Y", "Z" }) do
				local o, d, lo, hi = origin[ax], dir[ax], BOX_MIN[ax], BOX_MAX[ax]
				if math.abs(d) < 1e-9 then
					if o < lo or o > hi then
						ok = false
					end
				else
					local t1, t2 = (lo - o) / d, (hi - o) / d
					local n1 = Vector3.new(ax == "X" and -1 or 0, ax == "Y" and -1 or 0, ax == "Z" and -1 or 0)
					if t1 > t2 then
						t1, t2 = t2, t1
						n1 = -n1
					end
					if t1 > tmin then
						tmin, normal = t1, n1
					end
					tmax = math.min(tmax, t2)
				end
			end
			if ok and normal and tmin <= tmax and tmin >= 0 and tmin <= 1 then
				best = { Position = origin + dir * tmin, Normal = normal, Instance = ledgePart, Distance = dir.Magnitude * tmin }
			end
		end
		if dir.Y < 0 and origin.Y >= 0 and origin.Y + dir.Y <= 0 then
			local t = origin.Y / -dir.Y
			if not best or t * dir.Magnitude < best.Distance then
				best = { Position = origin + dir * t, Normal = Vector3.new(0, 1, 0), Instance = floorPart, Distance = t * dir.Magnitude }
			end
		end
		return best
	end
	api.cframes[api.V.HumanoidRootPart] = CFrame.new(0, 6, -1)
	frames(w, "fall", 3, Vector3.new(0, 4, 0))
	U.state.touchJump = true
	frames(w, "fall", 2, Vector3.new(0, 4, 0))
	U.state.touchJump = false
	local P = U.Move.Parkour
	T.ok(P.hang ~= nil, "jumping again in the air at a ledge grabs it")
	local root = api.cframes[api.V.HumanoidRootPart]
	T.ok(math.abs(root.Position.Y - 4.5) < 0.05 and math.abs(root.Position.Z + 1.5) < 0.05, "you hang just under the edge, off the wall: " .. tostring(root.Position))
	T.ok(root.LookVector.Z < -0.99, "facing the wall")
	T.eq(U.Move.current, "Move.ParkourIdle", "with the hanging animation")
	T.eq(U.Blade.equipped, false, "the blade goes away while your hands are busy")
	T.ok(math.abs((api.hip or 0) - (4.5 - 3)) < 0.05, "and the rig holds you up there")
	frames(w, "fall", 20)
	root = api.cframes[api.V.HumanoidRootPart]
	T.ok(math.abs(root.Position.Y - 4.5) < 0.05, "you stay put while hanging")
	P.inputOverride = function()
		return Vector3.new(1, 0, 0)
	end
	local x0 = root.Position.X
	frames(w, "fall", 15)
	root = api.cframes[api.V.HumanoidRootPart]
	T.ok(root.Position.X > x0 + 1, "D shimmies along the ledge: " .. tostring(root.Position.X - x0))
	T.eq(U.Move.current, "Move.ParkourRight", "with its own animation")
	P.inputOverride = function()
		return Vector3.new(0, 0, 0)
	end
	frames(w, "fall", 2)
	U.state.touchJump = true
	frames(w, "fall", 2)
	U.state.touchJump = false
	T.eq(P.hang, nil, "jump again pulls you up")
	T.ok(P.pull ~= nil, "climbing")
	frames(w, "fall", 20)
	root = api.cframes[api.V.HumanoidRootPart]
	T.eq(P.pull, nil, "and the climb finishes")
	T.ok(math.abs(root.Position.Y - 10) < 0.1 and root.Position.Z < -3.5, "standing on top of the ledge: " .. tostring(root.Position))
	frames(w, "idle", 30)
	T.eq(U.Blade.equipped, true, "with the blade back in hand")

	api.cframes[api.V.HumanoidRootPart] = CFrame.new(0, 6, -1)
	frames(w, "fall", 12, Vector3.new(0, -4, 0))
	U.state.touchJump = true
	frames(w, "fall", 2, Vector3.new(0, -4, 0))
	U.state.touchJump = false
	T.ok(P.hang ~= nil, "grab again")
	P.inputOverride = function()
		return Vector3.new(0, 0, 1)
	end
	frames(w, "fall", 2)
	T.eq(P.hang, nil, "pulling back lets go")
	P.inputOverride = nil
	frames(w, "idle", 40)
	api.cframes[api.V.HumanoidRootPart] = CFrame.new(0, 6, -1)
	frames(w, "fall", 12, Vector3.new(0, -4, 0))
	U.state.touchJump = true
	frames(w, "fall", 2, Vector3.new(0, -4, 0))
	U.state.touchJump = false
	T.ok(P.hang ~= nil)
	key(Enum.KeyCode.C)
	frames(w, "fall", 2)
	T.eq(P.hang, nil, "and so does C")
	T.eq(U.Move.crouch, false, "without crouching")
	cmdOf("eb", "ledgegrab").run(nil, { state = false })
	api.cframes[api.V.HumanoidRootPart] = CFrame.new(0, 6, -1)
	frames(w, "fall", 12, Vector3.new(0, -4, 0))
	U.state.touchJump = true
	frames(w, "fall", 2, Vector3.new(0, -4, 0))
	U.state.touchJump = false
	T.eq(P.hang, nil, "ledge grab can be turned off")
	workspace.Raycast = realRay
	ledgePart:Destroy()
	floorPart:Destroy()
	noWarns("crouch and parkour")
	stopAll(w)
	T.ok(math.abs(api.hip or 0) < 1e-3, "stopping puts the hip height back")
end

T.section("energy_blade: the slide works like the original, with speed from the run, camera steering, slopes, air and walls")
do
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 90)
	local U = genv.AtsukoEnergyBlade
	local api, Move = w.api, U.Move
	local cam = workspace.CurrentCamera
	cam.CFrame = CFrame.Angles(0, math.pi, 0)
	local fov0 = cam.FieldOfView
	local function flat(v)
		return Vector3.new(v.X, 0, v.Z)
	end
	local look0 = flat(cam.CFrame.LookVector).Unit
	local fwd = look0 * 24
	key(Enum.KeyCode.LeftShift)
	frames(w, "walk", 30, fwd)
	key(Enum.KeyCode.C)
	frames(w, "walk", 1, fwd)
	local s = Move.slide
	T.ok(s ~= nil, "C after a long run slides")
	T.ok(s ~= nil and s.speed > 44 and s.speed <= 50, "at the original's full start speed of 50: " .. tostring(s and s.speed))
	T.eq(api.ws, Move.SlideWalk, "your own walking eases to a crawl so a phone's stick still steers")
	local e = flat(U.state.extra)
	T.ok(e.Magnitude > 40 and e.Unit:Dot(look0) > 0.99, "it carries you where the camera looks at full speed, with no ground drag: " .. tostring(e))
	T.eq(s and s.lines, true, "speed lines show above 42")
	frames(w, "walk", 4, fwd)
	T.ok(cam.FieldOfView > fov0 + 5, "and the view widens with the speed: " .. tostring(cam.FieldOfView - fov0))

	cam.CFrame = CFrame.Angles(0, math.rad(90), 0)
	local look = flat(cam.CFrame.LookVector).Unit
	frames(w, "walk", 2, look * 24)
	e = flat(U.state.extra)
	T.ok(Move.slide ~= nil and e.Unit:Dot(look) > 0.99, "turning the camera steers the slide: " .. tostring(e))
	local before = Move.slide and Move.slide.speed or 0
	frames(w, "fall", 3, look * 24)
	T.ok(Move.slide ~= nil, "going off a ledge mid slide keeps sliding like the original")
	T.ok(Move.slide ~= nil and Move.slide.speed < before, "and it slows down as it goes")
	frames(w, "walk", 1, look * 24)
	local sp = Move.slide and Move.slide.speed or 0
	local rootCF = api.cframes[api.V.HumanoidRootPart]
	api.cframes[api.V.HumanoidRootPart] = rootCF - Vector3.new(0, 2, 0)
	frames(w, "walk", 1, look * 24)
	T.ok(Move.slide ~= nil and Move.slide.speed > sp, "going downhill speeds it up: " .. tostring(sp) .. " to " .. tostring(Move.slide and Move.slide.speed))
	T.ok(Move.slide ~= nil and Move.slide.speed <= 50, "but never past the start speed")

	local wall = Instance.new("Part")
	wall.Name = "SlideWall"
	wall.CanCollide = true
	wall.Parent = workspace
	local realRay = workspace.Raycast
	local wallNormal = nil
	workspace.Raycast = function(self, origin, dir, params)
		if wallNormal and math.abs(dir.Y) < 1e-6 and dir.Magnitude > 2.9 and dir.Magnitude < 3.1 and dir.Unit:Dot(look) > 0.99 then
			return { Position = origin + dir * 0.5, Normal = wallNormal, Instance = wall, Distance = dir.Magnitude * 0.5, Material = Enum.Material.Plastic }
		end
		return realRay(self, origin, dir, params)
	end
	wallNormal = look:Cross(Vector3.new(0, 1, 0)).Unit
	frames(w, "walk", 2, look * 24)
	T.ok(Move.slide ~= nil, "a wall you only brush along does not stop it")
	wallNormal = -look
	frames(w, "walk", 1, look * 24)
	T.eq(Move.slide, nil, "a wall right ahead stops the slide like the original")
	T.eq(Move.Parkour.hang, nil, "without grabbing it as a ledge")
	wallNormal = nil
	workspace.Raycast = realRay
	wall:Destroy()
	T.ok(api.ws ~= Move.SlideWalk, "your walking speed comes back")
	frames(w, "walk", 2, look * 24)
	key(Enum.KeyCode.C)
	frames(w, "walk", 1, look * 24)
	T.eq(Move.slide, nil, "a second slide waits for the original's one second")
	frames(w, "walk", 30, look * 24)
	key(Enum.KeyCode.C)
	frames(w, "walk", 1, look * 24)
	T.ok(Move.slide ~= nil, "then slides again")
	frames(w, "walk", 2, -look * 24)
	T.eq(Move.slide, nil, "pulling back the other way ends it")
	frames(w, "walk", 20, Vector3.new())
	T.ok(math.abs(cam.FieldOfView - fov0) < 0.05, "the view eases back after: " .. tostring(cam.FieldOfView - fov0))

	frames(w, "walk", 32, look * 24)
	key(Enum.KeyCode.C)
	frames(w, "walk", 2, look * 24)
	T.ok(Move.slide ~= nil, "sliding again")
	frames(w, "walk", 2, Vector3.new())
	T.eq(Move.slide, nil, "letting go of the stick ends it")

	U.Blade.Settings.NoCooldown = true
	frames(w, "walk", 2, look * 24)
	key(Enum.KeyCode.C)
	frames(w, "walk", 1, look * 24)
	T.ok(Move.slide ~= nil, "with no cooldown it slides again right away")
	U.Blade.swinging = true
	frames(w, "walk", 1, look * 24)
	U.Blade.swinging = false
	T.eq(Move.slide, nil, "a swing ends the slide like the original")
	frames(w, "walk", 1, look * 24)
	key(Enum.KeyCode.C)
	frames(w, "walk", 1, look * 24)
	T.ok(Move.slide ~= nil, "C slides")
	key(Enum.KeyCode.C)
	frames(w, "walk", 1, look * 24)
	T.eq(Move.slide, nil, "and C again lets go")
	frames(w, "fall", 2, look * 24)
	key(Enum.KeyCode.C)
	frames(w, "fall", 1, look * 24)
	T.ok(Move.slide ~= nil, "a slide can start in the air like the original")
	T.ok(attr("CWEBSlideAir") ~= nil, "and marks it as an air slide")
	frames(w, "walk", 4, look * 24)
	T.ok(cam.FieldOfView > fov0 + 1, "the view is wide")
	U.Blade.Settings.NoCooldown = false
	local model = U.model
	stopAll(w)
	T.ok(math.abs(cam.FieldOfView - fov0) < 0.05, "turning it off mid slide puts the view back: " .. tostring(cam.FieldOfView - fov0))
	T.eq(model and model:GetAttribute("CWEBSlideAir"), nil, "and clears the slide marks")
	noWarns("the original slide")
	cam.CFrame = CFrame.new()
end

T.section("energy_blade: slashing into walls and floors with a real material stays smooth")
do
	local touch, keys = UIS.TouchEnabled, UIS.KeyboardEnabled
	UIS.TouchEnabled, UIS.KeyboardEnabled = true, false
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 90)
	local U = genv.AtsukoEnergyBlade
	local walls = {}
	for i = 1, 6 do
		local p = Instance.new("Part")
		p.Name = "Wall" .. i
		p.Color = Color3.fromRGB(120, 120, 120)
		p.Parent = workspace
		walls[i] = p
	end
	local realRay = workspace.Raycast
	local n = 0
	workspace.Raycast = function(_, origin, dir)
		n += 1
		return { Position = origin + dir * 0.5, Normal = Vector3.new(0, 1, 0), Instance = walls[n % #walls + 1], Material = Enum.Material.Concrete, Distance = dir.Magnitude * 0.5 }
	end
	local anchors = 0
	local watch = workspace.ChildAdded:Connect(function(item)
		if item.Name == "Part" and item.Transparency == 1 and item.Size == Vector3.new(0.2, 0.2, 0.2) then
			anchors += 1
		end
	end)
	local before = n
	click(true)
	frames(w, "idle", 4)
	click(false)
	frames(w, "idle", 30)
	watch:Disconnect()
	workspace.Raycast = realRay
	T.ok(n - before > 0, "the swing swept through the walls")
	T.ok(#U.Blade.points <= 18, "a phone sweeps with fewer rays: " .. #U.Blade.points)
	noWarns("hitting walls with a real material")
	T.ok(anchors >= 1, "a wall hit still makes its sound")
	T.ok(anchors <= 3, "and no more than three per swing, however many parts it cuts: " .. anchors)
	for _, p in ipairs(walls) do
		p:Destroy()
	end
	stopAll(w)
	UIS.TouchEnabled, UIS.KeyboardEnabled = touch, keys
end

T.section("energy_blade: the hitbox view starts off")
do
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 90)
	local U = genv.AtsukoEnergyBlade
	T.eq(U.Blade.Settings.HitboxVisual, false, "the hitbox view is off unless you turn it on")
	stopAll(w)
end

T.section("energy_blade: it fights the dummy")
do
	local Dummy = loadstring(readsource("Hub/modules/dummy.lua"), "=dummy")()
	Dummy.init({
		Core = {
			ownerKeyPresent = function()
				return false
			end,
			loadModule = function(n)
				return loadmodule("Hub/modules/" .. n .. ".lua")
			end,
		},
		LP = game:GetService("Players").LocalPlayer,
		X = {},
		jsonEncode = jsonencode,
		jsonDecode = jsondecode,
	})
	local api = Dummy.api()
	local hubWas = genv.AtsukoHub
	genv.AtsukoHub = setmetatable({ DummyIfLoaded = function()
		return api
	end, Dummy = function()
		return api
	end }, { __index = type(hubWas) == "table" and hubWas or nil })
	local w = start("Scripts/Hat/EnergyBlade.lua")
	frames(w, "idle", 120)
	table.clear(warns)
	local U = genv.AtsukoEnergyBlade
	local L = Dummy._state()
	T.ok(L.binding ~= nil, "the blade finds the dummy brain by itself")
	T.eq(L.fight, true, "and the dummy fights back by default")
	local practice = cmdOf("eb", "practicedummynoaltneeded")
	T.ok(practice ~= nil, "a Practice dummy switch, no alt needed")
	practice.run(nil, { state = true })
	frames(w, "idle", 2)
	local bot = Dummy.bot()
	T.ok(bot ~= nil, "it spawns in front of you")
	local root = U.parts.HumanoidRootPart.CFrame
	T.ok(root:PointToObjectSpace(bot.cf.Position).Z < -5, "right in front")
	Dummy.setFight(false)
	bot.cf = root * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.pi, 0)
	local torso = bot.proxy.parts.Torso
	local realRay = workspace.Raycast
	workspace.Raycast = function(_, origin, dir)
		return { Position = origin + dir * 0.5, Normal = Vector3.new(0, 1, 0), Instance = torso, Material = Enum.Material.SmoothPlastic, Distance = dir.Magnitude * 0.5 }
	end
	local hp = bot.hp
	click(true)
	frames(w, "idle", 3)
	click(false)
	frames(w, "idle", 20)
	workspace.Raycast = realRay
	T.ok(bot.hp < hp, "a slash hurts the dummy right away: " .. bot.hp)
	T.ok(bot.state == "hurt" or bot.state == "free", "it flinches")
	noWarns("slashing the dummy")
	frames(w, "idle", 60)

	local onHit = L.binding.onPlayerHit
	local myHp = 100
	T.eq(onHit({ dmg = 12, kind = "slash", from = bot.cf }), "hit", "the dummy's slash hits you")
	frames(w, "idle", 2)
	T.ok(U.Blade.frozen > 0, "you flinch for a moment")
	frames(w, "idle", 60)
	T.eq(U.Blade.frozen, 0, "and recover")
	U.model:SetAttribute("CWParrying", true)
	T.eq(onHit({ dmg = 12, kind = "slash", from = bot.cf }), "parried", "a parry at the right time stops its hit")
	U.model:SetAttribute("CWParrying", nil)
	for _ = 1, 12 do
		onHit({ dmg = 12, kind = "slash", from = bot.cf })
		frames(w, "idle", 40)
	end
	frames(w, "idle", 200)
	T.eq(U.Blade.frozen, 0, "even after being knocked down you get back up")
	noWarns("getting hit by the dummy")

	bot.cf = U.parts.HumanoidRootPart.CFrame * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0)
	bot:setState("free")
	key(Enum.KeyCode.G)
	frames(w, "idle", 6)
	T.eq(bot.state, "victim", "a glory kill grabs the dummy in front of you")
	frames(w, "idle", 400)
	T.ok(bot.state == "dead" or bot.state == "spawn" or bot.state == "free", "and finishes it: " .. bot.state)
	T.eq(U.Blade.frozen, 0)
	noWarns("glory kill on the dummy")

	local EBD = U.EBDummy
	local function readyBot()
		for _ = 1, 60 do
			if bot.state == "free" then
				break
			end
			frames(w, "idle", 10)
		end
		bot.cf = U.parts.HumanoidRootPart.CFrame * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.pi, 0)
		return bot.state == "free"
	end
	T.ok(readyBot(), "the dummy is back on its feet")
	T.ok(EBD ~= nil and EBD.buttonOn == true, "a Drag button shows up while a dummy is around")
	T.eq(EBD.buttonTitle, "Drag")
	key(Enum.KeyCode.H)
	frames(w, "idle", 2)
	T.eq(EBD.drag and EBD.drag.phase, "grab", "H reaches for its collar")
	T.ok(U.Blade.frozen > 0, "while you grab it")
	frames(w, "idle", 24)
	T.eq(bot.state, "dragged", "it gets yanked off its feet")
	T.eq(EBD.drag and EBD.drag.phase, "hold", "you hold it by the collar")
	T.eq(U.Blade.frozen, 0, "and can walk again")
	T.eq(U.model:GetAttribute("CWEBSkillSpeed"), 16 * 0.6, "a bit slower while dragging")
	T.eq(EBD.buttonTitle, "Throw", "the button turns into Throw")
	local hrp = U.parts.HumanoidRootPart.CFrame
	local rel = hrp:PointToObjectSpace(EBD.hand())
	T.ok(rel.Z > 0.2 and rel.X < -0.8, "your left hand holds it down behind you: " .. tostring(rel))
	frames(w, "idle", 30)
	T.ok(U.parts.Torso.CFrame.UpVector:Dot(U.parts.HumanoidRootPart.CFrame.UpVector) > 0.82, "you lean into the pull but stay upright: " .. U.parts.Torso.CFrame.UpVector:Dot(U.parts.HumanoidRootPart.CFrame.UpVector))
	local behind = hrp:PointToObjectSpace(bot.cf.Position)
	T.ok(behind.Z > 1, "the dummy trails behind you: " .. tostring(behind))
	frames(w, "idle", 10)
	key(Enum.KeyCode.H)
	frames(w, "idle", 2)
	T.eq(EBD.drag and EBD.drag.phase, "throw", "H again throws it")
	frames(w, "idle", 12)
	T.eq(bot.state, "flying", "it flies off")
	frames(w, "idle", 40)
	T.ok(bot.state == "down" or bot.state == "spawn" or bot.state == "free", "and lands: " .. bot.state)
	T.eq(EBD.drag, nil)
	T.eq(U.model:GetAttribute("CWEBSkillSpeed"), nil, "your speed is back")
	frames(w, "idle", 10)
	T.ok(U.parts.Torso.CFrame.UpVector:Dot(U.parts.HumanoidRootPart.CFrame.UpVector) > 0.95, "and your body goes back to normal")
	T.eq(U.Blade.frozen, 0)
	T.ok(readyBot())
	key(Enum.KeyCode.H)
	frames(w, "idle", 26)
	T.eq(EBD.drag and EBD.drag.phase, "hold")
	click(true)
	frames(w, "idle", 3)
	click(false)
	frames(w, "idle", 6)
	T.eq(EBD.drag, nil, "swinging the blade drops it")
	T.ok(bot.state ~= "dragged", "it falls out of your hand: " .. bot.state)
	T.eq(U.model:GetAttribute("CWEBSkillSpeed"), nil)
	frames(w, "idle", 60)
	bot.cf = U.parts.HumanoidRootPart.CFrame * CFrame.new(0, 0, -30)
	frames(w, "idle", 2)
	T.eq(EBD.dragPress(), false, "too far away to grab")
	noWarns("dragging the dummy")

	practice.run(nil, { state = false })
	frames(w, "idle", 2)
	T.eq(EBD.buttonOn, false, "the Drag button goes away with the dummy")
	T.eq(Dummy.bot(), nil, "turning Practice dummy off removes it")
	stopAll(w)
	T.eq(L.binding, nil, "stopping the blade lets the dummy go")
	genv.AtsukoHub = hubWas
	Dummy.destroy()
end
