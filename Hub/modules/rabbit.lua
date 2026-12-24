local Rabbit = {}
local ctx, model, connection
local scale = 0.11

function Rabbit.init(c)
	ctx = c
end

function Rabbit.destroy()
	if connection then connection:Disconnect() end
	if model then model:Destroy() end
	model, connection = nil, nil
end

function Rabbit.decide(distance, walking, state)
	local follow = distance > (walking and 0.45 or 1.2)
	local attention = state == "thinking" or state == "listening" or state == "speaking"
	return follow, attention and state or "idle"
end

function Rabbit.spring(x, velocity, goal, dt)
	dt = math.clamp(dt, 0, 0.04)
	velocity += ((goal - x) * 85 - velocity * 11) * dt
	return x + velocity * dt, velocity
end

function Rabbit.sample(keys, t)
	if not keys or #keys == 0 then return 0, 0, 0 end
	local lo, hi = 1, #keys
	while lo < hi do
		local mid = math.floor((lo + hi) / 2)
		if keys[mid][1] < t then lo = mid + 1 else hi = mid end
	end
	local b = keys[lo]
	if lo == 1 or t >= b[1] then return table.unpack(b[2]) end
	local a = keys[lo - 1]
	local f = (t - a[1]) / (b[1] - a[1])
	local x, y = a[2], b[2]
	return x[1]+(y[1]-x[1])*f, x[2]+(y[2]-x[2])*f, x[3]+(y[3]-x[3])*f
end

local function point(p)
	return CFrame.new(p[1]*scale, p[2]*scale, p[3]*scale)
end

local function angle(x,y,z)
	return CFrame.Angles(0,0,math.rad(-z)) * CFrame.Angles(0,math.rad(y),0) * CFrame.Angles(math.rad(-x),0,0)
end

local function build(data)
	assert(data.skin == "rabbit1" and #data.bones == 56, "Expected Rabbit 01")
	local parts, frames, bones, transforms = {}, {}, {}, {}
	model = Instance.new("Model")
	model.Name = "Rabbit01"
	for _, item in ipairs(data.bones) do
		local name, parent, pivot, rotation, boxes = table.unpack(item)
		local bone = { name = name, parent = parent, pivot = point(pivot), rot = rotation, first = #parts + 1, offsets = {} }
		bone.inverse = bone.pivot:Inverse()
		bones[#bones+1] = bone
		for _, box in ipairs(boxes) do
			assert(#parts < 420, "Unexpected part count")
			local center, size, q, r, rgb = table.unpack(box)
			local part = Instance.new("Part")
			part.Name = name
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
			part.Material = Enum.Material.SmoothPlastic
			part.Color = Color3.fromRGB(table.unpack(rgb))
			part.Size = Vector3.new(table.unpack(size)) * scale
			part.Parent = model
			parts[#parts+1] = part
			local at = point(q)
			local offset = at * angle(table.unpack(r)) * at:Inverse() * point(center)
			if name == "Mouth1" or name == "Mouth2" then offset = offset + Vector3.new(0,0,-1.13*scale) end
			bone.offsets[#bone.offsets+1] = offset
		end
	end
	assert(#parts == 420, "Incomplete Rabbit 01 data")
	local pos, walking, t, elapsed, hair, velocity = nil, false, 0, 0, 0, 0
	return function(dt)
		elapsed += dt
		if elapsed < 1/30 then return end
		dt, elapsed = math.min(elapsed, 0.1), 0
		t += dt
		local char = ctx.LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then model.Parent = nil pos = nil return end
		local goal = (root.CFrame * CFrame.new(3, -3, 2)).Position
		if not pos or (goal-pos).Magnitude > 35 then pos = goal end
		local delta = goal - pos
		local ai = ctx.Core.Aiko
		local state = ai and ai.barState and ai.barState()
		local mood
		walking, mood = Rabbit.decide(delta.Magnitude, walking, state and state.state)
		if walking then pos += delta.Unit * math.min(delta.Magnitude, 18 * dt) end
		local face = walking and delta or root.Position - pos
		face = Vector3.new(face.X, 0, face.Z)
		transforms[""] = CFrame.lookAt(pos, pos + (face.Magnitude > 0.01 and face or Vector3.new(0,0,-1)))
		local clip = walking and data.clips.walk or data.clips.idle
		local phase = t % clip[1]
		hair, velocity = Rabbit.spring(hair, velocity, walking and 5*math.sin(t*6.28) or 2*math.sin(t*2), dt)
		local talking = mood == "speaking" and math.sin(16*t) > 0
		for _, bone in ipairs(bones) do
			local name, r = bone.name, bone.rot
			local x,y,z = Rabbit.sample(clip[2][name], phase)
			if name == "Head" then
				x += mood == "speaking" and 4*math.sin(10*t) or mood == "thinking" and 9 or 0
				y += mood == "listening" and 16 or 5*math.sin(t)
				z += mood == "thinking" and 9 or 0
			elseif name == "FrontHair1" or name == "FrontHair2" then x += hair end
			local cf = transforms[bone.parent] * bone.pivot * angle(x+r[1],y+r[2],z+r[3]) * bone.inverse
			transforms[name] = cf
			local hidden = (name == "Mouth1" and talking) or (name == "Mouth2" and not talking)
				or (string.find(name, "Eyelid") or string.find(name, "Pupil") or string.find(name, "EyesDot")) and t%3.7 < 0.12
			local alpha = hidden and 1 or 0
			for j, offset in ipairs(bone.offsets) do
				local i = bone.first + j - 1
				frames[i] = cf * offset
				if parts[i].Transparency ~= alpha then parts[i].Transparency = alpha end
			end
		end
		if not model.Parent then model.Parent = workspace end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Rabbit.start()
	if not ctx.Core.canUse("ysm") then return false, "Owner or tester access required" end
	Rabbit.destroy()
	local raw = ctx.FS.read(ctx.Core.LOCAL_DIR .. "/rabbit1.json")
	if not raw then return false, "Place rabbit1.json in Atsuko Hub first" end
	if #raw > 100000 then return false, "Unexpected skin file size" end
	local ok, step = pcall(function() return build(ctx.jsonDecode(raw)) end)
	if not ok then Rabbit.destroy() return false, tostring(step) end
	connection = ctx.RunService.Heartbeat:Connect(function(dt)
		local good, err = pcall(step, dt)
		if not good then
			Rabbit.destroy()
			ctx.Cmd.set("rabbit", false, nil, true)
			ctx.notify("Rabbit 01", tostring(err), "error")
		end
	end)
	return true
end

return Rabbit
