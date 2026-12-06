local genv = (typeof(getgenv) == "function" and getgenv()) or _G
local Uhh = genv.AtsukoUhh
if type(Uhh) ~= "table" or (tonumber(Uhh.version) or 0) < 1 then
	local base = type(genv.AtsukoHubRaw) == "string" and genv.AtsukoHubRaw or "https://raw.githubusercontent.com/atsukohakari/atsuko-test-/main/"
	local ok, src = pcall(function()
		if type(genv.AtsukoHubRead) == "function" then
			local got = genv.AtsukoHubRead("Hub/UhhMoveset.lua")
			if got or genv.AtsukoHubLocal then
				return got
			end
		end
		return game:HttpGet(base .. "Hub/UhhMoveset.lua")
	end)
	local fn = ok and type(src) == "string" and loadstring(src, "=UhhMoveset")
	Uhh = fn and select(2, pcall(fn)) or nil
	if type(Uhh) ~= "table" then
		warn("[R6] couldn't load Hub/UhhMoveset.lua")
		return
	end
end

local U = Uhh.new({
	title = "R6",
	short = "r6",
	jobs = { { "knife", "Knife" } },
	groups = { Sword = "knife" },
	global = "AtsukoR6",
})
if not U then
	return
end

local cloneref = cloneref or function(o)
	return o
end
local Players = cloneref(game:GetService("Players"))

local Player = Players.LocalPlayer

local RunService = cloneref(game:GetService("RunService"))
local Debris = cloneref(game:GetService("Debris"))
local ContentProvider = cloneref(game:GetService("ContentProvider"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local K = U.K
local HatReanimator = U.HatReanimator
local ContextActions = U.ContextActions
local Util_CreateSwitch = U.Util_CreateSwitch
local Util_CreateDropdown = U.Util_CreateDropdown
local Util_CreateButton = U.Util_CreateButton

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local CFI = CF()
local PI = math.pi
local ZERO = V3(0, 0, 0)

local touchOnly = false
pcall(function()
	touchOnly = UserInputService.TouchEnabled == true and UserInputService.KeyboardEnabled ~= true
end)

local FX = {
	burst = {
		{ Texture = "rbxassetid://17618631967", Size = { { 0, 0.5, 0 }, { 0.097, 1, 0.34 }, { 1, 2.5, 0.34 } }, Transparency = { { 0, 0.5, 0 }, { 1, 1, 0 } }, Squash = { { 0, -0.179, 0 }, { 0.518, 0.179, 0 }, { 1, -0.084, 0 } }, Lifetime = { 3, 3.4 }, Speed = { 2, 3 }, Rotation = { -180, 180 }, RotSpeed = { 0, 0 }, Spread = { 180, -180 }, Accel = { 0, -1, 0 }, Drag = 2, Dir = 4, Orient = 0, Shape = 1, Style = 0, InOut = 0, Light = 0, Influence = 0.25, Bright = 1, ZOffset = 2, Locked = false, Rate = 20, Count = 20, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://13358234695", Size = { { 0, 0.5, 0 }, { 0.097, 1, 0.34 }, { 1, 2.5, 0.34 } }, Transparency = { { 0, 0.5, 0 }, { 1, 1, 0 } }, Squash = { { 0, -0.179, 0 }, { 0.518, 0.179, 0 }, { 1, -0.084, 0 } }, Lifetime = { 3, 3.4 }, Speed = { 2, 3 }, Rotation = { -180, 180 }, RotSpeed = { 0, 0 }, Spread = { 180, -180 }, Accel = { 0, -1, 0 }, Drag = 2, Dir = 4, Orient = 0, Shape = 1, Style = 0, InOut = 0, Light = 0, Influence = 0.25, Bright = 1, ZOffset = 2, Locked = false, Rate = 20, Count = 5, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = true },
		{ Texture = "rbxassetid://14601007537", Size = { { 0, 0.684, 0 }, { 0.1, 1.919, 0.781 }, { 0.2, 2.542, 0.781 }, { 0.3, 2.949, 0.781 }, { 0.4, 3.242, 0.781 }, { 0.5, 3.461, 0.781 }, { 0.6, 3.625, 0.781 }, { 0.7, 3.747, 0.781 }, { 0.8, 3.833, 0.781 }, { 0.9, 3.886, 0.781 }, { 1, 3.906, 0.781 } }, Transparency = { { 0, 0.4, 0 }, { 0.3, 0.6, 0 }, { 0.683, 1, 0 }, { 1, 1, 0 } }, Squash = { { 0, 0, 0 }, { 1, 0, 0 } }, Lifetime = { 3, 4.5 }, Speed = { 0.5, 2 }, Rotation = { 25, 90 }, RotSpeed = { 0, 0 }, Spread = { 360, -360 }, Accel = { 0, -2, 0 }, Drag = 3, Dir = 3, Orient = 0, Shape = 0, Style = 0, InOut = 0, Light = 0, Influence = 0.25, Bright = 0.2, ZOffset = 1.5, Locked = false, Rate = 20.5, Count = 8, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://11831908653", Size = { { 0, 0, 0.312 }, { 0.1, 0.732, 0.312 }, { 0.2, 1.099, 0.312 }, { 0.3, 1.342, 0.312 }, { 0.4, 1.517, 0.312 }, { 0.5, 1.644, 0.312 }, { 0.6, 1.737, 0.312 }, { 0.7, 1.803, 0.312 }, { 0.8, 1.846, 0.312 }, { 0.9, 1.869, 0.312 }, { 1, 1.875, 0.312 } }, Transparency = { { 0, 0, 0 }, { 0.579, 0.256, 0 }, { 1, 1, 0 } }, Squash = { { 0, -0.075, 0 }, { 0.359, -0.787, 0 }, { 1, -1.087, 0 } }, Lifetime = { 0.4, 0.6 }, Speed = { 0.5, 7.5 }, Rotation = { 0, 0 }, RotSpeed = { 0, 0 }, Spread = { 360, -360 }, Accel = { 0, 0, 0 }, Drag = 4.5, Dir = 3, Orient = 2, Shape = 0, Style = 1, InOut = 0, Light = 0, Influence = 0, Bright = 1, ZOffset = 2.75, Locked = false, Rate = 35, Count = 4, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
	},
	mist = {
		{ Texture = "rbxassetid://17618631967", Size = { { 0, 0.5, 0 }, { 0.097, 1, 0.34 }, { 1, 2.5, 0.34 } }, Transparency = { { 0, 0.375, 0 }, { 0.387, 0.6, 0 }, { 0.696, 0.722, 0 }, { 1, 0.75, 0 } }, Squash = { { 0, -0.179, 0 }, { 0.518, 0.179, 0 }, { 1, -0.084, 0 } }, Lifetime = { 2, 2.4 }, Speed = { 0.5, 2 }, Rotation = { -180, 180 }, RotSpeed = { 0, 0 }, Spread = { 180, -180 }, Accel = { 0, -1, 0 }, Drag = 2, Dir = 4, Orient = 0, Shape = 0, Style = 0, InOut = 0, Light = 0.1, Influence = 0, Bright = 1, ZOffset = 2, Locked = true, Rate = 20, Count = 5, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://14395391916", Size = { { 0, 0.173, 0.102 }, { 0.1, 0.599, 0.102 }, { 0.2, 0.737, 0.102 }, { 0.3, 0.828, 0.102 }, { 0.4, 0.893, 0.102 }, { 0.5, 0.941, 0.102 }, { 0.6, 0.977, 0.102 }, { 0.7, 1.003, 0.102 }, { 0.8, 1.021, 0.102 }, { 0.9, 1.032, 0.102 }, { 1, 1.036, 0.102 } }, Transparency = { { 0, 0, 0 }, { 0.761, 0.194, 0.087 }, { 1, 1, 0 } }, Squash = { { 0, 0, 0 }, { 0.1, 0.339, 0 }, { 0.2, 0.435, 0 }, { 0.3, 0.493, 0 }, { 0.4, 0.532, 0 }, { 0.5, 0.558, 0 }, { 0.6, 0.576, 0 }, { 0.7, 0.588, 0 }, { 0.8, 0.595, 0 }, { 0.9, 0.599, 0 }, { 1, 0.6, 0 } }, Lifetime = { 0.6, 0.6 }, Speed = { 1, 1 }, Rotation = { 90, 90 }, RotSpeed = { 0, 0 }, Spread = { -360, 360 }, Accel = { 0, 0, 0 }, Drag = 8, Dir = 1, Orient = 2, Shape = 0, Style = 0, InOut = 2, Light = 0.1, Influence = 0, Bright = 2, ZOffset = 0.364, Locked = false, Rate = 20, Count = 2, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
	},
	wound = {
		{ Texture = "rbxassetid://16334183470", Size = { { 0, 0, 0 }, { 0.2, 0.8, 0.4 }, { 1, 0, 0 } }, Transparency = { { 0, 0, 0 }, { 0.106, 0, 0 }, { 0.135, 0.283, 0 }, { 0.342, 0.701, 0 }, { 0.591, 0.908, 0 }, { 1, 1, 0 } }, Squash = { { 0, 0, 0.1 }, { 0.1, 0.581, 0.1 }, { 0.2, 0.69, 0.1 }, { 0.3, 0.742, 0.1 }, { 0.4, 0.77, 0.1 }, { 0.5, 0.785, 0.1 }, { 0.6, 0.793, 0.1 }, { 0.7, 0.798, 0.1 }, { 0.8, 0.799, 0.1 }, { 0.9, 0.8, 0.1 }, { 1, 0.8, 0.1 } }, Lifetime = { 0.5, 1 }, Speed = { 10, 15 }, Rotation = { 105, 105 }, RotSpeed = { 0, 0 }, Spread = { 0, 0 }, Accel = { 0, -20, 0 }, Drag = 0, Dir = 0, Orient = 2, Shape = 0, Style = 0, InOut = 0, Light = 0, Influence = 0.55, Bright = 2, ZOffset = 0, Locked = false, Rate = 30, Count = 30, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://15831536925", Size = { { 0, 0, 0 }, { 0.1, 0.9, 0.795 }, { 1, 0, 0 } }, Transparency = { { 0, 0, 0 }, { 0.199, 0, 0 }, { 0.246, 0.315, 0 }, { 0.309, 0.663, 0 }, { 0.435, 0.891, 0 }, { 1, 1, 0 } }, Squash = { { 0, 0.5, 0 }, { 1, 0.5, 0 } }, Lifetime = { 0.5, 1 }, Speed = { 10, 15 }, Rotation = { 100, 100 }, RotSpeed = { 0, 0 }, Spread = { 0, 0 }, Accel = { 0, -20, 0 }, Drag = 0, Dir = 0, Orient = 2, Shape = 0, Style = 0, InOut = 0, Light = 0.1, Influence = 0.25, Bright = 1, ZOffset = 0, Locked = false, Rate = 30, Count = 30, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://14873081338", Size = { { 0, 0, 0 }, { 0.228, 0.62, 0 }, { 1, 1.45, 0 } }, Transparency = { { 0, 0, 0 }, { 1, 0, 0 } }, Squash = { { 0, 0, 0 }, { 1, 0, 0 } }, Lifetime = { 0.35, 0.6 }, Speed = { 5, 10 }, Rotation = { -360, 360 }, RotSpeed = { 0, 0 }, Spread = { -35, 35 }, Accel = { 0, -10, 0 }, Drag = 0, Dir = 0, Orient = 0, Shape = 0, Style = 0, InOut = 0, Light = 0.25, Influence = 0, Bright = 1, ZOffset = 0, Locked = false, Rate = 10, Count = 10, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://127390785877615", Size = { { 0, 0, 0 }, { 0.226, 0.929, 0.328 }, { 1, 1.694, 0.656 } }, Transparency = { { 0, 0, 0 }, { 1, 0, 0 } }, Squash = { { 0, 0.6, 0 }, { 1, 0.6, 0 } }, Lifetime = { 0.35, 0.8 }, Speed = { 5, 10 }, Rotation = { -360, 360 }, RotSpeed = { 0, 0 }, Spread = { -35, 35 }, Accel = { 0, -10, 0 }, Drag = 0, Dir = 0, Orient = 0, Shape = 0, Style = 0, InOut = 0, Light = 0.25, Influence = 0, Bright = 1, ZOffset = 0, Locked = false, Rate = 20, Count = 20, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://11844845035", Size = { { 0, 0.5, 0.312 }, { 1, 1.062, 0.938 } }, Transparency = { { 0, 1, 0 }, { 0.151, 0.163, 0.05 }, { 0.399, 0.478, 0.049 }, { 0.752, 0.864, 0.033 }, { 1, 1, 0 } }, Squash = { { 0, 0, 0 }, { 1, -0.863, 0 } }, Lifetime = { 0.5, 0.8 }, Speed = { 5, 18 }, Rotation = { 0, 0 }, RotSpeed = { 0, 0 }, Spread = { 45, -45 }, Accel = { 0, -15, 0 }, Drag = 5, Dir = 0, Orient = 2, Shape = 0, Style = 0, InOut = 0, Light = 0, Influence = 0, Bright = 0.4, ZOffset = -0.1, Locked = false, Rate = 25, Count = 25, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
	},
	linger = {
		{ Texture = "rbxassetid://11844845035", Size = { { 0, 0.391, 0 }, { 0.097, 0.781, 0.266 }, { 1, 1.953, 0.266 } }, Transparency = { { 0, 0.5, 0 }, { 0.387, 0.8, 0 }, { 0.696, 0.963, 0 }, { 1, 1, 0 } }, Squash = { { 0, -0.179, 0 }, { 0.518, 0.179, 0 }, { 1, -0.084, 0 } }, Lifetime = { 1, 1.2 }, Speed = { 1, 1.5 }, Rotation = { -180, 180 }, RotSpeed = { -50, 50 }, Spread = { 180, -180 }, Accel = { 0, -0.5, 0 }, Drag = 1, Dir = 4, Orient = 0, Shape = 1, Style = 0, InOut = 0, Light = 0, Influence = 0, Bright = 1, ZOffset = 2, Locked = false, Rate = 15, Count = 20, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
		{ Texture = "rbxassetid://11850794626", Size = { { 0, 0.781, 0 }, { 1, 3.125, 0 } }, Transparency = { { 0, 1, 0 }, { 0.096, 0.75, 0 }, { 0.299, 0.645, 0.179 }, { 0.777, 0.9, 0 }, { 1, 1, 0 } }, Squash = { { 0, 0, 0 }, { 1, 0, 0 } }, Lifetime = { 0.5, 0.75 }, Speed = { 0, 0 }, Rotation = { -180, 180 }, RotSpeed = { -10, 10 }, Spread = { 180, -180 }, Accel = { 0, -1.5, 0 }, Drag = 1.5, Dir = 1, Orient = 0, Shape = 1, Style = 0, InOut = 1, Light = 0, Influence = 0, Bright = 1, ZOffset = 2.5, Locked = false, Rate = 20, Count = 5, Flip = { 2, 1 }, Fps = { 1, 1 }, FlipRandom = false },
	},
}

local BLOOD_A, BLOOD_B = Color3.fromRGB(128, 6, 10), Color3.fromRGB(58, 0, 3)
local FLESH, FLESH_DARK, FAT = Color3.fromRGB(132, 24, 28), Color3.fromRGB(70, 3, 7), Color3.fromRGB(214, 186, 140)
local BONE, MARROW, POOL = Color3.fromRGB(234, 226, 206), Color3.fromRGB(150, 34, 38), Color3.fromRGB(84, 0, 5)
local BONE_EDGE, SKIN, TENDON = Color3.fromRGB(222, 212, 186), Color3.fromRGB(234, 184, 146), Color3.fromRGB(232, 222, 210)
local MUSCLE, MUSCLE_DARK, ARTERY = Color3.fromRGB(128, 22, 26), Color3.fromRGB(88, 8, 12), Color3.fromRGB(150, 18, 26)
local BLOOD_WET, INTESTINE = Color3.fromRGB(92, 0, 6), Color3.fromRGB(214, 140, 136)
local BRUISE, BRUISE_OLD = Color3.fromRGB(74, 36, 92), Color3.fromRGB(122, 112, 60)
local SND = {
	cut = { "rbxassetid://3744368365", "rbxassetid://3744368077" },
	rip = "rbxassetid://4678745096",
	spray = "rbxassetid://5845688763",
	drip = { "rbxassetid://7371795872", "rbxassetid://7371796640" },
	fall = "rbxassetid://5645905885",
	thud = "rbxassetid://3521555808",
	crack = "rbxassetid://4529474217",
}
local CHUNKS = {
	bone = {
		{ "rbxassetid://103843932964356", "rbxassetid://95913853695077", V3(1.78631, 1.37325, 2.81892), 0.2 },
		{ "rbxassetid://138410399318122", "rbxassetid://83666413793344", V3(0.55552, 0.07865, 0.55552), 0.6 },
		{ "rbxassetid://75400473177170", "rbxassetid://129500046366785", V3(0.28486, 0.28233, 0.28486), 0.9 },
	},
	flesh = {
		{ "rbxassetid://112705186731737", "rbxassetid://89084631729502", V3(1.69955, 0.48003, 1.60717), 0.2 },
		{ "rbxassetid://82883194729332", "rbxassetid://135324187766445", V3(1.83418, 0.47443, 1.72216), 0.18 },
	},
}
local DIRS = { [0] = "Right", "Top", "Back", "Left", "Bottom", "Front" }
local ORIENTS = { [0] = "FacingCamera", "FacingCameraWorldUp", "VelocityParallel", "VelocityPerpendicular" }
local SHAPES = { [0] = "Box", "Sphere", "Cylinder", "Disc" }
local STYLES = { [0] = "Volume", "Surface" }
local INOUTS = { [0] = "Outward", "Inward", "InAndOut" }

local PARTS = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local LIMBS = { "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local PART_OPTIONS = { "Random", "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local SIZE = { Torso = V3(2, 2, 1), Head = V3(2, 1, 1), ["Right Arm"] = V3(1, 2, 1), ["Left Arm"] = V3(1, 2, 1), ["Right Leg"] = V3(1, 2, 1), ["Left Leg"] = V3(1, 2, 1) }
local JOINTS = {
	{ "RootJoint", "HumanoidRootPart", "Torso" },
	{ "Neck", "Torso", "Head" },
	{ "Right Shoulder", "Torso", "Right Arm" },
	{ "Left Shoulder", "Torso", "Left Arm" },
	{ "Right Hip", "Torso", "Right Leg" },
	{ "Left Hip", "Torso", "Left Leg" },
}
local STUMP = {
	Head = { body = { V3(0, 1, 0), V3(0, 1, 0), 0.62, 0.6, "neck" }, limb = { V3(0, -0.5, 0), V3(0, -1, 0), 0.62, 0.6, "neck" } },
	["Right Arm"] = { body = { V3(1, 0.5, 0), V3(1, 0, 0), 0.95, 0.95, "socket" }, limb = { V3(0, 1, 0), V3(0, 1, 0), 1, 1, "limb" } },
	["Left Arm"] = { body = { V3(-1, 0.5, 0), V3(-1, 0, 0), 0.95, 0.95, "socket" }, limb = { V3(0, 1, 0), V3(0, 1, 0), 1, 1, "limb" } },
	["Right Leg"] = { body = { V3(0.5, -1, 0), V3(0, -1, 0), 0.95, 0.95, "socket" }, limb = { V3(0, 1, 0), V3(0, 1, 0), 1, 1, "limb" } },
	["Left Leg"] = { body = { V3(-0.5, -1, 0), V3(0, -1, 0), 0.95, 0.95, "socket" }, limb = { V3(0, 1, 0), V3(0, 1, 0), 1, 1, "limb" } },
}
local RAGJ = {
	Head = { V3(0, 1, 0), V3(0, -0.5, 0), true, 40, 45 },
	["Right Arm"] = { V3(1.5, 0.5, 0), V3(0, 0.5, 0), false, 110, 70 },
	["Left Arm"] = { V3(-1.5, 0.5, 0), V3(0, 0.5, 0), false, 110, 70 },
	["Right Leg"] = { V3(0.5, -1, 0), V3(0, 1, 0), false, 80, 25 },
	["Left Leg"] = { V3(-0.5, -1, 0), V3(0, 1, 0), false, 80, 25 },
}
local BEND = {
	Head = ANG(0.5, 1.25, 0.85),
	["Right Arm"] = ANG(0.4, 1.4, -0.5),
	["Left Arm"] = ANG(-0.4, -1.4, -0.5),
	["Right Leg"] = ANG(0.45, 0.8, 0.2),
	["Left Leg"] = ANG(-0.45, -0.8, 0.2),
}
local SHOULDER = { ["Right Arm"] = V3(1.5, 0.5, 0), ["Left Arm"] = V3(-1.5, 0.5, 0) }
local VERT = ANG(PI / 2, 0, 0)
local SKELETON = {
	Head = {
		{ "Sphere", CF(0, 0.1, 0.04), 0.4 },
		{ "Box", CF(0, -0.12, -0.2), V3(0.46, 0.3, 0.32) },
		{ "Box", CF(0, -0.36, -0.14), V3(0.44, 0.1, 0.36) },
		{ "Box", CF(0, -0.27, -0.335), V3(0.32, 0.06, 0.03), "teeth" },
		{ "Sphere", CF(0.14, 0.04, -0.33), 0.09, true },
		{ "Sphere", CF(-0.14, 0.04, -0.33), 0.09, true },
		{ "Box", CF(0, -0.1, -0.37), V3(0.08, 0.12, 0.03), true },
		{ "Box", CF(0.23, -0.05, -0.12), V3(0.06, 0.08, 0.26) },
		{ "Box", CF(-0.23, -0.05, -0.12), V3(0.06, 0.08, 0.26) },
		{ "Cyl", CF(0, -0.45, 0.12) * VERT, 0.07, 0.16 },
	},
	Torso = {
		{ "Box", CF(0, 0.9, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, 0.88, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, 0.7, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, 0.68, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, 0.5, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, 0.48, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, 0.3, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, 0.28, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, 0.1, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, 0.08, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, -0.1, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, -0.12, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, -0.3, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, -0.32, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, -0.5, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, -0.52, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, -0.7, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, -0.72, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Box", CF(0, -0.9, 0.3), V3(0.17, 0.13, 0.15) },
		{ "Box", CF(0, -0.92, 0.41), V3(0.05, 0.08, 0.09) },
		{ "Ring", CF(0, 0.66, 0.02) * VERT, 0.64, 0.05 },
		{ "Ring", CF(0, 0.49, 0.02) * VERT, 0.64, 0.05 },
		{ "Ring", CF(0, 0.32, 0.02) * VERT, 0.64, 0.05 },
		{ "Ring", CF(0, 0.15, 0.02) * VERT, 0.64, 0.05 },
		{ "Ring", CF(0, -0.02, 0.02) * VERT, 0.64, 0.05 },
		{ "Ring", CF(0, -0.19, 0.02) * VERT, 0.57, 0.05 },
		{ "Ring", CF(0, -0.36, 0.02) * VERT, 0.5, 0.05 },
		{ "Box", CF(0, 0.32, -0.45), V3(0.12, 0.8, 0.04) },
		{ "Box", CF(0.42, 0.9, -0.22) * ANG(0, 0.35, 0.12), V3(0.8, 0.06, 0.06) },
		{ "Box", CF(-0.42, 0.9, -0.22) * ANG(0, -0.35, -0.12), V3(0.8, 0.06, 0.06) },
		{ "Box", CF(0.55, 0.55, 0.43) * ANG(0, 0, 0.15), V3(0.45, 0.55, 0.04) },
		{ "Box", CF(-0.55, 0.55, 0.43) * ANG(0, 0, -0.15), V3(0.45, 0.55, 0.04) },
		{ "Box", CF(0.45, -0.72, 0.05) * ANG(0, 0.35, -0.3), V3(0.5, 0.42, 0.06) },
		{ "Box", CF(-0.45, -0.72, 0.05) * ANG(0, -0.35, 0.3), V3(0.5, 0.42, 0.06) },
		{ "Box", CF(0, -0.78, 0.32), V3(0.28, 0.3, 0.1) },
		{ "Box", CF(0, -0.92, -0.25), V3(0.36, 0.08, 0.08) },
		{ "Sphere", CF(0.5, -0.95, 0), 0.12 },
		{ "Sphere", CF(-0.5, -0.95, 0), 0.12 },
	},
	Arm = {
		{ "Sphere", CF(0, 0.85, 0), 0.15 },
		{ "Cyl", CF(0, 0.42, 0) * VERT, 0.075, 0.82 },
		{ "Sphere", CF(0, 0, 0), 0.12 },
		{ "Cyl", CF(0.08, -0.42, 0) * VERT, 0.05, 0.8 },
		{ "Cyl", CF(-0.07, -0.42, 0.03) * VERT, 0.045, 0.82 },
		{ "Box", CF(0, -0.84, 0), V3(0.26, 0.08, 0.1) },
		{ "Cyl", CF(-0.1, -0.96, 0) * VERT, 0.022, 0.18 },
		{ "Cyl", CF(-0.033, -0.96, 0) * VERT, 0.022, 0.18 },
		{ "Cyl", CF(0.034, -0.96, 0) * VERT, 0.022, 0.18 },
		{ "Cyl", CF(0.101, -0.96, 0) * VERT, 0.022, 0.18 },
		{ "Cyl", CF(0, -0.9, -0.1) * VERT, 0.024, 0.14 },
	},
	Leg = {
		{ "Sphere", CF(0, 0.88, 0), 0.15 },
		{ "Cyl", CF(0, 0.45, 0) * VERT, 0.1, 0.86 },
		{ "Sphere", CF(0, 0, 0), 0.13 },
		{ "Sphere", CF(0, 0.02, -0.16), 0.07 },
		{ "Cyl", CF(0, -0.46, 0) * VERT, 0.08, 0.84 },
		{ "Cyl", CF(0.12, -0.46, 0.04) * VERT, 0.035, 0.82 },
		{ "Sphere", CF(0, -0.9, 0), 0.08 },
		{ "Box", CF(0, -0.95, -0.12), V3(0.3, 0.08, 0.42) },
		{ "Box", CF(0, -0.97, -0.38), V3(0.3, 0.04, 0.14) },
	},
}
local KNIFE = {
	{ "Handle", V3(0.16, 0.22, 0.6), Color3.fromRGB(30, 26, 24), "SmoothPlastic", CF(0, 0, 0.05) },
	{ "Guard", V3(0.12, 0.5, 0.08), Color3.fromRGB(72, 72, 78), "Metal", CF(0, 0, -0.29) },
	{ "Blade", V3(0.05, 0.26, 1.05), Color3.fromRGB(196, 200, 208), "Metal", CF(0, 0.02, -0.855) },
	{ "Tip", V3(0.05, 0.19, 0.19), Color3.fromRGB(196, 200, 208), "Metal", CF(0, 0.02, -1.38) * ANG(PI / 4, 0, 0) },
	{ "Edge", V3(0.052, 0.04, 1.0), Color3.fromRGB(236, 238, 242), "Metal", CF(0, -0.11, -0.84) },
	{ "Blood", V3(0.058, 0.27, 0.62), Color3.fromRGB(96, 0, 6), "Glass", CF(0, 0.02, -1.1) },
}
local KNIFE_LEN, KNIFE_DEPTH, REACH = 1.5, 0.55, 1.5
local STAB_UP, STAB_HOLD, STAB_HIT, STAB_STAY, STAB_END = 0.3, 0.37, 0.45, 0.82, 1.15
local SNAP_GRAB, SNAP_AT, SNAP_FREE, SNAP_END = 0.32, 0.62, 0.9, 1.3
local BLOW_T = 0.62
local HOLD = CF(0, -1.05, 0) * ANG(-PI / 2, 0, 0)

local function now()
	return os.clock()
end
local function rr(a, b)
	return a + math.random() * (b - a)
end
local function pick(list)
	return list[math.random(1, #list)]
end
local function smooth(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end
local function upTo(n)
	if n.Y > 0.5 then
		return CFI
	elseif n.Y < -0.5 then
		return ANG(PI, 0, 0)
	elseif n.X > 0.5 then
		return ANG(0, 0, -PI / 2)
	elseif n.X < -0.5 then
		return ANG(0, 0, PI / 2)
	elseif n.Z < -0.5 then
		return ANG(-PI / 2, 0, 0)
	end
	return ANG(PI / 2, 0, 0)
end
local function zTo(n)
	return upTo(n) * ANG(-PI / 2, 0, 0)
end
local function enum(kind, names, n)
	local name = names[n]
	if not name then
		return nil
	end
	local ok, item = pcall(function()
		return Enum[kind][name]
	end)
	return ok and item or nil
end

local Gore = {
	Settings = { Sounds = true, Blood = true, FallDamage = true, BloodLoss = true, Part = "Random", Lighter = touchOnly, Art = true },
	cut = {},
	broken = {},
	blends = {},
	jolts = {},
	bleeders = {},
	pools = {},
	streaks = {},
	blood = 100,
	marks = {},
	ragdoll = nil,
	act = nil,
	xray = false,
	ws = 16,
	jp = 50,
	knife = { state = "away" },
	air = nil,
	touchOnly = touchOnly,
}
local S = Gore.Settings
U.Gore = Gore

local folder = nil
local function goreFolder()
	if folder and folder.Parent then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "AtsukoGore"
	folder.Parent = K.fxFolder
	return folder
end

local ART_DIR = "Atsuko Hub/assets/gore1"
local ART = {
	flesh = "flesh.png",
	bone = "bone.png",
	fat = "fat.png",
	gut = "gut.png",
	stump = "stump.png",
	splat1 = "splat1.png",
	splat2 = "splat2.png",
	splat3 = "splat3.png",
	pool = "pool.png",
	wound = "wound.png",
	gash = "gash.png",
	bruise = "bruise.png",
	drip = "drip.png",
	lump1 = "lump1.mesh",
	lump2 = "lump2.mesh",
	lump3 = "lump3.mesh",
	shard1 = "shard1.mesh",
	shard2 = "shard2.mesh",
	ball = "ball.mesh",
	cap = "cap.mesh",
	coil = "gut.mesh",
}
local VARIANTS = { lump = { "lump1", "lump2", "lump3" }, shard = { "shard1", "shard2" }, splat = { "splat1", "splat2", "splat3" } }
local Art = { ids = {}, ready = false, busy = false }
Gore.Art = Art

local function hubRead(path)
	local base = type(genv.AtsukoHubRaw) == "string" and genv.AtsukoHubRaw or "https://raw.githubusercontent.com/atsukohakari/atsuko-test-/main/"
	local ok, src = pcall(function()
		if type(genv.AtsukoHubRead) == "function" then
			local got = genv.AtsukoHubRead(path)
			if got or genv.AtsukoHubLocal then
				return got
			end
		end
		return game:HttpGet(base .. path)
	end)
	return ok and type(src) == "string" and src or nil
end

local function artFile(file, bytes)
	if type(bytes) ~= "string" or #bytes < 16 then
		return false
	end
	if string.sub(file, -4) == ".png" then
		return string.sub(bytes, 2, 4) == "PNG"
	end
	return string.sub(bytes, 1, 13) == "version 1.01\n"
end

function Art.on()
	return S.Art and Art.ready
end

function Art.pick(key)
	local list = VARIANTS[key]
	return Art.ids[list and pick(list) or key] or ""
end

function Art.load()
	if Art.ready or Art.busy or Art.failed then
		return Art.ready
	end
	Art.busy = true
	local function fail()
		Art.busy, Art.failed = false, true
		return false
	end
	local get = getcustomasset or getsynasset
	if type(get) ~= "function" or type(writefile) ~= "function" or type(isfile) ~= "function" then
		return fail()
	end
	if type(makefolder) == "function" then
		for _, f in ipairs({ "Atsuko Hub", "Atsuko Hub/assets", ART_DIR }) do
			pcall(makefolder, f)
		end
	end
	local ids = {}
	for key, file in pairs(ART) do
		local path = ART_DIR .. "/" .. file
		local okHas, has = pcall(isfile, path)
		if not (okHas and has) then
			local bytes = hubRead("Scripts/_data/gore/" .. file)
			if not artFile(file, bytes) or not pcall(writefile, path, bytes) then
				return fail()
			end
		end
		local ok, id = pcall(get, path)
		if not ok or type(id) ~= "string" or id == "" then
			return fail()
		end
		ids[key] = id
	end
	local d = Instance.new("Decal")
	local m = Instance.new("SpecialMesh")
	pcall(function()
		d.Texture = ids.splat1
		m.MeshType = Enum.MeshType.FileMesh
		m.MeshId = ids.lump1
		m.TextureId = ids.flesh
	end)
	local bad = false
	pcall(function()
		ContentProvider:PreloadAsync({ d, m }, function(_, status)
			if status ~= Enum.AssetFetchStatus.Success then
				bad = true
			end
		end)
	end)
	pcall(function()
		d:Destroy()
		m:Destroy()
	end)
	if bad then
		return fail()
	end
	Art.ids = ids
	Art.ready, Art.busy = true, false
	return true
end

local function light()
	return S.Lighter and 0.45 or 1
end

local function sound(id, at, vol, pitch)
	if not S.Sounds or not id then
		return nil
	end
	return K.sound(type(id) == "table" and pick(id) or id, at, vol, pitch)
end

local function nseq(list, scale)
	local kp = {}
	for i, k in ipairs(list) do
		kp[i] = NumberSequenceKeypoint.new(k[1], k[2] * (scale or 1), (k[3] or 0) * (scale or 1))
	end
	return NumberSequence.new(kp)
end

local function emitter(def, parent, size, dir)
	local e = Instance.new("ParticleEmitter")
	pcall(function()
		e.Enabled = false
		e.Texture = def.Texture
		e.Color = ColorSequence.new(BLOOD_A, BLOOD_B)
		e.Size = nseq(def.Size, size)
		e.Transparency = nseq(def.Transparency)
		e.Lifetime = NumberRange.new(def.Lifetime[1], def.Lifetime[2])
		e.Speed = NumberRange.new(def.Speed[1] * (size or 1), def.Speed[2] * (size or 1))
		e.Rotation = NumberRange.new(def.Rotation[1], def.Rotation[2])
		e.RotSpeed = NumberRange.new(def.RotSpeed[1], def.RotSpeed[2])
		e.SpreadAngle = Vector2.new(def.Spread[1], def.Spread[2])
		e.Acceleration = V3(def.Accel[1], def.Accel[2] - 8, def.Accel[3])
		e.Drag = def.Drag
		e.LightEmission = def.Light
		e.LightInfluence = math.max(def.Influence, 0.35)
		e.Brightness = def.Bright
		e.ZOffset = def.ZOffset
		e.LockedToPart = def.Locked
		e.Rate = def.Rate
		local d = enum("NormalId", DIRS, dir or def.Dir)
		if d then
			e.EmissionDirection = d
		end
		local o = enum("ParticleOrientation", ORIENTS, def.Orient)
		if o then
			e.Orientation = o
		end
		local sh = enum("ParticleEmitterShape", SHAPES, def.Shape)
		if sh then
			e.Shape = sh
		end
		local st = enum("ParticleEmitterShapeStyle", STYLES, def.Style)
		if st then
			e.ShapeStyle = st
		end
		local io = enum("ParticleEmitterShapeInOut", INOUTS, def.InOut)
		if io then
			e.ShapeInOut = io
		end
	end)
	pcall(function()
		e.Squash = nseq(def.Squash)
	end)
	e:SetAttribute("Count", def.Count)
	e.Parent = parent
	return e
end

local function emit(e, mult)
	local n = math.floor((tonumber(e:GetAttribute("Count")) or 1) * (mult or 1) * light() + 0.5)
	if n > 0 then
		pcall(function()
			e:Emit(n)
		end)
	end
end

local function splash(part, local_cf, defs, mult, size)
	if not S.Blood or not part then
		return nil
	end
	local att = Instance.new("Attachment")
	att.Name = "GoreSplash"
	att.CFrame = local_cf
	att.Parent = part
	for _, def in ipairs(defs) do
		emit(emitter(def, att, size), mult)
	end
	Debris:AddItem(att, 6)
	return att
end

local function worldSplash(pos, defs, mult, size)
	if not S.Blood then
		return
	end
	local holder = Instance.new("Part")
	holder.Name = "GoreSplash"
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.Transparency = true, false, false, false, 1
	holder.Size = V3(0.2, 0.2, 0.2)
	holder.CFrame = CF(pos)
	holder.Parent = goreFolder()
	splash(holder, CFI, defs, mult, size)
	Debris:AddItem(holder, 6)
end

local function adorn(class, part, props)
	if not part then
		return nil
	end
	local a = Instance.new(class)
	for k, v in pairs(props) do
		pcall(function()
			a[k] = v
		end)
	end
	pcall(function()
		a.Adornee = part
	end)
	a.Parent = part
	return a
end

local function mark(list, item)
	if item then
		list[#list + 1] = item
	end
	return item
end

local function mat(name)
	local ok, m = pcall(function()
		return Enum.Material[name]
	end)
	return ok and m or nil
end

local BODY_COLOR_KEYS = { Head = "HeadColor3", Torso = "TorsoColor3", ["Right Arm"] = "RightArmColor3", ["Left Arm"] = "LeftArmColor3", ["Right Leg"] = "RightLegColor3", ["Left Leg"] = "LeftLegColor3" }
local skinCache = {}
local function skinOf(name)
	if skinCache[name] then
		return skinCache[name]
	end
	local c = nil
	pcall(function()
		local chars = {}
		if type(K.fd.realCharacter) == "function" then
			chars[#chars + 1] = K.fd.realCharacter()
		end
		chars[#chars + 1] = Player.Character
		for _, char in ipairs(chars) do
			if typeof(char) == "Instance" and not c then
				local bc = char:FindFirstChildOfClass("BodyColors")
				local v = bc and bc[BODY_COLOR_KEYS[name] or "TorsoColor3"]
				if typeof(v) == "Color3" then
					c = v
				else
					local p = char:FindFirstChild(name)
					if p and p:IsA("BasePart") then
						c = p.Color
					end
				end
			end
		end
	end)
	c = typeof(c) == "Color3" and c or SKIN
	skinCache[name] = c
	return c
end

local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

local function gorePart(host, name, size, color, material, local_cf, shape, tag, opts)
	if not host then
		return nil
	end
	opts = opts or {}
	local art = opts.art and Art.on() and opts.art or nil
	if art and art.cf then
		local_cf = art.cf
	end
	local p = Instance.new((opts.wedge and not art) and "WedgePart" or "Part")
	p.Name = name
	p.Size = size
	p.Color = color
	local m = mat(art and "SmoothPlastic" or material)
	if m then
		pcall(function()
			p.Material = m
		end)
	end
	if art then
		local sm = Instance.new("SpecialMesh")
		sm.Name = "GoreShape"
		pcall(function()
			sm.MeshType = Enum.MeshType.FileMesh
			sm.MeshId = Art.pick(art[1])
			sm.TextureId = Art.pick(art[2])
			sm.Scale = art.scale or size
			if art.tint then
				sm.VertexColor = art.tint
			end
		end)
		sm.Parent = p
	elseif shape == "Ellipsoid" then
		local sm = Instance.new("SpecialMesh")
		sm.Name = "GoreShape"
		pcall(function()
			sm.MeshType = Enum.MeshType.Sphere
		end)
		sm.Parent = p
	elseif shape then
		pcall(function()
			p.Shape = Enum.PartType[shape]
		end)
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, false, true
	p.Transparency = art and 0 or opts.transparency or 0
	if art then
		p.Reflectance = art.wet or 0.06
	elseif opts.reflect then
		p.Reflectance = opts.reflect
	end
	pcall(function()
		p.CFrame = host.CFrame * local_cf
	end)
	local wd = Instance.new("Weld")
	wd.Name = "GoreWeld"
	wd.Part0, wd.Part1, wd.C0 = host, p, local_cf
	wd.Parent = p
	p.Parent = goreFolder()
	Gore.marks[#Gore.marks + 1] = { a = p, tag = tag, host = host, weld = wd }
	return p, wd
end

local function decal(p, key, face, transp)
	local d = Instance.new("Decal")
	d.Name = "GoreDecal"
	pcall(function()
		d.Texture = Art.pick(key)
		d.Face = Enum.NormalId[face or "Top"]
		d.Transparency = transp or 0
	end)
	d.Parent = p
	return d
end

local function patch(host, name, w, d, local_cf, key, tag, transp)
	local p = gorePart(host, name, V3(w, 0.02, d), BLOOD_WET, "SmoothPlastic", local_cf, nil, tag, { transparency = 1 })
	if p then
		decal(p, key, "Top", transp)
	end
	return p
end

local function wetSpots(host, F, w, d, y, count, tag)
	for _ = 1, count do
		gorePart(host, "GoreGlaze", V3(rr(0.18, 0.42) * w, rr(0.025, 0.05), rr(0.18, 0.42) * d), BLOOD_WET, "Glass", F * CF(rr(-0.28, 0.28) * w, y, rr(-0.28, 0.28) * d) * ANG(0, rr(0, PI), 0), "Ellipsoid", tag, { transparency = 0.3, reflect = 0.14 })
	end
end

local function splinters(host, at, dia, count, tag)
	for i = 1, count do
		local a = (i / count) * PI * 2 + rr(-0.35, 0.35)
		local h = rr(0.05, 0.11)
		gorePart(host, "GoreSplinter", V3(dia * rr(0.18, 0.26), h, dia * rr(0.2, 0.28)), BONE_EDGE, "Marble", at * CF(math.cos(a) * dia * 0.32, h * 0.5 - 0.015, math.sin(a) * dia * 0.32) * ANG(0, -a + PI / 2, rr(-0.2, 0.2)), nil, tag, { wedge = true, art = { "shard", "bone", scale = V3(dia * 0.16, h * 1.5, dia * 0.16) } })
	end
end

local function boneShaft(host, F, x, z, dia, len, tag)
	local base = F * CF(x, 0, z)
	gorePart(host, "GoreBone", V3(len, dia, dia), BONE, "Marble", base * CF(0, len * 0.5 - 0.06, 0) * ANG(0, 0, PI / 2), "Cylinder", tag, { art = { "shard", "bone", scale = V3(dia, len, dia), cf = base * CF(0, len * 0.5 - 0.06, 0) * ANG(0, rr(0, PI * 2), 0) } })
	gorePart(host, "GorePeriosteum", V3(0.06, dia * 1.1, dia * 1.1), Color3.fromRGB(198, 132, 120), "SmoothPlastic", base * CF(0, 0.06, 0) * ANG(0, 0, PI / 2), "Cylinder", tag)
	local tip = base * CF(0, len - 0.06, 0)
	gorePart(host, "GoreMarrow", V3(0.02, dia * 0.56, dia * 0.56), MARROW, "Pebble", tip * CF(0, 0.004, 0) * ANG(0, 0, PI / 2), "Cylinder", tag)
	gorePart(host, "GoreGlaze", V3(dia * 0.9, 0.04, dia * 0.6), BLOOD_WET, "Glass", base * CF(dia * 0.2, rr(0.1, len * 0.5), 0) * ANG(0, 0, PI / 2), "Ellipsoid", tag, { transparency = 0.25, reflect = 0.14 })
	splinters(host, tip, dia, S.Lighter and 1 or 3, tag)
end

local function boneHead(host, F, x, z, dia, tag)
	local at = F * CF(x, -dia * 0.12, z)
	gorePart(host, "GoreBone", V3(dia, dia, dia), BONE, "Marble", at, "Ball", tag, { art = { "ball", "bone", scale = V3(dia, dia * 0.92, dia), wet = 0.1 } })
	gorePart(host, "GoreCartilage", V3(dia * 0.78, dia * 0.3, dia * 0.78), Color3.fromRGB(216, 224, 232), "SmoothPlastic", at * CF(0, dia * 0.36, 0), "Ellipsoid", tag, { reflect = 0.12 })
	for i = 1, S.Lighter and 1 or 3 do
		local a = (i / 3) * PI * 2 + rr(-0.4, 0.4)
		local len = rr(0.07, 0.13)
		gorePart(host, "GoreLigament", V3(0.07, len, 0.05), Color3.fromRGB(214, 176, 170), "SmoothPlastic", F * CF(x + math.cos(a) * dia * 0.5, len * 0.25, z + math.sin(a) * dia * 0.5) * ANG(rr(-0.9, 0.9), rr(0, PI), rr(-0.9, 0.9)), "Ellipsoid", tag, { reflect = 0.06 })
	end
end

local function rim(w, d, round, u)
	if round then
		local a = u * PI * 2
		local r = w * 0.5
		return V3(math.cos(a) * r, 0, math.sin(a) * r), V3(math.cos(a), 0, math.sin(a)), V3(-math.sin(a), 0, math.cos(a)), PI * w
	end
	local per = 2 * (w + d)
	local s = u * per
	if s < w then
		return V3(-w / 2 + s, 0, d / 2), V3(0, 0, 1), V3(1, 0, 0), per
	elseif s < w + d then
		return V3(w / 2, 0, d / 2 - (s - w)), V3(1, 0, 0), V3(0, 0, -1), per
	elseif s < 2 * w + d then
		return V3(w / 2 - (s - w - d), 0, -d / 2), V3(0, 0, -1), V3(-1, 0, 0), per
	end
	return V3(-w / 2, 0, -d / 2 + (s - 2 * w - d)), V3(-1, 0, 0), V3(0, 0, 1), per
end

local function edgeCF(F, p, out, tan, inset, y, lean)
	local frame = CFrame.fromMatrix(p - out * inset + V3(0, y, 0), tan, V3(0, 1, 0))
	return F * frame * ANG(lean, 0, 0)
end

function Gore.stump(hostName, pos, n, w, d, kind, tag)
	local host = U.parts[hostName]
	if not host then
		return
	end
	local skin = skinOf(hostName)
	local lite = S.Lighter
	local round = kind == "neck"
	local F = CF(pos) * upTo(n) * ANG(0, (kind == "limb" or kind == "socket") and rr(-0.12, 0.12) or 0, 0)
	if round then
		gorePart(host, "GoreNeckSkin", V3(0.2, w, w), skin, "SmoothPlastic", F * CF(0, 0.08, 0) * ANG(0, 0, PI / 2), "Cylinder", tag)
		F = F * CF(0, 0.17, 0)
	end
	local function at(x, y, z, rx, ry, rz)
		return F * CF(x, y, z) * ANG(rx or 0, ry or 0, rz or 0)
	end
	local segs = lite and 8 or 14
	for i = 1, segs do
		local u = (i - 1 + rr(-0.2, 0.2)) / segs
		local p, out, tan, per = rim(w, d, round, u)
		local len = per / segs * rr(0.92, 1.08)
		local h = rr(0.008, 0.022)
		local inset = 0.026 + rr(0, 0.012)
		local zsign = tan:Cross(V3(0, 1, 0)):Dot(out) > 0 and 1 or -1
		local lean = zsign * rr(0.02, 0.12)
		gorePart(host, "GoreSkin", V3(len, h, 0.04), shade(skin, rr(0.9, 1.02)), "SmoothPlastic", edgeCF(F, p, out, tan, inset, h * 0.5 - 0.008, lean), nil, tag)
		if not lite then
			gorePart(host, "GoreDermis", V3(len * 0.95, h * 0.7, 0.025), Color3.fromRGB(226, 160, 150), "SmoothPlastic", edgeCF(F, p, out, tan, inset + 0.032, h * 0.35 - 0.008, lean * 0.5), nil, tag)
		end
	end
	local fats = lite and 6 or 16
	for i = 1, fats do
		local p, out = rim(w, d, round, (i - 1 + rr(0, 0.8)) / fats)
		local s = rr(0.08, 0.13)
		gorePart(host, "GoreFat", V3(s, rr(0.025, 0.045), s * rr(0.9, 1.5)), shade(FAT, rr(0.92, 1.05)), "SmoothPlastic", F * CF(p - out * rr(0.08, 0.1) + V3(0, -0.004, 0)) * ANG(0, rr(0, PI), 0), "Ellipsoid", tag, { reflect = 0.05, art = { "lump", "fat", scale = V3(s * 1.2, 0.07, s * 1.3) } })
	end
	local inner = round and 0.78 or 1
	gorePart(host, "GoreMuscle", V3((w - 0.2) * inner, 0.04, (d - 0.2) * inner), MUSCLE_DARK, "Fabric", at(0, 0.005, 0), round and "Cylinder" or nil, tag, { art = { "cap", "stump", scale = V3(w - 0.05, 0.17, d - 0.05), cf = at(0, 0.035, 0, 0, rr(0, PI * 2), 0), wet = 0.09 } })
	for i = 1, lite and 3 or 8 do
		local col = (i % 3 == 0) and MUSCLE_DARK or (i % 3 == 1) and MUSCLE or Color3.fromRGB(150, 30, 36)
		local sx, sz = rr(0.24, 0.42) * w, rr(0.24, 0.42) * d
		gorePart(host, "GoreMeat", V3(sx, rr(0.1, 0.2), sz), col, "Fabric", at(rr(-0.25, 0.25) * w, 0.005, rr(-0.25, 0.25) * d, 0, rr(0, PI), 0), "Ellipsoid", tag, { art = { "lump", "flesh", scale = V3(sx * 0.7, rr(0.1, 0.16), sz * 0.7), wet = 0.08 } })
	end
	if not lite then
		for _ = 1, 2 do
			gorePart(host, "GoreFascia", V3(rr(0.2, w * 0.45), 0.03, rr(0.04, 0.07)), Color3.fromRGB(232, 220, 214), "SmoothPlastic", at(rr(-0.2, 0.2) * w, 0.07, rr(-0.25, 0.25) * d, 0, rr(0, PI), 0), "Ellipsoid", tag, { transparency = 0.3, reflect = 0.08 })
		end
	end
	if kind == "limb" then
		boneShaft(host, F, rr(-0.05, 0.05), rr(-0.05, 0.05), math.min(w, d) * 0.26, rr(0.36, 0.5), tag)
		gorePart(host, "GoreArtery", V3(0.12, 0.09, 0.09), ARTERY, "Glass", at(w * 0.22, 0.05, -d * 0.2, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.15 })
		gorePart(host, "GoreArteryHole", V3(0.125, 0.04, 0.04), Color3.fromRGB(28, 0, 2), "SmoothPlastic", at(w * 0.22, 0.05, -d * 0.2, 0, 0, PI / 2), "Cylinder", tag)
		gorePart(host, "GoreVein", V3(0.1, 0.07, 0.07), Color3.fromRGB(70, 20, 56), "Glass", at(-w * 0.24, 0.05, d * 0.2, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.1 })
		gorePart(host, "GoreNerve", V3(0.12, 0.045, 0.045), Color3.fromRGB(236, 226, 186), "SmoothPlastic", at(w * 0.04, 0.05, -d * 0.3, 0, 0, PI / 2), "Cylinder", tag)
	elseif kind == "socket" then
		boneHead(host, F, rr(-0.04, 0.04), rr(-0.04, 0.04), math.min(w, d) * 0.36, tag)
		gorePart(host, "GoreArtery", V3(0.1, 0.1, 0.1), ARTERY, "Glass", at(w * 0.27, 0.04, -d * 0.22, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.15 })
		gorePart(host, "GoreArteryHole", V3(0.105, 0.045, 0.045), Color3.fromRGB(28, 0, 2), "SmoothPlastic", at(w * 0.27, 0.04, -d * 0.22, 0, 0, PI / 2), "Cylinder", tag)
	elseif kind == "neck" then
		local back = w * 0.2
		gorePart(host, "GoreVertebra", V3(0.22, 0.14, 0.2), BONE, "Marble", at(0, 0.05, back), "Ellipsoid", tag)
		gorePart(host, "GoreVertebra", V3(0.07, 0.1, 0.13), BONE_EDGE, "Marble", at(0, 0.05, back + 0.14, 0.25, 0, 0), nil, tag, { wedge = true })
		gorePart(host, "GoreSpinalCord", V3(0.03, 0.08, 0.08), Color3.fromRGB(238, 230, 214), "SmoothPlastic", at(0, 0.125, back + 0.02, 0, 0, PI / 2), "Cylinder", tag)
		gorePart(host, "GoreTrachea", V3(0.14, 0.19, 0.19), Color3.fromRGB(222, 180, 172), "SmoothPlastic", at(0, 0.04, -back - 0.03, 0, 0, PI / 2), "Cylinder", tag)
		gorePart(host, "GoreTracheaHole", V3(0.145, 0.11, 0.11), Color3.fromRGB(34, 8, 10), "SmoothPlastic", at(0, 0.04, -back - 0.03, 0, 0, PI / 2), "Cylinder", tag)
		gorePart(host, "GoreEsophagus", V3(0.15, 0.07, 0.1), Color3.fromRGB(176, 92, 96), "SmoothPlastic", at(0, 0.03, -0.01), "Ellipsoid", tag, { reflect = 0.08 })
		for _, sx in ipairs({ -1, 1 }) do
			gorePart(host, "GoreArtery", V3(0.12, 0.08, 0.08), ARTERY, "Glass", at(sx * w * 0.3, 0.05, -w * 0.06, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.15 })
			gorePart(host, "GoreArteryHole", V3(0.125, 0.04, 0.04), Color3.fromRGB(28, 0, 2), "SmoothPlastic", at(sx * w * 0.3, 0.05, -w * 0.06, 0, 0, PI / 2), "Cylinder", tag)
			gorePart(host, "GoreVein", V3(0.1, 0.09, 0.09), Color3.fromRGB(70, 20, 56), "Glass", at(sx * w * 0.34, 0.045, w * 0.04, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.1 })
		end
	elseif kind == "waist" then
		local back = d * 0.26
		gorePart(host, "GoreVertebra", V3(0.34, 0.18, 0.28), BONE, "Marble", at(0, 0.06, back), "Ellipsoid", tag)
		gorePart(host, "GoreVertebra", V3(0.1, 0.12, 0.17), BONE_EDGE, "Marble", at(0, 0.06, back + 0.2, 0.25, 0, 0), nil, tag, { wedge = true })
		gorePart(host, "GoreSpinalCord", V3(0.03, 0.09, 0.09), Color3.fromRGB(238, 230, 214), "SmoothPlastic", at(0, 0.15, back + 0.01, 0, 0, PI / 2), "Cylinder", tag)
		gorePart(host, "GoreArtery", V3(0.14, 0.13, 0.13), ARTERY, "Glass", at(0.12, 0.05, back - 0.2, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.15 })
		gorePart(host, "GoreArteryHole", V3(0.145, 0.07, 0.07), Color3.fromRGB(28, 0, 2), "SmoothPlastic", at(0.12, 0.05, back - 0.2, 0, 0, PI / 2), "Cylinder", tag)
		gorePart(host, "GoreVein", V3(0.13, 0.15, 0.15), Color3.fromRGB(70, 20, 56), "Glass", at(-0.14, 0.05, back - 0.18, 0, 0, PI / 2), "Cylinder", tag, { reflect = 0.1 })
		for _, sx in ipairs({ -1, 1 }) do
			gorePart(host, "GoreKidney", V3(0.3, 0.14, 0.2), Color3.fromRGB(118, 38, 42), "SmoothPlastic", at(sx * 0.5, 0.03, back - 0.04, 0, sx * 0.3, 0), "Ellipsoid", tag, { reflect = 0.1, art = { "lump", "flesh", tint = V3(0.62, 0.42, 0.44), wet = 0.12 } })
		end
		local pinks = { INTESTINE, Color3.fromRGB(200, 122, 118), Color3.fromRGB(222, 156, 150), Color3.fromRGB(186, 104, 104) }
		if Art.on() then
			for i = 1, lite and 2 or 3 do
				local size = V3(rr(0.7, 0.95), rr(0.32, 0.45), rr(0.4, 0.55))
				gorePart(host, "GoreIntestine", size, INTESTINE, "SmoothPlastic", at(rr(-0.4, 0.4), 0.1 + i * 0.05, rr(-0.25, 0.05), rr(-0.3, 0.3), rr(0, PI * 2), rr(-0.3, 0.3)), nil, tag, { art = { "coil", "gut", wet = 0.14 } })
			end
			gorePart(host, "GoreIntestine", V3(0.5, 0.7, 0.35), INTESTINE, "SmoothPlastic", at(rr(-0.3, 0.3), -0.28, -0.3, rr(-0.4, 0.4), rr(0, PI * 2), 0), nil, tag, { art = { "coil", "gut", wet = 0.14 } })
		end
		for _ = 1, (Art.on() and 0) or (lite and 6 or 16) do
			local s = rr(0.11, 0.17)
			gorePart(host, "GoreIntestine", V3(s * rr(1.3, 1.9), s, s), pick(pinks), "SmoothPlastic", at(rr(-0.55, 0.55), rr(0.03, 0.16), rr(-0.3, 0.1), rr(-0.6, 0.6), rr(0, PI), rr(-0.5, 0.5)), "Ellipsoid", tag, { reflect = 0.16 })
		end
		for _ = 1, (Art.on() and 0) or (lite and 1 or 2) do
			local cur = V3(rr(-0.4, 0.4), 0.18, rr(-0.25, 0.05))
			local dir = V3(rr(-0.4, 0.4), 1, rr(-0.5, 0.2)).Unit
			for _ = 1, lite and 3 or 6 do
				local len = rr(0.13, 0.19)
				local nextPos = cur + dir * len
				local mid = (cur + nextPos) * 0.5
				gorePart(host, "GoreIntestine", V3(len * 1.75, 0.12, 0.12), pick(pinks), "SmoothPlastic", F * CFrame.lookAt(mid, nextPos) * ANG(0, PI / 2, 0), "Ellipsoid", tag, { reflect = 0.16 })
				cur = nextPos
				dir = (dir + V3(rr(-0.7, 0.7), rr(-0.3, 0.4), rr(-0.7, 0.7))).Unit
			end
		end
	end
	wetSpots(host, F, w, d, 0.06, lite and 1 or 3, tag)
	for _ = 1, lite and 1 or 2 do
		local p, out, tan = rim(w, d, round, rr(0, 1))
		local len = rr(0.16, 0.28)
		local zsign = tan:Cross(V3(0, 1, 0)):Dot(out) > 0 and 1 or -1
		local flap = F * CFrame.fromMatrix(p + out * 0.014, tan, V3(0, 1, 0)) * ANG(zsign * rr(0.04, 0.2), 0, 0) * CF(0, -len * 0.5, 0)
		local width = rr(0.16, 0.3)
		gorePart(host, "GoreSkinFlap", V3(width, len, 0.025), shade(skin, rr(0.9, 1)), "SmoothPlastic", flap, nil, tag)
		gorePart(host, "GoreSkinUnder", V3(width * 0.9, len * 0.85, 0.02), Color3.fromRGB(198, 92, 92), "SmoothPlastic", flap * CF(0, 0.02, -zsign * 0.016), nil, tag)
	end
	if not lite then
		for i = 1, 3 do
			local len = rr(0.07, 0.15)
			gorePart(host, "GoreSinew", V3(rr(0.03, 0.04), len, rr(0.03, 0.04)), i == 2 and TENDON or Color3.fromRGB(160, 40, 44), "SmoothPlastic", at(rr(-0.3, 0.3) * w, 0.05 + len * 0.25, rr(-0.3, 0.3) * d, rr(-1.1, 1.1), 0, rr(-1.1, 1.1)), "Ellipsoid", tag, { reflect = 0.06 })
		end
	end
end

local function bruise(host, F, size, tag)
	if Art.on() then
		patch(host, "GoreBruise", size * 1.7, size * 1.9, F * CF(0, 0.012, 0) * ANG(0, rr(0, PI * 2), 0), "bruise", tag)
		return
	end
	gorePart(host, "GoreBruise", V3(size * 1.35, 0.012, size * 1.5), BRUISE_OLD, "SmoothPlastic", F * CF(rr(-0.04, 0.04), 0.003, rr(-0.04, 0.04)), "Ellipsoid", tag, { transparency = 0.86 })
	gorePart(host, "GoreBruise", V3(size, 0.016, size * 1.15), BRUISE, "SmoothPlastic", F * CF(rr(-0.04, 0.04), 0.006, rr(-0.04, 0.04)), "Ellipsoid", tag, { transparency = 0.72 })
	gorePart(host, "GoreBruise", V3(size * 0.55, 0.02, size * 0.65), Color3.fromRGB(92, 22, 44), "SmoothPlastic", F * CF(rr(-0.03, 0.03), 0.009, rr(-0.03, 0.03)), "Ellipsoid", tag, { transparency = 0.62 })
end

local function stain(host, F, size, tag)
	local down = F:VectorToObjectSpace(V3(0, -1, 0))
	local dz = math.abs(down.Z) > 0.3 and (down.Z > 0 and 1 or -1) or 1
	if Art.on() then
		for i = 1, S.Lighter and 1 or 2 do
			local k = rr(0.75, 1.15) * size
			patch(host, "GoreStain", k, k, F * CF(rr(-0.15, 0.15) * size, 0.015 + i * 0.003, dz * rr(0, 0.3) * size) * ANG(0, rr(0, PI * 2), 0), "splat", tag)
		end
		return
	end
	for i = 1, S.Lighter and 2 or 4 do
		local k = rr(0.35, 0.6) * size
		gorePart(host, "GoreStain", V3(k * rr(0.8, 1.1), 0.012 + i * 0.002, k * rr(1, 1.5)), i % 2 == 0 and Color3.fromRGB(96, 4, 10) or Color3.fromRGB(70, 2, 8), "Fabric", F * CF(rr(-0.25, 0.25) * size, 0.003 + i * 0.001, dz * rr(0, 0.45) * size) * ANG(0, rr(-0.5, 0.5), 0), "Ellipsoid", tag, { transparency = rr(0.15, 0.35) })
	end
end

local function fracture(hostName, pos, n, tag)
	local host = U.parts[hostName]
	if not host then
		return
	end
	local skin = skinOf(hostName)
	local lite = S.Lighter
	local F = CF(pos) * upTo(n)
	bruise(host, F, 0.7, tag)
	stain(host, F, 0.5, tag)
	if Art.on() then
		patch(host, "GoreGash", 0.6, 0.6, F * CF(0, 0.024, 0) * ANG(0, rr(0, PI * 2), 0), "gash", tag)
		gorePart(host, "GoreMeat", V3(0.24, 0.09, 0.2), MUSCLE, "Fabric", F * CF(rr(-0.03, 0.03), 0.02, rr(-0.03, 0.03)) * ANG(0, rr(0, PI), 0), "Ellipsoid", tag, { art = { "lump", "flesh", wet = 0.08 } })
		local tiltA = F * ANG(rr(-0.4, 0.4), rr(0, PI), rr(0.3, 0.5))
		local lenA = rr(0.42, 0.55)
		gorePart(host, "GoreShard", V3(0.13, lenA, 0.13), BONE, "Marble", tiltA * CF(0, lenA * 0.5 - 0.18, 0), nil, tag, { art = { "shard", "bone", wet = 0.1 } })
		splinters(host, tiltA * CF(0, lenA - 0.18, 0), 0.13, lite and 1 or 3, tag)
		gorePart(host, "GoreShardBlood", V3(0.2, 0.05, 0.13), BLOOD_WET, "Glass", tiltA * CF(0.02, 0.06, 0) * ANG(0, 0, PI / 2), "Ellipsoid", tag, { transparency = 0.25, reflect = 0.14 })
		return
	end
	gorePart(host, "GoreMuscle", V3(0.3, 0.06, 0.24), MUSCLE_DARK, "Fabric", F * CF(0, 0.01, 0), "Ellipsoid", tag)
	gorePart(host, "GoreMeat", V3(0.18, 0.09, 0.14), MUSCLE, "Fabric", F * CF(rr(-0.05, 0.05), 0.02, rr(-0.05, 0.05)) * ANG(0, rr(0, PI), 0), "Ellipsoid", tag)
	for i = 1, lite and 3 or 6 do
		local a = (i / (lite and 3 or 6)) * PI * 2 + rr(-0.25, 0.25)
		gorePart(host, "GoreSkinTear", V3(0.1, 0.022, rr(0.1, 0.17)), shade(skin, rr(0.9, 1)), "SmoothPlastic", F * CF(math.cos(a) * 0.17, 0.02, math.sin(a) * 0.17) * ANG(0, -a + PI / 2, 0) * ANG(rr(0.35, 0.8), 0, 0), nil, tag)
	end
	local tilt = F * ANG(rr(-0.4, 0.4), rr(0, PI), rr(0.3, 0.5))
	local len = rr(0.42, 0.55)
	gorePart(host, "GoreShard", V3(len, 0.12, 0.12), BONE, "Marble", tilt * CF(0, len * 0.5 - 0.18, 0) * ANG(0, 0, PI / 2), "Cylinder", tag)
	local tip = tilt * CF(0, len - 0.18, 0)
	gorePart(host, "GoreMarrow", V3(0.018, 0.065, 0.065), MARROW, "Pebble", tip * CF(0, 0.004, 0) * ANG(0, 0, PI / 2), "Cylinder", tag)
	splinters(host, tip, 0.12, lite and 2 or 3, tag)
	gorePart(host, "GoreShardBlood", V3(0.2, 0.05, 0.13), BLOOD_WET, "Glass", tilt * CF(0.02, 0.06, 0) * ANG(0, 0, PI / 2), "Ellipsoid", tag, { transparency = 0.25, reflect = 0.14 })
	gorePart(host, "GoreGlaze", V3(0.16, 0.03, 0.42), BLOOD_WET, "Glass", F * CF(rr(-0.03, 0.03), 0.02, 0.18), "Ellipsoid", tag, { transparency = 0.3, reflect = 0.14 })
end

local function stabWound(hostName, pos, n, tag)
	local host = U.parts[hostName]
	if not host then
		return
	end
	local F = CF(pos) * upTo(n) * ANG(0, rr(-0.5, 0.5), 0)
	stain(host, F, 0.62, tag)
	if Art.on() then
		patch(host, "GoreStab", 0.42, 0.42, F * CF(0, 0.026, 0), "wound", tag)
		for _, sx in ipairs({ -1, 1 }) do
			gorePart(host, "GoreStabLip", V3(0.05, 0.035, 0.26), MUSCLE_DARK, "Fabric", F * CF(sx * 0.036, 0.018, 0) * ANG(0, 0, sx * 0.25), "Ellipsoid", tag, { art = { "lump", "flesh", wet = 0.1 } })
		end
		gorePart(host, "GoreGlaze", V3(0.1, 0.02, 0.3), BLOOD_WET, "Glass", F * CF(rr(-0.02, 0.02), 0.02, 0.1), "Ellipsoid", tag, { transparency = 0.35, reflect = 0.14 })
		return
	end
	gorePart(host, "GoreStab", V3(0.06, 0.03, 0.28), Color3.fromRGB(26, 0, 3), "SmoothPlastic", F * CF(0, 0.014, 0), "Ellipsoid", tag)
	for _, sx in ipairs({ -1, 1 }) do
		gorePart(host, "GoreStabLip", V3(0.04, 0.034, 0.3), MUSCLE_DARK, "Fabric", F * CF(sx * 0.038, 0.016, 0) * ANG(0, 0, sx * 0.25), "Ellipsoid", tag)
	end
	gorePart(host, "GoreGlaze", V3(0.12, 0.025, 0.36), BLOOD_WET, "Glass", F * CF(rr(-0.02, 0.02), 0.018, 0.12), "Ellipsoid", tag, { transparency = 0.3, reflect = 0.14 })
end

local function bleeder(part, local_cf, life, power, tag)
	if not part then
		return nil
	end
	local att = Instance.new("Attachment")
	att.Name = "GoreBleed"
	att.CFrame = local_cf
	att.Parent = part
	local ems = {}
	if S.Blood then
		for _, def in ipairs(FX.wound) do
			ems[#ems + 1] = emitter(def, att, 0.8, 1)
		end
	end
	local b = { att = att, ems = ems, part = part, cf = local_cf, t0 = now(), life = life * (S.Lighter and 0.7 or 1), power = power, nextBeat = 0, nextDrip = 0, tag = tag }
	Gore.bleeders[#Gore.bleeders + 1] = b
	return b
end

local function setVel(p, v, w)
	pcall(function()
		p.AssemblyLinearVelocity = v
	end)
	pcall(function()
		p.AssemblyAngularVelocity = w or ZERO
	end)
end

local function noCollide(a, b)
	if not (a and b) then
		return
	end
	local c = Instance.new("NoCollisionConstraint")
	c.Part0, c.Part1 = a, b
	c.Parent = a
end

local bodyList, bodyAt = {}, -1
local function bodyParts()
	local t = now()
	if t < bodyAt then
		return bodyList
	end
	bodyAt = t + 2
	local seen, out = {}, {}
	local function add(x)
		if #out < 90 and typeof(x) == "Instance" and not seen[x] and x:IsA("BasePart") and not x:IsDescendantOf(K.fxFolder) then
			seen[x] = true
			out[#out + 1] = x
		end
	end
	local function addAll(model)
		if typeof(model) == "Instance" then
			for _, d in ipairs(model:GetDescendants()) do
				add(d)
			end
		end
	end
	pcall(addAll, Player.Character)
	pcall(function()
		if type(K.fd.realCharacter) == "function" then
			addAll(K.fd.realCharacter())
		end
	end)
	pcall(function()
		for x in pairs(K.fd.cframes) do
			add(x)
		end
	end)
	bodyList = out
	return out
end

local function shield(p)
	for _, b in ipairs(bodyParts()) do
		if b.Parent then
			noCollide(p, b)
		end
	end
	return p
end

local function proxy(name, cf)
	local p = Instance.new("Part")
	p.Name = "Gore" .. name
	p.Size = SIZE[name] or V3(1, 1, 1)
	p.Transparency = 1
	p.CanCollide = true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Anchored = false
	p.Massless = false
	pcall(function()
		p.CustomPhysicalProperties = PhysicalProperties.new(0.9, 0.55, 0, 1, 1)
	end)
	p.CFrame = cf
	p.Parent = goreFolder()
	return shield(p)
end

local function baseVel()
	local v = ZERO
	pcall(function()
		v = K.vel() + (U.state.extra or ZERO)
	end)
	if v.Magnitude > 35 then
		v = v.Unit * 35
	end
	return v
end

local function chunk(kind, pos, out, power)
	local p = Instance.new("Part")
	p.Name = "GoreChunk"
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = kind == "bone" and BONE or FLESH
	p.CFrame = CF(pos) * ANG(rr(-3, 3), rr(-3, 3), rr(-3, 3))
	local mesh = Instance.new("SpecialMesh")
	if Art.on() and math.random() < 0.7 then
		local size = kind == "bone" and V3(rr(0.11, 0.17), rr(0.32, 0.6), rr(0.11, 0.17)) or V3(rr(0.26, 0.52), rr(0.18, 0.32), rr(0.22, 0.44))
		p.Size = size
		p.Reflectance = 0.07
		pcall(function()
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = Art.pick(kind == "bone" and "shard" or "lump")
			mesh.TextureId = Art.pick(kind == "bone" and "bone" or (math.random() < 0.2 and "fat" or "flesh"))
			mesh.Scale = size
		end)
	else
		local def = pick(CHUNKS[kind])
		p.Size = def[3] * def[4]
		pcall(function()
			mesh.MeshType = Enum.MeshType.FileMesh
			mesh.MeshId = def[1]
			mesh.TextureId = def[2]
			mesh.Scale = V3(def[4], def[4], def[4])
		end)
	end
	mesh.Parent = p
	p.Parent = goreFolder()
	local dir = (out + V3(rr(-0.6, 0.6), rr(0.2, 1), rr(-0.6, 0.6)))
	dir = dir.Magnitude > 1e-3 and dir.Unit or V3(0, 1, 0)
	setVel(p, dir * rr(12, 24) * (power or 1), V3(rr(-20, 20), rr(-20, 20), rr(-20, 20)))
	task.delay(0.22, function()
		if p.Parent then
			p.CanCollide = true
		end
	end)
	Debris:AddItem(p, S.Lighter and 10 or 20)
	return p
end

local function chunks(pos, out, power, bones, flesh)
	local n = S.Lighter and 0.5 or 1
	for _ = 1, math.max(1, math.floor((bones or 2) * n + 0.5)) do
		chunk("bone", pos, out, power)
	end
	for _ = 1, math.max(1, math.floor((flesh or 1) * n + 0.5)) do
		chunk("flesh", pos, out, power)
	end
end

local function poolCF(pos, n)
	if math.abs(n.Y) > 0.95 then
		return CF(pos + n * 0.03) * ANG(0, 0, PI / 2)
	end
	return CFrame.lookAt(pos + n * 0.03, pos + n) * ANG(0, PI / 2, 0)
end

local function poolPart(color, transp, key)
	local part = Instance.new("Part")
	part.Name = "BloodPool"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	if key then
		part.Transparency = 1
		part.Size = V3(0.04, 0.2, 0.2)
		local d = decal(part, key, "Right")
		part.Parent = goreFolder()
		return part, d
	end
	pcall(function()
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.Glass
	end)
	part.Color = color
	part.Transparency = transp
	part.Reflectance = 0.12
	part.Size = V3(0.04, 0.2, 0.2)
	local sm = Instance.new("SpecialMesh")
	sm.Name = "GoreShape"
	pcall(function()
		sm.MeshType = Enum.MeshType.Sphere
	end)
	sm.Parent = part
	part.Parent = goreFolder()
	return part
end

local function poolLayout(p)
	local base = poolCF(p.pos, p.n)
	for i, b in ipairs(p.blobs) do
		local r = p.size * b.r
		b.part.Size = V3(b.h, r * (b.sy or 1), r * (b.sz or 1))
		b.part.CFrame = base * CF(b.lift, b.y * p.size, b.z * p.size) * ANG(b.rot or 0, 0, 0)
	end
end

function Gore.pool(pos, n, amount)
	if not S.Blood then
		return nil
	end
	n = n or V3(0, 1, 0)
	for _, p in ipairs(Gore.pools) do
		if p.part.Parent and (p.pos - pos).Magnitude < p.size * 0.5 + 0.35 then
			p.target = math.min(p.target + amount, p.max)
			return p
		end
	end
	local cap = S.Lighter and 10 or 24
	while #Gore.pools >= cap do
		local old = table.remove(Gore.pools, 1)
		for _, b in ipairs(old.blobs or {}) do
			pcall(function()
				b.part:Destroy()
			end)
		end
	end
	local art = Art.on()
	local main, mainDecal = poolPart(POOL, 0.06, art and "pool" or nil)
	local blobs = { { r = 1, sy = rr(0.85, 1.15), sz = rr(0.85, 1.15), y = 0, z = 0, h = 0.04, lift = 0, tr = 0.06, part = main, decal = mainDecal, rot = art and rr(0, PI * 2) or 0 } }
	blobs[1].part.Name = "BloodPool"
	if not art then
		blobs[#blobs + 1] = { r = 1.14, sy = blobs[1].sy, sz = blobs[1].sz, y = rr(-0.04, 0.04), z = rr(-0.04, 0.04), h = 0.03, lift = -0.006, tr = 0.5, part = poolPart(Color3.fromRGB(48, 0, 3), 0.5) }
	end
	for _ = 1, S.Lighter and 1 or (art and 2 or 4) do
		local a = rr(0, PI * 2)
		local dist = rr(0.25, 0.48)
		local col = math.random() < 0.5 and Color3.fromRGB(98, 2, 8) or Color3.fromRGB(70, 0, 4)
		local part, dc = poolPart(col, 0.08, art and "splat" or nil)
		blobs[#blobs + 1] = { r = art and rr(0.5, 0.8) or rr(0.3, 0.62), sy = rr(0.7, 1.3), sz = rr(0.7, 1.3), y = math.cos(a) * dist, z = math.sin(a) * dist, h = 0.035, lift = 0.001 + #blobs * 0.002, tr = art and 0 or 0.08, part = part, decal = dc, rot = rr(0, PI * 2) }
	end
	for i, b in ipairs(blobs) do
		if i > 1 then
			b.part.Name = "BloodPoolEdge"
		end
	end
	local p = { part = blobs[1].part, blobs = blobs, pos = pos, n = n, size = 0.2, target = math.max(amount, 0.5), max = rr(3.2, 5.2), born = now() }
	poolLayout(p)
	Gore.pools[#Gore.pools + 1] = p
	return p
end

local splats = {}
local function flatOn(pos, n)
	local ref = math.abs(n.Y) > 0.9 and V3(1, 0, 0) or V3(0, 1, 0)
	local x = ref:Cross(n).Unit
	return CFrame.fromMatrix(pos + n * 0.012, x, n, x:Cross(n).Unit)
end

function Gore.splat(pos, n, size)
	if not S.Blood then
		return nil
	end
	if not Art.on() then
		return n.Y > 0.6 and Gore.pool(pos, n, size * 0.3) or nil
	end
	local p = Instance.new("Part")
	p.Name = "GoreSplat"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = V3(size, 0.02, size)
	p.CFrame = flatOn(pos, n) * ANG(0, rr(0, PI * 2), 0)
	decal(p, "splat", "Top")
	p.Parent = goreFolder()
	splats[#splats + 1] = p
	while #splats > (S.Lighter and 16 or 40) do
		pcall(function()
			table.remove(splats, 1):Destroy()
		end)
	end
	Debris:AddItem(p, 120)
	return p
end

function Gore.spray(center, count, dist)
	if not S.Blood then
		return
	end
	for _ = 1, count do
		local dir = V3(rr(-1, 1), rr(-0.9, 0.45), rr(-1, 1))
		if dir.Magnitude < 0.1 then
			dir = V3(0, -1, 0)
		end
		local hit = K.ray(center, dir.Unit * (dist or 8), true)
		if hit then
			Gore.splat(hit.Position, hit.Normal, rr(0.9, 2.2))
		end
	end
end

function Gore.dropAt(pos, amount)
	local hit = K.ray(pos, V3(0, -40, 0), true)
	if hit then
		return Gore.pool(hit.Position, hit.Normal, amount)
	end
	return nil
end

local skeleton = {}
local function buildSkeleton()
	for _, a in ipairs(skeleton) do
		pcall(function()
			a:Destroy()
		end)
	end
	table.clear(skeleton)
	for _, name in ipairs(PARTS) do
		local part = U.parts[name]
		local set = SKELETON[name] or (string.find(name, "Arm", 1, true) and SKELETON.Arm) or SKELETON.Leg
		for _, b in ipairs(set) do
			local dark = b[4] == true
			local color = dark and Color3.fromRGB(30, 22, 20) or (b[4] == "teeth" and Color3.fromRGB(252, 250, 242)) or BONE
			local props = { Name = "XRay", AlwaysOnTop = true, ZIndex = (dark or b[4] == "teeth") and 2 or 1, Color3 = color, Transparency = 0.02, Visible = Gore.xray, CFrame = b[2] }
			local class = "SphereHandleAdornment"
			if b[1] == "Sphere" then
				props.Radius = b[3]
			elseif b[1] == "Box" then
				class = "BoxHandleAdornment"
				props.Size = b[3]
			elseif b[1] == "Cyl" then
				class = "CylinderHandleAdornment"
				props.Radius = b[3]
				props.Height = b[4]
			else
				class = "CylinderHandleAdornment"
				props.Radius = b[3]
				props.InnerRadius = b[3] - 0.06
				props.Height = b[4]
			end
			skeleton[#skeleton + 1] = adorn(class, part, props)
		end
	end
end

function Gore.setXRay(on)
	Gore.xray = on == true
	for _, a in ipairs(skeleton) do
		pcall(function()
			a.Visible = Gore.xray
		end)
	end
	for _, m in ipairs(Gore.marks) do
		if m.tag == "crack" then
			pcall(function()
				m.a.Visible = Gore.xray
			end)
		end
	end
end

local function attached(name)
	return U.parts[name] ~= nil and Gore.cut[name] == nil
end

local function handFor(target)
	for _, h in ipairs({ "Right Arm", "Left Arm" }) do
		if h ~= target and attached(h) and not Gore.broken[h] then
			return h
		end
	end
	return nil
end

function Gore.mobility()
	local ws, jp = 16, 50
	local legs = (Gore.cut["Right Leg"] and 1 or 0) + (Gore.cut["Left Leg"] and 1 or 0)
	local brokenLegs = (Gore.broken["Right Leg"] and 1 or 0) + (Gore.broken["Left Leg"] and 1 or 0)
	if Gore.ragdoll or Gore.cut.Head or Gore.broken.Head or Gore.half then
		ws, jp = 0, 0
	elseif legs == 2 then
		ws, jp = 4, 0
	elseif legs == 1 then
		ws, jp = 6, 18
	elseif brokenLegs == 2 then
		ws, jp = 4, 0
	elseif brokenLegs == 1 then
		ws, jp = 9, 25
	end
	if Gore.broken.Torso then
		ws, jp = math.min(ws, 8), math.min(jp, 25)
	end
	if S.BloodLoss and Gore.blood < 45 then
		ws, jp = math.floor(ws * 0.6), math.min(jp, 20)
	end
	if Gore.ws ~= ws then
		Gore.ws = ws
		pcall(function()
			U.hum.WalkSpeed = ws
		end)
	end
	if Gore.jp ~= jp then
		Gore.jp = jp
		pcall(function()
			U.hum.JumpPower = jp
		end)
	end
end

local function moveBase(cf)
	pcall(function()
		U.parts.HumanoidRootPart.CFrame = cf
	end)
	if type(K.fd.setCfr) == "function" then
		pcall(K.fd.setCfr, cf)
	end
end

function Gore.ragdollOn(opts)
	opts = opts or {}
	local W = Gore.W or Gore.anim
	if not W or Gore.ragdoll then
		if Gore.ragdoll and opts.stay then
			Gore.ragdoll.untilT = nil
		end
		return Gore.ragdoll
	end
	local rag = { parts = {}, joints = {}, t0 = now(), untilT = (not opts.stay) and (now() + (opts.seconds or 3)) or nil, followAt = 0 }
	local v = baseVel() + (opts.push or ZERO)
	local spin = V3(rr(-1.6, 1.6), rr(-0.8, 0.8), rr(-1.6, 1.6)) * (opts.spin or 1)
	if spin.Magnitude > 7 then
		spin = spin.Unit * 7
	end
	local center = W.Torso.Position
	local names = opts.only or PARTS
	for _, name in ipairs(names) do
		if U.parts[name] and not Gore.cut[name] and W[name] then
			local p = proxy(name, W[name])
			rag.parts[name] = p
			setVel(p, v + spin:Cross(W[name].Position - center), spin)
		end
	end
	local torso = rag.parts.Torso
	if torso then
		for name, j in pairs(RAGJ) do
			local p = rag.parts[name]
			if p then
				local a0 = Instance.new("Attachment")
				a0.Name = "Rag" .. name
				a0.CFrame = CF(j[1]) * (j[3] and ANG(0, 0, PI / 2) or ANG(0, 0, -PI / 2))
				a0.Parent = torso
				local a1 = Instance.new("Attachment")
				a1.Name = "Rag"
				a1.CFrame = CF(j[2]) * (j[3] and ANG(0, 0, PI / 2) or ANG(0, 0, -PI / 2))
				a1.Parent = p
				local c = Instance.new("BallSocketConstraint")
				pcall(function()
					c.Attachment0, c.Attachment1 = a0, a1
					c.LimitsEnabled = not Gore.broken[name]
					c.UpperAngle = j[4]
					c.TwistLimitsEnabled = not Gore.broken[name]
					c.TwistLowerAngle = -j[5]
					c.TwistUpperAngle = j[5]
					c.MaxFrictionTorque = 4
					c.Restitution = 0
				end)
				c.Parent = torso
				rag.joints[name] = { c = c, a0 = a0, a1 = a1 }
				noCollide(torso, p)
			end
		end
	end
	noCollide(rag.parts["Right Leg"], rag.parts["Left Leg"])
	noCollide(rag.parts.Head, rag.parts["Right Arm"])
	noCollide(rag.parts.Head, rag.parts["Left Arm"])
	Gore.ragdoll = rag
	if Gore.act then
		Gore.act = nil
		if Gore.knife.state == "hand" then
			Gore.knife.heldUntil = now() + 2
		end
	end
	for name in pairs(rag.parts) do
		Gore.blends[name] = nil
	end
	sound(SND.thud, W.Torso.Position, 0.45, rr(0.8, 0.95))
	Gore.mobility()
	return rag
end

local function canStand()
	return not (Gore.cut.Head or Gore.broken.Head or Gore.half)
end

function Gore.ragdollOff(force)
	local rag = Gore.ragdoll
	if not rag then
		return false
	end
	if not force and (not canStand() or Gore.out) then
		return false
	end
	local torso = rag.parts.Torso
	if torso and torso.Parent then
		local base = U.parts.HumanoidRootPart.CFrame
		local tp = torso.CFrame.Position
		local pos = V3(tp.X, base.Y, tp.Z)
		local head = torso.CFrame.UpVector
		head = V3(head.X, 0, head.Z)
		moveBase(head.Magnitude > 0.35 and CFrame.lookAt(pos, pos + head.Unit) or (base - base.Position + pos))
	end
	for name, p in pairs(rag.parts) do
		if p.Parent then
			Gore.blends[name] = { from = p.CFrame, t0 = now(), dur = 0.7 }
		end
		pcall(function()
			p:Destroy()
		end)
	end
	Gore.ragdoll = nil
	Gore.mobility()
	return true
end

function Gore.toggleRagdoll()
	if Gore.ragdoll then
		if not Gore.ragdollOff(false) then
			K.say("You can't get up like this. Heal first", "info", 3)
		end
	else
		local look = ZERO
		pcall(function()
			look = U.parts.Torso.CFrame.LookVector
		end)
		Gore.ragdollOn({ stay = true, push = look * 6 + V3(0, 2, 0) })
	end
end

function Gore.streak(part, pos, n, tag)
	if not part or not S.Blood or math.abs(n.Y) > 0.5 then
		return nil
	end
	local art = Art.on()
	local a, wd = gorePart(part, "GoreStreak", V3(0.02, 0.02, 0.02), BLOOD_WET, "Glass", CF(pos + n * 0.012), "Ellipsoid", tag, { transparency = art and 1 or 0.12, reflect = 0.12 })
	if not a then
		return nil
	end
	if art then
		local sm = a:FindFirstChild("GoreShape")
		if sm then
			sm:Destroy()
		end
		decal(a, "drip", math.abs(n.X) > 0.5 and (n.X > 0 and "Right" or "Left") or (n.Z > 0 and "Back" or "Front"))
	end
	local st = { a = a, weld = wd, pos = pos, n = n, len = 0, max = rr(0.9, 1.6), w = rr(0.09, 0.15) * (art and 2.4 or 1), speed = rr(0.18, 0.32), drops = {}, art = art }
	Gore.streaks[#Gore.streaks + 1] = st
	return st
end

local function partBleed(name, pos, n, life, power, tag)
	local b = bleeder(U.parts[name], CF(pos) * upTo(n), life, power, tag)
	if b then
		Gore.streak(U.parts[name], pos, n, tag)
	end
	return b
end

function Gore.cutLimb(limb, opts)
	opts = opts or {}
	local st = STUMP[limb]
	local W = Gore.W or Gore.anim
	if not st or Gore.cut[limb] or not W or not W[limb] then
		return false
	end
	local rag = Gore.ragdoll
	local p = rag and rag.parts[limb]
	if p then
		rag.parts[limb] = nil
		local j = rag.joints[limb]
		if j then
			for _, x in pairs(j) do
				pcall(function()
					x:Destroy()
				end)
			end
			rag.joints[limb] = nil
		end
	else
		p = proxy(limb, W[limb])
	end
	local torsoCF = W.Torso
	local out = W[limb].Position - torsoCF.Position
	out = out.Magnitude > 1e-3 and out.Unit or torsoCF.RightVector
	local power = opts.power or 1
	setVel(p, baseVel() + out * rr(9, 15) * power + V3(0, rr(7, 13) * power, 0), V3(rr(-9, 9), rr(-9, 9), rr(-9, 9)) * power)
	Gore.cut[limb] = { proxy = p, at = now() }
	Gore.blends[limb] = nil
	if not opts.noBodyStump then
		Gore.stump("Torso", st.body[1], st.body[2], st.body[3], st.body[4], st.body[5], "stump")
		partBleed("Torso", st.body[1], st.body[2], opts.life or 40, opts.bleed or 1, "stump")
		splash(U.parts.Torso, CF(st.body[1]) * upTo(st.body[2]), FX.burst, opts.splash or 1)
	end
	Gore.stump(limb, st.limb[1], st.limb[2], st.limb[3], st.limb[4], st.limb[5], "stump")
	partBleed(limb, st.limb[1], st.limb[2], 7, 0.55, "stump")
	splash(U.parts[limb], CF(st.limb[1]) * upTo(st.limb[2]), FX.mist, 1)
	if not opts.quiet then
		sound(SND.cut, W[limb].Position, 0.9, rr(0.92, 1.08))
		sound(SND.spray, W[limb].Position, 0.7, rr(0.95, 1.1))
	end
	if opts.chunks ~= false then
		chunks((torsoCF * CF(st.body[1])).Position, out, 0.6 * power, 2, 1)
	end
	if not opts.quiet then
		Gore.spray((torsoCF * CF(st.body[1])).Position, S.Lighter and 2 or 5, 6)
		if limb ~= "Head" then
			Gore.jolt("Torso", ANG(0.04, 0, (st.body[1].X > 0 and -1 or 1) * 0.12), 5)
		end
	end
	if limb == "Head" and not opts.noCollapse then
		Gore.ragdollOn({ stay = true, push = out * 2 })
	end
	Gore.mobility()
	return true
end

local function aliveParts(except, withTorso)
	local out = {}
	for _, name in ipairs(withTorso and PARTS or LIMBS) do
		if name ~= except and attached(name) then
			out[#out + 1] = name
		end
	end
	return out
end

function Gore.chosen(kind)
	local want = S.Part
	if want ~= "Random" then
		return want
	end
	if kind == "cut" then
		local list = aliveParts(nil, false)
		return #list > 0 and pick(list) or nil
	elseif kind == "break" then
		local list = {}
		for _, name in ipairs(PARTS) do
			if attached(name) and not Gore.broken[name] and name ~= "Head" then
				list[#list + 1] = name
			end
		end
		return #list > 0 and pick(list) or nil
	end
	return nil
end

function Gore.cutChosen()
	local name = Gore.chosen("cut")
	if not name then
		K.say("Nothing left to cut off", "info", 3)
		return false
	end
	if name == "Torso" then
		return Gore.cutHalf()
	end
	if not attached(name) then
		K.say("Your " .. string.lower(name) .. " is already gone", "info", 3)
		return false
	end
	return Gore.cutLimb(name)
end

function Gore.cutHalf()
	if Gore.half or Gore.cut.Head then
		K.say("You're already in pieces. Heal first", "info", 3)
		return false
	end
	local W = Gore.W or Gore.anim
	if not W then
		return false
	end
	local upper = {}
	for _, name in ipairs({ "Torso", "Head", "Right Arm", "Left Arm" }) do
		if not Gore.cut[name] then
			upper[#upper + 1] = name
		end
	end
	if Gore.ragdoll then
		Gore.ragdollOff(true)
	end
	Gore.half = true
	local back = W.Torso.LookVector * -1
	Gore.ragdollOn({ stay = true, only = upper, push = back * 5 + V3(0, 3, 0), spin = 1.5 })
	local tag = "half"
	Gore.stump("Torso", V3(0, -1, 0), V3(0, -1, 0), 1.95, 0.95, "waist", tag)
	partBleed("Torso", V3(0, -1, 0), V3(0, -1, 0), 45, 1.4, tag)
	splash(U.parts.Torso, CF(0, -1, 0) * upTo(V3(0, -1, 0)), FX.burst, 1.6, 1.2)
	splash(U.parts.Torso, CF(0, -1, 0) * upTo(V3(0, -1, 0)), FX.mist, 1.4, 1.2)
	chunks((W.Torso * CF(0, -1, 0)).Position, back, 0.8, 3, 3)
	Gore.spray((W.Torso * CF(0, -1, 0)).Position, S.Lighter and 4 or 10, 7)
	sound(SND.rip, W.Torso.Position, 1, 0.9)
	sound(SND.spray, W.Torso.Position, 0.9, 0.9)
	Gore.legsFallAt = now() + 1.1
	Gore.mobility()
	return true
end

local function glow(part, color, bright, range)
	local l = Instance.new("PointLight")
	l.Name = "GoreGlow"
	l.Color = color
	l.Brightness = bright
	l.Range = range
	l.Shadows = false
	l.Parent = part
	return l
end

function Gore.burst()
	local b = Gore.blowing
	Gore.blowing = nil
	if b and b.light then
		pcall(function()
			b.light:Destroy()
		end)
	end
	local W = Gore.W or Gore.anim
	if not W then
		return false
	end
	local center = W.Torso.Position
	Gore.blown = true
	for _, limb in ipairs(LIMBS) do
		if attached(limb) then
			Gore.cutLimb(limb, { power = 2.2, quiet = true, chunks = false, noCollapse = true, splash = 0.6 })
		end
	end
	Gore.ragdollOn({ stay = true, push = V3(0, 14, 0), spin = 3 })
	worldSplash(center, FX.burst, 2.2, 1.6)
	worldSplash(center, FX.mist, 2, 1.8)
	chunks(center, V3(0, 1, 0), 1.3, 6, 5)
	for _ = 1, S.Lighter and 2 or 4 do
		Gore.dropAt(center + V3(rr(-3, 3), 1, rr(-3, 3)), rr(1.2, 2.4))
	end
	Gore.spray(center, S.Lighter and 8 or 18, 9)
	local torso = Gore.ragdoll and Gore.ragdoll.parts.Torso
	if torso then
		local flash = glow(torso, Color3.fromRGB(255, 120, 80), 6, 18)
		task.delay(0.12, function()
			pcall(function()
				flash:Destroy()
			end)
		end)
	end
	sound(SND.rip, center, 1, 0.8)
	sound(SND.thud, center, 1, 0.7)
	sound(SND.spray, center, 1, 0.85)
	K.say("Boom", "info", 2)
	return true
end

function Gore.blowApart()
	local W = Gore.W or Gore.anim
	if not W or Gore.blowing then
		return false
	end
	if Gore.ragdoll or Gore.act or not attached("Torso") then
		return Gore.burst()
	end
	local b = { t0 = now() }
	Gore.blowing = b
	b.light = glow(U.parts.Torso, Color3.fromRGB(150, 10, 10), 0.4, 5)
	sound(SND.thud, W.Torso.Position, 0.45, 0.5)
	task.delay(BLOW_T * 0.5, function()
		if Gore.blowing == b then
			sound(SND.thud, U.parts.Torso.Position, 0.6, 0.62)
		end
	end)
	return true
end

local FRACTURE = {
	Head = { V3(0, -0.45, 0.2), V3(0, 0, 1) },
	Torso = { V3(1, 0.3, -0.2), V3(1, 0, 0) },
	["Right Arm"] = { V3(0, -0.1, -0.5), V3(0, 0, -1) },
	["Left Arm"] = { V3(0, -0.1, -0.5), V3(0, 0, -1) },
	["Right Leg"] = { V3(0, -0.25, -0.5), V3(0, 0, -1) },
	["Left Leg"] = { V3(0, -0.25, -0.5), V3(0, 0, -1) },
}

function Gore.breakBone(name, opts)
	opts = opts or {}
	if not name or not U.parts[name] or Gore.broken[name] or Gore.cut[name] then
		return false
	end
	local f = FRACTURE[name]
	local part = U.parts[name]
	local pos = f[1] + V3(0, rr(-0.15, 0.15), 0)
	local n = f[2]
	local bend = BEND[name] or CFI
	local axis, angle = bend:ToAxisAngle()
	Gore.broken[name] = { bend = bend, axis = angle > 1e-4 and axis or nil, angle = angle, at = now() }
	if name == "Torso" then
		Gore.jolt("Torso", CF(0, -0.3, 0) * ANG(-0.3, 0, 0), 4)
	elseif string.find(name, "Leg", 1, true) then
		Gore.jolt("Torso", CF(0, -0.45, 0) * ANG(-0.14, 0, name == "Right Leg" and 0.12 or -0.12), 3.5)
	elseif not opts.snap then
		Gore.jolt("Torso", ANG(0, 0, name == "Right Arm" and -0.08 or 0.08), 6)
	end
	local tag = "break"
	if name ~= "Head" then
		fracture(name, pos, n, tag)
		partBleed(name, pos, n, 9, 0.45, tag)
		splash(part, CF(pos) * upTo(n), FX.burst, 0.45, 0.7)
	else
		gorePart(part, "GoreBruise", V3(0.9, 0.012, 0.5), BRUISE, "Glass", CF(pos) * upTo(n), nil, tag, { transparency = 0.5 })
	end
	local crack = adorn("SphereHandleAdornment", part, { Name = "GoreCrack", AlwaysOnTop = true, ZIndex = 3, Radius = 0.16, CFrame = CF(0, f[1].Y, 0), Color3 = Color3.fromRGB(255, 40, 40), Transparency = 0.15, Visible = Gore.xray })
	Gore.marks[#Gore.marks + 1] = { a = crack, tag = "crack" }
	if not opts.quiet then
		sound(SND.crack, part.Position, 0.8, rr(1.15, 1.35))
		sound(SND.cut, part.Position, 0.5, rr(1.3, 1.5))
	end
	local rag = Gore.ragdoll and Gore.ragdoll.joints[name]
	if rag then
		pcall(function()
			rag.c.LimitsEnabled = false
			rag.c.TwistLimitsEnabled = false
		end)
	end
	if name == "Head" then
		Gore.collapseAt = now() + 0.2
	end
	Gore.mobility()
	return true
end

function Gore.breakChosen()
	local name = Gore.chosen("break")
	if not name then
		K.say("Every bone you have left is already broken", "info", 3)
		return false
	end
	if not attached(name) then
		K.say("Your " .. string.lower(name) .. " is already gone", "info", 3)
		return false
	end
	if Gore.broken[name] then
		K.say("Your " .. string.lower(name) .. " is already broken", "info", 3)
		return false
	end
	if Gore.act then
		return false
	end
	local helper = SHOULDER[name] and handFor(name)
	if helper and not Gore.ragdoll and not Gore.blowing then
		Gore.act = { kind = "snap", t0 = now(), hand = helper, target = name }
		return true
	end
	return Gore.breakBone(name)
end

function Gore.fall(h, speed)
	if not S.FallDamage or h < 20 then
		return 0
	end
	local W = Gore.W or Gore.anim
	local at = W and W.Torso.Position or U.parts.HumanoidRootPart.Position
	local tier = h < 35 and 1 or h < 60 and 2 or h < 110 and 3 or 4
	sound(SND.fall, at, math.clamp(h / 80, 0.35, 1), rr(0.9, 1.05))
	local legs = {}
	for _, n in ipairs({ "Right Leg", "Left Leg" }) do
		if attached(n) then
			legs[#legs + 1] = n
		end
	end
	if tier == 1 then
		if #legs > 0 and math.random() < 0.5 then
			Gore.breakBone(pick(legs), { quiet = false })
		end
		return tier
	end
	local v = baseVel()
	local push = V3(v.X * 0.4, rr(2, 5), v.Z * 0.4)
	Gore.ragdollOn({ seconds = tier == 2 and 2.6 or 4.5, stay = tier == 4, push = push, spin = tier })
	for _, n in ipairs(legs) do
		if tier >= 3 or math.random() < 0.6 then
			Gore.breakBone(n, { quiet = true })
		end
	end
	if tier >= 3 then
		for _, n in ipairs({ "Right Arm", "Left Arm", "Torso" }) do
			if attached(n) and math.random() < (tier == 4 and 0.9 or 0.45) then
				Gore.breakBone(n, { quiet = true })
			end
		end
	end
	sound(SND.crack, at, 0.9, rr(0.95, 1.1))
	if tier >= 3 then
		worldSplash(at, FX.burst, tier == 4 and 1.6 or 0.8, 1.2)
		Gore.dropAt(at + V3(0, 1, 0), tier == 4 and 3.5 or 1.6)
	end
	if tier == 4 then
		local list = aliveParts("Head", false)
		for _ = 1, math.min(#list, math.random(1, 2)) do
			local i = math.random(1, #list)
			Gore.cutLimb(table.remove(list, i), { power = 0.5, quiet = true })
		end
		sound(SND.rip, at, 1, 0.75)
		K.say("Splat", "info", 2)
	end
	return tier
end

local function knifeParts()
	local k = Gore.knife
	if k.parts and k.parts.Handle and k.parts.Handle.Parent then
		return k.parts
	end
	k.parts = {}
	for _, d in ipairs(KNIFE) do
		local p = Instance.new("Part")
		p.Name = "Knife" .. d[1]
		p.Size = d[2]
		p.Color = d[3]
		pcall(function()
			p.Material = Enum.Material[d[4]]
		end)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		if d[1] == "Blade" or d[1] == "Tip" then
			p.Reflectance = 0.25
		end
		p.Parent = goreFolder()
		k.parts[d[1]] = p
	end
	return k.parts
end

local knifeHat = { Group = "Sword", Limb = "Torso", Offset = CFI, Disable = true }
Gore.knifeHat = knifeHat

local function placeKnife(cf, limb, W)
	local k = Gore.knife
	local parts = knifeParts()
	local hat = U.firstOf and U.firstOf("knife")
	local show = cf ~= nil
	for _, d in ipairs(KNIFE) do
		local p = parts[d[1]]
		if show then
			p.CFrame = cf * d[5]
		end
		local hide = not show or hat ~= nil or (d[1] == "Blood" and not k.bloody)
		p.Transparency = hide and 1 or (d[1] == "Blood" and 0.15 or 0)
	end
	k.cf = cf
	if show and limb and W and W[limb] then
		knifeHat.Limb = limb
		knifeHat.Offset = W[limb]:Inverse() * cf * ANG(-PI / 2, 0, 0)
		knifeHat.Disable = nil
	else
		knifeHat.Disable = true
	end
end

local function armFrom(S0, a, torso)
	local up = -a
	local f = torso.LookVector
	local back = -(f - a * f:Dot(a))
	if back.Magnitude < 1e-3 then
		back = torso.UpVector
	end
	back = back.Unit
	local right = up:Cross(back)
	return CFrame.fromMatrix(S0 + a * 0.5, right, up)
end

local function gripPoint(S0, P, n)
	local r1, r2 = REACH, KNIFE_LEN - KNIFE_DEPTH
	local diff = P - S0
	local d = diff.Magnitude
	if d < 1e-3 or d > r1 + r2 or d < math.abs(r1 - r2) then
		return P + n * r2
	end
	local u = diff / d
	local a = (r1 * r1 - r2 * r2 + d * d) / (2 * d)
	local h = math.sqrt(math.max(r1 * r1 - a * a, 0))
	local c = S0 + u * a
	local v = n - u * n:Dot(u)
	if v.Magnitude < 1e-3 then
		v = u:Cross(V3(0, 1, 0))
		if v.Magnitude < 1e-3 then
			v = V3(1, 0, 0)
		end
	end
	return c + v.Unit * h
end

local STAB_FACES = {
	Torso = function()
		return V3(rr(-0.55, 0.55), rr(-0.65, 0.65), -0.5), V3(0, 0, -1)
	end,
	Head = function()
		return V3(rr(-0.35, 0.35), rr(-0.2, 0.25), -0.5), V3(0, 0, -1)
	end,
	Arm = function()
		return V3(0, rr(-0.7, 0.5), -0.5), V3(0, 0, -1)
	end,
	Leg = function()
		return V3(0, rr(-0.6, 0.7), -0.5), V3(0, 0, -1)
	end,
}

function Gore.stabPress()
	if Gore.act then
		return false
	end
	local k = Gore.knife
	if k.state == "stuck" then
		return Gore.pull()
	end
	if Gore.ragdoll then
		K.say("You can't stab while you're down", "info", 3)
		return false
	end
	local target = S.Part
	if target == "Random" then
		local list = {}
		for _, name in ipairs(PARTS) do
			if attached(name) then
				list[#list + 1] = name
				if name == "Torso" then
					list[#list + 1] = name
					list[#list + 1] = name
				end
			end
		end
		target = #list > 0 and pick(list) or nil
	end
	if not target or not attached(target) then
		K.say("That part is already gone", "info", 3)
		return false
	end
	local hand = handFor(target)
	if not hand then
		K.say("You have no free hand to hold the knife", "info", 3)
		return false
	end
	local face = STAB_FACES[target] or (string.find(target, "Arm", 1, true) and STAB_FACES.Arm) or STAB_FACES.Leg
	local p, n = face()
	Gore.act = { kind = "stab", t0 = now(), hand = hand, target = target, p = p, n = n }
	k.state = "hand"
	k.hand = hand
	return true
end

local function stabHit(act, W, knifeCF)
	local k = Gore.knife
	k.state = "stuck"
	k.limb = act.target
	k.local_cf = W[act.target]:Inverse() * knifeCF
	k.bloody = true
	k.wound = act
	local part = U.parts[act.target]
	local tag = "stab"
	stabWound(act.target, act.p, act.n, tag)
	act.bleed = partBleed(act.target, act.p, act.n, 30, 0.3, tag)
	splash(part, CF(act.p) * upTo(act.n), FX.burst, 0.7, 0.8)
	if act.target == "Torso" then
		Gore.jolt("Torso", CF(0, -0.05, 0.08) * ANG(0.16, rr(-0.08, 0.08), 0), 5)
	else
		Gore.jolt(act.target, ANG(rr(-0.3, 0.3), 0, rr(-0.3, 0.3)), 5)
		Gore.jolt("Torso", ANG(0.05, rr(-0.06, 0.06), 0), 6)
	end
	sound(SND.cut, W[act.target].Position, 0.75, rr(1.15, 1.3))
	sound(SND.drip, W[act.target].Position, 0.5, 1)
end

function Gore.pull()
	local k = Gore.knife
	if k.state ~= "stuck" or Gore.act then
		return false
	end
	local W = Gore.W or Gore.anim
	local hand = handFor(nil)
	if not hand or not W or not W[k.limb] then
		Gore.unstick(true)
		return true
	end
	local kcf = W[k.limb] * k.local_cf
	local S0 = W.Torso * SHOULDER[hand]
	if Gore.ragdoll or (kcf.Position - S0).Magnitude > REACH + 1.2 then
		Gore.unstick(true)
		k.state = "away"
		return true
	end
	Gore.act = { kind = "pull", t0 = now(), hand = hand }
	k.hand = hand
	return true
end

function Gore.unstick(gush)
	local k = Gore.knife
	local w = k.wound
	k.state = "hand"
	k.heldUntil = now() + 4
	k.wound = nil
	if w and gush then
		local part = U.parts[w.target]
		splash(part, CF(w.p) * upTo(w.n), FX.burst, 1, 0.9)
		splash(part, CF(w.p) * upTo(w.n), FX.mist, 0.8, 0.8)
		partBleed(w.target, w.p, w.n, 9, 1.1, "stab")
		if part then
			sound(SND.spray, part.Position, 0.8, rr(1, 1.15))
		end
		k.linger = now() + 3
	end
end

local function runAct(W, A)
	local act = Gore.act
	if not act then
		return nil
	end
	local t = now() - act.t0
	local hand = act.hand
	if not W[hand] or not attached(hand) then
		Gore.act = nil
		return nil
	end
	local torso = W.Torso
	local S0 = torso * SHOULDER[hand]
	local side = hand == "Right Arm" and 1 or -1
	local animArm = A[hand] or W[hand]
	local k = Gore.knife
	if act.kind == "stab" then
		if not W[act.target] or not attached(act.target) then
			Gore.act = nil
			return nil
		end
		local tcf = W[act.target]
		local P = tcf * act.p
		local n = tcf:VectorToWorldSpace(act.n)
		local G = gripPoint(S0, P, n)
		local aHit = (G - S0).Unit
		local aUp = torso:VectorToWorldSpace(V3(0.15 * side, 0.55, -0.82)).Unit
		local aBack = (aUp + torso:VectorToWorldSpace(V3(0, 0.14, 0.16))).Unit
		local arm, knife
		if t < STAB_UP then
			local a = math.clamp(t / STAB_UP, 0, 1)
			arm = animArm:Lerp(armFrom(S0, aUp, torso), 1 - (1 - a) * (1 - a) * (1 - a))
			knife = arm * HOLD
		elseif t < STAB_HOLD then
			local a = smooth((t - STAB_UP) / (STAB_HOLD - STAB_UP))
			local sh = 0.012 * a
			arm = armFrom(S0, aUp:Lerp(aBack, a).Unit, torso) * ANG(rr(-sh, sh), 0, rr(-sh, sh))
			knife = arm * HOLD
		elseif t < STAB_HIT then
			local a = math.clamp((t - STAB_HOLD) / (STAB_HIT - STAB_HOLD), 0, 1)
			local dir = aBack:Lerp(aHit, a * a * a).Unit
			arm = armFrom(S0, dir, torso)
			knife = CFrame.lookAt(S0 + dir * REACH, P)
		else
			if not act.hit then
				act.hit = true
				stabHit(act, W, CFrame.lookAt(G, P))
			end
			local x = t - STAB_HIT
			if t < STAB_STAY then
				arm = armFrom(S0, aHit, torso) + aHit * (-0.07 * math.exp(-x * 12))
			elseif t < STAB_END then
				arm = armFrom(S0, aHit, torso):Lerp(animArm, smooth((t - STAB_STAY) / (STAB_END - STAB_STAY)))
			else
				Gore.act = nil
				return nil
			end
		end
		if knife then
			placeKnife(knife, hand, W)
		end
		return arm
	end
	if act.kind == "snap" then
		local T = act.target
		if not W[T] or not attached(T) or not SHOULDER[T] then
			Gore.act = nil
			return nil
		end
		local sT = T == "Right Arm" and 1 or -1
		local ST = torso * SHOULDER[T]
		local fwd = torso:VectorToWorldSpace(V3(-0.32 * sT, -0.06, -1)).Unit
		local lift = torso.UpVector
		local tArm, hArm
		if t < SNAP_GRAB then
			local a = smooth(t / SNAP_GRAB)
			tArm = (A[T] or W[T]):Lerp(armFrom(ST, fwd, torso), a)
			hArm = animArm:Lerp(armFrom(S0, ((ST + fwd * 1.25 + lift * 0.3) - S0).Unit, torso), a)
		elseif t < SNAP_AT then
			local a = (t - SNAP_GRAB) / (SNAP_AT - SNAP_GRAB)
			local sh = 0.008 + 0.03 * a
			local d = (fwd + lift * (0.12 * a)).Unit
			tArm = armFrom(ST, d, torso) * ANG(rr(-sh, sh), 0, rr(-sh, sh))
			hArm = armFrom(S0, ((ST + d * 1.25 + lift * 0.3) - S0).Unit, torso) * ANG(rr(-sh, sh), 0, rr(-sh, sh))
		else
			if not act.snapped then
				act.snapped = true
				Gore.breakBone(T, { snap = true })
			end
			local x = t - SNAP_AT
			local f = x < 0.05 and x / 0.05 or 1 + 0.18 * math.exp(-(x - 0.05) * 9) * math.cos((x - 0.05) * 22)
			local down = fwd:Lerp(-lift, 0.55 * f).Unit
			tArm = armFrom(ST, down, torso) * ANG(0, sT * 1.05 * f, 0)
			local push = armFrom(S0, ((ST + down * 1.25 + lift * 0.22) - S0).Unit, torso)
			if t < SNAP_FREE + 0.05 then
				hArm = push
			elseif t < SNAP_END then
				hArm = push:Lerp(animArm, smooth((t - SNAP_FREE - 0.05) / (SNAP_END - SNAP_FREE - 0.05)))
			else
				Gore.act = nil
				return nil
			end
			if t >= SNAP_FREE and not act.freed then
				act.freed = true
				Gore.blends[T] = { from = tArm, t0 = now(), dur = 0.38, ease = "drop" }
			end
		end
		act.hold = not act.freed and { [T] = tArm } or nil
		return hArm
	end
	if act.kind == "pull" then
		if not act.limb then
			act.limb, act.rel = k.limb, k.local_cf
		end
		local held = act.limb and W[act.limb] and act.rel and (W[act.limb] * act.rel) or nil
		local arm
		if t < 0.25 and held then
			arm = animArm:Lerp(armFrom(S0, (held.Position - S0).Unit, torso), smooth(t / 0.25))
		elseif t < 0.42 and held then
			local a = smooth((t - 0.25) / 0.17)
			local moved = held + held.LookVector * (-1.15 * a)
			if a > 0.45 and not act.gushed then
				act.gushed = true
				Gore.unstick(true)
				k.state = "pulling"
			end
			arm = armFrom(S0, (moved.Position - S0).Unit, torso)
			placeKnife(moved, hand, W)
			act.last = arm
		elseif t < 0.75 then
			if not act.gushed then
				act.gushed = true
				Gore.unstick(true)
			end
			k.state = "hand"
			arm = (act.last or animArm):Lerp(animArm, smooth((t - 0.42) / 0.33))
		else
			k.state = "hand"
			k.heldUntil = now() + 4
			Gore.act = nil
			return nil
		end
		return arm
	end
	Gore.act = nil
	return nil
end

function Gore.heal()
	local W = Gore.W or Gore.anim
	local t = now()
	if Gore.ragdoll then
		Gore.ragdollOff(true)
	end
	for name, c in pairs(Gore.cut) do
		if c.proxy and c.proxy.Parent then
			Gore.blends[name] = { from = c.proxy.CFrame, t0 = t, dur = 0.7 }
		end
		pcall(function()
			c.proxy:Destroy()
		end)
	end
	table.clear(Gore.cut)
	table.clear(Gore.broken)
	table.clear(Gore.jolts)
	if Gore.blowing and Gore.blowing.light then
		pcall(function()
			Gore.blowing.light:Destroy()
		end)
	end
	Gore.blowing, Gore.blown, Gore.collapseAt = nil, nil, nil
	Gore.half = nil
	Gore.legsFallAt = nil
	Gore.act = nil
	for _, b in ipairs(Gore.bleeders) do
		pcall(function()
			b.att:Destroy()
		end)
	end
	table.clear(Gore.bleeders)
	for _, m in ipairs(Gore.marks) do
		pcall(function()
			m.a:Destroy()
		end)
	end
	table.clear(Gore.marks)
	table.clear(Gore.streaks)
	Gore.blood = 100
	Gore.out = nil
	for _, p in ipairs(Gore.pools) do
		p.fade = t
	end
	local k = Gore.knife
	k.state = "away"
	k.wound = nil
	k.bloody = false
	k.linger = nil
	placeKnife(nil)
	Gore.mobility()
	if W then
		K.say("Healed", "ok", 2)
	end
	return true
end

local function bendNow(br, t)
	local age = t - br.at
	if age >= 1.4 or not br.axis then
		return br.bend
	end
	local f
	if age < 0.09 then
		f = -0.16 * smooth(age / 0.09)
	elseif age < 0.15 then
		local a = (age - 0.09) / 0.06
		f = -0.16 + 1.42 * a * a
	else
		local x = age - 0.15
		f = 1 + 0.26 * math.exp(-x * 5) * math.cos(x * 16)
	end
	return CFrame.fromAxisAngle(br.axis, br.angle * f)
end

function Gore.jolt(name, cf, k)
	Gore.jolts[name] = { cf = cf, t0 = now(), k = k or 6 }
end

local function joltOf(name, t)
	local j = Gore.jolts[name]
	if not j then
		return nil
	end
	local age = t - j.t0
	if age > 1.4 then
		Gore.jolts[name] = nil
		return nil
	end
	local f = age < 0.07 and smooth(age / 0.07) or math.exp(-(age - 0.07) * j.k)
	return CFI:Lerp(j.cf, f)
end

local function still(cf)
	return cf.Position.Magnitude < 0.004 and cf.LookVector.Z < -0.99995 and cf.UpVector.Y > 0.99995
end

local function about(cf, pivot, axis, angle)
	return CF(pivot) * CFrame.fromAxisAngle(axis, angle) * CF(-pivot) * cf
end


function Gore.shape(A, base, list)
	local t = now()
	local dt = math.clamp(t - (Gore.shapeT or t), 0, 0.1)
	Gore.shapeT = t
	local W = { HumanoidRootPart = base }
	local crawl = Gore.cut["Right Leg"] and Gore.cut["Left Leg"]
	local oneLeg = (Gore.cut["Right Leg"] and 1 or 0) + (Gore.cut["Left Leg"] and 1 or 0) == 1
	local want = CFI
	if crawl then
		want = CF(0, -2.45, 0) * ANG(-1.35, 0, 0)
	elseif oneLeg then
		want = CF(0, -0.15, 0) * ANG(0, 0, 0.1 * (Gore.cut["Right Leg"] and 1 or -1))
	elseif Gore.broken.Torso then
		want = CF(0, -0.2, 0) * ANG(-0.28, 0, 0)
	end
	local post = (Gore.post or CFI):Lerp(want, 1 - math.exp(-8 * dt))
	Gore.post = not (want == CFI and still(post)) and post or nil
	post = Gore.post or CFI
	local blow = Gore.blowing and math.clamp((t - Gore.blowing.t0) / BLOW_T, 0, 1) or nil
	if blow then
		local sh = 0.012 + 0.05 * blow * blow
		post = post * ANG(0.22 * blow * blow + rr(-sh, sh), rr(-sh, sh), rr(-sh, sh))
	end
	for _, d in ipairs(list) do
		local m = d.m
		local tr = d.t
		local br = Gore.broken[d.p1]
		if br and d.p1 ~= "Torso" then
			local bent = tr * bendNow(br, t)
			if br.lt and t - br.at > 0.6 then
				bent = br.lt:Lerp(bent, 1 - math.exp(-10 * dt))
			end
			br.lt = bent
			tr = bent
		end
		local j = d.p1 ~= "Torso" and joltOf(d.p1, t)
		if j then
			tr = tr * j
		end
		local w = W[d.p0] * m.C0 * tr * m.C1:Inverse()
		if d.p1 == "Torso" then
			local jt = joltOf("Torso", t)
			if Gore.post or jt or blow then
				w = base * post * (jt or CFI) * (base:Inverse() * w)
			end
		end
		W[d.p1] = w
	end
	if blow then
		local torso = W.Torso
		for name, side in pairs({ ["Right Arm"] = 1, ["Left Arm"] = -1 }) do
			if W[name] then
				W[name] = about(W[name], (torso * CF(1.5 * side, 0.5, 0)).Position, torso.LookVector, -side * 0.9 * smooth(blow))
			end
		end
		local sh = 0.02 + 0.06 * blow * blow
		for _, name in ipairs(LIMBS) do
			if W[name] then
				W[name] = W[name] * ANG(rr(-sh, sh), rr(-sh, sh), rr(-sh, sh))
			end
		end
	end
	for name, c in pairs(Gore.cut) do
		if c.proxy and c.proxy.Parent then
			W[name] = c.proxy.CFrame
		end
	end
	local rag = Gore.ragdoll
	if rag then
		for name, p in pairs(rag.parts) do
			if p.Parent then
				W[name] = p.CFrame
			end
		end
	end
	for name, b in pairs(Gore.blends) do
		local x = math.clamp((t - b.t0) / b.dur, 0, 1)
		if W[name] then
			W[name] = b.from:Lerp(W[name], b.ease == "drop" and x * x or smooth(x))
		end
		if x >= 1 or not W[name] then
			Gore.blends[name] = nil
		end
	end
	if Gore.act then
		local arm = runAct(W, A)
		local act = Gore.act
		if arm and act then
			W[act.hand] = arm
		end
		if act and act.hold then
			for name, cf in pairs(act.hold) do
				W[name] = cf
			end
		end
	end
	return W
end

local motorList = nil
local function motors()
	if motorList then
		return motorList
	end
	local parts = U.parts
	local out = {}
	for i, j in ipairs(JOINTS) do
		local holder = j[1] == "RootJoint" and parts.HumanoidRootPart or parts.Torso
		local m = holder and holder:FindFirstChild(j[1])
		if not m then
			return nil
		end
		out[i] = { m = m, name = j[1], p0 = j[2], p1 = j[3] }
	end
	motorList = out
	return out
end

local animT, written = {}, {}
local wasActive = false
function Gore.active()
	return next(Gore.cut) ~= nil or next(Gore.broken) ~= nil or Gore.ragdoll ~= nil or next(Gore.blends) ~= nil or Gore.act ~= nil or Gore.post ~= nil or next(Gore.jolts) ~= nil or Gore.blowing ~= nil
end

function Gore.pose(base)
	local list = motors()
	if not list then
		return nil
	end
	base = base or U.parts.HumanoidRootPart.CFrame
	local A = { HumanoidRootPart = base }
	for _, d in ipairs(list) do
		local m = d.m
		local t = m.Transform
		if written[m] ~= nil and t == written[m] then
			t = animT[m] or CFI
		else
			animT[m] = t
		end
		d.t = t
		A[d.p1] = A[d.p0] * m.C0 * t * m.C1:Inverse()
	end
	Gore.anim = A
	if not Gore.active() then
		if wasActive then
			wasActive = false
			for _, d in ipairs(list) do
				d.m.Transform = animT[d.m] or CFI
				written[d.m] = nil
			end
		end
		Gore.W = A
		return A
	end
	wasActive = true
	local W = Gore.shape(A, base, list)
	for _, d in ipairs(list) do
		local m = d.m
		local t = m.C0:Inverse() * W[d.p0]:Inverse() * W[d.p1] * m.C1
		m.Transform = t
		written[m] = t
	end
	Gore.W = W
	return W
end

local function splatter(b, power)
	local ok, cf = pcall(function()
		return b.part.CFrame * b.cf
	end)
	if not ok or not cf then
		return
	end
	local dir = cf.UpVector * rr(2.5, 5.5) * power + V3(rr(-1, 1), -rr(1.5, 3.5), rr(-1, 1))
	local hit = K.ray(cf.Position, dir, true)
	if hit then
		if hit.Normal.Y > 0.6 then
			Gore.pool(hit.Position, hit.Normal, rr(0.18, 0.4) * power)
		else
			Gore.splat(hit.Position, hit.Normal, rr(0.5, 1.1) * power)
		end
	end
end

local function bleedStep(t, dt)
	local loss = 0
	for i = #Gore.bleeders, 1, -1 do
		local b = Gore.bleeders[i]
		local age = t - b.t0
		if age > b.life or not b.att.Parent then
			pcall(function()
				b.att:Destroy()
			end)
			table.remove(Gore.bleeders, i)
		else
			local power = b.power * (1 - age / b.life) * math.clamp(Gore.blood / 60, 0.25, 1)
			if not Gore.cut[b.part.Name] then
				loss += power
			end
			if t >= b.nextBeat then
				b.nextBeat = t + Gore.beat()
				for _, e in ipairs(b.ems) do
					emit(e, power * 0.55)
				end
				if S.Blood and power > 0.3 and math.random() < (S.Lighter and 0.35 or 0.7) then
					splatter(b, power)
				end
			end
			if t >= b.nextDrip and S.Blood then
				b.nextDrip = t + (S.Lighter and 0.9 or 0.5)
				local ok, pos = pcall(function()
					return (b.part.CFrame * b.cf).Position
				end)
				if ok and pos then
					local p = Gore.dropAt(pos, 0.25 * power + 0.05)
					if p and math.random() < 0.12 * power then
						sound(SND.drip, pos, 0.25, rr(0.9, 1.1))
					end
				end
			end
		end
	end
	if S.BloodLoss then
		if loss > 0 then
			Gore.blood = math.max(0, Gore.blood - loss * dt * 2.2)
		elseif Gore.blood < 100 and not Gore.out then
			Gore.blood = math.min(100, Gore.blood + dt * 0.6)
		end
		if Gore.blood < 20 and not Gore.out then
			Gore.out = true
			Gore.ragdollOn({ stay = true, push = V3(0, -2, 0) })
			K.say("You passed out from blood loss. Press H to heal", "warn", 4)
		end
	end
end

function Gore.beat()
	local b = Gore.blood
	if b > 70 then
		return rr(0.75, 0.9)
	elseif b > 40 then
		return rr(0.5, 0.62)
	end
	return rr(0.36, 0.46)
end

local vision = nil
local function visionStep()
	local cam = workspace.CurrentCamera
	local lost = S.BloodLoss and math.clamp((100 - Gore.blood) / 80, 0, 1) or 0
	if lost < 0.02 then
		if vision then
			for _, v in pairs(vision) do
				pcall(function()
					v:Destroy()
				end)
			end
			vision = nil
		end
		return
	end
	if not cam then
		return
	end
	if not vision or not vision.cc.Parent then
		vision = {}
		vision.cc = Instance.new("ColorCorrectionEffect")
		vision.cc.Name = "AtsukoGoreVision"
		vision.cc.Parent = cam
		if not touchOnly then
			vision.blur = Instance.new("BlurEffect")
			vision.blur.Name = "AtsukoGoreBlur"
			vision.blur.Size = 0
			vision.blur.Parent = cam
		end
	end
	local period = Gore.blood > 70 and 0.85 or Gore.blood > 40 and 0.56 or 0.41
	local pulse = 0.5 + 0.5 * math.sin(now() * PI * 2 / period)
	pcall(function()
		vision.cc.Saturation = -0.85 * lost
		vision.cc.Brightness = -0.28 * lost - (Gore.out and 0.25 or 0)
		vision.cc.Contrast = 0.12 * lost
		vision.cc.TintColor = Color3.new(1, 1 - 0.18 * lost * (0.6 + 0.4 * pulse), 1 - 0.22 * lost * (0.6 + 0.4 * pulse))
		if vision.blur then
			vision.blur.Size = math.max(0, lost - 0.35) * 14 + (Gore.out and 6 or 0)
		end
	end)
end

local twitchAt = 0
local function twitchStep(t)
	if t < twitchAt then
		return
	end
	twitchAt = t + rr(0.3, 0.6)
	local function kick(p, age, strength, life)
		if not p or not p.Parent or age > life then
			return
		end
		local fade = 1 - age / life
		if math.random() < 0.5 * fade then
			pcall(function()
				local w = p.AssemblyAngularVelocity * 0.4 + V3(rr(-1, 1), rr(-1, 1), rr(-1, 1)) * strength * fade
				if w.Magnitude > 8 then
					w = w.Unit * 8
				end
				p.AssemblyAngularVelocity = w
			end)
		end
	end
	for _, c in pairs(Gore.cut) do
		kick(c.proxy, t - c.at, 4, 5)
	end
	local rag = Gore.ragdoll
	if rag and not rag.untilT and (Gore.out or Gore.cut.Head or Gore.half or Gore.blown) then
		for name, p in pairs(rag.parts) do
			if name ~= "Torso" then
				kick(p, t - rag.t0, 1.6, 3.5)
			end
		end
	end
end

local function poolStep(t, dt)
	for i = #Gore.pools, 1, -1 do
		local p = Gore.pools[i]
		if not p.part.Parent then
			table.remove(Gore.pools, i)
		elseif p.fade then
			local a = (t - p.fade) / 1.2
			if a >= 1 then
				for _, b in ipairs(p.blobs) do
					pcall(function()
						b.part:Destroy()
					end)
				end
				table.remove(Gore.pools, i)
			else
				for _, b in ipairs(p.blobs) do
					if b.decal then
						b.decal.Transparency = b.tr + (1 - b.tr) * a
					else
						b.part.Transparency = b.tr + (1 - b.tr) * a
					end
				end
			end
		else
			if p.size < p.target then
				p.size = math.min(p.target, p.size + dt * 0.9 * math.max(0.25, 1 - p.size / (p.max + 1)))
				poolLayout(p)
			end
			if t - p.born > 120 then
				p.fade = t
			end
		end
	end
	for i = #Gore.streaks, 1, -1 do
		local st = Gore.streaks[i]
		if not st.a.Parent then
			table.remove(Gore.streaks, i)
		elseif st.len < st.max then
			st.len = math.min(st.max, st.len + dt * st.speed)
			local wide = st.w * (1 - 0.35 * st.len / st.max)
			local size = math.abs(st.n.X) > 0.5 and V3(0.035, st.len, wide) or V3(wide, st.len, 0.035)
			pcall(function()
				st.a.Size = size
				st.weld.C0 = CF(st.pos + V3(0, -st.len * 0.5, 0) + st.n * 0.012)
			end)
			if st.len >= st.max and #st.drops == 0 and not st.art then
				local d = gorePart(st.weld.Part0, "GoreStreakDrop", V3(wide * 1.3, wide * 1.3, wide * 1.3), BLOOD_WET, "Glass", CF(st.pos + V3(0, -st.len, 0) + st.n * 0.02), "Ball", "streak", { transparency = 0.12, reflect = 0.1 })
				st.drops[1] = d
			end
		end
	end
end

local function lingerStep(t)
	local k = Gore.knife
	if k.linger and t < k.linger and k.parts and k.parts.Blade and S.Blood then
		if not k.lingerAt then
			k.lingerAt = Instance.new("Attachment")
			k.lingerAt.Name = "KnifeDrip"
			k.lingerAt.CFrame = CF(0, 0, -0.5)
			k.lingerAt.Parent = k.parts.Blade
			k.lingerEms = {}
			for _, def in ipairs(FX.linger) do
				k.lingerEms[#k.lingerEms + 1] = emitter(def, k.lingerAt, 0.5)
			end
		end
		if not k.lingerNext or t >= k.lingerNext then
			k.lingerNext = t + 0.35
			for _, e in ipairs(k.lingerEms) do
				emit(e, 0.25)
			end
		end
	elseif k.lingerAt then
		pcall(function()
			k.lingerAt:Destroy()
		end)
		k.lingerAt, k.lingerEms, k.lingerNext = nil, nil, nil
	end
end

function Gore.knifeStep(W, t)
	local k = Gore.knife
	local act = Gore.act
	if act then
		local at = t - act.t0
		if (act.kind == "stab" and at < STAB_HIT) or (act.kind == "pull" and at >= 0.25 and at < 0.42) then
			return
		end
	end
	if k.state == "stuck" and k.limb and W[k.limb] then
		placeKnife(W[k.limb] * k.local_cf, k.limb, W)
	elseif (k.state == "hand" or k.state == "pulling") and k.hand and W[k.hand] and attached(k.hand) then
		if not Gore.act and k.heldUntil and t > k.heldUntil then
			k.state = "away"
			placeKnife(nil)
		else
			placeKnife(W[k.hand] * HOLD, k.hand, W)
		end
	elseif k.state ~= "away" or k.cf then
		if k.state ~= "stuck" then
			k.state = "away"
		end
		placeKnife(nil)
	end
end

local function fallStep()
	local st = U.state
	local base = U.parts.HumanoidRootPart.CFrame
	local y = base.Position.Y
	if Gore.ragdoll then
		Gore.air = nil
		return
	end
	local flying = false
	pcall(function()
		flying = type(K.fd.isFlying) == "function" and K.fd.isFlying() == true
	end)
	if flying then
		Gore.air = nil
		return
	end
	if st and st.ground == false then
		local vy = 0
		pcall(function()
			vy = K.vel().Y
		end)
		local a = Gore.air
		if not a then
			Gore.air = { peak = y, vy = vy }
		else
			a.peak = math.max(a.peak, y)
			a.vy = math.min(a.vy, vy)
		end
	elseif Gore.air then
		local a = Gore.air
		Gore.air = nil
		local h = a.peak - y
		if h > 0 and a.vy < -45 then
			Gore.fall(h, -a.vy)
		end
	end
end

local function followStep(t, dt, base)
	local rag = Gore.ragdoll
	if not rag then
		return
	end
	if rag.untilT and t >= rag.untilT then
		if not Gore.ragdollOff(false) then
			rag.untilT = nil
		end
		return
	end
	local torso = rag.parts.Torso
	if not (torso and torso.Parent) then
		return
	end
	local tp = torso.CFrame.Position
	local flat = V3(tp.X - base.X, 0, tp.Z - base.Z)
	local d = flat.Magnitude
	if d > 0.4 then
		moveBase(base + (d > 14 and flat or flat * math.min(1, dt * 4)))
	end
end

local groundIgnored = false
local groundCheckAt = 0
local function ignoreForGround(force)
	local t = now()
	if not force and t < groundCheckAt then
		return
	end
	groundCheckAt = t + 2
	local fd = K.fd
	if type(fd) ~= "table" or type(fd.characters) ~= "table" or not K.fxFolder.Parent then
		return
	end
	groundIgnored = true
	if fd.characters[K.fxFolder] ~= K.fxFolder or force then
		fd.characters[K.fxFolder] = K.fxFolder
		if type(fd.refreshrayfilter) == "function" then
			pcall(fd.refreshrayfilter)
		end
	end
end

local lastT = nil
function Gore.update(dt)
	if not (U.parts and U.parts.HumanoidRootPart and U.parts.HumanoidRootPart.Parent) then
		return
	end
	local t = now()
	dt = dt or (lastT and t - lastT) or 1 / 60
	lastT = t
	if Gore.legsFallAt and t >= Gore.legsFallAt then
		Gore.legsFallAt = nil
		for _, n in ipairs({ "Right Leg", "Left Leg" }) do
			if not Gore.cut[n] then
				Gore.cutLimb(n, { power = 0.12, noBodyStump = true, quiet = true, chunks = false, splash = 0.3 })
			end
		end
	end
	if not Gore.mobAt or t >= Gore.mobAt then
		Gore.mobAt = t + 0.5
		Gore.mobility()
	end
	local base = U.parts.HumanoidRootPart.CFrame
	ignoreForGround(false)
	fallStep()
	followStep(t, dt, base)
	if Gore.collapseAt and t >= Gore.collapseAt then
		Gore.collapseAt = nil
		Gore.ragdollOn({ stay = true })
	end
	local bl = Gore.blowing
	if bl then
		local a = math.clamp((t - bl.t0) / BLOW_T, 0, 1)
		pcall(function()
			bl.light.Brightness = 0.4 + 3.2 * a * a
			bl.light.Range = 5 + 9 * a
		end)
		if a >= 1 then
			Gore.burst()
		end
	end
	local W = Gore.pose(base)
	if W then
		Gore.knifeStep(W, t)
	end
	bleedStep(t, dt)
	poolStep(t, dt)
	lingerStep(t)
	twitchStep(t)
	visionStep()
end

local BINDINGS = {
	{ "R6Gore_Cut", "Z", Enum.KeyCode.Z, function()
		Gore.cutChosen()
	end },
	{ "R6Gore_Stab", "X", Enum.KeyCode.X, function()
		Gore.stabPress()
	end },
	{ "R6Gore_Break", "B", Enum.KeyCode.B, function()
		Gore.breakChosen()
	end },
	{ "R6Gore_Ragdoll", "C", Enum.KeyCode.C, function()
		Gore.toggleRagdoll()
	end },
	{ "R6Gore_Blow", "G", Enum.KeyCode.G, function()
		Gore.blowApart()
	end },
	{ "R6Gore_Heal", "H", Enum.KeyCode.H, function()
		Gore.heal()
	end },
	{ "R6Gore_XRay", "V", Enum.KeyCode.V, function()
		Gore.setXRay(not Gore.xray)
		K.say("X-Ray " .. (Gore.xray and "on" or "off"), "info", 2)
	end },
}

function Gore.start()
	goreFolder()
	if S.Art then
		task.spawn(Art.load)
	end
	ignoreForGround(true)
	buildSkeleton()
	table.insert(HatReanimator.HatCFrameOverride, knifeHat)
	for i, b in ipairs(BINDINGS) do
		local fn = b[4]
		ContextActions:BindAction(b[1], function(_, state)
			if state == Enum.UserInputState.Begin then
				fn()
			end
		end, true, b[3])
		ContextActions:SetTitle(b[1], b[2])
		ContextActions:SetPosition(b[1], UDim2.new(1, -130 - ((i - 1) % 4) * 50, 1, -130 - math.floor((i - 1) / 4) * 50))
	end
	Gore.mobility()
end

function Gore.stop()
	for _, b in ipairs(BINDINGS) do
		pcall(function()
			ContextActions:UnbindAction(b[1])
		end)
	end
	local i = table.find(HatReanimator.HatCFrameOverride, knifeHat)
	if i then
		table.remove(HatReanimator.HatCFrameOverride, i)
	end
	for _, a in ipairs(skeleton) do
		pcall(function()
			a:Destroy()
		end)
	end
	table.clear(skeleton)
	for _, b in ipairs(Gore.bleeders) do
		pcall(function()
			b.att:Destroy()
		end)
	end
	table.clear(Gore.bleeders)
	for _, m in ipairs(Gore.marks) do
		pcall(function()
			m.a:Destroy()
		end)
	end
	table.clear(Gore.marks)
	if folder then
		pcall(function()
			folder:Destroy()
		end)
		folder = nil
	end
	Gore.ragdoll = nil
	table.clear(Gore.cut)
	table.clear(Gore.broken)
	table.clear(Gore.blends)
	table.clear(Gore.jolts)
	Gore.blowing, Gore.blown, Gore.collapseAt, Gore.post = nil, nil, nil, nil
	table.clear(Gore.pools)
	table.clear(Gore.streaks)
	Gore.blood = 100
	Gore.out = nil
	visionStep()
	Gore.act = nil
	local fd = K.fd
	if groundIgnored and type(fd) == "table" and type(fd.characters) == "table" then
		if fd.characters[K.fxFolder] == K.fxFolder then
			fd.characters[K.fxFolder] = nil
		end
		if type(fd.refreshrayfilter) == "function" then
			pcall(fd.refreshrayfilter)
		end
	end
	groundIgnored = false
end

function Gore.config(parent)
	Util_CreateSwitch(parent, "Gore sounds", S.Sounds).Changed:Connect(function(val)
		S.Sounds = val
	end)
	Util_CreateSwitch(parent, "Blood", S.Blood).Changed:Connect(function(val)
		S.Blood = val
	end)
	Util_CreateSwitch(parent, "Fall damage", S.FallDamage).Changed:Connect(function(val)
		S.FallDamage = val
	end)
	Util_CreateSwitch(parent, "Blood loss", S.BloodLoss).Changed:Connect(function(val)
		S.BloodLoss = val
		if not val then
			Gore.blood = 100
		end
	end)
	Util_CreateSwitch(parent, "Lighter gore", S.Lighter).Changed:Connect(function(val)
		S.Lighter = val
	end)
	Util_CreateSwitch(parent, "Realistic gore textures", S.Art).Changed:Connect(function(val)
		S.Art = val
		if val then
			task.spawn(Art.load)
		end
	end)
	Util_CreateDropdown(parent, "Body part", PART_OPTIONS, S.Part).Changed:Connect(function(val)
		if table.find(PART_OPTIONS, val) then
			S.Part = val
		end
	end)
	for _, item in ipairs({ { "Cut Head", "Head" }, { "Cut Right Arm", "Right Arm" }, { "Cut Left Arm", "Left Arm" }, { "Cut Right Leg", "Right Leg" }, { "Cut Left Leg", "Left Leg" } }) do
		Util_CreateButton(parent, item[1]).Activated:Connect(function()
			if attached(item[2]) then
				Gore.cutLimb(item[2])
			else
				K.say("Your " .. string.lower(item[2]) .. " is already gone", "info", 3)
			end
		end)
	end
	Util_CreateButton(parent, "Cut in Half").Activated:Connect(function()
		Gore.cutHalf()
	end)
end

function Gore.load(save)
	S.Sounds = save.GoreMuted ~= true
	S.Blood = save.NoBlood ~= true
	S.FallDamage = save.NoFallDamage ~= true
	S.BloodLoss = save.NoBloodLoss ~= true
	S.Art = save.PlainGore ~= true
	if type(save.Part) == "string" and table.find(PART_OPTIONS, save.Part) then
		S.Part = save.Part
	end
	local key = touchOnly and "LighterPhone" or "Lighter"
	if save[key] ~= nil then
		S.Lighter = save[key] == true
	end
end

function Gore.save(out)
	out.GoreMuted = not S.Sounds
	out.NoBlood = not S.Blood
	out.NoFallDamage = not S.FallDamage
	out.NoBloodLoss = not S.BloodLoss
	out.PlainGore = not S.Art
	out.Part = S.Part
	out[touchOnly and "LighterPhone" or "Lighter"] = S.Lighter
	return out
end

local function AddModule(m)
	U.add(m)
end
local hclim, toolAnim, toolAnimTime

AddModule(function()
	local m = {}
	m.ModuleType = "MOVESET"
	m.Name = "2015 Roblox"
	m.Description = "workspace." .. Player.Name .. ".Animate\n\"Ahh, the time when Roblox started using Motor6Ds for their animations.\"\n        - Li'l Programmer Timmy born in 2022\nZ - Cut\nX - Stab\nB - Break Bone\nC - Ragdoll\nG - Blow Apart\nH - Heal\nV - X-Ray\nPick the body part in the settings. Falling from high up breaks your bones."
	m.InternalName = "RETROSLOP2"
	m.Assets = {}

	m.Config = function(parent)
		Gore.config(parent)
	end
	m.LoadConfig = function(save)
		Gore.load(save)
	end
	m.SaveConfig = function()
		return Gore.save({})
	end

	local hstatechange, hrun = nil
	local hum = nil
	local justdanced = false

	local lastpose = ""
	local pose = "Standing"
	local currentAnim = ""
	local currentAnimInstance = nil
	local currentAnimTrack = nil
	local currentAnimKeyframeHandler = nil
	local currentAnimSpeed = 1.0
	local toolAnimName = ""
	local toolAnimTrack = nil
	local toolAnimInstance = nil
	local currentToolAnimKeyframeHandler = nil
	local function resetAnimate()
		if currentAnimTrack then
			currentAnimTrack:Destroy()
		end
		if currentAnimKeyframeHandler then
			currentAnimKeyframeHandler:Disconnect()
		end
		if toolAnimTrack then
			toolAnimTrack:Destroy()
		end
		if currentToolAnimKeyframeHandler then
			currentToolAnimKeyframeHandler:Disconnect()
		end
		currentAnim = ""
		currentAnimInstance = nil
		currentAnimTrack = nil
		currentAnimKeyframeHandler = nil
		currentAnimSpeed = 1.0
		toolAnimName = ""
		toolAnimTrack = nil
		toolAnimInstance = nil
		currentToolAnimKeyframeHandler = nil
	end
	local animTable = {}
	local animNames = {
		idle = {
			{ id = "http://www.roblox.com/asset/?id=180435571", weight = 9 },
			{ id = "http://www.roblox.com/asset/?id=180435792", weight = 1 }
		},
		walk = {
			{ id = "http://www.roblox.com/asset/?id=180426354", weight = 10 }
		},
		run = {
			{ id = "http://www.roblox.com/asset/?id=180426354", weight = 10 }
		},
		jump = 	{
			{ id = "http://www.roblox.com/asset/?id=125750702", weight = 10 }
		},
		fall = 	{
			{ id = "http://www.roblox.com/asset/?id=180436148", weight = 10 }
		},
		climb = {
			{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 }
		},
		sit = 	{
			{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 }
		},
		toolnone = {
			{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 }
		},
		toolslash = {
			{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 }
		},
		toollunge = {
			{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 }
		},
		wave = {
			{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 }
		},
		point = {
			{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 }
		},
		dance1 = {
			{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 },
			{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 },
			{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 }
		},
		dance2 = {
			{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 },
			{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 },
			{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 }
		},
		dance3 = {
			{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 },
			{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 },
			{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 }
		},
		laugh = {
			{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 }
		},
		cheer = {
			{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 }
		},
	}
	local dances = {"dance1", "dance2", "dance3"}
	local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

	local function configureAnimationSet(name)
		local fileList = animNames[name]
		if animTable[name] ~= nil then
			for _, connection in animTable[name].connections do
				connection:Disconnect()
			end
		end
		animTable[name] = {}
		animTable[name].count = 0
		animTable[name].totalWeight = 0
		animTable[name].connections = {}
		for idx, anim in fileList do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
		end
	end
	for name,_ in animNames do
		configureAnimationSet(name)
	end
	local function stopAllAnimations()
		local oldAnim = currentAnim
		if emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false then
			oldAnim = "idle"
		end
		currentAnim = ""
		currentAnimInstance = nil
		if currentAnimKeyframeHandler ~= nil then
			currentAnimKeyframeHandler:Disconnect()
		end
		if currentAnimTrack ~= nil then
			currentAnimTrack:Stop()
			currentAnimTrack:Destroy()
			currentAnimTrack = nil
		end
		return oldAnim
	end
	local function setAnimationSpeed(speed)
		if speed ~= currentAnimSpeed then
			currentAnimSpeed = speed
			currentAnimTrack:AdjustSpeed(currentAnimSpeed)
		end
	end
	local playAnimation
	local function keyFrameReachedFunc(frameName)
		if frameName == "End" then
			local repeatAnim = currentAnim
			if emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false then
				repeatAnim = "idle"
			end
			local animSpeed = currentAnimSpeed
			playAnimation(repeatAnim, 0.0, hum)
			setAnimationSpeed(animSpeed)
		end
	end
	playAnimation = function(animName, transitionTime, humanoid)
		if justdanced then return end
		if not animTable[animName] then return end
		local roll = math.random(1, animTable[animName].totalWeight)
		local origRoll = roll
		local idx = 1
		while roll > animTable[animName][idx].weight do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
		local anim = animTable[animName][idx].anim
		if anim ~= currentAnimInstance then
			if currentAnimTrack ~= nil then
				currentAnimTrack:Stop(transitionTime)
				currentAnimTrack:Destroy()
			end
			currentAnimSpeed = 1.0
			currentAnimTrack = humanoid:LoadAnimation(anim)
			currentAnimTrack.Priority = Enum.AnimationPriority.Core
			currentAnimTrack:Play(transitionTime)
			currentAnim = animName
			currentAnimInstance = anim
			if currentAnimKeyframeHandler ~= nil then
				currentAnimKeyframeHandler:Disconnect()
			end
			currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:connect(keyFrameReachedFunc)
		end
	end
	local playToolAnimation
	local function toolKeyFrameReachedFunc(frameName)
		if frameName == "End" then
			playToolAnimation(toolAnimName, 0.0, hum)
		end
	end
	playToolAnimation = function(animName, transitionTime, humanoid, priority)
		if justdanced then return end
		if not animTable[animName] then return end
		local roll = math.random(1, animTable[animName].totalWeight)
		local origRoll = roll
		local idx = 1
		while roll > animTable[animName][idx].weight do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
		local anim = animTable[animName][idx].anim
		if toolAnimInstance ~= anim then
			if toolAnimTrack ~= nil then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim
			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:connect(toolKeyFrameReachedFunc)
		end
	end
	local function stopToolAnimations()
		local oldAnim = toolAnimName
		if currentToolAnimKeyframeHandler ~= nil then
			currentToolAnimKeyframeHandler:Disconnect()
		end
		toolAnimName = ""
		toolAnimInstance = nil
		if toolAnimTrack ~= nil then
			toolAnimTrack:Stop()
			toolAnimTrack:Destroy()
			toolAnimTrack = nil
		end
		return oldAnim
	end
	local function map(x, inMin, inMax, outMin, outMax)
		return (x - inMin)*(outMax - outMin)/(inMax - inMin) + outMin
	end
	local sndpoint = nil

	m.Init = function(figure)
		hum = figure:FindFirstChild("Humanoid")
		hum.AutoRotate = true
		hum:ChangeState(Enum.HumanoidStateType.Freefall)
		resetAnimate()
		playAnimation("fall", 0.3, hum)
		sndpoint = Instance.new("Attachment")
		sndpoint.Name = "rbxcharactersounds"
		sndpoint.Parent = hum.Torso
		local function makesound(name, id)
			local sound = Instance.new("Sound")
			sound.SoundId = id
			sound.Parent = sndpoint
			sound.RollOffMinDistance = 5
			sound.RollOffMaxDistance = 150
			sound.Volume = 0.85
			sound.Name = name
			return sound
		end
		local run = makesound("Running", "rbxasset://sounds/action_footsteps_plastic.mp3")
		run.Looped = true
		run.PlaybackSpeed = 2
		run.Volume = 1
		local swim = makesound("Swimming", "rbxasset://sounds/action_swim.mp3")
		swim.Looped = true
		swim.PlaybackSpeed = 1.6
		local clim = makesound("Climbing", "rbxasset://sounds/action_footsteps_plastic.mp3")
		clim.Looped = true
		makesound("GettingUp", "rbxasset://sounds/action_get_up.mp3")
		makesound("FallingDown", "rbxasset://sounds/splat.wav")
		makesound("Jumping", "rbxasset://sounds/action_jump.mp3")
		makesound("Landing", "rbxasset://sounds/action_jump_land.mp3")
		makesound("Splash", "rbxasset://sounds/impact_water.mp3")
		Gore.start()
		hrun = hum.Running:Connect(function(speed)
			speed /= figure:GetScale()
			if speed > 0.01 then
				playAnimation("walk", 0.1, hum)
				setAnimationSpeed(speed / 14.5)
				pose = "Running"
			else
				if emoteNames[currentAnim] == nil then
					playAnimation("idle", 0.1, hum)
					pose = "Standing"
				end
			end
		end)
		hclim = hum.Climbing:Connect(function(speed)
			speed /= figure:GetScale()
			playAnimation("climb", 0.1, hum)
			setAnimationSpeed(speed / 12.0)
			pose = "Climbing"
		end)
		local stateid = 0
		hstatechange = hum.StateChanged:Connect(function(old, new)
			local verticalSpeed = math.abs(hum.RootPart.AssemblyLinearVelocity.Y)
			local state = new.Name
			local id = stateid
			if state ~= "Freefall" then
				id = math.random(-65536, 65536)
				stateid = id
			end
			run.Playing = false
			swim.Playing = false
			clim.Playing = false
			if state == "Jumping" then
				pose = "Jumping"
				playAnimation("jump", 0.1, hum)
				task.delay(0.3, function()
					if stateid == id then
						playAnimation("fall", 0.3, hum)
					end
				end)
				sndpoint.Jumping:Play()
			elseif state == "Seated" then
				pose = "Seated"
			elseif state == "Swimming" then
				if verticalSpeed > 0.1 then
					sndpoint.Splash.Volume = math.clamp(map(verticalSpeed, 100, 350, 0.28, 1), 0, 1)
					sndpoint.Splash:Play()
				end
				swim.Playing = true
				playAnimation("walk", 0.1, hum)
				pose = "Swimming"
			elseif state == "PlatformStand" then
				pose = "Standing"
			elseif state == "GettingUp" then
				pose = "GettingUp"
				sndpoint.GettingUp:Play()
			elseif state == "Ragdoll" then
				pose = "Running"
			elseif state == "FallingDown" then
				pose = "FallingDown"
			elseif state == "Freefall" then
				pose = "Freefall"
				if old.Name ~= "Jumping" then
					playAnimation("fall", 0.3, hum)
				end
			elseif state == "Landed" then
				if verticalSpeed > 75 then
					sndpoint.Landing.Volume = math.clamp(map(verticalSpeed, 50, 100, 0, 1), 0, 1)
					sndpoint.Landing:Play()
				end
				pose = "Landed"
			elseif state == "Running" then
				run.Playing = true
				pose = "Running"
			elseif state == "Climbing" then
				clim.Playing = verticalSpeed > 0.1
				pose = "Climbing"
			else
				pose = "Standing"
			end
		end)
	end
	local animUpdate = function(dt, figure)
		local t = os.clock()

		local scale = figure:GetScale()

		hum = figure:FindFirstChild("Humanoid")
		if not hum then return end
		local root = figure:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local torso = figure:FindFirstChild("Torso")
		if not torso then return end

		if figure:GetAttribute("IsDancing") then
			for _,v in hum:GetPlayingAnimationTracks() do
				v:Stop(0)
				v:Destroy()
			end
			justdanced = true
			return
		end
		if justdanced then
			task.delay(0.1, function()
				playAnimation("idle", 0, hum)
			end)
			justdanced = false
		end

		local function getTool()
			for _, kid in figure:GetChildren() do
				if kid.className == "Tool" then
					return kid
				end
			end
			return nil
		end
		local function getToolAnim(tool)
			for _, c in tool:GetChildren() do
				if c.Name == "toolanim" and c.ClassName == "StringValue" then
					return c
				end
			end
			return nil
		end

		if pose == "Seated" then
			playAnimation("sit", 0.5, hum)
		else
			if pose == "Running" then
				sndpoint.Running.Playing = hum.MoveDirection.Magnitude > 0.5
			elseif pose == "Standing" then
				sndpoint.Running.Playing = false
			elseif pose == "Climbing" then
				sndpoint.Climbing.Playing = math.abs(hum.RootPart.AssemblyLinearVelocity.Y) > 0.1
			end
			local tool = getTool()
			if tool and tool.RequiresHandle then
				local msg = getToolAnim(tool)
				if msg then
					toolAnim = msg.Value
					msg:Destroy()
					toolAnimTime = t + 0.3
				end
				if t > toolAnimTime then
					toolAnimTime = 0
					toolAnim = "None"
				end
				if toolAnim == "None" then
					playToolAnimation("toolnone", 0.1, hum, Enum.AnimationPriority.Idle)
				end
				if toolAnim == "Slash" then
					playToolAnimation("toolslash", 0, hum, Enum.AnimationPriority.Action)
				end
				if toolAnim == "Lunge" then
					playToolAnimation("toollunge", 0, hum, Enum.AnimationPriority.Action)
				end
			else
				toolAnim = "None"
				toolAnimTime = 0
				stopToolAnimations()
			end
		end
	end
	m.Update = function(dt, figure)
		animUpdate(dt, figure)
		Gore.update(dt)
	end
	m.Destroy = function(figure)
		Gore.stop()
		hstatechange:Disconnect()
		hrun:Disconnect()
		hclim:Disconnect()
		sndpoint:Destroy()
	end
	return m
end)

U.run()
