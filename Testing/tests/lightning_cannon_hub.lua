local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local makeApi = loadmodule("Testing/mocks/fake_fd.lua").make
local henv = Runner.boot({ seconds = 6 })
local core, hub = henv.core, henv.hub
local genv = henv.genv
for _, name in ipairs({ "RunService", "Players", "Debris", "TweenService", "SoundService", "UserInputService", "StarterGui", "CoreGui", "Lighting", "ReplicatedStorage", "HttpService", "ContextActionService", "GuiService", "TeleportService" }) do
	pcall(function()
		local svc = game:GetService(name)
		if svc.Parent ~= game then svc.Parent = game end
	end)
end
local function Sig()
	local sg = { list = {} }
	function sg:Connect(f)
		local c = { on = true }
		function c.Disconnect() c.on = false end
		self.list[#self.list + 1] = { f = f, c = c }
		return c
	end
	sg.connect = sg.Connect
	return sg
end
local mouse = { Hit = CFrame.new(5, 0, -20), Button1Down = Sig(), Button1Up = Sig(), KeyDown = Sig(), KeyUp = Sig(), Move = Sig() }
rawset(rawget(game:GetService("Players").LocalPlayer, "_p"), "GetMouse", function() return mouse end)
local terrain = Instance.new("Part")
terrain.Name = "Terrain"
terrain.Parent = workspace
local on, api = false, nil
local function has(a, b) return b == "" or string.find(a, b, 1, true) ~= nil end
local lib = {
	reanimate = function()
		on = true
		api = makeApi()
		api.hat("LC-Gun 1", "97638566524944", "128238174721913")
		api.hat("LC-Gun 2", "118424096643898", "128238174721913")
		function api.getPartFromMesh(m, t, bl)
			m, t = tostring(m or ""), tostring(t or "")
			for e in pairs(api.cframes) do
				if type(e) == "table" and rawget(e, "m") and not (bl and table.find(bl, e)) and has(rawget(e, "m"), m) and has(rawget(e, "t") or "", t) then return e end
			end
			local e = { m = m, t = t }
			api.cframes[e] = CFrame.new()
			api.joints[#api.joints + 1] = { Name = "AccessoryWeld", Part0 = e, Part1 = api.V.Head, C0 = CFrame.new(), C1 = CFrame.new() }
			return e
		end
		function api.refreshjoints() end
		function api.getCamCF() return workspace.CurrentCamera.CFrame end
		function api.predictionfling() end
		return api
	end,
	stopreanimate = function() on = false end,
	isReanimated = function() return on end,
}
genv.GenesisFDless = lib
_G.GenesisFDless = lib
genv.AtsukoHatFd = lib
local read = 0
genv.AtsukoHubRead = function()
	read += 1
	return nil
end
T.section("lightning_cannon_hub: started from the hub, the Align button finds it")
local entry = hub.Repo.byPath["Scripts/Hat/LightningCannon.lua"]
T.ok(entry ~= nil, "the cannon is in the Hat list")
local said = {}
hub.Bus.on("notify", function(title, text)
	said[#said + 1] = tostring(title) .. "|" .. tostring(text)
end)
hub.Runner.run(entry)
henv.run(4)
T.eq(read, 0, "it uses the FDless the hub handed it")
T.eq(on, true, "it reanimated")
local A = core.Align
T.ok(A ~= nil and A.api() ~= nil, "the Align button has something to line up")
T.same(A.api().tabs, { "Gun" }, "the whole gun")
local errs = {}
for _, item in ipairs(hub.Log.items) do
	if item.kind == "error" and string.find(tostring(item.src), "Lightning", 1, true) then
		errs[#errs + 1] = tostring(item.msg)
	end
end
T.eq(#errs, 0, "it started without an error: " .. tostring(errs[1]))
on = false
hub.Runner.stop(entry.path)
henv.run(2)
T.eq(genv.AtsukoAlign, nil, "stopping it lets the Align window go")
genv.GenesisFDless = nil
_G.GenesisFDless = nil
genv.AtsukoHatFd = nil
genv.AtsukoHubRead = nil

T.section("lightning_cannon_hub: the only start pop-up is Reanimate loaded")
do
	local mine = {}
	for _, t in ipairs(said) do
		if string.find(t, "Lightning Cannon|", 1, true) == 1 then
			mine[#mine + 1] = t
		end
	end
	T.ok(table.find(mine, "Lightning Cannon|Reanimate loaded") ~= nil, "the hub says Reanimate loaded: " .. table.concat(said, " / "))
	T.eq(#mine, 2, "and nothing else but the stop: " .. table.concat(mine, " / "))
	T.eq(mine[2], "Lightning Cannon|Stopped")
end

T.section("lightning_cannon_hub: a quiet script makes no pop-ups at all")
do
	henv.run(2)
	local dummy = hub.Repo.byPath["Scripts/Hat/Dummy.lua"]
	T.ok(dummy ~= nil and dummy.quiet == true, "the Dummy is marked quiet in the manifest")
	said = {}
	entry.quiet = true
	on = false
	genv.GenesisFDless = lib
	_G.GenesisFDless = lib
	genv.AtsukoHatFd = lib
	hub.Runner.run(entry)
	henv.run(3)
	T.eq(on, true, "it still starts")
	on = false
	hub.Runner.stop(entry.path)
	henv.run(1)
	local mine = {}
	for _, t in ipairs(said) do
		if string.find(t, "Lightning Cannon|", 1, true) == 1 then
			mine[#mine + 1] = t
		end
	end
	T.eq(#mine, 0, "no start or stop pop-up: " .. table.concat(mine, " / "))
	entry.quiet = nil
end
