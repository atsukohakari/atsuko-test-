local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local env = Runner.boot({ seconds = 4 })
T.ok(env.mainOk, tostring(env.mainErr))
local core = env.core
local chat = core.Chat
T.ok(core.AtBring and core.AtAdmin, "both modules loaded")
chat.sTopic = "mock"
chat.keyHex = nil
local p = chat.payload("bringInvite", "s", "Alice")
T.eq(chat.valid(p, "s"), true)
local ok, reason = chat.publish(p)
T.eq(ok, false)
T.eq(reason, "Owner signature unavailable. Nothing sent.")
local originalRelay = core.AtBring.relayed
local invites = 0
core.AtBring.relayed = function() invites += 1 end
chat.receive(p, "s")
T.eq(invites, 0, "unsigned messages cannot show invitations")
chat.isOwner = function() return true end
chat.receive(p, "s")
T.eq(invites, 1, "server invitation reaches its handler")
p.k = "bring"
T.eq(chat.valid(p, "s"), false, "legacy forced brings are rejected")

T.section("bring_chat: recipient can open the actual hub card before characters spawn")
core.AtBring.relayed = originalRelay
local host = env.newInstance("Player")
host._p.Name, host._p.DisplayName, host._p.UserId = "GuestHost", "GuestHost", 9222
host.Parent = env.Players
local invite = chat.payload("bringInvite", "s", env.lp.Name)
invite.u, invite.n, invite.d = "9222", host.Name, host.Name
chat.onEvent({ event = "message", id = "inv1", topic = chat.sTopic, message = jsonencode(invite) })
local function card()
	return core.ctx.Root:FindFirstChild("BringInvitation")
end
T.ok(card(), "card renders directly")
T.ok(core.ctx.Cmd.exec("atinvites"), "command bar opens pending invite")
T.ok(card():FindFirstChild("Join"))
card():FindFirstChild("Join").Activated:Fire()
env.run(0.1)
T.ok(card(), "unloaded character does not consume invitation")
env.lp.Chatted:Fire(env.hub.S.prefix .. "atinvites")
env.run(0.1)
T.ok(card(), "chat opens pending invite")
card():FindFirstChild("Decline").Activated:Fire()
env.run(0.1)
T.eq(card(), nil, "decline closes the invitation")
T.eq(core.AtBring.inbox(), false)
