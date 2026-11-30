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
	Head = { body = { V3(0, 1, 0), V3(0, 1, 0), 0.42 }, limb = { V3(0, -0.5, 0), V3(0, -1, 0), 0.42 } },
	["Right Arm"] = { body = { V3(1, 0.5, 0), V3(1, 0, 0), 0.45 }, limb = { V3(0, 1, 0), V3(0, 1, 0), 0.45 } },
	["Left Arm"] = { body = { V3(-1, 0.5, 0), V3(-1, 0, 0), 0.45 }, limb = { V3(0, 1, 0), V3(0, 1, 0), 0.45 } },
	["Right Leg"] = { body = { V3(0.5, -1, 0), V3(0, -1, 0), 0.45 }, limb = { V3(0, 1, 0), V3(0, 1, 0), 0.45 } },
	["Left Leg"] = { body = { V3(-0.5, -1, 0), V3(0, -1, 0), 0.45 }, limb = { V3(0, 1, 0), V3(0, 1, 0), 0.45 } },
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
		{ "Sphere", CF(0, 0.08, 0.02), 0.4 },
		{ "Box", CF(0, -0.3, -0.12), V3(0.5, 0.14, 0.34) },
		{ "Sphere", CF(0.15, 0.1, -0.34), 0.085, true },
		{ "Sphere", CF(-0.15, 0.1, -0.34), 0.085, true },
		{ "Box", CF(0, -0.05, -0.38), V3(0.08, 0.12, 0.04), true },
	},
	Torso = {
		{ "Cyl", CF(0, 0, 0.3) * VERT, 0.085, 1.95 },
		{ "Ring", CF(0, 0.62, -0.02) * VERT, 0.6, 0.06 },
		{ "Ring", CF(0, 0.38, -0.02) * VERT, 0.62, 0.06 },
		{ "Ring", CF(0, 0.14, -0.02) * VERT, 0.6, 0.06 },
		{ "Ring", CF(0, -0.1, -0.02) * VERT, 0.56, 0.06 },
		{ "Ring", CF(0, -0.32, -0.02) * VERT, 0.5, 0.06 },
		{ "Box", CF(0, 0.3, -0.44), V3(0.12, 0.78, 0.05) },
		{ "Box", CF(0, 0.9, -0.12), V3(1.75, 0.07, 0.07) },
		{ "Box", CF(0, -0.78, 0.05), V3(1.45, 0.32, 0.55) },
	},
	Arm = {
		{ "Sphere", CF(0, 0.88, 0), 0.14 },
		{ "Cyl", CF(0, 0.44, 0) * VERT, 0.085, 0.9 },
		{ "Sphere", CF(0, -0.02, 0), 0.12 },
		{ "Cyl", CF(0.07, -0.45, 0) * VERT, 0.055, 0.85 },
		{ "Cyl", CF(-0.07, -0.45, 0) * VERT, 0.05, 0.85 },
		{ "Box", CF(0, -0.9, 0), V3(0.34, 0.2, 0.12) },
	},
	Leg = {
		{ "Sphere", CF(0, 0.9, 0), 0.15 },
		{ "Cyl", CF(0, 0.45, 0) * VERT, 0.11, 0.92 },
		{ "Sphere", CF(0, -0.02, -0.06), 0.14 },
		{ "Cyl", CF(0, -0.47, 0) * VERT, 0.085, 0.88 },
		{ "Box", CF(0, -0.93, -0.18), V3(0.32, 0.12, 0.62) },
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
	Settings = { Sounds = true, Blood = true, FallDamage = true, BloodLoss = true, Part = "Random", Lighter = touchOnly },
	cut = {},
	broken = {},
	blends = {},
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

local function woundGfx(part, pos, n, r, deep, tag)
	local rot = zTo(n)
	local list = {}
	mark(list, adorn("CylinderHandleAdornment", part, { Name = "GoreFlesh", Radius = r, Height = 0.08, CFrame = CF(pos + n * 0.035) * rot, Color3 = FLESH, Transparency = 0, ZIndex = 0 }))
	mark(list, adorn("CylinderHandleAdornment", part, { Name = "GoreFat", Radius = r * 1.02, InnerRadius = r * 0.88, Height = 0.085, CFrame = CF(pos + n * 0.036) * rot, Color3 = FAT, Transparency = 0.1, ZIndex = 0 }))
	mark(list, adorn("CylinderHandleAdornment", part, { Name = "GoreMeat", Radius = r * 0.62, Height = 0.1, CFrame = CF(pos + n * 0.045) * rot, Color3 = FLESH_DARK, Transparency = 0, ZIndex = 0 }))
	if deep ~= false then
		local tan1 = math.abs(n.Y) > 0.5 and V3(1, 0, 0) or V3(0, 1, 0)
		local tan2 = n:Cross(tan1)
		for i = 1, S.Lighter and 2 or 4 do
			local ang = (i / 4) * PI * 2 + rr(-0.4, 0.4)
			local spot = pos + (tan1 * math.cos(ang) + tan2 * math.sin(ang)) * r * rr(0.35, 0.75)
			local len = rr(0.18, 0.42)
			local dir = (n + tan1 * rr(-0.6, 0.6) + tan2 * rr(-0.6, 0.6)).Unit
			mark(list, adorn("CylinderHandleAdornment", part, { Name = "GoreSinew", Radius = rr(0.025, 0.045), Height = len, CFrame = CFrame.lookAt(spot + dir * (len * 0.5 + 0.03), spot + dir * 2), Color3 = i % 2 == 0 and FLESH or Color3.fromRGB(168, 44, 46), Transparency = 0, ZIndex = 0 }))
		end
		local br = math.max(r * 0.26, 0.1)
		mark(list, adorn("CylinderHandleAdornment", part, { Name = "GoreBone", Radius = br, Height = 0.42, CFrame = CF(pos + n * 0.2) * rot, Color3 = BONE, Transparency = 0, ZIndex = 0 }))
		mark(list, adorn("CylinderHandleAdornment", part, { Name = "GoreMarrow", Radius = br * 0.45, Height = 0.44, CFrame = CF(pos + n * 0.2) * rot, Color3 = MARROW, Transparency = 0, ZIndex = 0 }))
	end
	for _, a in ipairs(list) do
		Gore.marks[#Gore.marks + 1] = { a = a, tag = tag }
	end
	return list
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
	return p
end

local function baseVel()
	local v = ZERO
	pcall(function()
		v = K.vel() + (U.state.extra or ZERO)
	end)
	return v
end

local function chunk(kind, pos, out, power)
	local def = pick(CHUNKS[kind])
	local p = Instance.new("Part")
	p.Name = "GoreChunk"
	p.Size = def[3] * def[4]
	p.CanCollide = true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = kind == "bone" and BONE or FLESH
	p.CFrame = CF(pos) * ANG(rr(-3, 3), rr(-3, 3), rr(-3, 3))
	local mesh = Instance.new("SpecialMesh")
	pcall(function()
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = def[1]
		mesh.TextureId = def[2]
		mesh.Scale = V3(def[4], def[4], def[4])
	end)
	mesh.Parent = p
	p.Parent = goreFolder()
	local dir = (out + V3(rr(-0.6, 0.6), rr(0.2, 1), rr(-0.6, 0.6)))
	dir = dir.Magnitude > 1e-3 and dir.Unit or V3(0, 1, 0)
	setVel(p, dir * rr(12, 24) * (power or 1), V3(rr(-20, 20), rr(-20, 20), rr(-20, 20)))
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
		pcall(function()
			old.part:Destroy()
		end)
	end
	local part = Instance.new("Part")
	part.Name = "BloodPool"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	pcall(function()
		part.Shape = Enum.PartType.Cylinder
		part.Material = Enum.Material.Glass
	end)
	part.Color = POOL
	part.Transparency = 0.06
	part.Size = V3(0.04, 0.2, 0.2)
	part.CFrame = poolCF(pos, n)
	part.Parent = goreFolder()
	local p = { part = part, pos = pos, n = n, size = 0.2, target = math.max(amount, 0.5), max = rr(3.2, 5.2), born = now() }
	Gore.pools[#Gore.pools + 1] = p
	return p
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
			local props = { Name = "XRay", AlwaysOnTop = true, ZIndex = b[4] == true and 2 or 1, Color3 = b[4] == true and Color3.fromRGB(30, 22, 20) or BONE, Transparency = 0.02, Visible = Gore.xray, CFrame = b[2] }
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

local function noCollide(a, b)
	if not (a and b) then
		return
	end
	local c = Instance.new("NoCollisionConstraint")
	c.Part0, c.Part1 = a, b
	c.Parent = a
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
	local names = opts.only or PARTS
	for _, name in ipairs(names) do
		if U.parts[name] and not Gore.cut[name] and W[name] then
			local p = proxy(name, W[name])
			rag.parts[name] = p
			setVel(p, v, V3(rr(-3, 3), rr(-3, 3), rr(-3, 3)) * (opts.spin or 1))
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
	if torso and torso.Parent and type(K.fd.setCfr) == "function" then
		local base = U.parts.HumanoidRootPart.CFrame
		local tp = torso.Position
		pcall(K.fd.setCfr, base + V3(tp.X - base.X, 0, tp.Z - base.Z))
	end
	for name, p in pairs(rag.parts) do
		if p.Parent then
			Gore.blends[name] = { from = p.CFrame, t0 = now(), dur = 0.55 }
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
	local a = adorn("BoxHandleAdornment", part, { Name = "GoreStreak", Size = V3(0.02, 0.02, 0.02), CFrame = CF(pos), Color3 = Color3.fromRGB(104, 2, 8), Transparency = 0.05, ZIndex = 0 })
	if not a then
		return nil
	end
	Gore.marks[#Gore.marks + 1] = { a = a, tag = tag }
	local st = { a = a, pos = pos, n = n, len = 0, max = rr(0.9, 1.6), w = rr(0.09, 0.15), speed = rr(0.18, 0.32) }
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
		woundGfx(U.parts.Torso, st.body[1], st.body[2], st.body[3], true, "stump")
		partBleed("Torso", st.body[1], st.body[2], opts.life or 40, opts.bleed or 1, "stump")
		splash(U.parts.Torso, CF(st.body[1]) * upTo(st.body[2]), FX.burst, opts.splash or 1)
	end
	woundGfx(U.parts[limb], st.limb[1], st.limb[2], st.limb[3], true, "stump")
	partBleed(limb, st.limb[1], st.limb[2], 7, 0.55, "stump")
	splash(U.parts[limb], CF(st.limb[1]) * upTo(st.limb[2]), FX.mist, 1)
	if not opts.quiet then
		sound(SND.cut, W[limb].Position, 0.9, rr(0.92, 1.08))
		sound(SND.spray, W[limb].Position, 0.7, rr(0.95, 1.1))
	end
	if opts.chunks ~= false then
		chunks((torsoCF * CF(st.body[1])).Position, out, 0.6 * power, 2, 1)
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
	woundGfx(U.parts.Torso, V3(0, -1, 0), V3(0, -1, 0), 0.9, true, tag)
	partBleed("Torso", V3(0, -1, 0), V3(0, -1, 0), 45, 1.4, tag)
	splash(U.parts.Torso, CF(0, -1, 0) * upTo(V3(0, -1, 0)), FX.burst, 1.6, 1.2)
	splash(U.parts.Torso, CF(0, -1, 0) * upTo(V3(0, -1, 0)), FX.mist, 1.4, 1.2)
	chunks((W.Torso * CF(0, -1, 0)).Position, back, 0.8, 3, 3)
	sound(SND.rip, W.Torso.Position, 1, 0.9)
	sound(SND.spray, W.Torso.Position, 0.9, 0.9)
	Gore.legsFallAt = now() + 1.1
	Gore.mobility()
	return true
end

function Gore.blowApart()
	local W = Gore.W or Gore.anim
	if not W then
		return false
	end
	local center = W.Torso.Position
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
	sound(SND.rip, center, 1, 0.8)
	sound(SND.thud, center, 1, 0.7)
	sound(SND.spray, center, 1, 0.85)
	K.say("Boom", "info", 2)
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
	Gore.broken[name] = { bend = BEND[name] or CFI, at = now() }
	local tag = "break"
	if name ~= "Head" then
		local tilt = ANG(rr(0.35, 0.6), rr(-0.4, 0.4), 0)
		local shard = CF(pos + n * 0.05) * zTo(n) * tilt
		for _, a in ipairs({
			adorn("CylinderHandleAdornment", part, { Name = "GoreShard", Radius = 0.075, Height = 0.62, CFrame = shard, Color3 = BONE, Transparency = 0, ZIndex = 0 }),
			adorn("SphereHandleAdornment", part, { Name = "GoreShardTip", Radius = 0.08, CFrame = shard * CF(0, 0, 0.3), Color3 = BONE, Transparency = 0, ZIndex = 0 }),
			adorn("CylinderHandleAdornment", part, { Name = "GoreTear", Radius = 0.2, Height = 0.05, CFrame = CF(pos + n * 0.02) * zTo(n), Color3 = FLESH, Transparency = 0, ZIndex = 0 }),
			adorn("CylinderHandleAdornment", part, { Name = "GoreTearIn", Radius = 0.12, Height = 0.06, CFrame = CF(pos + n * 0.025) * zTo(n), Color3 = FLESH_DARK, Transparency = 0, ZIndex = 0 }),
		}) do
			Gore.marks[#Gore.marks + 1] = { a = a, tag = tag }
		end
		partBleed(name, pos, n, 9, 0.45, tag)
		splash(part, CF(pos) * upTo(n), FX.burst, 0.45, 0.7)
	end
	local bruise = adorn("CylinderHandleAdornment", part, { Name = "GoreBruise", Radius = rr(0.3, 0.42), Height = 0.03, CFrame = CF(pos + n * 0.012) * zTo(n), Color3 = Color3.fromRGB(64, 30, 70), Transparency = 0.35, ZIndex = 0 })
	Gore.marks[#Gore.marks + 1] = { a = bruise, tag = tag }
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
		Gore.ragdollOn({ stay = true })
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

local function handFor(target)
	for _, h in ipairs({ "Right Arm", "Left Arm" }) do
		if h ~= target and attached(h) and not Gore.broken[h] then
			return h
		end
	end
	return nil
end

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
	for _, a in ipairs({
		adorn("CylinderHandleAdornment", part, { Name = "GoreStab", Radius = 0.16, Height = 0.05, CFrame = CF(act.p + act.n * 0.02) * zTo(act.n), Color3 = FLESH, Transparency = 0, ZIndex = 0 }),
		adorn("CylinderHandleAdornment", part, { Name = "GoreStabIn", Radius = 0.09, Height = 0.06, CFrame = CF(act.p + act.n * 0.025) * zTo(act.n), Color3 = FLESH_DARK, Transparency = 0, ZIndex = 0 }),
	}) do
		Gore.marks[#Gore.marks + 1] = { a = a, tag = tag }
	end
	act.bleed = partBleed(act.target, act.p, act.n, 30, 0.3, tag)
	splash(part, CF(act.p) * upTo(act.n), FX.burst, 0.7, 0.8)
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
		local arm, knife
		if t < 0.3 then
			arm = animArm:Lerp(armFrom(S0, aUp, torso), smooth(t / 0.3))
			knife = arm * HOLD
		elseif t < 0.4 then
			local dir = aUp:Lerp(aHit, smooth((t - 0.3) / 0.1)).Unit
			arm = armFrom(S0, dir, torso)
			local handPos = S0 + dir * REACH
			knife = CFrame.lookAt(handPos, P)
		else
			if not act.hit then
				act.hit = true
				stabHit(act, W, CFrame.lookAt(G, P))
			end
			if t < 0.8 then
				arm = armFrom(S0, aHit, torso)
			elseif t < 1.1 then
				arm = armFrom(S0, aHit, torso):Lerp(animArm, smooth((t - 0.8) / 0.3))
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

function Gore.shape(A, base, list)
	local W = { HumanoidRootPart = base }
	local crawl = Gore.cut["Right Leg"] and Gore.cut["Left Leg"]
	local oneLeg = (Gore.cut["Right Leg"] and 1 or 0) + (Gore.cut["Left Leg"] and 1 or 0) == 1
	for _, d in ipairs(list) do
		local m = d.m
		local t = d.t
		local br = Gore.broken[d.p1]
		if br and d.p1 ~= "Torso" then
			t = t * br.bend
		end
		local w = W[d.p0] * m.C0 * t * m.C1:Inverse()
		if d.p1 == "Torso" then
			local rel = base:Inverse() * w
			if crawl then
				w = base * CF(0, -2.45, 0) * ANG(-1.35, 0, 0) * rel
			elseif oneLeg then
				local s = Gore.cut["Right Leg"] and 1 or -1
				w = base * CF(0, -0.15, 0) * ANG(0, 0, 0.1 * s) * rel
			elseif Gore.broken.Torso then
				w = base * CF(0, -0.2, 0) * ANG(-0.28, 0, 0) * rel
			end
		end
		W[d.p1] = w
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
	local t = now()
	for name, b in pairs(Gore.blends) do
		local a = smooth((t - b.t0) / b.dur)
		W[name] = b.from:Lerp(W[name], a)
		if a >= 1 then
			Gore.blends[name] = nil
		end
	end
	if Gore.act then
		local arm = runAct(W, A)
		if arm and Gore.act then
			W[Gore.act.hand] = arm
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
	return next(Gore.cut) ~= nil or next(Gore.broken) ~= nil or Gore.ragdoll ~= nil or next(Gore.blends) ~= nil or Gore.act ~= nil
end

function Gore.pose()
	local list = motors()
	if not list then
		return nil
	end
	local base = U.parts.HumanoidRootPart.CFrame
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
		Gore.pool(hit.Position, hit.Normal, rr(0.18, 0.4) * power)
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
	twitchAt = t + rr(0.25, 0.5)
	local function kick(p, age, strength)
		if not p or not p.Parent or age > 6 then
			return
		end
		local fade = 1 - age / 6
		if math.random() < 0.55 * fade then
			pcall(function()
				p.AssemblyAngularVelocity = p.AssemblyAngularVelocity + V3(rr(-1, 1), rr(-1, 1), rr(-1, 1)) * strength * fade
			end)
		end
	end
	for _, c in pairs(Gore.cut) do
		kick(c.proxy, t - c.at, 7)
	end
	local rag = Gore.ragdoll
	if rag and not rag.untilT then
		for name, p in pairs(rag.parts) do
			if name ~= "Torso" then
				kick(p, t - rag.t0, 4)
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
				pcall(function()
					p.part:Destroy()
				end)
				table.remove(Gore.pools, i)
			else
				p.part.Transparency = 0.06 + 0.94 * a
			end
		else
			if p.size < p.target then
				p.size = math.min(p.target, p.size + dt * 0.9)
				p.part.Size = V3(0.04, p.size, p.size)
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
			local size = math.abs(st.n.X) > 0.5 and V3(0.02, st.len, st.w) or V3(st.w, st.len, 0.02)
			pcall(function()
				st.a.Size = size
				st.a.CFrame = CF(st.pos + V3(0, -st.len * 0.5, 0) + st.n * 0.015)
			end)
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
		if (act.kind == "stab" and at < 0.4) or (act.kind == "pull" and at >= 0.25 and at < 0.42) then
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

local function followStep(t)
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
	if torso and torso.Parent and t >= rag.followAt and type(K.fd.setCfr) == "function" then
		rag.followAt = t + 0.25
		local base = U.parts.HumanoidRootPart.CFrame
		local tp = torso.Position
		local flat = V3(tp.X - base.X, 0, tp.Z - base.Z)
		if flat.Magnitude > 2.5 then
			pcall(K.fd.setCfr, base + flat)
		end
	end
end

local groundIgnored = false
local function ignoreForGround()
	local fd = K.fd
	if groundIgnored or type(fd) ~= "table" or type(fd.characters) ~= "table" then
		return
	end
	groundIgnored = true
	fd.characters[K.fxFolder] = K.fxFolder
	if type(fd.refreshrayfilter) == "function" then
		pcall(fd.refreshrayfilter)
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
	fallStep()
	followStep(t)
	local W = Gore.pose()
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
	ignoreForGround()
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
