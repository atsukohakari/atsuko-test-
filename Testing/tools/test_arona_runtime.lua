-- Run with Testing/arona.json generated from the privately supplied skin.
local env = loadmodule("Testing/mocks/rbx_world.lua").install()
_G.utf8 = _G.utf8 or {}
utf8.offset = utf8.offset or function(s,n) if #s>=n then return n end end
local R = loadmodule("Hub/modules/rabbit.lua")
local A = loadmodule("Hub/modules/arona.lua")
local allowed, blocked, calls, stopped = false, false, 0, false
local gui, body, drop, casts
local function new(class, props, parent)
	local obj = env.newInstance(class)
	for k,v in pairs(props) do obj[k]=v end
	obj.Parent = parent
	if class=="BillboardGui" then gui=obj end
	if class=="TextLabel" then body=obj end
	return obj
end
env.workspace._p.BulkMoveTo = function(self,parts,frames)
	T.eq(#parts,513)
	T.eq(#frames,513)
	calls += 1
end
env.workspace._p.Raycast = function(self,p,d)
	if drop then return nil end
	if d.Y<0 then return {Position=Vector3.new(p.X,0,p.Z),Normal=Vector3.new(0,1,0),Material={Name="Grass"}} end
	if blocked then return {Material={Name="Brick"}} end
end
env.workspace._p.Blockcast = function() casts=(casts or 0)+1 return blocked end
local core = {
	canUse=function() return allowed end, LOCAL_DIR="Testing", aronaExplore=false,
	loadModule=function() return R end, Aiko={stopVoice=function() stopped=true end},
	aiko=function() return {reply=function(text,opts) T.eq(opts.exec,false) return "Hi there!",{} end} end,
}
A.init({Core=core, UI={new=new}, LP=env.lp, FS={read=readsource},
	jsonDecode=function(raw) return game:GetService("HttpService"):JSONDecode(raw) end,
	RunService=env.run_service, Cmd={set=function() end}, notify=function(title,err) T.ok(false,tostring(err)) end})
T.eq(A.start(),false)
allowed=true
local ok,err=A.start()
T.ok(ok,tostring(err))
T.ok(stopped)
T.ok(gui.Enabled)
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,1)
A.ask("what do you see?")
T.ok(body.Text:find("grass"))
blocked=true
core.aronaExplore=true
env.run_service.Heartbeat:Fire(0.05)
T.ok(A.describe():find("brick"))
A.ask("hello")
T.eq(body.Text,"Hi there!")
blocked=false
A.say(string.rep("hello ",12).."last page")
env.run_service.Heartbeat:Fire(11)
T.eq(body.Text,"last page")
env.run_service.Heartbeat:Fire(5)
T.eq(gui.Enabled,false)
T.ok(casts and casts>0)
drop=true
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,4)
T.ok(A.describe():find("solid ground"))
A.destroy()
T.eq(core.Arona,nil)
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,4)
