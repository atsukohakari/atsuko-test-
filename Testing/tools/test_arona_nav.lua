local env=loadmodule("Testing/mocks/rbx_world.lua").install()
local Nav=loadmodule("Hub/modules/arona_nav.lua")
local v=Vector3.new
local root={Position=v(0,3,0),CFrame=CFrame.new(0,3,0)}
local missing,cliff,gap,ceiling,wall,hurdle
env.workspace._p.Raycast=function(_,p)
	if missing or (cliff and p.X>1) or (gap and p.X>1 and p.X<4) then return nil end
	return {Position=v(p.X,0,p.Z),Normal=v(0,1,0),Material={Name="Grass"}}
end
env.workspace._p.Blockcast=function(_,cf,size,dir)
	if hurdle and cf.Position.X+dir.X+0.75>=2 and cf.Position.X-0.75<=2.5 and cf.Position.Y-size.Y*0.5<1 then return true end
	return ceiling or (wall and dir.X>0.01)
end
local function new()
	return {pos=v(0,0,0),face=v(1,0,0),time=0,height=7,roamRadius=80,params=RaycastParams.new(),
		nav={mode="explore",goal=v(60,0,0),pause=0,nextHop=100,side=1,trail={}}}
end
local function step(s,explore)
	s.time+=0.1
	return Nav.step(s,root,0.1,explore~=false)
end
T.section("Free exploration and ground recovery")
local s=new()
for i=1,85 do step(s) end
T.ok(s.pos.X>49)
local here=s.pos
missing=true
T.eq(step(s),nil)
T.eq(s.pos,nil)
missing=false
step(s)
T.ok((s.pos-here).Magnitude<1)
T.eq(step(s,false),"run")
T.ok(s.face.X<0)
T.section("Holding, requested jump and ceiling")
s=new()
s.hold=true
T.eq(step(s),"idle")
s.requestJump=true
T.eq(step(s),"jump")
T.eq(s.requestJump,false)
T.eq(s.event,"jump")
for i=1,3 do step(s) end
T.ok(s.pos.Y>3)
for i=1,3 do step(s) end
T.eq(s.event,"land")
T.eq(s.pos.Y,0)
T.eq(s.pos.X,0)
T.eq(s.jumpPhase,nil)
ceiling=true
s.requestJump=true
T.eq(step(s),"idle")
T.eq(s.event,"blocked")
ceiling=false
T.section("Safe gaps, ledges, spontaneous jumps and obstructions")
s=new()
gap=true
T.eq(step(s),"jump")
for i=1,8 do step(s) end
T.eq(s.event,"land")
T.eq(s.pos.X,5)
gap=false
s=new()
cliff=true
T.eq(step(s),"idle")
T.eq(s.event,"edge")
T.ok(s.nav.detour)
T.ok(s.pos.X<=1)
cliff=false
wall=true
s=new()
T.eq(step(s),"idle")
T.eq(s.event,"blocked")
T.ok(s.nav.detour)
wall=false
s=new()
s.nav.nextHop=0
T.eq(step(s),"jump")
T.eq(s.event,"jump")

s=new()
hurdle=true
T.eq(step(s),"jump")
for i=1,8 do step(s) end
T.eq(s.event,"land")
T.ok(s.pos.X>2.5)

T.section("Intentional search")
s=new()
s.search={kind="sand",scanAt=0}
env.workspace._p.Raycast=function(_,p)
	return {Position=v(p.X,0,p.Z),Normal=v(0,1,0),Material={Name=p.Z>3 and "Sand" or "Grass"}}
end
for i=1,6 do step(s) end
T.eq(s.surface,"sand")
T.ok(s.pos.Z>3)
