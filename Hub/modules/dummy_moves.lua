local Moves = {}

Moves.VERSION = 1
Moves.JOINTS = { "root", "neck", "rarm", "larm", "rleg", "lleg" }
Moves.MOTOR = { root = "RootJoint", neck = "Neck", rarm = "Right Shoulder", larm = "Left Shoulder", rleg = "Right Hip", lleg = "Left Hip" }
Moves.SIDE = { rarm = 1, larm = -1, rleg = 1, lleg = -1 }
Moves.MIRROR = { root = "root", neck = "neck", rarm = "larm", larm = "rarm", rleg = "lleg", lleg = "rleg" }
Moves.FADE = 0.12

local rad = math.rad
local C0 = {
	root = { 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0 },
	neck = { 0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0 },
	rarm = { 1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	larm = { -1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0 },
	rleg = { 1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	lleg = { -1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0 },
}
local C1 = {
	root = { 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0 },
	neck = { 0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0 },
	rarm = { -0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	larm = { 0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0 },
	rleg = { 0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0 },
	lleg = { -0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0 },
}
Moves.PARENT = { root = "HumanoidRootPart", neck = "Torso", rarm = "Torso", larm = "Torso", rleg = "Torso", lleg = "Torso" }
Moves.PART = { root = "Torso", neck = "Head", rarm = "Right Arm", larm = "Left Arm", rleg = "Right Leg", lleg = "Left Leg" }

local cache = nil
local function frames()
	if cache then
		return cache
	end
	cache = { c0 = {}, c1 = {}, rot = {}, inv = {} }
	for j, v in pairs(C0) do
		local c = CFrame.new(table.unpack(v))
		cache.c0[j] = c
		cache.rot[j] = c - c.Position
		cache.inv[j] = (c - c.Position):Inverse()
		cache.c1[j] = CFrame.new(table.unpack(C1[j]))
	end
	return cache
end
Moves.frames = frames

local function zero(j)
	if j == "root" then
		return { 0, 0, 0, 0, 0, 0 }
	end
	return { 0, 0, 0 }
end

function Moves.copy(pose)
	local out = {}
	for _, j in ipairs(Moves.JOINTS) do
		local src = pose and pose[j] or zero(j)
		local t = {}
		for i = 1, (j == "root" and 6 or 3) do
			t[i] = src[i] or 0
		end
		out[j] = t
	end
	return out
end

function Moves.lerp(a, b, w)
	local out = {}
	for _, j in ipairs(Moves.JOINTS) do
		local pa, pb = a[j] or zero(j), b[j] or zero(j)
		local t = {}
		for i = 1, (j == "root" and 6 or 3) do
			local x, y = pa[i] or 0, pb[i] or 0
			t[i] = x + (y - x) * w
		end
		out[j] = t
	end
	return out
end

function Moves.add(base, extra, w)
	local out = Moves.copy(base)
	w = w or 1
	for _, j in ipairs(Moves.JOINTS) do
		local e = extra and extra[j]
		if e then
			for i = 1, #out[j] do
				out[j][i] += (e[i] or 0) * w
			end
		end
	end
	return out
end

function Moves.mirror(pose)
	local out = {}
	for _, j in ipairs(Moves.JOINTS) do
		local src = pose[j]
		if src then
			local t = {}
			for i = 1, #src do
				t[i] = src[i]
			end
			if j == "root" or j == "neck" then
				t[2] = -(t[2] or 0)
				t[3] = -(t[3] or 0)
				if j == "root" then
					t[4] = -(t[4] or 0)
				end
			end
			out[Moves.MIRROR[j]] = t
		end
	end
	return out
end


local EASE = {}
function EASE.linear(a)
	return a
end
function EASE.inq(a)
	return a * a * a
end
function EASE.out(a)
	local b = 1 - a
	return 1 - b * b * b
end
function EASE.inout(a)
	if a < 0.5 then
		return 4 * a * a * a
	end
	local b = -2 * a + 2
	return 1 - b * b * b / 2
end
function EASE.sine(a)
	return -(math.cos(math.pi * a) - 1) / 2
end
function EASE.snap(a)
	local b = 1 - a
	return 1 - b * b * b * b * b
end
function EASE.back(a)
	local c1 = 1.70158
	local c3 = c1 + 1
	local b = a - 1
	return 1 + c3 * b * b * b + c1 * b * b
end
function EASE.hold(a)
	return a >= 1 and 1 or 0
end
Moves.EASE = EASE

function Moves.ease(name, a)
	local f = EASE[name or "inout"] or EASE.inout
	return f(math.clamp(a, 0, 1))
end

local function locate(keys, t)
	local n = #keys
	if t <= keys[1][1] then
		return 1, 1, 0
	end
	if t >= keys[n][1] then
		return n, n, 0
	end
	for i = 1, n - 1 do
		local a, b = keys[i][1], keys[i + 1][1]
		if t >= a and t < b then
			local span = b - a
			return i, i + 1, span > 0 and (t - a) / span or 1
		end
	end
	return n, n, 0
end

local function segment(keys, t)
	local i, k, w = locate(keys, t)
	return keys[i], keys[k], w
end

function Moves.length(anim)
	local keys = anim.keys
	return keys[#keys][1]
end

local function wrap(anim, t)
	local len = Moves.length(anim)
	if anim.loop and len > 0 then
		return t % len
	end
	return math.clamp(t, 0, len)
end

local function component(keys, idx, j, c)
	local pose = keys[idx][2]
	local v = pose[j]
	return v and v[c] or 0
end

local function tangent(anim, keys, idx, j, c)
	local n = #keys
	local prev, nxt = idx - 1, idx + 1
	local tPrev, tNext
	if anim.loop then
		if prev < 1 then
			prev = n - 1
			tPrev = keys[prev][1] - keys[n][1]
		else
			tPrev = keys[prev][1]
		end
		if nxt > n then
			nxt = 2
			tNext = keys[nxt][1] + keys[n][1]
		else
			tNext = keys[nxt][1]
		end
	else
		if prev < 1 or nxt > n then
			return 0
		end
		tPrev, tNext = keys[prev][1], keys[nxt][1]
	end
	local span = tNext - tPrev
	if span <= 0 then
		return 0
	end
	return (component(keys, nxt, j, c) - component(keys, prev, j, c)) / span * (anim.tension or 0.85)
end

local function hermite(p1, p2, m1, m2, a)
	local a2, a3 = a * a, a * a * a
	return (2 * a3 - 3 * a2 + 1) * p1 + (a3 - 2 * a2 + a) * m1 + (-2 * a3 + 3 * a2) * p2 + (a3 - a2) * m2
end

function Moves.sample(anim, t)
	local lag = anim.lag
	local keys = anim.keys
	local out = {}
	for _, j in ipairs(Moves.JOINTS) do
		local tj = wrap(anim, t - (lag and lag[j] or 0))
		local i, k, w = locate(keys, tj)
		local ease = keys[i][3]
		local v = {}
		local count = j == "root" and 6 or 3
		if i == k then
			for c = 1, count do
				v[c] = component(keys, i, j, c)
			end
		elseif ease and ease ~= "spline" then
			local e = Moves.ease(ease, w)
			for c = 1, count do
				local x, y = component(keys, i, j, c), component(keys, k, j, c)
				v[c] = x + (y - x) * e
			end
		else
			local span = keys[k][1] - keys[i][1]
			local endEase = keys[k][3]
			for c = 1, count do
				local p1, p2 = component(keys, i, j, c), component(keys, k, j, c)
				local m1 = tangent(anim, keys, i, j, c) * span
				local m2 = (endEase and endEase ~= "spline") and 0 or tangent(anim, keys, k, j, c) * span
				local prevEase = i > 1 and keys[i - 1][3]
				if prevEase and prevEase ~= "spline" then
					m1 = 0
				end
				v[c] = hermite(p1, p2, m1, m2, w)
			end
		end
		out[j] = v
	end
	return out
end

function Moves.motion(anim, t)
	local keys = anim.move
	if not keys then
		return 0, 0, 0, 0
	end
	local a, b, w = segment(keys, math.clamp(t, 0, keys[#keys][1]))
	local e = Moves.ease(a[6], w)
	local function at(i)
		local x, y = a[i] or 0, b[i] or 0
		return x + (y - x) * e
	end
	return at(2), at(3), at(4), at(5)
end

function Moves.events(anim, from, to)
	local out = {}
	for _, ev in ipairs(anim.events or {}) do
		if ev.t > from and ev.t <= to then
			out[#out + 1] = ev
		end
	end
	return out
end

function Moves.rotation(j, v)
	if j == "root" or j == "neck" then
		return CFrame.Angles(0, rad(-(v[3] or 0)), 0) * CFrame.Angles(rad(-(v[1] or 0)), 0, 0) * CFrame.Angles(0, 0, rad(-(v[2] or 0)))
	end
	local side = Moves.SIDE[j]
	return CFrame.Angles(rad(v[1] or 0), 0, 0) * CFrame.Angles(0, 0, rad((v[2] or 0) * side)) * CFrame.Angles(0, rad((v[3] or 0) * side), 0)
end

function Moves.transform(j, v)
	local F = frames()
	local m = Moves.rotation(j, v)
	if j == "root" then
		m = CFrame.new(v[4] or 0, v[5] or 0, -(v[6] or 0)) * m
	end
	return F.inv[j] * m * F.rot[j]
end

function Moves.transforms(pose)
	local out = {}
	for _, j in ipairs(Moves.JOINTS) do
		out[j] = Moves.transform(j, pose[j] or zero(j))
	end
	return out
end

function Moves.apply(motors, pose)
	for _, j in ipairs(Moves.JOINTS) do
		local m = motors[j]
		if m then
			m.Transform = Moves.transform(j, pose[j] or zero(j))
		end
	end
end

function Moves.solve(rootCF, pose)
	local F = frames()
	local world = { HumanoidRootPart = rootCF }
	local tr = Moves.transforms(pose)
	world.Torso = rootCF * F.c0.root * tr.root * F.c1.root:Inverse()
	for _, j in ipairs({ "neck", "rarm", "larm", "rleg", "lleg" }) do
		world[Moves.PART[j]] = world.Torso * F.c0[j] * tr[j] * F.c1[j]:Inverse()
	end
	return world
end

Moves.GRIP = CFrame.new(0, -1, 0)
Moves.BLADE = 4.6

function Moves.grip(world)
	local arm = world["Right Arm"]
	return arm and arm * Moves.GRIP or nil
end

function Moves.fist(world, side)
	local arm = world[side == "left" and "Left Arm" or "Right Arm"]
	return arm and arm * CFrame.new(0, -1, 0) or nil
end

local P = {}
Moves.POSE = P

P.rest = {}
P.stance = {
	root = { 5, 0, 20, 0, -0.32, 0 },
	neck = { 8, 0, -18 },
	larm = { 128, -26, 0 },
	rarm = { 138, -30, 0 },
	lleg = { 24, 5, 0 },
	rleg = { -22, 8, 0 },
}
P.fight = Moves.copy(P.stance)
P.fight.larm = { 96, -34, 0 }
P.fight.rarm = { 106, -44, 0 }
P.guardLow = Moves.add(P.stance, { root = { 2, 0, 0, 0, 0.04, 0 }, larm = { -6, 2, 0 }, rarm = { -6, 2, 0 }, neck = { -2, 0, 0 } })
P.relaxed = {
	root = { 2, 0, -6, 0, -0.06, 0 },
	neck = { -2, 0, 6 },
	rarm = { 8, 6, 0 },
	larm = { 6, 6, 0 },
	rleg = { 5, 2, 0 },
	lleg = { -4, 4, 0 },
}

local A = {}
Moves.LIB = A

A.stance = {
	loop = true,
	lag = { larm = 0.06, rarm = 0.09, neck = 0.14 },
	keys = {
		{ 0, P.stance },
		{ 0.34, Moves.add(P.stance, { root = { 1, 0, 1, 0, -0.07, 0 }, larm = { 2, 1, 0 }, rarm = { 2, 1, 0 }, lleg = { 3, 0, 0 }, rleg = { -3, 0, 0 } }) },
		{ 0.68, Moves.add(P.stance, { root = { 0, 0, -1, 0, 0.01, 0 }, larm = { -1, 0, 0 }, rarm = { -1, 0, 0 } }) },
		{ 1.02, Moves.add(P.stance, { root = { 1, 0, 0, 0, -0.07, 0 }, larm = { 2, -1, 0 }, rarm = { 2, -1, 0 }, lleg = { 3, 0, 0 }, rleg = { -3, 0, 0 } }) },
		{ 1.36, P.stance },
	},
}

A.relaxed = {
	loop = true,
	lag = { larm = 0.15, rarm = 0.08, neck = 0.25 },
	keys = {
		{ 0, P.relaxed },
		{ 1.6, Moves.add(P.relaxed, { root = { 1, 0, 0, 0, -0.04, 0 }, rarm = { 3, 1, 0 }, larm = { -2, 1, 0 }, neck = { 3, 0, -3 } }) },
		{ 3.2, P.relaxed },
	},
}

local function stride(base, a, b, bob, lean, sideA, sideB)
	return Moves.add(base, {
		root = { lean or 0, 0, 0, 0, bob or 0, 0 },
		lleg = { a, sideA or 0, 0 },
		rleg = { b, sideB or 0, 0 },
		larm = { -b * 0.12, 0, 0 },
		rarm = { -a * 0.12, 0, 0 },
	})
end

Moves.CYCLE = 0.72
Moves.STRIDE = 5.4

A.walkF = {
	loop = true,
	lag = { larm = 0.05, rarm = 0.06, neck = 0.08 },
	keys = {
		{ 0, stride(P.stance, 10, -10, 0.0, 6) },
		{ 0.18, stride(P.stance, -4, 4, 0.08, 4) },
		{ 0.36, stride(P.stance, -18, 18, 0.0, 6) },
		{ 0.54, stride(P.stance, 4, -4, 0.08, 4) },
		{ 0.72, stride(P.stance, 10, -10, 0.0, 6) },
	},
}
A.walkB = {
	loop = true,
	lag = { larm = 0.05, rarm = 0.06, neck = 0.08 },
	keys = {
		{ 0, stride(P.stance, -10, 10, 0.0, -2) },
		{ 0.18, stride(P.stance, 4, -4, 0.07, -3) },
		{ 0.36, stride(P.stance, 18, -18, 0.0, -2) },
		{ 0.54, stride(P.stance, -4, 4, 0.07, -3) },
		{ 0.72, stride(P.stance, -10, 10, 0.0, -2) },
	},
}
A.strafeL = {
	loop = true,
	lag = { larm = 0.05, rarm = 0.06, neck = 0.08 },
	keys = {
		{ 0, Moves.add(stride(P.stance, 0, 0, 0.0, 2, 18, -6), { root = { 0, -4, 0, 0, 0, 0 } }) },
		{ 0.18, Moves.add(stride(P.stance, 4, -4, 0.07, 2, 6, 6), { root = { 0, -2, 0, 0, 0, 0 } }) },
		{ 0.36, Moves.add(stride(P.stance, 0, 0, 0.0, 2, -2, 14), { root = { 0, -4, 0, 0, 0, 0 } }) },
		{ 0.54, Moves.add(stride(P.stance, -4, 4, 0.07, 2, 6, 6), { root = { 0, -2, 0, 0, 0, 0 } }) },
		{ 0.72, Moves.add(stride(P.stance, 0, 0, 0.0, 2, 18, -6), { root = { 0, -4, 0, 0, 0, 0 } }) },
	},
}
A.strafeR = {
	loop = true,
	lag = A.strafeL.lag,
	keys = {
		{ 0, Moves.add(stride(P.stance, 0, 0, 0.0, 2, -6, 18), { root = { 0, 4, 0, 0, 0, 0 } }) },
		{ 0.18, Moves.add(stride(P.stance, -4, 4, 0.07, 2, 6, 6), { root = { 0, 2, 0, 0, 0, 0 } }) },
		{ 0.36, Moves.add(stride(P.stance, 0, 0, 0.0, 2, 14, -2), { root = { 0, 4, 0, 0, 0, 0 } }) },
		{ 0.54, Moves.add(stride(P.stance, 4, -4, 0.07, 2, 6, 6), { root = { 0, 2, 0, 0, 0, 0 } }) },
		{ 0.72, Moves.add(stride(P.stance, 0, 0, 0.0, 2, -6, 18), { root = { 0, 4, 0, 0, 0, 0 } }) },
	},
}
A.walk = A.walkF

local function guard(extra)
	return Moves.add(P.fight, extra)
end

local function high(extra)
	return Moves.add(P.stance, extra)
end

A.jab = {
	lag = { rarm = 0.03, neck = 0.03 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.07, guard({ root = { 4, 0, 14, 0, -0.02, 0.25 }, larm = { -4, 30, 0 }, rarm = { 4, -2, 0 }, neck = { -2, 0, -10 }, lleg = { 4, 0, 0 } }) },
		{ 0.12, guard({ root = { 4, 0, 13, 0, -0.02, 0.25 }, larm = { -4, 28, 0 }, rarm = { 4, -2, 0 }, neck = { -2, 0, -10 }, lleg = { 4, 0, 0 } }) },
		{ 0.32, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.08, 0.6, 0, 0, 0 } },
	events = { { t = 0.06, e = "hit", dmg = 6, range = 4.4, arc = 60, kind = "jab" } },
}

A.cross = {
	lag = { larm = 0.03, neck = 0.04 },
	keys = {
		{ 0, P.stance, "inq" },
		{ 0.05, guard({ root = { 2, 0, 6, 0, -0.04, -0.1 }, rarm = { -8, -4, 0 } }), "snap" },
		{ 0.12, guard({ root = { 8, 0, -38, 0, -0.06, 0.45 }, rarm = { -12, 40, 0 }, larm = { 10, -6, 0 }, neck = { 0, 0, 26 }, rleg = { 6, 0, 0 }, lleg = { 4, 0, 0 } }) },
		{ 0.18, guard({ root = { 8, 0, -36, 0, -0.06, 0.45 }, rarm = { -12, 38, 0 }, larm = { 10, -6, 0 }, neck = { 0, 0, 24 }, rleg = { 6, 0, 0 }, lleg = { 4, 0, 0 } }) },
		{ 0.42, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "inq" }, { 0.05, 0, 0, 0, 0, "snap" }, { 0.14, 0.7, 0, 0, 0 } },
	events = { { t = 0.1, e = "hit", dmg = 9, range = 4.6, arc = 60, kind = "cross" } },
}

A.hook = {
	lag = { rarm = 0.03, neck = 0.05 },
	keys = {
		{ 0, P.stance },
		{ 0.1, guard({ root = { 4, 0, 22, 0, -0.06, 0 }, larm = { -8, 74, 0 }, neck = { 0, 0, -8 } }), "snap" },
		{ 0.2, guard({ root = { 10, 0, -40, 0, -0.1, 0.3 }, larm = { -6, -10, 0 }, rarm = { 4, -2, 0 }, neck = { 2, 0, 30 }, lleg = { 6, 0, 0 } }) },
		{ 0.28, guard({ root = { 10, 0, -48, 0, -0.1, 0.3 }, larm = { -10, -22, 0 }, rarm = { 4, -2, 0 }, neck = { 2, 0, 36 }, lleg = { 6, 0, 0 } }) },
		{ 0.52, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "inout" }, { 0.22, 0.5, 0, 0, 0 } },
	events = { { t = 0.17, e = "hit", dmg = 11, range = 4, arc = 120, kind = "hook" } },
}

A.uppercut = {
	lag = { larm = 0.04, neck = 0.05 },
	keys = {
		{ 0, P.stance },
		{ 0.13, guard({ root = { 16, 0, -10, 0, -0.42, 0.1 }, rarm = { -92, 30, 0 }, larm = { 6, 0, 0 }, neck = { 6, 0, 6 }, lleg = { 12, 0, 0 }, rleg = { -10, 0, 0 } }), "snap" },
		{ 0.23, guard({ root = { -14, 0, -24, 0, 0.3, 0.35 }, rarm = { 62, 34, 0 }, larm = { 4, 0, 0 }, neck = { -22, 0, 16 }, lleg = { -14, 0, 0 }, rleg = { 10, 0, 0 } }) },
		{ 0.34, guard({ root = { -12, 0, -22, 0, 0.26, 0.35 }, rarm = { 60, 34, 0 }, larm = { 4, 0, 0 }, neck = { -18, 0, 14 }, lleg = { -12, 0, 0 }, rleg = { 8, 0, 0 } }) },
		{ 0.64, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "inout" }, { 0.13, 0.2, 0, 0, 0, "snap" }, { 0.24, 0.8, 0.5, 0, 0, "inout" }, { 0.44, 0.9, 0, 0, 0 } },
	events = { { t = 0.2, e = "hit", dmg = 10, range = 4, arc = 70, kind = "uppercut", launch = true } },
}

A.frontKick = {
	lag = { larm = 0.04, rarm = 0.05, neck = 0.05 },
	keys = {
		{ 0, P.stance },
		{ 0.12, guard({ root = { -6, 0, -12, 0, 0.02, 0 }, rleg = { 92, -8, 0 }, lleg = { -6, 0, 0 }, neck = { 6, 0, 10 } }), "snap" },
		{ 0.2, guard({ root = { -18, 0, -16, 0, 0.05, 0.25 }, rleg = { 122, -6, 0 }, lleg = { -10, 0, 0 }, larm = { -10, 8, 0 }, neck = { 14, 0, 14 } }) },
		{ 0.3, guard({ root = { -16, 0, -16, 0, 0.04, 0.25 }, rleg = { 116, -6, 0 }, lleg = { -10, 0, 0 }, larm = { -10, 8, 0 }, neck = { 12, 0, 14 } }) },
		{ 0.62, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "inout" }, { 0.3, 0.4, 0, 0, 0 } },
	events = { { t = 0.19, e = "hit", dmg = 10, range = 5, arc = 60, kind = "kick", push = true } },
}

A.roundhouse = {
	lag = { larm = 0.05, rarm = 0.06, neck = 0.06 },
	keys = {
		{ 0, P.stance },
		{ 0.16, guard({ root = { 0, -8, 34, 0, -0.04, 0 }, rleg = { 30, 40, 0 }, larm = { -10, 30, 0 }, neck = { 0, 0, -14 } }), "snap" },
		{ 0.28, guard({ root = { -4, -26, -40, 0, 0.18, 0.2 }, rleg = { 64, 86, 0 }, lleg = { -4, 0, 0 }, larm = { -30, 50, 0 }, rarm = { -40, 30, 0 }, neck = { -4, 16, 40 } }) },
		{ 0.38, guard({ root = { -4, -20, -76, 0, 0.12, 0.2 }, rleg = { 56, 78, 0 }, lleg = { -4, 0, 0 }, larm = { -30, 50, 0 }, rarm = { -40, 30, 0 }, neck = { -2, 12, 56 } }) },
		{ 0.56, guard({ root = { 4, -4, -30, 0, -0.04, 0.2 }, rleg = { 10, 10, 0 }, neck = { 2, 2, 24 } }) },
		{ 0.84, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "inout" }, { 0.36, 0.5, 0, 0, 0 } },
	events = { { t = 0.27, e = "hit", dmg = 16, range = 5.2, arc = 150, kind = "roundhouse", heavy = true } },
}

A.dashPunch = {
	lag = { larm = 0.05, neck = 0.05 },
	keys = {
		{ 0, P.stance },
		{ 0.14, guard({ root = { 16, 0, 8, 0, -0.4, -0.2 }, rarm = { -70, 10, 0 }, lleg = { 14, 0, 0 }, rleg = { -12, 0, 0 } }), "snap" },
		{ 0.3, guard({ root = { 22, 0, -36, 0, 0.32, 0.5 }, rarm = { -16, 42, 0 }, larm = { -70, 60, 0 }, lleg = { 20, 0, 0 }, rleg = { -30, 0, 0 }, neck = { -6, 0, 26 } }) },
		{ 0.42, guard({ root = { 16, 0, -32, 0, -0.38, 0.4 }, rarm = { -14, 40, 0 }, larm = { -40, 30, 0 }, lleg = { 18, 0, 0 }, rleg = { -24, 0, 0 }, neck = { -4, 0, 24 } }) },
		{ 0.74, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "inout" }, { 0.14, -0.3, 0, 0, 0, "snap" }, { 0.4, 5.6, 0.9, 0, 0, "inout" }, { 0.46, 5.8, 0, 0, 0 } },
	events = { { t = 0.36, e = "hit", dmg = 12, range = 4.4, arc = 70, kind = "dash" } },
}

P.block = guard({ root = { 4, 0, -12, 0, -0.1, -0.1 }, neck = { 12, 0, 8 }, larm = { 54, 2, 0 }, rarm = { 50, 8, 0 } })

A.block = {
	loop = true,
	lag = { neck = 0.1 },
	keys = {
		{ 0, P.block },
		{ 0.6, Moves.add(P.block, { root = { 1, 0, 0, 0, -0.03, 0 }, larm = { 2, 0, 0 }, rarm = { 2, 0, 0 } }) },
		{ 1.2, P.block },
	},
}

A.blockhit = {
	lag = { neck = 0.04 },
	keys = {
		{ 0, P.block, "snap" },
		{ 0.07, Moves.add(P.block, { root = { -12, 0, 4, 0, -0.04, -0.4 }, neck = { -12, 0, 0 }, larm = { 14, -4, 0 }, rarm = { 14, -4, 0 }, lleg = { -6, 0, 0 }, rleg = { 6, 0, 0 } }) },
		{ 0.36, P.block },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.12, -1, 0, 0, 0 } },
}

A.parry = {
	lag = { rarm = 0.03, neck = 0.03 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.06, guard({ root = { 4, -16, 8, -0.4, -0.08, 0 }, neck = { 4, -16, 0 }, larm = { 30, 64, 0 } }) },
		{ 0.16, guard({ root = { 2, -12, 2, -0.35, -0.06, 0 }, neck = { 2, -12, 0 }, larm = { 20, 46, 0 } }) },
		{ 0.42, P.stance },
	},
	events = { { t = 0.05, e = "parry" } },
}

A.dodge = {
	lag = { larm = 0.05, rarm = 0.04, neck = 0.06 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.08, high({ root = { 10, 0, 0, 0, -0.16, 0 } }) },
		{ 0.22, high({ root = { -14, 0, -6, 0, 0.12, -0.3 }, neck = { 6, 0, 4 }, lleg = { 18, 0, 0 }, rleg = { 8, 0, 0 } }) },
		{ 0.36, high({ root = { -4, 0, 0, 0, -0.06, 0 } }) },
		{ 0.52, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.32, -4.2, 0.5, 0, 0, "inout" }, { 0.42, -4.4, 0, 0, 0 } },
}

local function side(sign)
	return {
		lag = { larm = 0.05, rarm = 0.05, neck = 0.06 },
		keys = {
			{ 0, P.stance, "snap" },
			{ 0.08, high({ root = { 6, -6 * sign, 0, 0, -0.14, 0 } }) },
			{ 0.24, high({ root = { 4, 14 * sign, 0, 0, 0.06, 0 }, neck = { 0, -10 * sign, 0 }, lleg = { 0, 10, 0 }, rleg = { 0, 10, 0 } }) },
			{ 0.46, P.stance },
		},
		move = { { 0, 0, 0, 0, 0, "snap" }, { 0.3, 0, 0.3, 3.4 * sign, 0, "inout" }, { 0.38, 0, 0, 3.6 * sign, 0 } },
	}
end
A.stepL = side(-1)
A.stepR = side(1)

A.duck = {
	lag = { neck = 0.04 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.1, high({ root = { 22, 10, 6, 0, -0.62, 0 }, neck = { -18, 0, 0 }, lleg = { 16, 0, 0 }, rleg = { -14, 0, 0 } }) },
		{ 0.24, high({ root = { 20, -10, 6, 0, -0.58, 0 }, neck = { -16, 0, 0 }, lleg = { 14, 0, 0 }, rleg = { -12, 0, 0 } }) },
		{ 0.46, P.stance },
	},
}

A.hop = {
	lag = { larm = 0.05, rarm = 0.05, neck = 0.06 },
	keys = {
		{ 0, P.stance },
		{ 0.1, high({ root = { 14, 0, 0, 0, -0.45, 0 }, lleg = { 12, 0, 0 }, rleg = { -12, 0, 0 } }), "snap" },
		{ 0.3, high({ root = { -6, 0, 0, 0, 0.2, 0 }, lleg = { 40, 0, 0 }, rleg = { 20, 0, 0 } }) },
		{ 0.48, high({ root = { 10, 0, 0, 0, -0.3, 0 } }) },
		{ 0.62, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "linear" }, { 0.1, 0, 0, 0, 0, "out" }, { 0.3, 1.6, 3.4, 0, 0, "inq" }, { 0.48, 3, 0, 0, 0 } },
}

A.taunt = {
	lag = { larm = 0.06, neck = 0.08 },
	keys = {
		{ 0, P.stance },
		{ 0.3, guard({ root = { -6, 0, -6, 0, 0.06, 0 }, rarm = { -24, 50, 0 }, neck = { -10, 8, 0 } }) },
		{ 0.5, guard({ root = { -6, 0, -6, 0, 0.06, 0 }, rarm = { 6, 40, 0 }, neck = { -10, 8, 0 } }) },
		{ 0.7, guard({ root = { -6, 0, -6, 0, 0.06, 0 }, rarm = { -24, 50, 0 }, neck = { -10, 8, 0 } }) },
		{ 0.9, guard({ root = { -6, 0, -6, 0, 0.06, 0 }, rarm = { 6, 40, 0 }, neck = { -10, 8, 0 } }) },
		{ 1.3, P.stance },
	},
}

local function hurt(push, side_, heavy)
	local k = heavy and 1.5 or 1
	return {
		root = { -16 * k, -18 * side_ * k, 22 * side_ * k, 0, -0.28 - 0.08 * k, -0.3 * k },
		neck = { -24 * k, -22 * side_, 26 * side_ * k },
		rarm = { 40 + 10 * side_, 30 + 10 * k, 0 },
		larm = { 34 - 10 * side_, 28 + 10 * k, 0 },
		rleg = { -18 - 6 * side_, 6, 0 },
		lleg = { 20 + 6 * side_, 8, 0 },
	}
end

A.hurtFront = {
	lag = { larm = 0.03, rarm = 0.02, neck = 0.01 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.05, hurt(1, 0) },
		{ 0.16, Moves.add(hurt(1, 0), { root = { 4, 0, 0, 0, 0.02, 0 }, neck = { 8, 0, 0 } }) },
		{ 0.5, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.16, -1.3, 0, 0, 0 } },
}
A.hurtLeft = {
	lag = { larm = 0.03, rarm = 0.02 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.05, hurt(1, -1) },
		{ 0.16, Moves.add(hurt(1, -1), { root = { 4, 4, -6, 0, 0.02, 0 } }) },
		{ 0.52, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.16, -0.9, 0, 0.7, 0 } },
}
A.hurtRight = {
	lag = { larm = 0.03, rarm = 0.02 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.05, hurt(1, 1) },
		{ 0.16, Moves.add(hurt(1, 1), { root = { 4, -4, 6, 0, 0.02, 0 } }) },
		{ 0.52, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.16, -0.9, 0, -0.7, 0 } },
}

local stumble1 = Moves.add(hurt(1, 0, true), { rleg = { -26, 0, 0 }, lleg = { 18, 0, 0 } })
local stumble2 = Moves.add(hurt(1, 0, true), { root = { 10, 0, -10, 0, 0.06, 0 }, rleg = { 14, 0, 0 }, lleg = { -22, 0, 0 }, neck = { 14, 0, 0 } })
A.stagger = {
	lag = { larm = 0.05, rarm = 0.04, neck = 0.03 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.06, hurt(1, 0, true) },
		{ 0.26, stumble1 },
		{ 0.48, stumble2 },
		{ 0.68, Moves.add(P.stance, { root = { 8, 0, 0, 0, -0.08, 0 }, neck = { 6, 0, 0 } }) },
		{ 0.98, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.26, -2.4, 0, 0, 0, "inout" }, { 0.5, -3.4, 0, 0, 0 } },
}

P.lying = {
	root = { -88, 0, -8, 0, -2.42, -0.9 },
	neck = { -6, 0, 18 },
	rarm = { 8, 40, 0 },
	larm = { 12, 30, 10 },
	rleg = { 12, 8, 0 },
	lleg = { 4, 14, 0 },
}

A.knockdown = {
	lag = { larm = 0.05, rarm = 0.04, neck = 0.07, lleg = 0.03 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.08, hurt(1, 0, true) },
		{ 0.3, {
			root = { -48, 0, -10, 0, -1.0, -0.6 },
			neck = { -26, 0, 10 },
			rarm = { 70, 60, -10 },
			larm = { 64, 50, 10 },
			rleg = { 46, 6, 0 },
			lleg = { 30, 12, 0 },
		}, "inq" },
		{ 0.52, Moves.add(P.lying, { root = { 6, 0, 0, 0, 0.18, 0 }, rleg = { 20, 0, 0 }, lleg = { 14, 0, 0 } }), "back" },
		{ 0.72, P.lying },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.3, -2.6, 0.4, 0, 0, "inq" }, { 0.52, -3.6, 0, 0, 0 } },
	events = { { t = 0.52, e = "land" } },
}

A.down = {
	loop = true,
	lag = { neck = 0.3 },
	keys = {
		{ 0, P.lying },
		{ 1.2, Moves.add(P.lying, { root = { 1, 0, 0, 0, 0.03, 0 }, neck = { -3, 0, -6 } }) },
		{ 2.4, P.lying },
	},
}

A.getup = {
	lag = { larm = 0.06, rarm = 0.04, neck = 0.08 },
	keys = {
		{ 0, P.lying },
		{ 0.3, {
			root = { -40, 0, 0, 0, -1.7, -0.4 },
			neck = { 18, 0, 0 },
			rarm = { -10, 20, 0 },
			larm = { -16, 18, 0 },
			rleg = { 84, 6, 0 },
			lleg = { 76, 10, 0 },
		} },
		{ 0.56, {
			root = { 20, 0, -10, 0, -1.25, 0 },
			neck = { 10, 0, 6 },
			rarm = { 20, 10, -10 },
			larm = { 50, -8, 20 },
			rleg = { 88, 4, 0 },
			lleg = { -38, 10, 0 },
		} },
		{ 0.82, Moves.add(P.stance, { root = { 10, 0, 0, 0, -0.18, 0 }, larm = { -16, 0, 0 }, rarm = { -16, 0, 0 } }) },
		{ 1.04, P.stance },
	},
	events = { { t = 0.98, e = "ready" } },
}

A.launched = {
	lag = { larm = 0.05, rarm = 0.04, neck = 0.05, lleg = 0.04 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.07, hurt(1, 0, true) },
		{ 0.36, {
			root = { -70, 0, 0, 0, 0.2, 0 },
			neck = { -20, 0, 10 },
			rarm = { 120, 80, -10 },
			larm = { 110, 70, 10 },
			rleg = { 30, 14, 0 },
			lleg = { 10, 20, 0 },
		}, "inout" },
		{ 0.74, Moves.add(P.lying, { root = { 10, 0, 0, 0, 0.5, 0 } }), "back" },
		{ 0.92, P.lying },
	},
	move = { { 0, 0, 0, 0, 0, "out" }, { 0.36, -3.2, 3.2, 0, 0, "inq" }, { 0.74, -5.2, 0, 0, 0 } },
	events = { { t = 0.74, e = "land" } },
}

A.parried = {
	lag = { larm = 0.04, neck = 0.05 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.07, {
			root = { -16, -6, 30, 0, -0.26, -0.2 },
			neck = { -20, -8, -12 },
			rarm = { 150, 60, -20 },
			larm = { 60, 50, 10 },
			rleg = { -26, 4, 0 },
			lleg = { 14, 8, 0 },
		} },
		{ 0.4, {
			root = { -10, -4, 24, 0, -0.3, -0.2 },
			neck = { -12, -6, -8 },
			rarm = { 120, 50, -20 },
			larm = { 50, 40, 10 },
			rleg = { -16, 4, 0 },
			lleg = { 10, 8, 0 },
		} },
		{ 0.84, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.3, -1.6, 0, 0, 0 } },
}

A.guardbreak = {
	lag = { larm = 0.04, rarm = 0.03, neck = 0.05 },
	keys = {
		{ 0, P.block, "snap" },
		{ 0.08, {
			root = { -22, 0, 6, 0, -0.22, -0.5 },
			neck = { -26, 0, 0 },
			rarm = { 170, 50, -40 },
			larm = { 160, 40, 30 },
			rleg = { -24, 4, 0 },
			lleg = { 6, 8, 0 },
		} },
		{ 0.46, {
			root = { -10, 0, 4, 0, -0.3, -0.5 },
			neck = { -10, 0, 0 },
			rarm = { 120, 44, -30 },
			larm = { 100, 36, 30 },
			rleg = { -20, 4, 0 },
			lleg = { 14, 8, 0 },
		} },
		{ 0.92, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "snap" }, { 0.36, -2.2, 0, 0, 0 } },
}

P.kneel = {
	root = { 18, 0, -4, 0, -1.34, 0.2 },
	neck = { 14, 0, 4 },
	rarm = { 6, 10, 0 },
	larm = { 12, 4, 0 },
	rleg = { 86, 4, 0 },
	lleg = { -10, 6, 0 },
}

A.kneel = {
	loop = true,
	lag = { neck = 0.2, larm = 0.1 },
	keys = {
		{ 0, P.kneel },
		{ 1, Moves.add(P.kneel, { root = { 3, 0, 0, 0, -0.03, 0 }, neck = { 4, 0, 0 } }) },
		{ 2, P.kneel },
	},
}

A.stabbed = {
	lag = { larm = 0.03, rarm = 0.02, neck = 0.03 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.06, {
			root = { 34, 0, 0, 0, -0.5, 0.3 },
			neck = { 26, 0, 0 },
			rarm = { 44, -36, -10 },
			larm = { 40, -38, 10 },
			rleg = { 18, 4, 0 },
			lleg = { -14, 8, 0 },
		} },
		{ 0.36, {
			root = { 40, 0, 0, 0, -0.58, 0.3 },
			neck = { 32, 0, 0 },
			rarm = { 48, -40, -10 },
			larm = { 44, -42, 10 },
			rleg = { 16, 4, 0 },
			lleg = { -12, 8, 0 },
		} },
		{ 0.62, {
			root = { 36, 0, 0, 0, -0.55, 0.3 },
			neck = { 28, 0, 0 },
			rarm = { 46, -38, -10 },
			larm = { 42, -40, 10 },
			rleg = { 16, 4, 0 },
			lleg = { -12, 8, 0 },
		} },
	},
}

A.armcut = {
	lag = { neck = 0.03 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.05, {
			root = { 6, 14, -26, 0, -0.36, 0 },
			neck = { -14, 16, -10 },
			rarm = { 30, 90, 10 },
			larm = { 26, -10, 10 },
			rleg = { 22, 4, 0 },
			lleg = { -24, 8, 0 },
		} },
		{ 0.42, P.stance },
	},
}
A.armcutL = { lag = A.armcut.lag, keys = {
	{ 0, P.stance, "snap" },
	{ 0.05, Moves.mirror(A.armcut.keys[2][2]) },
	{ 0.42, P.stance },
} }

A.shock = {
	keys = (function()
		local keys = { { 0, P.stance, "snap" } }
		local t = 0
		for i = 1, 10 do
			t += 0.045
			local s = (i % 2 == 0) and 1 or -1
			keys[#keys + 1] = { t, Moves.add(hurt(1, 0), {
				root = { 6 * s, 4 * s, 3 * s, 0, 0, 0 },
				neck = { 10 * s, 8 * s, 0 },
				rarm = { 16 * s, 20, 0 },
				larm = { -14 * s, 20, 0 },
			}), "linear" }
		end
		keys[#keys + 1] = { t + 0.32, P.stance }
		return keys
	end)(),
}

A.death = {
	lag = { larm = 0.06, rarm = 0.05, neck = 0.08 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.08, hurt(1, 0, true) },
		{ 0.5, P.kneel },
		{ 0.8, Moves.add(P.kneel, { root = { 6, 0, 0, 0, -0.04, 0 }, neck = { 10, 0, 0 } }), "inq" },
		{ 1.2, {
			root = { 86, 0, 8, 0, -2.5, 0.8 },
			neck = { 4, 0, -24 },
			rarm = { 30, 20, 0 },
			larm = { 160, 30, 0 },
			rleg = { -4, 4, 0 },
			lleg = { -10, 10, 0 },
		}, "back" },
		{ 1.42, {
			root = { 88, 0, 8, 0, -2.54, 0.8 },
			neck = { 2, 0, -24 },
			rarm = { 28, 20, 0 },
			larm = { 158, 30, 0 },
			rleg = { -4, 4, 0 },
			lleg = { -10, 10, 0 },
		} },
	},
	events = { { t = 1.2, e = "land" } },
}

A.respawn = {
	lag = { larm = 0.06, rarm = 0.05, neck = 0.08 },
	keys = {
		{ 0, P.kneel },
		{ 0.4, Moves.add(P.kneel, { root = { -10, 0, 0, 0, 0.3, 0 }, neck = { -20, 0, 0 } }) },
		{ 0.82, P.stance },
	},
	events = { { t = 0.78, e = "ready" } },
}

P.dragged = {
	root = { -55, 4, -10, 0, -1.4, 0 },
	neck = { -20, 10, 14 },
	rarm = { 165, 18, 0 },
	larm = { 30, 50, 0 },
	rleg = { 4, 6, 0 },
	lleg = { 12, 12, 0 },
}

A.grabbed = {
	lag = { larm = 0.06, rarm = 0.03, neck = 0.08, lleg = 0.04 },
	keys = {
		{ 0, P.stance, "snap" },
		{ 0.1, {
			root = { 30, 0, 0, 0, -0.4, 0.6 },
			neck = { -25, 0, 0 },
			rarm = { 80, 70, 0 },
			larm = { 60, 80, 0 },
			rleg = { -20, 8, 0 },
			lleg = { 30, 8, 0 },
		} },
		{ 0.32, {
			root = { -40, 0, 30, 0, -1.0, 0 },
			neck = { -10, 0, 20 },
			rarm = { 150, 30, 0 },
			larm = { 50, 70, 0 },
			rleg = { 40, 8, 0 },
			lleg = { -10, 12, 0 },
		}, "inq" },
		{ 0.5, Moves.add(P.dragged, { root = { -6, 0, 0, 0, -0.15, 0 }, neck = { -14, 0, 0 }, larm = { 16, 10, 0 } }), "back" },
		{ 0.66, P.dragged },
	},
}

A.dragged = {
	loop = true,
	lag = { larm = 0.12, neck = 0.16, lleg = 0.05, rleg = 0.03 },
	keys = {
		{ 0, P.dragged },
		{ 0.2, Moves.add(P.dragged, { root = { -3, 4, 6, 0, 0.06, 0 }, neck = { 6, -6, -14 }, larm = { 12, -10, 0 }, rleg = { 8, 0, 0 }, lleg = { -8, 0, 0 } }) },
		{ 0.4, Moves.add(P.dragged, { root = { 1, 0, 0, 0, -0.02, 0 }, neck = { -2, 0, -6 }, larm = { 4, 4, 0 } }) },
		{ 0.6, Moves.add(P.dragged, { root = { -3, -4, -6, 0, 0.06, 0 }, neck = { 6, 6, 8 }, larm = { 14, -12, 0 }, rleg = { -8, 0, 0 }, lleg = { 8, 0, 0 } }) },
		{ 0.8, P.dragged },
	},
}

A.dragStruggle = {
	lag = { larm = 0.04, neck = 0.06, lleg = 0.03 },
	keys = {
		{ 0, P.dragged, "out" },
		{ 0.14, Moves.add(P.dragged, { root = { 8, -6, -18, 0, 0.1, 0 }, neck = { 30, 0, -14 }, rarm = { 5, -10, 0 }, larm = { 130, -40, 0 }, rleg = { 46, -4, 0 }, lleg = { -14, 0, 0 } }) },
		{ 0.32, Moves.add(P.dragged, { root = { 10, 6, 18, 0, 0.12, 0 }, neck = { 32, 0, 16 }, rarm = { 0, -14, 0 }, larm = { 128, -44, 0 }, rleg = { -10, 0, 0 }, lleg = { 52, -6, 0 } }) },
		{ 0.5, Moves.add(P.dragged, { root = { 6, -4, -12, 0, 0.08, 0 }, neck = { 24, 0, -8 }, larm = { 120, -40, 0 }, rleg = { 50, -4, 0 }, lleg = { -6, 0, 0 } }), "inout" },
		{ 0.9, P.dragged },
	},
}

A.dropped = {
	lag = { larm = 0.05, rarm = 0.05, neck = 0.08 },
	keys = {
		{ 0, P.dragged, "inq" },
		{ 0.18, Moves.add(P.lying, { root = { 4, 0, 0, 0, -0.08, 0 }, neck = { -16, 0, 0 }, rarm = { 40, 20, 0 }, larm = { 16, 24, 0 }, rleg = { 10, 0, 0 } }), "back" },
		{ 0.46, P.lying },
	},
	events = { { t = 0.18, e = "land" } },
}

A.thrown = {
	lag = { larm = 0.05, rarm = 0.04, neck = 0.06, lleg = 0.05, rleg = 0.03 },
	keys = {
		{ 0, P.dragged, "out" },
		{ 0.12, {
			root = { -68, -20, 30, 0, -0.6, 0 },
			neck = { -30, 0, 10 },
			rarm = { 160, 60, 0 },
			larm = { 120, 80, 0 },
			rleg = { -30, 10, 0 },
			lleg = { -10, 16, 0 },
		} },
		{ 0.36, {
			root = { -130, 20, 60, 0, -0.6, 0 },
			neck = { -20, 10, -10 },
			rarm = { 40, 90, 0 },
			larm = { 170, 20, 0 },
			rleg = { 50, 30, 0 },
			lleg = { -20, 10, 0 },
		} },
		{ 0.52, {
			root = { -100, 6, 20, 0, -1.4, -0.4 },
			neck = { 10, 0, 0 },
			rarm = { 120, 50, 0 },
			larm = { 110, 60, 0 },
			rleg = { 30, 8, 0 },
			lleg = { 10, 12, 0 },
		}, "inq" },
		{ 0.62, Moves.add(P.lying, { root = { 4, 0, 0, 0, -0.1, 0 }, neck = { -18, 0, 0 }, rarm = { 30, 10, 0 }, rleg = { 24, 0, 0 }, lleg = { 18, 0, 0 } }), "back" },
		{ 0.86, P.lying },
	},
	events = { { t = 0.62, e = "land" } },
}

A.breakFree = {
	lag = { larm = 0.05, rarm = 0.04, neck = 0.06 },
	keys = {
		{ 0, P.dragged, "out" },
		{ 0.15, Moves.add(P.dragged, { root = { 12, 0, -20, 0, 0.1, 0 }, neck = { 30, 0, 0 }, rarm = { 5, -16, 0 }, larm = { 130, -48, 0 }, rleg = { 56, -4, 0 } }) },
		{ 0.35, {
			root = { -40, 30, 60, 0.5, -1.5, 0 },
			neck = { 10, 10, 20 },
			rarm = { 90, 30, 0 },
			larm = { 80, 40, 0 },
			rleg = { 60, 10, 0 },
			lleg = { 20, 14, 0 },
		} },
		{ 0.6, {
			root = { 20, 0, 20, 0, -1.2, 0 },
			neck = { 10, 0, 6 },
			rarm = { 20, 10, -10 },
			larm = { 50, -8, 20 },
			rleg = { 85, 4, 0 },
			lleg = { -40, 10, 0 },
		} },
		{ 0.82, Moves.add(P.stance, { root = { 10, 0, 0, 0, -0.18, 0 }, larm = { -16, 0, 0 }, rarm = { -16, 0, 0 } }) },
		{ 0.98, P.stance },
	},
	move = { { 0, 0, 0, 0, 0, "out" }, { 0.35, 1.3, 0, 0.5, 40, "inout" }, { 0.82, 2.4, 0, 0.6, 180 } },
	events = { { t = 0.9, e = "ready" } },
}

P.blade = {
	root = { 3, 0, 0, 0, -0.05, 0 },
	neck = { -2, 0, 0 },
	rarm = { 24, 6, 0 },
	larm = { 6, 6, 0 },
	rleg = { 3, 2, 0 },
	lleg = { -3, 2, 0 },
}
P.dragHold = {
	root = { 14, 0, -10, 0, -0.18, 0 },
	neck = { -6, 0, 8 },
	rarm = { 20, 10, 0 },
	larm = { -25, 14, 0 },
	rleg = { 6, 2, 0 },
	lleg = { -4, 2, 0 },
}
Moves.HOLD_JOINTS = { larm = 1, root = 0.6, neck = 0.5 }

A.dragGrab = {
	lag = { larm = 0.03, rarm = 0.06, neck = 0.06 },
	keys = {
		{ 0, P.blade, "out" },
		{ 0.15, {
			root = { 26, 0, 6, 0, -0.45, 0.3 },
			neck = { 10, 0, 0 },
			rarm = { -24, 18, 0 },
			larm = { 74, 8, 0 },
			rleg = { 34, 4, 0 },
			lleg = { -22, 6, 0 },
		} },
		{ 0.38, {
			root = { 12, 0, -30, 0, -0.3, 0 },
			neck = { -4, 0, 20 },
			rarm = { 10, 20, 0 },
			larm = { 10, 20, 0 },
			rleg = { 10, 6, 0 },
			lleg = { 20, 6, 0 },
		}, "inout" },
		{ 0.62, P.dragHold },
	},
	move = { { 0, 0, 0, 0, 0, "out" }, { 0.16, 0.5, 0, 0, 0, "inout" }, { 0.58, 0.5, 0, 0, -180 } },
	events = { { t = 0.16, e = "grip" } },
}

A.dragWalk = {
	loop = true,
	lag = { larm = 0.1, rarm = 0.06, neck = 0.12 },
	keys = {
		{ 0, Moves.add(P.dragHold, { rleg = { 26, 0, 0 }, lleg = { -26, 0, 0 }, rarm = { -16, 0, 0 } }) },
		{ 0.4, Moves.add(P.dragHold, { root = { 2, 0, 4, 0, -0.08, 0 }, rleg = { -26, 0, 0 }, lleg = { 26, 0, 0 }, rarm = { 14, 0, 0 }, larm = { 4, 0, 0 } }) },
		{ 0.8, Moves.add(P.dragHold, { rleg = { 26, 0, 0 }, lleg = { -26, 0, 0 }, rarm = { -16, 0, 0 } }) },
	},
}

A.dragThrow = {
	lag = { larm = 0.02, rarm = 0.06, neck = 0.07 },
	keys = {
		{ 0, P.dragHold },
		{ 0.14, {
			root = { 18, 0, 30, 0, -0.42, 0 },
			neck = { -6, 0, -20 },
			rarm = { 30, 30, 0 },
			larm = { -66, 30, 0 },
			rleg = { 20, 10, 0 },
			lleg = { -24, 10, 0 },
		}, "inq" },
		{ 0.3, {
			root = { -6, 0, -36, 0, -0.3, 0.2 },
			neck = { 4, 0, 16 },
			rarm = { -30, 20, 0 },
			larm = { 100, 46, 0 },
			rleg = { -20, 12, 0 },
			lleg = { 30, 14, 0 },
		}, "out" },
		{ 0.46, {
			root = { 12, 0, -20, 0, -0.34, 0.2 },
			neck = { 6, 0, 10 },
			rarm = { 10, 16, 0 },
			larm = { 60, 14, 0 },
			rleg = { -4, 6, 0 },
			lleg = { 16, 8, 0 },
		} },
		{ 0.66, P.blade },
	},
	move = { { 0, 0, 0, 0, 0, "inout" }, { 0.1, 0, 0, 0, 20, "inq" }, { 0.3, 0.4, 0, 0, -150, "out" }, { 0.5, 0.6, 0, 0, -180 } },
	events = { { t = 0.28, e = "release" } },
}

A.dragDrop = {
	lag = { larm = 0.05, neck = 0.06 },
	keys = {
		{ 0, P.dragHold, "out" },
		{ 0.14, Moves.add(P.dragHold, { larm = { 16, 10, 0 }, root = { -6, 0, 6, 0, 0.06, 0 } }) },
		{ 0.34, P.blade },
	},
}

A.gripLost = {
	lag = { larm = 0.03, neck = 0.05 },
	keys = {
		{ 0, P.dragHold, "snap" },
		{ 0.1, {
			root = { -14, 0, -20, 0, -0.24, -0.2 },
			neck = { -16, 0, 14 },
			rarm = { 40, 30, 0 },
			larm = { -70, 34, 0 },
			rleg = { -16, 6, 0 },
			lleg = { 20, 6, 0 },
		} },
		{ 0.34, Moves.add(P.blade, { root = { -6, 0, -8, 0, -0.1, 0 }, larm = { 10, 20, 0 } }), "inout" },
		{ 0.6, P.blade },
	},
	move = { { 0, 0, 0, 0, 0, "out" }, { 0.3, -1.2, 0, 0, 0 } },
}

Moves.DRAG = { hand = Vector3.new(-1.7, -0.73, 1.03), length = 1.5, turn = 12, grabTurn = 14, flip = 0.12, yank = 0.5, walk = 0.6, reach = 6.5, struggleEvery = 2.2, breakAfter = 7, throw = 11, flight = 0.62, arc = 3.5 }

function Moves.dragPlace(prevCF, anchor, dt, turnRate, length)
	local D = Moves.DRAG
	local pos = prevCF.Position
	local rel = Vector3.new(pos.X - anchor.X, 0, pos.Z - anchor.Z)
	local dir = rel.Magnitude > 1e-3 and rel.Unit or prevCF.LookVector
	local L = length or D.length
	local look = prevCF.LookVector
	local curYaw = math.atan2(-look.X, -look.Z)
	local want = math.atan2(-dir.X, -dir.Z)
	local diff = (want - curYaw + math.pi) % (2 * math.pi) - math.pi
	local yaw = curYaw + diff * (1 - math.exp(-(turnRate or D.turn) * dt))
	return CFrame.new(anchor.X + dir.X * L, pos.Y, anchor.Z + dir.Z * L) * CFrame.Angles(0, yaw, 0)
end

Moves.ATTACKS = { "jab", "cross", "hook", "uppercut", "frontKick", "roundhouse", "dashPunch" }
Moves.HURTS = { front = "hurtFront", left = "hurtLeft", right = "hurtRight" }
Moves.LOCO = { "walkF", "walkB", "strafeL", "strafeR" }

function Moves.get(name)
	return A[name]
end

function Moves.hitEvents(name)
	local anim = A[name]
	local out = {}
	for _, ev in ipairs(anim and anim.events or {}) do
		if ev.e == "hit" then
			out[#out + 1] = ev
		end
	end
	return out
end

function Moves.locomotion(phase, vf, vs, idleT)
	local speed = math.sqrt(vf * vf + vs * vs)
	local still = Moves.sample(A.stance, idleT or 0)
	if speed < 0.2 then
		return still
	end
	local t = (phase % 1) * Moves.CYCLE
	local wf, wb, wl, wr = math.max(vf, 0), math.max(-vf, 0), math.max(-vs, 0), math.max(vs, 0)
	local sum = wf + wb + wl + wr
	local pose = Moves.copy(nil)
	local list = { { A.walkF, wf }, { A.walkB, wb }, { A.strafeL, wl }, { A.strafeR, wr } }
	local first = true
	local acc = 0
	for _, item in ipairs(list) do
		local w = item[2] / sum
		if w > 0.001 then
			local sp = Moves.sample(item[1], t)
			if first then
				pose = sp
				acc = w
				first = false
			else
				acc += w
				pose = Moves.lerp(pose, sp, w / acc)
			end
		end
	end
	return Moves.lerp(still, pose, math.clamp(speed / 4, 0, 1))
end

function Moves.look(pose, yaw, pitch, weight)
	local out = Moves.copy(pose)
	weight = weight or 1
	yaw = math.clamp(yaw or 0, -70, 70) * weight
	pitch = math.clamp(pitch or 0, -35, 35) * weight
	out.neck[3] += yaw * 0.7
	out.neck[1] += pitch * 0.7
	out.root[3] += yaw * 0.3
	out.root[1] += pitch * 0.15
	return out
end

function Moves.player()
	local P_ = { name = nil, anim = nil, t = 0, speed = 1, mirror = false, fade = 0, fadeT = 0, from = nil, last = nil, done = false }
	function P_.play(name, opts)
		local anim = A[name]
		if not anim then
			return false
		end
		opts = opts or {}
		P_.from = P_.last
		P_.fade = opts.fade or Moves.FADE
		P_.fadeT = 0
		P_.name, P_.anim = name, anim
		P_.t = opts.at or 0
		P_.speed = opts.speed or 1
		P_.mirror = opts.mirror == true
		P_.done = false
		return true
	end
	function P_.hold(pose, fade)
		P_.from = P_.last
		P_.fade = fade or Moves.FADE
		P_.fadeT = 0
		P_.name, P_.anim = nil, nil
		P_.held = pose
		P_.done = false
	end
	function P_.step(dt, override)
		local events, moved = {}, { 0, 0, 0, 0 }
		local anim = P_.anim
		local pose
		if not anim then
			pose = override or P_.held or P_.last or Moves.copy(nil)
		else
			local t0 = P_.t
			local t1 = t0 + dt * P_.speed
			local len = Moves.length(anim)
			if not anim.loop and t1 >= len then
				t1 = len
				P_.done = true
			end
			for _, ev in ipairs(anim.events or {}) do
				if (ev.t > t0 and ev.t <= t1) or (t0 == 0 and ev.t == 0 and dt > 0) then
					events[#events + 1] = ev
				end
			end
			if anim.move then
				local a1, b1, c1, d1 = Moves.motion(anim, math.min(t0, len))
				local a2, b2, c2, d2 = Moves.motion(anim, math.min(t1, len))
				moved = { a2 - a1, b2 - b1, c2 - c1, d2 - d1 }
				if P_.mirror then
					moved[3], moved[4] = -moved[3], -moved[4]
				end
			end
			P_.t = t1
			pose = Moves.sample(anim, t1)
			if P_.mirror then
				pose = Moves.mirror(pose)
			end
		end
		if P_.from and P_.fadeT < P_.fade then
			P_.fadeT += dt
			pose = Moves.lerp(P_.from, pose, Moves.ease("inout", P_.fadeT / math.max(P_.fade, 1e-3)))
		end
		P_.last = pose
		return pose, events, moved
	end
	return P_
end

return Moves
