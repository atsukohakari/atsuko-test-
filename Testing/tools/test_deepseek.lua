local env=loadmodule("Testing/mocks/rbx_world.lua").install()
_G.utf8=_G.utf8 or {}
utf8.offset=utf8.offset or function(s,n) if #s>=n then return n end end
local A=loadmodule("Hub/modules/arona.lua")
local modules={}
for _,name in ipairs({"rabbit","arona_nav","arona_mind","arona_live","arona_path","arona_state","arona_senses","aiko_brain"}) do
	modules[name]=loadmodule("Hub/modules/"..name..".lua")
end
local allowed,downloads,calls=false,0,0
local core={characterSkin="deepseek1",LOCAL_DIR="Testing",aronaChatter=false,
	canUse=function() return allowed end,
	loadModule=function(name) return modules[name] end,
	fileSource=function(path)
		T.eq(path,"Hub/characters/deepseek.json")
		downloads+=1
		return readsource(path)
	end}
local function new(class,props,parent)
	local obj=env.newInstance(class)
	for k,v in pairs(props) do obj[k]=v end
	obj.Parent=parent
	return obj
end
env.workspace._p.BulkMoveTo=function(self,parts,frames)
	T.eq(#parts,851)
	T.eq(#frames,851)
	T.eq(parts[1].Parent.Name,"Deepseek")
	calls+=1
end
env.workspace._p.Raycast=function(self,p,d)
	if d.Y<0 then return {Position=Vector3.new(p.X,0,p.Z),Normal=Vector3.new(0,1,0),Material={Name="Grass"}} end
end
env.workspace._p.Blockcast=function() return false end
local function decode(raw) return game:GetService("HttpService"):JSONDecode(raw) end
A.init({Core=core,Bus={fire=function() end}, UI={new=new}, LP=env.lp, FS={read=function() end},
	jsonDecode=decode,RunService=env.run_service,Cmd={set=function() end},notify=function(title,err) T.ok(false,tostring(err)) end})
T.eq(A.start(),false)
T.eq(downloads,0)
allowed=true
T.eq(A.skin("other"),nil)
local ok,err=A.start()
T.ok(ok,tostring(err))
local function step()
	env.run_service.Heartbeat:Fire(.1)
	return A.snapshot(env.lp.Character:FindFirstChild("HumanoidRootPart"))
end
T.eq(step().skin,"deepseek1")
T.ok(A.whisper("wave"))
local packet=step()
T.eq(packet.m,"wave")
T.eq(packet.text,nil)
A.destroy()
local rig=A.replica(decode(A.skin()),modules.rabbit.sample,8)
for _,clip in ipairs({"walk","run","jump","sit","jacks","dance"}) do
	rig.move(Vector3.new(0,0,0),Vector3.new(0,0,-1),clip,.1,.5,8)
end
rig.destroy()
T.eq(calls,8)
T.eq(downloads,1)
allowed=false
T.eq(A.skin(),nil)

T.section("Peer changes body without reconnecting")
allowed=true
local sync=loadmodule("Hub/modules/character_sync.lua")
local http=game:GetService("HttpService")
local ws={OnMessage=env.newInstance("BindableEvent").Event,OnClose=env.newInstance("BindableEvent").Event}
function ws:Close() end
core.Relay={url=function() return "wss://example.test" end}
sync.init({Core=core,Players=env.Players,LP=env.lp,RunService=env.run_service,
	X={wsConnect=function() return ws end},jsonDecode=decode})
local peer=env.newInstance("Player")
peer._p.UserId=2
peer._p.Character=env.lp.Character
peer.Parent=env.Players
local shown,action,destroyed=nil,nil,0
local renderer={replica=function(data)
	shown=data.skin
	return {move=function(pos,face,m) action=m end,destroy=function() destroyed+=1 end}
end}
sync.start("ai1-test",function(p) return p.UserId end,renderer,modules.rabbit.sample,
	{arona1=readsource("Hub/characters/arona.json"),deepseek1=A.skin()})
env.Players.PlayerAdded:Fire(peer)
local function pose(id,m)
	ws.OnMessage:Fire(http:JSONEncode({k="pose",skin=id,m=m,u=2,x=3,y=0,z=0,fx=0,fz=-1,h=8}))
	env.run_service.Heartbeat:Fire(.2)
end
pose("arona1","idle")
T.eq(shown,"arona1")
pose("unknown","dance")
T.eq(destroyed,0)
pose("deepseek1","dance")
T.eq(shown,"deepseek1")
T.eq(action,"dance")
T.eq(destroyed,1)
pose("arona1","walk")
T.eq(shown,"arona1")
T.eq(destroyed,2)
sync.destroy()
T.eq(destroyed,3)
