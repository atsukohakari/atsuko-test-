local Mod = {}

Mod.ROOM = "dm-"
Mod.ANNOUNCE = 2.5
Mod.POS_RATE = 0.05
Mod.HP = 100
Mod.RESPAWN = 2.4
Mod.DOWN = 1.1
Mod.REACH = 4.2
Mod.POCKET = 7
Mod.FOLLOW = 12
Mod.WALK = 12
Mod.TURN = 9
Mod.ACCEL = 9
Mod.PROBE = 3
Mod.DROP = 4
Mod.STEP = 2.2
Mod.FAN = { 0, 25, -25, 50, -50, 80, -80, 120, -120 }
Mod.PATH_EVERY = 1.2
Mod.AVOID_HOLD = 1.5
Mod.SPACE = 2.6
Mod.LOCO_FADE = 0.18
Mod.BUFFER = 0.1
Mod.HIP = 3
Mod.SIGN = "atsuko-dummy-v1"
Mod.FRESH = 600
Mod.GENERIC_SPEED = 22
Mod.GENERIC_COOLDOWN = 0.35
Mod.LEVELS = {
	easy = { think = 0.9, block = 0.3, parry = 0, aggro = 0.35, dmg = 0.6, react = 0.34, read = 0.35 },
	normal = { think = 0.55, block = 0.45, parry = 0.12, aggro = 0.6, dmg = 1, react = 0.2, read = 0.65 },
	hard = { think = 0.3, block = 0.55, parry = 0.3, aggro = 0.85, dmg = 1.3, react = 0.1, read = 0.9 },
}
Mod.LEVEL_ORDER = { "easy", "normal", "hard" }
Mod.STYLES = {
	white = { Head = { 242, 243, 243 }, Torso = { 242, 243, 243 }, Arms = { 242, 243, 243 }, Legs = { 242, 243, 243 } },
	black = { Head = { 27, 27, 30 }, Torso = { 27, 27, 30 }, Arms = { 27, 27, 30 }, Legs = { 27, 27, 30 } },
	noob = { Head = { 245, 205, 48 }, Torso = { 13, 105, 172 }, Arms = { 245, 205, 48 }, Legs = { 75, 151, 75 } },
	dummy = { Head = { 163, 162, 165 }, Torso = { 163, 162, 165 }, Arms = { 163, 162, 165 }, Legs = { 163, 162, 165 } },
}
Mod.SIZES = {
	HumanoidRootPart = { 2, 2, 1 },
	Torso = { 2, 2, 1 },
	Head = { 2, 1, 1 },
	["Right Arm"] = { 1, 2, 1 },
	["Left Arm"] = { 1, 2, 1 },
	["Right Leg"] = { 1, 2, 1 },
	["Left Leg"] = { 1, 2, 1 },
}
Mod.EXEC = {
	GKDash = "armcut",
	GKDash2 = "armcutL",
	GKStab = "stabbed",
	GKStabKick = "stagger",
	GKHit = "hurtFront",
	GKLightningHit = "shock",
	GKArmCut = "armcut",
	GKLeftArmCut = "armcutL",
	GKFinalHit = "launched",
	FinishDash = "stabbed",
	FinishPullOut = "shock",
	FinishExplosion = "launched",
}

local ctx
local Moves
local L = {
	alive = false,
	role = nil,
	ws = nil,
	gen = 0,
	status = "off",
	host = nil,
	alt = nil,
	bot = nil,
	binding = nil,
	fight = false,
	level = "normal",
	mirror = nil,
	conns = {},
	hidden = {},
	lastPos = {},
	cool = {},
}

local function now()
	return os.clock()
end

local function rng(a, b)
	return a + math.random() * (b - a)
end

local function rgb(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function lp()
	return ctx and ctx.LP or game:GetService("Players").LocalPlayer
end

local function playerOf(u)
	local ok, p = pcall(function()
		return game:GetService("Players"):GetPlayerByUserId(u)
	end)
	return ok and p or nil
end

local function encode(t)
	if ctx and ctx.jsonEncode then
		return ctx.jsonEncode(t)
	end
	return game:GetService("HttpService"):JSONEncode(t)
end

local function decode(s)
	if ctx and ctx.jsonDecode then
		return ctx.jsonDecode(s)
	end
	local ok, t = pcall(function()
		return game:GetService("HttpService"):JSONDecode(s)
	end)
	return ok and t or nil
end

local function cfOut(cf)
	local p = cf.Position
	local look = cf.LookVector
	return { math.floor(p.X * 100) / 100, math.floor(p.Y * 100) / 100, math.floor(p.Z * 100) / 100, math.floor(math.atan2(-look.X, -look.Z) * 1000) / 1000 }
end

local function cfIn(t)
	if type(t) ~= "table" then
		return nil
	end
	local x, y, z, r = tonumber(t[1]), tonumber(t[2]), tonumber(t[3]), tonumber(t[4])
	if not (x and y and z and r) then
		return nil
	end
	if math.abs(x) > 1e6 or math.abs(y) > 1e6 or math.abs(z) > 1e6 then
		return nil
	end
	return CFrame.new(x, y, z) * CFrame.Angles(0, r, 0)
end
Mod.cfOut, Mod.cfIn = cfOut, cfIn

function Mod.pairText(alt, host, ts)
	return table.concat({ Mod.SIGN, "pair", tostring(alt), tostring(host), string.format("%d", math.floor(tonumber(ts) or 0)) }, "\n")
end

function Mod.roomName()
	local id = ""
	pcall(function()
		id = tostring(game.JobId or "")
	end)
	if id == "" then
		pcall(function()
			id = "place" .. tostring(game.PlaceId)
		end)
	end
	id = string.gsub(id, "[^%w%-]", "")
	return Mod.ROOM .. string.sub(id, 1, 80)
end

function Mod.relayBase()
	local R = ctx and ctx.Core and ctx.Core.Relay
	if R and type(R.url) == "function" then
		local ok, u = pcall(R.url)
		if ok and type(u) == "string" and u ~= "" then
			return u
		end
	end
	if R and type(R.fetchShared) == "function" then
		local ok, u = pcall(R.fetchShared)
		if ok and type(u) == "string" and u ~= "" then
			return u
		end
	end
	return nil
end

Mod.RETRY = 5

function Mod.retry(gen)
	task.delay(Mod.RETRY, function()
		if L.alive and gen == L.gen and L.role and not L.ws and not L.connecting then
			Mod.connect()
		end
	end)
end

function Mod.send(t)
	local ws = L.ws
	if not ws then
		return false
	end
	t.k = "dm"
	local body = encode(t)
	if not body then
		return false
	end
	local ok = pcall(function()
		ws:Send(body)
	end)
	return ok
end

local onMessage

function Mod.connect()
	if L.ws or L.connecting then
		return true
	end
	local X = ctx and ctx.X
	if not (X and X.wsConnect) then
		L.status = "no websocket"
		return false
	end
	L.gen += 1
	local gen = L.gen
	L.connecting = true
	L.status = "connecting"
	task.spawn(function()
		local base = Mod.relayBase()
		if not L.alive or gen ~= L.gen then
			L.connecting = false
			return
		end
		if not base then
			L.connecting = false
			L.status = "no relay"
			Mod.retry(gen)
			return
		end
		local url = base .. "/room/" .. Mod.roomName() .. "?u=" .. tostring(lp().UserId)
		local ok, ws = pcall(X.wsConnect, url)
		L.connecting = false
		if not L.alive or gen ~= L.gen then
			return
		end
		if not ok or not ws then
			L.status = "offline"
			Mod.retry(gen)
			return
		end
		L.ws = ws
		L.status = "live"
		pcall(function()
			ws.OnMessage:Connect(function(raw)
				if L.alive and gen == L.gen then
					onMessage(raw)
				end
			end)
		end)
		pcall(function()
			ws.OnClose:Connect(function()
				if L.ws == ws then
					L.ws = nil
					L.status = "closed"
					task.delay(3, function()
						if L.alive and gen == L.gen and L.role then
							Mod.connect()
						end
					end)
				end
			end)
		end)
		if L.role == "dummy" then
			Mod.announce()
		end
	end)
	return true
end

function Mod.disconnect()
	L.gen += 1
	local ws = L.ws
	L.ws = nil
	L.status = "off"
	if ws then
		pcall(function()
			ws:Close()
		end)
	end
end

local Bot = {}
Bot.__index = Bot
Mod.Bot = Bot

local function hideModel(model, on)
	if not model then
		return
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			pcall(function()
				d.LocalTransparencyModifier = on and 1 or 0
			end)
		end
	end
end
Mod.hideModel = hideModel

local function limbStyle(style, name)
	local s = Mod.STYLES[style] or Mod.STYLES.dummy
	if name == "Head" then
		return s.Head
	elseif name == "Torso" then
		return s.Torso
	elseif name == "Right Arm" or name == "Left Arm" then
		return s.Arms
	end
	return s.Legs
end

local function cloneHats(look, char, parts, model)
	local list = {}
	if not (char and type(look.hats) == "table") then
		return list
	end
	for _, h in ipairs(look.hats) do
		if type(h) == "table" and type(h.a) == "string" and type(h.l) == "string" and parts[h.l] and type(h.o) == "table" and #h.o == 12 then
			local acc = char:FindFirstChild(h.a)
			local handle = acc and acc:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				local ok, copy = pcall(function()
					return handle:Clone()
				end)
				if ok and copy then
					for _, d in ipairs(copy:GetDescendants()) do
						if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("BaseScript") or d:IsA("BodyMover") or d:IsA("Attachment") then
							pcall(function()
								d:Destroy()
							end)
						end
					end
					copy.Name = "Hat_" .. h.l
					copy.Anchored = true
					copy.CanCollide = false
					copy.CanTouch = false
					copy.CanQuery = false
					pcall(function()
						copy.LocalTransparencyModifier = 0
					end)
					local nums = {}
					for i = 1, 12 do
						nums[i] = tonumber(h.o[i]) or 0
					end
					copy.Parent = model
					list[#list + 1] = { part = copy, limb = h.l, off = CFrame.new(table.unpack(nums)) }
				end
			end
		end
	end
	return list
end
Mod.cloneHats = cloneHats

function Mod.buildProxy(look, name, char)
	look = type(look) == "table" and look or {}
	local model = Instance.new("Model")
	model.Name = tostring(name or "Dummy")
	local parts = {}
	for pname, size in pairs(Mod.SIZES) do
		local p = Instance.new("Part")
		p.Name = pname
		p.Size = Vector3.new(size[1], size[2], size[3])
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = pname ~= "HumanoidRootPart"
		p.CastShadow = pname ~= "HumanoidRootPart"
		p.Material = Enum.Material.SmoothPlastic
		p.Color = rgb(limbStyle(look.style, pname))
		p.Transparency = pname == "HumanoidRootPart" and 1 or 0
		local m = type(look.parts) == "table" and look.parts[pname]
		if type(m) == "table" and type(m.mesh) == "string" and m.mesh ~= "" then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.FileMesh
			sm.MeshId = m.mesh
			sm.TextureId = type(m.tex) == "string" and m.tex or ""
			local sc = type(m.scale) == "table" and m.scale or { 1, 1, 1 }
			sm.Scale = Vector3.new(tonumber(sc[1]) or 1, tonumber(sc[2]) or 1, tonumber(sc[3]) or 1)
			sm.Parent = p
		elseif pname == "Head" then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Head
			sm.Scale = Vector3.new(1.25, 1.25, 1.25)
			sm.Parent = p
		end
		p.Parent = model
		parts[pname] = p
	end
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = parts.Head
	local hum = Instance.new("Humanoid")
	pcall(function()
		hum.RigType = Enum.HumanoidRigType.R6
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = false
		hum.EvaluateStateMachine = false
		hum.PlatformStand = true
	end)
	hum.Parent = model
	model.PrimaryPart = parts.HumanoidRootPart
	pcall(function()
		model:SetAttribute("AtsukoDummy", true)
	end)
	local bill = Instance.new("BillboardGui")
	bill.Name = "DummyHP"
	bill.Size = UDim2.fromOffset(110, 26)
	bill.StudsOffset = Vector3.new(0, 2.4, 0)
	bill.AlwaysOnTop = true
	bill.LightInfluence = 0
	bill.Adornee = parts.Head
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Size = UDim2.new(1, 0, 0, 8)
	back.Position = UDim2.new(0, 0, 1, -8)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	back.BorderSizePixel = 0
	back.Parent = bill
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(110, 230, 140)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local corner2 = Instance.new("UICorner")
	corner2.CornerRadius = UDim.new(1, 0)
	corner2.Parent = fill
	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 16)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.5
	label.Text = tostring(name or "Dummy")
	label.Parent = bill
	bill.Parent = parts.Head
	local hats = cloneHats(look, char, parts, model)
	if #hats > 0 then
		local covered = {}
		for _, h in ipairs(hats) do
			covered[h.limb] = true
		end
		for limb in pairs(covered) do
			parts[limb].Transparency = 1
			local face_ = parts[limb]:FindFirstChild("face")
			if face_ then
				face_.Transparency = 1
			end
		end
	end
	model.Parent = workspace
	return { model = model, parts = parts, fill = fill, hum = hum, look = look, hats = hats }
end

function Bot.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Bot)
	self.cf = opts.cf or CFrame.new(0, Mod.HIP, 0)
	self.name = opts.name or "Dummy"
	self.hp = Mod.HP
	self.state = "free"
	self.stateAt = now()
	self.player = Moves.player()
	self.player.name = "loco"
	self.acting = false
	self.send = opts.send
	self.proxy = Mod.buildProxy(opts.look, self.name, opts.char)
	self.combo = nil
	self.comboStep = 0
	self.hits = {}
	self.memory = {}
	self.nextThink = now() + 0.6
	self.lastSent = 0
	self.sentCF = nil
	self.alive = true
	self.vel = Vector3.zero
	self.yawVel = 0
	self.phase = 0
	self.idleT = 0
	self.lastPose = Moves.copy(Moves.POSE.stance)
	self.fadeFrom = nil
	self.fadeT = 0
	self.intent = { kind = "hold" }
	self.circleDir = math.random() < 0.5 and 1 or -1
	self.circleUntil = 0
	self.path = nil
	self.pathAt = 0
	self.stuck = 0
	self.fallVel = 0
	self:render(self.lastPose)
	return self
end

function Bot:play(name, opts)
	opts = opts or {}
	self.player.last = self.lastPose
	if not self.player.play(name, opts) then
		return false
	end
	self.acting = true
	if self.send then
		self.send({ t = "a", n = name, m = opts.mirror and 1 or 0, sp = opts.speed or 1, f = opts.fade, at = opts.at })
	end
	return true
end

function Bot:toLoco()
	if not self.acting then
		return
	end
	self.acting = false
	self.player.name = "loco"
	self.player.anim = nil
	self.fadeFrom = self.lastPose
	self.fadeT = 0
	if self.send then
		self.send({ t = "a", n = "loco" })
	end
end

function Bot:setState(state, until_)
	self.state = state
	self.stateAt = now()
	self.until_ = until_
end

function Bot:level()
	return Mod.LEVELS[L.level] or Mod.LEVELS.normal
end

function Bot:targetCF()
	local b = L.binding
	if b and type(b.target) == "function" then
		local ok, cf = pcall(b.target)
		if ok and typeof(cf) == "CFrame" then
			return cf
		end
	end
	local char = lp().Character
	local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("Head"))
	return root and root.CFrame or nil
end

function Bot:targetState()
	local b = L.binding
	if b and type(b.state) == "function" then
		local ok, s = pcall(b.state)
		if ok and type(s) == "table" then
			return s
		end
	end
	return {}
end

function Bot:relative(pos)
	local rel = self.cf:PointToObjectSpace(pos)
	local flat = Vector3.new(rel.X, 0, rel.Z)
	local ang = math.deg(math.atan2(rel.X, -rel.Z))
	return flat.Magnitude, ang, rel
end

function Bot:ignoreList()
	local ignore = { self.proxy.model }
	local char = lp().Character
	if char then
		ignore[#ignore + 1] = char
	end
	if L.alt then
		local p = playerOf(L.alt)
		if p and p.Character then
			ignore[#ignore + 1] = p.Character
		end
	end
	local b = L.binding
	if b and type(b.ignore) == "function" then
		local ok, extra = pcall(b.ignore)
		if ok and type(extra) == "table" then
			for _, inst in ipairs(extra) do
				ignore[#ignore + 1] = inst
			end
		end
	end
	return ignore
end

function Bot:ray(from, dir)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	pcall(function()
		params.FilterDescendantsInstances = self:ignoreList()
	end)
	local hit = nil
	pcall(function()
		hit = workspace:Raycast(from, dir, params)
	end)
	if hit and hit.Instance then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			return nil
		end
		local ok, collide = pcall(function()
			return hit.Instance.CanCollide
		end)
		if ok and collide == false then
			return nil
		end
	end
	return hit
end

function Bot:groundAt(pos)
	local hit = self:ray(pos + Vector3.new(0, 3, 0), Vector3.new(0, -60, 0))
	return hit and hit.Position.Y or nil
end

function Bot:ground(cf)
	local y = self:groundAt(cf.Position)
	if y then
		return CFrame.new(cf.Position.X, y + Mod.HIP, cf.Position.Z) * (cf - cf.Position)
	end
	return cf
end

function Bot:clear(dir, dist)
	local pos = self.cf.Position
	for _, h in ipairs({ -1.2, 0.4 }) do
		if self:ray(pos + Vector3.new(0, h, 0), dir * dist) then
			return false
		end
	end
	if not self:groundAt(pos) then
		return true
	end
	local feetY = pos.Y - Mod.HIP
	local ahead = pos + dir * math.min(dist, 2.5)
	local y = self:groundAt(ahead)
	if not y or y < feetY - Mod.DROP or y > feetY + Mod.STEP then
		return false
	end
	return true
end

function Bot:steer(dir, dist)
	if dir.Magnitude < 1e-3 then
		return Vector3.zero, true
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local t = now()
	local side = (self.avoidUntil and t < self.avoidUntil) and self.avoidSide or nil
	local fan = Mod.FAN
	if side then
		fan = { 0 }
		for _, base in ipairs(Mod.FAN) do
			if base > 0 then
				fan[#fan + 1] = base * side
			end
		end
		fan[#fan + 1] = 150 * side
		for _, base in ipairs(Mod.FAN) do
			if base > 0 then
				fan[#fan + 1] = -base * side
			end
		end
	end
	for _, a in ipairs(fan) do
		local r = math.rad(a)
		local cs, sn = math.cos(r), math.sin(r)
		local d = Vector3.new(dir.X * cs - dir.Z * sn, 0, dir.X * sn + dir.Z * cs)
		if self:clear(d, dist or Mod.PROBE) then
			if a ~= 0 then
				self.avoidSide = a > 0 and 1 or -1
				self.avoidUntil = t + Mod.AVOID_HOLD
			end
			return d, a == 0
		end
	end
	return Vector3.zero, false
end

function Bot:sees(pos)
	local from = self.cf.Position + Vector3.new(0, 1.2, 0)
	local d = pos + Vector3.new(0, 1.2, 0) - from
	if d.Magnitude < 0.5 then
		return true
	end
	return self:ray(from, d) == nil
end

function Bot:planPath(goal)
	if L.noPaths or now() - self.pathAt < Mod.PATH_EVERY or self.pathBusy then
		return
	end
	self.pathAt = now()
	self.pathBusy = true
	local from = self.cf.Position
	task.spawn(function()
		local ok, points = pcall(function()
			local PS = game:GetService("PathfindingService")
			local path = PS:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 3 })
			path:ComputeAsync(from - Vector3.new(0, Mod.HIP - 0.5, 0), goal)
			if path.Status ~= Enum.PathStatus.Success then
				return nil
			end
			local list = {}
			for _, w in ipairs(path:GetWaypoints()) do
				list[#list + 1] = { pos = w.Position, jump = w.Action == Enum.PathWaypointAction.Jump }
			end
			return list
		end)
		self.pathBusy = false
		if not self.alive then
			return
		end
		if ok and type(points) == "table" and #points > 1 then
			self.path = { points = points, i = 2, at = now() }
		else
			self.path = nil
		end
	end)
end

function Bot:followPath()
	local P = self.path
	if not P then
		return nil
	end
	local wp = P.points[P.i]
	if not wp or now() - P.at > 8 then
		self.path = nil
		return nil
	end
	local here = self.cf.Position
	local flat = Vector3.new(wp.pos.X - here.X, 0, wp.pos.Z - here.Z)
	if flat.Magnitude < 1.6 then
		P.i += 1
		if wp.jump and self.state == "free" then
			self:play("hop", { fade = 0.06 })
			self:setState("act")
		end
		return self:followPath()
	end
	return flat.Unit
end

function Bot:face(pos, dt, rate)
	local here = self.cf.Position
	local flat = Vector3.new(pos.X - here.X, 0, pos.Z - here.Z)
	if flat.Magnitude < 0.05 then
		return
	end
	local want = math.atan2(-flat.X, -flat.Z)
	local look = self.cf.LookVector
	local have = math.atan2(-look.X, -look.Z)
	local diff = (want - have + math.pi) % (2 * math.pi) - math.pi
	local k = rate or Mod.TURN
	local accel = diff * k * k - 2 * k * self.yawVel
	self.yawVel += accel * dt
	local step = self.yawVel * dt
	if math.abs(step) > math.abs(diff) and (step > 0) == (diff > 0) then
		step = diff
		self.yawVel = 0
	end
	self.cf = CFrame.new(here) * CFrame.Angles(0, have + step, 0)
end

function Bot:render(pose)
	local P = self.proxy
	if not P or not P.model.Parent then
		return
	end
	local world = Moves.solve(self.cf, pose)
	local list, cfs = {}, {}
	for name, cf in pairs(world) do
		local part = P.parts[name]
		if part then
			list[#list + 1] = part
			cfs[#cfs + 1] = cf
		end
	end
	for _, h in ipairs(P.hats or {}) do
		local base = world[h.limb]
		if base and h.part.Parent then
			list[#list + 1] = h.part
			cfs[#cfs + 1] = base * h.off
		end
	end
	local ok = pcall(function()
		workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	if not ok then
		for i, part in ipairs(list) do
			part.CFrame = cfs[i]
		end
	end
	self.world = world
end

function Bot:healthBar()
	local fill = self.proxy and self.proxy.fill
	if not fill then
		return
	end
	local k = math.clamp(self.hp / Mod.HP, 0, 1)
	fill.Size = UDim2.fromScale(k, 1)
	fill.BackgroundColor3 = k > 0.5 and Color3.fromRGB(110, 230, 140) or (k > 0.25 and Color3.fromRGB(255, 200, 80) or Color3.fromRGB(255, 90, 90))
end

function Bot:remember(action)
	table.insert(self.memory, 1, action)
	if #self.memory > 6 then
		table.remove(self.memory)
	end
end

function Bot:repeats(action)
	local n = 0
	for _, a in ipairs(self.memory) do
		if a == action then
			n += 1
		end
	end
	return n
end

function Bot:resolve(ev)
	local tcf = self:targetCF()
	if not tcf then
		return "miss"
	end
	local dist, ang = self:relative(tcf.Position)
	local arc = ev.arc or 90
	if dist > (ev.range or 4) or (arc < 360 and math.abs(ang) > arc / 2) then
		self.whiffs = (self.whiffs or 0) + 1
		return "miss"
	end
	local b = L.binding
	if not (b and type(b.onPlayerHit) == "function") then
		return "miss"
	end
	local lvl = self:level()
	local ok, res = pcall(b.onPlayerHit, {
		dmg = math.floor((ev.dmg or 8) * lvl.dmg + 0.5),
		kind = ev.kind,
		heavy = ev.heavy == true,
		launch = ev.launch == true,
		push = ev.push == true,
		from = self.cf,
	})
	res = ok and res or "hit"
	if res == "parried" then
		self.combo = nil
		self:play("parried", { fade = 0.04 })
		self:setState("stun", now() + 0.85)
	elseif res == "hit" then
		self.landed = (self.landed or 0) + 1
	end
	return res
end

function Bot:startCombo(list, label)
	self.combo = list
	self.comboStep = 0
	self:remember(label or list[1])
	self:nextInCombo()
end

function Bot:nextInCombo()
	if not self.combo then
		return false
	end
	self.comboStep += 1
	local name = self.combo[self.comboStep]
	if not name then
		self.combo = nil
		return false
	end
	if self.comboStep > 1 then
		local tcf = self:targetCF()
		if not tcf then
			self.combo = nil
			return false
		end
		local dist = self:relative(tcf.Position)
		local ts = self:targetState()
		if dist > Mod.REACH + 1.2 or ts.parrying then
			self.combo = nil
			return false
		end
	end
	self:play(name, { fade = 0.05 })
	self:setState("attack")
	return true
end

function Bot:defend(dist, ang, lvl)
	local options = {}
	local hpk = self.hp / Mod.HP
	options[#options + 1] = { "block", lvl.block * (dist < 7 and 1.2 or 0.6) }
	options[#options + 1] = { "dodge", 0.25 + (1 - hpk) * 0.3 }
	options[#options + 1] = { "stepL", 0.18 }
	options[#options + 1] = { "stepR", 0.18 }
	options[#options + 1] = { "duck", 0.14 }
	if lvl.parry > 0 and dist < 6 then
		options[#options + 1] = { "parry", lvl.parry }
	end
	local total = 0
	for _, o in ipairs(options) do
		o[2] = o[2] / (1 + self:repeats(o[1]) * 0.8)
		total += o[2]
	end
	local r = math.random() * total
	for _, o in ipairs(options) do
		r -= o[2]
		if r <= 0 then
			return o[1]
		end
	end
	return "block"
end

function Bot:incoming(kind)
	if not L.fight or self.state ~= "free" then
		return
	end
	local tcf = self:targetCF()
	if not tcf then
		return
	end
	local dist, ang = self:relative(tcf.Position)
	if dist > 9 or math.abs(ang) > 80 then
		return
	end
	local lvl = self:level()
	if math.random() > lvl.read then
		return
	end
	task.delay(lvl.react * rng(0.6, 1.1), function()
		if not self.alive or self.state ~= "free" then
			return
		end
		local pick = self:defend(dist, ang, lvl)
		self:remember(pick)
		if pick == "block" then
			self:play("block", { fade = 0.06 })
			self:setState("block", now() + rng(0.45, 0.9))
		else
			self:play(pick, { fade = 0.04 })
			self:setState(pick == "parry" and "act" or "evade")
			if pick == "parry" then
				self.parryUntil = now() + 0.22
			end
		end
	end)
end

function Bot:think(dist, ang, tcf)
	local lvl = self:level()
	local ts = self:targetState()
	local hpk = self.hp / Mod.HP
	if not L.fight then
		return
	end
	if math.abs(ang) > 40 then
		return
	end
	if ts.parrying then
		self.intent = { kind = "retreat", untilT = now() + 0.5 }
		return
	end
	local punish = ts.recovering or ts.frozen
	if punish and dist <= Mod.REACH + 0.5 then
		self:startCombo(self:repeats("power") > 1 and { "jab", "cross", "hook" } or { "cross", "hook", "uppercut" }, "power")
		return
	end
	if punish and dist <= 9 then
		self:startCombo({ "dashPunch", "cross" }, "dash")
		return
	end
	local aggro = lvl.aggro * (0.55 + hpk * 0.6)
	if dist <= Mod.REACH + 0.4 then
		if math.random() < aggro then
			local pool = {
				{ { "jab", "cross" }, "jc" },
				{ { "jab", "jab", "cross" }, "jjc" },
				{ { "jab", "cross", "hook" }, "jch" },
				{ { "cross", "hook", "uppercut" }, "chu" },
				{ { "jab", "frontKick" }, "jk" },
				{ { "roundhouse" }, "rh" },
			}
			table.sort(pool, function(a, b)
				return self:repeats(a[2]) < self:repeats(b[2])
			end)
			local pick = pool[math.random(1, math.min(3, #pool))]
			self:startCombo(pick[1], pick[2])
		elseif math.random() < 0.35 then
			self:play(math.random() < 0.5 and "stepL" or "stepR", { fade = 0.05 })
			self:setState("evade")
		end
	elseif dist <= 9 and math.random() < aggro * 0.35 and self:repeats("dash") < 2 then
		self:startCombo({ "dashPunch" }, "dash")
	elseif dist <= 10 and math.random() < 0.04 and hpk > 0.5 then
		self:play("taunt")
		self:setState("act")
		self:remember("taunt")
	end
end

function Bot:plan(dist, tcf)
	local t = now()
	local hpk = self.hp / Mod.HP
	local lvl = self:level()
	if self.intent.untilT and t < self.intent.untilT then
		return self.intent
	end
	if not L.fight then
		if dist > Mod.FOLLOW then
			return { kind = "approach", speed = Mod.WALK * 0.7 }
		end
		return { kind = "hold" }
	end
	local pocket = hpk < 0.35 and Mod.POCKET + 2 or Mod.POCKET
	if dist > pocket + 2.5 then
		return { kind = "approach", speed = Mod.WALK }
	end
	if dist < Mod.REACH - 1.2 then
		return { kind = "retreat", speed = Mod.WALK * 0.8, untilT = t + 0.25 }
	end
	if math.random() < 0.45 then
		self.circleDir = -self.circleDir
	end
	if dist > Mod.REACH + 0.6 and math.random() < lvl.aggro * 0.6 then
		return { kind = "approach", speed = Mod.WALK * 0.85, untilT = t + rng(0.5, 1.1) }
	end
	return { kind = "circle", speed = Mod.WALK * 0.55, untilT = t + rng(0.7, 1.6) }
end

function Bot:hit(info)
	if not self.alive then
		return "ignored"
	end
	info = info or {}
	if self.state == "dead" or self.state == "victim" or self.state == "spawn" then
		return "ignored"
	end
	if self.state == "dragged" or self.state == "flying" then
		self.hp -= math.max(1, math.floor(info.dmg or 8))
		self:healthBar()
		if self.hp <= 0 then
			self.drag = nil
			self.flight = nil
			self:die(info)
			return "dead"
		end
		return "hurt"
	end
	local from = info.from
	local fromPos = typeof(from) == "CFrame" and from.Position or (typeof(from) == "Vector3" and from or nil)
	local ang = 0
	if fromPos then
		ang = select(2, self:relative(fromPos))
	end
	local facing = math.abs(ang) < 75
	if self.state == "evade" and self.player.t < 0.3 and info.kind ~= "generic" then
		return "missed"
	end
	if self.parryUntil and now() < self.parryUntil and facing and not info.heavy then
		self.parryUntil = nil
		return "parried"
	end
	if self.state == "block" and facing then
		if info.heavy then
			self.hp -= math.floor((info.dmg or 10) * 0.4)
			self:healthBar()
			self:play("guardbreak", { fade = 0.03 })
			self:setState("hurt")
			return "guardbreak"
		end
		self:play("blockhit", { fade = 0.02 })
		self:setState("block", now() + rng(0.25, 0.5))
		return "blocked"
	end
	self.combo = nil
	self.hp -= math.max(1, math.floor(info.dmg or 8))
	self:healthBar()
	local t = now()
	for i = #self.hits, 1, -1 do
		if t - self.hits[i] > 1.6 then
			table.remove(self.hits, i)
		end
	end
	self.hits[#self.hits + 1] = t
	local recent = #self.hits
	if self.hp <= 0 then
		self:die(info)
		return "dead"
	end
	if self.state == "down" then
		self:play("down", { fade = 0.02 })
		return "hurt"
	end
	if info.launch then
		self:play("launched", { fade = 0.02 })
		self:setState("falling")
		return "hurt"
	end
	if info.heavy or recent >= 5 then
		self.hits = {}
		if info.heavy and math.random() < 0.6 then
			self:play("knockdown", { fade = 0.02 })
			self:setState("falling")
		else
			self:play("stagger", { fade = 0.02 })
			self:setState("hurt")
		end
		return "hurt"
	end
	local side = info.side
	if not side then
		local dir = info.dir
		if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
			local loc = self.cf:VectorToObjectSpace(dir)
			side = loc.X > 0.35 and "left" or (loc.X < -0.35 and "right" or "front")
		elseif ang > 35 then
			side = "right"
		elseif ang < -35 then
			side = "left"
		else
			side = "front"
		end
	end
	self:play(Moves.HURTS[side] or "hurtFront", { fade = 0.02 })
	self:setState("hurt")
	return "hurt"
end

function Bot:die()
	self.combo = nil
	self.hp = 0
	self:healthBar()
	self:play("death", { fade = 0.03 })
	self:setState("dead", now() + Moves.length(Moves.get("death")) + Mod.RESPAWN)
end

function Bot:respawn()
	self.hp = Mod.HP
	self:healthBar()
	self:play("respawn", { fade = 0.2 })
	self:setState("spawn")
end

function Bot:canGrab()
	local st = self.state
	return self.alive and st ~= "dead" and st ~= "victim" and st ~= "spawn" and st ~= "dragged" and st ~= "flying" and st ~= "falling"
end

function Bot:grab(anchor)
	if type(anchor) ~= "function" or not self:canGrab() then
		return false
	end
	local D = Moves.DRAG
	local lying = self.state == "down"
	self.combo = nil
	self.flight = nil
	self.drag = { anchor = anchor, at = now(), len0 = nil, nextStruggle = now() + D.struggleEvery * rng(0.8, 1.2), breakAt = now() + D.breakAfter * rng(0.85, 1.15) }
	self:play("grabbed", { fade = lying and 0.2 or 0.03, at = lying and 0.3 or nil })
	self:setState("dragged")
	return true
end

function Bot:release(kind, fromCF)
	if self.state ~= "dragged" then
		return false
	end
	self.drag = nil
	if kind == "throw" then
		local D = Moves.DRAG
		local here = self.cf.Position
		local origin = typeof(fromCF) == "CFrame" and fromCF.Position or here
		local dir = Vector3.new(here.X - origin.X, 0, here.Z - origin.Z)
		if dir.Magnitude < 0.1 then
			dir = typeof(fromCF) == "CFrame" and fromCF.LookVector or self.cf.LookVector
			dir = Vector3.new(dir.X, 0, dir.Z)
		end
		dir = dir.Magnitude > 1e-3 and dir.Unit or Vector3.new(0, 0, -1)
		local land = origin + dir * D.throw
		local gy = self:groundAt(land)
		local look = self.cf.LookVector
		self.flight = {
			from = here,
			to = Vector3.new(land.X, gy and (gy + Mod.HIP) or here.Y, land.Z),
			t = 0,
			dur = D.flight,
			h = D.arc,
			yaw0 = math.atan2(-look.X, -look.Z),
		}
		self:play("thrown", { fade = 0.03 })
		self:setState("flying")
	else
		self:play("dropped", { fade = 0.04 })
		self:setState("falling")
	end
	return true
end

function Bot:breakFree()
	self.drag = nil
	self:play("breakFree", { fade = 0.04 })
	self:setState("escape")
	local b = L.binding
	if b and type(b.onDragBreak) == "function" then
		pcall(b.onDragBreak)
	end
end

function Bot:dragStep(dt, t)
	local d = self.drag
	local D = Moves.DRAG
	local ok, a = pcall(d.anchor)
	if not ok or typeof(a) ~= "Vector3" then
		self:release("drop")
		return
	end
	local name = self.player.name
	local grabbing = name == "grabbed"
	local here = self.cf.Position
	if not d.len0 then
		d.len0 = Vector3.new(here.X - a.X, 0, here.Z - a.Z).Magnitude
	end
	local len = D.length
	local rate = D.turn
	if grabbing then
		local k = math.min(1, (t - d.at) / D.yank)
		k = k * k * (3 - 2 * k)
		len = d.len0 + (D.length - d.len0) * k
		rate = self.player.t < D.flip and 0 or D.grabTurn
	end
	self.cf = Moves.dragPlace(self.cf, a, dt, rate, len)
	if self.player.done and (grabbing or name == "dragStruggle") then
		self:play("dragged", { fade = 0.12 })
		return
	end
	if L.fight and name == "dragged" then
		if t >= d.breakAt then
			self:breakFree()
		elseif t >= d.nextStruggle then
			d.nextStruggle = t + D.struggleEvery * rng(0.8, 1.3)
			self:play("dragStruggle", { fade = 0.06 })
		end
	end
end

function Bot:flightStep(dt)
	local f = self.flight
	f.t = math.min(f.dur, f.t + dt)
	local k = f.t / f.dur
	local p = f.from:Lerp(f.to, k) + Vector3.new(0, 4 * f.h * k * (1 - k), 0)
	self.cf = CFrame.new(p) * CFrame.Angles(0, f.yaw0 + k * math.pi * 2, 0)
	if f.t >= f.dur then
		self.flight = nil
	end
end

function Bot:victim(kind, attackerCF, offset)
	if not self.alive or self.state == "dead" then
		return false
	end
	self.drag = nil
	self.flight = nil
	self.combo = nil
	self.victimOf = { kind = kind, offset = offset or 6 }
	if typeof(attackerCF) == "CFrame" then
		self.cf = self:ground(attackerCF * CFrame.new(0, 0, -(offset or 6)) * CFrame.Angles(0, math.pi, 0))
	end
	self:play("kneel", { fade = 0.08 })
	self:setState("victim")
	return true
end

function Bot:react(name)
	if self.state ~= "victim" then
		return false
	end
	local anim = Mod.EXEC[name]
	if not anim then
		return false
	end
	self.hp = math.max(1, self.hp - 12)
	self:healthBar()
	self:play(anim, { fade = 0.02 })
	return true
end

function Bot:victimEnd()
	if self.state ~= "victim" then
		return false
	end
	self.victimOf = nil
	self.combo = nil
	local name = self.player.name
	if name == "down" or name == "launched" then
		self.hp = 0
		self:healthBar()
		if name ~= "down" then
			self:play("down", { fade = 0.05 })
		end
		self:setState("dead", now() + Mod.RESPAWN)
	else
		self:setState("free")
		self:die()
	end
	return true
end

function Bot:move(dt, tcf, dist)
	local intent = self:plan(dist, tcf)
	self.intent = intent
	local here = self.cf.Position
	local want = Vector3.zero
	local speed = intent.speed or Mod.WALK
	local toT = tcf and Vector3.new(tcf.Position.X - here.X, 0, tcf.Position.Z - here.Z) or Vector3.zero
	local unit = toT.Magnitude > 1e-3 and toT.Unit or Vector3.zero
	local seen = tcf and self:sees(tcf.Position)
	if intent.kind == "approach" then
		local pathDir = (not seen) and self:followPath() or nil
		if not seen and not pathDir and tcf then
			self:planPath(tcf.Position)
		end
		want = pathDir or unit
		if seen and L.fight and dist <= Mod.REACH - 0.3 then
			want = Vector3.zero
		elseif seen and not L.fight and dist <= Mod.FOLLOW * 0.6 then
			want = Vector3.zero
		end
	elseif intent.kind == "retreat" then
		want = -unit
	elseif intent.kind == "circle" then
		local sideDir = Vector3.new(-unit.Z, 0, unit.X) * self.circleDir
		local pocket = (self.hp / Mod.HP < 0.35) and Mod.POCKET + 2 or Mod.POCKET
		local radial = math.clamp((dist - pocket) * 0.5, -1, 1)
		want = sideDir + unit * radial
	end
	local moveDir = Vector3.zero
	if want.Magnitude > 1e-3 then
		local d, straight = self:steer(want, Mod.PROBE)
		moveDir = d
		if d.Magnitude < 1e-3 then
			self.stuck += dt
			if intent.kind == "circle" then
				self.circleDir = -self.circleDir
			end
			if self.stuck > 0.5 and tcf then
				self:planPath(tcf.Position)
			end
		else
			self.stuck = 0
			if not straight and intent.kind == "approach" and tcf then
				self:planPath(tcf.Position)
			end
		end
	end
	local goalVel = moveDir * speed
	local k = 1 - math.exp(-Mod.ACCEL * dt)
	self.vel = self.vel:Lerp(goalVel, k)
	if self.vel.Magnitude < 0.05 and goalVel.Magnitude < 0.05 then
		self.vel = Vector3.zero
	end
	self.cf = self.cf + self.vel * dt
end

function Bot:locoPose(dt)
	local loc = self.cf:VectorToObjectSpace(self.vel)
	local speed = self.vel.Magnitude
	self.phase += speed * dt / Moves.STRIDE
	self.idleT += dt
	return Moves.locomotion(self.phase, -loc.Z, loc.X, self.idleT)
end

function Bot:settle(dt, up)
	local pos = self.cf.Position
	local gy = self:groundAt(pos)
	local rest = gy and (gy + Mod.HIP) or pos.Y
	if math.abs(up) > 1e-4 then
		self.cf = self.cf + Vector3.new(0, up, 0)
		self.fallVel = 0
		return
	end
	if pos.Y > rest + 0.05 then
		self.fallVel = math.min(self.fallVel + 80 * dt, 90)
		local ny = math.max(rest, pos.Y - self.fallVel * dt)
		self.cf = self.cf + Vector3.new(0, ny - pos.Y, 0)
	else
		self.fallVel = 0
		local ny = pos.Y + (rest - pos.Y) * (1 - math.exp(-18 * dt))
		self.cf = self.cf + Vector3.new(0, ny - pos.Y, 0)
	end
end

function Bot:update(dt)
	if not self.alive then
		return
	end
	local t = now()
	local tcf = self:targetCF()
	local dist, ang = math.huge, 0
	if tcf then
		dist, ang = self:relative(tcf.Position)
	end
	local st = self.state
	if st == "free" then
		if self.acting then
			self:toLoco()
		end
		self:move(dt, tcf, dist)
		if tcf and dist < 40 then
			self:face(tcf.Position, dt)
		elseif self.vel.Magnitude > 0.5 then
			self:face(self.cf.Position + self.vel, dt)
		end
		if t >= self.nextThink then
			self.nextThink = t + self:level().think * rng(0.7, 1.3)
			if tcf then
				self:think(dist, ang, tcf)
			end
		end
	else
		self.vel = self.vel * math.exp(-10 * dt)
		if st == "block" then
			if tcf then
				self:face(tcf.Position, dt, Mod.TURN * 0.7)
			end
			if self.player.name == "blockhit" and self.player.done then
				self:play("block", { fade = 0.06 })
			end
			if self.until_ and t >= self.until_ then
				self:setState("free")
			end
		elseif st == "stun" then
			if self.until_ and t >= self.until_ then
				self:setState("free")
			end
		elseif st == "attack" then
			if tcf and self.player.t < 0.14 then
				self:face(tcf.Position, dt, Mod.TURN * 1.3)
			end
		elseif st == "evade" or st == "act" then
			if tcf then
				self:face(tcf.Position, dt, Mod.TURN * 0.8)
			end
		elseif st == "down" then
			if self.until_ and t >= self.until_ then
				self:play("getup", { fade = 0.1 })
				self:setState("spawn")
			end
		elseif st == "dead" then
			if self.until_ and t >= self.until_ then
				self:respawn()
			end
		elseif st == "dragged" then
			if self.drag then
				self:dragStep(dt, t)
			else
				self:setState("free")
			end
		elseif st == "flying" then
			if self.flight then
				self:flightStep(dt)
			end
		elseif st == "victim" then
			local b = L.binding
			if b and type(b.target) == "function" and self.victimOf then
				local ok, acf = pcall(b.target)
				if ok and typeof(acf) == "CFrame" then
					local goal = acf * CFrame.new(0, 0, -self.victimOf.offset) * CFrame.Angles(0, math.pi, 0)
					self.cf = self.cf:Lerp(goal, math.clamp(dt * 16, 0, 1))
				end
			end
			if self.player.done and self.player.name ~= "kneel" and self.player.name ~= "down" then
				if self.player.name == "launched" then
					self:play("down", { fade = 0.08 })
				else
					self:play("kneel", { fade = 0.12 })
				end
			end
		end
	end
	local pose, events, moved
	if self.acting then
		pose, events, moved = self.player.step(dt)
	else
		pose, events, moved = self:locoPose(dt), {}, { 0, 0, 0, 0 }
	end
	if not self.acting and self.fadeFrom and self.fadeT < Mod.LOCO_FADE then
		self.fadeT += dt
		pose = Moves.lerp(self.fadeFrom, pose, Moves.ease("inout", self.fadeT / Mod.LOCO_FADE))
	end
	local held = self.state == "dragged" or self.state == "flying"
	if st ~= "victim" and not held and (moved[1] ~= 0 or moved[3] ~= 0 or moved[4] ~= 0) then
		self.cf = self.cf * CFrame.new(moved[3], 0, -moved[1]) * CFrame.Angles(0, math.rad(moved[4]), 0)
	end
	if st ~= "victim" and not held and tcf then
		local here = self.cf.Position
		local away = Vector3.new(here.X - tcf.Position.X, 0, here.Z - tcf.Position.Z)
		local gap = away.Magnitude
		if gap < Mod.SPACE then
			local push = gap > 1e-3 and away.Unit or -self.cf.LookVector
			self.cf = self.cf + push * (Mod.SPACE - gap)
		end
	end
	for _, ev in ipairs(events) do
		if ev.e == "hit" and self.state == "attack" then
			self:resolve(ev)
		end
	end
	if self.acting and self.player.done then
		local name = self.player.name
		if self.state == "attack" then
			if not self:nextInCombo() then
				self:setState("free")
				self.nextThink = t + self:level().think * rng(0.4, 0.9)
			end
		elseif self.state == "hurt" or self.state == "act" or self.state == "spawn" or self.state == "evade" or self.state == "escape" then
			self:setState("free")
		elseif self.state == "falling" or (self.state == "flying" and not self.flight) then
			self:play("down", { fade = 0.06 })
			self:setState("down", t + Mod.DOWN)
		end
		if name == "knockdown" or name == "launched" then
			if self.state ~= "victim" and self.state ~= "dead" and self.state ~= "down" then
				self:play("down", { fade = 0.06 })
				self:setState("down", t + Mod.DOWN)
			end
		end
	end
	if self.state ~= "victim" and self.state ~= "flying" then
		self:settle(dt, moved[2] or 0)
	end
	local lookable = self.state ~= "down" and self.state ~= "dead" and self.state ~= "victim" and self.state ~= "falling" and not held
	if lookable and tcf then
		local rel = self.cf:PointToObjectSpace(tcf.Position + Vector3.new(0, 1.5, 0))
		local yaw = math.deg(math.atan2(rel.X, -rel.Z))
		local pitch = math.deg(math.atan2(rel.Y - 1.5, math.max(0.5, math.sqrt(rel.X * rel.X + rel.Z * rel.Z))))
		self.lookYaw = (self.lookYaw or 0) + (yaw - (self.lookYaw or 0)) * (1 - math.exp(-8 * dt))
		self.lookPitch = (self.lookPitch or 0) + (pitch - (self.lookPitch or 0)) * (1 - math.exp(-8 * dt))
		pose = Moves.look(pose, self.lookYaw, self.lookPitch, 0.8)
	end
	self.lastPose = pose
	self:render(pose)
	if self.send and (t - self.lastSent >= Mod.POS_RATE) then
		local changed = not self.sentCF or (self.sentCF.Position - self.cf.Position).Magnitude > 0.02 or self.sentCF.LookVector:Dot(self.cf.LookVector) < 0.9999
		if changed or t - self.lastSent > 1 then
			self.lastSent = t
			self.sentCF = self.cf
			self.send({ t = "p", c = cfOut(self.cf) })
		end
	end
end

function Bot:destroy()
	self.alive = false
	if self.proxy and self.proxy.model then
		pcall(function()
			self.proxy.model:Destroy()
		end)
	end
	self.proxy = nil
end

local function altCharacter()
	local p = L.alt and playerOf(L.alt)
	return p and p.Character or nil
end

local function hideAlt(on)
	local char = altCharacter()
	if char then
		hideModel(char, on)
	end
end

function Mod.spawn(opts)
	opts = opts or {}
	if L.bot then
		L.bot:destroy()
		L.bot = nil
	end
	local cf = opts.cf
	if not cf then
		local char = lp().Character
		local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
		local base = (L.binding and type(L.binding.target) == "function" and select(2, pcall(L.binding.target))) or (root and root.CFrame) or CFrame.new(0, Mod.HIP, 0)
		if typeof(base) ~= "CFrame" then
			base = CFrame.new(0, Mod.HIP, 0)
		end
		cf = base * CFrame.new(0, 0, -10) * CFrame.Angles(0, math.pi, 0)
	end
	L.bot = Bot.new({ cf = cf, look = opts.look, name = opts.name or "Dummy", send = opts.send, isLocal = opts.isLocal, char = opts.char })
	L.bot.cf = L.bot:ground(L.bot.cf)
	Mod.startLoop()
	return L.bot
end

function Mod.remove()
	if L.bot then
		L.bot:destroy()
		L.bot = nil
	end
	if L.alt then
		hideAlt(false)
		Mod.send({ t = "bye", to = L.alt })
		L.alt = nil
	end
end

local function partsOf(model)
	local list = {}
	if model then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				list[#list + 1] = d
			end
		end
	end
	return list
end

function Mod.genericHits(dt)
	local bot = L.bot
	if not bot or (L.binding and L.binding.handlesHits) or dt <= 0 then
		return
	end
	local char = lp().Character
	if not char then
		return
	end
	local t = now()
	if not L.partList or t - (L.partAt or 0) > 1 then
		L.partList = partsOf(char)
		L.partAt = t
	end
	local center = bot.cf.Position
	for _, p in ipairs(L.partList) do
		if p.Parent then
			local pos = p.Position
			local last = L.lastPos[p]
			L.lastPos[p] = pos
			if last then
				local vel = (pos - last) / dt
				if vel.Magnitude >= Mod.GENERIC_SPEED and (L.cool[p] or 0) <= t then
					local rel = bot.cf:PointToObjectSpace(pos)
					if math.abs(rel.X) < 1.8 and math.abs(rel.Z) < 1.3 and rel.Y > -3.2 and rel.Y < 2.2 then
						L.cool[p] = t + Mod.GENERIC_COOLDOWN
						bot:hit({ kind = "generic", dmg = 6, dir = vel, from = pos })
						local b = L.binding
						if b and type(b.onDummyHit) == "function" then
							pcall(b.onDummyHit, pos)
						end
					end
				end
			end
			if (pos - center).Magnitude > 200 then
				L.lastPos[p] = nil
			end
		end
	end
end

function Mod.startLoop()
	if L.loop then
		return
	end
	local RS = game:GetService("RunService")
	local ok, c = pcall(function()
		return RS.Heartbeat:Connect(function(dt)
			dt = math.clamp(dt, 0, 0.1)
			if L.bot then
				Mod.genericHits(dt)
				local okU, err = pcall(L.bot.update, L.bot, dt)
				if not okU and ctx and ctx.Log then
					ctx.Log.add("error", "Dummy", tostring(err))
				end
			end
			if L.alt and now() - (L.hideAt or 0) > 0.5 then
				L.hideAt = now()
				hideAlt(true)
			end
		end)
	end)
	if ok then
		L.loop = c
	end
end

function Mod.stopLoop()
	if L.loop then
		pcall(function()
			L.loop:Disconnect()
		end)
		L.loop = nil
	end
end

local function sendTo(u)
	return function(t)
		t.to = u
		Mod.send(t)
	end
end

function Mod.proof(u, ts)
	local Core = ctx and ctx.Core
	if not Core then
		return nil
	end
	if Core.ownerKeyPresent and Core.ownerKeyPresent() and type(Core.ownerSignText) == "function" then
		local ok, sig = pcall(Core.ownerSignText, Mod.pairText(u, lp().UserId, ts))
		if ok and type(sig) == "string" then
			return { s = sig }
		end
		return nil
	end
	if Core.testerKeyPresent and Core.testerKeyPresent() and type(Core.testerKeyRaw) == "function" then
		local raw = Core.testerKeyRaw()
		local key = string.match(tostring(raw), "atsuko%-tester%-key:v1:%d+:%x+")
		if key then
			return { tk = key }
		end
	end
	return nil
end

function Mod.pairWith(u, msg)
	local ts = os.time()
	local proof = Mod.proof(u, ts)
	if not proof then
		return false
	end
	L.alt = u
	L.pairTs, L.pairProof = ts, proof
	Mod.send({ t = "pair", to = u, ts = ts, s = proof.s, tk = proof.tk })
	local cf = cfIn(msg and msg.c)
	local p = playerOf(u)
	Mod.spawn({ cf = cf, look = msg and msg.look, name = (p and p.DisplayName) or (msg and msg.n) or "Dummy", send = sendTo(u), char = p and p.Character or nil })
	hideAlt(true)
	return true
end

local function hostMessage(m, u)
	if m.t == "here" then
		if L.alt and L.alt ~= u then
			return
		end
		if L.alt == u and L.bot then
			Mod.send({ t = "pair", to = u, ts = L.pairTs, s = L.pairProof.s, tk = L.pairProof.tk })
			return
		end
		Mod.pairWith(u, m)
	elseif m.t == "bye" and u == L.alt then
		hideAlt(false)
		L.alt = nil
		if L.bot then
			L.bot:destroy()
			L.bot = nil
		end
	end
end

local function dummyMessage(m, u)
	local me = lp().UserId
	if m.t == "pair" and tonumber(m.to) == me then
		local ts = tonumber(m.ts) or 0
		if math.abs(os.time() - ts) > Mod.FRESH then
			return
		end
		local Core = ctx and ctx.Core
		local owner = false
		if type(m.s) == "string" and Core and type(Core.ownerVerifyText) == "function" then
			local ok, good = pcall(Core.ownerVerifyText, Mod.pairText(me, u, ts), m.s)
			owner = ok and good == true
		end
		if not owner then
			if L.host and L.host ~= u then
				return
			end
			if type(m.tk) ~= "string" or not (Core and type(Core.testerCheck) == "function") then
				return
			end
			local ok, good = pcall(Core.testerCheck, m.tk, u)
			if not ok or good ~= true then
				return
			end
		end
		if L.host and L.host ~= u then
			Mod.send({ t = "bye", to = L.host })
		end
		L.host = u
		L.hostOwner = owner
		Mod.send({ t = "ok", to = u })
		if L.mirror then
			L.mirror.paired = true
			L.mirror.host = u
		end
		return
	end
	if u ~= L.host or tonumber(m.to) ~= me then
		return
	end
	local mi = L.mirror
	if not mi then
		return
	end
	if m.t == "a" and type(m.n) == "string" then
		if m.n == "loco" then
			if not mi.loco then
				mi.loco = true
				mi.fadeFrom = mi.lastPose
				mi.fadeT = 0
			end
		else
			mi.player.last = mi.lastPose
			if mi.player.play(m.n, { mirror = m.m == 1, speed = tonumber(m.sp) or 1, fade = tonumber(m.f), at = tonumber(m.at) }) then
				mi.loco = false
			end
		end
	elseif m.t == "p" then
		local cf = cfIn(m.c)
		if cf then
			local snaps = mi.snaps
			snaps[#snaps + 1] = { t = now(), cf = cf }
			if #snaps > 24 then
				table.remove(snaps, 1)
			end
		end
	elseif m.t == "bye" then
		L.host = nil
		mi.paired = false
		mi.target = nil
		mi.snaps = {}
		mi.loco = false
		mi.player.play("relaxed")
		Mod.announce()
	end
end

onMessage = function(raw)
	local m = decode(raw)
	if type(m) ~= "table" then
		return
	end
	local u = tonumber(m.u)
	if m.k == "bye" and u then
		if L.role == "host" and u == L.alt then
			hostMessage({ t = "bye" }, u)
		elseif L.role == "dummy" and u == L.host then
			dummyMessage({ t = "bye", to = lp().UserId }, u)
		end
		return
	end
	if m.k ~= "dm" or not u then
		return
	end
	if L.role == "host" then
		hostMessage(m, u)
	elseif L.role == "dummy" then
		dummyMessage(m, u)
	end
end
Mod.onMessage = function(raw)
	return onMessage(raw)
end

function Mod.announce()
	if L.role ~= "dummy" or L.host then
		return
	end
	local mi = L.mirror
	L.announceGen = (L.announceGen or 0) + 1
	local gen = L.announceGen
	task.spawn(function()
		while L.alive and L.role == "dummy" and not L.host and gen == L.announceGen do
			Mod.send({ t = "here", n = lp().DisplayName, c = mi and mi.rootCF and cfOut(mi.rootCF) or nil, look = mi and mi.look or nil })
			task.wait(Mod.ANNOUNCE)
		end
	end)
end

function Mod.dummyStart(opts)
	opts = opts or {}
	L.role = "dummy"
	local mi = { player = Moves.player(), paired = false, target = nil, look = opts.look, rootCF = opts.cf, snaps = {}, loco = false, phase = 0, idleT = 0, vel = Vector3.zero }
	mi.player.play("relaxed", { fade = 0 })
	L.mirror = mi
	Mod.connect()
	Mod.announce()
	return mi
end

function Mod.snapshot(snaps, at)
	local n = #snaps
	if n == 0 then
		return nil
	end
	if at <= snaps[1].t then
		return snaps[1].cf
	end
	for i = n - 1, 1, -1 do
		local a, b = snaps[i], snaps[i + 1]
		if at >= a.t and at <= b.t then
			local span = b.t - a.t
			local w = span > 1e-4 and (at - a.t) / span or 1
			return a.cf:Lerp(b.cf, w)
		end
	end
	local last = snaps[n]
	if n >= 2 then
		local prev = snaps[n - 1]
		local span = last.t - prev.t
		if span > 1e-4 then
			local ahead = math.min(at - last.t, 0.15)
			local v = (last.cf.Position - prev.cf.Position) / span
			return last.cf + v * ahead
		end
	end
	return last.cf
end

function Mod.dummyFrame(dt, rootCF)
	local mi = L.mirror
	if not mi then
		return nil
	end
	if rootCF then
		mi.rootCF = rootCF
	end
	local target = Mod.snapshot(mi.snaps, now() - Mod.BUFFER)
	if target then
		if mi.target and dt > 0 then
			local v = (target.Position - mi.target.Position) / dt
			mi.vel = mi.vel:Lerp(Vector3.new(v.X, 0, v.Z), 1 - math.exp(-12 * dt))
		end
		mi.target = target
	end
	local pose
	if mi.loco and mi.paired then
		local base = mi.target or rootCF or CFrame.new()
		local loc = base:VectorToObjectSpace(mi.vel)
		mi.phase += mi.vel.Magnitude * dt / Moves.STRIDE
		mi.idleT += dt
		pose = Moves.locomotion(mi.phase, -loc.Z, loc.X, mi.idleT)
		if mi.fadeFrom and mi.fadeT < Mod.LOCO_FADE then
			mi.fadeT += dt
			pose = Moves.lerp(mi.fadeFrom, pose, Moves.ease("inout", mi.fadeT / Mod.LOCO_FADE))
		end
	else
		pose = mi.player.step(dt)
		if not mi.paired and mi.player.done then
			mi.player.play("relaxed")
		end
	end
	local host = mi.paired and L.host and playerOf(L.host)
	local head = host and host.Character and (host.Character:FindFirstChild("Head") or host.Character:FindFirstChild("HumanoidRootPart"))
	local name = mi.player.name
	if head and mi.target and (mi.loco or name == "block" or name == "jab" or name == "cross" or name == "taunt") then
		local rel = mi.target:PointToObjectSpace(head.Position)
		local yaw = math.deg(math.atan2(rel.X, -rel.Z))
		local pitch = math.deg(math.atan2(rel.Y - 1.5, math.max(0.5, math.sqrt(rel.X * rel.X + rel.Z * rel.Z))))
		mi.lookYaw = (mi.lookYaw or 0) + (yaw - (mi.lookYaw or 0)) * (1 - math.exp(-8 * dt))
		mi.lookPitch = (mi.lookPitch or 0) + (pitch - (mi.lookPitch or 0)) * (1 - math.exp(-8 * dt))
		pose = Moves.look(pose, mi.lookYaw, mi.lookPitch, 0.8)
	end
	mi.lastPose = pose
	return pose, mi.target
end

function Mod.dummyStop()
	if L.host then
		Mod.send({ t = "bye", to = L.host })
	end
	L.host = nil
	L.mirror = nil
	L.role = Mod.canHost() and "host" or nil
	if not L.role then
		Mod.disconnect()
	end
end

function Mod.canHost()
	local Core = ctx and ctx.Core
	if not Core then
		return false
	end
	if type(Core.canUse) == "function" then
		return Core.canUse("dummy") == true
	end
	return Core.ownerKeyPresent ~= nil and Core.ownerKeyPresent() == true
end

function Mod.bind(handlers)
	L.binding = type(handlers) == "table" and handlers or nil
	if L.binding and L.binding.fight ~= nil then
		L.fight = L.binding.fight == true
	end
	return L.binding ~= nil
end

function Mod.unbind(handlers)
	if handlers == nil or L.binding == handlers then
		L.binding = nil
		L.fight = false
	end
end

function Mod.setFight(on)
	L.fight = on == true
	return L.fight
end

function Mod.setLevel(name)
	if Mod.LEVELS[name] then
		L.level = name
	end
	return L.level
end

function Mod.cycleLevel()
	for i, n in ipairs(Mod.LEVEL_ORDER) do
		if n == L.level then
			L.level = Mod.LEVEL_ORDER[i % #Mod.LEVEL_ORDER + 1]
			break
		end
	end
	return L.level
end

function Mod.bot()
	return L.bot
end

function Mod.hit(info)
	if not L.bot then
		return "none"
	end
	return L.bot:hit(info)
end

function Mod.incoming(kind)
	if L.bot then
		L.bot:incoming(kind)
	end
end

function Mod.isDummy(model)
	return L.bot ~= nil and L.bot.proxy ~= nil and model == L.bot.proxy.model
end

function Mod.victim(kind, attackerCF, offset, maxDist)
	local bot = L.bot
	if not bot or typeof(attackerCF) ~= "CFrame" then
		return false
	end
	local rel = attackerCF:PointToObjectSpace(bot.cf.Position)
	local dist = Vector3.new(rel.X, 0, rel.Z).Magnitude
	if dist > (maxDist or 14) or rel.Z > 2 then
		return false
	end
	return bot:victim(kind, attackerCF, offset)
end

function Mod.react(name)
	return L.bot ~= nil and L.bot:react(name)
end

function Mod.grab(anchor)
	local b = L.bot
	return b ~= nil and b:grab(anchor) == true
end

function Mod.release(kind, fromCF)
	local b = L.bot
	return b ~= nil and b:release(kind, fromCF) == true
end

function Mod.botState()
	local b = L.bot
	return b and b.alive and b.state or nil
end

function Mod.victimEnd()
	return L.bot ~= nil and L.bot:victimEnd()
end

function Mod.status()
	return {
		role = L.role,
		link = L.status,
		paired = (L.role == "host" and L.alt ~= nil) or (L.role == "dummy" and L.host ~= nil),
		alt = L.alt,
		host = L.host,
		bot = L.bot ~= nil,
		fight = L.fight,
		level = L.level,
	}
end

function Mod.moves()
	return Moves
end

function Mod.api()
	return {
		moves = Mod.moves,
		status = Mod.status,
		dummyStart = Mod.dummyStart,
		dummyFrame = Mod.dummyFrame,
		dummyStop = Mod.dummyStop,
		reconnect = function()
			Mod.disconnect()
			if L.role then
				Mod.connect()
			end
		end,
		bind = Mod.bind,
		unbind = Mod.unbind,
		setFight = Mod.setFight,
		setLevel = Mod.setLevel,
		cycleLevel = Mod.cycleLevel,
		spawnLocal = function(cf)
			return Mod.spawn({ cf = cf, isLocal = true }) ~= nil
		end,
		remove = Mod.remove,
		hit = Mod.hit,
		incoming = Mod.incoming,
		isDummy = Mod.isDummy,
		victim = Mod.victim,
		react = Mod.react,
		victimEnd = Mod.victimEnd,
		grab = Mod.grab,
		release = Mod.release,
		botState = Mod.botState,
		hasBot = function()
			return L.bot ~= nil
		end,
		botCFrame = function()
			return L.bot and L.bot.cf or nil
		end,
		botModel = function()
			return L.bot and L.bot.proxy and L.bot.proxy.model or nil
		end,
	}
end

function Mod.init(c)
	ctx = c
	L.alive = true
	Moves = (ctx.Core and ctx.Core.loadModule and ctx.Core.loadModule("dummy_moves")) or nil
	if type(Moves) ~= "table" then
		error("couldn't load the dummy moves")
	end
	if Mod.canHost() then
		L.role = "host"
		Mod.connect()
	end
	return Mod
end

function Mod.destroy()
	L.alive = false
	Mod.remove()
	Mod.stopLoop()
	Mod.disconnect()
	L.mirror = nil
	L.binding = nil
	L.role = nil
end

function Mod._state()
	return L
end

return Mod
