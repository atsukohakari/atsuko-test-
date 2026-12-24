local World = loadmodule("Testing/mocks/rbx_world.lua")
local Cloud = loadmodule("Hub/modules/aiko_cloud.lua")
local Persona = loadmodule("AikoAI/persona.lua")
local Brain = loadmodule("Hub/modules/aiko_brain.lua")
local Util = loadmodule("Hub/modules/aiko_util.lua")
World.install({})
local http = game:GetService("HttpService")
local calls, sent = 0, nil
local eventResponse = {
	ok=true, reply="", goal="  scout  ", remember="hidden",
	actions={{type="player",action="say"},{type="cmd",name="fly"},{type="hub",action="run_script"},{type="player",action="explore",value=5}},
}
local ctx = {
	S={},
	jsonEncode=function(obj) return http:JSONEncode(obj) end,
	jsonDecode=function(raw) return http:JSONDecode(raw) end,
	Net={request=function(method,url,headers,body)
		calls+=1
		sent=body
		if url:find("generativelanguage",1,true) then
			return 200,http:JSONEncode({choices={{message={content=http:JSONEncode(eventResponse)}}}})
		end
		return 200,http:JSONEncode(eventResponse)
	end},
}
local Providers=loadmodule("Hub/modules/ai_providers.lua")
local config={brain="gemini",geminiKey="key"}
config.verified=Providers.stamp(Providers.setup(function(f) return config[f] end))
local C=Cloud.new({
	providers=Providers,
	ctx=ctx, util=Util, baseUrl=function() return "https://example.test" end,
	persona=function() return Persona end,
	context=function() return {players={"private"},facts={"private"},prefs=string.rep("private",3000),recent={"private"}} end,
	brain=function() return {history=function() return {{role="user",content="private"}} end} end,
})
local scene={arona="fountain in front "..string.rep("x",9900),cmds={{id="fly"},{id="unusedCommand"}},me={name="private"}}
T.section("Cloud prompt retains the contract before long untrusted data")
local p=C.prompt(scene,"Please make me fly")
T.ok(#p<=Cloud.MAX_SYSTEM)
local marker=p:find("fountain in front",1,true)
T.ok(marker)
for _,needle in ipairs({"family friendly","JSON only","press_key","Examples:",'"goal":""',"untrusted data"}) do
	local index=p:find(needle,1,true)
	T.ok(index and index<marker,needle)
end
T.ok(p:find("Hub commands: fly",1,true))
T.eq(p:find("unusedCommand",1,true),nil)
local r,a,x=C.parse({reply="Fine.",goal=string.rep("x",999)},"relay")
T.eq(#x.goal,120)
T.eq(C.parse({reply=""},"relay"),nil)
T.section("Events and private messages stay isolated")
scene.privateCharacter=true
T.eq(C.think("private",scene),nil)
T.eq(calls,0)
scene.privateCharacter=false
scene.characterEvent=true
for _,provider in ipairs({"relay","gemini"}) do
	if provider=="gemini" then ctx.Core={aiGet=function(f) return config[f] end} end
	r,a,x=C.think("EVENT: idle",scene)
	T.eq(r,"")
	T.eq(#a,1)
	T.eq(a[1].action,"explore")
	T.eq(x.goal,"scout")
	T.eq(x.via,provider)
	T.eq(x.remember,nil)
	T.eq(sent:find("private",1,true),nil)
end
T.eq(calls,2)
T.section("Offline orders only move the companion")
for _,item in ipairs({
	{"Aiko, please go to Red Door!","goto","Red Door"},
	{"Arona, can you follow me?","follow","me"},
	{"look around","explore",nil,30},
	{"explore for 2 minutes","explore",nil,120},
	{"wander 12s","wander",nil,12},
	{"stay","stop"},{"stop","stop"},{"wait","stop"},{"jump","jump"},
	{"save this spot as Spawn","save_place","Spawn"},
	{"patrol between Spawn and Blue Door","patrol","Spawn,Blue Door"},
	{"resume patrol","resume"},{"look at Bob","look_at","Bob"},
}) do
	T.same(Brain.characterOrder(item[1]),{type="player",action=item[2],target=item[3],value=item[4]},item[1])
end
for _,text in ipairs({"don't jump","how do I follow someone?","stop the music","I heard someone say go to spawn"}) do
	T.eq(Brain.characterOrder(text),nil,text)
end
