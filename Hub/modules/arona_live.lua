local Live={}
local movement={["goto"]=true,walk_to=true,follow=true,patrol=true,wander=true,explore=true}
local function nextIdle(s)
	local level=s.ctx.Core.aronaFrequency or 2
	return s.time+math.random(level==3 and 20 or level==1 and 45 or 25,level==3 and 35 or 60)
end

function Live.initBody(s,ctx,say)
	s.ctx,s.say=ctx,say
	for _,name in ipairs({"arona_path","arona_senses","arona_state","aiko_brain"}) do
		local mod,why=ctx.Core.loadModule(name,true)
		if not mod then return false,why or name end
		s[name]=mod
	end
	s.memory=s.arona_state.new(ctx)
	s.privateBrain=s.aiko_brain.new()
	s.roamRadius=ctx.Core.aronaRadius or 45
	s.generation,s.nextScan,s.nextCloud,s.nextIdle=0,0,0,nextIdle(s)
	s.cooldowns,s.recent,s.steps={}, {},0
	return true
end

local function interrupt(s)
	s.generation+=1
	s.pending,s.report,s.result,s.queue,s.search,s.nextOrder=nil,nil,nil,nil,nil,nil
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
	if ok and change then event(s,change) end
end

function Live.context(s,query,auto)
	if s.time>=s.nextScan then scan(s) end
	local goal=s.memory.active
	local state=auto and (goal and goal.action or "idle") or s.memory:describe(query,true)
	return state.." "..s.arona_senses.describe(s).." "..s.brainModule.context(s)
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

local function reportScene(s)
	local v=s.senses
	if not v then return s.brainModule.describe(s) end
	local item=v.objects[1] or v.players[1]
	local line=s.brainModule.describe(s)
	if item then line=line.." "..item.name.." is "..math.floor(item.distance+0.5).." studs "..item.direction.."." end
	if v.water then line=line.." Water nearby." elseif v.drop then line=line.." There's a drop ahead." end
	return line
end

local function chain(text)
	local q=text:gsub("[%.!%?]+$",""):gsub(",? [Aa]nd [Tt]hen ","\n"):gsub(",? [Tt]hen ","\n")
	if not q:find("\n",1,true) then return nil end
	return q
end

local function orders(s,text)
	local q=chain(text)
	if not q then return nil end
	local list={}
	for part in q:gmatch("[^\n]+") do
		local a=s.aiko_brain.characterOrder(part)
		if not a or a.action=="stop" or a.action=="resume" or #list>=5 then return nil end
		table.insert(list,a)
	end
	if #list<2 then return nil end
	return list
end

local instant={jump=true,look_at=true,save_place=true}

function Live.answer(s,text,private)
	s.generation+=1
	s.pending=nil
	s.nextIdle=nextIdle(s)
	s.steps=0
	s.private=private
	scan(s)
	local q=text:lower():match("^%s*(.-)%s*$"):gsub("[%.%!%?]+$","")
	local fact=q:match("^remember that (i .+)$") or q:match("^remember that (my .+)$")
	if fact then return s.memory:remember(fact) and "I'll remember that." or "I won't save that information." end
	if q=="what do you remember" then return s.memory:describe(q) end
	if q=="what do you see" or q=="what can you see" then return reportScene(s) end
	if q=="why did you stop" and s.memory.last then return s.memory.last.status.." — "..s.memory.last.reason end
	if s.memory.active and (q=="what are you doing" or q=="what are you thinking" or q=="what s your plan") then
		return "I'm working on "..s.memory.active.action.." "..(s.memory.active.target or "").."."
	end
	local list=orders(s,text)
	if list then
		s.queue,s.report=nil,nil
		local first=table.remove(list,1)
		local ok,reply=order(s,first,false)
		if ok then s.queue=list reply=reply.." Then "..#list.." more." end
		return reply
	end
	local a=s.aiko_brain.characterOrder(text)
	if q=="again" and s.memory.last then a=s.memory.last end
	if a and not q:find(" then ",1,true) then
		if not instant[a.action] then s.queue,s.report=nil,nil end
		local _,reply=order(s,a,false)
		return reply
	end
	local oldSearch,oldTimer=s.search,s.nextOrder
	local line=s.brainModule.answer(s,s.ctx,text)
	if s.search~=oldSearch or s.nextOrder~=oldTimer then
		s.arona_path.cancel(s)
		s.memory:stop()
		s.queue,s.report=nil,nil
		s.hold=q:find("^stay")~=nil
	end
	if line then return line end
	if private then
		local answer=s.privateBrain:chat(text,{me={name="friend"},people={},arona=true})
		return answer or "I'm not sure. Try asking what I can see."
	end
end

local function typing(s)
	local input=s.ctx.UserInputService
	return input and input:GetFocusedTextBox()~=nil
end

local function blocked(s)
	return s.closed or s.busy or typing(s) or s.ctx.Core.aronaChatter==false or s.time<s.untilAt or s.remaining~=""
end

local function fallback(s,key)
	local v=s.senses or {}
	local obj=v.objects and v.objects[1]
	local choices={}
	if key=="player arriving" and v.players[1] then table.insert(choices,v.players[1].name.." just came into view.") end
	if key=="music changed" then table.insert(choices,v.song and "Oh, now it's "..v.song.."." or "The sound here just changed.") end
	if key=="nightfall" then table.insert(choices,"It's getting late here. Night patrol?") end
	if key=="falling" then table.insert(choices,"That was a drop. Are you okay?") end
	if key=="low health" then table.insert(choices,"Your health is low. Want to pause here?") end
	if obj then table.insert(choices,"I spotted "..obj.name.." "..obj.direction..". Should we investigate?") end
	if v.water then table.insert(choices,"Water nearby. I'll keep my feet dry.") end
	local surface=s.surface or "ground"
	table.insert(choices,"Is this "..surface.." a good place for my tiny kingdom?")
	table.insert(choices,"I've been keeping an eye on the "..surface..". No surprises yet.")
	table.insert(choices,"We could name this patch of "..surface..". Any ideas?")
	for _,line in ipairs(choices) do
		if not table.find(s.recent,line) then return line end
	end
end

local function speak(s,line)
	if type(line)~="string" or line=="" or blocked(s) then return end
	for _,old in ipairs(s.recent) do
		if old:sub(1,12)==line:sub(1,12) then return end
	end
	table.insert(s.recent,line)
	if #s.recent>3 then table.remove(s.recent,1) end
	s.say(line)
end

local function react(s,key,goalResult)
	local c=s.ctx.Core
	local ai=c.Aiko
	local localLine=goalResult and key or fallback(s,key)
	if not c.aronaEvents or not ai or not ai.characterEvent or s.cloudBusy or s.time<s.nextCloud or s.steps>=3 then
		speak(s,localLine)
		return
	end
	s.cloudBusy=true
	s.nextCloud=s.time+25
	s.steps+=1
	local gen=s.generation
	task.spawn(function()
		local ok,line,acts,extra=pcall(ai.characterEvent,key,Live.context(s,"",true),s.recent)
		s.cloudBusy=false
		if gen~=s.generation or blocked(s) or not c.aronaEvents then return end
		if not ok or not line then speak(s,localLine) return end
		if s.steps<3 then Live.actions(s,acts,extra and extra.goal,true) end
		speak(s,line)
	end)
end

function Live.step(s,root,dt)
	local c=s.ctx.Core
	s.roamRadius=c.aronaRadius or 45
	local hum=s.char and s.char:FindFirstChildOfClass("Humanoid")
	local moving=hum and hum.MoveDirection and hum.MoveDirection.Magnitude>0.1
	if moving and not s.wasMoving and (s.path or s.search or s.nextOrder) then
		Live.cancel(s)
		s.report="I paused here when you moved."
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
		s.report=(status=="done" and "Done. " or "I stopped. ")..reason.."."
		if status=="done" and g and (g.action=="explore" or g.action=="wander") then s.report=reportScene(s) end
		if #s.memory.paused>0 then s.report=s.report.." Say resume for the paused route." end
		if g and g.auto then s.hold=false end
	end
	if s.queue and #s.queue>0 and not s.path and not s.jumpPhase and not s.requestJump then
		local a=table.remove(s.queue,1)
		local ok,why=order(s,a,false)
		s.report=nil
		if not ok then s.queue=nil s.report=why end
	end
end

function Live.after(s)
	if s.lookUntil and s.time<s.lookUntil and s.motion=="idle" then s.face=s.lookFace end
	if typing(s) or s.busy or s.time<s.untilAt or s.remaining~="" then return end
	if s.report then
		local line=s.report
		s.report=nil
		s.nextIdle=nextIdle(s)
		if s.ctx.Core.aronaChatter==false or s.private then s.say(line,true) else react(s,line,true) end
		return
	end
	if blocked(s) then return end
	if s.pending and s.time>s.pending.expires then s.pending=nil end
	if s.pending or s.time>=s.nextIdle then
		local key=s.pending and s.pending.key or "idle"
		s.pending=nil
		s.nextIdle=nextIdle(s)
		if not s.memory.active and key=="idle" then s.steps=0 end
		react(s,key,false)
	end
end

return Live
