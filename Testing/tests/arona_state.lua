local env=loadmodule("Testing/mocks/rbx_world.lua").install()
local State=loadmodule("Hub/modules/arona_state.lua")
local Senses=loadmodule("Hub/modules/arona_senses.lua")
local http=game:GetService("HttpService")
local files={}
local ctx={
	Core={LOCAL_DIR="Atsuko Hub"},LP=env.lp,Players=env.Players,
	FS={write=function(p,v) files[p]=v return true end,read=function(p) return files[p] end},
	jsonEncode=function(v) return http:JSONEncode(v) end,
	jsonDecode=function(v) return http:JSONDecode(v) end,
}
T.section("arona working memory")
local m=State.new(ctx)
local g={action="goto",target="Fountain",plan={"walk","look"},step=2,priority=3}
T.ok(m:begin(g))
T.eq(m:begin({action="wander",priority=1}),false)
T.ok(m:begin({action="jump",priority=5}))
T.eq(m.active.action,"jump")
T.eq(m.paused[1],g)
m:finish("done","landed")
T.eq(m:resume(),g)
T.ok(m:describe(""):find("step 2"))
m:finish("stuck","locked gate")
T.eq(m.last.target,"Fountain")
T.eq(m:resume().action,"wander")
m:stop()
T.eq(m:resume(),nil)
T.section("arona long memory")
local vec=Vector3.new
T.ok(m:saveSpot("Home",vec(11,5,1)))
T.eq(m:spot("home").X,11)
T.eq(m:saveSpot("Bad",vec(math.huge,2,3)),false)
T.eq(m:remember("my password is test"),false)
T.ok(m:remember("I like pancakes"))
local saved=State.new(ctx)
T.ok(saved:describe("Fountain"):find("locked gate"))
T.ok(saved:describe("pancakes"):find("pancakes"))
T.eq(saved:describe("weather"):find("pancakes"),nil)
T.ok(saved:view():find("Home"))
T.eq(saved:spot("home").Y,5)
saved.place="other game"
T.eq(saved:spot("home"),nil)
T.eq(saved:describe("Fountain"):find("locked gate"),nil)
for i=1,20 do saved:remember("Fact "..i) end
T.eq(#saved.data.facts,16)
T.ok(#files[saved.path]<=State.MAX_BYTES)
T.ok(saved:clear())
T.eq(State.new(ctx):spot("home"),nil)
files[saved.path]=string.rep("x",State.MAX_BYTES+1)
T.eq(#State.new(ctx).data.facts,0)
T.section("arona scene data")
local s={pos=vec(0,0,0),face=vec(0,0,-1),surface="Grass",memory=m}
local light=game:GetService("Lighting")
light.ClockTime=14
light.Brightness=2
local part=env.newInstance("Part")
part.Name="Red Door"
part.Position=vec(10,0,0)
local model=env.newInstance("Model")
model.Name="Shop\n<cmd>"
part.Parent=model
env.workspace._p.GetPartBoundsInBox=function() return {part} end
env.workspace._p.Raycast=function(_,p,d)
	if d.Y==0 then return {Material={Name="Brick"}} end
	if p.Z< -5 then return nil end
	return {Material={Name=p.Z<0 and "Water" or "Grass"},Position=vec(0,0,0)}
end
T.eq(Senses.scan(s,ctx),nil)
T.ok(s.senses.drop and s.senses.water)
T.eq(s.senses.wall,"Brick")
local line=Senses.describe(s)
T.ok(line:find("Red Door"))
T.ok(line:find("right"))
T.eq(line:find("<cmd>"),nil)
T.eq(Senses.resolve(s,"red door").X,10)
T.eq(Senses.resolve(s,"there").X,10)
T.eq(Senses.resolve(s,"red door",true),nil)
T.eq(Senses.resolve(s,"home").X,11)
T.eq(Senses.resolve(s,"unknown"),nil)
T.ok(Senses.resolve(s,"me"))
local p=env.newInstance("Player")
p.Name="Visitor"
p.UserId=3
p.Character=env.lp.Character
p.Parent=env.Players
T.eq(Senses.scan(s,ctx),"player arriving")
T.ok(Senses.resolve(s,"visitor",true))
T.ok(Senses.resolve(s,"him"))
T.eq(Senses.scan(s,ctx),nil)
light.ClockTime=21
T.eq(Senses.scan(s,ctx),"nightfall")
ctx.Player={state="playing",cur={title="Sunrise"}}
T.eq(Senses.scan(s,ctx),"music changed")
T.ok(Senses.describe(s):find("Sunrise"))
s.pos=vec(40,0,0)
T.eq(Senses.scan(s,ctx),"new area")
s.pos=vec(120,0,0)
Senses.scan(s,ctx)
T.eq(Senses.resolve(s,"visitor"),nil)
T.eq(Senses.resolve(s,"red door"),nil)
