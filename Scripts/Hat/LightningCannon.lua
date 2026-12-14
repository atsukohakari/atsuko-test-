local genv = (typeof(getgenv) == "function" and getgenv()) or _G
local TITLE = "Lightning Cannon"
if type(genv.AtsukoNotify) == "function" then
	pcall(genv.AtsukoNotify, TITLE, "Lightning Cannon by Genesis FE, on FDless by MyWorld & rqz", "info", 5)
end
local function usable(x)
	return type(x) == "table" and type(x.reanimate) == "function" and type(x.stopreanimate) == "function"
end
local function slots()
	local list = { _G }
	if genv ~= _G then
		list[2] = genv
	end
	return list
end
local function launchedOnHubFdless()
	local h = AtsukoHub
	local r = type(h) == "table" and rawget(h, "Reanim") or nil
	return type(r) == "table" and rawget(r, "Provider") == "fdless"
end
local function ours(x)
	if not usable(x) then
		return false
	end
	if rawget(x, "AtsukoFDless") == true then
		return true
	end
	for _, t in ipairs(slots()) do
		if rawget(t, "AtsukoHatFd") == x then
			return true
		end
	end
	return launchedOnHubFdless()
end
local function readSlot()
	for _, t in ipairs(slots()) do
		local v = rawget(t, "GenesisFDless")
		if v ~= nil then
			return v
		end
	end
	return nil
end
local function putSlot(v)
	for _, t in ipairs(slots()) do
		pcall(function()
			t.GenesisFDless = v
		end)
	end
end
local function hubLib()
	local FDL = readSlot()
	if ours(FDL) then
		return FDL
	end
	if usable(FDL) then
		local okOn, on = pcall(function()
			return type(FDL.isReanimated) == "function" and FDL.isReanimated()
		end)
		if okOn and on then
			pcall(FDL.stopreanimate)
			local t0 = os.clock()
			while os.clock() - t0 < 4 do
				local okS, still = pcall(FDL.isReanimated)
				if not (okS and still) then
					break
				end
				task.wait(0.1)
			end
		end
	end
	local base = type(genv.AtsukoHubRaw) == "string" and genv.AtsukoHubRaw or "https://raw.githubusercontent.com/atsukohakari/atsuko-test-/main/"
	local ok, got = pcall(function()
		if type(genv.AtsukoHubRead) == "function" then
			local body = genv.AtsukoHubRead("Reanimation/Hat/FDless.lua")
			if body or genv.AtsukoHubLocal then
				return body
			end
		end
		return game:HttpGet(base .. "Reanimation/Hat/FDless.lua")
	end)
	local fn = ok and type(got) == "string" and #got > 200 and loadstring(got, "=FDless")
	if not fn then
		error("couldn't load the hub's FDless for the " .. TITLE, 0)
	end
	putSlot(nil)
	local ok2, lib = pcall(fn)
	if not (ok2 and usable(lib)) then
		lib = readSlot()
	end
	if not usable(lib) then
		putSlot(nil)
		error("the hub's FDless didn't start for the " .. TITLE, 0)
	end
	pcall(function()
		lib.AtsukoFDless = true
	end)
	putSlot(lib)
	return lib
end
local lib = hubLib()
local reanimate = lib.reanimate
local stopreanimate = lib.stopreanimate
local isReanimated = lib.isReanimated or function()
	return false
end
local gp = lib.gp or function(parent, name, class)
	for _, c in ipairs(parent:GetChildren()) do
		if c.Name == name and c:IsA(class) then
			return c
		end
	end
	return nil
end
local rs = lib.rs or function()
	local out = {}
	for i = 1, math.random(8, 14) do
		out[i] = string.char(math.random(97, 122))
	end
	return table.concat(out)
end
local insSet = lib.insSet or function(i, k, v)
	i[k] = v
end
local insGet = lib.insGet or function(i, k)
	return i[k]
end
local cfMul = lib.cfMul or function(a, b)
	return a * b
end
local mouse = lib.mouse or game:GetService("Players").LocalPlayer:GetMouse()
local LC_GUN_1 = CFrame.new(-0.3, -2.75, 0.1, -1, 0, 0, 0, 1, 0, 0, 0, -1):Inverse()
local LC_GUN_2 = CFrame.new(0, -2.3, 0.1, -1, 0, 0, 0, -1, 0, 0, 0, 1):Inverse()
local M = { handles = {} }
do
	local HS = game:GetService("HttpService")
	local FILE = "LightningCannonAlign.json"
	local KEYS = { "gun" }
	local VAL = { { 0, 0, 0, 0, 0, 0 } }
	local GRIP = CFrame.new(0, -1, 0)
	M.GUN = CFrame.identity
	local function rebuild(i)
		local x = VAL[i]
		M.GUN = GRIP * CFrame.new(x[1], x[2], x[3]) * CFrame.Angles(math.rad(x[4]), math.rad(x[5]), math.rad(x[6])) * GRIP:Inverse()
	end
	local function loadAlign()
		if not (isfile and readfile) then
			return false, "your executor can't read files"
		end
		local ok, has = pcall(isfile, FILE)
		if not ok or not has then
			return false, "no saved alignment yet"
		end
		local ok2, data = pcall(function()
			return HS:JSONDecode(readfile(FILE))
		end)
		if not ok2 or type(data) ~= "table" then
			return false, FILE .. " is damaged"
		end
		for i, k in ipairs(KEYS) do
			local t = data[k]
			if type(t) == "table" then
				for n = 1, 6 do
					local x = tonumber(t[n])
					if x and x == x and math.abs(x) < 1e5 then
						VAL[i][n] = x
					end
				end
			end
			rebuild(i)
		end
		return true
	end
	local function saveAlign()
		if not writefile then
			return false, "your executor can't save files"
		end
		local ok, e = pcall(writefile, FILE, HS:JSONEncode({ gun = VAL[1] }))
		if not ok then
			return false, tostring(e)
		end
		return true
	end
	loadAlign()
	local watchers = {}
	local function fire(what)
		for _, f in ipairs(table.clone(watchers)) do
			pcall(f, what)
		end
	end
	local AL = { version = 1, title = TITLE, tabs = { "Gun" }, file = FILE, dirty = false, open = false, marker = false, hint = "Moves and turns the whole cannon, both LC guns together, around your hand. Flip turns it around, the buttons below flip it upside down or end to end. Tap Alignment on the Main Scripts bar to open it again." }
	AL.optList = { { "upside", "Flip upside down", "button", "flip-vertical" }, { "ends", "Flip end to end", "button", "repeat" } }
	AL.optsSaved = true
	M.AL = AL
	function AL.alive()
		local ok, on = pcall(isReanimated)
		return ok and on == true
	end
	function AL.get(i)
		return VAL[i] and table.clone(VAL[i]) or nil
	end
	function AL.later()
		AL.tok = (AL.tok or 0) + 1
		local my = AL.tok
		task.delay(1.5, function()
			if my == AL.tok and AL.dirty and AL.save() then
				fire("saved")
			end
		end)
	end
	function AL.set(i, k, n)
		local x = VAL[i]
		n = tonumber(n)
		if not x or not n or n ~= n or math.abs(n) >= 1e5 then
			return nil
		end
		if k > 3 then
			n = ((n + 180) % 360) - 180
			n = math.floor(n * 10 + 0.5) / 10
		else
			n = math.floor(n * 1000 + 0.5) / 1000
		end
		x[k] = n
		rebuild(i)
		AL.dirty = true
		AL.later()
		return n
	end
	function AL.put(i, vals)
		if not VAL[i] or type(vals) ~= "table" then
			return
		end
		for k = 1, 6 do
			VAL[i][k] = tonumber(vals[k]) or 0
		end
		rebuild(i)
		AL.dirty = true
		AL.later()
	end
	function AL.reset(i)
		AL.put(i, { 0, 0, 0, 0, 0, 0 })
	end
	function AL.save()
		AL.tok = (AL.tok or 0) + 1
		local ok, e = saveAlign()
		if ok then
			AL.dirty = false
		end
		return ok, e
	end
	function AL.load()
		local ok, e = loadAlign()
		if ok then
			AL.dirty = false
		end
		fire("load")
		return ok, e
	end
	function AL.watch(f)
		watchers[#watchers + 1] = f
		return function()
			local i = table.find(watchers, f)
			if i then
				table.remove(watchers, i)
			end
		end
	end
	local function worn(h)
		if typeof(h) == "Instance" then
			return true
		end
		return type(h) == "table" and rawget(h, "p") ~= nil
	end
	function AL.found()
		local a, b = M.handles[1], M.handles[2]
		return "LC Gun 1: " .. (worn(a) and "found" or "none") .. "   |   LC Gun 2: " .. (worn(b) and "found" or "none")
	end
	function AL.hat(i)
		if i ~= 1 then
			return nil
		end
		if worn(M.handles[1]) then
			return "97638566524944", "97638566524944", "LC Gun 1 + 2"
		end
		if worn(M.handles[2]) then
			return "118424096643898", "118424096643898", "LC Gun 1 + 2"
		end
		return nil
	end
	function AL.opts()
		return {}
	end
	function AL.setOpt(key)
		local v = VAL[1]
		if key == "upside" then
			AL.set(1, 6, v[6] + 180)
		elseif key == "ends" then
			AL.set(1, 4, v[4] + 180)
		end
	end
	function M.toggleAlign()
		local h = genv.AtsukoHub
		if type(h) == "table" and type(h.Align) == "function" then
			pcall(h.Align)
		elseif type(genv.AtsukoNotify) == "function" then
			pcall(genv.AtsukoNotify, TITLE, "Open Atsuko Hub to line the guns up, the alignment lives there", "info", 5)
		end
	end
	function M.alignStop()
		if AL.dirty then
			pcall(saveAlign)
			AL.dirty = false
		end
		AL.open = false
		if genv.AtsukoAlign == AL then
			genv.AtsukoAlign = nil
		end
		fire("stop")
		local h = genv.AtsukoHub
		if type(h) == "table" and type(h.AlignReady) == "function" then
			pcall(h.AlignReady)
		end
	end
	function M.alignStart()
		genv.AtsukoAlign = AL
		local h = genv.AtsukoHub
		if type(h) == "table" and type(h.AlignReady) == "function" then
			pcall(h.AlignReady)
		end
	end
end
genv.AtsukoLightningCannon = M
local new = Instance.new
local spawn = task.spawn
local wait = task.wait
local v = workspace
local getPropertyChangedSignal = insGet(game, "GetPropertyChangedSignal")
local findFirstChildOfClass = insGet(game, "FindFirstChildOfClass")
insGet(game, "GetDescendants")
local getChildren = insGet(game, "GetChildren")
local isA = insGet(game, "IsA")
local destroy = insGet(game, "Destroy")
local connect = insGet(findFirstChildOfClass(game, "RunService"), "Heartbeat").Connect
local disconnect = connect(getPropertyChangedSignal(game, "CreatorId"), type).Disconnect
local cframe = CFrame.new
local v2 = cframe()
local cframe2 = CFrame.Angles
local inverse = cframe().Inverse
local vector = Vector3.new
local Part = nil

local function fn(arg)
    local new2 = Instance.new
    local v3 = workspace
    local v4 = Enum
    local findPartsInRegion3WithIgnoreList = v3.FindPartsInRegion3WithIgnoreList
    local getPropertyChangedSignal2 = game.GetPropertyChangedSignal
    local findFirstChildOfClass2 = game.FindFirstChildOfClass
    local disconnect2 = game.Loaded:Connect(type).Disconnect
    local breakJoints = v3.Terrain.BreakJoints
    local clearAllChildren = game.ClearAllChildren
    local findPartOnRay = v3.FindPartOnRay
    local isDescendantOf = game.IsDescendantOf
    local getDescendants = game.GetDescendants
    local setAttribute = game.SetAttribute
    local getAttribute = game.GetAttribute
    local waitForChild = game.WaitForChild
    local getChildren2 = game.GetChildren
    local findFirstChild = game.FindFirstChild
    local play = new2("Sound").Play
    local destroy2 = game.Destroy
    local remove = game.Remove
    local clone = game.Clone
    local isA2 = game.IsA
    local predictionfling = arg.predictionfling
    local golemRockBullet = arg.GolemRockBullet
    local getCamCF = arg.getCamCF
    local wait2 = task.wait
    local spawn2 = task.spawn
    local BindableEvent = new2("BindableEvent")
    local event = BindableEvent.Event
    local fire = BindableEvent.Fire
    local runService = findFirstChildOfClass2(game, "RunService")
    local debris = findFirstChildOfClass2(game, "Debris")
    local tweenService = findFirstChildOfClass2(game, "TweenService")
    local soundService = findFirstChildOfClass2(game, "SoundService")
    local players = findFirstChildOfClass2(game, "Players")
    local userInputService = findFirstChildOfClass2(game, "UserInputService")
    local heartbeat = runService.Heartbeat
    local renderStepped = runService.RenderStepped
    local wait3 = heartbeat.Wait
    local ray = Ray.new
    local cframe3 = CFrame.fromEulerAnglesXYZ
    local cframe4 = CFrame.new
    local v5 = cframe4()
    local vector2 = Vector3.new
    local v6 = vector2(1, 0, 1)
    local v7 = vector2(0, 1, 0)
    local size = v6 + v7
    local size2 = v6 * v7
    local tweenInfo = TweenInfo.new
    local clock = os.clock
    local udim2 = UDim2.new
    breakJoints = BrickColor.new
    local color = Color3.new
    local v8 = color()
    local tbl = {}
    local getFocusedTextBox = userInputService.GetFocusedTextBox
    local create = tweenService.Create
    local isKeyDown = userInputService.IsKeyDown
    local localPlayer = players.LocalPlayer
    local character = localPlayer.Character
    local lockCenter = v4.MouseBehavior.LockCenter
    local humanoid = localPlayer.Character.Humanoid
    local BindableEvent2 = nil
    local color2 = Color3.fromHSV
    local color3 = Color3.fromRGB
    local flag = true
    local v9 = cframe3(math.rad(-90), 0, math.rad(180))
    local n = cframe4(0, 1, 0) * cframe3(math.rad(-90), 0, math.rad(180))
    local n2 = cframe4(-0.5, 0, 0) * cframe3(0, math.rad(90), 0)
    local n3 = cframe4(0.5, 0, 0) * cframe3(0, math.rad(-90), 0)
    local n4 = v5 * cframe3(math.rad(-90), 0, math.rad(180))
    local n5 = cframe4(0, 1, 0) * cframe3(math.rad(-90), 0, math.rad(180))
    local n6 = cframe4(-0.5, 0, 0) * cframe3(0, math.rad(90), 0)
    local n7 = cframe4(0.5, 0, 0) * cframe3(0, math.rad(-90), 0)
    local tbl2 = {C0 = cframe3(math.rad(-90), 0, 0), C1 = v5}
    local v10 = cframe4(0, 1, 0, -1, -0.0, -0.0, 0, 0, 1, 0, 1, 0)
    local v11 = cframe3(-1.57, 0, 3.14)
    local c2 = arg.c2
    local torso = c2.Torso
    local humanoidRootPart = c2.HumanoidRootPart
    local rootJoint = humanoidRootPart.RootJoint
    local neck = torso.Neck
    local rightShoulder = torso["Right Shoulder"]
    local leftShoulder = torso["Left Shoulder"]
    local rightHip = torso["Right Hip"]
    local leftHip = torso["Left Hip"]

    local tbl3 = {
        HumanoidRootPart = {CFrame = v5},
        GunHandle = {CFrame = v5},
        Hole = {CFrame = v5},
        Hole2 = {CFrame = v5},
    }

    local cFrame = v5
    local position = size2

    local tbl4 = {
        Head = {
            Material = v4.Material.Glass,
            Reflectance = -1,
            Transparency = 1,
            Name = "Head",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1.36, 1.25, 1.2),
        },
        Torso = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "Torso",
            Anchored = true,
            CanQuery = false,
            Size = vector2(2, 2, 1),
        },
        RightArm = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "Limb",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1, 2, 1),
        },
        LeftArm = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "Limb",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1, 2, 1),
        },
        RightLeg = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "Limb",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1, 2, 1),
        },
        LeftLeg = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "Limb",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1, 2, 1),
        },
        Hair = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "Hair",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1.209, 1.438, 0.513),
        },
        HeadGlow = {
            Material = v4.Material.Glass,
            Reflectance = 0,
            Transparency = 1,
            Name = "HeadGlow",
            Anchored = true,
            CanQuery = false,
            Size = vector2(1.36, 1.25, 1.2),
        },
        GunBase = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = -1,
            TextureID = "",
            Transparency = 1,
            Name = "GunBase",
            Anchored = true,
            CanQuery = false,
            Size = vector2(9.361, 8.617, 1.474),
        },
        GunGlow = {
            Material = v4.Material.Neon,
            Reflectance = 0,
            Transparency = 1,
            Name = "GunGlow",
            Anchored = true,
            CanQuery = false,
            Size = vector2(2.002, 2.215, 8.928),
        },
        GunAdditions = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = -1,
            Transparency = 1,
            Name = "GunAdditions",
            Anchored = true,
            CanQuery = false,
            Size = vector2(5.498, 2.188, 1.207),
        },
        RightWing = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "RightWing",
            Anchored = true,
            CanQuery = false,
            Size = vector2(2.398, 4.324, 1.922),
        },
        LeftWing = {
            Color = v8,
            Material = v4.Material.Glass,
            Reflectance = 0,
            TextureID = "",
            Transparency = 1,
            Name = "LeftWing",
            Anchored = true,
            CanQuery = false,
            Size = vector2(2.398, 4.324, 1.922),
        },
    }

    local tbl5 = {
        Defaults = {
            Neck = {C0 = cframe4(0, 1, 0) * cframe3(math.rad(-90), 0, math.rad(180))},
            RootJoint = {C0 = v5 * cframe3(math.rad(-90), 0, math.rad(180))},
            RightShoulder = {C0 = cframe4(-0.5, 0, 0) * cframe3(0, math.rad(90), 0)},
            LeftShoulder = {C0 = cframe4(0.5, 0, 0) * cframe3(0, math.rad(-90), 0)},
        },
        Neck = {C0 = v5, C1 = cframe4(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)},
        RootJoint = {C0 = v5, C1 = cframe4(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)},
        RightShoulder = {
            C0 = v5,
            C1 = cframe4(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
        },
        LeftShoulder = {
            C0 = v5,
            C1 = cframe4(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
        },
        RightHip = {C0 = v5, C1 = cframe4(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)},
        LeftHip = {C0 = v5, C1 = cframe4(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)},
        None = {C0 = v5, C1 = v5},
        Hair = {
            C0 = cframe4(0.019, 0.963, -0.453) * cframe3(0, math.rad(-12), 0),
            C1 = v5,
        },
        GunJoint = {
            C0 = cframe4(0.05, -1, -0.15) * cframe3(math.rad(-90), 0, 0),
            C1 = v5,
        },
        GunBase = {
            C0 = cframe4(0, 1.305, -2.108) * cframe3(0, math.rad(-90), math.rad(-45)),
            C1 = v5,
        },
        GunGlow = {
            C0 = cframe4(-0.024, 1.369, -1.26) * cframe3(0, 0, math.rad(-140.59)),
            C1 = v5,
        },
        GunAdditions = {
            C0 = cframe4(-0.004, 1.204, 0.505) * cframe3(0, math.rad(-90), 0),
            C1 = v5,
        },
        Hole = {
            C0 = cframe4(-0.001, 1.538, -3.342) * cframe3(0, math.rad(-90), 0),
            C1 = v5,
        },
        Hole2 = {C0 = cframe4(-0.001, 1.538, -9.142), C1 = v5},
        RightWing = {
            C0 = cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(90), 0),
            C1 = cframe4(1.1, 1, -0.75),
        },
        LeftWing = {
            C0 = cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(90), 0),
            C1 = cframe4(1.1, 1, 0.75),
        },
    }

    local tbl6 = {}
    local humanoidRootPart2 = findFirstChild(c2, "HumanoidRootPart")
    local cFrame2 = humanoidRootPart2.CFrame

    local tbl7 = {
        CFrame = cFrame2,
        PotentialCFrame = cFrame2,
        HipHeight = 3,
        WalkSpeed = 50,
    }

    local n8 = 0
    local v12 = color(0, 0, 0)
    local Sound = new2("Sound")
    local n9 = 0
    local n10 = 1.92
    local flag2 = false
    local mouse2 = localPlayer:GetMouse()
    local v13 = lightmode
    local v14 = v13 and color(1, 1, 1) or v8
    local flag3 = effects ~= false
    local n11 = walkspeedmultiplier

    if type(n11) ~= "number" then
        n11 = 1
    end

    local v15 = timemultiplier
    local n12 = v15

    if type(v15) ~= "number" then
        n12 = 1
    end

    local n13 = math.clamp(n12, 0.1, 10)

    spawn2(function()
        local n14, n15, v16, v17, n16
        n16 = 1

        while true do
            if n16 == 1 then
                n14 = 0.016666666666666666 / n13
                n15 = 0
                clock()
                v16 = clock()
                n16 = 2
            elseif n16 == 2 then
                if wait2() then
                    n16 = 3
                else
                    n16 = 6
                end
            elseif n16 == 3 then
                v17 = clock()
                n15 = n15 + (v17 - v16)
                v16 = v17
                n16 = 4
            elseif n16 == 4 then
                if n14 < n15 then
                    n16 = 5
                else
                    n16 = 2
                end
            elseif n16 == 5 then
                n15 = n15 - n14
                fire(BindableEvent)
                n16 = 4
            elseif n16 == 6 then
                return
            end
        end
    end)

    table.insert(tbl, getPropertyChangedSignal2(localPlayer, "Character"):Connect(function()
        character = localPlayer.Character
        if not character then
            return
        end
        humanoid = waitForChild(character, "Humanoid")
    end))

    local function fn2()
        local v16 = getCamCF()
        local moveDirection = humanoid.MoveDirection
        local n14 = (v16.RightVector * v6).Unit * moveDirection
        local n15 = (v16.LookVector * v6).Unit * moveDirection
        return n14.X + n14.Z, -n15.X - n15.Z
    end

    local function fn3(arg2)
        return ""
    end

    local function fn4(arg2, parent, arg3)
        local v16 = nil
        local v17 = new2(arg2)

        while true do
            local key, v18 = next(arg3, v16)
            if key == nil then
                break
            end
            v16 = key
            v17[key] = v18
        end

        if arg2 == "Part" then
            v17.CanQuery = false
        end

        if parent then
            v17.Parent = parent
        end

        return v17
    end

    local name = localPlayer.Name
    local lerp = v5.Lerp
    local n14 = 0

    local function fn5(arg2, arg3, arg4)
        return lerp(arg2, arg3, math.min(arg4 * n14, 1))
    end

    local function fn6(arg2, arg3, arg4)
        return lerp(arg2, arg3, math.min(arg4, 1))
    end

    local inverse2 = v5.Inverse

    local function fn7(arg2, arg3, arg4)
        return arg4 * (arg2.C0 * inverse2(arg2.C1))
    end

    local function fn8(arg2, arg3)
        if arg3 == "Cyl" then
            new2("CylinderMesh", arg2)
        elseif arg3 == "Ball" then
            new2("SpecialMesh", arg2).MeshType = "Sphere"
        elseif arg3 == "Wedge" then
            new2("SpecialMesh", arg2).MeshType = "Wedge"
        end
    end

    local function fn9(arg2, parent, meshType, meshId, arg3, scale, arg4)
        local v16 = new2(arg2, nil)

        if arg2 == "SpecialMesh" then
            v16.MeshType = meshType

            if meshId ~= "nil" and meshId ~= "" and tonumber(meshId) then
                v16.MeshId = "rbxassetid://" .. meshId
            elseif meshId ~= "nil" and meshId ~= "" then
                v16.MeshId = meshId
            end

            if arg3 ~= "nil" and arg3 ~= "" then
                v16.TextureId = "rbxassetid://" .. arg3
            end
        end

        local v17 = arg4 or size2
        v16.Offset = v17
        v16.Scale = scale
        v16.Parent = parent
        return v16
    end

    local function fn10(formFactor, parent, material, reflectance, transparency, color4, arg2, size3, arg3)
        local Part2 = new2("Part")
        Part2.Massless = true
        Part2.formFactor = formFactor
        Part2.Reflectance = reflectance
        Part2.Transparency = transparency
        Part2.CanCollide = false
        Part2.CanQuery = false
        local anchored = arg3 ~= false
        Part2.Anchored = anchored
        Part2.Color = color4
        Part2.Size = size3
        Part2.Position = position
        Part2.Material = material
        Part2.Parent = parent
        return Part2
    end

    local function fn11(arg2, parent, volume, pitch, arg3)
        local v16 = nil

        spawn2(function()
            v16 = clone(Sound)
            v16.Parent = parent
            v16.Volume = volume
            v16.Pitch = pitch
            v16.SoundId = "rbxassetid://" .. arg2
            play(v16)

            if arg3 then
                v16.Looped = true
            else
                spawn2(function()
                    pcall(function()
                        repeat
                            wait3(heartbeat)
                        until v16.Playing == false

                        destroy2(v16)
                    end)
                end)
            end
        end)

        return v16
    end

    local toHSV = v8.ToHSV
    local delay = task.delay

    local function fn12(arg2)
        local MeshPart = fn4("MeshPart", v3, {
            CFrame = tbl3.Torso.CFrame,
            Name = "",
            Archivable = false,
            Transparency = 1,
            CanCollide = false,
            Size = vector2(0.01, 0.01, 0.01),
            CanQuery = false,
            Anchored = true,
        })

        local n15 = arg2 or 5
        delay(n15, destroy2, MeshPart)
        return MeshPart
    end

    local function fn13(arg2, arg3, arg4, arg5)
        local unit = arg3.Unit
        local n15 = arg4 or 999.999
        return findPartOnRay(v3, ray(arg2, unit * n15), arg5)
    end

    local function fn14(part0, part1)
        local Weld = new2("Weld")
        Weld.Part0 = part0
        Weld.Part1 = part1
        Weld.C1 = part1.CFrame:inverse() * part0.CFrame
        Weld.Parent = part1
        return Weld
    end

    local fn15, fn16, fn17, fn18, fn19, fn20, fn21

    if flag3 then
        fn15 = function(arg2)
            local effectType = arg2.EffectType
            local str = effectType or "Sphere"
            local size3 = arg2.Size
            local v16 = size3 or size
            local size22 = arg2.Size2
            local v17 = size22 or size2
            local transparency = arg2.Transparency
            local n15 = transparency or 0
            local transparency2 = arg2.Transparency2
            local n16 = transparency2 or 1
            local cFrame3 = arg2.CFrame
            local cFrame4 = cFrame3 or tbl3.Torso.CFrame
            local moveToPos = arg2.MoveToPos
            local rotationX = arg2.RotationX
            local n17 = rotationX or 0
            local v18 = math.rad(n17)
            local rotationY = arg2.RotationY
            local n18 = rotationY or 0
            local v19 = math.rad(n18)
            local rotationZ = arg2.RotationZ
            local n19 = rotationZ or 0
            local v20 = math.rad(n19)
            local material = arg2.Material
            local str2 = material or "Neon"
            local color4 = arg2.Color
            local v21 = color4 or v12
            toHSV(v21)
            local time = arg2.Time
            local n20 = time or 45
            local soundID = arg2.SoundID
            local soundPitch = arg2.SoundPitch
            local soundVolume = arg2.SoundVolume
            local v22 = wait3
            local flag4 = false
            local v23 = nil
            local effect = fn10(3, nil, str2, 0, n15, v12, "Effect", size, true)
            setAttribute(effect, "IsAnEffect", true)

            if soundID and soundPitch and soundVolume then
                flag4 = true
                v23 = fn11(soundID, effect, soundVolume, soundPitch, false)
            end

            effect.Color = v21
            local SpecialMesh = nil

            if str == "Sphere" then
                SpecialMesh = fn9("SpecialMesh", effect, "Sphere", "", "", v16, size2)
            elseif str == "Block" then
                local BlockMesh = new2("BlockMesh", effect)
                SpecialMesh = BlockMesh
                BlockMesh.Scale = v16
            elseif str == "Wave" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "20329976", "", v16, vector2(0, 0, -v16.X / 8))
            elseif str == "Ring" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "559831844", "", vector2(v16.X, v16.X, 0.1), size2)
            elseif str == "Slash" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "662586858", "", v6 * (v16.X / 10), size2)
            elseif str == "Round Slash" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "662585058", "", v6 * (v16.X / 10), size2)
            elseif str == "Swirl" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "1051557", "", v16, size2)
            elseif str == "Skull" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "4770583", "", v16, size2)
            elseif str == "Crystal" then
                SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "9756362", "", v16, size2)
            end

            if SpecialMesh then
                local n21 = nil

                if moveToPos then
                    n21 = (cFrame4.Position - moveToPos).Magnitude / n20
                end

                local n22 = v16 - v17
                local n23 = n15 - n16
                effect.CFrame = cFrame4
                local scale = SpecialMesh.Scale
                local transparency3 = effect.Transparency
                local cFrame5 = effect.CFrame
                local v24 = cframe3(v18, v19, v20)
                local flag5 = str == "Wave"
                effect.Parent = v3

                for i = 1, n20 + 1 do
                    effect.Color = v12
                    v22(event)
                    local scale2 = scale - n22 / n20
                    scale = scale2
                    SpecialMesh.Scale = scale2

                    if flag5 then
                        SpecialMesh.Offset = vector2(0, 0, scale2.X / -8)
                    end

                    local transparency4 = transparency3 - n23 / n20
                    transparency3 = transparency4
                    effect.Transparency = transparency4

                    if moveToPos then
                        cFrame5 = cFrame5 * v24 - (cFrame5.Position - moveToPos).Unit * n21
                    else
                        cFrame5 = cFrame5 * v24
                    end

                    effect.CFrame = cFrame5
                end

                if flag4 then
                    repeat
                        v22(heartbeat)
                    until v23.Playing == false

                    remove(effect)
                else
                    remove(effect)
                end
            else
                effect.Parent = v3

                if flag4 then
                    repeat
                        v22(heartbeat)
                    until v23.Playing == false

                    remove(effect)
                else
                    remove(effect)
                end
            end
        end

        fn16 = function(arg2)
            local effectType = arg2.EffectType
            local str = effectType or "Sphere"
            local size3 = arg2.Size
            local v16 = size3 or size
            local size22 = arg2.Size2
            local v17 = size22 or size2
            local transparency = arg2.Transparency
            local n15 = transparency or 0
            local transparency2 = arg2.Transparency2
            local n16 = transparency2 or 1
            local cFrame3 = arg2.CFrame
            local cFrame4 = cFrame3 or tbl3.Torso.CFrame
            local moveToPos = arg2.MoveToPos
            local rotationX = arg2.RotationX
            local n17 = rotationX or 0
            local rotationY = arg2.RotationY
            local n18 = rotationY or 0
            local rotationZ = arg2.RotationZ
            local n19 = rotationZ or 0
            local material = arg2.Material
            local str2 = material or "Neon"
            local color4 = arg2.Color
            local v18 = color4 or v12
            local v19, v20 = toHSV(v18)
            local flag4 = v20 > 0.1
            local time = arg2.Time
            local n20 = time or 45
            local soundID = arg2.SoundID
            local soundPitch = arg2.SoundPitch
            local soundVolume = arg2.SoundVolume
            local useBoomerangMath = arg2.UseBoomerangMath
            local flag5 = useBoomerangMath or false
            local boomerang = arg2.Boomerang
            local n21 = boomerang or 0
            local sizeBoomerang = arg2.SizeBoomerang
            local n22 = sizeBoomerang or 0
            local v21 = wait3
            local flag6 = false
            local effect = fn10(3, nil, str2, 0, n15, v12, "Effect", size, true)
            setAttribute(effect, "IsAnEffect", true)

            if soundID and soundPitch and soundVolume then
                flag6 = true
                fn11(soundID, effect, soundVolume, soundPitch, false)
            end

            effect.Color = v18
            local SpecialMesh = nil

            if str == "Sphere" then
                SpecialMesh = fn9("SpecialMesh", effect, "Sphere", "", "", v16, size2)
            elseif str ~= "Block" and str ~= "Box" then
                if str == "Wave" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "20329976", "", v16, vector2(0, 0, -v16.X / 8))
                elseif str == "Ring" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "559831844", "", vector2(v16.X, v16.X, 0.1), size2)
                elseif str == "Slash" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "662586858", "", v6 * (v16.X / 10), size2)
                elseif str == "Round Slash" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "662585058", "", v6 * (v16.X / 10), size2)
                elseif str == "Swirl" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "168892432", "", v16, size2)
                elseif str == "Skull" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "4770583", "", v16, size2)
                elseif str == "Crystal" then
                    SpecialMesh = fn9("SpecialMesh", effect, "FileMesh", "9756362", "", v16, size2)
                end
            else
                local BlockMesh = new2("BlockMesh", effect)
                SpecialMesh = BlockMesh
                BlockMesh.Scale = v16
            end

            if SpecialMesh then
                local n23 = 1 + n21 / 50
                local n24 = 1 + n22 / 50
                local n25 = nil

                if moveToPos then
                    if flag5 then
                        n25 = (cFrame4.Position - moveToPos).Magnitude / n20 * n23
                    else
                        n25 = (cFrame4.Position - moveToPos).Magnitude / n20
                    end
                end

                local n26

                if flag5 then
                    n26 = (v16 - v17) * (n24 + 1)
                else
                    n26 = v16 - v17
                end

                local n27 = n15 - n16

                if str == "Block" then
                    effect.CFrame = cFrame4 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                else
                    effect.CFrame = cFrame4
                end

                local cFrame5 = effect.CFrame
                local scale = SpecialMesh.Scale
                local v22 = cframe3(math.rad(n17), math.rad(n18), math.rad(n19))
                local flag7 = str == "Wave"
                local flag8 = str == "Block"
                effect.Parent = v3

                if flag5 then
                    for i = 1, n20 + 1 do
                        if flag4 then
                            effect.Color = v12
                        end

                        v21(event)
                        local scale2 = scale - vector2(n26.X * (1 - i / n20 * n24), n26.Y * (1 - i / n20 * n24), n26.Z * (1 - i / n20 * n24)) * n24 / n20
                        scale = scale2
                        SpecialMesh.Scale = scale2

                        if flag7 then
                            SpecialMesh.Offset = vector2(0, 0, -scale2.Z / 8)
                        end

                        effect.Transparency = effect.Transparency - n27 / n20

                        if flag8 then
                            cFrame5 = cFrame4 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                        else
                            cFrame5 = cFrame5 * v22
                        end

                        if moveToPos then
                            cFrame5 = cFrame5 * v22 - (cFrame5.Position - moveToPos).Unit * n25 * (1 - i / n20 * n23)
                        end

                        effect.CFrame = cFrame5
                    end
                else
                    for i = 1, n20 + 1 do
                        if flag4 then
                            effect.Color = v12
                        end

                        v21(event)
                        local scale2 = scale - n26 / n20
                        scale = scale2
                        SpecialMesh.Scale = scale2

                        if flag7 then
                            SpecialMesh.Offset = vector2(0, 0, -scale2.Z / 8)
                        end

                        effect.Transparency = effect.Transparency - n27 / n20

                        if flag8 then
                            cFrame5 = cFrame4 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                        else
                            cFrame5 = cFrame5 * v22
                        end

                        if moveToPos then
                            cFrame5 = cFrame5 * v22 - (cFrame5.Position - moveToPos).Unit * n25
                        end

                        effect.CFrame = cFrame5
                    end
                end

                effect.Transparency = 1

                if flag6 == false then
                    destroy2(effect)
                else
                    repeat
                        v21(heartbeat)
                    until findFirstChildOfClass2(effect, "Sound") == nil

                    destroy2(effect)
                end
            else
                effect.Parent = v3

                if flag6 == false then
                    destroy2(effect)
                else
                    repeat
                        v21(heartbeat)
                    until findFirstChildOfClass2(effect, "Sound") == nil

                    destroy2(effect)
                end
            end
        end

        fn17 = function(arg2, arg3)
            local n15 = arg3

            if (arg2 - arg3).Magnitude > 200 then
                n15 = arg2 - (arg2 - arg3).Unit * 200
            end

            wait3(event)
            local tbl8 = {}
            local n16 = math.floor(math.clamp((arg2 - n15).Magnitude / 3, 3, 133) + 1.5)
            local tbl9 = {arg2}

            for i = 2, n16 do
                local n17 = arg2 + (n15 - arg2).Unit * i * (n15 - arg2).Magnitude / n16
                local flag4 = i < n16 and vector2(math.random(-3, 3) / 3, math.random(-3, 3) / 3, math.random(-3, 3) / 3) or size2
                tbl9[i] = n17 + flag4

                local Part2 = fn4("Part", v3, {
                    Color = color(1, 1, 1),
                    Shape = v4.PartType.Ball,
                    Material = v4.Material.Neon,
                    Name = fn3(),
                    Anchored = true,
                    CanCollide = false,
                    Size = size,
                    Position = tbl9[i],
                })

                table.insert(tbl8, Part2)
                create(tweenService, Part2, tweenInfo(0.5, v4.EasingStyle.Linear), {Size = size2}):Play()
                delay(0.5, destroy2, Part2)
            end

            local n17 = 0
            local n18 = #tbl9 + 0

            while true do
                local n19 = n17 + 1
                if n19 > n18 then
                    break
                end
                n17 = n19

                if n19 + 1 <= #tbl9 then
                    local Part2 = fn4("Part", v3, {
                        Color = color(1, 1, 1),
                        Shape = v4.PartType.Cylinder,
                        Material = v4.Material.Neon,
                        Name = fn3(),
                        Anchored = true,
                        CanCollide = false,
                        Size = vector2((tbl9[n19] - tbl9[n19 + 1]).Magnitude, 1, 1),
                        CFrame = cframe4((tbl9[n19] + tbl9[n19 + 1]) / 2, tbl9[n19]) * cframe3(0, math.rad(90), 0),
                    })

                    table.insert(tbl8, Part2)
                    create(tweenService, Part2, tweenInfo(0.5, v4.EasingStyle.Linear), {Size = vector2(Part2.Size.X, 0, 0)}):Play()
                    delay(0.5, destroy2, Part2)

                    if math.random(5) == 1 and #tbl9 - n19 > 5 then
                        local n20 = math.random(7)
                        local v16 = tbl9[n19]
                        local n21 = cframe4(tbl9[n19], tbl9[n19 + 1]) * cframe3(math.rad(math.random(-9, 9) * 5), math.rad(math.random(-9, 9) * 5), math.rad(math.random(-9, 9) * 5)) * vector2(0, 0, -n20 * 3)
                        local tbl10 = {v16}

                        for i = 2, n20 do
                            local n22 = v16 + (n21 - v16).Unit * i * (n21 - v16).Magnitude / n20
                            local flag4 = i < n20 and vector2(math.random(-3, 3) / 3, math.random(-3, 3) / 3, math.random(-3, 3) / 3) or size2
                            tbl10[i] = n22 + flag4

                            local Part3 = fn4("Part", v3, {
                                Color = color(1, 1, 1),
                                Shape = v4.PartType.Ball,
                                Material = v4.Material.Neon,
                                Name = fn3(),
                                Anchored = true,
                                CanCollide = false,
                                Size = size,
                                Position = tbl10[i],
                            })

                            table.insert(tbl8, Part3)
                            create(tweenService, Part3, tweenInfo(0.5, v4.EasingStyle.Linear), {Size = size2}):Play()
                            delay(0.5, destroy2, Part3)
                        end

                        local n22 = 0
                        local n23 = #tbl10 + 0

                        while true do
                            local n24 = n22 + 1
                            if n24 > n23 then
                                break
                            end
                            n22 = n24

                            if n24 + 1 <= #tbl10 then
                                local Part3 = fn4("Part", v3, {
                                    Color = color(1, 1, 1),
                                    Shape = v4.PartType.Cylinder,
                                    Material = v4.Material.Neon,
                                    Name = fn3(),
                                    Anchored = true,
                                    CanCollide = false,
                                    Size = vector2((tbl10[n24] - tbl10[n24 + 1]).Magnitude, 1, 1),
                                    CFrame = cframe4((tbl10[n24] + tbl10[n24 + 1]) / 2, tbl10[n24]) * cframe3(0, math.rad(90), 0),
                                })

                                table.insert(tbl8, Part3)
                                create(tweenService, Part3, tweenInfo(0.5, v4.EasingStyle.Linear), {Size = vector2(Part3.Size.X, 0, 0)}):Play()
                                delay(0.5, destroy2, Part3)

                                if math.random(5) == 1 then
                                    local n25 = math.random(3)
                                    local v17 = tbl10[n24]
                                    local n26 = cframe4(tbl10[n24], tbl10[n24 + 1]) * cframe3(math.rad(math.random(-9, 9) * 5), math.rad(math.random(-9, 9) * 5), math.rad(math.random(-9, 9) * 5)) * vector2(0, 0, -n25 * 3)
                                    local tbl11 = {v17}

                                    for i = 2, n25 do
                                        local n27 = v17 + (n26 - v17).Unit * i * (n26 - v17).Magnitude / n25
                                        local flag4 = i < n25 and vector2(math.random(-3, 3) / 3, math.random(-3, 3) / 3, math.random(-3, 3) / 3) or size2
                                        tbl11[i] = n27 + flag4

                                        local Part4 = fn4("Part", v3, {
                                            Color = color(1, 1, 1),
                                            Shape = v4.PartType.Ball,
                                            Material = v4.Material.Neon,
                                            Name = fn3(),
                                            Anchored = true,
                                            CanCollide = false,
                                            Size = size,
                                            Position = tbl11[i],
                                        })

                                        table.insert(tbl8, Part4)
                                        create(tweenService, Part4, tweenInfo(0.5, v4.EasingStyle.Linear), {Size = size2}):Play()
                                        delay(0.5, destroy2, Part4)
                                    end

                                    for i = 1, #tbl11 do
                                        if i + 1 <= #tbl11 then
                                            local Part4 = fn4("Part", v3, {
                                                Color = color(1, 1, 1),
                                                Shape = v4.PartType.Cylinder,
                                                Material = v4.Material.Neon,
                                                Name = fn3(),
                                                Anchored = true,
                                                CanCollide = false,
                                                Size = vector2((tbl11[i] - tbl11[i + 1]).Magnitude, 1, 1),
                                                CFrame = cframe4((tbl11[i] + tbl11[i + 1]) / 2, tbl11[i]) * cframe3(0, math.rad(90), 0),
                                            })

                                            table.insert(tbl8, Part4)
                                            create(tweenService, Part4, tweenInfo(0.5, v4.EasingStyle.Linear), {Size = vector2(Part4.Size.X, 0, 0)}):Play()
                                            delay(0.5, destroy2, Part4)
                                        end
                                    end

                                    n22 = n24
                                end
                            end
                        end

                        n17 = n19
                    end
                end
            end
        end

        fn18 = function(arg2, arg3, arg4, arg5, color4, arg6, arg7, arg8, arg9, useBoomerangMath, sizeBoomerang, arg10)
            local magnitude = (arg2 - arg3).Magnitude
            local n15 = math.floor(math.clamp(magnitude / 10, 1, 20))
            local n16 = arg2
            local tbl8 = {-arg5, arg5}

            for i = 1, n15 do
                local Part2 = new2("Part", v3)
                Part2.Name = ""
                Part2.TopSurface = 0
                Part2.Material = "Neon"
                Part2.BottomSurface = 0
                Part2.Anchored = true
                Part2.Locked = true
                Part2.Transparency = 0
                Part2.Color = color4
                Part2.formFactor = "Custom"
                Part2.CanCollide = false
                Part2.CanQuery = false
                Part2.Size = vector2(0.1, 0.1, magnitude / n15)
                local v16 = vector2(tbl8[math.random(2)], tbl8[math.random(2)], tbl8[math.random(2)])
                local n17 = cframe4(n16, arg3) * vector2(0, 0, magnitude / n15) + v16

                if n15 == i then
                    local magnitude2 = (n16 - arg3).Magnitude
                    Part2.Size = vector2(0.1, 0.1, magnitude2)
                    Part2.CFrame = cframe4(n16, arg3) * cframe4(0, 0, -magnitude2 / 2)
                else
                    Part2.CFrame = cframe4(n16, n17) * cframe4(0, 0, magnitude / n15 / 2)
                end

                n16 = Part2.CFrame * vector2(0, 0, magnitude / n15 / 2)
                destroy2(Part2)
                local v17 = fn16

                local tbl9 = {
                    Time = arg6,
                    EffectType = "Box",
                    Size = vector2(arg7, arg7, Part2.Size.Z),
                    Size2 = vector2(arg8, arg8, Part2.Size.Z),
                    Transparency = arg9,
                }

                local transparency2 = arg10 or 1
                tbl9.Transparency2 = transparency2
                tbl9.CFrame = Part2.CFrame
                tbl9.MoveToPos = nil
                tbl9.RotationX = nil
                tbl9.RotationY = nil
                tbl9.RotationZ = nil
                tbl9.Material = "Neon"
                tbl9.Color = Part2.Color
                tbl9.UseBoomerangMath = useBoomerangMath
                tbl9.Boomerang = 0
                tbl9.SizeBoomerang = sizeBoomerang
                spawn2(v17, tbl9)
            end
        end

        local v16 = vector2(2, 2, 2)
        local v17 = vector2(0, 0, 500)
        math.random(-2, 2)
        math.random(-12, 12)
        math.random(-2, 2)

        fn19 = function()
            spawn2(function()
                fn11(3318714899, fn12(5), 2, 1.4, false)

                local tbl8 = {
                    Time = 25,
                    EffectType = "Crystal",
                    Size = v16,
                    Size2 = v17,
                    Transparency = 1,
                    CFrame = cframe4(cFrame.Position),
                    Transparency2 = 0,
                    Material = "Neon",
                    Color = v12,
                }

                for i = 1, 5 do
                    tbl8.RotationX = math.random(-2, 2)
                    tbl8.RotationY = math.random(-12, 12)
                    tbl8.RotationZ = math.random(-2, 2)
                    spawn2(fn15, tbl8)
                end

                local tbl9 = {
                    Time = 50,
                    EffectType = "Wave",
                    Size = size2,
                    Size2 = vector2(150, 5, 150),
                    Transparency = 0.5,
                    Transparency2 = 1,
                    CFrame = cFrame * cframe4(0, 0, 1),
                    RotationX = 0,
                    RotationY = 0,
                    RotationZ = 0,
                    Material = "Neon",
                    Color = color(1, 1, 1),
                }

                spawn2(fn15, tbl9)
                tbl9.Size2 = vector2(160, 10, 160)
                tbl9.RotationY = 1
                spawn2(fn15, tbl9)
                tbl9.Size2 = vector2(170, 5, 170)
                tbl9.RotationY = 2
                spawn2(fn15, tbl9)
                tbl9.Size2 = vector2(180, 10, 180)
                tbl9.RotationY = 3
                spawn2(fn15, tbl9)
                tbl9.Size2 = vector2(200, 10, 200)
                tbl9.RotationY = 4
                spawn2(fn15, tbl9)
                tbl9.Time = 25
                tbl9.Size2 = vector2(30, 30, 30)
                tbl9.RotationY = 5
                spawn2(fn15, tbl9)
            end)
        end

        fn20 = function(arg2, arg3)
            local v18 = nil
            local v19 = next
            local v20 = getDescendants(v3)

            while true do
                local v21, v22 = v19(v20, v18)
                if v21 == nil then
                    break
                end
                v18 = v21

                if isA2(v22, "Humanoid") and v22.Parent ~= c2 and v22.Parent ~= localPlayer.Character and v22.RootPart and (v22.RootPart.Position - arg2).Magnitude <= arg3 + v22.RootPart.Size.Magnitude then
                    local Part2 = new2("Part")
                    Part2.Anchored = true
                    Part2.Transparency = 1
                    Part2.CanCollide = false
                    Part2.CFrame = v22.RootPart.CFrame
                    fn11(206082273, Part2, 5, 0.75).PlayOnRemove = true

                    for i = 1, 10 do
                        local Part3 = new2("Part")
                        Part3.Anchored = true
                        Part3.Position = Part2.Position
                        Part3.Shape = "Ball"
                        Part3.Color = v12
                        Part3.Material = "Neon"
                        Part3.CastShadow = false
                        Part3.Size = vector2(i * 2.5, i * 2.5, i * 2.5)
                        Part3.CanCollide = false
                        Part3.Transparency = 0.75
                        Part3.Parent = v3
                        debris:AddItem(Part3, 1.5 - i / 10)

                        local Part4 = fn4("Part", nil, {
                            BottomSurface = "Smooth",
                            TopSurface = "Smooth",
                            Color = Color3.new(),
                            Size = Vector3.new(1, 1, 1),
                            Locked = true,
                            Shape = "Ball",
                        })

                        Part4.Color = v12
                        Part4.CFrame = Part3.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))) * cframe4(0, 1, 0)
                        Part4.Velocity = cframe4(Part4.Position, Part3.Position).LookVector * 250
                        Part4.Parent = v3
                        debris:AddItem(Part4, 1.33)
                    end

                    v18 = v21
                    Part2.Parent = v3
                    pcall(destroy2, Part2)
                    predictionfling(v22)
                end
            end
        end

        fn21 = function(arg2, arg3, arg4, arg5)
            local cFrame3 = cframe4(arg2.Position, arg3)
            local magnitude = (arg2.Position - arg3).Magnitude

            for i = 1, arg4 do
                wait3(event)
                arg2.CFrame = cFrame3 * cframe4(0, arg4 / 200 + (arg4 / arg5 - i * 2 / arg5), -magnitude / arg4)
                cFrame3 = arg2.CFrame
            end
        end
    else
        fn15 = function() end
        fn16 = fn15
        fn17 = fn15
        fn18 = fn15
        fn19 = fn15
        fn21 = fn15

        fn20 = function(arg2, arg3)
            local v16 = nil
            local v17 = getDescendants(v3)

            while true do
                local key, v18 = next(v17, v16)
                if key == nil then
                    break
                end
                v16 = key

                if isA2(v18, "Humanoid") and v18.Parent ~= c2 and v18.Parent ~= localPlayer.Character and v18.RootPart and (v18.RootPart.Position - arg2).Magnitude <= arg3 + v18.RootPart.Size.Magnitude then
                    predictionfling(v18)
                end
            end
        end
    end

    local tbl8 = {}
    local flag4 = nil

    spawn2(function()
        table.insert(tbl, event:Connect(function()
            local v16

            if n8 == 0 and math.random(5) == 1 then
                tbl8.EffectType = "Crystal"
                tbl8.Time = math.random(30, 50)
                tbl8.Size = size * (math.cos(n9 / 4) * 2 + 3)
                tbl8.CFrame = cframe4(cFrame.Position - vector2(math.random(-20, 20), 2, math.random(-20, 20)))
                tbl8.MoveToPos = position + v7 * math.random(67)
                tbl8.Color = v12
                tbl8.Size2 = size2
                tbl8.Transparency = 0
                tbl8.Transparency2 = 0
                tbl8.RotationX = 0
                tbl8.RotationY = 0
                tbl8.RotationZ = 0
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
            elseif n8 == 37 and math.random(5) == 1 then
                tbl8.Time = math.random(30, 50)
                tbl8.EffectType = "Sphere"
                tbl8.Size = size * (math.cos(n9 / 4) * 2 + 3)
                tbl8.CFrame = cframe4(cFrame.Position - vector2(math.random(-20, 20), 2, math.random(-20, 20)))
                tbl8.MoveToPos = position + v7 * math.random(30, 98)
                tbl8.Color = color3(0, math.random(255), 0)
                tbl8.Size2 = size2
                tbl8.Transparency = 0
                tbl8.Transparency2 = 0
                tbl8.RotationX = 0
                tbl8.RotationY = 0
                tbl8.RotationZ = 0
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
            elseif n8 == 8 then
                tbl8.Time = math.random(15, 65)
                tbl8.EffectType = "Wave"
                tbl8.Size = vector2(0, 0.05, 0)
                tbl8.CFrame = cFrame * cframe4(0, -2, 0) * cframe3(math.rad(math.random(-5, 5)), math.rad(math.random(-360, 360)), math.rad(math.random(-5, 5)))
                tbl8.MoveToPos = nil
                tbl8.Color = v14
                tbl8.Size2 = vector2(0.516, 0.516, 0.516) * math.random(8)
                tbl8.Transparency = 0
                tbl8.Transparency2 = 1
                tbl8.RotationX = 0
                tbl8.RotationY = 0
                tbl8.RotationZ = 0
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
            elseif n8 == 9 and not tbl7.Walking then
                local v17
                v16, v17 = fn13(position, cframe4(position, position - v7).LookVector, 4)
                local n15 = cframe4(v17) * cframe3(0, math.rad(math.random(360)), 0) * vector2(math.random(3, 6), 0, 0)
                local v18
                v16, v18 = fn13(n15 + v7, cframe4(n15, n15 - v7).LookVector, 5)
                tbl8.Time = math.random(20, 60)
                tbl8.EffectType = "Sphere"
                tbl8.Size = size * 1.5
                tbl8.CFrame = cframe4(v18 - v7 * 2) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                tbl8.MoveToPos = v18 + vector2(0, math.random(15, 25) / 5, 0)
                tbl8.Color = v8
                tbl8.Size2 = size2
                tbl8.Transparency = 0
                tbl8.Transparency2 = 1
                tbl8.RotationX = 0
                tbl8.RotationY = math.random(-25, 25) / 35
                tbl8.RotationZ = math.random(-25, 25) / 35
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
                tbl8.Time = math.random(20, 60)
                tbl8.EffectType = "Skull"
                tbl8.Size = size * 5.925
                tbl8.Size2 = size * 0.425
                tbl8.CFrame = cframe4(v18 - v7 * 2) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                tbl8.MoveToPos = v18 + vector2(0, math.random(25, 35) / 5, 0)
                tbl8.RotationY = math.random(-25, 25) / 35
                tbl8.RotationZ = math.random(-25, 25) / 35
                spawn2(fn15, tbl8)
            elseif n8 == 26 then
                local v17
                v16, v17 = fn13(position, cframe4(position, position - v7).LookVector, 4)
                local n15 = cframe4(v17) * cframe3(0, math.rad(math.random(360)), 0) * vector2(math.random(3, 6), 0, 0)
                fn13(n15 + v7, cframe4(n15, n15 - v7).LookVector, 5)
                tbl8.EffectType = "Sphere"
                tbl8.Time = 30
                tbl8.Size = v6 * 0.5
                tbl8.CFrame = cframe4(v17) * cframe3(0, math.rad(math.random(360)), 0) * cframe4(0, 0, math.random(3, 15)) * cframe3(math.rad(math.random(-15, 15)), 0, math.rad(math.random(-15, 15)))
                tbl8.MoveToPos = nil
                tbl8.Color = v8
                tbl8.Size2 = vector2(0.2, 25, 0.2)
                tbl8.Transparency = 0.3
                tbl8.Transparency2 = 1
                tbl8.RotationX = 0
                tbl8.RotationY = math.random(-1, 1) * 5
                tbl8.RotationZ = 0
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
            elseif n8 == 27 then
                local v17
                v16, v17 = fn13(position, cframe4(position, position - v7).LookVector, 4)
                local n15 = cframe4(v17) * cframe3(0, math.rad(math.random(360)), 0) * vector2(math.random(3, 6), 0, 0)
                local v18
                v16, v18 = fn13(n15 + v7, cframe4(n15, n15 - v7).LookVector, 5)
                tbl8.EffectType = "Sphere"
                tbl8.Time = 30
                tbl8.Size = v6 * 0.5
                tbl8.CFrame = cframe4(v17) * cframe3(0, math.rad(math.random(360)), 0) * cframe4(0, 0, math.random(3, 15)) * cframe3(math.rad(math.random(-15, 15)), 0, math.rad(math.random(-15, 15)))
                tbl8.MoveToPos = nil
                tbl8.Color = v8
                tbl8.Size2 = vector2(0.2, 25, 0.2)
                tbl8.Transparency = 0.3
                tbl8.Transparency2 = 1
                tbl8.RotationX = 0
                tbl8.RotationY = math.random(-1, 1) * 5
                tbl8.RotationZ = 0
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
                tbl8.Time = math.random(20, 60)
                tbl8.Size = size * 1.5
                tbl8.Size2 = size2
                tbl8.Transparency = 0
                tbl8.CFrame = cframe4(v18 - v7 * 2) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                tbl8.MoveToPos = v18 + v7 * math.random(3, 5)
                tbl8.RotationY = math.random(-25, 25) / 35
                tbl8.RotationZ = math.random(-25, 25) / 35
                spawn2(fn15, tbl8)
                tbl8.Time = 12
                tbl8.EffectType = "Block"
                tbl8.Size = size
                tbl8.Transparency = 0.5
                tbl8.CFrame = tbl3.RightArm.CFrame * cframe4(0, -1.45, 0)
                tbl8.RotationX = 0
                tbl8.RotationY = 0
                tbl8.RotationZ = 0
                spawn2(fn15, tbl8)
                tbl8.Time = math.random(20, 60)
                tbl8.EffectType = "Skull"
                tbl8.Size = size * 5.925
                tbl8.Size2 = size * 0.425
                tbl8.Transparency = 0
                tbl8.CFrame = cframe4(v18 - vector2(0, 2, 0)) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360)))
                tbl8.MoveToPos = v18 + vector2(0, math.random(25, 35) / 5, 0)
                tbl8.RotationY = math.random(-25, 25) / 35
                tbl8.RotationZ = math.random(-25, 25) / 35
                spawn2(fn15, tbl8)
            elseif n8 == 77543 then
                tbl8.EffectType = "Sphere"
                tbl8.Time = 90
                tbl8.Size = size * 0.1
                tbl8.CFrame = cFrame * cframe4(math.random(-15, 15), math.random(-2, 13), math.random(-15, 15))
                tbl8.MoveToPos = nil
                tbl8.Color = color3(255, 255, 255)
                tbl8.Size2 = size * 0.1
                tbl8.Transparency = 0
                tbl8.Transparency2 = 1
                tbl8.RotationX = 0
                tbl8.RotationY = 0
                tbl8.RotationZ = 0
                tbl8.Material = "Neon"
                spawn2(fn15, tbl8)
                tbl8.CFrame = cFrame * cframe4(math.random(-15, 15), math.random(-2, 13), math.random(-15, 15))
                spawn2(fn15, tbl8)
            end
        end))

        while flag do
            wait2()

            if n8 == -1 then
                tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
            elseif n8 == 0 then
                if math.random(20) == 1 then
                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(math.random(500)), math.rad(math.random(500)), math.rad(math.random(500))), 1)
                end

                if tbl7.Walking then
                    tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0.5 * math.cos(n9 / 50), 0, -0.5 * math.sin(n9 / 50)) * cframe3(math.rad(40), 0, 0), 0.25)
                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, -0.25, 0) * cframe3(math.rad(-40), 0, 0), 0.25)
                    tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(5 + 2 * math.cos(n9 / 19))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                    tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(-5 - 2 * math.cos(n9 / 19))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-20 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(5 * math.cos(n9 / 37)), 0, 0), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-20 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                else
                    tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0.5 * math.cos(n9 / 50), 0, -0.5 * math.sin(n9 / 50)), 0.25)
                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), 0, 0), 0.25)
                    tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(135 + 8.5 * math.cos(n9 / 50)), 0, math.rad(25)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                    tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(25 + 8.5 * math.cos(n9 / 50)), 0, math.rad(-25 - 5 * math.cos(n9 / 25))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(5 * math.cos(n9 / 37)), 0, 0), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                end

                tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
            elseif n8 == 1 then
                if tbl7.Walking then
                    tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.5 * math.sin(n9 / 50)) * cframe3(math.rad(20), 0, 0), 0.25)
                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0, 0.25)
                    tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-41.6 - 4 * math.sin(n9 / 50)), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.25)
                    tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.sin(n9 / 50))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-20), math.rad(80), math.rad(10 + 10 * math.sin(n9 / 50))), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(math.rad(-10), math.rad(-80), math.rad(-10 - 10 * math.sin(n9 / 50))), 0.25)
                else
                    tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.5 * math.sin(n9 / 50)) * cframe3(math.rad(20), 0, 0), 0.25)

                    if tbl7.NeckSnap then
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 100)), 0), 1)
                        tbl7.NeckSnap = false
                    else
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 100)), 0), 0.25)
                    end

                    if math.random(60) == 1 then
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20 + math.random(-20, 20)), math.rad(10 * math.sin(n9 / 100) + math.random(-20, 20)), math.rad(math.random(-20, 20))), 1)
                        tbl7.NeckSnap = true
                    end

                    tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-41.6 - 4 * math.sin(n9 / 50)), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.25)
                    tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.sin(n9 / 50))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(10), math.rad(80), math.rad(10 * math.sin(n9 / 50))), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(math.rad(20), math.rad(-80), math.rad(-10 * math.sin(n9 / 50))), 0.25)
                end

                tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
            elseif n8 == 34 then
                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 3 + 0.5 * math.cos(n9 / 9)) * cframe3(math.rad(-2.5 * math.sin(n9 / 9)), 0, 0), 0.5)
                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * v5 * cframe3(math.rad(10 - 10 * math.sin(n9 / 9)), 0, 0), 0.5)
                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.25 * math.sin(n9 / 9), 0) * cframe3(0, 0, math.rad(10 + 10 * math.cos(n9 / 9))) * n2, 0.2333333333333333)
                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.25 * math.sin(n9 / 9), 0) * cframe3(0, 0, math.rad(-10 + 10 * math.cos(n9 / 9))) * n3, 0.2333333333333333)
                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-10), math.rad(80), math.rad(5 + 5 * math.sin(n9 / 9))), 0.5)
                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(0, math.rad(-80), math.rad(-5 - 5 * math.sin(n9 / 9))), 0.5)
            elseif n8 ~= 2 and n8 ~= 37 then
                if n8 == 3 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 0.5 * math.cos(n9 / 15)) * cframe3(math.rad(20 - 2.5 * math.sin(n9 / 15)), 0, 0), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(-10 - 10 * math.sin(n9 / 15)), 0, 0), 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.25 * math.sin(n9 / 15), 0) * cframe3(math.rad(-50 + 5 * math.sin(n9 / 15)), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.25 * math.sin(n9 / 15), 0) * cframe3(math.rad(110), 0, 0) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-10), math.rad(80), math.rad(5 + 5 * math.sin(n9 / 15))), 0.25)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(0, math.rad(-80), math.rad(-5 - 5 * math.sin(n9 / 15))), 0.25)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 0.5 * math.cos(n9 / 15)) * cframe3(math.rad(-2.5 * math.sin(n9 / 15)), 0, 0), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(10 - 10 * math.sin(n9 / 15)), 0, 0), 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.25 * math.sin(n9 / 15), 0) * cframe3(math.rad(135 + 5 * math.sin(n9 / 15)), 0, math.rad(25)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.25 * math.sin(n9 / 15), 0) * cframe3(0, 0, math.rad(-10 + 10 * math.cos(n9 / 15))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-10), math.rad(80), math.rad(5 + 5 * math.sin(n9 / 15))), 0.25)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(0, math.rad(-80), math.rad(-5 - 5 * math.sin(n9 / 15))), 0.25)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 4 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, math.cos(n9 / 25), -math.sin(n9 / 25)) * cframe3(math.rad(5 * math.sin(n9 / 25)), 0, math.rad(70)), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(0, 0, math.rad(-70)) * cframe3(math.rad(5 * math.cos(n9 / 25)), 0, 0), 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1, 0.5, -0.25) * cframe3(0, math.rad(-10), math.rad(-90)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-20 + 5 * math.sin(n9 / 25))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, math.cos(n9 / 25), -math.sin(n9 / 25)) * cframe3(math.rad(5 * math.sin(n9 / 25)), 0, 0), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(5 * math.cos(n9 / 25)), 0, 0), 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(15 - 5 * math.sin(n9 / 25))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-15 + 5 * math.sin(n9 / 25))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    end

                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.1 * math.sin(n9 / 25), -0.01) * cframe3(0, math.rad(80), 0), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5 - 0.25 * math.sin(n9 / 25), -0.51) * cframe3(math.rad(-10), math.rad(-80), 0), 0.25)
                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 9001.9742 then
                    if math.random(10) == 1 then
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(math.random(500)), math.rad(math.random(500)), math.rad(math.random(500))), 1)
                    end

                    if tbl7.Walking then
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(40 - 4.2 * math.sin(n9 / 16)), 0, 0), 0.26666666666666666)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(0 - 30 * math.sin(n9 / 16)), 0, math.rad(12)) * n2, 0.26666666666666666)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(0 + 30 * math.sin(n9 / 16)), 0, math.rad(-12)) * n3, 0.26666666666666666)
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1 + 0.1 * math.sin(n9 / 16)), 0.26666666666666666)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, 0 - 0.07 * math.sin(n9 / 16)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-5 + 30 * math.sin(n9 / 16))), 0.26666666666666666)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0 + 0.07 * math.sin(n9 / 16)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(5 + 30 * math.sin(n9 / 16))), 0.26666666666666666)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.15 * math.sin(n9 / 32)), 0.049999999999999996)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(40), math.rad(-10), 0), 0.049999999999999996)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(0, 0, math.rad(10 + 5 * math.sin(n9 / 24))) * n2, 0.049999999999999996)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-10 - 5 * math.sin(n9 / 24))) * n3, 0.049999999999999996)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.sin(n9 / 32), 0) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-8 + 2.5 * math.sin(n9 / 32)), 0, 0), 0.049999999999999996)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.sin(n9 / 32), 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-8 + 2.5 * math.sin(n9 / 32)), 0, 0), 0.049999999999999996)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 5 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0.125 * math.sin(n9 / 12), 0) * cframe3(math.rad(10 - 5 * math.cos(n9 / 12)), math.rad(-10 * math.cos(n9 / 12)), math.rad(-5 * math.cos(n9 / 12))), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(10 - 5 * math.cos(n9 / 12)), math.rad(10 * math.cos(n9 / 12)), math.rad(5 * math.cos(n9 / 12))), 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.2 * math.sin(n9 / 12), -0.25) * cframe3(math.rad(165 - 15 * math.cos(n9 / 12)), math.rad(-10 + 5 * math.sin(n9 / 12)), math.rad(10)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 - 0.15 * math.cos(n9 / 12), 0.5 * math.sin(n9 / 12)) * cframe3(math.rad(-30 * math.sin(n9 / 12)), math.rad(5 * math.cos(n9 / 12)), 0) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.9 - 0.2 * math.cos(n9 / 12), 0.5 * math.sin(n9 / 12)) * cframe3(math.rad(-10 - 40 * math.sin(n9 / 12)), math.rad(90 + 5 * math.cos(n9 / 12)), math.rad(2.5 * math.cos(n9 / 12))), 0.25)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.9 + 0.2 * math.cos(n9 / 12), -0.5 * math.sin(n9 / 12)) * cframe3(math.rad(-10 + 40 * math.sin(n9 / 12)), math.rad(-90 + 5 * math.cos(n9 / 12)), math.rad(2.5 * math.cos(n9 / 12))), 0.25)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 0.05 * math.cos(n9 / 12)) * cframe3(math.rad(15), 0, 0), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(-15 - 3 * math.cos(n9 / 12)), math.rad(5 - 5 * math.sin(n9 / 12)), 0), 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.1 * math.cos(n9 / 12), 0) * cframe3(math.rad(-53.75 + 1.75 * math.cos(n9 / 12)), 0, math.rad(5)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.1 * math.sin(n9 / 12), 0) * cframe3(math.rad(15), 0, math.rad(-5 + 5 * math.cos(n9 / 12))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(10), math.rad(80), 0), 0.25)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(20), math.rad(-80), 0), 0.25)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75), 0), 0.25)
                elseif n8 == 6 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 0 - 0.5 * math.sin(n9 / 9)) * cframe3(math.rad(45), 0, 0), 0.2333333333333333)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, -0.05, 0) * cframe3(math.rad(-45), 0, 0), 0.2333333333333333)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, -0.1) * cframe3(math.rad(-45), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.2333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(135), 0, 0) * tbl5.Defaults.LeftShoulder.C0, 0.2333333333333333)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-10), math.rad(80), math.rad(5 + 5 * math.sin(n9 / 9))), 0.5)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(0, math.rad(-80), math.rad(-5 - 5 * math.sin(n9 / 9))), 0.5)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 2 + 0.5 * math.cos(n9 / 12)) * cframe3(math.rad(-60 + 2.5 * math.sin(n9 / 12)), 0, math.rad(5 + 1 * math.sin(n9 / 12))), 0.3333333333333333)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(0 + 4.5 * math.sin(n9 / 12)), 0, math.rad(-5 - 2.5 * math.sin(n9 / 12))), 0.3333333333333333)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(15 - 5.5 * math.cos(n9 / 20))) * n2, 0.3333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.15, 0.5 + 0.05 * math.cos(n9 / 99), 0.4) * cframe3(math.rad(-43), math.rad(0 + 2.5 * math.sin(n9 / 99)), math.rad(45 - 7.5 * math.sin(n9 / 99))) * n3, 0.3333333333333333)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / 12), -0.05) * cframe3(math.rad(35 - 7.5 * math.sin(n9 / 12)), math.rad(75), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / 12), -0.05) * cframe3(math.rad(35 - 7.5 * math.sin(n9 / 12)), math.rad(-90), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 7 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-15, 25) - 2.5 * math.sin(n9 / 12)), math.rad(math.random(-15, 25)), math.rad(math.random(-15, 25))), 0.3333333333333333)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.55, 0.5, 0.5) * cframe3(math.rad(250), math.rad(20), math.rad(-80)) * tbl5.Defaults.RightShoulder.C0, 0.3333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-35 * math.cos(n9 / tbl7.WalkSpeed)), 0, math.rad(-5)) * tbl5.Defaults.LeftShoulder.C0, 0.11666666666666665)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                    else
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(7 + 6.5 * math.sin(n9 / 24)), math.rad(10 * math.sin(n9 / 24)), math.rad(6 * math.sin(n9 / 24))), 0.16666666666666666)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(120 + 6.5 * math.sin(n9 / 34)), math.rad(5 * math.sin(n9 / 34)), math.rad(10 * math.sin(n9 / 34))) * cframe3(math.rad(5), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.16666666666666666)
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 1.5 + 0.5 * math.cos(n9 / 32)) * cframe3(0, 0, math.rad(10)), 0.13333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(1), 0, math.rad(22)) * tbl5.Defaults.LeftShoulder.C0, 0.13333333333333333)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.4, -0.5) * cframe3(math.rad(0 + 6.5 * math.sin(n9 / 12)), math.rad(90), math.rad(40 * math.sin(n9 / 34))) * cframe3(math.rad(-3), math.rad(0 - 1 * math.cos(n9 / 36)), math.rad(-10 - 2 * math.cos(n9 / 39))), 0.2)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(10 + 4.6 * math.sin(n9 / 12)), math.rad(-90), math.rad(20 * math.sin(n9 / 34))) * cframe3(math.rad(-3), math.rad(0 - 1 * math.cos(n9 / 36)), math.rad(10 + 6 * math.cos(n9 / 31))), 0.2)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 8 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.25 * math.cos(n9 / 63) + 0.92 * math.sin(n9 / 95), 0, 1 + 1 * math.sin(n9 / 53)) * cframe3(math.rad(70), math.rad(0 - tbl3.Torso.RotVelocity.y), math.rad(0 - tbl3.Torso.RotVelocity.Y * 4.5 + 3 * math.cos(n9 / 47))), 0.049999999999999996)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.049999999999999996)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(0, 0, math.rad(12 - 4.1 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-12 + 4.1 * math.sin(n9 / 12))) * n3, 0.049999999999999996)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-10 - 2.5 * math.sin(n9 / 21)), math.rad(90), 0), 0.049999999999999996)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 51)), math.rad(-90), 0), 0.049999999999999996)
                    else
                        if math.random(3) == 1 then
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000))), 0.3333333333333333)
                        end

                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 2 + 0.5 * math.cos(n9 / 32)) * cframe3(math.rad(-25 + 2 * math.cos(n9 / 42)), 0, 0), 0.3333333333333333)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(-2.5 + 1 * math.cos(n9 / 12)), math.rad(math.random(-5, 5)), 0), 0.3333333333333333)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(15 - 5.5 * math.cos(n9 / 20))) * n2, 0.3333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(-15 + 5.5 * math.cos(n9 / 20))) * n3, 0.3333333333333333)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.2) * cframe3(math.rad(-30 + 2 * math.cos(n9 / 32)), math.rad(80), 0), 0.3333333333333333)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.2) * cframe3(math.rad(-30 + 2 * math.cos(n9 / 46)), math.rad(-80), 0), 0.3333333333333333)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 77543 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.25 * math.cos(n9 / 63) + 0.92 * math.sin(n9 / 95), 0, 1 + 1 * math.sin(n9 / 53)) * cframe3(math.rad(70), math.rad(0 - tbl3.Torso.RotVelocity.y), math.rad(0 - tbl3.Torso.RotVelocity.Y * 4.5 + 3 * math.cos(n9 / 47))), 0.049999999999999996)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.049999999999999996)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(0, 0, math.rad(12 - 4.1 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-12 + 4.1 * math.sin(n9 / 12))) * n3, 0.049999999999999996)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-10 - 2.5 * math.sin(n9 / 21)), math.rad(90), 0), 0.049999999999999996)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 51)), math.rad(-90), 0), 0.049999999999999996)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 2 + 0.5 * math.cos(n9 / 32)) * cframe3(math.rad(-25 + 2 * math.cos(n9 / 42)), 0, 0), 0.3333333333333333)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(-2.5 + 1 * math.cos(n9 / 12)), math.rad(math.random(-5, 5)), 0), 0.3333333333333333)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(15 - 5.5 * math.cos(n9 / 20))) * n2, 0.3333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(-15 + 5.5 * math.cos(n9 / 20))) * n3, 0.3333333333333333)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.2) * cframe3(math.rad(-30 + 2 * math.cos(n9 / 32)), math.rad(80), 0), 0.3333333333333333)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.2) * cframe3(math.rad(-30 + 2 * math.cos(n9 / 46)), math.rad(-80), 0), 0.3333333333333333)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 == 9 then
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.175 + 0.025 * math.cos(n9 / 3.5) + -math.sin(n9 / 3.5) / 7) * cframe3(math.rad(9 - 2.5 * math.cos(n9 / 3.5)), 0, math.rad(10 * math.cos(n9 / 7))), 0.15)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(0 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15))), 0.11666666666666665)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.925 - 0.5 * math.cos(n9 / 7) / 2, 0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 - 35 * math.cos(n9 / 7)) + -math.sin(n9 / 7) / 2.5, math.rad(90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 + 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.925 + 0.5 * math.cos(n9 / 7) / 2, -0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 + 35 * math.cos(n9 / 7)) + math.sin(n9 / 7) / 2.5, math.rad(-90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 - 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-60 - 5 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12)), math.rad(5 + 2.5 * math.cos(n9 / 12))) * n2, 0.3333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0.5 + 0.05 * math.sin(n9 / 30), 0.025 * math.cos(n9 / 20)) * cframe3(math.rad(-70) * math.cos(n9 / 7), math.rad(-90), math.rad(-5)), 0.1)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, -0.1, -0.1 + 0.05 * math.cos(n9 / 12)) * cframe3(math.rad(15), 0, 0), 0.049999999999999996)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(15 - 5 * math.sin(n9 / 25))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.025 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(0 + 7.5 * math.sin(n9 / 12)), math.rad(-12 - 7.5 * math.sin(n9 / 12))) * tbl5.Defaults.LeftShoulder.C0, 0.049999999999999996)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(20), math.rad(90), 0) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(5), math.rad(-90), 0) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(-10 - 2.5 * math.sin(n9 / 10)), math.rad(20 * math.cos(n9 / 10))), 0.3333333333333333)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                elseif n8 ~= 10 and n8 ~= 9001.2 then
                    if n8 == 11 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.5 * math.sin(n9 / 25) * 1) * cframe3(math.rad(20), 0, 0), 0.25)

                            if flag4 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0, 1)
                                flag4 = false
                            else
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0, 0.25)
                            end

                            if math.random(math.floor(15.5)) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(math.random(-20, 20)), math.rad(math.random(-20, 20)), math.rad(math.random(-20, 20))), 1)
                                flag4 = true
                            end

                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-10), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.cos(n9 / 25))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, 0) * cframe3(math.rad(-20), math.rad(80), math.rad(10 + 10 * math.cos(n9 / 25))), 0.25)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-10), math.rad(-80), math.rad(-10 - 10 * math.cos(n9 / 25))), 0.25)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.5 * math.sin(n9 / 25) * 1) * cframe3(math.rad(20), 0, 0), 0.25)

                            if flag4 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 50)), 0), 1)
                                flag4 = false
                            else
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 50)), 0), 0.25)
                            end

                            if math.random(math.floor(15.5)) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20 + math.random(-20, 20)), math.rad(10 * math.sin(n9 / 50) + math.random(-20, 20)), math.rad(math.random(-20, 20))), 1)
                                flag4 = true
                            end

                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-10), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.cos(n9 / 25))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, 0) * cframe3(math.rad(10), math.rad(80), math.rad(10 + 10 * math.cos(n9 / 25))), 0.25)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(20), math.rad(-80), math.rad(-10 - 10 * math.cos(n9 / 25))), 0.25)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 12 then
                        if tbl7.Walking then
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.25, -0.5) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-2.5), 0, math.rad(-20)), 0.2)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-2.5), 0, math.rad(20)), 0.2)
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, -0.5, 0.5 + 0.1 * math.cos(n9 / 28)) * cframe3(math.rad(75), 0, 0), 0.2)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(-20), 0, 0), 0.2)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(30 + 2.5 * math.cos(n9 / 28))), 0.2)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-30), 0, math.rad(-30 - 2.5 * math.cos(n9 / 28))), 0.2)
                        else
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.25, -0.5) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-2.5), 0, math.rad(-10)), 0.1)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-2.5), 0, math.rad(10)), 0.1)
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 1.5 + 0.1 * math.cos(n9 / 28)) * cframe3(math.rad(0 - 1 * math.cos(n9 / 34)), 0, 0), 0.1)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(15), 0, 0), 0.1)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(10), 0, math.rad(20 + 2.5 * math.cos(n9 / 28))), 0.1)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(10), 0, math.rad(-20 - 2.5 * math.cos(n9 / 28))), 0.1)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 13 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.25 * math.cos(n9 / 63) + 0.92 * math.sin(n9 / 95), 0, 1 + 1 * math.sin(n9 / 53)) * cframe3(math.rad(70), math.rad(0 - tbl3.Torso.RotVelocity.y), math.rad(0 - tbl3.Torso.RotVelocity.Y * 4.5 + 3 * math.cos(n9 / 47))), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(0, 0, math.rad(12 - 4.1 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-12 + 4.1 * math.sin(n9 / 12))) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-10 - 2.5 * math.sin(n9 / 21)), math.rad(90), 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 51)), math.rad(-90), 0), 0.049999999999999996)
                        else
                            if math.random(2) == 1 then
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1, 0.5, -0.6) * cframe3(math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000))) * n2, 0.049999999999999996)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0.5, -0.6) * cframe3(math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000))) * n3, 0.049999999999999996)
                            end

                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 3 + 1 * math.sin(n9 / 26)) * cframe3(math.rad(25 - 2.5 * math.sin(n9 / 24)), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(-15 - 2.5 * math.sin(n9 / 12 * 5)), 0, math.rad(math.random(-5, 5))), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1, 0.5, -0.6) * cframe3(math.rad(165), 0, math.rad(-50)) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0.5, -0.6) * cframe3(math.rad(165), 0, math.rad(50)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-70 - 2.5 * math.sin(n9 / 32)), math.rad(90), 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-70 - 2.5 * math.sin(n9 / 16)), math.rad(-90), 0), 0.049999999999999996)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 14 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.175 + 0.025 * math.cos(n9 / 3.5) + -math.sin(n9 / 3.5) / 7 * 1) * cframe3(math.rad(26 - 4.5 * math.cos(n9 / 3.5)), 0 - tbl3.Torso.RotVelocity.Y / 75, math.rad(15 * math.cos(n9 / 7))), 0.15)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(25 + math.random(-5, 5) - 4 * math.cos(n9 / 12)), math.rad(math.random(-5, 5)), math.rad(15)), 0.3333333333333333)

                            if math.random(5) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(0 + math.random(-25, 25) - 4 * math.cos(n9 / 12)), math.rad(math.random(-25, 25)), 0), 0.5)
                            end

                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.925 - 0.5 * math.cos(n9 / 7) / 2 * 1, 0.7 * math.cos(n9 / 7) / 2 * 1) * cframe3(math.rad(-15 - 55 * math.cos(n9 / 7)) - tbl3.RightLeg.RotVelocity.Y / 75 + -math.sin(n9 / 7) / 2.5, math.rad(90 - 0.1 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 + 0.1 * math.cos(n9 / 7)), 0, 0), 0.3)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.925 + 0.5 * math.cos(n9 / 7) / 2 * 1, -0.7 * math.cos(n9 / 7) / 2 * 1) * cframe3(math.rad(-15 + 55 * math.cos(n9 / 7)) + tbl3.LeftLeg.RotVelocity.Y / 75 + math.sin(n9 / 7) / 2.5, math.rad(-90 - 0.1 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 - 0.1 * math.cos(n9 / 7)), 0, 0), 0.3)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.2 * math.sin(n9 / 12), -0.25) * cframe3(math.rad(165 - 15 * math.cos(n9 / 12)), math.rad(-10 + 5 * math.sin(n9 / 12)), math.rad(10)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0.5 + 0.05 * math.sin(n9 / 30) * 1, -0.34 * math.cos(n9 / 7 * 1)) * cframe3(math.rad(-110) * math.cos(n9 / 7), math.rad(-90), math.rad(-13) + tbl3.LeftArm.RotVelocity.Y / 75), 0.15)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.03 + 0.05 * math.cos(n9 / 12)) * cframe3(0, 0, math.rad(-35)), 0.2)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(25 + math.random(-5, 5) - 4 * math.cos(n9 / 12)), math.rad(math.random(-5, 5)), math.rad(15)), 0.2)

                            if math.random(5) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(0 + math.random(-25, 25) - 4 * math.cos(n9 / 12)), math.rad(math.random(-25, 25)), 0), 0.5)
                            end

                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(15 - 5 * math.sin(n9 / 25))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.025 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(0 + 7.5 * math.sin(n9 / 12)), math.rad(-12 - 7.5 * math.sin(n9 / 12))) * n3, 0.03)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(95), 0) * cframe3(math.rad(-15), 0, 0), 0.2)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(-55), 0) * cframe3(math.rad(-12), 0, 0), 0.2)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 15 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, n4 * cframe4(0, 0, 0 + 0.05 * math.cos(n9 / 12)) * cframe3(math.rad(20), math.rad(0 + 2.5 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12))), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n5 * cframe4(0, 0, 0) * cframe3(math.rad(-20 - 3 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-70 - 5 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12)), math.rad(5 + 2.5 * math.cos(n9 / 12))) * n6, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0 - 0.2 * math.cos(n9 / 12)) * cframe3(math.rad(20 + 45 * math.cos(n9 / 12)), math.rad(0 - 10 * math.cos(n9 / 12)), math.rad(0 + 2.5 * math.cos(n9 / 12))) * n7, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.925 - 0.5 * math.cos(n9 / 7) / 2, 0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 - 35 * math.cos(n9 / 7)) + -math.sin(n9 / 7) / 2.5, math.rad(90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 + 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.925 + 0.5 * math.cos(n9 / 7) / 2, -0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 + 35 * math.cos(n9 / 7)) + math.sin(n9 / 7) / 2.5, math.rad(-90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 - 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.05 * math.cos(n9 / 12)) * cframe3(0, 0, math.rad(-0.0)), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(20 - 2.5 * math.sin(n9 / 12)), 0, math.rad(30 * math.cos(n9 / 12))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-41.6 - 4 * math.sin(n9 / 50)), 0, 0) * n2, 0.2333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.sin(n9 / 50))) * n3, 0.2333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-8), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-8), 0, 0), 0.3333333333333333)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 16 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 3 - 0.5 * math.sin(n9 / 50)) * cframe3(math.rad(20), 0, 0), 0.2333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n, 0.2333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-41.6 - 4 * math.sin(n9 / 50)), 0, 0) * n2, 0.2333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.sin(n9 / 50))) * n3, 0.2333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-20), math.rad(80), math.rad(10 + 10 * math.sin(n9 / 50))), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(math.rad(-10), math.rad(-80), math.rad(-10 - 10 * math.sin(n9 / 50))), 0.3333333333333333)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.05 * math.cos(n9 / 12)) * cframe3(0, 0, math.rad(-0.0)), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(20 - 2.5 * math.sin(n9 / 12)), 0, math.rad(30 * math.cos(n9 / 12))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-41.6 - 4 * math.sin(n9 / 50)), 0, 0) * n2, 0.2333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(20), 0, math.rad(-10 - 10 * math.sin(n9 / 50))) * n3, 0.2333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-8), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-8), 0, 0), 0.3333333333333333)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 17 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0.10000000000000009) * cframe3(math.rad(15 - 1 * math.sin(n9 / (tbl7.WalkSpeed / 2))), 0, 0), 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.25, 0.5, 0.5) * cframe3(math.rad(-35), math.rad(25 - 2.5 * math.sin(n9 / tbl7.WalkSpeed)), math.rad(55 - 2.5 * math.sin(n9 / tbl7.WalkSpeed))) * n3, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.925 - 0.5 * math.cos(n9 / 7) / 2, 0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 - 35 * math.cos(n9 / 7)) + -math.sin(n9 / 7) / 2.5, math.rad(90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 + 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.925 + 0.5 * math.cos(n9 / 7) / 2, -0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 + 35 * math.cos(n9 / 7)) + math.sin(n9 / 7) / 2.5, math.rad(-90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 - 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 - 0.04 * math.sin(n9 / 24) * 1, 0 + 0.04 * math.sin(n9 / 12) * 1, 0 + 0.05 * math.cos(n9 / 12)) * cframe3(math.rad(0 - 2.5 * math.sin(n9 / 12)), math.rad(0 - 2.5 * math.sin(n9 / 24)), 0), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0.10000000000000009) * cframe3(math.rad(25 - 4 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.25, 0.5, 0.5) * cframe3(math.rad(-35), math.rad(25 - 2.5 * math.sin(n9 / 12)), math.rad(55 - 2.5 * math.sin(n9 / 12))) * n3, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 + 0.06 * math.sin(n9 / 24) - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(0 - 2.5 * math.sin(n9 / 12)), math.rad(75), 0) * cframe3(math.rad(-2 - 2.5 * math.sin(n9 / 24)), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.06 * math.sin(n9 / 24) - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(0 - 2.5 * math.sin(n9 / 12)), math.rad(-75), 0) * cframe3(math.rad(-2 + 2.5 * math.sin(n9 / 24)), 0, 0), 0.3333333333333333)
                        end

                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(15 - 5 * math.sin(n9 / 25))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 18 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 4 + 0.6 * math.cos(n9 / 12)) * cframe3(math.rad(20), 0, 0), 0.19999999999999998)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.16666666666666666)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-20), 0, math.rad(30)) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-20), 0, math.rad(-30)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.8, -0.01) * cframe3(0, math.rad(90), math.rad(-25 + 10 * math.cos(n9 / 12))), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.8, -0.01) * cframe3(0, math.rad(-90), math.rad(20 - 10 * math.cos(n9 / 12))), 0.049999999999999996)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 4 + 0.6 * math.cos(n9 / 12)) * cframe3(math.rad(-10), math.rad(5), 0), 0.19999999999999998)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(20 - 2.5 * math.sin(n9 / 12)), math.rad(-5), 0), 0.16666666666666666)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(20), math.rad(-20), math.rad(30)) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-20), math.rad(20), math.rad(-30)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.8, -0.01) * cframe3(0, math.rad(90), math.rad(25 + 10 * math.cos(n9 / 12))), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.8, -0.01) * cframe3(0, math.rad(-90), math.rad(-10 - 10 * math.cos(n9 / 12))), 0.049999999999999996)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 90 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 2 - 0.1 * math.cos(n9 / 15)) * cframe3(math.rad(30), 0, 0), 0.16666666666666666)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0, 0.25)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.45 - 0.05 * math.cos(n9 / 12), 0) * cframe3(math.rad(-30), 0, math.rad(15 - 7.5 * math.cos(n9 / 12))) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.45 - 0.05 * math.cos(n9 / 12), 0.3) * cframe3(math.rad(-30), 0, math.rad(-15 + 7.5 * math.cos(n9 / 12))) * n3, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-15 - 2.5 * math.cos(n9 / 12)), math.rad(80), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5, -0.5) * cframe3(math.rad(-25 - 2.5 * math.cos(n9 / 12)), math.rad(-80), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, -0.1, -0.1 + 0.05 * math.cos(n9 / 12)) * cframe3(math.rad(15), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.025 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(0 - 7.5 * math.sin(n9 / 12)), math.rad(12 + 7.5 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-0.7, 0.5, -0.3) * cframe3(math.rad(-200), 0, math.rad(30)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(20), math.rad(90), 0) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(math.rad(5), math.rad(-90), 0) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(25 + math.random(-5, 5) - 4 * math.cos(n9 / 12)), math.rad(math.random(-5, 5)), math.rad(15)), 0.3333333333333333)

                            if math.random(10) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(0 + math.random(-25, 25) - 4 * math.cos(n9 / 12)), math.rad(math.random(-25, 25)), 0), 0.5)
                            end
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 19 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 3 + 0.5 * math.cos(n9 / 22)) * cframe3(math.rad(20), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.1, -0.4) * cframe3(math.rad(150), 0, 0) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-0.45, 0.5, -1) * cframe3(math.rad(60), 0, math.rad(80)) * n3, 0.11666666666666665)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, 0) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-8), 0, math.rad(-15)), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-8), 0, math.rad(15)), 0.049999999999999996)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 3 + 0.5 * math.cos(n9 / 22)), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(0 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.2, 0.5 + 0.05 * math.sin(n9 / 24), -0.7) * cframe3(math.rad(180), 0, 0) * cframe3(math.rad(5), 0, 0) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-0.45, 0.5, -1) * cframe3(math.rad(90), 0, math.rad(90)) * n3, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.8, -0.01) * cframe3(0, math.rad(70), math.rad(-20 + 10 * math.cos(n9 / 22))) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.8, -0.01) * cframe3(0, math.rad(-70), math.rad(25 - 10 * math.cos(n9 / 22))) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 20 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 - 0.25 * math.cos(n9 / 63) + 0.92 * math.sin(n9 / 95), 0, 4 - 2 * math.sin(n9 / 53)) * cframe3(math.rad(70), math.rad(0 - tbl3.Torso.RotVelocity.y), math.rad(0 - tbl3.Torso.RotVelocity.Y * 4.5 + 3 * math.cos(n9 / 47))), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(0, 0, math.rad(12 - 4.1 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-0.75, 0.5, 0.5) * cframe3(math.rad(-25 + math.random(-23, 23)), math.rad(0 + math.random(-23, 23)), math.rad(45 + math.random(-23, 23))) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-10 - 2.5 * math.sin(n9 / 21)), math.rad(90), 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 51)), math.rad(-90), 0), 0.049999999999999996)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 2 + 1 * math.cos(n9 / 18)), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.05 * math.sin(n9 / 12), 0) * cframe3(math.rad(160 + 4 * math.cos(n9 / 62)), 0, math.rad(15 - 3 * math.cos(n9 / 12))) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.05 * math.sin(n9 / 12), 0) * cframe3(0, 0, math.rad(-15 + 3 * math.cos(n9 / 12))) * n3, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, 0) * cframe3(math.rad(-17 + 9.4 * math.cos(n9 / 26)), math.rad(80), 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5, -0.5) * cframe3(math.rad(-22 + 10.8 * math.cos(n9 / 32)), math.rad(-80), 0), 0.3333333333333333)

                            if math.random(32) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-100000, 100000)), math.rad(math.random(-99999, 99999)), math.rad(math.random(-200, 48375935))), 0.3333333333333333)
                            end

                            if math.random(20) == 1 then
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.05 * math.sin(n9 / 12), 0) * cframe3(math.rad(math.random(-90, 90)), math.rad(math.random(-30, 30)), math.rad(math.random(-50, 50))) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.05 * math.sin(n9 / 12), 0) * cframe3(math.rad(math.random(-10000, 10000)), math.rad(math.random(-900, 900)), math.rad(math.random(-20, 20))) * n3, 0.3333333333333333)
                            end
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 21 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0.5 * math.cos(n9 / 50), 0, -0.5 * math.sin(n9 / 50)) * cframe3(math.rad(40), 0, 0), 0.25)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, -0.25, 0) * cframe3(math.rad(-40), 0, 0), 0.25)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(5 + 2 * math.cos(n9 / 19))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(-5 - 2 * math.cos(n9 / 19))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-20 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(5 * math.cos(n9 / 37)), 0, 0), 0.25)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-20 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.05 * math.cos(n9 / 12)), 0.26666666666666666)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(-1 + -2 * math.cos(n9 / 32)), 0, math.rad(10)), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(40.5), 0, math.rad(10)) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.45, 0.4, 0.5) * cframe3(math.rad(25), 0, math.rad(35)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.025 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(83), 0), 0.26666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(-83), 0), 0.26666666666666666)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75), 0), 0.25)
                    elseif n8 == 22 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(5 - 8 * math.sin(n9 / (tbl7.WalkSpeed / 2))), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.1, -0.4) * cframe3(math.rad(150), 0, 0) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-60 * math.cos(n9 / tbl7.WalkSpeed)), 0, math.rad(-5)) * n3, 0.11666666666666665)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.7) * cframe3(math.rad(math.random(-15, 15)), math.rad(math.random(-15, 15)), math.rad(math.random(-15, 15))), 0.11666666666666665)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(30 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15))), 0.11666666666666665)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15)), math.rad(-30 + math.random(-15, 15))) * n2, 0.11666666666666665)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(160 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15)), math.rad(30 + math.random(-15, 15))) * n3, 0.11666666666666665)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(0, math.rad(90), 0), 0.11666666666666665)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-60), 0, 0) * cframe3(0, math.rad(-90), 0), 0.11666666666666665)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 23 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(5 - 8 * math.sin(n9 / (tbl7.WalkSpeed / 2))), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, -0.03) * cframe3(math.rad(180), math.rad(-15), 0) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-60 * math.cos(n9 / tbl7.WalkSpeed)), 0, math.rad(-5)) * n3, 0.11666666666666665)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.05 * math.cos(n9 / 12)), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(0 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, -0.03) * cframe3(math.rad(180), math.rad(-15), 0) * n2, 0.049999999999999996)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.45, 0.4, 0.5) * cframe3(math.rad(25), 0, math.rad(35)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(75), 0) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), -0.01) * cframe3(0, math.rad(-75), 0) * cframe3(math.rad(-8), 0, 0), 0.049999999999999996)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 24 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, n4 * cframe4(0, 0, 0 + 0.25 * math.cos(n9 / 12)) * cframe3(math.rad(15 + 2.5 * math.sin(n9 / 12)), 0, math.rad(2.5 + 2.5 * math.sin(n9 / 12))), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n5 * cframe4(0, 0, 0) * cframe3(math.rad(-10 + 4.5 * math.sin(n9 / 12)), 0, math.rad(-2.5 - 2.5 * math.sin(n9 / 12))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1, 0.5 + 0.025 * math.cos(n9 / 12), -1) * cframe3(0, math.rad(0 - 7.5 * math.sin(n9 / 12)), math.rad(-90 + 7.5 * math.sin(n9 / 12))) * n6, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0 + 0.025 * math.cos(n9 / 12), -1) * cframe3(math.rad(25), math.rad(0 + 7.5 * math.sin(n9 / 12)), math.rad(90 - 7.5 * math.sin(n9 / 12))) * n7, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-25 - 2.5 * math.sin(n9 / 12)), math.rad(75), 0) * cframe3(math.rad(-8 - 5.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5, -0.5) * cframe3(math.rad(-2.5 * math.sin(n9 / 12)), math.rad(-90), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, n4 * cframe4(0, 0, 0 + 0.25 * math.cos(n9 / 12)) * cframe3(math.rad(4 + 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n5 * cframe4(0, 0, 0) * cframe3(math.rad(15 + 4.5 * math.sin(n9 / 12)), 0, math.rad(0 - 4 * math.sin(n9 / 12))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1, 0.5 + 0.025 * math.cos(n9 / 12), -1) * cframe3(0, math.rad(0 - 7.5 * math.sin(n9 / 12)), math.rad(-90 + 7.5 * math.sin(n9 / 12))) * n6, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0 + 0.025 * math.cos(n9 / 12), -1) * cframe3(math.rad(25), math.rad(0 + 7.5 * math.sin(n9 / 12)), math.rad(90 - 7.5 * math.sin(n9 / 12))) * n7, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-7.5 * math.sin(n9 / 12)), math.rad(75), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5, -0.5) * cframe3(math.rad(-7.5 * math.sin(n9 / 12)), math.rad(-90), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 25 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.25 * math.cos(n9 / 12)) * cframe3(math.rad(25 + 2.5 * math.sin(n9 / 12)), 0, math.rad(25)), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(-25 + 4.5 * math.sin(n9 / 12)), 0, math.rad(-25)), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.25, 0.35 + 0.15 * math.cos(n9 / 12), 0) * cframe3(math.rad(110), math.rad(-15 - 2.5 * math.sin(n9 / 12)), math.rad(35 + 7.5 * math.sin(n9 / 12))) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.25, 0.5, 0.5) * cframe3(math.rad(-45), 0, math.rad(45)) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-25 - 2.5 * math.sin(n9 / 12)), math.rad(75), 0) * cframe3(math.rad(-8 - 5.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5, -0.5) * cframe3(math.rad(-2.5 * math.sin(n9 / 12)), math.rad(-90), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                        else
                            if math.random(5) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe3(math.rad(25 + math.random(-1, 1)), math.rad(math.random(-1, 1)), math.rad(math.random(-1, 1))), 0.6)
                            end

                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.25 * math.cos(n9 / 12)) * cframe3(math.rad(4 + 2.5 * math.sin(n9 / 12)), 0, math.rad(25)), 0.3333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(0 + 4.5 * math.sin(n9 / 12)), 0, math.rad(-25)), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.25, 0.35 + 0.15 * math.cos(n9 / 12), 0) * cframe3(math.rad(110), math.rad(-15 - 2.5 * math.sin(n9 / 12)), math.rad(35 + 7.5 * math.sin(n9 / 12))) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(5), 0, math.rad(-15 + -10 * math.sin(n9 / 12))) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-2.5 * math.sin(n9 / 12)), math.rad(75), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.5, -0.5) * cframe3(math.rad(-2.5 * math.sin(n9 / 12)), math.rad(-90), 0) * cframe3(math.rad(-8 - 2.5 * math.sin(n9 / 12)), 0, 0), 0.3333333333333333)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 26 then
                        if math.random(1) == 1 then
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(math.random(500)), math.rad(math.random(500)), math.rad(math.random(500))), 1)
                        end

                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-15, 25) - 2.5 * math.sin(n9 / 12)), math.rad(math.random(-15, 25)), math.rad(math.random(-15, 25))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.55, 0.5, 0.5) * cframe3(math.rad(250), math.rad(20), math.rad(-80)) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-35 * math.cos(n9 / tbl7.WalkSpeed)), 0, math.rad(-5)) * n3, 0.11666666666666665)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -1.3 + 0.1 * math.cos(n9 / 24)) * cframe3(math.rad(0 - 4 * math.sin(n9 / 24)), math.rad(0 + 1 * math.cos(n9 / 24)), math.rad(-10)), 0.03333333333333333)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(7 - 2 * math.sin(n9 / 20)), math.rad(-20), 0), 0.03333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, 0.1 - 0.1 * math.cos(n9 / 24) - math.rad(0 + 1 * math.cos(n9 / 24)), -0.3) * cframe3(math.rad(13 - 6 * math.sin(n9 / 24)), math.rad(90), 0), 0.03333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1.3 - 0.1 * math.cos(n9 / 24) + math.rad(0 + 1 * math.cos(n9 / 24)), -0.15) * cframe3(math.rad(-90 - 6 * math.sin(n9 / 24)), math.rad(-90), 0), 0.03333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(0.8, 0.4 + 0.1 * math.sin(n9 / 35), 0.5) * cframe3(math.rad(90), math.rad(90), 0), 0.03333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(0.3, 0.7 + 0.1 * math.sin(n9 / 35), -1.5) * cframe3(math.rad(80), math.rad(0 + 4 * math.sin(n9 / 35)), math.rad(50 + 3 * math.sin(n9 / 35))), 0.03333333333333333)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 27 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(2) - 2.5 * math.sin(n9 / 12)), math.rad(math.random(2)), math.rad(math.random(2))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(35 * math.cos(n9 / tbl7.WalkSpeed)), 0, math.rad(5)) * n2, 0.11666666666666665)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0 - 0.2 * math.cos(n9 / 12)) * cframe3(math.rad(20 + 45 * math.cos(n9 / 12)), math.rad(0 - 10 * math.cos(n9 / 12)), math.rad(0 + 2.5 * math.cos(n9 / 12))) * n7, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                        else
                            if math.random(4) == 1 then
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999))) * n2, 0.049999999999999996)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999))) * n3, 0.049999999999999996)
                            end

                            if math.random(25) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000)), math.rad(math.random(-10000, 10000))), 0.5)
                            end

                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.1 * math.cos(n9 / 12)), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(0 + math.random(-5, 5)), math.rad(0 + math.random(-5, 5)), math.rad(0 + math.random(-5, 5))), 0.11666666666666665)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(15 - 5 * math.sin(n9 / 25))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, math.rad(20), math.rad(-20)) * n3, 0.16666666666666666)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.05 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(80), 0) * cframe3(math.rad(-3), 0, 0), 0.3333333333333333)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.05 * math.cos(n9 / 12), 0) * cframe3(0, math.rad(-80), 0) * cframe3(math.rad(-3), 0, 0), 0.3333333333333333)

                            if math.random(20) == 1 then
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.05 * math.sin(n9 / 12), 0) * cframe3(math.rad(math.random(-90, 90)), math.rad(math.random(-30, 30)), math.rad(math.random(-50, 50))) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.05 * math.sin(n9 / 12), 0) * cframe3(math.rad(math.random(-10000, 10000)), math.rad(math.random(-900, 900)), math.rad(math.random(-20, 20))) * n3, 0.3333333333333333)
                            end

                            if math.random(2) == 1 then
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999))) * n2, 0.049999999999999996)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999)), math.rad(math.random(-99999999, 99999999))) * n3, 0.049999999999999996)
                            end
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 == 28 then
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-15, 25) - 2.5 * math.sin(n9 / 12)), math.rad(math.random(-15, 25)), math.rad(math.random(-15, 25))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.55, 0.5, 0.5) * cframe3(math.rad(250), math.rad(20), math.rad(-80)) * n2, 0.3333333333333333)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-35 * math.cos(n9 / tbl7.WalkSpeed)), 0, math.rad(-5)) * n3, 0.11666666666666665)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                        else
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.25, -0.5) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-2.5), 0, math.rad(-10)), 0.1)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-2.5), 0, math.rad(10)), 0.1)
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 1.5 + 0.1 * math.cos(n9 / 28)) * cframe3(math.rad(0 - 1 * math.cos(n9 / 34)), 0, 0), 0.1)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe3(math.rad(15), 0, 0), 0.1)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1, 0.5, -0.25) * cframe3(0, math.rad(-10), math.rad(-90)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(10), 0, math.rad(-20 - 2.5 * math.cos(n9 / 28))), 0.1)
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    elseif n8 ~= 29 and n8 ~= 35 and n8 ~= 9001.1 then
                        if n8 == 30 then
                            if tbl7.Walking then
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 4 + 1 * math.sin(n9 / 26)) * cframe3(math.rad(25 - 2.5 * math.sin(n9 / 48 / 2)), math.rad(0 - tbl3.Torso.RotVelocity.y), math.rad(0 - tbl3.Torso.RotVelocity.Y * 4.5 + 3 * math.cos(n9 / 47))), 0.049999999999999996)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), math.rad(0 + 2.5 * math.cos(n9 / 12)), 0), 0.049999999999999996)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-20 - 13 * math.sin(n9 / 12)), 0, math.rad(12 - 4.1 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-20 - 13 * math.sin(n9 / 12)), 0, math.rad(-12 + 4.1 * math.sin(n9 / 12))) * n3, 0.049999999999999996)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-10 - 2.5 * math.sin(n9 / 21)), math.rad(90), 0), 0.049999999999999996)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 16)), math.rad(-90), 0), 0.049999999999999996)
                            else
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 4 + 1 * math.sin(n9 / 26)) * cframe3(math.rad(-5 - 2.5 * math.sin(n9 / 48 / 2)), 0, 0), 0.049999999999999996)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), math.rad(0 + 2.5 * math.cos(n9 / 12)), 0), 0.049999999999999996)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-20 - 13 * math.sin(n9 / 12)), 0, math.rad(12 - 4.1 * math.sin(n9 / 12))) * n2, 0.049999999999999996)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-20 - 13 * math.sin(n9 / 12)), 0, math.rad(-12 + 4.1 * math.sin(n9 / 12))) * n3, 0.049999999999999996)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5 - 0.02 * math.sin(n9 / 12), -0.5) * cframe3(math.rad(-10 - 2.5 * math.sin(n9 / 21)), math.rad(90), 0), 0.049999999999999996)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.02 * math.sin(n9 / 12), -0.01) * cframe3(math.rad(-20 - 2.5 * math.sin(n9 / 16)), math.rad(-90), 0), 0.049999999999999996)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        elseif n8 == 31 then
                            if tbl7.Walking then
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.1 * math.cos(n9 / 20), 0) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-3), math.rad(-5.5), math.rad(-62 * math.cos(n9 / 6))), 0.1)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.1 * math.cos(n9 / 20), 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-3), math.rad(5.5), math.rad(-62 * math.cos(n9 / 6))), 0.1)
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v11 * cframe4(0, 0.01 + 0.03 * math.cos(n9 / 6), 0 + 0.1 * math.cos(n9 / 6)) * cframe3(math.rad(-31 - 2 * math.cos(n9 / 20)), 0, 0), 0.1)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe3(math.rad(-12 - 3 * math.cos(n9 / 40)), 0, math.rad(0 - 3 * math.cos(n9 / 67))), 0.1)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(105 + 2 * math.cos(n9 / 20)), 0, math.rad(12)) * n2, 0.16666666666666666)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-80 * math.cos(n9 / 6)), 0, math.rad(-12)) * n2, 0.16666666666666666)
                            else
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.1 * math.cos(n9 / 20), 0) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-3), math.rad(-5.5), math.rad(-1 - 2 * math.cos(n9 / 20))), 0.1)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.1 * math.cos(n9 / 20), 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-3), math.rad(5.5), math.rad(-1 + 2 * math.cos(n9 / 20))), 0.1)
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v11 * cframe4(0, 0.01 + 0.03 * math.cos(n9 / 20), 0 + 0.1 * math.cos(n9 / 20)) * cframe3(math.rad(1 - 2 * math.cos(n9 / 20)), 0, math.rad(-12)), 0.1)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe3(math.rad(3 - 3 * math.cos(n9 / 40)), 0, math.rad(12 + 3 * math.cos(n9 / 67))), 0.1)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(60 + 4 * math.cos(n9 / 20)), 0, math.rad(15)) * n2, 0.16666666666666666)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(7)) * n2, 0.16666666666666666)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        elseif n8 == 32 then
                            if tbl7.Walking then
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.05) * cframe3(math.rad(15), 0, math.rad(-7 * math.cos(n9 / tbl7.WalkSpeed))), 0.3333333333333333)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(5 - 8 * math.sin(n9 / (tbl7.WalkSpeed / 2))), 0, 0), 0.049999999999999996)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.55, 0) * cframe3(math.rad(180 - 5 * math.cos(n9 / 15)), 0, math.rad(-5)) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-15), math.rad(5), math.rad(-5)) * n3, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.9 - 0.2 * math.cos(n9 / 12), 0.5 * math.sin(n9 / 12)) * cframe3(math.rad(-10 - 40 * math.sin(n9 / 12)), math.rad(90 + 5 * math.cos(n9 / 12)), math.rad(2.5 * math.cos(n9 / 12))), 0.25)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.9 + 0.2 * math.cos(n9 / 12), -0.5 * math.sin(n9 / 12)) * cframe3(math.rad(-10 + 40 * math.sin(n9 / 12)), math.rad(-90 + 5 * math.cos(n9 / 12)), math.rad(2.5 * math.cos(n9 / 12))), 0.25)
                            else
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 - 0.05 * math.cos(n9 / 20) + 0.05 * math.sin(n9 / 20), 0, 0), 0.3333333333333333)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(5 + math.random(-6, 6)), math.rad(0 + math.random(-6, 6)), math.rad(0 - 10 * math.cos(n9 / 20) + math.random(-6, 6))), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.55, 0) * cframe3(math.rad(180 - 5 * math.cos(n9 / 15)), 0, math.rad(-5)) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.45, 0.5, 0) * cframe3(math.rad(5 + math.random(-6, 6)), math.rad(0 + math.random(-6, 6)), math.rad(-15 + math.random(-6, 6))) * n3, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1 - 0.05 * math.cos(n9 / 20) + 0.05 * math.sin(n9 / 20), -1, -0.01) * cframe3(0, math.rad(80), 0) * cframe3(math.rad(-6), 0, 0), 0.3333333333333333)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1 - 0.05 * math.cos(n9 / 20) + 0.05 * math.sin(n9 / 20), -1, -0.03) * cframe3(0, math.rad(-80), 0) * cframe3(math.rad(-6), 0, 0), 0.3333333333333333)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        elseif n8 == 33 then
                            if tbl7.Walking then
                                if tbl7.NeckSnap then
                                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 100)), 0), 1)
                                    tbl7.NeckSnap = false
                                else
                                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 100)), 0), 0.25)
                                end

                                if math.random(60) == 1 then
                                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20 + math.random(-20, 20)), math.rad(10 * math.sin(n9 / 100) + math.random(-20, 20)), math.rad(math.random(-20, 20))), 1)
                                    tbl7.NeckSnap = true
                                end

                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0.5 * math.cos(n9 / 50), 0, -0.5 * math.sin(n9 / 50)) * cframe3(math.rad(40), 0, 0), 0.25)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, -0.25, 0) * cframe3(math.rad(-40), 0, 0), 0.25)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.55, 0.5, 0.5) * cframe3(math.rad(250), math.rad(20), math.rad(-80)) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(-5 - 2 * math.cos(n9 / 19))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-20 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(5 * math.cos(n9 / 37)), 0, 0), 0.25)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-20 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                            else
                                if tbl7.NeckSnap then
                                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 100)), 0), 1)
                                    tbl7.NeckSnap = false
                                else
                                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20), math.rad(10 * math.sin(n9 / 100)), 0), 0.25)
                                end

                                if math.random(60) == 1 then
                                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(20 + math.random(-20, 20)), math.rad(10 * math.sin(n9 / 100) + math.random(-20, 20)), math.rad(math.random(-20, 20))), 1)
                                    tbl7.NeckSnap = true
                                end

                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(math.rad(-25 + 5 * math.sin(n9 / 50)), 0, 0), 0.2333333333333333)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, 0, 0) * cframe3(math.rad(30 + 5 * math.sin(n9 / 50)), 0, 0), 0.2333333333333333)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.55, 0.5, 0.5) * cframe3(math.rad(250), math.rad(20), math.rad(-80)) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-20 + 8.5 * math.cos(n9 / 50)), 0, math.rad(-25 - 5 * math.cos(n9 / 25))) * n3, 0.2333333333333333)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-5 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(13 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        elseif n8 == 36 then
                            if tbl7.Walking then
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.85, -0.15 - 0.15 * math.cos(n9 / 4)) * cframe3(0, math.rad(90), 0) * cframe3(0, math.rad(0 + 5 * math.cos(n9 / 8)), math.rad(0 + 25 * math.cos(n9 / 8))), 0.1)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.85, -0.15 + 0.15 * math.cos(n9 / 4)) * cframe3(0, math.rad(-90), 0) * cframe3(0, math.rad(0 + 5 * math.cos(n9 / 8)), math.rad(0 + 25 * math.cos(n9 / 8))), 0.1)
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v11 * cframe4(0, 0, -0.15 - 0.1 * math.cos(n9 / 4)) * cframe3(math.rad(5), 0, math.rad(0 - 5 * math.cos(n9 / 8))), 0.1)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe3(math.rad(25 - 5 * math.cos(n9 / 0.325)), math.rad(0 - 5 * math.cos(n9 / 0.25)), math.rad(0 + 5 * math.cos(n9 / 8))), 0.1)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-70 - 5 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12)), math.rad(5 + 2.5 * math.cos(n9 / 12))) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(25)), 0.1)
                            else
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.1 * math.cos(n9 / 32), 0) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-10 - 2.5 * math.cos(n9 / 32)), math.rad(-20), 0), 0.1)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.1 * math.cos(n9 / 32), 0) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(-10 + 2.5 * math.cos(n9 / 32))), 0.1)
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v11 * cframe4(0, 0, 0 + 0.1 * math.cos(n9 / 32)) * cframe3(math.rad(10 - 2 * math.cos(n9 / 32)), 0, math.rad(20)), 0.1)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe3(math.rad(25 - 2.5 * math.cos(n9 / 32)), math.rad(0 - 5 * math.cos(n9 / 0.25)), math.rad(-20 - 5 * math.cos(n9 / 0.465))), 0.1)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.55, 0.5, 0.5) * cframe3(math.rad(250), math.rad(20), math.rad(-80)) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(25)), 0.1)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        elseif n8 == 38 then
                            if tbl7.Walking then
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(5 - 8 * math.sin(n9 / (n10 / 2))), 0, 0), 0.049999999999999996)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.1, -0.4) * cframe3(math.rad(150), 0, 0) * n2, 0.049999999999999996)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-60 * math.cos(n9 / n10)), 0, math.rad(-5)) * n3, 0.11666666666666665)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                            else
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(15 - 2.5 * math.sin(n9 / 12)), 0, 0), 1)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.4, 0.35, 0.4) * cframe3(math.rad(135), 0, math.rad(3)) * cframe3(math.rad(0 - 1.5 * math.cos(n9 / 15) + 2.5 * math.sin(n9 / 12)), 0, 0) * n2, 0.049999999999999996)
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0 - 0.05 * math.cos(n9 / 15) + 0.05 * math.sin(n9 / 15), 0, 0 + 0.05 * math.cos(n9 / 20)), 0.26666666666666666)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.4, 0.35, 0.4) * cframe3(math.rad(15), 0, math.rad(12)) * cframe3(math.rad(0 - 1.5 * math.cos(n9 / 15) + 2.5 * math.sin(n9 / 12)), 0, 0) * n3, 0.049999999999999996)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1 - 0.05 * math.cos(n9 / 15) + 0.05 * math.sin(n9 / 15), -1 - 0.05 * math.cos(n9 / 20), -0.01) * cframe3(0, math.rad(83), 0), 0.26666666666666666)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1 - 0.05 * math.cos(n9 / 15) + 0.05 * math.sin(n9 / 15), -1 - 0.05 * math.cos(n9 / 20), -0.01) * cframe3(0, math.rad(-83), 0), 0.26666666666666666)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        elseif n8 == 9001.3 then
                            if tbl7.Walking then
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v11 * cframe4(0, 0, -0.175 + 0.025 * math.cos(n9 / 3.5) + -math.sin(n9 / 3.5) / 7 * 1) * cframe3(math.sin(3 - 2.5 * math.cos(n9 / 3.5)), 0 - tbl3.Torso.RotVelocity.Y / 75, math.sin(8 * math.cos(n9 / 7))), 0.15)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe4(0, 0, 0) * cframe3(math.sin(-1), 0, 0 - tbl3.Head.RotVelocity.Y / 15), 0.15)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.8 - 0.5 * math.cos(n9 / 7) / 2 * 1, 0.6 * math.cos(n9 / 7) / 2 * 1) * cframe3(math.sin(-15 - 15 * math.cos(n9 / 7)) - tbl3.RightLeg.RotVelocity.Y / 75 + -math.sin(n9 / 7) / 2.5, math.sin(90 - 10 * math.cos(n9 / 7)), 0) * cframe3(math.sin(0 + 2 * math.cos(n9 / 7)), 0, 0), 0.3)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.8 + 0.5 * math.cos(n9 / 7) / 2 * 1, -0.6 * math.cos(n9 / 7) / 2 * 1) * cframe3(math.sin(-15 + 15 * math.cos(n9 / 7)) + tbl3.LeftLeg.RotVelocity.Y / 75 + math.sin(n9 / 7) / 2.5, math.sin(-90 - 10 * math.cos(n9 / 7)), 0) * cframe3(math.sin(0 - 2 * math.cos(n9 / 7)), 0, 0), 0.3)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.25, 0.35 + 0.15 * math.cos(n9 / 12), 0) * cframe3(math.rad(110), math.rad(-15 - 2.5 * math.sin(n9 / 12)), math.rad(35 + 7.5 * math.sin(n9 / 12))) * n2, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.05 * math.sin(n9 / 7) * 1, 0) * cframe3(math.sin(-56) * math.cos(n9 / 7), math.sin(10 * math.cos(n9 / 7)), math.sin(-6) + tbl3.LeftArm.RotVelocity.Y / 75), 0.1)
                            else
                                tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v11 * cframe4(0, 0, -0.1 + 0.1 * math.cos(n9 / 12)) * cframe3(0, 0, math.sin(20)), 0.1)
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, v10 * cframe4(0, 0, 0) * cframe3(math.sin(-6.5 * math.sin(n9 / 12)), 0, math.sin(-20)), 0.1)
                                tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.9 - 0.1 * math.cos(n9 / 12) * 1, 0) * cframe3(0, math.sin(75), 0) * cframe3(math.sin(-12.5), 0, 0), 0.1)
                                tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.9 - 0.1 * math.cos(n9 / 12) * 1, -0.2) * cframe3(0, math.sin(-65), 0) * cframe3(math.sin(-6.5), 0, math.sin(6)), 0.1)
                                tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 1 + 0.05 * math.sin(n9 / 12) * 1, 0) * cframe3(math.sin(110), math.sin(6 + 6.5 * math.sin(n9 / 12)), math.sin(25)), 0.1)
                                tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.3, 1 + 0.05 * math.sin(n9 / 12) * 1, -0.5) * cframe3(math.sin(110), math.sin(6 - 6.5 * math.sin(n9 / 12)), math.sin(25)), 0.1)
                            end

                            tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                            tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                        end
                    else
                        if tbl7.Walking then
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, -0.1) * cframe3(math.rad(5), 0, 0), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(2) - 2.5 * math.sin(n9 / 12)), math.rad(math.random(2)), math.rad(math.random(2))), 0.3333333333333333)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5 + 0.2 * math.sin(n9 / 12), -0.25) * cframe3(math.rad(165 - 15 * math.cos(n9 / 12)), math.rad(-10 + 5 * math.sin(n9 / 12)), math.rad(10)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0 - 0.2 * math.cos(n9 / 12)) * cframe3(math.rad(20 + 45 * math.cos(n9 / 12)), math.rad(0 - 10 * math.cos(n9 / 12)), math.rad(0 + 2.5 * math.cos(n9 / 12))) * n7, 0.3333333333333333)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + 0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(90), 0) * cframe3(0, 0, math.rad(-15)), 0.6666666666666666)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.cos(n9 / tbl7.WalkSpeed * 2), -0.2 + -0.2 * math.cos(n9 / tbl7.WalkSpeed)) * cframe3(0, math.rad(-90), 0) * cframe3(0, 0, math.rad(15)), 0.6666666666666666)
                        else
                            tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 + 0.15 * math.sin(n9 / 32)), 0.049999999999999996)
                            tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(40), math.rad(-10), 0), 0.049999999999999996)
                            tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), 0, math.rad(15 - 5 * math.sin(n9 / 25))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                            tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(0, 0, math.rad(-10 - 5 * math.sin(n9 / 24))) * n3, 0.049999999999999996)
                            tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1 - 0.15 * math.sin(n9 / 32), 0) * cframe3(0, math.rad(90), 0) * cframe3(math.rad(-8 + 2.5 * math.sin(n9 / 32)), 0, 0), 0.049999999999999996)
                            tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1 - 0.15 * math.sin(n9 / 32), 0) * cframe3(0, math.rad(-90), 0) * cframe3(math.rad(-8 + 2.5 * math.sin(n9 / 32)), 0, 0), 0.049999999999999996)

                            if math.random(72) == 1 then
                                tbl5.Neck.C0 = fn5(tbl5.Neck.C0, n * cframe4(0, 0, 0) * cframe3(math.rad(math.random(-100000, 100000)), math.rad(math.random(-99999, 99999)), math.rad(math.random(-200, 48375935))), 0.3333333333333333)
                            end
                        end

                        tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                        tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                    end
                else
                    if tbl7.Walking then
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.175 + 0.025 * math.cos(n9 / 3.5) + -math.sin(n9 / 3.5) / 7) * cframe3(math.rad(9 - 2.5 * math.cos(n9 / 3.5)), 0, math.rad(10 * math.cos(n9 / 7))), 0.15)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(0 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15)), math.rad(0 + math.random(-15, 15))), 0.11666666666666665)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.925 - 0.5 * math.cos(n9 / 7) / 2, 0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 - 35 * math.cos(n9 / 7)) + -math.sin(n9 / 7) / 2.5, math.rad(90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 + 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -0.925 + 0.5 * math.cos(n9 / 7) / 2, -0.5 * math.cos(n9 / 7) / 2) * cframe3(math.rad(-15 + 35 * math.cos(n9 / 7)) + math.sin(n9 / 7) / 2.5, math.rad(-90 - 2 * math.cos(n9 / 7)), 0) * cframe3(math.rad(0 - 2.5 * math.cos(n9 / 7)), 0, 0), 0.3)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-60 - 5 * math.cos(n9 / 12)), math.rad(0 - 2.5 * math.cos(n9 / 12)), math.rad(5 + 2.5 * math.cos(n9 / 12))) * n2, 0.3333333333333333)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1, 0.5 + 0.05 * math.sin(n9 / 30), 0.025 * math.cos(n9 / 20)) * cframe3(math.rad(-70) * math.cos(n9 / 7), math.rad(-90), math.rad(-5)), 0.1)
                    else
                        tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, -0.2) * cframe3(math.rad(-n9 * 6), 0, 0), 0.25)
                        tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0, 0.25)
                        tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-75 * math.sin(n9 / 5)), 0, 0) * tbl5.Defaults.RightShoulder.C0, 0.25)
                        tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(75 * math.sin(n9 / 5)), 0, 0) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                        tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(75 * math.sin(n9 / 5)), math.rad(90), 0), 0.25)
                        tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(math.rad(-75 * math.sin(n9 / 5)), math.rad(-90), 0), 0.25)
                    end

                    tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                    tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
                end
            else
                if tbl7.Walking then
                    tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 0 + 0.5 * math.cos(n9 / 15)) * cframe3(math.rad(40), math.rad(-5 * math.cos(n9 / 30)), 0), 0.25)
                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe4(0, -0.25, 0) * cframe3(math.rad(-40), 0, 0), 0.25)
                    tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(5 + 2 * math.cos(n9 / 19))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                    tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-45), 0, math.rad(-5 - 2 * math.cos(n9 / 19))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-20 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-20 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                else
                    tbl5.RootJoint.C0 = fn5(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0, 0, 0.5 * math.cos(n9 / 15)) * cframe3(0, math.rad(-10 * math.cos(n9 / 30)), 0), 0.25)
                    tbl5.Neck.C0 = fn5(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(0, math.rad(-15 * math.cos(n9 / 30)), 0), 0.25)
                    tbl5.RightShoulder.C0 = fn5(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(135 + -15 * math.cos(n9 / 30)), 0, math.rad(25 + 15 * math.cos(n9 / 30))) * tbl5.Defaults.RightShoulder.C0, 0.25)
                    tbl5.LeftShoulder.C0 = fn5(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(5), math.rad(5), math.rad(-10 + 15 * math.cos(n9 / 30))) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                    tbl5.RightHip.C0 = fn5(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-10), math.rad(80), math.rad(10 + 10 * math.sin(n9 / 15))), 0.25)
                    tbl5.LeftHip.C0 = fn5(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(0, math.rad(-80), math.rad(-10 - 10 * math.sin(n9 / 15))), 0.25)
                end

                tbl5.RightWing.C0 = fn5(tbl5.RightWing.C0, cframe4(0.15, 0.5, 0.5) * cframe3(0, math.rad(105 - 25 * math.cos(n9 / 25)), 0), 0.25)
                tbl5.LeftWing.C0 = fn5(tbl5.LeftWing.C0, cframe4(-0.15, 0.5, 0.5) * cframe3(0, math.rad(75 + 25 * math.cos(n9 / 25)), 0), 0.25)
            end

            tbl7.CFrame = fn5(tbl7.CFrame, tbl7.PotentialCFrame, 0.1)
            tbl7.CFrame = cframe4(fn5(tbl7.CFrame, tbl7.PotentialCFrame, 0.25).Position) * tbl7.CFrame - tbl7.CFrame.Position
        end
    end)

    local TextLabel = nil

    local function fn22(arg2, arg3)
        spawn2(fn19)
        local num = tonumber(arg2)
        local n15 = num or 0

        if arg3 ~= true then
            n15 = math.clamp(n15, 0, 39)
        end

        n8 = n15

        if n8 == 0 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "【﻿ LCV4 】"
        elseif n8 == 1 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 25
            TextLabel.Text = "Stage 1"
        elseif n8 == 2 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "UpsideDown"
        elseif n8 == 3 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "Glitch"
        elseif n8 == 4 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "Alastor's Game"
        elseif n8 == 5 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "DIE IN A FIRE"
        elseif n8 == 6 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "【 ﻿ｌ ｏ ｆ ｉ 】"
        elseif n8 == 7 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "E  D  G  Y"
        elseif n8 == 8 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 140
            TextLabel.Text = "UnColorEd"
        elseif n8 == 9 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = " "
        elseif n8 == 10 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 300
            TextLabel.Text = "oof speed"
        elseif n8 == 11 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 32
            TextLabel.Text = "War Crimes"
        elseif n8 == 12 then
            tbl7.HipHeight = 2
            tbl7.WalkSpeed = 50
            TextLabel.Text = "Treacherous Thorns"
        elseif n8 == 13 then
            tbl7.HipHeight = 2
            tbl7.WalkSpeed = 16
            TextLabel.Text = "5YSTEM FA1LURE"
        elseif n8 == 14 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 50
            TextLabel.Text = "ダーリン!"
        elseif n8 == 15 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 36
            TextLabel.Text = "LCV01"
        elseif n8 == 16 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 25
            TextLabel.Text = " "
        elseif n8 == 17 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 18
            TextLabel.Text = "Revenge"
        elseif n8 == 18 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 50
            TextLabel.Text = "Famous 600k"
        elseif n8 == 19 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 20
            TextLabel.Text = "SuperUBlockAlt"
        elseif n8 == 20 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 50
            TextLabel.Text = "DeepEnd"
        elseif n8 == 21 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 50
            TextLabel.Text = "LCV4 Visualizer"
        elseif n8 == 22 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "Ultra Skidded Rainbow King V4-CrAzEd"
        elseif n8 == 23 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "The School Shooter"
        elseif n8 == 24 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 50
            TextLabel.Text = "The Quick Brown Fox"
        elseif n8 == 25 then
            tbl7.HipHeight = 1
            tbl7.WalkSpeed = 50
            TextLabel.Text = "Alien"
        elseif n8 == 26 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "K33P TH3 S3CR3T"
        elseif n8 == 27 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = " "
        elseif n8 == 28 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "Anime Banisher"
        elseif n8 == 29 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "AirPlane"
        elseif n8 == 30 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 200
            TextLabel.Text = "Death"
        elseif n8 == 31 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 110
            TextLabel.Text = "Big Ban"
        elseif n8 == 32 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "Rainbow Hell"
        elseif n8 == 33 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "SOLID LC"
        elseif n8 == 34 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "Immortality Vibe"
        elseif n8 == 35 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 18
            TextLabel.Text = "Respected"
        elseif n8 == 36 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "MAYHEM"
        elseif n8 == 37 then
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "SOLID LC"
        elseif n8 == 38 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "FEVER"
        elseif n8 == 9001.1 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = " "
        elseif n8 == 9001.2 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 999
            TextLabel.Text = "500 Miles"
        elseif n8 == 9001.9742 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "Nostalgia"
        elseif n8 == 9001.9741 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 30
            TextLabel.Text = "Krump"
        elseif n8 == 77543 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "The True Cannon"
        elseif n8 == 9001.3 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 25
            TextLabel.Text = " "
        elseif n8 == 90 then
            tbl7.HipHeight = 0
            tbl7.WalkSpeed = 16
            TextLabel.Text = "sTrEeSeD"
        elseif n8 > 38 then
            n8 = 0
            tbl7.HipHeight = 3
            tbl7.WalkSpeed = 50
            TextLabel.Text = "【﻿ LCV4 】"
        end
    end

    spawn2(function()
        local n15, n16, n17
        n17 = 1

        while true do
            if n17 <= 26 then
                if n17 == 1 then
                    n15 = -0.016666666666666666
                    n17 = 2
                elseif n17 == 2 then
                    n16 = n15 + 0.016666666666666666

                    if n16 <= 1 then
                        n17 = 3
                    else
                        n17 = 1
                    end
                elseif n17 == 3 then
                    n15 = n16
                    wait3(event)
                    wait3(event)
                    wait3(event)
                    v12 = color2(n16, 1, 1)

                    if n8 ~= 16 and n8 ~= 19 and n8 ~= 24 then
                        n17 = 5
                    else
                        n17 = 4
                    end
                elseif n17 == 4 then
                    v12 = color3(math.random(255), math.random(255), math.random(255))
                    n17 = 2
                elseif n17 == 5 then
                    if n8 == 25 then
                        n17 = 52
                    else
                        n17 = 6
                    end
                elseif n17 == 6 then
                    if n8 == 2 then
                        n17 = 51
                    else
                        n17 = 7
                    end
                elseif n17 == 7 then
                    if n8 == 1 then
                        n17 = 50
                    else
                        n17 = 8
                    end
                elseif n17 == 8 then
                    if n8 == 77543 then
                        n17 = 49
                    else
                        n17 = 9
                    end
                elseif n17 == 9 then
                    if n8 == 3 then
                        n17 = 48
                    else
                        n17 = 10
                    end
                elseif n17 == 10 then
                    if n8 == 4 then
                        n17 = 47
                    else
                        n17 = 11
                    end
                elseif n17 == 11 then
                    if n8 ~= 7 and n8 ~= 9 and n8 ~= 12 and n8 ~= 17 and n8 ~= 35 and n8 ~= 38 and n8 ~= 90 then
                        n17 = 13
                    else
                        n17 = 12
                    end
                elseif n17 == 12 then
                    v12 = v14
                    n17 = 2
                elseif n17 == 13 then
                    if n8 == 8 then
                        n17 = 46
                    else
                        n17 = 14
                    end
                elseif n17 == 14 then
                    if n8 == 27 then
                        n17 = 45
                    else
                        n17 = 15
                    end
                elseif n17 == 15 then
                    if n8 == 10 then
                        n17 = 44
                    else
                        n17 = 16
                    end
                elseif n17 == 16 then
                    if n8 == 11 then
                        n17 = 43
                    else
                        n17 = 17
                    end
                elseif n17 == 17 then
                    if n8 == 18 then
                        n17 = 42
                    else
                        n17 = 18
                    end
                elseif n17 == 18 then
                    if n8 == 13 then
                        n17 = 41
                    else
                        n17 = 19
                    end
                elseif n17 == 19 then
                    if n8 ~= 0 and n8 ~= 23 and n8 ~= 14 then
                        n17 = 21
                    else
                        n17 = 20
                    end
                elseif n17 == 20 then
                    v12 = v14
                    n17 = 2
                elseif n17 == 21 then
                    if n8 == 9001.9742 then
                        n17 = 40
                    else
                        n17 = 22
                    end
                elseif n17 == 22 then
                    if n8 == 22 then
                        n17 = 39
                    else
                        n17 = 23
                    end
                elseif n17 == 23 then
                    if n8 == 21 then
                        n17 = 38
                    else
                        n17 = 24
                    end
                elseif n17 == 24 then
                    if n8 == 26 then
                        n17 = 37
                    else
                        n17 = 25
                    end
                elseif n17 == 25 then
                    if n8 ~= 29 and n8 ~= 28 then
                        n17 = 27
                    else
                        n17 = 26
                    end
                elseif n17 == 26 then
                    v12 = color(0.580392, 0, 0, 0, 0)
                    n17 = 2
                end
            elseif n17 == 27 then
                if n8 == 30 then
                    n17 = 36
                else
                    n17 = 28
                end
            elseif n17 == 28 then
                if n8 == 34 then
                    n17 = 35
                else
                    n17 = 29
                end
            elseif n17 == 29 then
                if n8 == 36 then
                    n17 = 34
                else
                    n17 = 30
                end
            elseif n17 == 30 then
                if n8 == 9001.1 then
                    n17 = 33
                else
                    n17 = 31
                end
            elseif n17 == 31 then
                if n8 == 9001.3 then
                    n17 = 32
                else
                    n17 = 2
                end
            elseif n17 == 32 then
                v12 = color(1, 1, 0)
                n17 = 2
            elseif n17 == 33 then
                v12 = color2(0.11748632788658, 0.28372022509575, 0.5, 0, 1)
                n17 = 2
            elseif n17 == 34 then
                v12 = color(1, 0, 0)
                n17 = 2
            elseif n17 == 35 then
                v12 = v14
                n17 = 2
            elseif n17 == 36 then
                v12 = color(0.3843137254901961, 0.1450980392156863, 0.8196078431372549)
                n17 = 2
            elseif n17 == 37 then
                v12 = color(0.145098, 0.0392157, 0.223529)
                n17 = 2
            elseif n17 == 38 then
                v12 = v14
                n17 = 2
            elseif n17 == 39 then
                v12 = color3(math.random(255), math.random(255), math.random(255))
                n17 = 2
            elseif n17 == 40 then
                v12 = color()
                n17 = 2
            elseif n17 == 41 then
                v12 = color3(math.random(255), 0, 0)
                n17 = 2
            elseif n17 == 42 then
                v12 = color3(255, 255, 255)
                n17 = 2
            elseif n17 == 43 then
                v12 = color3(20, 20, 20)
                n17 = 2
            elseif n17 == 44 then
                v12 = v14
                n17 = 2
            elseif n17 == 45 then
                v12 = v14
                n17 = 2
            elseif n17 == 46 then
                v12 = v14
                n17 = 2
            elseif n17 == 47 then
                v12 = color3(math.random(99), 0, 0)
                n17 = 2
            elseif n17 == 48 then
                v12 = color2(math.random(), math.random(), math.random())
                n17 = 2
            elseif n17 == 49 then
                v12 = color(1, 1, 1)
                n17 = 2
            elseif n17 == 50 then
                v12 = color(0.14902, 0.14902, 0.14902)
                n17 = 2
            elseif n17 == 51 then
                v12 = v14
                n17 = 2
            elseif n17 == 52 then
                v12 = color3(0, math.random(255), 0)
                n17 = 2
            end
        end
    end)

    local v16 = cframe4(0, 15, 0)
    local leftArm = c2["Left Arm"]
    local rightArm = c2["Right Arm"]
    Part = new2("Part")
    local Weld = new2("Weld")
    local v17 = vector2()
    Part.Size = v17
    Part.CanCollide = false
    Part.CanTouch = false
    Part.CanQuery = false
    Part.Massless = true
    Weld.Part0 = Part
    Weld.Part1 = humanoidRootPart2
    Weld.C0 = v16
    Part.Parent = c2
    Weld.Parent = Part
    local v18 = clock()

    table.insert(tbl, runService.Heartbeat:Connect(function(deltaTime)
        local v19 = nil
        n9 = clock() * 60 * n13
        n14 = n9 - v18
        v18 = n9
        n10 = 6 / (tbl7.WalkSpeed / 16)

        if not BindableEvent2 then
            debris:AddItem(BindableEvent2, 0)
            BindableEvent2 = new2("BindableEvent")

            table.insert(tbl, BindableEvent2.Event:Connect(function(arg2, arg3, arg4)
                local v20 = nil

                if type(arg3) == "string" and type(arg4) == "table" and arg2.Name == name then
                    if arg3 == "Movement" then
                        local walking = arg4.Walking
                        tbl7.PotentialCFrame = arg4.CFrame
                        tbl7.Walking = walking
                    elseif arg3 == "SwitchMode" and n8 >= 0 then
                        fn22(n8 + 1)
                    elseif arg3 == "GoBackAMode" and n8 >= 0 then
                        fn22(n8 - 1)
                    elseif arg3 == "Attack" and n8 >= 0 then
                        local v21 = wait3
                        local hole

                        if arg4.Type == "TrueCannon" and n8 == 1 then
                            fn19()
                            n8 = 77543
                            tbl7.HipHeight = 0
                            tbl7.WalkSpeed = 16
                            TextLabel.Text = "The True Cannon"
                        elseif n8 > 77543 then
                            n8 = 0
                            tbl7.HipHeight = 0
                            tbl7.WalkSpeed = 50
                            TextLabel.Text = "【﻿ LCV4 】"
                        elseif arg4.Type == "Template" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            n8 = -1
                            tbl7.WalkSpeed = 0
                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22
                        elseif arg4.Type == "Stressed" then
                            fn19()
                            n8 = 90
                            tbl7.HipHeight = 0
                            tbl7.WalkSpeed = 16
                            TextLabel.Text = "sTrEeSeD"
                        elseif arg4.Type == "Taunt1" then
                            fn11(2665943889, fn12(2), 10, 1)
                        elseif arg4.Type == "Taunt2" then
                            fn11(8323804973, fn12(5), 1e+21, 1)
                        elseif arg4.Type == "vaporwave" then
                            n8 = 9001.9742
                            tbl7.HipHeight = 0
                            tbl7.WalkSpeed = 16
                            TextLabel.Text = "genesis and shit"
                        elseif n8 > 9001.9742 then
                            n8 = 0
                            tbl7.HipHeight = 0
                            tbl7.WalkSpeed = 50
                            TextLabel.Text = "【﻿ LCV4 】"
                        elseif arg4.Type == "ClickAttack" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            local position2 = mouse2.Hit.Position
                            n8 = -1
                            tbl7.WalkSpeed = 0

                            delay(0.333, function()
                                n8 = v22

                                if walkSpeed ~= 0 then
                                    tbl7.WalkSpeed = walkSpeed
                                end
                            end)

                            local n15 = clock() + 0.16666666666666666

                            while clock() < n15 do
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, -0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(30)), 0.25)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(15), 0, math.rad(-30)), 0.25)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(90), 0, math.rad(30)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(30), 0, 0) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(5 * math.cos(n9 / 37)), 0, 0), 0.25)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                                tbl7.CFrame = cframe4(tbl7.CFrame.Position, vector2(position2.X, tbl7.CFrame.Position.Y, position2.Z))
                                tbl7.CFrame = fn6(tbl7.CFrame, cframe4(tbl7.CFrame.Position, vector2(position2.X, tbl7.CFrame.Position.Y, position2.Z)), 1 - (clock() - n15) * 6)
                                wait2()
                            end

                            local tbl9 = {}
                            local tbl10 = {}
                            local Part2 = fn4("Part", nil, {Position = c2["Right Arm"].CFrame * vector2(0, -5, -2.2)})

                            fn4("Sound", Part2, {
                                SoundId = "rbxassetid://642890855",
                                PlaybackSpeed = 0.9,
                                Volume = 10,
                                PlayOnRemove = true,
                                Playing = true,
                            })

                            Part2.Parent = soundService
                            destroy2(Part2)

                            while true do
                                local key, v23 = next(tbl3, v20)
                                if key == nil then
                                    break
                                end
                                v20 = key

                                if typeof(v23) == "Instance" then
                                    table.insert(tbl9, v23)
                                end
                            end

                            local v23 = nil
                            local v24 = getChildren2(v3)

                            while true do
                                local key, v25 = next(v24, v23)
                                if key == nil then
                                    break
                                end
                                v23 = key

                                if getAttribute(v25, "IsAnEffect") then
                                    table.insert(tbl9, v25)
                                end
                            end

                            local v25 = nil
                            local v26 = findPartsInRegion3WithIgnoreList(v3, Region3.new(position2 - vector2(4, 4, 4), position2 + vector2(4, 4, 4)), tbl9, 100)

                            while true do
                                local key, v27 = next(v26, v25)
                                if key == nil then
                                    break
                                end
                                v25 = key
                                local x = v27.Size.X
                                local y = x

                                if x < v27.Size.Y then
                                    y = v27.Size.Y
                                end

                                if y < v27.Size.Z then
                                    y = v27.Size.Z
                                end

                                if not v27.Anchored and v27.Name ~= "Base" and v27.Name ~= "Baseplate" or y < 10 then
                                    v27.Archivable = true
                                    table.insert(tbl10, clone(v27))
                                    v27.Archivable = false
                                end
                            end

                            local v27 = nil
                            local v28 = next
                            local v29 = tbl10

                            while true do
                                local v30, v31 = v28(v29, v27)
                                if v30 == nil then
                                    break
                                end
                                local v32 = getChildren2(v31)

                                for k, v33 in next, v32, nil do
                                    if isA2(v33, "DataModelMesh") then
                                        clearAllChildren(v33)
                                        v33.VertexColor = size2
                                        create(tweenService, v33, tweenInfo(1.5, v4.EasingStyle.Linear), {Scale = size2}):Play()
                                    else
                                        destroy2(v33)
                                    end
                                end

                                v27 = v30
                                v31.Anchored = true
                                v31.Color = v12
                                v31.Material = v4.Material.Air
                                v31.CanCollide = false

                                create(tweenService, v31, tweenInfo(1.5, v4.EasingStyle.Linear), {
                                    CFrame = cframe4(position2) * v5 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                    Size = size2,
                                }):Play()

                                delay(1.5, destroy2, v31)
                                v31.Parent = v3
                            end

                            spawn2(fn17, c2["Right Arm"].CFrame * vector2(0, -5, -2.2), position2)
                            spawn2(golemRockBullet, 0.2, tbl3.Hole2.CFrame, mouse2.Hit)
                            predictionfling()
                            local n16 = clock() + 0.16666666666666666

                            while clock() < n16 do
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, tbl5.Defaults.RootJoint.C0 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, -0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(30)), 0.25)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, tbl5.Defaults.Neck.C0 * cframe3(math.rad(10), 0, math.rad(-60)), 0.25)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(160), math.rad(-20), math.rad(60)) * tbl5.Defaults.RightShoulder.C0, 0.25)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(40), math.rad(5), math.rad(5)) * tbl5.Defaults.LeftShoulder.C0, 0.25)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(5 * math.cos(n9 / 37)), 0, 0), 0.25)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(-5 * math.cos(n9 / 41)), 0, 0), 0.25)
                                tbl7.CFrame = cframe4(tbl7.CFrame.Position, vector2(position2.X, tbl7.CFrame.Position.Y, position2.Z))
                                wait2()
                            end

                            n8 = v22
                        elseif arg4.Type == "SingularityBeam" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            local hole2 = tbl3.Hole
                            hole = tbl3.Hole
                            local v23 = v12
                            local rootJoint2 = tbl5.RootJoint
                            local neck2 = tbl5.Neck
                            local rightShoulder2 = tbl5.RightShoulder
                            local leftShoulder2 = tbl5.LeftShoulder
                            local rightHip2 = tbl5.RightHip
                            local leftHip2 = tbl5.LeftHip
                            local gunJoint = tbl5.GunJoint

                            local function fn23(arg5)
                                local n15 = arg5

                                if not arg5 or typeof(arg5) ~= "number" then
                                    n15 = 1
                                end

                                for i = 0, n15 do
                                    v21(event)
                                end
                            end

                            n8 = -1
                            tbl7.WalkSpeed = 0
                            Weld.Part1 = rightArm
                            Weld.C0 = cframe4(0, -8.5, -1.5) * cframe3(math.rad(180), 0, 0)

                            for i = 0, 0.5, 0.05 do
                                fn23()
                                rootJoint2.C0 = fn6(rootJoint2.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-60)), 0.2333333333333333)
                                neck2.C0 = fn6(neck2.C0, n5 * v5 * cframe3(0, 0, math.rad(60)), 0.3333333333333333)
                                rightShoulder2.C0 = fn6(rightShoulder2.C0, cframe4(1.25, 0.5, -0.25) * cframe3(math.rad(90), 0, math.rad(-60)) * n6, 0.3333333333333333)
                                leftShoulder2.C0 = fn6(leftShoulder2.C0, cframe4(-1.25, 0.5, -0.25) * cframe3(math.rad(95), 0, math.rad(10)) * n7, 0.3333333333333333)
                                rightHip2.C0 = fn6(rightHip2.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                leftHip2.C0 = fn6(leftHip2.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                                gunJoint.C0 = fn6(gunJoint.C0, cframe4(0, -0.5, 0) * cframe3(math.rad(-90), 0, 0), 0.5)
                            end

                            local neon = fn10(3, v3, "Neon", 0, 0, v23, "Charge Beam", vector2(0.25, (tbl3.Hole.CFrame.Position - tbl3.Hole2.CFrame.Position).Magnitude, 0.25), true)
                            fn14(tbl3.Torso, neon)
                            local neon2 = fn10(3, v3, "Neon", 0, 0, v23, "Charge Ball", vector2(0.5, 0.5, 0.5), false)
                            neon2.Transparency = 1
                            neon.Transparency = 1
                            neon2.Shape = "Ball"
                            neon2.CFrame = tbl3.Hole2.CFrame
                            fn14(tbl3.Torso, neon2)
                            neon2.Anchored = true
                            fn11(342793847, fn12(5), 10, 1, false)
                            local v24 = create(tweenService, neon2, tweenInfo(3.86, v4.EasingStyle.Linear), {Size = vector2(2.5, 2.5, 2.5)})
                            v24:Play()
                            v24.Completed:Wait()
                            destroy2(neon)
                            local magnitude = (tbl3.Hole2.CFrame.Position - mouse2.Hit.Position).Magnitude

                            spawn2(function()
                                repeat
                                    magnitude = (tbl3.Hole2.CFrame.Position - mouse2.Hit.Position).Magnitude
                                    fn23()
                                until n8 ~= -1
                            end)

                            local neon3 = fn10(3, v3, "Neon", 0, 0, v23, "Kill Beam", vector2(2.5, magnitude, 2.5))
                            neon3.Transparency = 1
                            fn8(neon3, "Cyl")

                            table.insert(tbl, neon3.Touched:Connect(function(hit)
                                fn20(hit.Position, 5)
                            end))

                            spawn2(function()
                                while neon3:IsDescendantOf(game) do
                                    fn20(mouse2.Hit.Position, 5)
                                    fn23(6)
                                end
                            end)

                            spawn2(function()
                                local flag5 = false

                                while neon3:IsDescendantOf(game) do
                                    local flag6

                                    if flag5 then
                                        flag6 = false
                                    else
                                        flag6 = true
                                    end

                                    flag5 = flag6
                                    tbl7.CFrame = tbl7.CFrame * cframe4(0, 0, 0.1)
                                    fire(BindableEvent2, "SetPosition", tbl7.CFrame)
                                    neon3.Size = vector2(2.5, magnitude, 2.5)

                                    if flag5 then
                                        spawn2(function()
                                            fn18(tbl3.Hole.CFrame.Position, mouse2.Hit.Position, 15, 3, color(0, 0, 1), 10, 0, 1, 0, true, 55)
                                            spawn2(golemRockBullet, 0.2, tbl3.Hole2.CFrame, mouse2.Hit)
                                        end)

                                        spawn2(fn16, {
                                            Time = 10,
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = hole2.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = color(1, 0, 0),
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })

                                        spawn2(fn16, {
                                            Time = 10,
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = hole2.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = v23,
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })

                                        spawn2(fn16, {
                                            Time = 10,
                                            EffectType = "Box",
                                            Size = size2,
                                            Size2 = vector2(3, 3, 3),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = cframe4(mouse2.Hit.Position),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = color(1, 0, 0),
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 50,
                                        })

                                        spawn2(fn16, {
                                            Time = 10,
                                            EffectType = "Box",
                                            Size = size2,
                                            Size2 = vector2(3, 3, 3),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = cframe4(mouse2.Hit.Position),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = v23,
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 50,
                                        })

                                        spawn2(fn16, {
                                            Time = 10,
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = cframe4(mouse2.Hit.Position) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = color(1, 0, 0),
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })

                                        spawn2(fn16, {
                                            Time = 10,
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = cframe4(mouse2.Hit.Position) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = v23,
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })
                                    end

                                    fn23()
                                end
                            end)

                            fn11(138677306, fn12(5), 10, 1, false)
                            fn11(415700134, fn12(5), 10, 1, false)
                            fn23(150)
                            fn11(3264923, fn12(5), 10, 1, false)
                            fn23(30)
                            Weld.Part1 = humanoidRootPart2
                            Weld.C0 = v16
                            destroy2(neon2)
                            destroy2(neon3)
                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22
                        elseif arg4.Type == "KaBoom" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            n8 = -1
                            tbl7.WalkSpeed = 0
                            local hole2 = tbl3.Hole
                            fn11(1566051529, fn12(5), 3, 1).EmitterSize = 100
                            v21(event)
                            v21(event)
                            v21(event)
                            v21(event)
                            v21(event)

                            for i = 1, 3 do
                                for i2 = 0, 1.5, 0.1 do
                                    v21(event)
                                    tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-5)), 0.2333333333333333)
                                    tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(math.rad(15), 0, math.rad(-5)), 0.3333333333333333)
                                    tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(175), math.rad(-10), math.rad(10)) * n6, 0.3333333333333333)
                                    tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-10), math.rad(-10), math.rad(-5)) * n7, 0.3333333333333333)
                                    tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                    tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                                end

                                spawn2(function()
                                    spawn2(fn16, {
                                        Time = 25,
                                        EffectType = "Box",
                                        Size = size2,
                                        Size2 = vector2(3, 3, 3),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = hole2.CFrame,
                                        MoveToPos = nil,
                                        RotationX = math.random(-1, 1),
                                        RotationY = math.random(-1, 1),
                                        RotationZ = math.random(-1, 1),
                                        Material = "Neon",
                                        Color = color(1, 1, 1),
                                        SoundID = 642890855,
                                        SoundPitch = 0.65,
                                        SoundVolume = 6,
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 50,
                                    })

                                    spawn2(fn16, {
                                        Time = 25,
                                        EffectType = "Box",
                                        Size = size2,
                                        Size2 = vector2(3, 3, 3),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = hole2.CFrame,
                                        MoveToPos = nil,
                                        RotationX = math.random(-1, 1),
                                        RotationY = math.random(-1, 1),
                                        RotationZ = math.random(-1, 1),
                                        Material = "Neon",
                                        Color = v12,
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 50,
                                    })

                                    local n15 = tbl3.Hole.CFrame * cframe4(-400, 0, 0)
                                    local magnitude = (tbl3.Hole.CFrame.Position - n15.Position).Magnitude
                                    local neon = fn10(3, v3, "Neon", 0, 0, v12, "Kill Beam", vector2(1, magnitude, 1))
                                    neon.CFrame = cframe4(hole2.CFrame.Position, n15.Position) * cframe4(0, 0, -magnitude / 2) * cframe3(math.rad(90), 0, 0)
                                    fn8(neon, "Ball")

                                    spawn2(function()
                                        for i2 = 1, 25 do
                                            v21(event)
                                            neon.Transparency = i2 / 25
                                        end

                                        destroy2(neon)
                                    end)

                                    for i2 = 1, 4 do
                                        spawn2(fn18, hole2.CFrame.Position, n15.Position, 15, 3.5, color(1, 1, 1), 25, 0, 1, 0, true, 55)
                                    end

                                    for i2 = 0, 2 do
                                        spawn2(fn16, {
                                            Time = math.random(25, 50),
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = hole2.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = color(1, 1, 1),
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })

                                        spawn2(fn16, {
                                            Time = math.random(25, 50),
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = hole2.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = v12,
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })
                                    end

                                    fn18(hole2.CFrame.Position, n15.Position, 15, 3.5, color(1, 1, 1), 25, 0, 1, 0, true, 55)

                                    spawn2(fn16, {
                                        Time = 25,
                                        EffectType = "Box",
                                        Size = size2,
                                        Size2 = vector2(3, 3, 3),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = n15,
                                        MoveToPos = nil,
                                        RotationX = math.random(-1, 1),
                                        RotationY = math.random(-1, 1),
                                        RotationZ = math.random(-1, 1),
                                        Material = "Neon",
                                        Color = color(1, 1, 1),
                                        SoundID = 821439273,
                                        SoundPitch = 0.8,
                                        SoundVolume = 10,
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 50,
                                    })

                                    spawn2(fn16, {
                                        Time = 25,
                                        EffectType = "Box",
                                        Size = size2,
                                        Size2 = vector2(3, 3, 3),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = n15,
                                        MoveToPos = nil,
                                        RotationX = math.random(-1, 1),
                                        RotationY = math.random(-1, 1),
                                        RotationZ = math.random(-1, 1),
                                        Material = "Neon",
                                        Color = v12,
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 50,
                                    })

                                    for i2 = 0, 2 do
                                        spawn2(fn16, {
                                            Time = math.random(25, 50),
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = n15 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = color(1, 1, 1),
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })

                                        spawn2(fn16, {
                                            Time = math.random(25, 50),
                                            EffectType = "Round Slash",
                                            Size = size2,
                                            Size2 = vector2(0.1, 0, 0.1),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = n15 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = math.random(-1, 1),
                                            RotationY = math.random(-1, 1),
                                            RotationZ = math.random(-1, 1),
                                            Material = "Neon",
                                            Color = v12,
                                            UseBoomerangMath = true,
                                            Boomerang = 0,
                                            SizeBoomerang = 15,
                                        })
                                    end
                                end)

                                for i2 = 1, 42 do
                                    v21(event)
                                    tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)), 0.2333333333333333)
                                    tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n * v5 * cframe3(math.rad(20), 0, 0), 0.2333333333333333)
                                    tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(135 + 8.5 * math.cos(n9 / 50)), 0, math.rad(25)) * n2, 0.2333333333333333)
                                    tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(25 + 8.5 * math.cos(n9 / 50)), 0, math.rad(-25 - 5 * math.cos(n9 / 25))) * n3, 0.2333333333333333)
                                    tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                    tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                                end
                            end

                            for i = 1, 15 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n * v5 * cframe3(math.rad(20), 0, 0), 0.2333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(135 + 8.5 * math.cos(n9 / 50)), 0, math.rad(25)) * n2, 0.2333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(25 + 8.5 * math.cos(n9 / 50)), 0, math.rad(-25 - 5 * math.cos(n9 / 25))) * n3, 0.2333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            local neon = fn10(3, v3, "Neon", 0, 0, color(0, 0, 1), "Beam", size2)
                            local neon2 = fn10(3, v3, "Neon", 0, 0, color(0, 0, 1), "Beam", size2)
                            fn8(neon, "Ball")
                            fn8(neon2, "Ball")
                            neon.CFrame = cframe4(position)
                            neon2.CFrame = cframe4(position)
                            fn11(415700134, fn12(5), 10, 1, false).EmitterSize = 100
                            local size3 = neon.Size
                            local size4 = neon2.Size
                            hole = neon.CFrame

                            local tbl9 = {
                                EffectType = "Swirl",
                                Transparency = 0.8,
                                Transparency2 = 1,
                                RotationX = 0,
                                RotationZ = 0,
                                Material = "Neon",
                            }

                            for i = 1, 140 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n * v5 * cframe3(math.rad(20), 0, 0), 0.2333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(135 + 8.5 * math.cos(n9 / 50)), 0, math.rad(25)) * n2, 0.2333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(25 + 8.5 * math.cos(n9 / 50)), 0, math.rad(-25 - 5 * math.cos(n9 / 25))) * n3, 0.2333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                                local size5 = size3 + vector2(0.7, 8, 0.7)
                                size3 = size5
                                neon.Size = size5
                                local size6 = size4 + size * 2
                                size4 = size6
                                neon2.Size = size6
                                neon.Color = v12
                                neon2.Color = v12
                                local v23 = cframe4(position)
                                neon.CFrame = v23
                                neon2.CFrame = v23
                                tbl9.Time = 5 + i
                                tbl9.Size = size6 * 1.15
                                tbl9.Size2 = vector2(0, size5.Y, 0)
                                tbl9.CFrame = v23 * cframe3(0, math.rad(i * 5), 0)
                                tbl9.Color = v12
                                tbl9.RotationY = i / 8
                                spawn2(fn15, tbl9)
                            end

                            fn20(position, neon2.Size.Y / 2)

                            spawn2(fn16, {
                                Time = 75,
                                EffectType = "Sphere",
                                Size = neon.Size,
                                Size2 = vector2(0, neon.Size.Y, 0),
                                Transparency = 0,
                                Transparency2 = 0,
                                CFrame = neon.CFrame,
                                MoveToPos = nil,
                                RotationX = 0,
                                RotationY = 0,
                                RotationZ = 0,
                                Material = "Neon",
                                Color = v12,
                            })

                            spawn2(fn16, {
                                Time = 75,
                                EffectType = "Sphere",
                                Size = neon2.Size,
                                Size2 = size2,
                                Transparency = 0,
                                Transparency2 = 0.6,
                                CFrame = neon2.CFrame,
                                MoveToPos = nil,
                                RotationX = 0,
                                RotationY = 0,
                                RotationZ = 0,
                                Material = "Neon",
                                Color = v12,
                            })

                            destroy2(neon2)
                            destroy2(neon)
                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22
                        elseif arg4.Type == "Bullets" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            local position2 = mouse2.Hit.Position
                            n8 = -1
                            tbl7.WalkSpeed = 0
                            local neon = fn10(3, v3, "Neon", 0, 0, color(1, 1, 1), "AbsoluteNoob", size2)
                            Weld.Part1 = leftArm
                            Weld.C0 = v5 + vector2(0, 0.5, 0)
                            fn8(neon, "Ball")
                            neon.CFrame = tbl6.LeftArm * cframe4(0, -1.5, 0)
                            fn11(2785493, neon, 10, 0.8)

                            for i = 0, 1.25, 0.025 do
                                v21(event)

                                spawn2(fn16, {
                                    Time = math.random(35, 55),
                                    EffectType = "Sphere",
                                    Size = vector2(0.5, 0.5, 0.5),
                                    Size2 = size,
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = tbl6.LeftArm * cframe4(0, -1.5, 0),
                                    MoveToPos = tbl6.LeftArm * cframe4(0, -1.5, 0) * vector2(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10)),
                                    RotationX = nil,
                                    RotationY = nil,
                                    RotationZ = nil,
                                    Material = "Neon",
                                    Color = v12,
                                    UseBoomerangMath = true,
                                    Boomerang = 50,
                                    SizeBoomerang = 50,
                                })

                                neon.Size = neon.Size * 1.085
                                neon.CFrame = tbl6.LeftArm * cframe4(0, -1.5, 0)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-30)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(math.rad(-5 - 3 * math.cos(n9 / 12)), 0, math.rad(30)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(135 + 8.5 * math.cos(n9 / 49)), 0, math.rad(25)) * n2, 0.2333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5 + 0.1 * math.cos(n9 / 12), -0.0) * cframe3(math.rad(85 - 1.5 * math.cos(n9 / 12)), math.rad(0 - 6 * math.cos(n9 / 12)), math.rad(-30 - 6 * math.cos(n9 / 12))) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            local tbl9 = {}

                            for i = 1, math.random(30, 50) do
                                v21(event)
                                local neon2 = fn10(3, v3, "Neon", 0, 0, color(1, 1, 1), "AbsoluteBEAN", vector2(0.6, 0.6, 0.6))
                                fn8(neon2, "Ball")
                                neon2.CFrame = neon.CFrame

                                spawn2(fn16, {
                                    Time = math.random(5, 20),
                                    EffectType = "Sphere",
                                    Size = vector2(3, 3, 3) * math.random(-3, 2),
                                    Size2 = vector2(6, 6, 6) * math.random(-3, 2),
                                    Transparency = 0.4,
                                    Transparency2 = 1,
                                    CFrame = neon2.CFrame,
                                    MoveToPos = nil,
                                    RotationX = nil,
                                    RotationY = nil,
                                    RotationZ = nil,
                                    Material = "Neon",
                                    Color = v12,
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 25,
                                })

                                table.insert(tbl9, neon2)
                            end

                            local flag5 = false

                            for i = 1, #tbl9 do
                                v21(event)
                                local v23
                                hole, v23 = fn13(tbl6.LeftArm * (v7 * -1.5), position2 + vector2(math.random(-15, 15), math.random(-7, 7), math.random(-15, 15)) - tbl6.LeftArm * (v7 * -1.5), 500)

                                spawn2(function()
                                    fn21(tbl9[i], v23, math.random(17, 31), math.random(9, 15))

                                    spawn2(fn16, {
                                        Time = math.random(25, 35),
                                        EffectType = "Sphere",
                                        Size = vector2(0.6, 0.6, 0.6),
                                        Size2 = vector2(1.6, 1.6, 1.6),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = tbl9[i].CFrame,
                                        MoveToPos = nil,
                                        RotationX = nil,
                                        RotationY = nil,
                                        RotationZ = nil,
                                        Material = "Neon",
                                        Color = v12,
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 25,
                                    })

                                    for i2 = 1, math.random(55, 65) do
                                        v21(event)
                                    end

                                    for i2 = 1, 3 do
                                        spawn2(fn16, {
                                            Time = math.random(45, 65),
                                            EffectType = "Sphere",
                                            Size = vector2(0.6, 6, 0.6) * math.random(-1.05, 1.25),
                                            Size2 = vector2(1.6, 10, 1.6) * math.random(-1.05, 1.25),
                                            Transparency = 0,
                                            Transparency2 = 1,
                                            CFrame = tbl9[i].CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                            MoveToPos = nil,
                                            RotationX = nil,
                                            RotationY = nil,
                                            RotationZ = nil,
                                            Material = "Neon",
                                            Color = v12,
                                            UseBoomerangMath = true,
                                            Boomerang = 20,
                                            SizeBoomerang = 35,
                                        })
                                    end

                                    for i2 = 0, 10 do
                                        v21(event)
                                        tbl9[i].Transparency = tbl9[i].Transparency + 0.1
                                    end

                                    local flag6

                                    if flag5 then
                                        flag6 = false
                                    else
                                        flag6 = true
                                    end

                                    flag5 = flag6

                                    if flag5 then
                                        fn20(tbl9[i].Position, 10)
                                    end

                                    local v24 = fn11(168513088, tbl9[i], 3.5, 1.1, false)
                                    tbl9[i].Transparency = 1

                                    table.insert(tbl, v24.Ended:Connect(function()
                                        tbl9[i]:Destroy()
                                    end))
                                end)
                            end

                            for i = 0, 10 do
                                v21(event)
                                neon.Transparency = neon.Transparency + 0.1
                            end

                            Weld.Part1 = humanoidRootPart2
                            Weld.C0 = v16
                            destroy2(neon)
                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22
                        elseif arg4.Type == "HedShoot" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            n8 = -1
                            tbl7.WalkSpeed = 16
                            fn11(235097614, fn12(5), 6, 1.5, false)

                            for i = 0, 0.5, 0.05 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-60)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(0, 0, math.rad(60)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.25, 0.5, -0.25) * cframe3(math.rad(90), 0, math.rad(-60)) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.25, 0.5, -0.25) * cframe3(math.rad(95), 0, math.rad(10)) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = vector2(2, 2, 2),
                                Size2 = vector2(5, 5, 5),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = cFrame,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = v12,
                                SoundID = 642890855,
                                SoundPitch = 0.65,
                                SoundVolume = 10,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = vector2(2, 2, 2),
                                Size2 = vector2(5, 5, 5),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = cFrame,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = v12,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            spawn2(fn16, {
                                Time = math.random(25, 45),
                                EffectType = "Sphere",
                                Size = vector2(2, 100, 2),
                                Size2 = vector2(6, 100, 6),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = cFrame * cframe4(math.random(-1, 1), math.random(-1, 1), -50) * cframe3(math.rad(math.random(89, 91)), math.rad(math.random(-1, 1)), math.rad(math.random(-1, 1))),
                                MoveToPos = nil,
                                RotationX = nil,
                                RotationY = nil,
                                RotationZ = nil,
                                Material = "Neon",
                                Color = v12,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 45,
                            })

                            spawn2(fn16, {
                                Time = math.random(25, 45),
                                EffectType = "Sphere",
                                Size = vector2(3, 100, 3),
                                Size2 = vector2(9, 100, 9),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = cFrame * cframe4(math.random(-1, 1), math.random(-1, 1), -50) * cframe3(math.rad(math.random(89, 91)), math.rad(math.random(-1, 1)), math.rad(math.random(-1, 1))),
                                MoveToPos = nil,
                                RotationX = nil,
                                RotationY = nil,
                                RotationZ = nil,
                                Material = "Neon",
                                Color = v12,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 45,
                            })

                            fn20(position, 14)

                            for i = 1, 4 do
                                tbl7.CFrame = cFrame * cframe4(0, 0, -100)
                                tbl7.PotentialCFrame = tbl7.CFrame
                                fire(BindableEvent2, "SetPosition", tbl7.CFrame)
                                fn20(position, 14)
                                spawn2(fn18, cFrame * vector2(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2)), cFrame * vector2(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2)), 6, 25, v12, math.random(30, 45), 0.5, 1.5, 0, true, 60)
                                spawn2(fn18, cFrame * vector2(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2)), cFrame * vector2(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2)), 6, 25, color(1, 1, 1), math.random(30, 45), 0.5, 1.5, 0, true, 60)
                            end

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = vector2(2, 2, 2),
                                Size2 = vector2(5, 5, 5),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = cFrame,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = color(1, 1, 1),
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = vector2(2, 2, 2),
                                Size2 = vector2(5, 5, 5),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = cFrame,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = v12,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            for i = 0, 5 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(90)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(0, 0, math.rad(-90)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(90), 0, math.rad(90)) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(40), math.rad(5), math.rad(5)) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22
                        elseif arg4.Type == "PainlessRain" then
                            if flag2 then
                                return
                            end
                            flag2 = true
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            local hole2 = tbl3.Hole
                            n8 = -1
                            tbl7.WalkSpeed = 16

                            spawn2(function()
                                for i = 0, 2 do
                                    for i2 = 1, 12 do
                                        v21(event)
                                    end

                                    fn11(199145095, fn12(5), 10, 1)
                                end
                            end)

                            for i = 0, 2, 0.1 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-10)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(math.rad(25), 0, math.rad(-20)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(35), math.rad(-35), math.rad(20)) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-20), math.rad(-5), math.rad(-10)) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            for i = 0, 1.5, 0.1 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-5)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(math.rad(15), 0, math.rad(-5)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(175), math.rad(-10), math.rad(10)) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-10), math.rad(-10), math.rad(-5)) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = size2,
                                Size2 = vector2(3, 3, 3),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = hole2.CFrame,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = color(1, 1, 1),
                                SoundID = 642890855,
                                SoundPitch = 0.65,
                                SoundVolume = 10,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = size2,
                                Size2 = vector2(3, 3, 3),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = hole2.CFrame,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = v12,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            local n15 = tbl3.Hole.CFrame * cframe4(-400, 0, 0)
                            local magnitude = (tbl3.Hole.CFrame.Position - n15.Position).Magnitude
                            local neon = fn10(3, v3, "Neon", 0, 0, v12, "Kill Beam", vector2(1, magnitude, 1))
                            neon.CFrame = cframe4(hole2.CFrame.Position, n15.Position) * cframe4(0, 0, -magnitude / 2) * cframe3(math.rad(90), 0, 0)
                            fn8(neon, "Cyl")

                            spawn2(function()
                                for i = 1, 25 do
                                    v21(event)
                                    neon.Transparency = i / 25
                                end

                                destroy2(neon)
                            end)

                            for i = 1, 4 do
                                spawn2(fn18, hole2.CFrame.Position, n15.Position, 15, 3.5, color(1, 1, 1), 25, 0, 1, 0, true, 55)
                            end

                            fn18(hole2.CFrame.Position, n15.Position, 15, 3.5, color(1, 1, 1), 25, 0, 1, 0, true, 55)

                            for i = 0, 2 do
                                spawn2(fn16, {
                                    Time = math.random(25, 50),
                                    EffectType = "Round Slash",
                                    Size = size2,
                                    Size2 = vector2(0.1, 0, 0.1),
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = hole2.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                    MoveToPos = nil,
                                    RotationX = math.random(-1, 1),
                                    RotationY = math.random(-1, 1),
                                    RotationZ = math.random(-1, 1),
                                    Material = "Neon",
                                    Color = color(1, 1, 1),
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 15,
                                })

                                spawn2(fn16, {
                                    Time = math.random(25, 50),
                                    EffectType = "Round Slash",
                                    Size = size2,
                                    Size2 = vector2(0.1, 0, 0.1),
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = hole2.CFrame * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                    MoveToPos = nil,
                                    RotationX = math.random(-1, 1),
                                    RotationY = math.random(-1, 1),
                                    RotationZ = math.random(-1, 1),
                                    Material = "Neon",
                                    Color = v12,
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 15,
                                })
                            end

                            for i = 0, 5 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-5)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(math.rad(15), 0, math.rad(-5)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(225), math.rad(-20), math.rad(20)) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-5), math.rad(-5), 0) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            for i = 0, 5 do
                                v21(event)
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0 + 0.5 * math.cos(n9 / 50), 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(0, 0, math.rad(-5)), 0.2333333333333333)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n5 * v5 * cframe3(math.rad(15), 0, math.rad(-5)), 0.3333333333333333)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(175), math.rad(-10), math.rad(10)) * n6, 0.3333333333333333)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-5), math.rad(-5), 0) * n7, 0.3333333333333333)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -0.5, -0.5) * cframe3(math.rad(-15 + 9 * math.cos(n9 / 74)), math.rad(80), 0) * cframe3(math.rad(0 + 5 * math.cos(n9 / 37)), 0, 0), 0.2333333333333333)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, 0) * cframe3(math.rad(-15 - 9 * math.cos(n9 / 54)), math.rad(-80), 0) * cframe3(math.rad(0 - 5 * math.cos(n9 / 41)), 0, 0), 0.2333333333333333)
                            end

                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = size2,
                                Size2 = vector2(3, 3, 3),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = n15,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = color(1, 1, 1),
                                SoundID = 821439273,
                                SoundPitch = 0.8,
                                SoundVolume = 10,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            spawn2(fn16, {
                                Time = 25,
                                EffectType = "Box",
                                Size = size2,
                                Size2 = vector2(3, 3, 3),
                                Transparency = 0,
                                Transparency2 = 1,
                                CFrame = n15,
                                MoveToPos = nil,
                                RotationX = math.random(-1, 1),
                                RotationY = math.random(-1, 1),
                                RotationZ = math.random(-1, 1),
                                Material = "Neon",
                                Color = v12,
                                UseBoomerangMath = true,
                                Boomerang = 0,
                                SizeBoomerang = 50,
                            })

                            for i = 0, 2 do
                                spawn2(fn16, {
                                    Time = math.random(25, 50),
                                    EffectType = "Round Slash",
                                    Size = size2,
                                    Size2 = vector2(0.1, 0, 0.1),
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = n15 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                    MoveToPos = nil,
                                    RotationX = math.random(-1, 1),
                                    RotationY = math.random(-1, 1),
                                    RotationZ = math.random(-1, 1),
                                    Material = "Neon",
                                    Color = color(1, 1, 1),
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 15,
                                })

                                spawn2(fn16, {
                                    Time = math.random(25, 50),
                                    EffectType = "Round Slash",
                                    Size = size2,
                                    Size2 = vector2(0.1, 0, 0.1),
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = n15 * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                    MoveToPos = nil,
                                    RotationX = math.random(-1, 1),
                                    RotationY = math.random(-1, 1),
                                    RotationZ = math.random(-1, 1),
                                    Material = "Neon",
                                    Color = v12,
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 15,
                                })
                            end

                            for i = 1, 10 do
                                local n16 = cFrame * cframe4(0, 500, 0)
                                local position2 = mouse2.Hit.Position
                                local magnitude2 = (n16.Position - position2).Magnitude

                                for i2 = 1, 4 do
                                    spawn2(fn18, n16.Position, position2, 15, 3.5, color(1, 1, 1), 25, 0, 1, 0, true, 55)
                                end

                                fn18(n16.Position, position2, 15, 3.5, color(1, 1, 1), 25, 0, 1, 0, true, 55)
                                local neon2 = fn10(3, v3, "Neon", 0, 0, v12, "Kill Beam", vector2(1, magnitude2, 1))
                                neon2.CFrame = cframe4(n16.Position, position2) * cframe4(0, 0, -magnitude2 / 2) * cframe3(math.rad(90), 0, 0)
                                fn8(neon2, "Cyl")

                                spawn2(function()
                                    for i2 = 1, 25 do
                                        v21(event)
                                        neon2.Transparency = i2 / 25
                                    end

                                    destroy2(neon2)
                                end)

                                spawn2(fn16, {
                                    Time = 25,
                                    EffectType = "Box",
                                    Size = size2,
                                    Size2 = vector2(3, 3, 3),
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = cframe4(position2),
                                    MoveToPos = nil,
                                    RotationX = math.random(-1, 1),
                                    RotationY = math.random(-1, 1),
                                    RotationZ = math.random(-1, 1),
                                    Material = "Neon",
                                    Color = color(1, 1, 1),
                                    SoundID = 821439273,
                                    SoundPitch = 0.8,
                                    SoundVolume = 10,
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 50,
                                })

                                spawn2(fn16, {
                                    Time = 25,
                                    EffectType = "Box",
                                    Size = size2,
                                    Size2 = vector2(3, 3, 3),
                                    Transparency = 0,
                                    Transparency2 = 1,
                                    CFrame = cframe4(position2),
                                    MoveToPos = nil,
                                    RotationX = math.random(-1, 1),
                                    RotationY = math.random(-1, 1),
                                    RotationZ = math.random(-1, 1),
                                    Material = "Neon",
                                    Color = v12,
                                    UseBoomerangMath = true,
                                    Boomerang = 0,
                                    SizeBoomerang = 50,
                                })

                                for i2 = 0, 2 do
                                    spawn2(fn16, {
                                        Time = math.random(25, 50),
                                        EffectType = "Round Slash",
                                        Size = size2,
                                        Size2 = vector2(0.1, 0, 0.1),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = cframe4(position2) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                        MoveToPos = nil,
                                        RotationX = math.random(-1, 1),
                                        RotationY = math.random(-1, 1),
                                        RotationZ = math.random(-1, 1),
                                        Material = "Neon",
                                        Color = color(1, 1, 1),
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 15,
                                    })

                                    spawn2(fn16, {
                                        Time = math.random(25, 50),
                                        EffectType = "Round Slash",
                                        Size = size2,
                                        Size2 = vector2(0.1, 0, 0.1),
                                        Transparency = 0,
                                        Transparency2 = 1,
                                        CFrame = cframe4(position2) * cframe3(math.rad(math.random(360)), math.rad(math.random(360)), math.rad(math.random(360))),
                                        MoveToPos = nil,
                                        RotationX = math.random(-1, 1),
                                        RotationY = math.random(-1, 1),
                                        RotationZ = math.random(-1, 1),
                                        Material = "Neon",
                                        Color = v12,
                                        UseBoomerangMath = true,
                                        Boomerang = 0,
                                        SizeBoomerang = 15,
                                    })
                                end

                                fn20(position2, 12)
                                wait2(0.25)
                            end

                            flag2 = false
                        elseif arg4.Type == "OwDudeStopMyEars" then
                            local v22 = n8
                            local walkSpeed = tbl7.WalkSpeed
                            n8 = -1
                            tbl7.WalkSpeed = 0
                            local v23 = fn11(6070263388, fn12(6), 10, 1, false)
                            v23.EmitterSize = 10000

                            spawn2(function()
                                for i = 1, 60 do
                                    v21(event)
                                end

                                fn20(tbl3.Head.Position, 5000)
                            end)

                            repeat
                                tbl5.RootJoint.C0 = fn6(tbl5.RootJoint.C0, v9 * cframe4(0, 0, 0 - 0.5 * math.sin(n9 / 50)) * cframe3(math.rad(-45), 0, 0), 1)
                                tbl5.Neck.C0 = fn6(tbl5.Neck.C0, n * v5 * cframe3(math.rad(-45 + math.random(-5, 5)), math.rad(math.random(-5, 5)), math.rad(math.random(-5, 5))), 1)
                                tbl5.RightShoulder.C0 = fn6(tbl5.RightShoulder.C0, cframe4(1.5, 0.5, 0) * cframe3(math.rad(-45), 0, 0) * n2, 1)
                                tbl5.LeftShoulder.C0 = fn6(tbl5.LeftShoulder.C0, cframe4(-1.5, 0.5, 0) * cframe3(math.rad(-45), 0, 0) * n3, 1)
                                tbl5.RightHip.C0 = fn6(tbl5.RightHip.C0, cframe4(1, -1, -0.01) * cframe3(math.rad(-45), math.rad(80), 0), 1)
                                tbl5.LeftHip.C0 = fn6(tbl5.LeftHip.C0, cframe4(-1, -1, -0.01) * cframe3(math.rad(-35), math.rad(-80), 0), 1)
                                v21(event)
                            until v23.TimePosition >= 6 or not v23:IsDescendantOf(game)

                            if isDescendantOf(v23, game) then
                                destroy2(v23)
                                tbl7.WalkSpeed = walkSpeed
                                n8 = v22
                            end

                            tbl7.WalkSpeed = walkSpeed
                            n8 = v22
                        end
                    end
                end
            end))
        end

        while true do
            local key, v20 = next(tbl4, v19)
            if key == nil then
                break
            end
            v19 = key

            if not tbl3[key] then
                tbl3[key] = fn4("MeshPart", nil, v20)
                tbl3[key].Color = v12
                local v21 = tbl3[key]
                local v22 = tbl6[key]
                local v23 = v22 or v5
                v21.CFrame = v23
            end
        end

        local v20 = nil
        cFrame = cframe4(0, tbl7.HipHeight, 0) * tbl7.CFrame
        tbl6.Torso = fn7(tbl5.RootJoint, tbl3.Torso, cFrame)
        tbl3.HumanoidRootPart.CFrame = cFrame
        tbl6.LeftArm = fn7(tbl5.LeftShoulder, tbl3.LeftArm, tbl6.Torso)
        tbl6.RightLeg = fn7(tbl5.RightHip, tbl3.RightLeg, tbl6.Torso)
        tbl6.LeftLeg = fn7(tbl5.LeftHip, tbl3.LeftLeg, tbl6.Torso)
        tbl6.RightWing = fn7(tbl5.RightWing, tbl3.RightWing, tbl6.Torso)
        tbl6.LeftWing = fn7(tbl5.LeftWing, tbl3.LeftWing, tbl6.Torso)
        tbl6.RightArm = fn7(tbl5.RightShoulder, tbl3.RightArm, tbl6.Torso)
        tbl6.Head = fn7(tbl5.Neck, tbl3.Head, tbl6.Torso)
        tbl6.HeadGlow = fn7(tbl5.None, tbl3.HeadGlow, tbl6.Head)
        tbl6.Hair = fn7(tbl5.Hair, tbl3.Hair, tbl6.Head)
        tbl6.Head = fn7(tbl2, tbl3.Head, tbl6.Head)
        tbl3.GunHandle.CFrame = fn7(tbl5.GunJoint, tbl3.GunHandle, tbl6.RightArm)
        tbl6.GunBase = fn7(tbl5.GunBase, tbl3.GunBase, tbl3.GunHandle.CFrame)
        tbl6.GunGlow = fn7(tbl5.GunGlow, tbl3.GunGlow, tbl3.GunHandle.CFrame)
        tbl3.Hole.CFrame = fn7(tbl5.Hole, tbl3.Hole, tbl3.GunHandle.CFrame)
        tbl3.Hole2.CFrame = fn7(tbl5.Hole2, tbl3.Hole2, tbl3.GunHandle.CFrame)
        tbl6.GunAdditions = fn7(tbl5.GunAdditions, tbl3.GunAdditions, tbl3.GunHandle.CFrame)
        rootJoint.C0 = tbl5.RootJoint.C0
        neck.C0 = tbl5.Neck.C0
        rightShoulder.C0 = tbl5.RightShoulder.C0
        leftShoulder.C0 = tbl5.LeftShoulder.C0
        rightHip.C0 = tbl5.RightHip.C0
        leftHip.C0 = tbl5.LeftHip.C0
        position = tbl6.Torso.Position
        humanoidRootPart.CFrame = cFrame

        while true do
            local key, v21 = next(tbl3, v20)
            if key == nil then
                break
            end
            v20 = key

            if typeof(v21) == "Instance" then
                if string.find(key, "Glow") then
                    v21.Color = v12
                else
                    v21.Color = v12
                end
            end
        end

        fire(BindableEvent2, "SetCharacter", {Character = tbl3, WalkSpeed = tbl7.WalkSpeed, Mode = n8})
    end))

    local playerGui = game:FindFirstChildOfClass("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local userInputService2 = game:FindFirstChildOfClass("UserInputService")

    local function fn23()
        local touchGui = playerGui:FindFirstChild("TouchGui")
        if not touchGui then
            return false
        end
        local touchControlFrame = touchGui:FindFirstChild("TouchControlFrame")
        if not touchControlFrame then
            return false
        end
        local dynamicThumbstickFrame = touchControlFrame:FindFirstChild("DynamicThumbstickFrame")
        if not dynamicThumbstickFrame then
            return false
        end
        local absolutePosition = dynamicThumbstickFrame.AbsolutePosition
        local n15 = absolutePosition + dynamicThumbstickFrame.AbsoluteSize
        local mouseLocation = userInputService2:GetMouseLocation()
        local flag5 = absolutePosition.X <= mouseLocation.X and absolutePosition.Y <= mouseLocation.Y and mouseLocation.X <= n15.X and mouseLocation.Y <= n15.Y
        return flag5
    end

    spawn2(function()
        wait3(renderStepped)

        local tbl9 = {
            CFrame = arg.startcf,
            PotentialCFrame = arg.startcf,
            WalkSpeed = 50,
        }

        local raycastParams = RaycastParams.new()
        local v19 = nil
        local character2 = nil
        local n15 = 0
        raycastParams.FilterType = v4.RaycastFilterType.Exclude
        raycastParams.FilterDescendantsInstances = {c2, character}

        local function fn24(arg2, arg3)
            local potentialCFrame = tbl9.PotentialCFrame
            local n16 = arg2 == arg2 and arg2 or 0
            local n17 = arg3 == arg3 and arg3 or 0
            tbl9.PotentialCFrame = potentialCFrame * cframe4(n16, 0, n17)
        end

        table.insert(tbl, mouse2.KeyDown:Connect(function(arg2)
            if arg2 == "f" then
                local flying

                if tbl9.Flying then
                    flying = false
                else
                    flying = true
                end

                tbl9.Flying = flying
                local cFrame3 = tbl9.CFrame
                local position2 = cFrame3.Position
                tbl9.CFrame = cframe4(position2, position2 + cFrame3.LookVector * v6)
            elseif arg2 == "e" then
                if (getFocusedTextBox(userInputService) or not isKeyDown(userInputService, "LeftShift")) and not isKeyDown(userInputService, "RightShift") then
                    fire(v19, localPlayer, "SwitchMode", {})
                else
                    fire(v19, localPlayer, "GoBackAMode", {})
                end
            elseif arg2 == "b" then
                fire(v19, localPlayer, "Attack", {Type = "KaBoom"})
            elseif arg2 == "v" then
                fire(v19, localPlayer, "Attack", {Type = "Bullets"})
            elseif arg2 == "z" then
                fire(v19, localPlayer, "Attack", {Type = "HedShoot"})
            elseif arg2 == "c" then
                fire(v19, localPlayer, "Attack", {Type = "PainlessRain"})
            elseif arg2 == "m" then
                fire(v19, localPlayer, "Attack", {Type = "OwDudeStopMyEars"})
            elseif arg2 == "x" then
                fire(v19, localPlayer, "Attack", {Type = "SingularityBeam"})
            elseif arg2 == "1" then
                fire(v19, localPlayer, "Attack", {Type = "vaporwave"})
            elseif arg2 == "=" then
                fire(v19, localPlayer, "Attack", {Type = "Taunt1"})
            elseif arg2 == "-" then
                fire(v19, localPlayer, "Attack", {Type = "Taunt2"})
            elseif arg2 == "[" then
                fire(v19, localPlayer, "Attack", {Type = "Stressed"})
            elseif arg2 == "]" then
                fire(v19, localPlayer, "Attack", {Type = "TrueCannon"})
            end
        end))

        table.insert(tbl, mouse2.Button1Down:Connect(function()
            if fn23() then
                return
            end
            fire(v19, localPlayer, "Attack", {Type = "ClickAttack"})
        end))

        local raycast = v3.Raycast

        runService:BindToRenderStep("genesislc", 199, function()
            local v20 = nil
            local cFrame3 = tbl9.CFrame
            local position2 = cFrame3.Position
            local position3 = position2

            if not tbl9.Flying then
                local v21 = nil
                raycastParams.FilterDescendantsInstances = {c2, localPlayer.Character}
                local v22 = raycast(v3, position2 - v7, vector2(0, -9000000000, 0), raycastParams)

                if v22 and (position2 - v22.Position).Magnitude < math.huge then
                    v21 = v22
                end

                if v21 then
                    tbl9.CFrame = cframe4(0, v21.Position.Y - cFrame3.Y + 3, 0) * cFrame3
                else
                    tbl9.CFrame = arg.startcf
                    position3 = arg.startcf.Position
                end
            end

            if tbl9.Flying then
                tbl9.PotentialCFrame = cframe4(position3, position3 + getCamCF().LookVector)
            else
                local n16 = getCamCF().LookVector * v6

                if n16.Magnitude > 0.0001 then
                    tbl9.PotentialCFrame = cframe4(position3, position3 + n16)
                end
            end

            fn24(fn2())
            local position4 = tbl9.PotentialCFrame.Position

            if position4.X == position3.X and position4.Z == position3.Z then
                tbl9.Walking = false
            else
                tbl9.Walking = true
                tbl9.CFrame = cframe4(position3, position4) * cframe4(0, 0, n14 / 60 / n13 * n11 * -tbl9.WalkSpeed)
            end

            wait3(renderStepped)

            if userInputService.MouseBehavior == lockCenter then
                local position5 = tbl9.CFrame.Position

                if tbl9.Flying then
                    tbl9.CFrame = cframe4(position5, position5 + getCamCF().LookVector)
                else
                    tbl9.CFrame = cframe4(position5, position5 + getCamCF().LookVector * v6)
                end
            end

            if character2 then
                local v21 = character2

                while true do
                    local key, v22 = next(v21, v20)
                    if key == nil then
                        break
                    end
                    v20 = key

                    if typeof(v22) == "Instance" and isA2(v22, "BasePart") then
                        v22.CanCollide = false
                    end
                end
            end

            if v19 then
                fire(v19, localPlayer, "Movement", {CFrame = tbl9.CFrame, Walking = tbl9.Walking})
            end
        end)

        local function fn25(arg2)
            arg2.Event:Connect(function(arg3, cFrame3)
                local v20 = nil

                if arg3 == "SetCharacter" then
                    character2 = cFrame3.Character
                    local tbl10 = {}
                    local v21 = character2

                    while true do
                        local key, v22 = next(v21, v20)
                        if key == nil then
                            break
                        end
                        v20 = key

                        if typeof(v22) == "Instance" then
                            table.insert(tbl10, v22)
                        end
                    end

                    raycastParams.FilterDescendantsInstances = {character2, c2, tbl10}
                    tbl9.WalkSpeed = cFrame3.WalkSpeed
                    n15 = cFrame3.Mode
                elseif arg3 == "SetPosition" then
                    tbl9.CFrame = cFrame3
                end
            end)
        end

        repeat
            wait2()
        until BindableEvent2

        v19 = BindableEvent2
        fn25(v19)
    end)

    local tbl9 = {
        v4.Font.Antique,
        v4.Font.Arcade,
        v4.Font.Arial,
        v4.Font.ArialBold,
        v4.Font.Bodoni,
        v4.Font.Cartoon,
        v4.Font.Code,
        v4.Font.Fantasy,
        v4.Font.Garamond,
        v4.Font.Highway,
        v4.Font.Legacy,
        v4.Font.SciFi,
        v4.Font.SourceSans,
        v4.Font.SourceSansBold,
        v4.Font.SourceSansItalic,
        v4.Font.SourceSansLight,
        v4.Font.SourceSansSemibold,
    }

    local BillboardGui = new2("BillboardGui", v3)
    BillboardGui.AlwaysOnTop = true
    BillboardGui.Size = udim2(7, 35, 3, 15)
    BillboardGui.StudsOffset = vector2(0, 2, 0)
    BillboardGui.MaxDistance = 10000
    BillboardGui.Name = "Name2"
    TextLabel = new2("TextLabel", BillboardGui)
    TextLabel.BackgroundTransparency = 1
    TextLabel.TextScaled = true
    TextLabel.BorderSizePixel = 0
    TextLabel.Text = "【﻿ LCV4 】"
    TextLabel.Font = "Arcade"
    TextLabel.TextSize = 35
    TextLabel.TextStrokeTransparency = 0
    TextLabel.Size = udim2(1, 0, 0.5, 0)
    TextLabel.Parent = BillboardGui
    TextLabel.TextColor3 = v8
    BillboardGui.Adornee = c2.Head

    spawn2(pcall, function()
        while true do
            wait2(0.025)
            local v19 = tbl9[math.random(#tbl9)]
            TextLabel.Font = v19
            local v20 = udim2(0, math.random(-5, 5), 0.05, math.random(-5, 5))
            TextLabel.Position = v20
            TextLabel.TextColor3 = v12
        end
    end)

    local v19 = color(0, 0, 0)

    spawn2(function()
        local n15, n16, n17
        n17 = 1

        while true do
            if n17 == 1 then
                wait3(event)
                wait3(event)
                wait3(event)
                n15 = 0
                n17 = 2
            elseif n17 == 2 then
                n16 = n15 + 1

                if n16 <= 360 then
                    n17 = 3
                else
                    n17 = 1
                end
            elseif n17 == 3 then
                n15 = n16
                wait3(event)
                v19 = color2(n16 / 360, 1, 1)
                n17 = 2
            end
        end
    end)

    stop = function()
        local v20 = nil
        flag = false
        runService:UnbindFromRenderStep("genesislc")

        while true do
            local key, v21 = next(tbl, v20)
            if key == nil then
                break
            end
            v20 = key
            disconnect2(v21)
        end

        local v21 = nil
        destroy2(BindableEvent2)

        while true do
            local key, v22 = next(tbl3, v21)
            if key == nil then
                break
            end
            v21 = key

            if typeof(v22) == "Instance" then
                destroy2(v22)
            end
        end

        destroy2(BillboardGui)
        local v22 = wait2
        local defer = task.defer
        wait2(6.9)

        wait2 = function()
            defer(coroutine.close, coroutine.running())
            v22()
        end

        wait3 = function()
            defer(coroutine.close, coroutine.running())
            v22()
        end
    end
end

local function fn2()
    local v3 = reanimate()
    if type(v3) ~= "table" then
        return
    end
    M.alignStart()
    local starterGui = findFirstChildOfClass(game, "StarterGui")
    local BindableEvent = new("BindableEvent")
    insGet(starterGui, "SetCore")(starterGui, "ResetButtonCallback", BindableEvent)
    local v4 = connect(insGet(BindableEvent, "Event"), stopreanimate)
    local cframes = v3.cframes
    local getPart = v3.getPart
    local getJoint = v3.getJoint
    local refreshjoints = v3.refreshjoints
    local getVel = v3.getVel
    local getPartFromMesh = v3.getPartFromMesh
    local getPartJoint = v3.getPartJoint
    local setCfr = v3.setCfr
    local Head = getPart("Head")
    local Torso = getPart("Torso")
    local HumanoidRootPart = getPart("HumanoidRootPart")
    local rightArm = getPart("Right Arm")
    local leftArm = getPart("Left Arm")
    local rightLeg = getPart("Right Leg")
    local leftLeg = getPart("Left Leg")
    getJoint("Neck").Part0 = nil
    getJoint("RootJoint").Part0 = nil
    getJoint("Left Shoulder").Part0 = nil
    getJoint("Right Shoulder").Part0 = nil
    getJoint("Right Hip").Part0 = nil
    getJoint("Left Hip").Part0 = nil
    v3.startcf = cframes[HumanoidRootPart]
    local Model = new("Model")
    v3.c2 = Model
    local Part2 = new("Part")
    local SpecialMesh = new("SpecialMesh")
    local Attachment = new("Attachment")
    local Attachment2 = new("Attachment")
    local Attachment3 = new("Attachment")
    local Attachment4 = new("Attachment")
    local Decal = new("Decal")
    local Part3 = new("Part")
    local Attachment5 = new("Attachment")
    local Attachment6 = new("Attachment")
    local Attachment7 = new("Attachment")
    local Attachment8 = new("Attachment")
    local Attachment9 = new("Attachment")
    local Attachment10 = new("Attachment")
    local Attachment11 = new("Attachment")
    local Attachment12 = new("Attachment")
    local Motor6D = new("Motor6D")
    local Motor6D2 = new("Motor6D")
    local Motor6D3 = new("Motor6D")
    local Motor6D4 = new("Motor6D")
    local Motor6D5 = new("Motor6D")
    local Part4 = new("Part")
    local Attachment13 = new("Attachment")
    local Attachment14 = new("Attachment")
    local Part5 = new("Part")
    local Attachment15 = new("Attachment")
    local Attachment16 = new("Attachment")
    local Part6 = new("Part")
    local Attachment17 = new("Attachment")
    local Part7 = new("Part")
    local Attachment18 = new("Attachment")
    local Humanoid = new("Humanoid")
    local Animator = new("Animator")
    local Part8 = new("Part")
    local Attachment19 = new("Attachment")
    local Motor6D6 = new("Motor6D")
    local Script = new("Script")
    local LocalScript = new("LocalScript")
    local BodyColors = new("BodyColors")
    Part2.Name = "Head"
    Part2.Parent = Model
    Part2.Size = vector(2, 1, 1)
    SpecialMesh.Scale = vector(1.25, 1.25, 1.25)
    SpecialMesh.Parent = Part2
    Attachment.Name = "HairAttachment"
    Attachment.Parent = Part2
    Attachment.CFrame = cframe(0, 0.600000024, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment2.Name = "HatAttachment"
    Attachment2.Parent = Part2
    Attachment2.CFrame = cframe(0, 0.600000024, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment3.Name = "FaceFrontAttachment"
    Attachment3.Parent = Part2
    Attachment3.CFrame = cframe(0, 0, -0.600000024, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment4.Name = "FaceCenterAttachment"
    Attachment4.Parent = Part2
    Decal.Name = "face"
    Decal.Parent = Part2
    Part3.Name = "Torso"
    Part3.Parent = Model
    Part3.Size = vector(2, 2, 1)
    Attachment5.Name = "NeckAttachment"
    Attachment5.Parent = Part3
    Attachment5.CFrame = cframe(0, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment6.Name = "BodyFrontAttachment"
    Attachment6.Parent = Part3
    Attachment6.CFrame = cframe(0, 0, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment7.Name = "BodyBackAttachment"
    Attachment7.Parent = Part3
    Attachment7.CFrame = cframe(0, 0, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment8.Name = "LeftCollarAttachment"
    Attachment8.Parent = Part3
    Attachment8.CFrame = cframe(-1, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment9.Name = "RightCollarAttachment"
    Attachment9.Parent = Part3
    Attachment9.CFrame = cframe(1, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment10.Name = "WaistFrontAttachment"
    Attachment10.Parent = Part3
    Attachment10.CFrame = cframe(0, -1, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment11.Name = "WaistCenterAttachment"
    Attachment11.Parent = Part3
    Attachment11.CFrame = cframe(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment12.Name = "WaistBackAttachment"
    Attachment12.Parent = Part3
    Attachment12.CFrame = cframe(0, -1, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Motor6D.C0 = cframe(1, 0.5, 0, 0, 0, 1, 0, 1, -0.0, -1, 0, 0)
    Motor6D.C1 = cframe(-0.5, 0.5, 0, 0, 0, 1, 0, 1, -0.0, -1, 0, 0)
    Motor6D.Part0 = Part3
    Motor6D.Part1 = Part5
    Motor6D.Name = "Right Shoulder"
    Motor6D.Parent = Part3
    Motor6D2.C0 = cframe(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
    Motor6D2.C1 = cframe(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
    Motor6D2.Part0 = Part3
    Motor6D2.Part1 = Part4
    Motor6D2.Name = "Left Shoulder"
    Motor6D2.Parent = Part3
    Motor6D3.C0 = cframe(1, -1, 0, 0, 0, 1, 0, 1, -0.0, -1, 0, 0)
    Motor6D3.C1 = cframe(0.5, 1, 0, 0, 0, 1, 0, 1, -0.0, -1, 0, 0)
    Motor6D3.Part0 = Part3
    Motor6D3.Part1 = Part7
    Motor6D3.Name = "Right Hip"
    Motor6D3.Parent = Part3
    Motor6D4.C0 = cframe(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
    Motor6D4.C1 = cframe(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
    Motor6D4.Part0 = Part3
    Motor6D4.Part1 = Part6
    Motor6D4.Name = "Left Hip"
    Motor6D4.Parent = Part3
    Motor6D5.C0 = cframe(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0.0)
    Motor6D5.C1 = cframe(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0.0)
    Motor6D5.Part0 = Part3
    Motor6D5.Part1 = Part2
    Motor6D5.Name = "Neck"
    Motor6D5.Parent = Part3
    Part4.Name = "Left Arm"
    Part4.Parent = Model
    Part4.CanCollide = false
    Part4.Size = vector(1, 2, 1)
    Attachment13.Name = "LeftShoulderAttachment"
    Attachment13.Parent = Part4
    Attachment13.CFrame = cframe(0, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment14.Name = "LeftGripAttachment"
    Attachment14.Parent = Part4
    Attachment14.CFrame = cframe(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Part5.Name = "Right Arm"
    Part5.Parent = Model
    Part5.CanCollide = false
    Part5.Size = vector(1, 2, 1)
    Attachment15.Name = "RightShoulderAttachment"
    Attachment15.Parent = Part5
    Attachment15.CFrame = cframe(0, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Attachment16.Name = "RightGripAttachment"
    Attachment16.Parent = Part5
    Attachment16.CFrame = cframe(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Part6.Name = "Left Leg"
    Part6.Parent = Model
    Part6.CanCollide = false
    Part6.Size = vector(1, 2, 1)
    Attachment17.Name = "LeftFootAttachment"
    Attachment17.Parent = Part6
    Attachment17.CFrame = cframe(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Part7.Name = "Right Leg"
    Part7.Parent = Model
    Part7.CanCollide = false
    Part7.Size = vector(1, 2, 1)
    Attachment18.Name = "RightFootAttachment"
    Attachment18.Parent = Part7
    Attachment18.CFrame = cframe(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    Humanoid.LeftLeg = Part6
    Humanoid.RightLeg = Part7
    Humanoid.Torso = Part8
    Humanoid.UseJumpPower = false
    Humanoid.Parent = Model
    Animator.Parent = Humanoid
    Part8.Name = "HumanoidRootPart"
    Part8.Parent = Model
    Part8.CanCollide = false
    Part8.Size = vector(2, 2, 1)
    Part8.Transparency = 1
    Attachment19.Name = "RootAttachment"
    Attachment19.Parent = Part8
    Motor6D6.C0 = cframe(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0.0)
    Motor6D6.C1 = cframe(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0.0)
    Motor6D6.Part0 = Part8
    Motor6D6.Part1 = Part3
    Motor6D6.Name = "RootJoint"
    Motor6D6.Parent = Part8
    Script.Name = "Health"
    Script.Parent = Model
    LocalScript.Name = "Animate"
    LocalScript.Parent = Model
    BodyColors.Parent = Model
    Model.PrimaryPart = Part2
    local v5, v6 = getChildren(Model)

    for k, v7 in next, v5, v6 do
        if isA(v7, "BasePart") then
            insSet(v7, "Transparency", 1)
            insSet(v7, "CanQuery", false)
            insSet(v7, "CFrame", v3.startcf)
        end
    end

    local v7 = nil
    mouse.TargetFilter = Model
    insSet(Model, "Name", rs())
    insSet(Model, "Parent", workspace)
    v3.characters[Model] = Model
    v3.refreshrayfilter()
    local head = gp(Model, "Head", "BasePart")
    local torso = gp(Model, "Torso", "BasePart")
    local humanoidRootPart = gp(Model, "HumanoidRootPart", "BasePart")
    local rightArm2 = gp(Model, "Right Arm", "BasePart")
    local leftArm2 = gp(Model, "Left Arm", "BasePart")
    local rightLeg2 = gp(Model, "Right Leg", "BasePart")
    local leftLeg2 = gp(Model, "Left Leg", "BasePart")
    local flag = false
    local flag2 = false

    v3.onground = function()
        return flag
    end

    v3.movementarg = function()
        return flag2
    end

    local v8 = vector(0, -15, 0)
    local v9 = getPartFromMesh(4307568890, 4307568951)
    local v10 = nil

    if v9 then
        getPartJoint(v9).Part1 = nil
    end

    v3.GolemRockBullet = function(arg, arg2, arg3)
        if v10 then
            return
        end
        v10 = arg2
        wait(0.1)
        v10 = arg3
        wait(arg - 0.1)
        v10 = nil
    end

    local function fn3()
        if v10 then
            cframes[v9] = v10
        else
            cframes[v9] = humanoidRootPart.CFrame + v8
        end
    end

    spawn(fn, v3)
    local tbl = {}

    local tbl2 = {
        {
            MeshId = "128216670",
            TextureId = "",
            Part1 = Part,
            C0 = v2,
        },
        {
            MeshId = "4615369575",
            TextureId = "4615393635",
            Part1 = rightArm2,
            C0 = cframe(-1.4, 0.2, 0) * cframe2(math.rad(90), math.rad(-45), math.rad(90)),
        },
        {
            MeshId = "6774735978",
            TextureId = "6774736019",
            Part1 = rightArm2,
            C0 = cframe(0, -0.8, 1) * cframe2(math.rad(90), 0, 0),
        },
        {
            MeshId = "6831441507",
            TextureId = "6833003967",
            Part1 = rightArm2,
            C0 = cframe(1.3, -0.5, 0) * cframe2(math.rad(90), math.rad(20), math.rad(-90)),
        },
        {
            MeshId = "5548423017",
            TextureId = "5548423938",
            Part1 = rightArm2,
            C0 = cframe(1, 1, 0) * cframe2(math.rad(90), math.rad(60), math.rad(-90)),
        },
        {
            MeshId = "5135810417",
            TextureId = "5135790044",
            Part1 = rightArm2,
            C0 = cframe(1.5, -0.7, 0) * cframe2(math.rad(90), math.rad(-5), math.rad(-90)),
        },
        {
            MeshId = "8112803760",
            TextureId = "8112806929",
            Part1 = rightArm2,
            C0 = cframe(0.3, -1.3, 0) * cframe2(math.rad(90), math.rad(-45), math.rad(-90)),
        },
        {
            MeshId = "16026864051",
            TextureId = "16026855721",
            Part1 = rightArm2,
            C0 = cframe(-1, -0.3, 0) * cframe2(math.rad(90), math.rad(-130), math.rad(-90)),
        },
        {
            MeshId = "16026864051",
            TextureId = "16026858951",
            Part1 = rightArm2,
            C0 = cframe(-1, -0.3, 0) * cframe2(math.rad(90), math.rad(-130), math.rad(-90)),
        },
        {
            MeshId = "7028788533",
            TextureId = "7028788564",
            Part1 = rightArm2,
            C0 = cframe(0, -1.5, -0.3) * cframe2(math.rad(170), 0, 0),
        },
        {
            MeshId = "10378641831",
            TextureId = "10378641923",
            Part1 = rightArm2,
            C0 = cframe(0.8, 0.2, 0) * cframe2(math.rad(90), math.rad(45), math.rad(-90)),
        },
        {
            MeshId = "5167396230",
            TextureId = "5167396336",
            Part1 = rightArm2,
            C0 = cframe(0, -1.5, 0.5) * cframe2(math.rad(135), 0, 0),
        },
        {
            MeshId = "5168023086",
            TextureId = "5168023145",
            Part1 = rightArm2,
            C0 = cframe(0, -1.5, 0.5) * cframe2(math.rad(135), 0, 0),
        },
        {
            MeshId = "5168094251",
            TextureId = "5168094296",
            Part1 = rightArm2,
            C0 = cframe(0, -1.5, 0.5) * cframe2(math.rad(135), 0, 0),
        },
        {
            MeshId = "5168084968",
            TextureId = "5168085022",
            Part1 = rightArm2,
            C0 = cframe(0, -1.5, 0.5) * cframe2(math.rad(135), 0, 0),
        },
        {
            MeshId = "5167972852",
            TextureId = "5167972930",
            Part1 = rightArm2,
            C0 = cframe(0, -1.5, 0.5) * cframe2(math.rad(135), 0, 0),
        },
        {
            MeshId = "6410486774",
            TextureId = "6410500978",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "6410486978",
            TextureId = "6410502853",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "6410486686",
            TextureId = "6410499045",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "6309354695",
            TextureId = "6309354775",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "6309354311",
            TextureId = "6309354368",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "6309354126",
            TextureId = "6309354180",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "6309353955",
            TextureId = "6309354001",
            Part1 = rightArm2,
            C0 = cframe(3, 1.3, 0) * cframe2(math.rad(-90), math.rad(145), math.rad(90)),
        },
        {
            MeshId = "76443789550926",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-0.3, -1.35, -0.05) * cframe2(math.rad(90), 0, math.rad(90)),
        },
        {
            MeshId = "77229698901212",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-5.6, -1.57, -0.05) * cframe2(math.rad(90), 0, math.rad(90)),
        },
        {
            MeshId = "76443789550926",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-0.3, -1.35, -0.05) * cframe2(math.rad(90), 0, math.rad(90)),
        },
        {
            MeshId = "77229698901212",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-5.6, -1.57, -0.05) * cframe2(math.rad(90), 0, math.rad(90)),
        },
        {
            MeshId = "97638566524944",
            TextureId = "128238174721913",
            Part1 = rightArm2,
            C0 = LC_GUN_1 * cframe(-5.6, -1.57, -0.05) * cframe2(math.rad(90), 0, math.rad(90)),
            Slot = 1,
        },
        {
            MeshId = "118424096643898",
            TextureId = "128238174721913",
            Part1 = rightArm2,
            C0 = LC_GUN_2 * cframe(-0.3, -1.35, -0.05) * cframe2(math.rad(90), 0, math.rad(90)),
            Slot = 2,
        },
        {
            MeshId = "17497097207",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(0, -2, 0) * cframe2(math.rad(90), math.rad(60), math.rad(90)),
        },
        {
            MeshId = "17550839817",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-0.5, -1.7, 0.25) * cframe2(math.rad(-90), math.rad(-120), math.rad(90)),
        },
        {
            MeshId = "17559536886",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-0.5, -1.7, 0.25) * cframe2(math.rad(-90), math.rad(-120), math.rad(90)),
        },
        {
            MeshId = "15360319051",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-0.2, -1.3, 0) * cframe2(math.rad(-90), math.rad(-120), math.rad(90)),
        },
        {
            MeshId = "16925541747",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(-0.1, 2.7, 2) * cframe2(math.rad(55), math.rad(180), math.rad(0)),
        },
        {
            MeshId = "18772854524",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(0, 1.1, 0.7) * cframe2(math.rad(90), math.rad(180), math.rad(0)),
        },
        {
            MeshId = "71756528155896",
            TextureId = "",
            Part1 = rightArm2,
            C0 = cframe(2, 0, 0) * cframe2(math.rad(-90), math.rad(140), math.rad(90)),
        },
    }

    while true do
        local key, v11 = next(tbl2, v7)
        if key == nil then
            break
        end
        v7 = key
        local v12 = getPartFromMesh(v11.MeshId, v11.TextureId, tbl)
        v11.Handle = v12
        if v11.Slot then
            M.handles[v11.Slot] = v12
        end
        v11.C0 = inverse(v11.C0)
        table.insert(tbl, v12)
        getPartJoint(v12).Part1 = nil
    end

    local function fn4()
        for k, v11 in next, tbl2, nil do
            if v11.Slot then
                cframes[v11.Handle] = cfMul(cfMul(insGet(v11.Part1, "CFrame"), M.GUN), v11.C0)
            else
                cframes[v11.Handle] = cfMul(insGet(v11.Part1, "CFrame"), v11.C0)
            end
        end
    end

    local function fn5()
        setCfr(insGet(humanoidRootPart, "CFrame"))
        insSet(humanoidRootPart, "AssemblyLinearVelocity", getVel())
        refreshjoints(HumanoidRootPart)
        cframes[Head] = insGet(head, "CFrame")
        refreshjoints(Head)
        cframes[Torso] = insGet(torso, "CFrame")
        refreshjoints(Torso)
        cframes[rightArm] = insGet(rightArm2, "CFrame")
        refreshjoints(rightArm)
        cframes[leftArm] = insGet(leftArm2, "CFrame")
        refreshjoints(leftArm)
        cframes[rightLeg] = insGet(rightLeg2, "CFrame")
        refreshjoints(rightLeg)
        cframes[leftLeg] = insGet(leftLeg2, "CFrame")
        refreshjoints(leftLeg)
        fn4()
        fn3()
    end

    v3.addmode("default", {
        idle = function()
            flag = true
            flag2 = false
            fn5()
        end,
        walk = function()
            flag = true
            flag2 = true
            fn5()
        end,
        jump = function()
            flag = false
            flag2 = true
            fn5()
        end,
        fall = function()
            flag = false
            flag2 = false
            fn5()
        end,
    })

    M.alignStart()

    while isReanimated() do
        wait()
    end

    M.alignStop()
    insGet(starterGui, "SetCore")(starterGui, "ResetButtonCallback", true)
    spawn(stop)
    disconnect(v4)
    destroy(BindableEvent)
    destroy(Model)
end

fn2()
