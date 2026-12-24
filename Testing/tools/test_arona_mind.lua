local env=loadmodule("Testing/mocks/rbx_world.lua").install()
local M=loadmodule("Hub/modules/arona_mind.lua")
local root=env.lp.Character:FindFirstChild("HumanoidRootPart")
local s={time=0,pos=root.Position+Vector3.new(24,0,0),face=Vector3.new(1,0,0),surface="grass",intent="taking a detour"}
local n=0
local ctx={LP=env.lp, Core={aronaExplore=true},Bus={fire=function(name) T.eq(name,"aronaPrefs") n+=1 end}}
env.workspace._p.Raycast=function() return {Material={Name="Brick"}} end
local function ask(text) return M.answer(s,ctx,text) end
local lines={}
local function tick(t)
	s.time=t
	M.tick(s,ctx,function(line) lines[#lines+1]=line end)
end
tick(0)
T.ok(ask("Where are you?"):find("24 studs to your right"))
T.ok(ask("what can you see?"):find("brick"))
T.ok(ask("what are you doing"):find("taking a detour"))
T.eq(ask("How do I jump in this game?"),nil)
T.eq(ask("Don't jump!"),nil)
T.ok(ask("Arona, can you jump please?"))
T.eq(s.requestJump,true)
ask("stay here")
T.eq(s.hold,true)
ask("come back")
T.eq(s.hold,false)
T.eq(ctx.Core.aronaExplore,false)
ask("go explore")
T.eq(ctx.Core.aronaExplore,true)
ask("follow me")
T.eq(ctx.Core.aronaExplore,false)
T.eq(n,4)
ask("be quiet")
s.event="edge"
tick(50)
T.eq(#lines,0)
T.ok(ask("why?"):find("dropped"))
ask("talk again")
s.busy=true
tick(100)
T.eq(#lines,0)
s.busy=false
s.untilAt=110
tick(105)
T.eq(#lines,0)
tick(111)
T.eq(#lines,1)
tick(112)
T.eq(#lines,1)
s.event="blocked"
tick(124)
T.eq(#lines,2)
T.ok(M.context(s):find("room"))
for i,name in ipairs({"wood","sand","mud","stone","ice"}) do
	s.surface=name
	tick(125+i)
end
T.ok(ask("where have you been"):find("sand, then mud, then stone, then ice"))
T.eq(#s.mind.places,4)
s.mind.offer="explore"
s.mind.offeredFrom="follow"
s.mind.expires=s.time+10
ask("yes")
T.eq(ctx.Core.aronaExplore,true)
T.ok(ask("hello"):find("Hi!"))
T.ok(M.describe(nil):find("solid ground"))
s.event,s.intent="blocked","checking the space overhead"
tick(140)
T.ok(lines[#lines]:find("overhead"))
T.ok(ask("why?"):find("overhead"))

T.section("Timed instructions")
T.ok(ask("Explore for 20 seconds then follow me."):find("20"))
T.ok(ask("what are you thinking"):find("follow you"))
s.time+=19
M.advance(s,ctx)
T.eq(ctx.Core.aronaExplore,true)
s.time+=1
M.advance(s,ctx)
T.eq(ctx.Core.aronaExplore,false)
T.eq(s.nextOrder,nil)
ask("stay for 5 seconds then explore")
T.eq(s.hold,true)
ask("follow me")
s.time+=10
M.advance(s,ctx)
T.eq(ctx.Core.aronaExplore,false)
T.eq(s.hold,false)
T.ok(ask("Explore for 900 seconds then stay"):find("300"))

T.section("Search, success and timeout")
s.event,s.intent=nil,nil
T.ok(ask("look for sand"):find("sand"))
T.eq(s.search.kind,"sand")
s.surface="sand"
tick(s.time+1)
T.eq(s.hold,true)
T.eq(s.search,nil)
T.ok(lines[#lines]:find("Found sand"))
ask("find grass")
s.time+=46
M.advance(s,ctx)
tick(s.time)
T.eq(s.search,nil)
T.ok(lines[#lines]:find("couldn't reach"))
