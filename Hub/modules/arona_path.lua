local Path = {}
local modes = {["goto"]=true,walk_to=true,follow=true,patrol=true,wander=true,explore=true}
local function flat(v)
	return Vector3.new(v.X,0,v.Z)
end

local function release(p)
	p.token = nil
	if p.conn then p.conn:Disconnect() p.conn=nil end
	if p.route then p.route:Destroy() p.route=nil end
	p.points,p.blocked,p.index = nil,nil,nil
end

function Path.cancel(s)
	if s.path then release(s.path) end
	if s.nav and s.nav.jump then s.pos=s.nav.jump.start end
	s.nav,s.jumpPhase,s.path,s.pathGoal,s.pathRoam,s.pathHop = nil,nil,nil,nil,nil,nil
	s.hold,s.requestJump = true,false
end

function Path.start(s,goal)
	Path.cancel(s)
	s.search,s.nextOrder = nil,nil
	if goal and (goal.action=="stop" or goal.action=="stay" or goal.action=="wait") then return true end
	if not goal or not modes[goal.action] then return false,"unknown movement" end
	local roaming = goal.action=="wander" or goal.action=="explore"
	if not roaming and type(goal.resolve)~="function" then return false,"missing destination" end
	if goal.action=="patrol" and (not goal.count or goal.count<2) then return false,"patrol needs two places" end
	s.path = {goal=goal,action=goal.action,leg=1,time=0,nextRoute=0,retries=0,still=0,missing=0,
		duration=math.clamp(tonumber(goal.value) or 30,1,300)}
	if roaming then s.pathRoam,s.hold=goal.action,false end
	return true
end

local function finish(s,result,reason)
	local roam = s.pathRoam
	Path.cancel(s)
	if roam and result=="done" then s.hold=false end
	return result,reason
end

local function compute(s,p,target)
	release(p)
	local token,origin = {},s.pos
	p.token,p.started,p.destination,p.error = token,p.time,target,nil
	p.nextRoute,p.best = p.time+0.75,nil
	s.hold,s.pathGoal,s.pathHop = true,nil,nil
	task.spawn(function()
		local route
		local ok,points = pcall(function()
			route=game:GetService("PathfindingService"):CreatePath({
				AgentRadius=p.retries>0 and 3 or 2,AgentHeight=math.ceil(s.height or 7),
				AgentCanJump=true,AgentCanClimb=false,WaypointSpacing=4,
				Costs={Water=math.huge,CrackedLava=math.huge,Lava=math.huge,Danger=math.huge},
			})
			route:ComputeAsync(origin,target)
			if route.Status==Enum.PathStatus.Success then return route:GetWaypoints() end
		end)
		if s.path~=p or p.token~=token or not ok or not points or #points==0 then
			if route then route:Destroy() end
			if s.path==p and p.token==token then
				p.token,p.error = nil,ok and "no safe route" or "pathfinding unavailable"
			end
			return
		end
		p.token,p.route,p.points,p.index = nil,route,points,1
		p.conn=route.Blocked:Connect(function(index)
			if s.path==p and p.route==route and index>=p.index then p.blocked=true end
		end)
	end)
end

local function retry(s,p,reason)
	if p.retries>=1 then
		return finish(s,(p.error or p.token) and "failed" or "stuck",reason)
	end
	release(p)
	p.retries,p.error,p.still,p.nextRoute = p.retries+1,nil,0,p.time+0.3
	s.pathGoal,s.hold,s.pathHop = nil,true,nil
end

local function progress(s,p,distance)
	if not p.best or distance<p.best-0.35 then
		p.best,p.lastGain = distance,p.time
	end
	if p.time-p.lastGain>2 then
		if not p.hopped then
			p.hopped,p.lastGain,s.requestJump=true,p.time,true
		else
			return retry(s,p,"blocked after a jump and another route")
		end
	end
end

function Path.step(s,root,dt)
	local p=s.path
	if not p then return end
	if not root or (p.root and p.root~=root) or (s.ctx and s.ctx.HUB and not s.ctx.HUB.alive) then
		return finish(s,"failed","character unavailable")
	end
	p.root,p.time = root,p.time+dt
	if not s.pos then
		p.missing+=dt
		if p.missing>=5 then return finish(s,"failed","no safe ground loaded") end
		return
	end
	p.missing=0
	if s.pathRoam then
		if p.time>=p.duration and not s.jumpPhase then return finish(s,"done",s.pathRoam=="wander" and "finished strolling" or "finished exploring") end
		if not p.last or (p.last-s.pos).Magnitude>1 then
			p.last,p.still=s.pos,0
		else
			p.still+=dt
			if p.still>8 then return finish(s,"stuck","no safe direction to explore") end
		end
		return
	end
	local patrol,follow=p.action=="patrol",p.action=="follow"
	if not p.refresh or p.time>=p.refresh then
		local ok,target = pcall(p.goal.resolve,patrol and p.leg or nil)
		if not ok or typeof(target)~="Vector3" then return finish(s,"failed","target no longer available") end
		p.target,p.refresh=target,p.time+0.25
	end
	if s.jumpPhase then return end
	local target=p.target
	local distance=flat(target-s.pos).Magnitude
	local reach=follow and 5.5 or 2.5
	if distance<=reach and math.abs(target.Y-s.pos.Y)<=math.max(4,(s.height or 7)*0.6) then
		release(p)
		p.deadline,p.retries,p.hopped,p.error=nil,0,nil,nil
		s.pathGoal,s.hold=nil,true
		if distance>0.1 then s.face=flat(target-s.pos).Unit end
		if follow then return end
		if not patrol then return finish(s,"done","reached the destination") end
		p.leg,p.refresh,p.nextRoute=p.leg%p.goal.count+1,nil,p.time+0.7
		return
	end
	p.deadline=p.deadline or p.time+math.clamp(distance/3+10,15,120)
	if p.time>=p.deadline then return finish(s,"failed","travel timed out") end
	if p.token then
		if p.time-p.started>5 then return retry(s,p,"pathfinding timed out") end
		return
	end
	if p.error or p.blocked then return retry(s,p,p.error or "route blocked twice") end
	if p.time>=p.nextRoute and (not p.points or (target-p.destination).Magnitude>4) then
		if follow and p.points then p.deadline=nil end
		compute(s,p,target)
	end
	if not p.points then return end
	local points=p.points
	while p.index<=#points do
		local w=points[p.index]
		local delta=w.Position-s.pos
		if flat(delta).Magnitude>1.1 or math.abs(delta.Y)>3.5 then break end
		if w.Action==Enum.PathWaypointAction.Jump then s.pathHop=true end
		p.index+=1
		p.best=nil
	end
	if p.index>#points then
		if (target-p.destination).Magnitude>1 then
			release(p)
			s.pathGoal,s.hold=nil,true
			return
		end
		return retry(s,p,"route ended out of reach")
	end
	s.pathGoal,s.hold=points[p.index].Position,false
	if s.pathHop then s.requestJump=true end
	return progress(s,p,(s.pathGoal-s.pos).Magnitude)
end

return Path
