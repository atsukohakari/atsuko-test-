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

local function player(id, pos)
	return { UserId = id, Character = rig(pos), Chatted = Signal.new() }
end

local function boot(meId)
	local said = {}
	local owner = player(OWNER, Vector3.new(100, 5, 50))
	local me = meId == OWNER and owner or player(meId, Vector3.new(0, 5, 0))
	local list = { owner }
	if me ~= owner then
		list[2] = me
	end
	local ctx = {
		Core = { OWNER_ID = OWNER, OWNER_TAG = "Atsuko Hakari" },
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
	return Bring, ctx, owner, me, said
end

local function chat(ctx, id, text)
	ctx.TextChatService.MessageReceived:Fire({ TextSource = { UserId = id }, Text = text })
end

T.section("atbring: it only listens to Atsuko")
local Bring, ctx, owner, me, said = boot(222)
T.ok(Bring.isCall("atbring"))
T.ok(Bring.isCall("  ;AtBring "), "with a prefix and any case")
T.ok(not Bring.isCall("atbring everyone"))
T.ok(not Bring.isCall("bring"))
chat(ctx, 333, "atbring")
T.eq(me.Character.at, nil, "someone else saying it does nothing")

T.section("atbring: it brings hub users to Atsuko")
chat(ctx, OWNER, "atbring")
local at = me.Character.at
T.ok(at ~= nil, "they're brought over")
local gap = at.Position - owner.Character.root.Position
T.ok(math.abs(gap.Magnitude - Bring.RADIUS) < 1e-6, "right next to Atsuko")
T.ok(math.abs(gap.Y) < 1e-6)
local face = (owner.Character.root.Position - at.Position).Unit
T.ok((at.LookVector - face).Magnitude < 1e-6, "facing Atsuko")
T.eq(me.Character.root.AssemblyLinearVelocity.Magnitude, 0, "without flying off")
T.eq(said[1], "Atsuko Hakari: Brought you here")
me.Character.at = nil
chat(ctx, OWNER, "atbring")
T.eq(me.Character.at, nil, "saying it twice at once brings them once")

T.section("atbring: the old chat and seats")
env.advance(Bring.GAP + 0.1)
me.Character.hum.SeatPart = {}
me.Character.hum.Sit = true
owner.Chatted:Fire("atbring")
T.eq(me.Character.hum.Sit, false, "it gets them out of a seat first")
T.eq(me.Character.at, nil)
env.advance(Bring.UNSIT + 0.05)
T.ok(me.Character.at ~= nil, "then brings them")
env.advance(Bring.GAP + 0.1)
me.Character = nil
T.eq(Bring.heard(OWNER, "atbring"), false, "no character, nothing breaks")

T.section("atbring: on Atsuko's side")
Bring, ctx, owner, me, said = boot(OWNER)
chat(ctx, OWNER, "atbring")
T.eq(owner.Character.at, nil, "Atsuko stays put")
T.eq(said[1], "atbring: Bringing everyone using the hub to you")
