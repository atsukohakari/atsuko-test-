local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local env = Mock.install()
local Signal = env.Signal
local OWNER = 10959525032
_G.workspace = { Name = "Workspace" }

local explosions = 0
local baseNew = Instance.new
_G.Instance = { new = function(cls)
	if cls == "Explosion" then
		explosions = explosions + 1
	end
	return baseNew(cls)
end }

local Admin = loadmodule("Hub/modules/atadmin.lua")

T.section("atadmin: it packs commands small")
T.eq(Admin.pack("kill", "Bob", ""), "kill\31Bob\31")
local a, t, g = Admin.unpack(Admin.pack("kick", "Bob", "being rude"))
T.eq(a, "kick")
T.eq(t, "Bob")
T.eq(g, "being rude")
T.eq(Admin.unpack("junk"), nil)

local function newChar(pos)
	local hrp = { Name = "HumanoidRootPart", Position = pos, CFrame = CFrame.new(pos), Anchored = false, AssemblyLinearVelocity = Vector3.new(0, 0, 0), AssemblyAngularVelocity = Vector3.new(0, 0, 0) }
	local hum = { Health = 100 }
	local c = { _hrp = hrp, _hum = hum }
	function c:FindFirstChild(n)
		return (n == "HumanoidRootPart" or n == "Torso") and self._hrp or nil
	end
	function c:FindFirstChildOfClass(n)
		return n == "Humanoid" and self._hum or nil
	end
	function c:PivotTo(cf)
		self._pivot = cf
		self._hrp.CFrame = cf
		self._hrp.Position = cf.Position
	end
	return c
end

local function player(id, name, pos)
	local p = { UserId = id, Name = name, DisplayName = name .. "D", Character = newChar(pos), CharacterAdded = Signal.new() }
	function p:Kick(msg)
		self.kicked = msg
	end
	return p
end

local function boot(meId, hasKey, verify)
	if hasKey == nil then
		hasKey = meId == OWNER
	end
	local owner = player(OWNER, "Atsuko", Vector3.new(0, 5, 0))
	local list = { owner, player(444, "Alice", Vector3.new(9, 5, 9)) }
	local me
	if meId == OWNER then
		me = owner
		list[#list + 1] = player(777, "Bobby", Vector3.new(10, 5, 10))
	else
		me = player(meId, "Bobby", Vector3.new(10, 5, 10))
		list[#list + 1] = me
	end
	local pubs, said, reg = {}, {}, nil
	local ctx = {
		Core = {
			OWNER_ID = OWNER,
			ownerKeyPresent = function()
				return hasKey == true
			end,
			verifyOwner = verify,
			Chat = {
				keyHex = "abc",
				sTopic = "s",
				payload = function(kind, ch, text)
					return { k = kind, c = ch, t = text, u = tostring(OWNER) }
				end,
				publish = function(p)
					pubs[#pubs + 1] = p
					return true
				end,
			},
			Dispatch = { register = function(_, id, kind, cmds, opts)
				reg = { id = id, kind = kind, cmds = cmds, opts = opts }
				return {}
			end },
		},
		LP = me,
		hubConn = function() end,
		notify = function(_, text)
			said[#said + 1] = text
		end,
		Players = {
			GetPlayers = function()
				return list
			end,
			GetPlayerByUserId = function(_, id)
				for _, p in ipairs(list) do
					if p.UserId == id then
						return p
					end
				end
			end,
		},
	}
	Admin.init(ctx)
	return ctx, me, owner, pubs, said, reg
end

local function cmdPayload(action, target, arg)
	return { k = "cmd", u = tostring(OWNER), t = Admin.pack(action, target, arg or "") }
end

T.section("atadmin: only Atsuko gets the commands")
local ctx, me, owner, pubs, said, reg = boot(OWNER)
T.eq(reg.id, "atsukoadmin")
T.eq(#reg.cmds, 10, "all ten commands")
local by = {}
for _, d in ipairs(reg.cmds) do
	by[d.id] = d
end
T.ok(by.atkill and by.atloopkill and by.atunloopkill and by.atexplode and by.atjail and by.atunjail and by.atfling and by.atfreeze and by.atunfreeze and by.atkick, "every command is there")
T.eq(by.atkill.usage, "atkill <player>")

T.section("atadmin: the commands send signed, hidden messages")
by.atkill.run("bob")
env.advance(0.05)
T.eq(#pubs, 1)
T.eq(pubs[1].k, "cmd", "a command message, not a chat line")
T.eq(pubs[1].c, "s", "only to this server")
T.same({ Admin.unpack(pubs[1].t) }, { "kill", "Bobby", "" }, "the full name, resolved from a short one")
by.atkick.run("bob being very rude")
env.advance(0.05)
T.same({ Admin.unpack(pubs[2].t) }, { "kick", "Bobby", "being very rude" }, "kick carries the reason")
by.atloopkill.run("bob")
env.advance(0.05)
T.same({ Admin.unpack(pubs[3].t) }, { "loopkill", "Bobby", "on" })
by.atunfreeze.run("bob")
env.advance(0.05)
T.same({ Admin.unpack(pubs[4].t) }, { "freeze", "Bobby", "off" })
by.atkill.run("all")
env.advance(0.05)
T.same({ Admin.unpack(pubs[5].t) }, { "kill", "all", "" }, "atkill all targets everyone")
T.eq(said[#said], "Relay accepted the request. Delivery and execution are unconfirmed.")
by.atkill.run("nobodyhere")
env.advance(0.05)
T.eq(#pubs, 5, "an unknown player sends nothing")
T.eq(said[#said], "No player called nobodyhere")
by.atkill.run("")
T.eq(said[#said]:find("Who?", 1, true) ~= nil, true, "no player asks who")

T.section("atadmin: a victim only obeys Atsuko, and only about themselves")
local vctx, vme = boot(222)
T.eq(Admin.relayed({ k = "cmd", u = "333", t = Admin.pack("kill", "Bobby", "") }), false, "not from another player")
T.eq(Admin.relayed({ k = "msg", u = tostring(OWNER), t = Admin.pack("kill", "Bobby", "") }), false, "not a different message")
T.eq(Admin.relayed(cmdPayload("kill", "Alice", "")), false, "not meant for them")
T.eq(vme.Character._hum.Health, 100, "so they're untouched")

T.section("atadmin: kill, freeze and fling land on the victim")
T.eq(Admin.relayed(cmdPayload("kill", "Bobby", "")), true)
T.eq(vme.Character._hum.Health, 0, "killed")
vme.Character = newChar(Vector3.new(10, 5, 10))
Admin.relayed(cmdPayload("kill", "all", ""))
T.eq(vme.Character._hum.Health, 0, "atkill all hits them too")
Admin.relayed(cmdPayload("freeze", "Bobby", "on"))
T.eq(vme.Character._hrp.Anchored, true, "frozen in place")
Admin.relayed(cmdPayload("freeze", "Bobby", "off"))
T.eq(vme.Character._hrp.Anchored, false, "and unfrozen")
Admin.relayed(cmdPayload("fling", "Bobby", ""))
T.eq(vme.Character._hrp.AssemblyLinearVelocity.Y, Admin.FLING_UP, "flung a little upward")

T.section("atadmin: explode kills with a blast")
local before = explosions
vme.Character = newChar(Vector3.new(10, 5, 10))
Admin.relayed(cmdPayload("explode", "Bobby", ""))
T.ok(explosions > before, "an explosion goes off")
T.eq(vme.Character._hum.Health, 0, "and they die")

T.section("atadmin: kick shows your name and reason")
Admin.relayed(cmdPayload("kick", "Bobby", "spamming"))
T.eq(vme.kicked, "Kicked by Atsuko\nReason - spamming")
Admin.relayed(cmdPayload("kick", "Bobby", ""))
T.eq(vme.kicked, "Kicked by Atsuko\nReason - No reason provided", "no reason falls back")

T.section("atadmin: jail traps them, even on reset")
local home = Admin.state().origin
T.ok(home ~= nil, "their spawn is remembered")
vme.Character = newChar(Vector3.new(50, 5, 50))
Admin.relayed(cmdPayload("jail", "Bobby", "on"))
T.eq(Admin.state().jailed, true)
T.eq(Admin.state().caged, true, "a cage is built")
T.ok(vme.Character._pivot ~= nil, "and they're placed inside")
local jailSpot = vme.Character._pivot
vme.Character = newChar(Vector3.new(999, 5, 999))
vme.CharacterAdded:Fire(vme.Character)
env.advance(0.3)
T.eq(vme.Character._pivot.Position.X, jailSpot.Position.X, "resetting drops them back in the jail, not spawn")
T.eq(Admin.state().caged, true, "the cage is rebuilt")

T.section("atadmin: unjail frees them to the original spawn")
Admin.relayed(cmdPayload("jail", "Bobby", "off"))
T.eq(Admin.state().jailed, false)
T.eq(Admin.state().caged, false, "the cage is gone")
T.eq(vme.Character._pivot.Position.X, home.Position.X, "sent back to the exact original spawn")

T.section("atadmin: loopkill keeps killing until stopped")
Admin.relayed(cmdPayload("loopkill", "Bobby", "on"))
T.eq(Admin.state().loopkill, true)
vme.Character = newChar(Vector3.new(10, 5, 10))
vme.CharacterAdded:Fire(vme.Character)
env.advance(0.3)
T.eq(vme.Character._hum.Health, 0, "they die again when they respawn")
Admin.relayed(cmdPayload("loopkill", "Bobby", "off"))
T.eq(Admin.state().loopkill, false)
vme.Character = newChar(Vector3.new(10, 5, 10))
vme.CharacterAdded:Fire(vme.Character)
env.advance(0.3)
T.eq(vme.Character._hum.Health, 100, "and are left alone after unloopkill")

T.section("atadmin: Atsuko is never a victim")
local octx, ome = boot(OWNER)
T.eq(Admin.relayed(cmdPayload("kill", "all", "")), false, "even atkill all skips Atsuko")
T.eq(ome.Character._hum.Health, 100)

T.section("atadmin: any account with the owner key is an owner")
local actx, ame, aowner, apubs, asaid, areg = boot(555, true)
T.eq(areg.id, "atsukoadmin", "an alt account that holds the key registers the commands too")
T.eq(#areg.cmds, 10, "all ten of them")
T.eq(Admin.relayed(cmdPayload("kill", "all", "")), false, "and the alt owner is never a victim either")
T.eq(ame.Character._hum.Health, 100)

T.section("atadmin: victims trust the signature, not the account")
local sctx, sme = boot(900, false, function(p)
	return p.sig == "good"
end)
T.eq(Admin.relayed({ k = "cmd", u = "555", sig = "good", t = Admin.pack("kill", "Bobby", "") }), true, "a signed command from an alt owner account is obeyed")
T.eq(sme.Character._hum.Health, 0, "and it lands")
sme.Character = newChar(Vector3.new(10, 5, 10))
T.eq(Admin.relayed({ k = "cmd", u = "555", sig = "forged", t = Admin.pack("kill", "Bobby", "") }), false, "a forged signature is rejected")
T.eq(sme.Character._hum.Health, 100, "so they're left alone")
