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

local function boot(meId)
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
			Dispatch = { register = function(_, id, kind, cmds, opts)
				registered = { id = id, kind = kind, cmds = cmds, opts = opts }
				return {}
			end },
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
	Bring.send = function(text)
		sent[#sent + 1] = text
		return true
	end
	Bring.init(ctx)
	return Bring, ctx, owner, me, said, sent, registered, list
end

local function chat(ctx, id, text)
	ctx.TextChatService.MessageReceived:Fire({ TextSource = { UserId = id }, Text = text })
end

T.section("atbring: Bobby's hub only listens to Atsuko")
local Bring, ctx, owner, me, said = boot(222)
T.eq(Bring.parse(".atbring Bobby"), "bobby")
T.eq(Bring.parse("  ;AtBring bob "), "bob", "any prefix and any case")
T.eq(Bring.parse("atbring Bobby"), "bobby", "or none")
T.eq(Bring.parse(".atbring"), nil, "it needs a player")
T.eq(Bring.parse(".bring Bobby"), nil)
chat(ctx, 333, ".atbring Bobby")
T.eq(me.Character.at, nil, "someone else saying it does nothing")
chat(ctx, OWNER, ".atbring Alice")
T.eq(me.Character.at, nil, "Atsuko bringing someone else leaves Bobby alone")

T.section("atbring: Bobby gets brought to Atsuko")
chat(ctx, OWNER, ".atbring bob")
local at = me.Character.at
T.ok(at ~= nil, "a short name works")
local gap = at.Position - owner.Character.root.Position
T.ok(math.abs(gap.Magnitude - Bring.RADIUS) < 1e-6, "right next to Atsuko")
T.ok(math.abs(gap.Y) < 1e-6)
local face = (owner.Character.root.Position - at.Position).Unit
T.ok((at.LookVector - face).Magnitude < 1e-6, "facing Atsuko")
T.eq(me.Character.root.AssemblyLinearVelocity.Magnitude, 0, "without flying off")
T.eq(said[1], "Atsuko Hakari: Brought you here")
me.Character.at = nil
chat(ctx, OWNER, ".atbring bob")
T.eq(me.Character.at, nil, "the same message heard twice brings them once")
env.advance(Bring.GAP + 0.1)
chat(ctx, OWNER, "atbring BobbyDisplay")
T.ok(me.Character.at ~= nil, "the display name works too")
env.advance(Bring.GAP + 0.1)
me.Character.at = nil
chat(ctx, OWNER, ".atbring all")
T.ok(me.Character.at ~= nil, "atbring all brings everyone")

T.section("atbring: the old chat and seats")
env.advance(Bring.GAP + 0.1)
me.Character.at = nil
me.Character.hum.SeatPart = {}
me.Character.hum.Sit = true
owner.Chatted:Fire(".atbring bobby")
T.eq(me.Character.hum.Sit, false, "it gets them out of a seat first")
T.eq(me.Character.at, nil)
env.advance(Bring.UNSIT + 0.05)
T.ok(me.Character.at ~= nil, "then brings them")
env.advance(Bring.GAP + 0.1)
me.Character = nil
T.eq(Bring.heard(OWNER, ".atbring bobby"), false, "no character, nothing breaks")

T.section("atbring: it's a command for Atsuko")
local sent, reg, list
Bring, ctx, owner, me, said, sent, reg, list = boot(OWNER)
T.eq(reg.cmds and reg.cmds[1].id, "atbring", "only Atsuko's hub has the command")
T.eq(reg.cmds[1].usage, "atbring <player>")
local run = reg.cmds[1].run
T.eq(run("bob", { source = "bar" }), true)
T.eq(sent[1], "atbring Bobby", "it tells Bobby's hub in chat with the full name")
T.eq(said[1], "atbring: Bringing BobbyDisplay")
T.eq(run("al", { source = "chat" }), true)
T.eq(#sent, 1, "typed in chat without a chat hook it is already in the room")
ctx.Core.chatHook = { active = true }
run("al", { source = "chat" })
T.eq(sent[2], "atbring Alice", "with the hook the hub says it for you")
run("all", { source = "bar" })
T.eq(sent[3], "atbring all")
T.eq(said[#said], "atbring: Bringing everyone using the hub")
T.eq(run("nobody", { source = "bar" }), false)
T.eq(said[#said], "atbring: No player called nobody")
T.eq(run(nil, { source = "bar" }), false, "it asks who")
T.eq(#sent, 3)
T.eq(run("atsuko", { source = "bar" }), false, "not yourself")
chat(ctx, OWNER, ".atbring all")
T.eq(owner.Character.at, nil, "Atsuko stays put")
