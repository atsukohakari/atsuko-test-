local TITLE = "Dummy"
local LOOK_EVERY = 6

local genv = (typeof(getgenv) == "function" and getgenv()) or _G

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
	if ok and type(src) == "string" then
		return src
	end
	return nil
end

local hub = genv.AtsukoHub
local api = type(hub) == "table" and type(hub.Dummy) == "function" and hub.Dummy() or nil
if type(api) ~= "table" then
	warn("[" .. TITLE .. "] open Atsuko Hub first, the dummy needs it")
	return
end

local Uhh = genv.AtsukoUhh
if type(Uhh) ~= "table" or (tonumber(Uhh.version) or 0) < 1 then
	local src = hubRead("Hub/UhhMoveset.lua")
	local fn = type(src) == "string" and loadstring(src, "=UhhMoveset")
	Uhh = fn and select(2, pcall(fn)) or nil
	if type(Uhh) ~= "table" then
		warn("[" .. TITLE .. "] couldn't load Hub/UhhMoveset.lua")
		return
	end
end

local U = Uhh.new({
	title = TITLE,
	short = "dummy",
	hint = "Run this on your second account. It becomes a sparring dummy for your main account. Your main's Energy Blade can make it fight back.",
	global = "AtsukoDummy",
})
if not U then
	return
end

local Moves = api.moves()
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local link = { handle = nil, text = nil, at = 0 }

local function linkText()
	local st = type(api.status) == "function" and api.status() or {}
	if st.paired then
		local host = st.host and Players:GetPlayerByUserId(st.host) or nil
		return "Paired with " .. (host and host.DisplayName or "your main")
	end
	local state = st.link
	if state == "no websocket" then
		return "Your executor can't open the link (no WebSocket support). Turn on Practice dummy in Energy Blade's settings on your main instead."
	elseif state == "live" then
		return "Looking for your main. Open Atsuko Hub on your main with your owner or tester key, in this same server."
	elseif state == "offline" or state == "closed" or state == "no relay" then
		return "Can't reach the link right now, trying again by itself."
	end
	return "Connecting..."
end
local LIMBS = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }

local function motors()
	local p = U.parts
	local root, torso = p.HumanoidRootPart, p.Torso
	local function find(parent, name)
		return parent and parent:FindFirstChild(name)
	end
	return {
		root = find(root, "RootJoint"),
		neck = find(torso, "Neck"),
		rarm = find(torso, "Right Shoulder"),
		larm = find(torso, "Left Shoulder"),
		rleg = find(torso, "Right Hip"),
		lleg = find(torso, "Left Hip"),
	}
end

local function round(v)
	return math.floor(v * 1000 + 0.5) / 1000
end

local function lookOf()
	local char = LP.Character
	local hats = {}
	if not char then
		return { hats = hats }
	end
	for _, acc in ipairs(char:GetChildren()) do
		if acc:IsA("Accessory") and #hats < 16 then
			local handle = acc:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				local best, bestD = nil, math.huge
				for _, name in ipairs(LIMBS) do
					local limb = U.parts[name]
					if limb then
						local d = (limb.Position - handle.Position).Magnitude
						if d < bestD then
							best, bestD = name, d
						end
					end
				end
				if best and bestD < 3 then
					local off = U.parts[best].CFrame:Inverse() * handle.CFrame
					local c = { off:GetComponents() }
					for i = 1, #c do
						c[i] = round(c[i])
					end
					hats[#hats + 1] = { a = acc.Name, l = best, o = c }
				end
			end
		end
	end
	return { hats = hats }
end

U.add(function()
	local m = {}
	m.ModuleType = "MOVESET"
	m.Name = TITLE
	m.InternalName = "ATSUKODUMMY"
	m.Description = "You're a dummy now. Your main account can fight you."
	m.Assets = {}
	local mi = nil
	local mot = nil
	local lookAt = 0
	local controls = nil
	local function hands(off)
		local fd = U.K and U.K.fd
		if fd then
			pcall(fd.setWalkSpeed, off and 0 or 16)
			pcall(fd.setJumpPower, off and 0 or 50)
		end
		pcall(function()
			if not controls then
				local mod = LP:FindFirstChildOfClass("PlayerScripts") and LP.PlayerScripts:FindFirstChild("PlayerModule")
				controls = mod and require(mod):GetControls() or nil
			end
			if controls then
				if off then
					controls:Disable()
				else
					controls:Enable()
				end
			end
		end)
	end
	m.Init = function()
		mot = motors()
		hands(true)
		mi = api.dummyStart({ cf = U.parts.HumanoidRootPart.CFrame, look = lookOf() })
		lookAt = os.clock()
	end
	m.Update = function(dt)
		if not mi then
			return
		end
		local root = U.parts.HumanoidRootPart
		if link.handle and os.clock() - link.at > 1 then
			link.at = os.clock()
			local text = linkText()
			if text ~= link.text then
				link.text = text
				pcall(link.handle.changed)
			end
		end
		if os.clock() - lookAt > LOOK_EVERY and not mi.paired then
			lookAt = os.clock()
			mi.look = lookOf()
		end
		local pose, target = api.dummyFrame(dt, root.CFrame)
		if pose then
			if not (mot and mot.root and mot.root.Parent) then
				mot = motors()
			end
			Moves.apply(mot, pose)
		end
		if target then
			local here = root.CFrame
			if (here.Position - target.Position).Magnitude > 40 then
				root.CFrame = target
			else
				root.CFrame = here:Lerp(target, 1 - math.exp(-30 * dt))
			end
		end
	end
	m.Destroy = function()
		api.dummyStop()
		hands(false)
		mi = nil
	end
	return m
end)

U.run()

if type(hub.Settings) == "table" and type(hub.Settings.register) == "function" then
	local ok, handle = pcall(hub.Settings.register, {
		{ name = "Status", kind = "info", get = linkText },
		{ name = "Look for my main again", kind = "button", press = function()
			if type(api.reconnect) == "function" then
				api.reconnect()
			end
		end },
	})
	if ok and type(handle) == "table" then
		link.handle = handle
	end
end
