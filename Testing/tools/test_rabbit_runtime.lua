local env = loadmodule("Testing/mocks/rbx_world.lua").install()
local R = loadmodule("Hub/modules/rabbit.lua")
local calls = 0
env.workspace._p.BulkMoveTo = function(self,parts,frames,mode)
 T.eq(#parts,420)
 T.eq(#frames,420)
 calls += 1
end
local ctx = { Core = {canUse=function() return true end, LOCAL_DIR="Testing", Aiko={barState=function() return {state="speaking"} end}}, LP=env.lp, FS={read=readsource}, jsonDecode=function(raw) return game:GetService("HttpService"):JSONDecode(raw) end, RunService=env.run_service, Cmd={set=function() end}, notify=function(title,err) T.ok(false, tostring(err)) end }
R.init(ctx)
local ok, err = R.start()
T.ok(ok,tostring(err))
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,1)
R.destroy()
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,1)
