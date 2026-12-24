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
local invites = 0
core.AtBring.relayed = function() invites += 1 end
chat.receive(p, "s")
T.eq(invites, 0, "unsigned messages cannot show invitations")
chat.isOwner = function() return true end
chat.receive(p, "s")
T.eq(invites, 1, "server invitation reaches its handler")
p.k = "bring"
T.eq(chat.valid(p, "s"), false, "legacy forced brings are rejected")
