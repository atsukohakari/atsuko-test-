local Live={}
local movement={["goto"]=true,walk_to=true,follow=true,patrol=true,wander=true,explore=true}
local function nextIdle(s)
	local level=s.ctx.Core.aronaFrequency or 2
	return s.time+math.random(level==3 and 35 or level==1 and 120 or 70,level==3 and 60 or level==1 and 180 or 120)
end

function Live.initBody(s,ctx,say)
	s.ctx,s.say=ctx,say
	for _,name in ipairs({"arona_path","arona_senses","arona_state","ai_chat"}) do
		local mod,why=ctx.Core.loadModule(name,true)
		if not mod then return false,why or name end
		s[name]=mod
	end
	s.memory=s.arona_state.new(ctx)
	s.chat=s.ai_chat.new(ctx)
	s.roamRadius=ctx.Core.aronaRadius or 45
	s.generation,s.nextScan,s.nextIdle=0,0,nextIdle(s)
	s.cooldowns={}
	return true
end

local function interrupt(s)
	s.generation+=1
	s.pending,s.report,s.queue,s.search,s.nextOrder=nil,nil,nil,nil,nil
	s.nextIdle=nextIdle(s)
end

function Live.cancel(s)
	interrupt(s)
	s.arona_path.cancel(s)
	s.memory:stop()
	s.intent="waiting here"
end

local function event(s,key)
	if (s.cooldowns[key] or 0)>s.time then return end
	s.cooldowns[key]=s.time+35
	s.pending={key=key,expires=s.time+12}
end

local function scan(s)
	s.nextScan=s.time+3
	local ok,change=pcall(s.arona_senses.scan,s,s.ctx)
	if ok and change and (change=="low health" or change=="falling") then event(s,change) end
end

function Live.context(s,query,auto)
	if s.time>=s.nextScan then scan(s) end
	local goal=s.memory.active
	local state=auto and (goal and goal.action or "idle") or s.memory:describe(query,true)
	return state.." "..s.arona_senses.describe(s)
end

local function target(s,name,person)
	if not s.pos then return nil end
	return s.arona_senses.resolve(s,name,person)
end

local function begin(s,goal)
	local ok,reason=s.arona_path.start(s,goal)
	if not ok then
		s.memory:finish("failed",reason)
		return false,reason
	end
	return true
end

local function order(s,a,auto)
	local op=a.action
	local name=type(a.target)=="string" and a.target or ""
	if op=="stop" or op=="unfollow" then
		Live.cancel(s)
		return true,"Stopped. I'll stay here."
	end
	if op=="resume" then
		if #s.memory.paused==0 then return false,"There's no paused route." end
		if s.memory.active then s.memory:finish("stopped","replaced by resume") end
		local g=s.memory:resume()
		local ok,why=begin(s,g)
		return ok,why or "Resuming my previous route."
	end
	if op=="save_place" then
		if not s.pos or s.jumpPhase then return false,"Let me stand on solid ground first." end
		if not s.memory:saveSpot(name,s.pos) then return false,"I need a short place name." end
		return true,"I'll remember this spot as "..name.."."
	end
	if op=="jump" then
		if s.jumpPhase or not s.pos then return false,"I need both feet on the ground." end
		s.requestJump=true
		return true,"I'll jump if there's room!"
	end
	if op=="look_at" then
		local pos=target(s,name)
		if not pos then return false,"I can't locate that." end
		local d=Vector3.new(pos.X-s.pos.X,0,pos.Z-s.pos.Z)
		if d.Magnitude>0.1 then s.face=d.Unit end
		s.lookUntil=s.time+2
		s.lookFace=s.face
		return true,"Looking at "..name.."."
	end
	if not movement[op] then return false,"I can only move my own character here." end
	local g={action=op,target=name,value=a.value,priority=auto and 1 or 10,plan={"locate","travel","check"},step=1,auto=auto}
	if op=="patrol" then
		local names={}
		for token in name:gmatch("[^,]+") do
			local spot=token:match("^%s*(.-)%s*$")
			if not target(s,spot) then return false,"I can't locate "..spot.."." end
			table.insert(names,spot)
		end
		if #names<2 or #names>8 then return false,"Name two to eight stops, separated by commas." end
		g.count=#names
		g.resolve=function(index) return target(s,names[index]) end
	elseif op~="wander" and op~="explore" then
		g.resolve=function() return target(s,name,op=="follow") end
		if not g.resolve() then return false,"I can't locate "..name.." here." end
	end
	local paused=s.memory.active
	if paused and paused.auto then s.memory:finish("stopped","player took over") paused=nil end
	if not s.memory:begin(g) then return false,"I'm still working on your previous request." end
	local ok,why=begin(s,g)
	if not ok then return false,why end
	g.step=2
	local reply=op=="follow" and "I'll follow "..(name=="me" and "you" or name).."." or op=="patrol" and "Starting my patrol." or
		(op=="wander" or op=="explore") and "I'll scout nearby and report back." or "On my way to "..name.."."
	if paused then reply=reply.." I paused my last route. Say resume to return to it." end
	return true,reply
end

local function nearbyObject(s,name)
	local v=s.senses
	local root=s.char and s.char:FindFirstChild("HumanoidRootPart")
	if not v or not root then return false end
	for _,obj in ipairs(v.objects) do
		if obj.name==name and (obj.pos-root.Position).Magnitude<=s.roamRadius
			and not s.memory:spot(name) and not target(s,name,true) then return true end
	end
	return false
end

function Live.actions(s,list,goal,auto)
	if type(list)~="table" or not list[1] then return 0 end
	if auto and (s.hold or s.path or s.search or s.nextOrder or not s.ctx.Core.aronaExplore) then return 0 end
	local queue={}
	for i=1,math.min(#list,auto and 1 or 5) do
		local a=list[i]
		if type(a)~="table" or a.type~="player" then return 0,"Only character movement is available here." end
		if auto and not ((a.action=="goto" or a.action=="walk_to" or a.action=="look_at") and nearbyObject(s,a.target)
			or a.action=="wander" or a.action=="explore" or a.action=="jump") then return 0 end
		if not movement[a.action] and a.action~="jump" and a.action~="stop" and a.action~="look_at" then return 0,"Use the hub controls for that." end
		table.insert(queue,a)
	end
	local first=table.remove(queue,1)
	local ok,why=order(s,first,auto)
	if not ok then return 0,why end
	if s.memory.active then
		s.memory.active.label=goal
		if #queue>0 then s.memory.active.plan=list end
	end
	if first.action~="stop" then s.queue=queue end
	return 1,why
end

local function speak(s,line,private)
	if type(line)=="string" and line~="" then s.say(line,private) end
end

local function perform(s,verb,target,auto)
	if not verb then return end
	local op=({follow="follow",stay="stop",stop="stop",jump="jump",explore="explore",wander="wander",goto="goto",look="look_at"})[verb]
	if not op then
		if s.emoteStart and not auto then s.emoteStart(verb) end
		return
	end
	local name=op=="follow" and "me" or (target or "")
	local _,why=Live.actions(s,{{type="player",action=op,target=name}},nil,auto)
	if not auto and why and (not s.memory.active) and (op=="goto" or op=="follow") and not s.path then s.report=why end
	if not auto and op~="stop" and op~="jump" and op~="look_at" then s.hold=false end
end

function Live.answer(s,text,private)
	s.generation+=1
	s.pending=nil
	s.nextIdle=nextIdle(s)
	s.private=private
	scan(s)
	local q=text:lower():match("^%s*(.-)%s*$"):gsub("[%.%!%?]+$","")
	local fact=q:match("^remember that (i .+)$") or q:match("^remember that (my .+)$")
	if fact then
		speak(s,s.memory:remember(fact) and "I'll remember that." or "I won't save that information.",private)
		return
	end
	if q=="stop" or q=="stay" or q=="wait" then
		Live.cancel(s)
		speak(s,"Okay, I'll stay here.",private)
		return
	end
	local gen=s.generation
	s.thinking=true
	s.chat.ask(text,{name=s.profile and s.profile.name or "Arona",senses=Live.context(s,q,false)},function(reply,problem,verb,target)
		if gen~=s.generation or s.closed then return end
		s.thinking=false
		speak(s,problem or reply,private)
		if not problem then perform(s,verb,target,false) end
	end)
end

local function typing(s)
	local input=s.ctx.UserInputService
	return input and input:GetFocusedTextBox()~=nil
end

local function blocked(s)
	return s.closed or s.busy or s.thinking or typing(s) or s.ctx.Core.aronaChatter==false or s.time<s.untilAt or s.remaining~=""
end

local function react(s,key)
	if not s.ctx.Core.aronaEvents then return end
	s.thinking=true
	local gen=s.generation
	s.chat.ask(key,{name=s.profile and s.profile.name or "Arona",senses=Live.context(s,"",true),event=true},function(reply,problem,verb,target)
		if gen~=s.generation or s.closed then return end
		s.thinking=false
		if problem or blocked(s) then return end
		speak(s,reply)
		perform(s,verb,target,true)
	end)
end

function Live.step(s,root,dt)
	local c=s.ctx.Core
	s.roamRadius=c.aronaRadius or 45
	local hum=s.char and s.char:FindFirstChildOfClass("Humanoid")
	local moving=hum and hum.MoveDirection and hum.MoveDirection.Magnitude>0.1
	if moving and not s.wasMoving and (s.path or s.search or s.nextOrder) then
		Live.cancel(s)
	end
	s.wasMoving=moving
	if hum and hum.MaxHealth and hum.MaxHealth>0 then
		local low=hum.Health/hum.MaxHealth<=0.25
		if low and not s.low then event(s,"low health") end
		s.low=low
	end
	local falling=root and root.AssemblyLinearVelocity and root.AssemblyLinearVelocity.Y < -45
	if falling and not s.falling then
		if s.path then Live.cancel(s) end
		event(s,"falling")
	end
	s.falling=falling
	if s.time>=s.nextScan then scan(s) end
	local status,reason=s.arona_path.step(s,root,dt)
	if status then
		local g=s.memory.active
		if g then g.step=3 end
		s.memory:finish(status,reason)
		if status~="done" then s.queue=nil end
		if status~="done" and g and not g.auto then s.report="I couldn't get there: "..reason.."." end
		if g and g.auto then s.hold=false end
	end
	if s.queue and #s.queue>0 and not s.path and not s.jumpPhase and not s.requestJump then
		local a=table.remove(s.queue,1)
		local ok,why=order(s,a,false)
		if not ok then s.queue=nil s.report=why end
	end
end

function Live.after(s)
	if s.lookUntil and s.time<s.lookUntil and s.motion=="idle" then s.face=s.lookFace end
	if typing(s) or s.busy or s.time<s.untilAt or s.remaining~="" then return end
	if s.report then
		local line=s.report
		s.report=nil
		speak(s,line,s.private)
		return
	end
	if blocked(s) then return end
	if s.pending and s.time>s.pending.expires then s.pending=nil end
	if s.pending or s.time>=s.nextIdle then
		local key=s.pending and s.pending.key or "idle"
		s.pending=nil
		s.nextIdle=nextIdle(s)
		react(s,key)
	end
end

return Live
