local World = loadmodule("Testing/mocks/rbx_world.lua")
local env = World.install({})
CFrame = loadmodule("Testing/mocks/cframe_math.lua").make(Vector3)
local makeApi = loadmodule("Testing/mocks/fake_fd.lua").make
local src = readsource("Scripts/Hat/LightningCannon.lua")
for _, name in ipairs({ "RunService", "Players", "Debris", "TweenService", "SoundService", "UserInputService", "StarterGui", "CoreGui", "Lighting", "ReplicatedStorage", "HttpService", "ContextActionService", "GuiService", "TeleportService", "CorePackages", "Teams" }) do
	pcall(function()
		local svc = game:GetService(name)
		if svc.Parent ~= game then
			svc.Parent = game
		end
	end)
end

local terrain = Instance.new("Part")
terrain.Name = "Terrain"
terrain.Anchored = true
local partMethods = rawget(terrain, "_cm")
if partMethods and partMethods.BreakJoints == nil then
	partMethods.BreakJoints = function() end
end
terrain.Parent = workspace

local function Sig()
	local s = { list = {} }
	function s:Connect(f)
		local c = { on = true }
		function c.Disconnect()
			c.on = false
		end
		self.list[#self.list + 1] = { f = f, c = c }
		return c
	end
	s.connect = s.Connect
	function s:Fire(...)
		for _, item in ipairs(self.list) do
			if item.c.on then
				task.spawn(item.f, ...)
			end
		end
	end
	return s
end
local mouse = { Hit = CFrame.new(5, 0, -20), Target = nil, Button1Down = Sig(), Button1Up = Sig(), KeyDown = Sig(), KeyUp = Sig(), Move = Sig() }
local lp = game:GetService("Players").LocalPlayer
rawget(lp, "_p").GetMouse = function()
	return mouse
end

local api, on = nil, false
local gun1, gun2
local function has(a, b)
	return b == "" or string.find(a, b, 1, true) ~= nil
end
local ourFd = {
	AtsukoFDless = true,
	reanimate = function()
		on = true
		api = makeApi()
		gun1 = api.hat("LC-Gun 1", "97638566524944", "128238174721913")
		gun2 = api.hat("LC-Gun 2", "118424096643898", "128238174721913")
		api.held = {}
		function api.getPartFromMesh(m, t, blacklist)
			m, t = tostring(m or ""), tostring(t or "")
			for e in pairs(api.cframes) do
				if type(e) == "table" and rawget(e, "m") and not (blacklist and table.find(blacklist, e)) and has(rawget(e, "m"), m) and has(rawget(e, "t") or "", t) then
					return e
				end
			end
			local e = { m = m, t = t }
			api.cframes[e] = CFrame.new()
			api.joints[#api.joints + 1] = { Name = "AccessoryWeld", Part0 = e, Part1 = api.V.Head, C0 = CFrame.new(), C1 = CFrame.new() }
			return e
		end
		function api.refreshjoints() end
		function api.getCamCF()
			return workspace.CurrentCamera.CFrame
		end
		function api.predictionfling() end
		return api
	end,
	stopreanimate = function()
		on = false
	end,
	isReanimated = function()
		return on
	end,
}
_G.GenesisFDless = ourFd
local genv = env.genv
local toasts = {}
genv.AtsukoNotify = function(title, text, kind)
	toasts[#toasts + 1] = tostring(title) .. "|" .. tostring(text) .. "|" .. tostring(kind)
end

local function frames(n)
	for _ = 1, n do
		if api and api.modes.default then
			api.modes.default.idle()
		end
		env.frame()
	end
end

local function guis()
	local found = {}
	for _, root in ipairs({ game:GetService("CoreGui"), lp:FindFirstChildOfClass("PlayerGui") }) do
		if root then
			for _, d in ipairs(root:GetDescendants()) do
				local ok, text = pcall(function()
					return d.Text
				end)
				if ok and type(text) == "string" and (string.find(text, "Genesis FE", 1, true) or string.find(text, "discord.gg", 1, true)) then
					found[#found + 1] = text
				end
			end
		end
	end
	return found
end

T.section("lightning_cannon_run: it starts straight on the reanimate, no launcher")
local ended = nil
do
	local fn, cerr = loadstring(src, "=LightningCannon")
	T.ok(fn ~= nil, "the shipped script compiles: " .. tostring(cerr))
	task.spawn(function()
		local ok, e = pcall(fn)
		ended = { ok, e }
	end)
	env.run(2)
	T.eq(ended, nil, "it keeps running")
	T.ok(api ~= nil and api.modes.default ~= nil, "it reanimated by itself, nothing to press")
	frames(20)
	T.eq(#guis(), 0, "there's no Genesis launcher or Discord panel")
	T.ok(string.find(table.concat(toasts, "\n"), "Lightning Cannon|Lightning Cannon by Genesis FE, on FDless by MyWorld & rqz|info", 1, true) ~= nil, "it credits Genesis FE when it starts")
end

T.section("lightning_cannon_run: LC Gun 1 and 2 join like the original cannon")
do
	local a, b = api.cframes[gun1], api.cframes[gun2]
	T.ok(typeof(a) == "CFrame" and typeof(b) == "CFrame", "both LC guns are placed")
	local arm = api.cframes[api.getPart("Right Arm")]
	T.ok((a.Position - arm.Position).Magnitude < 12 and (b.Position - arm.Position).Magnitude < 6, "on your right arm")
	local rel = b:Inverse() * a
	local c1g1 = CFrame.new(4.51, 1.525, 0.1, 0, -1, 0, 0, 0, 1, -1, 0, 0)
	local c1g2 = CFrame.new(-0.5, -1.3, -0.1, 0, -1, 0, 0, 0, -1, 1, 0, 0)
	local want = c1g2 * c1g1:Inverse()
	T.ok((rel.Position - want.Position).Magnitude < 0.02, "the two halves sit together the way the hub joins them: " .. tostring(rel.Position))
	T.ok(rel.LookVector:Dot(want.LookVector) > 0.9999 and rel.UpVector:Dot(want.UpVector) > 0.9999, "and face the same way")
	local M = genv.AtsukoLightningCannon
	T.ok(M ~= nil, "the cannon is published for the hub")
	T.eq(genv.AtsukoAlign, M.AL, "the hub's Align window can line the guns up")
	T.eq(M.AL.found(), "LC Gun 1: found   |   LC Gun 2: found")
	T.same(M.AL.tabs, { "Gun" }, "one tab for the whole gun")
	T.eq(select(3, M.AL.hat(1)), "LC Gun 1 + 2")
	local function pair()
		local p, q = api.cframes[gun1], api.cframes[gun2]
		return p, q, q:Inverse() * p
	end
	local function same(x, y)
		return (x.Position - y.Position).Magnitude < 0.01 and x.LookVector:Dot(y.LookVector) > 0.9999 and x.UpVector:Dot(y.UpVector) > 0.9999
	end
	local p0, q0, r0 = pair()
	M.AL.set(1, 2, 0.5)
	frames(3)
	local p1, q1, r1 = pair()
	local dp, dq = p1.Position - p0.Position, q1.Position - q0.Position
	T.ok(math.abs(dp.Magnitude - 0.5) < 0.01, "moving the gun moves it right away: " .. dp.Magnitude)
	T.ok((dp - dq).Magnitude < 0.01, "both halves move together")
	T.ok(same(r0, r1), "and stay joined")
	M.AL.reset(1)
	frames(3)
	local p2 = pair()
	T.ok(same(p2, p0), "reset puts it back")
	local before = M.AL.get(1)
	M.AL.set(1, 5, before[5] + 180)
	frames(3)
	local p3, _, r3 = pair()
	T.ok(not same(p3, p0), "the Flip button turns the whole gun around")
	T.ok(same(r3, r0), "still in one piece")
	M.AL.reset(1)
	T.ok(type(M.AL.optList) == "table" and type(M.AL.opts()) == "table", "the extra flips show in the Align window")
	M.AL.setOpt("upside")
	frames(3)
	local p4, _, r4 = pair()
	T.eq(M.AL.get(1)[6], -180, "Flip upside down turns it 180")
	T.ok(not same(p4, p0) and same(r4, r0), "and flips the whole gun in one piece")
	M.AL.setOpt("upside")
	frames(3)
	T.ok(same((pair()), p0), "twice is back to normal")
	M.AL.setOpt("ends")
	frames(3)
	local p5, _, r5 = pair()
	T.eq(M.AL.get(1)[4], -180, "Flip end to end turns it 180 the other way")
	T.ok(not same(p5, p0) and same(r5, r0), "in one piece too")
	M.AL.reset(1)
	frames(3)
	T.ok(same((pair()), p0))
	T.eq(ended, nil, "nothing broke the main loop")
end

T.section("lightning_cannon_run: stopping the reanimation ends it")
do
	on = false
	env.run(1.5)
	T.ok(ended ~= nil and ended[1] == true, "the main loop ends on its own: " .. tostring(ended and ended[2]))
	T.eq(genv.AtsukoAlign, nil, "the Align window lets go")
end

T.section("lightning_cannon_run: the FDless the hub hands it counts as ours, even from an older hub")
do
	local plain = {}
	for k, v in pairs(ourFd) do
		if k ~= "AtsukoFDless" then
			plain[k] = v
		end
	end
	_G.GenesisFDless = plain
	genv.GenesisFDless = plain
	genv.AtsukoHatFd = plain
	local asked = 0
	genv.AtsukoHubRead = function()
		asked += 1
		return nil
	end
	ended = nil
	api = nil
	task.spawn(function()
		local ok, e = pcall(loadstring(src, "=LightningCannon"))
		ended = { ok, e }
	end)
	env.run(2)
	T.eq(asked, 0, "it doesn't load a second FDless")
	T.ok(api ~= nil, "it runs on the hub's one")
	T.eq(genv.AtsukoAlign, genv.AtsukoLightningCannon.AL, "and the Align window finds it")
	on = false
	env.run(1.5)
	T.ok(ended ~= nil and ended[1] == true, "it ends cleanly")
	genv.AtsukoHatFd = nil
	genv.AtsukoHubRead = nil
end

T.section("lightning_cannon_run: it never runs on someone else's FDless")
do
	local theirsUsed, theirsStopped = 0, 0
	local theirOn = true
	local theirs = {
		reanimate = function()
			theirsUsed += 1
			return nil
		end,
		stopreanimate = function()
			theirsStopped += 1
			theirOn = false
		end,
		isReanimated = function()
			return theirOn
		end,
	}
	_G.GenesisFDless = theirs
	genv.GenesisFDless = theirs
	local asked = {}
	_G.__LcOurFd = ourFd
	genv.AtsukoHubRead = function(path)
		asked[#asked + 1] = path
		if path == "Reanimation/Hat/FDless.lua" then
			return "if _G.GenesisFDless then\n\treturn _G.GenesisFDless\nend\nlocal lib = {}\nfor k, v in pairs(_G.__LcOurFd) do\n\tif k ~= \"AtsukoFDless\" then\n\t\tlib[k] = v\n\tend\nend\n_G.GenesisFDless = lib\nreturn lib\n" .. string.rep("--\n", 120)
		end
		return nil
	end
	ended = nil
	api = nil
	task.spawn(function()
		local ok, e = pcall(loadstring(src, "=LightningCannon"))
		ended = { ok, e }
	end)
	env.run(2)
	T.eq(theirsUsed, 0, "the Genesis FDless that was sitting there is never used")
	T.eq(theirsStopped, 1, "it gets stopped first")
	T.eq(asked[1], "Reanimation/Hat/FDless.lua", "the hub's own FDless file is loaded instead")
	T.ok(api ~= nil, "and the cannon runs on it")
	T.eq(rawget(_G.GenesisFDless, "AtsukoFDless"), true, "ours takes the slot, marked as the hub's")
	on = false
	env.run(1.5)
	T.ok(ended ~= nil and ended[1] == true, "and it ends cleanly")
	_G.GenesisFDless = nil
	genv.GenesisFDless = nil
	genv.AtsukoHubRead = nil
	_G.__LcOurFd = nil
end
