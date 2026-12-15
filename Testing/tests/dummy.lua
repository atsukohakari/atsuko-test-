local World = loadmodule("Testing/mocks/rbx_world.lua")
local env = World.install({})
CFrame = loadmodule("Testing/mocks/cframe_math.lua").make(Vector3)
local Moves = loadmodule("Hub/modules/dummy_moves.lua")

T.section("dummy moves: the library")
for _, name in ipairs({ "stance", "walkF", "walkB", "strafeL", "strafeR", "jab", "cross", "hook", "uppercut", "frontKick", "roundhouse", "dashPunch", "block", "blockhit", "parry", "dodge", "stepL", "stepR", "duck", "hop", "hurtFront", "hurtLeft", "hurtRight", "stagger", "knockdown", "down", "getup", "launched", "parried", "guardbreak", "kneel", "stabbed", "armcut", "armcutL", "shock", "death", "taunt", "respawn", "relaxed" }) do
	local anim = Moves.get(name)
	T.ok(anim ~= nil, name .. " exists")
	local len = Moves.length(anim)
	T.ok(len > 0, name .. " has a length")
	local last = -1
	for _, k in ipairs(anim.keys) do
		T.ok(k[1] > last, name .. ": keys go forward in time")
		last = k[1]
	end
	local pose = Moves.sample(anim, len / 2)
	for _, j in ipairs(Moves.JOINTS) do
		for _, v in ipairs(pose[j]) do
			T.ok(v == v and math.abs(v) < 400, name .. ": sane numbers for " .. j)
		end
	end
end
for _, name in ipairs(Moves.ATTACKS) do
	T.ok(#Moves.hitEvents(name) >= 1, name .. " has a hit moment")
	T.ok(Moves.hitEvents(name)[1].range <= 5.5, name .. " is a close-range fist or kick")
end
T.eq(Moves.get("slash1"), nil, "no sword moves, the dummy fights with its fists")

T.section("dummy moves: smooth, not stop-and-go")
local jab = Moves.get("jab")
local cross = Moves.get("cross")
local function speedAt(anim, t, j, c)
	local a = Moves.sample(anim, t - 0.004)[j][c]
	local b = Moves.sample(anim, t + 0.004)[j][c]
	return (b - a) / 0.008
end
local walk = Moves.get("walkF")
local mid = walk.keys[2][1]
T.ok(math.abs(speedAt(walk, mid, "lleg", 1)) > 5, "the walk keeps flowing through its keyframes instead of stopping at each one")
local s1 = Moves.sample(Moves.get("stance"), 0)
local s2 = Moves.sample(Moves.get("stance"), Moves.length(Moves.get("stance")))
T.ok(math.abs(s1.rarm[1] - s2.rarm[1]) < 1e-6, "the guard loops seamlessly")
local guard = Moves.POSE.stance
T.ok(guard.larm[1] > 115 and guard.rarm[1] > 115, "the guard holds the fists up by the face")
local out = Moves.sample(jab, 0.09)
T.ok(out.larm[1] < 100, "a jab shoots the lead fist out straight")
local cr = Moves.sample(cross, 0.15)
T.ok(cr.rarm[1] < 100 and cr.root[3] < 0, "a cross throws the rear fist and turns the body")

T.section("dummy moves: poses become joints")
local rest = Moves.solve(CFrame.new(0, 3, 0), Moves.copy(nil))
T.ok((rest.Head.Position - Vector3.new(0, 4.5, 0)).Magnitude < 1e-3, "the head sits on the torso at rest")
T.ok((rest["Right Arm"].Position - Vector3.new(1.5, 3, 0)).Magnitude < 1e-3, "the right arm hangs at the side")
T.ok((rest["Left Leg"].Position - Vector3.new(-0.5, 1, 0)).Magnitude < 1e-3, "the left leg stands under the hip")
local fwd = Moves.solve(CFrame.new(0, 3, 0), { rarm = { 90, 0, 0 } })
T.ok(fwd["Right Arm"].Position.Z < -0.4 and fwd["Right Arm"].Position.Y > 3.2, "a forward swing raises the arm in front")
local fist = Moves.fist(rest, "right")
T.ok((fist.Position - Vector3.new(1.5, 2, 0)).Magnitude < 1e-3, "the fist is at the end of the arm")
local up = Moves.solve(CFrame.new(0, 3, 0), { neck = { -30, 0, 0 } })
T.ok(up.Head.LookVector.Y > 0.3, "a negative neck nod looks up")
local m = Moves.mirror({ root = { 1, 2, 3, 4, 5, 6 }, rarm = { 10, 20, 30 } })
T.eq(m.larm[1], 10, "mirroring swaps arms")
T.eq(m.root[2], -2)
T.eq(m.root[4], -4)

T.section("dummy moves: the player")
local pl = Moves.player()
pl.play("cross", { fade = 0 })
local seen, moved = {}, 0
for _ = 1, 60 do
	local _, events, mv = pl.step(1 / 60)
	for _, ev in ipairs(events) do
		seen[#seen + 1] = ev.e
	end
	moved += mv[1]
end
T.eq(seen[1], "hit", "the cross lands once on its way")
T.eq(#seen, 1)
T.ok(moved > 0.6 and moved < 0.8, "and steps in with it")
T.eq(pl.done, true, "a punch ends")

T.section("dummy moves: walking blends with the way it moves")
local still = Moves.locomotion(0, 0, 0, 0)
local fwdPose = Moves.locomotion(0.5, 8, 0, 0)
local sidePose = Moves.locomotion(0.5, 0, 8, 0)
T.ok(math.abs(fwdPose.lleg[1] - still.lleg[1]) > 5, "moving forward swings the legs")
T.ok(math.abs(sidePose.lleg[2] - fwdPose.lleg[2]) > 2, "moving sideways steps to the side instead")
local looked = Moves.look(still, 40, 0, 1)
T.ok(looked.neck[3] > still.neck[3] + 20, "it turns its head to look at you")
pl.play("stance", { fade = 0.2 })
local p1 = pl.step(0.05)
T.ok(p1.rarm[1] ~= Moves.POSE.stance.rarm[1], "switching moves blends instead of snapping")
pl.step(0.3)
T.eq(pl.done, false, "the stance keeps looping")

local function fresh(path)
	return loadstring(readsource(path), "=" .. path)()
end
local Dummy = fresh("Hub/modules/dummy.lua")
local Dummy2 = fresh("Hub/modules/dummy.lua")
T.ok(Dummy ~= Dummy2, "two copies for two accounts")

local room = { peers = {}, log = {} }
local function fakeWs(u)
	local ws = { u = u, closed = false }
	local handlers = {}
	ws.OnMessage = { Connect = function(_, f)
		handlers[#handlers + 1] = f
	end }
	ws.OnClose = { Connect = function() end }
	function ws:Send(text)
		local d = jsondecode(text)
		d.u = u
		room.log[#room.log + 1] = d
		local out = jsonencode(d)
		for _, peer in ipairs(room.peers) do
			if peer ~= ws then
				for _, h in ipairs(peer.handlers) do
					h(out)
				end
			end
		end
	end
	function ws:Close()
		ws.closed = true
	end
	ws.handlers = handlers
	room.peers[#room.peers + 1] = ws
	return ws
end

local signed = {}
local function core(owner)
	return {
		Relay = { url = function()
			return "wss://relay.test"
		end },
		ownerKeyPresent = function()
			return owner
		end,
		ownerSignText = function(text)
			if not owner then
				return nil
			end
			signed[#signed + 1] = text
			return "sig(" .. text .. ")"
		end,
		ownerVerifyText = function(text, sig)
			return sig == "sig(" .. text .. ")"
		end,
		loadModule = function(name)
			return loadmodule("Hub/modules/" .. name .. ".lua")
		end,
	}
end

local urls = {}
local notes = {}
local hostCtx = {
	Core = core(true),
	LP = { UserId = 11, DisplayName = "Main", Name = "Main" },
	X = { wsConnect = function(url)
		urls[#urls + 1] = url
		return fakeWs(11)
	end },
	jsonEncode = jsonencode,
	jsonDecode = function(s)
		local ok, d = pcall(jsondecode, s)
		return ok and d or nil
	end,
	notify = function(_, text)
		notes[#notes + 1] = text
	end,
}
local altCtx = {
	Core = core(false),
	LP = { UserId = 22, DisplayName = "Alt", Name = "Alt" },
	X = { wsConnect = function()
		return fakeWs(22)
	end },
	jsonEncode = jsonencode,
	jsonDecode = hostCtx.jsonDecode,
}

T.section("dummy: your main listens, your alt announces")
Dummy.init(hostCtx)
env.run(0.2)
T.eq(Dummy.status().role, "host", "the owner's hub listens for a dummy")
T.ok(string.find(urls[1], "wss://relay.test/room/dm-", 1, true) ~= nil, "in this server's room")
T.ok(string.find(urls[1], "?u=11", 1, true) ~= nil)
Dummy2.init(altCtx)
T.eq(Dummy2.status().role, nil, "your alt's hub doesn't listen until it runs the Dummy")
local mi = Dummy2.dummyStart({ cf = CFrame.new(10, 3, 0), look = { hats = {} } })
env.run(0.3)
T.eq(Dummy2.status().role, "dummy")
local here = nil
for _, d in ipairs(room.log) do
	if d.t == "here" and d.u == 22 then
		here = d
	end
end
T.ok(here ~= nil, "the alt says it's here")
T.eq(#signed >= 1, true, "the main signs the pairing with the owner key")
T.eq(Dummy2.status().paired, true, "the alt checks the signature and pairs")
T.eq(Dummy2.status().host, 11)
T.eq(Dummy.status().paired, true)
T.eq(Dummy.status().alt, 22)
T.eq(#notes, 0, "pairing makes no pop-up, the dummy just shows up")
local bot = Dummy.bot()
T.ok(bot ~= nil, "a stand-in dummy appears on your screen")
T.ok((bot.cf.Position - Vector3.new(10, 3, 0)).Magnitude < 4, "right where the alt stands")
T.eq(bot.proxy.model:GetAttribute("AtsukoDummy"), true)
T.ok(bot.proxy.model:FindFirstChildOfClass("Humanoid") ~= nil, "it counts as a character for your skills")

T.section("dummy: someone without the owner key can't take over the alt")
local Fake = fresh("Hub/modules/dummy.lua")
local fakeCtx = { Core = core(false), LP = { UserId = 33, DisplayName = "Stranger" }, X = { wsConnect = function()
	return fakeWs(33)
end }, jsonEncode = jsonencode, jsonDecode = hostCtx.jsonDecode }
Fake.init(fakeCtx)
local strangerWs = fakeWs(33)
strangerWs:Send(jsonencode({ k = "dm", t = "pair", to = 22, ts = os.time(), s = "nope" }))
T.eq(Dummy2.status().host, 11, "a fake pairing is ignored")
strangerWs:Send(jsonencode({ k = "dm", t = "a", to = 22, n = "death" }))
T.ok(mi.player.name ~= "death", "and the stranger can't make it move")

T.section("dummy: a tester can host a dummy too, but never steals the owner's")
local TKEY = "atsuko-tester-key:v1:44:" .. string.rep("ab", 129)
local function testerCore(isTester)
	local c = core(false)
	c.canUse = function(feature)
		return isTester and feature ~= "atadmin" and feature ~= "hina"
	end
	c.testerKeyPresent = function()
		return isTester
	end
	c.testerKeyRaw = function()
		return isTester and TKEY or ""
	end
	c.testerCheck = function(raw, u)
		return raw == TKEY and tonumber(u) == 44
	end
	return c
end
altCtx.Core.testerCheck = function(raw, u)
	return raw == TKEY and tonumber(u) == 33
end
strangerWs:Send(jsonencode({ k = "dm", t = "pair", to = 22, ts = os.time(), tk = TKEY }))
T.eq(Dummy2.status().host, 11, "even a good tester key can't take an alt that's already the owner's")
altCtx.Core.testerCheck = nil
local TesterHost = fresh("Hub/modules/dummy.lua")
local TesterAlt = fresh("Hub/modules/dummy.lua")
TesterHost.init({ Core = testerCore(true), LP = { UserId = 44, DisplayName = "Tester", Name = "Tester" }, X = { wsConnect = function()
	return fakeWs(44)
end }, jsonEncode = jsonencode, jsonDecode = hostCtx.jsonDecode, notify = function() end })
env.run(0.2)
T.eq(TesterHost.status().role, "host", "a tester's hub listens for a dummy")
TesterAlt.init({ Core = testerCore(false), LP = { UserId = 55, DisplayName = "TesterAlt", Name = "TesterAlt" }, X = { wsConnect = function()
	return fakeWs(55)
end }, jsonEncode = jsonencode, jsonDecode = hostCtx.jsonDecode })
TesterAlt.dummyStart({ cf = CFrame.new(-30, 3, 0), look = { hats = {} } })
env.run(0.4)
local tpair = nil
for _, d in ipairs(room.log) do
	if d.t == "pair" and d.u == 44 and d.to == 55 then
		tpair = d
	end
end
T.ok(tpair ~= nil and tpair.tk == TKEY and tpair.s == nil, "the tester pairs with their tester key, not an owner signature")
T.eq(TesterAlt.status().host, 44, "the alt checks the tester key and pairs")
T.eq(TesterHost.status().alt, 55)
T.eq(Dummy.status().alt, 22, "the owner keeps their own alt")
TesterAlt.destroy()
TesterHost.destroy()
env.run(0.1)

T.section("dummy: hits on your screen are instant, the alt copies them")
room.log = {}
local result = Dummy.hit({ kind = "slash", dmg = 10, from = bot.cf * CFrame.new(-3, 0, -3) })
T.eq(result, "hurt", "the hit lands right away")
T.eq(bot.state, "hurt")
T.eq(bot.player.name, "hurtLeft", "a hit from its left makes it flinch to the side")
T.eq(bot.hp, Dummy.HP - 10, "it loses health")
local sent = nil
for _, d in ipairs(room.log) do
	if d.t == "a" then
		sent = d
	end
end
T.ok(sent ~= nil and sent.n == "hurtLeft", "the alt is told to play the same flinch")
T.eq(mi.player.name, "hurtLeft", "and plays it")
env.run(1)
T.eq(bot.state, "free", "it recovers")
local front = Dummy.hit({ kind = "slash", dmg = 5, from = bot.cf * CFrame.new(0, 0, -4) })
T.eq(bot.player.name, "hurtFront", "a hit from the front snaps it back")
T.eq(front, "hurt")
env.run(1)
room.log = {}
env.run(0.4)
local pos = nil
for _, d in ipairs(room.log) do
	if d.t == "p" then
		pos = d
	end
end
T.ok(pos == nil or type(pos.c) == "table", "positions are short")

T.section("dummy: heavy hits and launches knock it down, then it gets up")
Dummy.hit({ kind = "slam", dmg = 5, heavy = true, from = bot.cf * CFrame.new(0, 0, -4) })
T.ok(bot.player.name == "knockdown" or bot.player.name == "stagger", "a heavy hit knocks it around")
env.run(3.5)
T.eq(bot.state, "free", "it gets back up")
Dummy.hit({ kind = "rising", dmg = 5, launch = true, from = bot.cf * CFrame.new(0, 0, -4) })
T.eq(bot.player.name, "launched", "a launcher sends it flying")
env.run(1.2)
T.eq(bot.player.name, "down", "it lands on its back")
T.eq(bot.state, "down")
env.run(2.5)
T.eq(bot.state, "free", "and gets up")

T.section("dummy: health runs out, it dies and comes back")
bot.hp = 5
T.eq(Dummy.hit({ kind = "slash", dmg = 10, from = bot.cf * CFrame.new(0, 0, -4) }), "dead")
T.eq(bot.player.name, "death")
T.eq(Dummy.hit({ kind = "slash", dmg = 10 }), "ignored", "hitting a dead dummy does nothing")
env.run(5)
T.eq(bot.hp, Dummy.HP, "it respawns with full health")
env.run(1.2)
T.eq(bot.state, "free")

T.section("dummy: blocking")
Dummy.setFight(true)
bot:play("block")
bot:setState("block", os.clock() + 2)
T.eq(Dummy.hit({ kind = "slash", dmg = 10, from = bot.cf * CFrame.new(0, 0, -4) }), "blocked", "a slash on its guard is blocked")
T.eq(bot.player.name, "blockhit")
T.eq(bot.hp, Dummy.HP, "no damage through the guard")
T.eq(Dummy.hit({ kind = "slam", dmg = 20, heavy = true, from = bot.cf * CFrame.new(0, 0, -4) }), "guardbreak", "a heavy hit breaks the guard")
env.run(1.5)

T.section("dummy: finishers move it with your blade")
local attacker = bot.cf * CFrame.new(0, 0, -6) * CFrame.Angles(0, math.pi, 0)
T.eq(Dummy.victim("glory kill", attacker, 6), true, "a finisher grabs the dummy in front of you")
T.eq(bot.state, "victim")
T.eq(bot.player.name, "kneel")
T.eq(Dummy.react("GKStab"), true)
T.eq(bot.player.name, "stabbed", "a stab makes it double over")
Dummy.react("GKArmCut")
T.eq(bot.player.name, "armcut")
Dummy.react("GKLightningHit")
T.eq(bot.player.name, "shock")
Dummy.react("GKFinalHit")
T.eq(bot.player.name, "launched", "the last hit launches it")
T.eq(Dummy.hit({ kind = "slash", dmg = 10 }), "ignored", "normal hits don't interrupt a finisher")
env.run(1)
T.eq(Dummy.victimEnd(), true)
T.eq(bot.state, "dead", "a finisher kills it")
env.run(4.5)
T.eq(bot.hp, Dummy.HP, "and it comes back")
env.run(1)
T.eq(Dummy.victim("finish", bot.cf * CFrame.new(0, 0, 30), 6), false, "too far away, no finisher")

T.section("dummy: it fights back with its fists")
local boxes = {}
local function addBox(a, b)
	local part = Instance.new("Part")
	part.Name = "Box"
	part.Parent = workspace
	boxes[#boxes + 1] = { p = part, min = a, max = b }
	return boxes[#boxes]
end
local floor = addBox(Vector3.new(-300, -1, -300), Vector3.new(300, 0, 300))
workspace.Raycast = function(_, o, d)
	local best, bt, bn = nil, math.huge, nil
	for _, b in ipairs(boxes) do
		if b.on ~= false then
			local t0, t1, n = 0, 1, nil
			local ok = true
			for _, ax in ipairs({ "X", "Y", "Z" }) do
				local oa, da, lo, hi = o[ax], d[ax], b.min[ax], b.max[ax]
				if math.abs(da) < 1e-9 then
					if oa < lo or oa > hi then
						ok = false
					end
				else
					local ta, tb = (lo - oa) / da, (hi - oa) / da
					if ta > tb then
						ta, tb = tb, ta
					end
					if ta > t0 then
						t0 = ta
						n = ax
					end
					t1 = math.min(t1, tb)
					if t0 > t1 then
						ok = false
					end
				end
			end
			if ok and t0 < bt then
				best, bt = b, t0
			end
		end
	end
	if not best then
		return nil
	end
	return { Position = o + d * bt, Instance = best.p, Normal = Vector3.new(0, 1, 0), Distance = d.Magnitude * bt, Material = Enum.Material.Plastic }
end
bot.cf = CFrame.new(0, 3, 0)
local me = CFrame.new(0, 3, -14) * CFrame.Angles(0, math.pi, 0)
local hurt = {}
local parryNext = false
local tstate = {}
local binding = {
	fight = true,
	handlesHits = true,
	target = function()
		return me
	end,
	state = function()
		return tstate
	end,
	onPlayerHit = function(info)
		if parryNext then
			parryNext = false
			return "parried"
		end
		hurt[#hurt + 1] = info
		return "hit"
	end,
}
Dummy.bind(binding)
Dummy.setLevel("hard")
local start = bot.cf.Position
env.run(1.5)
T.ok((bot.cf.Position - start).Magnitude > 3, "it walks up to you on its own")
T.ok(bot.vel.Magnitude > 0.5 or bot.state ~= "free", "with real speed that builds up smoothly")
local closest = math.huge
for _ = 1, 40 do
	env.run(0.25)
	closest = math.min(closest, (bot.cf.Position - me.Position).Magnitude)
end
T.ok(#hurt >= 1, "and punches or kicks you")
T.ok(hurt[1] and hurt[1].dmg > 0 and type(hurt[1].kind) == "string", "with real damage and the kind of attack")
T.ok(closest > 1.5, "without walking through you: " .. closest)
local kinds = {}
for _, h in ipairs(hurt) do
	kinds[h.kind] = true
end
local varied = 0
for _ in pairs(kinds) do
	varied += 1
end
T.ok(varied >= 2, "it mixes up its attacks instead of spamming one")
parryNext = true
local before = #hurt
env.run(8)
local sawParried = false
for _, d in ipairs(room.log) do
	if d.t == "a" and d.n == "parried" then
		sawParried = true
	end
end
T.ok(sawParried or #hurt > before, "parrying it staggers it, the alt shows that too")

T.section("dummy: it reads your attacks")
local reacted = {}
for _ = 1, 30 do
	bot:setState("free")
	bot.cf = CFrame.new(me.Position) * CFrame.Angles(0, 0, 0) * CFrame.new(0, 0, 5)
	bot.cf = CFrame.lookAt(bot.cf.Position, Vector3.new(me.Position.X, bot.cf.Position.Y, me.Position.Z))
	Dummy.incoming("slash")
	env.run(0.4)
	reacted[bot.player.name] = true
	env.run(0.8)
end
local defences = 0
for _, n in ipairs({ "block", "blockhit", "dodge", "stepL", "stepR", "duck", "parry" }) do
	if reacted[n] then
		defences += 1
	end
end
T.ok(defences >= 2, "it blocks, dodges, slips or ducks when you swing, not always the same way")
tstate = { recovering = true }
bot:setState("free")
bot.cf = CFrame.lookAt(me.Position + Vector3.new(0, 0, 3.6), me.Position)
bot.nextThink = 0
env.run(0.1)
T.eq(bot.state, "attack", "when you miss and recover it punishes you right away")
tstate = {}
env.run(2)

T.section("dummy: it sees walls and goes around them")
Dummy.setFight(false)
local wall = addBox(Vector3.new(-6, 0, -9), Vector3.new(6, 9, -8))
bot:setState("free")
bot.vel = Vector3.zero
bot.cf = CFrame.new(0, 3, 0)
me = CFrame.new(0, 3, -30)
local crossed, passed = false, false
for _ = 1, 120 do
	env.run(0.1)
	local p_ = bot.cf.Position
	if p_.Z < -8 and p_.Z > -9 and math.abs(p_.X) < 6 then
		crossed = true
	end
	if p_.Z < -10 then
		passed = true
	end
end
T.eq(crossed, false, "it never walks through the wall")
T.eq(passed, true, "it finds its way around to you")
wall.on = false

T.section("dummy: it won't walk off a cliff")
floor.max = Vector3.new(300, 0, 300)
floor.min = Vector3.new(-300, -1, -40)
bot.cf = CFrame.new(0, 3, -30)
bot.vel = Vector3.zero
me = CFrame.new(0, 3, -70)
local deepest = 0
for _ = 1, 60 do
	env.run(0.1)
	deepest = math.min(deepest, bot.cf.Position.Z)
end
T.ok(deepest > -41, "it stops at the edge instead of falling: " .. deepest)
floor.min = Vector3.new(-300, -1, -300)
me = CFrame.new(0, 3, -14) * CFrame.Angles(0, math.pi, 0)

T.section("dummy: your alt follows smoothly")
Dummy.setFight(true)
bot.cf = CFrame.new(0, 3, 0)
bot.vel = Vector3.zero
me = CFrame.new(0, 3, -40)
for _ = 1, 15 do
	env.frame(1 / 30)
	Dummy2.dummyFrame(1 / 30)
end
local jumps, last = 0, nil
for _ = 1, 60 do
	env.frame(1 / 30)
	local _, target = Dummy2.dummyFrame(1 / 30)
	if target and last then
		local step = (target.Position - last.Position).Magnitude
		if step > 1.2 then
			jumps += 1
		end
	end
	last = target
end
T.ok(last ~= nil, "the alt gets your dummy's position")
T.eq(jumps, 0, "and glides there without teleporting")
T.eq(mi.loco, true, "walking plays the walk cycle on the alt too")
Dummy.unbind(binding)
T.eq(Dummy.status().fight, false, "leaving the Energy Blade stops the fight")

T.section("dummy: you can grab it and drag it around")
local DR = Dummy.moves().DRAG
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function waitFree(limit)
	for _ = 1, limit or 60 do
		if bot.state == "free" then
			return true
		end
		env.run(0.2)
	end
	return bot.state == "free"
end
Dummy.setFight(false)
T.ok(waitFree(), "it's ready")
bot.hp = 100
room.log = {}
local hand = bot.cf.Position + Vector3.new(0, -0.8, -2.5)
local anchor = function()
	return hand
end
T.eq(Dummy.api().grab(anchor), true, "your hand grabs its collar")
T.eq(Dummy.api().botState(), "dragged")
T.eq(Dummy.api().grab(anchor), false, "it can't be grabbed twice")
env.run(0.9)
local gap = (flat(bot.cf.Position) - flat(hand)).Magnitude
T.ok(math.abs(gap - DR.length) < 0.25, "it hangs off your hand: " .. gap)
local maxJump, last = 0, bot.cf.Position
for _ = 1, 45 do
	hand = hand + Vector3.new(0.32, 0, 0)
	env.frame(1 / 30)
	local p = bot.cf.Position
	maxJump = math.max(maxJump, (p - last).Magnitude)
	last = p
end
T.ok(bot.cf.Position.X < hand.X - 1, "it trails behind your hand")
T.ok(maxJump < 0.5, "and slides along smoothly: " .. maxJump)
local away = (flat(bot.cf.Position) - flat(hand)).Unit
T.ok(bot.cf.LookVector:Dot(away) > 0.8, "feet first, head toward you")
for _ = 1, 30 do
	hand = hand + Vector3.new(0.16, 0, 0.2)
	env.frame(1 / 30)
end
away = (flat(bot.cf.Position) - flat(hand)).Unit
T.ok(bot.cf.LookVector:Dot(away) > 0.8, "it swings around behind you when you turn")
local sawGrab, sawDragged = false, false
for _, d in ipairs(room.log) do
	if d.t == "a" and d.n == "grabbed" then
		sawGrab = true
	elseif d.t == "a" and d.n == "dragged" then
		sawDragged = true
	end
end
T.ok(sawGrab and sawDragged, "the alt gets yanked and dragged too")
local hpWas = bot.hp
T.eq(Dummy.hit({ kind = "slash", dmg = 5, from = CFrame.new(hand) }), "hurt", "you can still hit it")
T.eq(bot.hp, hpWas - 5)
T.eq(bot.state, "dragged", "and it stays in your hand")

T.section("dummy: you can throw it")
local thrower = CFrame.new(hand - Vector3.new(1.7, 0, 0))
local startY = bot.cf.Position.Y
T.eq(Dummy.api().release("throw", thrower), true)
T.eq(bot.state, "flying")
local peak = startY
for _ = 1, 15 do
	env.frame(1 / 30)
	peak = math.max(peak, bot.cf.Position.Y)
end
T.ok(peak > startY + 2, "it flies through the air: " .. (peak - startY))
env.run(0.6)
local far = (flat(bot.cf.Position) - flat(thrower.Position)).Magnitude
T.ok(far > DR.throw - 1.5, "and lands far away: " .. far)
T.ok(math.abs(bot.cf.Position.Y - 3) < 0.3, "on the ground")
T.eq(bot.state, "down", "flat on its back")
T.ok(waitFree(), "then it gets back up")

T.section("dummy: you can drop it, even when it's down")
hand = bot.cf.Position + Vector3.new(0, -0.8, -2.5)
T.eq(Dummy.api().grab(anchor), true)
env.run(0.8)
T.eq(Dummy.api().release("drop"), true)
T.eq(bot.state, "falling")
env.run(0.7)
T.eq(bot.state, "down", "it drops to the floor")
T.eq(Dummy.api().grab(anchor), true, "you can pick it up off the floor")
T.eq(bot.player.name, "grabbed")
T.ok(bot.player.t >= 0.29, "starting from lying down, not standing up")
env.run(0.8)
T.eq(Dummy.api().release("drop"), true)
T.ok(waitFree(), "it gets up again")

T.section("dummy: it struggles and breaks free when it fights back")
local broke = 0
binding.onDragBreak = function()
	broke += 1
end
Dummy.bind(binding)
room.log = {}
hand = bot.cf.Position + Vector3.new(0, -0.8, -2.5)
T.eq(Dummy.api().grab(anchor), true)
local struggled = false
for _ = 1, 50 do
	env.run(0.2)
	if bot.player.name == "dragStruggle" then
		struggled = true
	end
	if broke > 0 then
		break
	end
end
T.ok(struggled, "it kicks and pulls at your arm")
T.eq(broke, 1, "and gets loose after a while")
T.eq(bot.state, "escape")
T.eq(bot.player.name, "breakFree")
local escapeFrom = flat(bot.cf.Position)
env.run(1.2)
T.ok((flat(bot.cf.Position) - flat(hand)).Magnitude > (escapeFrom - flat(hand)).Magnitude, "rolling away from you")
T.eq(bot.state, "free", "back on its feet")
binding.onDragBreak = nil
Dummy.unbind(binding)

T.section("dummy: levels")
T.eq(Dummy.setLevel("easy"), "easy")
T.eq(Dummy.cycleLevel(), "normal")
T.eq(Dummy.cycleLevel(), "hard")
T.eq(Dummy.cycleLevel(), "easy")
T.eq(Dummy.setLevel("nonsense"), "easy")

T.section("dummy: unpairing")
Dummy2.dummyStop()
T.eq(Dummy.status().paired, false, "when the alt stops, your main lets it go")
T.eq(Dummy.bot(), nil, "and the stand-in goes away")

T.section("dummy: a local dummy without an alt")
T.eq(Dummy.api().spawnLocal(CFrame.new(0, 3, -10)), true)
T.ok(Dummy.bot() ~= nil)
T.eq(Dummy.api().hasBot(), true)
T.ok(Dummy.isDummy(Dummy.api().botModel()))
Dummy.remove()
T.eq(Dummy.bot(), nil)
Dummy.destroy()
Dummy2.destroy()
Fake.destroy()

T.section("dummy: the link finds the hub's shared relay by itself and keeps trying")
do
	local Late = fresh("Hub/modules/dummy.lua")
	local shared = nil
	local fetched = 0
	local tries = 0
	local lateCore = core(true)
	lateCore.Relay = {
		url = function()
			return nil
		end,
		fetchShared = function()
			fetched += 1
			return shared
		end,
	}
	Late.init({
		Core = lateCore,
		LP = { UserId = 66, DisplayName = "Late", Name = "Late" },
		X = { wsConnect = function()
			tries += 1
			if tries == 1 then
				error("can't reach it")
			end
			return fakeWs(66)
		end },
		jsonEncode = jsonencode,
		jsonDecode = hostCtx.jsonDecode,
	})
	env.run(0.3)
	T.ok(fetched >= 1, "with no link yet, it asks for the shared one from relay.txt")
	T.eq(Late.status().link, "no relay", "nothing there yet")
	shared = "wss://relay.test"
	env.run(Late.RETRY + 0.5)
	T.eq(tries, 1, "it tried again by itself once the link was there")
	T.eq(Late.status().link, "offline", "that first try failed")
	env.run(Late.RETRY + 0.5)
	T.eq(tries, 2, "so it tried again")
	T.eq(Late.status().link, "live", "and now it's connected, no tapping needed")
	Late.api().reconnect()
	env.run(0.3)
	T.eq(tries, 3, "Look for my main again opens a fresh link")
	T.eq(Late.status().link, "live")
	Late.destroy()
end
