local env=loadmodule("Testing/mocks/rbx_world.lua").install()
local Path=loadmodule("Hub/modules/arona_path.lua")
local Nav=loadmodule("Hub/modules/arona_nav.lua")
local v=Vector3.new
local root={Position=v(0,3,0),CFrame=CFrame.new(0,3,0)}
local calls,routes,fail,via,jump,unsafe,solid=0,{}
local pf=game:GetService("PathfindingService")
pf._p.CreatePath=function(_,options)
	calls+=1
	T.eq(options.AgentCanJump,true)
	T.eq(options.Costs.Water,math.huge)
	local r={Blocked=env.newInstance("BindableEvent").Event}
	function r:ComputeAsync(a,b)
		self.Status=fail and Enum.PathStatus.NoPath or Enum.PathStatus.Success
		self.points={{Position=a,Action=jump and Enum.PathWaypointAction.Jump or Enum.PathWaypointAction.Walk}}
		if via then table.insert(self.points,{Position=via}) end
		table.insert(self.points,{Position=b})
	end
	function r:GetWaypoints() return self.points end
	function r:Destroy() self.destroyed=true end
	table.insert(routes,r)
	return r
end
env.workspace._p.Raycast=function(_,p)
	return {Position=v(p.X,0,p.Z),Normal=v(0,1,0),Material=unsafe=="water" and Enum.Material.Water or {Name="Grass"},Instance={Name=unsafe or "Ground"}}
end
env.workspace._p.Blockcast=function() return solid end
local function fresh()
	return {time=0,face=v(1,0,0),pos=v(0,0,0),height=7,params=RaycastParams.new()}
end
local s=fresh()
local function step(dt,explore)
	dt=dt or 0.1
	s.time+=dt
	local status,reason=Path.step(s,root,dt)
	Nav.step(s,root,dt,explore)
	return status,reason
end
local function run(n)
	for i=1,n do
		local status,reason=step()
		if status then return status,reason end
	end
end
local dest=v(18,0,0)
local function resolve() return dest end
local go={action="goto",resolve=resolve}
T.section("Path to a real destination via intermediate waypoints")
s.pos=nil
via=v(0,0,5)
T.ok(Path.start(s,go))
step()
T.eq(calls,0)
step()
T.ok(s.pathGoal==via)
T.eq(run(40),"done")
T.ok((s.pos-dest).Magnitude<=2.5)
T.eq(s.path,nil)
T.ok(s.hold)
T.ok(routes[1].destroyed)
T.section("Jump nodes, reroute when blocked and stop")
s=fresh()
jump=true
via=v(5,0,0)
Path.start(s,{action="walk_to",resolve=resolve})
step()
T.eq(s.motion,"jump")
jump,via=false,nil
run(8)
local r=routes[#routes]
r.Blocked:Fire(1)
step()
T.ok(not r.destroyed)
r.Blocked:Fire(3)
step()
T.ok(r.destroyed)
run(4)
T.ok(routes[#routes]~=r)
T.ok(Path.start(s,{action="stop"}))
local last=s.pos
run(5)
T.eq(s.pos,last)
T.eq(s.path,nil)
T.eq(s.pathGoal,nil)
T.ok(routes[#routes].destroyed)
T.section("Moving target, standoff distance, disappearance")
s=fresh()
dest=v(40,3,0)
Path.start(s,{action="follow",resolve=resolve})
step()
local old=routes[#routes]
dest=v(0,3,30)
run(10)
T.ok(old.destroyed)
run(30)
T.ok(s.hold)
T.ok((s.pos-dest).Magnitude<7)
T.ok((s.pos-dest).Magnitude>4)
dest=nil
T.eq(run(5),"failed")
T.section("Patrol cycles and replacement")
s=fresh()
local points={v(6,0,0),v(0,0,0)}
Path.start(s,{action="patrol",resolve=function(i) return points[i] end,count=2})
run(6)
T.eq(s.path.leg,2)
Path.start(s,{action="wander",value=1})
T.eq(s.path.leg,1)
T.eq(run(12),"done")
T.eq(s.pathRoam,nil)
T.section("No path and stuck retry limit")
dest=v(18,0,0)
s=fresh()
local first=calls
fail=true
Path.start(s,go)
T.eq(run(20),"failed")
T.eq(calls-first,2)
fail=false
solid=true
first=calls
Path.start(s,go)
T.eq(run(90),"stuck")
T.eq(calls-first,2)
solid=false
T.section("Autonomous radius, directed exception and hazards")
s=fresh()
s.roamRadius=9
local furthest=0
for i=1,100 do
	step(0.1,true)
	furthest=math.max(furthest,(v(s.pos.X,0,s.pos.Z)).Magnitude)
end
T.ok(furthest<=9.01)
T.ok(furthest>2)
Path.start(s,go)
T.eq(run(40),"done")
T.ok(s.pos.X>9)
for _,danger in ipairs({"water","KillBrick","Lava"}) do
	unsafe=danger
	s=fresh()
	step()
	T.eq(s.pos,nil)
end
unsafe=nil
T.section("Cancelled in-flight computation never takes control")
s=fresh()
local saved=task.spawn
local queued
task.spawn=function(f) queued=f end
Path.start(s,go)
step()
Path.cancel(s)
task.spawn=saved
queued()
T.eq(s.path,nil)
T.ok(routes[#routes].destroyed)
T.eq(s.pathGoal,nil)
T.section("Timeout, respawn and unload")
s=fresh()
Path.start(s,go)
step()
T.eq(Path.step(s,root,120),"failed")
Path.start(s,go)
step()
T.eq(Path.step(s,{},0.1),"failed")
Path.start(s,go)
s.ctx={HUB={alive=false}}
T.eq(Path.step(s,root,0.1),"failed")
