local env = loadmodule("Testing/mocks/rbx_world.lua").install()
_G.utf8 = _G.utf8 or {}
utf8.offset = utf8.offset or function(s,n) if #s>=n then return n end end
local R = loadmodule("Hub/modules/rabbit.lua")
local modules={rabbit=R,arona_nav=loadmodule("Hub/modules/arona_nav.lua")}
for _,name in ipairs({"arona_live","arona_path","arona_state","arona_senses","ai_chat"}) do
	modules[name]=loadmodule("Hub/modules/"..name..".lua")
end
modules.ai_chat={new=function() return {ask=function(text,info,done)
	if text=="jump" then done("Okay.",nil,"jump") elseif text=="stay here" then done("Staying.",nil,"stay") else done("Nice grass you have here.") end
end} end}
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
local downloads=0
local core = {
	fileSource=function(path,needReturn)
		T.eq(path,"Hub/characters/arona.json")
		T.eq(needReturn,false)
		downloads+=1
		return readsource(path)
	end,
	canUse=function() return allowed end, LOCAL_DIR="Testing", aronaExplore=false,
	loadModule=function(n) return modules[n] end, Aiko={stopVoice=function() stopped=true end},
	aiko=function() return {reply=function(text,opts) T.eq(opts.exec,false) return "Hi there!",{} end} end,
}
A.init({Core=core,Bus={fire=function() end}, UI={new=new}, LP=env.lp, FS={read=function(path) if path=="Testing/arona.json" then error("unexpected manual skin lookup") end end},
	jsonDecode=function(raw) return game:GetService("HttpService"):JSONDecode(raw) end,
	RunService=env.run_service, Cmd={set=function() end}, notify=function(title,err) T.ok(false,tostring(err)) end})
T.eq(A.start(),false)
T.eq(downloads,0)
allowed=true
local ok,err=A.start()
T.ok(ok,tostring(err))
T.eq(downloads,1)
T.ok(gui.Enabled)
T.eq(gui.MaxDistance,65)
local camera=env.workspace.CurrentCamera
camera.ViewportSize=Vector2.new(1280,720)
camera.CFrame=CFrame.new(0,0,1)
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,1)
local near=gui.Size.X.Offset
A.say("hi")
local small=gui.Size.X.Offset
T.ok(small<120,"the bubble starts small")
A.say(string.rep("a longer sentence ",6))
T.ok(gui.Size.X.Offset>small)
env.run_service.Heartbeat:Fire(0.05)
near=gui.Size.X.Offset
T.eq(near,282,"and grows with the message")
camera.CFrame=CFrame.new(0,0,45)
A.whisper("what do you see?")
T.ok(body.Text:find("grass"))
blocked=true
core.aronaExplore=true
env.run_service.Heartbeat:Fire(0.05)
T.ok(gui.Size.X.Offset<near/2)
A.whisper("Tell me a story")
T.ok(#body.Text>0 and body.Text~="Hi there!")
blocked=false
T.ok(A.whisper("stay here"))
core.aronaChatter=false
A.say(string.rep("hello ",23).."last page")
env.run_service.Heartbeat:Fire(14)
T.ok(body.Text:find("last page$"))
env.run_service.Heartbeat:Fire(14)
T.eq(gui.Enabled,false)
T.ok(casts and casts>0)
drop=true
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,5)
A.destroy()
T.eq(core.Arona,nil)
env.run_service.Heartbeat:Fire(0.05)
T.eq(calls,5)

T.section("AI Character relay")
local sync=loadmodule("Hub/modules/character_sync.lua")
local http=game:GetService("HttpService")
local ws={OnMessage=env.newInstance("BindableEvent").Event,OnClose=env.newInstance("BindableEvent").Event}
local sent,closed,url
function ws:Send(raw) sent=http:JSONDecode(raw) end
function ws:Close() closed=true end
core.Relay={url=function() return "wss://example.test" end}
sync.init({Core=core,Players=env.Players,LP=env.lp,RunService=env.run_service,
	X={wsConnect=function(link) url=link return ws end},
	jsonEncode=function(p) return http:JSONEncode(p) end,
	jsonDecode=function(raw) return http:JSONDecode(raw) end})
drop=false
T.ok(A.start())
A.say("Do not broadcast this")
local function peerId(player) return player.UserId end
local skin=A.skin()
T.eq(downloads,1)
allowed=false
T.eq(A.skin(),nil)
T.eq(A.replica(nil,nil),nil)
T.eq(sync.start("ai1-test",peerId,A,R.sample,skin),false)
T.eq(url,nil)
allowed=true
sync.start("ai1-test",peerId,A,R.sample,skin)
T.eq(core.characterConnected,true)
T.eq(url,"wss://example.test/room/ai1-test?u=1")
local function step(dt) env.run_service.Heartbeat:Fire(dt or 0.2) end
step()
T.eq(sent.k,"pose")
T.ok(sent.h>=7.5)
T.ok(A.whisper("jump"))
step(0.2)
T.eq(sent.m,"jump")
step(0.2)
T.ok(sent.j>0 and sent.j<1)
A.recall()
T.eq(core.aronaExplore,false)
step(0.2)
T.eq(sent.m,"idle")
T.eq(sent.skin,"arona1")
T.eq(sent.text,nil)
local packet=sent
A.destroy()
step()
T.eq(sent.k,"hide")
local before=calls
local function receive(id)
	packet.u=id
	ws.OnMessage:Fire(http:JSONEncode(packet))
	step()
end
receive(1)
receive(2)
T.eq(calls,before)
local other=env.newInstance("Player")
other._p.UserId=2
other._p.Character=env.lp.Character
other.Parent=env.Players
env.Players.PlayerAdded:Fire(other)
packet.x=5000
receive(2)
T.eq(calls,before)
packet.x=90
packet.j=0.5
packet.m="jump"
receive(2)
T.eq(calls,before+1)
T.eq(core.Arona,nil)
step()
T.eq(calls,before+2)
ws.OnMessage:Fire('{"k":"hide","u":2}')
step()
T.eq(calls,before+2)
receive(2)
step(3.5)
T.eq(calls,before+3)
receive(2)
env.Players.PlayerRemoving:Fire(other)
step()
T.eq(calls,before+4)
ws.OnClose:Fire()
T.eq(core.characterConnected,false)
step(6)
T.eq(core.characterConnected,true)
sync.destroy()
T.eq(core.characterConnected,false)
T.ok(closed)
