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
genv.AtsukoHub = {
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

local emitted = 0
local plainNew = Instance.new
Instance.new = function(class, parent)
	local o = plainNew(class, parent)
	if class == "ParticleEmitter" then
		o.Emit = function(_, n)
			emitted += n
		end
	elseif class == "Part" then
		o.AssemblyAngularVelocity = Vector3.new()
	end
	return o
end

local function near(a, b, eps)
	return (a - b).Magnitude < (eps or 1e-3)
end

local function goreFolder(U)
	return U.K.fxFolder:FindFirstChild("AtsukoGore")
end

local function shapeOf(p, field)
	local m = p and p:FindFirstChild("GoreShape")
	return m and m[field] or ""
end

local function count(list, tag)
	local n = 0
	for _, m in ipairs(list) do
		if m.tag == tag then
			n += 1
		end
	end
	return n
end

local function welded(U, host, name)
	local list = {}
	local folder = U.K.fxFolder:FindFirstChild("AtsukoGore")
	for _, p in ipairs(folder and folder:GetChildren() or {}) do
		local wd = p:FindFirstChild("GoreWeld")
		if p.Name == name and wd and wd.Part0 == host and wd.Part1 == p then
			list[#list + 1] = p
		end
	end
	return list
end

T.section("r6_gore: a cut limb falls with real physics and leaves a stump that bleeds")
do
	local lp = Players.LocalPlayer
	local char = lp.Character
	if not char then
		char = Instance.new("Model")
		char.Name = lp.Name
		char.Parent = workspace
		lp.Character = char
	end
	local bc = Instance.new("BodyColors")
	bc.TorsoColor3 = Color3.fromRGB(51, 102, 153)
	bc.Parent = char
	char.FindFirstChildOfClass = function(self, c)
		for _, k in ipairs(self:GetChildren()) do
			if k.ClassName == c then
				return k
			end
		end
		return nil
	end
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	G.Settings.Art = false
	frames(w, "idle", 5)
	noWarns("R6 with gore")
	T.ok(type(G) == "table", "the gore system is there")
	T.ok(cmdOf("r6", "cut") ~= nil and cmdOf("r6", "stab") ~= nil and cmdOf("r6", "ragdoll") ~= nil and cmdOf("r6", "heal") ~= nil, "its keys show up as hub commands")
	T.ok(cmdOf("r6", "cutrightarm") ~= nil and cmdOf("r6", "cutinhalf") ~= nil, "and so do the cut buttons")
	T.eq(w.api.characters[U.K.fxFolder], U.K.fxFolder, "the rig's ground check ignores every gore piece")
	w.api.characters[U.K.fxFolder] = nil
	frames(w, "idle", 70)
	T.eq(w.api.characters[U.K.fxFolder], U.K.fxFolder, "and if the rig forgets, it's told again")
	cmdOf("r6", "bodypart").run("Right Arm")
	T.eq(G.Settings.Part, "Right Arm", "the body part picker works from a command")
	local before = U.parts["Right Arm"].CFrame
	key(Enum.KeyCode.Z)
	frames(w, "idle", 1)
	local c = G.cut["Right Arm"]
	T.ok(c ~= nil, "Z cuts the picked part off")
	T.ok(c and c.proxy.Anchored == false and c.proxy.CanCollide == true, "it becomes a loose physics part")
	T.eq(c and c.proxy.Parent, goreFolder(U), "kept in the gore folder")
	T.ok(c and near(c.proxy.CFrame.Position, before.Position, 1e-2), "starting where the arm was")
	c.proxy.CFrame = CFrame.new(6, 0.5, 2) * CFrame.Angles(0, 0, 1.4)
	frames(w, "idle", 1)
	T.ok(near(U.parts["Right Arm"].CFrame.Position, Vector3.new(6, 0.5, 2), 1e-2), "the body's arm follows it to the floor")
	local want = U.parts.Torso.CFrame:Inverse() * c.proxy.CFrame
	T.ok(near(U.K.cur.rarm.Position, want.Position, 1e-2), "and so does your real arm")
	local sock = welded(U, U.parts.Torso, "GoreBone")
	T.eq(#sock, 1, "the shoulder shows the ball of the bone")
	T.eq(sock[1] and sock[1].Material, Enum.Material.Marble, "in a bone material")
	T.eq(sock[1] and sock[1].Shape, Enum.PartType.Ball)
	local skin = welded(U, U.parts.Torso, "GoreSkin")
	T.ok(#skin >= 8, "a ragged torn skin edge all round")
	local sc = skin[1] and skin[1].Color
	T.ok(sc and math.abs(sc.R / sc.B - 1 / 3) < 0.01 and math.abs(sc.G / sc.B - 2 / 3) < 0.01 and sc.B > 0.5, "in your own skin color, a little uneven")
	T.ok(#welded(U, U.parts.Torso, "GoreFat") >= 4, "lumps of fat under the skin")
	local muscle = welded(U, U.parts.Torso, "GoreMuscle")
	T.ok(#muscle == 1 and muscle[1].Material == Enum.Material.Fabric, "muscle with its fibres")
	T.ok(#welded(U, U.parts.Torso, "GoreMeat") >= 4, "torn into chunks")
	T.ok(#welded(U, U.parts.Torso, "GoreSinew") >= 2 and #welded(U, U.parts.Torso, "GoreSkinFlap") >= 1, "with sinew and skin flaps hanging")
	T.ok(#welded(U, U.parts.Torso, "GoreArteryHole") == 1, "and the open artery")
	local glaze = welded(U, U.parts.Torso, "GoreGlaze")
	T.ok(#glaze >= 1 and glaze[1].Material == Enum.Material.Glass and glaze[1].Reflectance > 0, "all wet with blood")
	local meat = welded(U, U.parts.Torso, "GoreMeat")[1]
	T.ok(meat and meat:FindFirstChild("GoreShape") and meat.GoreShape.MeshType == Enum.MeshType.Sphere, "the muscle is round and lumpy, not boxes")
	local shaft = welded(U, U.parts["Right Arm"], "GoreBone")
	T.ok(#shaft == 1 and shaft[1].Shape == Enum.PartType.Cylinder, "the arm's end shows the cut bone shaft")
	T.ok(#welded(U, U.parts["Right Arm"], "GoreMarrow") == 1 and #welded(U, U.parts["Right Arm"], "GoreSplinter") >= 2, "with marrow and splinters")
	local anyGore = welded(U, U.parts.Torso, "GoreMuscle")[1]
	T.ok(anyGore and anyGore.CanCollide == false and anyGore.CanQuery == false and anyGore.Anchored == false and anyGore.Massless == true, "none of it is solid or weighs anything")
	T.ok(#G.bleeders >= 2, "both ends bleed")
	T.ok(emitted > 0, "with the model's blood particles")
	frames(w, "idle", 45)
	T.ok(#G.pools > 0, "blood pools on the floor under you")
	T.ok(G.pools[1] and G.pools[1].size > 0.2, "and they spread")
	T.ok(G.blood < 100, "you lose blood while you bleed")
	T.ok(#G.streaks > 0 and G.streaks[1].len > 0, "and it runs down your side")
	toasts = {}
	key(Enum.KeyCode.Z)
	T.ok(toastHas("already gone"), "cutting it again just says it's gone")
	noWarns("cutting")
	stopAll(w)
	T.eq(goreFolder(U), nil, "stopping cleans every piece away")
	T.eq(w.api.characters[U.K.fxFolder], nil, "and lets the ground check go")
	T.ok(restOK(w), "and puts your body back")
	noWarns("stopping")
end

T.section("r6_gore: without legs you crawl, and heal puts everything back")
do
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	frames(w, "idle", 3)
	T.ok(G.cutLimb("Right Leg"), "the right leg comes off")
	frames(w, "idle", 2)
	T.eq(w.api.ws, 6, "with one leg you hop slowly")
	T.ok(G.cutLimb("Left Leg"), "then the left")
	frames(w, "idle", 2)
	T.eq(w.api.ws, 4, "with none you crawl")
	T.eq(w.api.jp, 0, "and can't jump")
	local root = U.parts.HumanoidRootPart.CFrame
	T.ok(U.parts.Torso.CFrame.Position.Y > root.Position.Y - 2, "you sink down smoothly instead of snapping")
	frames(w, "idle", 40)
	root = U.parts.HumanoidRootPart.CFrame
	T.ok(math.abs(U.parts.Torso.CFrame.Position.Y - (root.Position.Y - 2.45)) < 1e-2, "your body drops to the floor")
	T.ok(U.parts.Torso.CFrame.UpVector.Y < 0.4, "lying face down")
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	T.eq(next(G.cut), nil, "H heals every cut")
	T.eq(#G.bleeders, 0, "stops the bleeding")
	T.eq(#G.marks, 0, "and closes the wounds")
	T.eq(G.blood, 100, "with your blood back")
	T.eq(w.api.ws, 16, "you walk normally again")
	T.eq(G.active(), false, "and the gore lets go of the body")
	T.ok(near(U.parts.Torso.CFrame.Position, root.Position, 1e-2), "standing again")
	local motor = U.parts.Torso:FindFirstChild("Right Shoulder")
	motor.Transform = CFrame.Angles(0, 0, 0.7)
	frames(w, "idle", 1)
	local want = motor.C0 * CFrame.Angles(0, 0, 0.7) * motor.C1:Inverse()
	T.ok(near(U.K.cur.rarm.Position, want.Position, 1e-3), "and the animations drive it again")
	noWarns("crawl and heal")
	stopAll(w)
end

T.section("r6_gore: X stabs a knife in and X pulls it out")
do
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	frames(w, "idle", 3)
	G.Settings.Part = "Torso"
	key(Enum.KeyCode.X)
	T.eq(G.act and G.act.kind, "stab", "X starts a stab")
	T.eq(G.act and G.act.hand, "Right Arm", "with the right hand")
	frames(w, "idle", 6)
	T.ok(U.parts["Right Arm"].CFrame.UpVector.Y < 0.5, "the arm winds up")
	frames(w, "idle", 10)
	T.eq(G.knife.state, "stuck", "the knife goes in")
	T.eq(G.knife.limb, "Torso", "into the torso")
	T.ok(count(G.marks, "stab") >= 2, "leaving a wound")
	T.eq(#welded(U, U.parts.Torso, "GoreStabLip"), 2, "a slit with its edges")
	T.ok(G.knife.local_cf.Position.Z < -0.4, "the grip sits outside your chest")
	T.ok(G.knife.local_cf.LookVector.Z > 0.3, "with the blade pointing in")
	T.eq(G.knifeHat.Disable, nil, "a sword hat you wear becomes the knife")
	T.eq(G.knifeHat.Limb, "Torso", "stuck in your torso")
	frames(w, "idle", 30)
	T.eq(G.act, nil, "the hand lets go")
	T.eq(G.knife.state, "stuck", "and the knife stays in")
	local stuckBleeds = #G.bleeders
	key(Enum.KeyCode.X)
	T.eq(G.act and G.act.kind, "pull", "X again pulls it out")
	frames(w, "idle", 25)
	T.eq(G.knife.state, "hand", "the knife is back in your hand")
	T.ok(#G.bleeders > stuckBleeds, "and the wound gushes")
	T.ok(G.knife.bloody == true, "the blade is bloody")
	frames(w, "idle", 150)
	T.eq(G.knife.state, "away", "after a while you put it away")
	T.eq(G.knifeHat.Disable, true, "and the knife hat goes back")
	noWarns("stabbing")
	stopAll(w)
end

T.section("r6_gore: ragdoll, broken bones and fall damage")
do
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	G.Settings.Art = false
	frames(w, "idle", 3)
	key(Enum.KeyCode.C)
	frames(w, "idle", 1)
	local rag = G.ragdoll
	T.ok(rag ~= nil, "C drops you into a ragdoll")
	local n, joints = 0, 0
	for _ in pairs(rag.parts) do
		n += 1
	end
	for _, j in pairs(rag.joints) do
		if j.c.ClassName == "BallSocketConstraint" then
			joints += 1
		end
	end
	T.eq(n, 6, "every body part is simulated")
	T.eq(joints, 5, "held together at the joints")
	T.eq(w.api.ws, 0, "you can't walk while down")
	rag.parts.Torso.CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(-1.5, 0, 0)
	frames(w, "idle", 1)
	T.ok(near(U.parts.Torso.CFrame.Position, Vector3.new(0, 0.5, 0), 1e-2), "the body lies where the ragdoll fell")
	key(Enum.KeyCode.C)
	frames(w, "idle", 25)
	T.eq(G.ragdoll, nil, "C again gets you up")
	T.eq(G.active(), false, "smoothly back to standing")
	T.eq(w.api.ws, 16)
	G.Settings.Part = "Left Leg"
	key(Enum.KeyCode.B)
	frames(w, "idle", 2)
	T.ok(G.broken["Left Leg"] ~= nil, "B breaks the picked bone")
	T.eq(w.api.ws, 9, "you limp on a broken leg")
	T.eq(#welded(U, U.parts["Left Leg"], "GoreShard"), 1, "the bone pokes out")
	T.ok(#welded(U, U.parts["Left Leg"], "GoreSplinter") >= 2, "splintered")
	T.eq(#welded(U, U.parts["Left Leg"], "GoreBruise"), 3, "with a bruise fading from dark to yellow around it")
	T.ok(#welded(U, U.parts["Left Leg"], "GoreSkinTear") >= 3, "and torn skin")
	key(Enum.KeyCode.V)
	T.eq(G.xray, true, "V shows your skeleton")
	local xr = 0
	for _, a in ipairs(U.parts.Torso:GetChildren()) do
		if a.Name == "XRay" and a.Visible == true and a.AlwaysOnTop == true then
			xr += 1
		end
	end
	T.ok(xr >= 8, "drawn through your body")
	key(Enum.KeyCode.V)
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	w.api.cframes[w.api.V.HumanoidRootPart] = CFrame.new(0, 90, 0)
	frames(w, "fall", 3, Vector3.new(0, -95, 0))
	w.api.cframes[w.api.V.HumanoidRootPart] = CFrame.new(0, 3, 0)
	frames(w, "idle", 2)
	T.ok(G.ragdoll ~= nil, "a long fall knocks you down")
	T.ok(G.broken["Right Leg"] ~= nil and G.broken["Left Leg"] ~= nil, "and breaks your legs")
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	w.api.cframes[w.api.V.HumanoidRootPart] = CFrame.new(0, 12, 0)
	frames(w, "jump", 3, Vector3.new(0, 30, 0))
	frames(w, "fall", 3, Vector3.new(0, -30, 0))
	w.api.cframes[w.api.V.HumanoidRootPart] = CFrame.new(0, 3, 0)
	frames(w, "idle", 2)
	T.eq(G.ragdoll, nil, "a normal jump doesn't hurt")
	T.eq(next(G.broken), nil)
	G.Settings.FallDamage = false
	T.eq(G.fall(200, 150), 0, "fall damage can be turned off")
	noWarns("ragdoll and bones")
	stopAll(w)
end

T.section("r6_gore: cut in half, blow apart and bleeding out")
do
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	frames(w, "idle", 3)
	cmdOf("r6", "cutinhalf").run()
	frames(w, "idle", 1)
	T.eq(G.half, true, "the cut in half button works")
	T.ok(G.ragdoll and G.ragdoll.parts.Torso and not G.ragdoll.parts["Right Leg"], "your top half falls")
	T.eq(G.cut["Right Leg"], nil, "while your legs stand a moment")
	frames(w, "idle", 40)
	T.ok(G.cut["Right Leg"] ~= nil and G.cut["Left Leg"] ~= nil, "then they fall too")
	key(Enum.KeyCode.C)
	T.ok(G.ragdoll ~= nil, "you can't stand up in two pieces")
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	T.eq(G.half, nil)
	key(Enum.KeyCode.G)
	frames(w, "idle", 1)
	T.ok(G.blowing ~= nil and next(G.cut) == nil, "G first swells and shakes before it bursts")
	T.ok(U.parts.Torso:FindFirstChild("GoreGlow") ~= nil, "glowing red from inside")
	frames(w, "idle", 24)
	local cuts = 0
	for _ in pairs(G.cut) do
		cuts += 1
	end
	T.eq(cuts, 5, "G blows every part off")
	T.ok(G.ragdoll ~= nil and G.ragdoll.untilT == nil, "and you stay down")
	local bits = 0
	for _, p in ipairs(goreFolder(U):GetChildren()) do
		if p.Name == "GoreChunk" then
			bits += 1
		end
	end
	T.ok(bits >= 4, "bone and flesh fly out")
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	T.eq(G.ragdoll, nil, "heal fixes even that")
	G.blood = 21
	G.cutLimb("Left Arm")
	frames(w, "idle", 90)
	T.eq(G.out, true, "losing too much blood makes you pass out")
	T.ok(G.ragdoll ~= nil, "and collapse")
	T.ok(workspace.CurrentCamera:FindFirstChild("AtsukoGoreVision") ~= nil, "your vision goes grey")
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	T.eq(G.out, nil, "heal wakes you up")
	T.eq(workspace.CurrentCamera:FindFirstChild("AtsukoGoreVision"), nil, "with clear vision")
	noWarns("half, boom and blood loss")
	stopAll(w)
end

T.section("r6_gore: realistic textures and meshes")
do
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	G.Settings.Art = true
	G.Art.load()
	frames(w, "idle", 3)
	T.eq(G.Art.ready, true, "the gore textures and meshes load")
	T.ok(files["Atsuko Hub/assets/gore1/flesh.png"] ~= nil and files["Atsuko Hub/assets/gore1/cap.mesh"] ~= nil, "and are kept for next time")
	G.cutLimb("Right Arm")
	frames(w, "idle", 2)
	local cap = welded(U, U.parts.Torso, "GoreMuscle")[1]
	local sm = cap and cap:FindFirstChild("GoreShape")
	T.ok(sm and sm.MeshType == Enum.MeshType.FileMesh and string.find(shapeOf(cap, "MeshId"), "cap.mesh", 1, true) ~= nil and string.find(shapeOf(cap, "TextureId"), "stump.png", 1, true) ~= nil, "the stump is a torn flesh mesh with a real texture")
	local meat = welded(U, U.parts.Torso, "GoreMeat")[1]
	T.ok(meat and string.find(shapeOf(meat, "MeshId"), "lump", 1, true) ~= nil and string.find(shapeOf(meat, "TextureId"), "flesh.png", 1, true) ~= nil, "with lumps of textured meat")
	local fat = welded(U, U.parts.Torso, "GoreFat")[1]
	T.ok(fat and string.find(shapeOf(fat, "TextureId"), "fat.png", 1, true) ~= nil, "and fat")
	local bone = welded(U, U.parts["Right Arm"], "GoreBone")[1]
	T.ok(bone and string.find(shapeOf(bone, "MeshId"), "shard", 1, true) ~= nil and string.find(shapeOf(bone, "TextureId"), "bone.png", 1, true) ~= nil, "the arm shows a jagged broken bone")
	T.ok(meat and meat.Material == Enum.Material.SmoothPlastic and meat.Reflectance > 0, "wet, not plastic glass")
	G.breakBone("Left Leg")
	frames(w, "idle", 2)
	local gash = welded(U, U.parts["Left Leg"], "GoreGash")[1]
	local gd = gash and gash:FindFirstChild("GoreDecal")
	T.ok(gash and gash.Transparency == 1 and gd and string.find(gd.Texture or "", "gash.png", 1, true) ~= nil and gd.Face == Enum.NormalId.Top, "a broken bone tears the skin open")
	T.ok(#welded(U, U.parts["Left Leg"], "GoreBruise") == 1, "with a bruise")
	frames(w, "idle", 45)
	local pool = G.pools[1]
	T.ok(pool and pool.blobs[1].decal and string.find(pool.blobs[1].decal.Texture or "", "pool.png", 1, true) ~= nil, "blood pools look like real blood")
	local wall = G.splat(Vector3.new(0, 2, 6), Vector3.new(0, 0, -1), 1.5)
	T.ok(wall and wall.Anchored and wall:FindFirstChild("GoreDecal") and near(wall.CFrame.UpVector, Vector3.new(0, 0, -1), 1e-3), "blood splatters stick to walls")
	G.Settings.Art = false
	G.cutLimb("Left Arm")
	frames(w, "idle", 1)
	local plain = welded(U, U.parts["Left Arm"], "GoreBone")[1]
	T.ok(plain and plain:FindFirstChild("GoreShape") == nil and plain.Shape == Enum.PartType.Cylinder, "turning it off goes back to the simple look")
	noWarns("realistic gore")
	stopAll(w)
	for path in pairs(files) do
		if string.find(path, "gore1", 1, true) then
			files[path] = nil
		end
	end
	local plainRead = genv.AtsukoHubRead
	genv.AtsukoHubRead = function(path)
		if string.find(path, "_data/gore/", 1, true) then
			return "not a file"
		end
		return plainRead(path)
	end
	local w2 = start("Scripts/Hat/R6.lua")
	local G2 = genv.AtsukoR6.Gore
	frames(w2, "idle", 3)
	T.eq(G2.Art.ready, false, "if the textures can't load")
	G2.cutLimb("Right Arm")
	frames(w2, "idle", 1)
	local m2 = welded(genv.AtsukoR6, genv.AtsukoR6.parts.Torso, "GoreMuscle")[1]
	T.ok(m2 and m2.Material == Enum.Material.Fabric, "the gore still works with the simple look")
	genv.AtsukoHubRead = plainRead
	noWarns("gore without textures")
	stopAll(w2)
end

T.section("r6_gore: smooth arm snap, stab and ragdoll physics")
do
	local lp = Players.LocalPlayer
	local body = Instance.new("Part")
	body.Name = "RealTorso"
	body.Parent = lp.Character
	local w = start("Scripts/Hat/R6.lua")
	local U = genv.AtsukoR6
	local G = U.Gore
	frames(w, "idle", 3)
	G.Settings.Part = "Right Arm"
	key(Enum.KeyCode.B)
	T.eq(G.act and G.act.kind, "snap", "B on an arm grabs it with the other hand")
	T.eq(G.act and G.act.hand, "Left Arm")
	frames(w, "idle", 12)
	T.eq(G.broken["Right Arm"], nil, "it strains before it gives")
	T.ok(math.abs(U.parts["Right Arm"].CFrame.UpVector.Y) < 0.45, "the arm is held out in front")
	frames(w, "idle", 8)
	T.ok(G.broken["Right Arm"] ~= nil, "then it snaps")
	T.ok(#welded(U, U.parts["Right Arm"], "GoreShard") == 1, "the bone pokes out")
	frames(w, "idle", 30)
	T.eq(G.act, nil, "the other hand lets go")
	T.eq(G.blends["Right Arm"], nil, "and the broken arm drops limp")
	key(Enum.KeyCode.H)
	frames(w, "idle", 30)
	G.Settings.Part = "Torso"
	key(Enum.KeyCode.X)
	frames(w, "idle", 16)
	T.eq(G.knife.state, "stuck", "the stab still lands")
	T.ok(G.jolts.Torso ~= nil, "and your body flinches from it")
	key(Enum.KeyCode.H)
	frames(w, "idle", 40)
	key(Enum.KeyCode.C)
	frames(w, "idle", 1)
	local rag = G.ragdoll
	local guarded = false
	for _, c in ipairs(rag.parts.Torso:GetChildren()) do
		if c.ClassName == "NoCollisionConstraint" and c.Part1 == body then
			guarded = true
		end
	end
	T.ok(guarded, "the ragdoll never collides with your real body")
	local fast = 0
	for _, p in pairs(rag.parts) do
		if p.AssemblyLinearVelocity.Magnitude > 60 then
			fast += 1
		end
	end
	T.eq(fast, 0, "and starts without a violent fling")
	local before = w.api.cframes[w.api.V.HumanoidRootPart].Position
	rag.parts.Torso.CFrame = CFrame.new(before.X + 6, 0.5, before.Z) * CFrame.Angles(-1.5, 0, 0)
	frames(w, "idle", 1)
	local after = w.api.cframes[w.api.V.HumanoidRootPart].Position
	T.ok(after.X > before.X + 0.01 and after.X < before.X + 3, "you follow your body smoothly, no camera jumps")
	frames(w, "idle", 60)
	after = w.api.cframes[w.api.V.HumanoidRootPart].Position
	T.ok(math.abs(after.X - (before.X + 6)) < 0.5, "and catch up with it")
	noWarns("snap, stab and ragdoll")
	stopAll(w)
	body:Destroy()
end
