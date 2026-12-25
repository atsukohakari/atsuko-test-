local Nav = {}
local up = Vector3.new(0,1,0)
local function flat(v)
	return Vector3.new(v.X,0,v.Z)
end

local function ground(s,p,rise)
	rise = rise or 1.1
	local hit = workspace:Raycast(p + up*rise,-up*(rise+3),s.params)
	if not hit or hit.Normal.Y<0.7 or hit.Material==Enum.Material.Water or hit.Material==Enum.Material.CrackedLava then return end
	if hit.Instance then
		local name=string.lower(hit.Instance.Name)
		if name:find("lava",1,true) or name:find("kill",1,true) or name:find("acid",1,true)
			or name:find("spike",1,true) or name:find("damage",1,true) or name:find("hazard",1,true) then return end
	end
	return hit
end

local function within(s,point)
	local n=s.nav
	if not n.center then return true end
	local d=flat(point-n.center).Magnitude
	return d<=n.radius or d<flat(s.pos-n.center).Magnitude
end

local function stand(s,hit)
	s.pos = hit.Position
	s.surface = string.lower(hit.Material.Name)
end

local function clear(s,a,b,feet)
	local height = math.max(3,s.height or 7)
	local size = Vector3.new(1.5,height-feet,1.5)
	if (b-a).Magnitude<0.001 then return true end
	return not workspace:Blockcast(CFrame.new(a+up*((height+feet)*0.5)),size,b-a,s.params)
end

local function arc(j,t)
	return j.start:Lerp(j.finish,t) + up*(4*j.lift*t*(1-t))
end

local function launch(s,dir,distance)
	local n = s.nav
	local target = s.pos + dir*distance
	if not within(s,target) then return false end
	local hit = ground(s,target,3.4)
	if not hit or math.abs(hit.Position.Y-s.pos.Y)>2.8 then return false end
	if distance>0 then
		local side = Vector3.new(-dir.Z,0,dir.X)*0.65
		for _,offset in ipairs({side,-side,dir*0.8,-dir*0.8}) do
			local edge = ground(s,hit.Position+offset)
			if not edge or math.abs(edge.Position.Y-hit.Position.Y)>0.8 then return false end
		end
	end
	local j = {start=s.pos,finish=hit.Position,lift=3.3+math.abs(hit.Position.Y-s.pos.Y)*0.25,
		duration=0.56+distance*0.035,elapsed=0}
	local last = s.pos
	for i=1,8 do
		local nextPoint = arc(j,i/8)
		if not clear(s,last,nextPoint,0.25) then return false end
		last = nextPoint
	end
	s.intent,s.event,s.jumpPhase = "jumping","jump",0
	n.jump = j
	n.nextHop = s.time + math.random(12,28)
	return true
end

local function airborne(s,dt)
	local n = s.nav
	local j = n.jump
	j.elapsed += dt
	local t = math.min(1,j.elapsed/j.duration)
	local p = arc(j,t)
	local hit = ground(s,j.finish)
	if not hit or math.abs(hit.Position.Y-j.finish.Y)>0.8 or not clear(s,s.pos,p,0.22) then
		s.pos,n.jump,s.jumpPhase,n.goal = j.start,nil,nil,nil
		s.intent,s.event = "checking the landing","blocked"
		n.pause = s.time+0.4
		return "idle"
	end
	s.pos,s.jumpPhase = p,t
	if t<1 then return "jump" end
	stand(s,hit)
	n.jump,s.jumpPhase,s.event = nil,nil,"land"
	s.intent = "getting my balance"
	return "idle"
end

local function turn(dir,angle)
	local x,z = math.cos(angle),math.sin(angle)
	return Vector3.new(dir.X*x-dir.Z*z,0,dir.X*z+dir.Z*x)
end

local function choose(s,heading,detour)
	local n = s.nav
	local best,score
	local sign = n.side
	for _,angle in ipairs({0,0.72,-0.72,1.44,-1.44,2.2,-2.2,math.pi}) do
		if detour and angle==0 then continue end
		local dir = turn(heading,angle*sign)
		local probe = s.pos + dir*3
		local hit = ground(s,probe,2.5)
		local midway = ground(s,s.pos+dir*1.3)
		if hit and midway and within(s,probe) and math.abs(midway.Position.Y-s.pos.Y)<1 and math.abs(hit.Position.Y-s.pos.Y)<=2 and clear(s,s.pos,hit.Position,0.85) then
			local value = dir:Dot(heading)*2 + math.random()*1.2
			if not within(s,s.pos+dir*10) then value-=4 end
			if not detour then
				if string.lower(hit.Material.Name)~=s.surface then value+=1 end
				for _,prev in ipairs(n.trail) do
					if (s.pos+dir*12-prev).Magnitude<14 then value-=2 end
				end
			elseif angle>0 then
				value+=1
			end
			if not score or value>score then best,score=dir,value end
		end
	end
	if not best then
		s.intent,s.event = "looking for a safe path","blocked"
		n.pause,n.goal = s.time+1,nil
		return
	end
	if not detour then
		table.insert(n.trail,s.pos)
		if #n.trail>8 then table.remove(n.trail,1) end
	end
	local stride = detour and 6 or math.random(22,52)
	if s.pathRoam=="wander" then stride=math.min(stride,10) end
	while stride>3 and not within(s,s.pos+best*stride) do stride=math.max(3,stride-3) end
	n.goal = s.pos + best*stride
	n.running = s.pathRoam~="wander" and not detour and math.random()<0.32
	n.detour = detour
end

local function scan(s,n)
	local goal=s.search
	if not goal or n.detour or s.time<goal.scanAt then return end
	goal.scanAt=s.time+1.25
	for _,range in ipairs({4,10,18}) do
		for i=0,7 do
			local dir=turn(s.face,i*math.pi/4)
			local floor=ground(s,s.pos+dir*range,3)
			if floor and within(s,floor.Position) and string.lower(floor.Material.Name)==goal.kind
				and clear(s,s.pos,floor.Position,0.85) then
				n.goal,n.running,n.pause=floor.Position,false,0
				return
			end
		end
	end
end

local function direct(s,target)
	local d=flat(target-s.pos)
	if d.Magnitude<0.8 then return true end
	if math.abs(target.Y-s.pos.Y)>4 then return false end
	local dir,y=d.Unit,s.pos.Y
	for step=2,math.min(d.Magnitude,40),2 do
		local hit=ground(s,Vector3.new(s.pos.X+dir.X*step,y,s.pos.Z+dir.Z*step),2.6)
		if not hit or hit.Position.Y<y-2.5 or hit.Position.Y>y+2.2 then return false end
		y=hit.Position.Y
	end
	local mid=s.pos+dir*math.min(d.Magnitude,40)
	return clear(s,s.pos,Vector3.new(mid.X,y,mid.Z),2.3)
end

local function crumbs(s,root)
	local n=s.nav
	n.crumbs=n.crumbs or {}
	local hit=ground(s,root.Position-up*2,3)
	if not hit then return end
	local last=n.crumbs[#n.crumbs]
	if not last or flat(hit.Position-last).Magnitude>3 then
		table.insert(n.crumbs,hit.Position)
		if #n.crumbs>60 then table.remove(n.crumbs,1) end
	end
end

local function move(s,root,dt,explore)
	s.event = nil
	if not s.nav then
		s.nav = {trail={},pause=0,nextHop=s.time+math.random(7,15),side=math.random()<0.5 and -1 or 1}
	end
	local n = s.nav
	local requested = s.requestJump
	s.requestJump = false
	if n.jump then return airborne(s,dt) end
	local mode = s.hold and "hold" or (s.pathGoal and "path" or ((explore or s.pathRoam or s.search) and "explore" or "follow"))
	n.center = mode=="explore" and root.Position or nil
	n.radius = math.max(5,s.roamRadius or 45)
	if s.pathRoam=="wander" then n.radius=math.min(n.radius,16) end
	if n.mode~=mode then
		n.mode,n.goal,n.detour,n.pause = mode,nil,false,0
	end
	local follow = mode=="follow"
	if follow and (not s.pos or (s.pos-root.Position).Magnitude>120) then
		s.pos,n.lost,n.goal = nil,nil,nil
	end
	local floor
	if s.pos or n.lost then
		floor = ground(s,s.pos or n.lost)
	elseif s.time>=n.pause then
		floor = ground(s,(root.CFrame*CFrame.new(3,-2,4)).Position,3) or ground(s,root.Position-up*2,3)
	end
	if not floor then
		n.lost,n.goal = s.pos or n.lost,nil
		s.pos,s.intent,s.event = nil,"looking for solid ground","edge"
		return nil
	end
	stand(s,floor)
	n.lost = nil
	if requested then
		if s.pathHop and s.pathGoal then
			s.pathHop=nil
			local delta=flat(s.pathGoal-s.pos)
			if delta.Magnitude>0.1 then
				s.face=delta.Unit
				if launch(s,s.face,math.min(7,delta.Magnitude)) then return "jump" end
				s.event,s.intent="blocked","checking for a safe landing"
				return "idle"
			end
		end
		if launch(s,s.face,0) then return "jump" end
		s.event,s.intent = "blocked","checking the space overhead"
		return "idle"
	end
	if s.hold then
		s.intent = "waiting here"
		return "idle"
	end
	if mode=="path" then
		n.goal,n.pause,n.running=s.pathGoal,0,true
	elseif mode=="explore" then
		local home=flat(root.Position-s.pos)
		if home.Magnitude>n.radius then
			if not n.detour then n.goal,n.running,n.pause=root.Position,true,0 end
		elseif n.goal and not within(s,n.goal) then
			n.goal,n.detour,n.pause=nil,false,0
		end
		scan(s,n)
	end
	if s.time<n.pause then return "idle" end
	if mode=="path" and flat(n.goal-s.pos).Magnitude<0.05 then return "idle" end
	if mode~="path" and n.goal and flat(n.goal-s.pos).Magnitude<0.6 then
		n.goal,n.detour = nil,false
		if not follow then
			s.intent,n.pause = "looking around",s.time+0.5+math.random()*1.8
			return "idle"
		end
	end
	if follow then
		crumbs(s,root)
		local beside = (root.CFrame*CFrame.new(3,0,4)).Position
		n.detour = false
		if direct(s,beside) then
			n.goal,n.crumbs = beside,{}
		else
			while n.crumbs[1] and flat(n.crumbs[1]-s.pos).Magnitude<1.2 do table.remove(n.crumbs,1) end
			n.goal = n.crumbs[1] or beside
		end
		if flat(n.goal-s.pos).Magnitude<0.8 then
			local toward = flat(root.Position-s.pos)
			if toward.Magnitude>0.1 then s.face=toward.Unit end
			s.intent = "staying close to you"
			return "idle"
		end
	elseif not n.goal then
		choose(s,s.face,false)
		if not n.goal then return "idle" end
	end
	local delta = flat(n.goal-s.pos)
	local dir = delta.Unit
	local speed = follow and math.clamp(delta.Magnitude*1.5,7,22) or (n.running and 11 or 6)
	if mode=="path" and s.path and s.path.action=="follow" then
		speed=math.clamp(flat(s.path.target-s.pos).Magnitude*1.4,8,22)
	end
	if s.pathRoam=="wander" then speed=4 end
	local nextPos = s.pos + dir*math.min(delta.Magnitude,speed*dt)
	if not within(s,nextPos) then n.goal=nil return "idle" end
	local hit = ground(s,nextPos,2.6)
	local ahead = ground(s,s.pos+dir*1.3,2.6)
	local edge = not hit or not ahead or hit.Position.Y<s.pos.Y-2.5 or ahead.Position.Y<s.pos.Y-2.5
	s.face = dir
	local sweep = (nextPos-s.pos).Magnitude>1.3 and hit or ahead
	if edge or hit.Position.Y>s.pos.Y+2.2 or ahead.Position.Y>s.pos.Y+2.2 or not clear(s,s.pos,sweep.Position,math.abs(sweep.Position.Y-s.pos.Y)>0.3 and 2.3 or 0.85) then
		if follow then
			if launch(s,dir,5) or launch(s,dir,7) then return "jump" end
			n.stuck = (n.stuck or 0)+dt
			if n.stuck>2 then s.pos,n.lost,n.stuck,n.crumbs = nil,nil,nil,{} end
		elseif mode~="path" then
			if launch(s,dir,5) or launch(s,dir,7) then return "jump" end
			choose(s,dir,true)
		end
		s.event = edge and "edge" or "blocked"
		s.intent = edge and "looking for a safe crossing" or "finding a way around an obstacle"
		return "idle"
	end
	stand(s,hit)
	n.stuck = nil
	s.intent = n.detour and "taking a detour" or (follow and "following you" or "exploring a new route")
	if mode=="path" then s.intent="following a route"
	elseif s.pathRoam=="wander" then s.intent="strolling nearby" end
	return speed>=10 and "run" or "walk"
end

function Nav.step(s,root,dt,explore)
	s.motion = move(s,root,math.clamp(dt,0,0.1),explore)
	return s.motion
end

return Nav
