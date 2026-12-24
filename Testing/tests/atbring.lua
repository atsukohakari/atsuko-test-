local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local env = Mock.install()
local Signal = env.Signal
local OWNER = 10959525032

local function rig(pos)
	local c = { hum = { Sit = false }, root = { Position = pos, AssemblyLinearVelocity = Vector3.new(0, 9, 0) } }
	function c:FindFirstChild(n)
		return n == "HumanoidRootPart" and self.root or nil
	end
	function c:FindFirstChildOfClass(n)
		return n == "Humanoid" and self.hum or nil
	end
	function c:PivotTo(cf)
		self.at = cf
	end
	return c
end

local function player(id, name, pos)
	return { UserId = id, Name = name, DisplayName = name .. "Display", Character = rig(pos), Chatted = Signal.new() }
end

local function boot(meId, hasKey, verify)
	if hasKey == nil then
		hasKey = meId == OWNER
	end
	local said, sent, registered = {}, {}, {}
	local owner = player(OWNER, "AtsukoHakari", Vector3.new(100, 5, 50))
	local me = meId == OWNER and owner or player(meId, "Bobby", Vector3.new(0, 5, 0))
	local list = { owner, me, player(444, "Alice", Vector3.new(9, 5, 9)) }
	if me == owner then
		list[2] = player(222, "Bobby", Vector3.new(0, 5, 0))
	end
	local ctx = {
		Core = {
			OWNER_ID = OWNER,
			OWNER_TAG = "Atsuko Hakari",
			ownerKeyPresent = function()
				return hasKey == true
			end,
			verifyOwner = verify or function(p) return p.sig == "ok" and tonumber(p.u) == OWNER end,
			notices = { invite = function(_, name, respond)
				registered.respond = respond
				registered.host = name
				return true
			end },
			Dispatch = { register = function(_, id, kind, cmds, opts)
				registered = { id = id, kind = kind, cmds = cmds, opts = opts }
				return {}
			end },
			Chat = {
				keyHex = "abc",
				sTopic = "atsukohub-s-x",
				payload = function(kind, ch, text)
					return { k = kind, c = ch, t = text, u = tostring(meId) }
				end,
				publish = function(p)
					sent[#sent + 1] = p
					return true
				end,
			},
		},
		LP = me,
		TextChatService = { MessageReceived = Signal.new() },
		Players = {
			PlayerAdded = Signal.new(),
			GetPlayers = function()
				return list
			end,
			GetPlayerByUserId = function(_, id)
				for _, p in ipairs(list) do
					if p.UserId == id then
						return p
					end
				end
				return nil
			end,
		},
		notify = function(title, text)
			said[#said + 1] = title .. ": " .. text
		end,
	}
	local Bring = loadmodule("Hub/modules/atbring.lua")
	Bring.init(ctx)
	return Bring, ctx, owner, me, said, sent, registered, list
end

local function relay(who, extra)
	local p = { k = "bringInvite", c = "s", sig = "ok", u = tostring(OWNER), ts = os.time(), t = who }
	for k, v in pairs(extra or {}) do
		p[k] = v
	end
	return p
end

T.section("atbring: Bobby's hub only listens to Atsuko's hidden message")
local Bring, ctx, owner, me, said, _, prompt = boot(222)
T.eq(Bring.relayed(relay("bobby", { u = "333" })), false, "someone else sending it does nothing")
T.eq(Bring.relayed(relay("alice")), false, "Atsuko bringing someone else leaves Bobby alone")
T.eq(Bring.relayed(relay("bobby", { ts = os.time() - 600 })), false, "an old one from earlier is ignored")
T.eq(Bring.relayed(relay("bobby", { k = "msg" })), false)
T.eq(me.Character.at, nil)

T.section("atbring: invitation requires explicit acceptance")
T.eq(Bring.relayed(relay("bob")), false, "partial recipient names are rejected")
T.eq(Bring.relayed(relay("bobby", { c = "g" })), false)
T.eq(Bring.relayed(relay("bobby", { k = "bring" })), false)
T.eq(Bring.relayed(relay("bobby")), true)
T.eq(prompt.host, "AtsukoHakari")
T.eq(me.Character.at, nil)
prompt.respond(false)
prompt.respond(true)
T.eq(me.Character.at, nil, "a declined invitation stays declined")
env.advance(Bring.GAP + 0.1)
T.eq(Bring.relayed(relay("bobby")), true)
prompt.respond(true)
local at = me.Character.at
T.ok(at ~= nil)
local gap = at.Position - owner.Character.root.Position
T.ok(math.abs(gap.Magnitude - Bring.RADIUS) < 1e-6, "right next to Atsuko")
T.ok(math.abs(gap.Y) < 1e-6)
local face = (owner.Character.root.Position - at.Position).Unit
T.ok((at.LookVector - face).Magnitude < 1e-6, "facing Atsuko")
T.eq(me.Character.root.AssemblyLinearVelocity.Magnitude, 0, "without flying off")
T.eq(#said, 0, "no error after accepting")
me.Character.at = nil
Bring.relayed(relay("bobby"))
T.eq(me.Character.at, nil, "the same message twice brings them once")
env.advance(Bring.GAP + 0.1)
T.eq(Bring.relayed(relay("BobbyDisplay")), false, "display names cannot redirect an invitation")
Bring.relayed(relay("bobby"))
env.advance(31)
prompt.respond(true)
T.eq(me.Character.at, nil, "expired invitations cannot move the character")
env.advance(Bring.GAP + 0.1)
me.Character.at = nil
Bring.relayed(relay("all"))
prompt.respond(true)
T.ok(me.Character.at ~= nil, "atbring all brings everyone")

T.section("atbring: seats")
env.advance(Bring.GAP + 0.1)
me.Character.at = nil
me.Character.hum.SeatPart = {}
me.Character.hum.Sit = true
Bring.relayed(relay("bobby"))
T.eq(me.Character.hum.Sit, true)
prompt.respond(true)
T.eq(me.Character.hum.Sit, false, "it gets them out of a seat first")
T.eq(me.Character.at, nil)
env.advance(Bring.UNSIT + 0.05)
T.ok(me.Character.at ~= nil, "then brings them")
env.advance(Bring.GAP + 0.1)
me.Character = nil
T.eq(Bring.relayed(relay("bobby")), true, "an invitation can arrive during respawn")
prompt.respond(true)
me.Character = rig(Vector3.new(0, 5, 0))
T.eq(Bring.inbox(), true)
T.eq(me.Character.at, nil, "reopening never accepts")
prompt.respond(true)
T.ok(me.Character.at ~= nil, "the recipient can retry after spawning")
T.eq(Bring.inbox(), false)

T.section("atbring: it's a hidden command for Atsuko")
local sent, reg
Bring, ctx, owner, me, said, sent, reg = boot(OWNER)
T.eq(reg.cmds and reg.cmds[1].id, "atbring", "only Atsuko's hub has the command")
T.eq(reg.cmds[1].usage, "atbring <player>")
local run = reg.cmds[1].run
T.eq(run("bob"), true)
env.advance(0.1)
T.eq(sent[1] and sent[1].t, "Bobby", "it sends Bobby's full name")
T.eq(sent[1].k, "bringInvite", "through the hub's hidden relay, not the game chat")
T.eq(sent[1].c, "s", "only to this server")
T.eq(said[1], "atbring: Relay accepted the invite for @Bobby. Delivery unconfirmed.", "and only Atsuko sees it")
run("all")
env.advance(0.1)
T.eq(sent[2].t, "all")
T.eq(said[#said], "atbring: Relay accepted the invitation. Delivery unconfirmed.")
T.eq(run("nobody"), false)
T.eq(said[#said], "atbring: No player called nobody")
T.eq(run(nil), false, "it asks who")
T.eq(run("atsuko"), false, "not yourself")
T.eq(#sent, 2)
ctx.Core.Chat.keyHex = nil
run("bob")
env.advance(0.1)
T.eq(said[#said], "atbring: Your owner key isn't loaded", "it needs the owner key")
ctx.Core.Chat.keyHex, ctx.Core.Chat.sTopic = "abc", nil
run("bob")
env.advance(0.1)
T.eq(said[#said], "atbring: This needs a live server")
T.eq(#sent, 2)
T.eq(Bring.relayed(relay("all")), false, "Atsuko stays put")

T.section("atbring: any account with the key gets the command")
local kBring, kctx, kowner, kme, ksaid, ksent, kreg = boot(555, true)
T.eq(kreg.cmds and kreg.cmds[1].id, "atbring", "an alt account that holds the key gets the command too")

T.section("atbring: an alt account with the key brings people to itself")
local aBring, actx, aowner, ame, asaid, asent, areg, alist = boot(900, false, function(p)
	return p.sig == "ok"
end)
local alt = player(555, "Cleo", Vector3.new(-40, 5, -40))
alist[#alist + 1] = alt
local function altBring(sig)
	return { k = "bringInvite", c = "s", u = "555", ts = os.time(), t = "bobby", sig = sig }
end
T.eq(aBring.relayed(altBring("ok")), true, "a signed bring from an alt owner account works")
T.eq(ame.Character.at, nil)
areg.respond(true)
local landed = ame.Character.at
T.ok(landed ~= nil)
local gap = landed.Position - alt.Character.root.Position
T.ok(math.abs(gap.Magnitude - aBring.RADIUS) < 1e-6, "brought next to the alt owner, not the main account")
env.advance(aBring.GAP + 0.1)
ame.Character.at = nil
T.eq(aBring.relayed(altBring("nope")), false, "a forged bring is ignored")
T.eq(ame.Character.at, nil, "and they don't move")
