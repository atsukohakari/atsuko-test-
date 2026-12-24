local Sync = {}
local ctx, current
local motions = {idle=true, walk=true, run=true, jump=true}

function Sync.init(context)
	ctx = context
end

local function status(connected)
	ctx.Core.characterConnected = connected
	if ctx.Bus then ctx.Bus.fire("characterSync",connected) end
end

local function root(player)
	local c = player and player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function remove(s,id)
	local peer = s.peers[id]
	s.peers[id] = nil
	if peer and peer.rig then peer.rig.destroy() end
end

local function clear(s)
	for id in pairs(s.peers) do remove(s,id) end
end

function Sync.destroy()
	local s = current
	current = nil
	if not s then return end
	status(false)
	for _,conn in ipairs(s.connections) do conn:Disconnect() end
	if s.ws then pcall(function() s.ws:Close() end) end
	clear(s)
end

local function bounded(n,max)
	return type(n)=="number" and math.abs(n)<=max
end

local function receive(s,raw)
	if type(raw)~="string" or #raw>512 then return end
	local ok,p = pcall(ctx.jsonDecode,raw)
	if not ok or type(p)~="table" or type(p.u)~="number" then return end
	local player = s.players[p.u]
	if not player or player==ctx.LP then return end
	if p.k=="bye" or p.k=="hide" then remove(s,p.u) return end
	if p.k~="pose" or not s.raw[p.skin] then return end
	if not motions[p.m] and not (p.skin=="deepseek1" and (p.m=="wave" or p.m=="jacks" or p.m=="dance" or p.m=="sit")) then return end
	if not (bounded(p.x,4096) and bounded(p.y,4096) and bounded(p.z,4096)
		and bounded(p.fx,1) and bounded(p.fz,1)) then return end
	if p.h~=nil and (not bounded(p.h,24) or p.h<7.5) then return end
	if p.j~=nil and (not bounded(p.j,1) or p.j<0) then return end
	local offset = Vector3.new(p.x,p.y,p.z)
	local face = Vector3.new(p.fx,0,p.fz)
	local owner = root(player)
	if not owner or offset.Magnitude>4096 or face.Magnitude<0.5 then return end
	local peer = s.peers[p.u] or {elapsed=0}
	if peer.skin~=p.skin and peer.rig then peer.rig.destroy() peer.rig=nil end
	peer.skin=p.skin
	peer.pos,peer.face,peer.motion = owner.Position+offset,face.Unit,p.m
	peer.height,peer.jumpPhase = p.h or 7.5,p.j
	peer.last = s.time
	s.peers[p.u] = peer
end

local function offline(s,ws)
	if current~=s or s.ws~=ws then return end
	status(false)
	s.ws,s.sent,s.retry = nil,false,s.time+5
	clear(s)
	pcall(function() ws:Close() end)
end

local function connect(s)
	s.connecting = true
	task.spawn(function()
		local ok,ws = pcall(function()
			local relay = ctx.Core.Relay
			local base = relay.url() or relay.fetchShared()
			if base and current==s then
				return ctx.X.wsConnect(base.."/room/"..s.room.."?u="..string.format("%.0f",s.id))
			end
		end)
		s.connecting,s.retry = false,s.time+10
		if not ok or not ws then return end
		if current~=s then pcall(function() ws:Close() end) return end
		s.ws = ws
		local bound = pcall(function()
			ws.OnClose:Connect(function() offline(s,ws) end)
			ws.OnMessage:Connect(function(raw)
				if current==s and s.ws==ws then receive(s,raw) end
			end)
		end)
		if not bound then offline(s,ws) elseif s.ws==ws then status(true) end
	end)
end

local function tickSync(s,dt)
	s.time+=dt
	if not s.ws then
		if not s.connecting and s.time>=s.retry then connect(s) end
		return
	end
	local me = root(ctx.LP)
	if s.time>=s.nextSend then
		s.nextSend = s.time+0.1
		local actor = ctx.Core.Arona
		local packet = actor and actor.snapshot(me)
		if packet or s.sent then
			local ws = s.ws
			s.sent = packet~=nil
			if not pcall(function() ws:Send(ctx.jsonEncode(packet or {k="hide"})) end) then
				offline(s,ws)
				return
			end
		end
	end
	for id,peer in pairs(s.peers) do
		local owner = root(s.players[id])
		if not me or not owner or s.time-peer.last>3 or (owner.Position-peer.pos).Magnitude>4200 then
			remove(s,id)
		else
			local distance = (me.Position-peer.pos).Magnitude
			peer.elapsed+=dt
			if distance>180 then
				if peer.rig then peer.rig.destroy() peer.rig=nil end
			elseif peer.elapsed>=(distance<60 and 1/20 or 1/8) then
				local ok = pcall(function()
					if not peer.rig then
						s.data[peer.skin] = s.data[peer.skin] or ctx.jsonDecode(s.raw[peer.skin])
						peer.rig = s.renderer.replica(s.data[peer.skin],s.sample,peer.height)
					end
					peer.rig.move(peer.pos,peer.face,peer.motion,peer.elapsed,peer.jumpPhase,peer.height)
				end)
				peer.elapsed=0
				if not ok then remove(s,id) end
			end
		end
	end
end

function Sync.start(room,idFor,renderer,sample,raw)
	Sync.destroy()
	if not ctx.Core.canUse("ysm") then return false end
	local s = {room=room,id=idFor(ctx.LP),renderer=renderer,sample=sample,data={},raw=type(raw)=="table" and raw or {arona1=raw},
		players={},peers={},connections={},time=0,retry=0,nextSend=0}
	current=s
	local function add(player) s.players[idFor(player)]=player end
	for _,player in ipairs(ctx.Players:GetPlayers()) do add(player) end
	s.connections[1]=ctx.Players.PlayerAdded:Connect(add)
	s.connections[2]=ctx.Players.PlayerRemoving:Connect(function(player)
		local id=idFor(player)
		s.players[id]=nil
		remove(s,id)
	end)
	s.connections[3]=ctx.RunService.Heartbeat:Connect(function(dt) tickSync(s,dt) end)
	connect(s)
end

return Sync
