local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local env = Runner.boot({ seconds = 4 })
local Cmd = env.core.ctx.Cmd
local lp = game:GetService("Players").LocalPlayer
local rs = game:GetService("RunService")
local part = Instance.new("Part")
part.CanCollide = true
part.Parent = lp.Character
T.ok(Cmd.set("noclip", true, nil, true))
local kit = env.core.cmdPacks.kit
local pick = kit.pick
kit.pick = function() return { lp } end
local ok, why = Cmd.by.fling.run("test")
T.eq(ok, false)
T.eq(why, "Noclip is active. Fling needs collisions.")
kit.pick = pick
T.eq(part.CanCollide, false)
local extra = Instance.new("Part")
extra.CanCollide = true
extra.Parent = lp.Character
rs.Stepped:Fire(0, 0.01)
T.eq(extra.CanCollide, false)
extra.Parent = nil
T.eq(extra.CanCollide, true)
T.ok(Cmd.set("noclip", false, nil, true))
T.eq(part.CanCollide, true)
