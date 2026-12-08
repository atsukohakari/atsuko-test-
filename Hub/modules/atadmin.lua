local Admin = {}

Admin.KIND = "cmd"
Admin.SEP = "\31"
Admin.ALL = { all = true, everyone = true, others = true }
Admin.JAIL_W = 8
Admin.JAIL_H = 12
Admin.JAIL_BARS = 6
Admin.FLING_UP = 35
Admin.FLING_SIDE = 15
Admin.FLING_SPIN = 60

local ctx
local jail = { on = false, cf = nil, parts = nil, origin = nil }
local loopkill = false

local function lower(s)
	return string.lower(tostring(s or ""))
end

local function ws()
	local ok, w = pcall(function()
		return workspace
	end)
	if ok and w then
		return w
	end
	return game:GetService("Workspace")
end

function Admin.pack(action, target, arg)
	return action .. Admin.SEP .. target .. Admin.SEP .. tostring(arg or "")
end

function Admin.unpack(text)
	text = tostring(text or "")
	local action, target, arg = string.match(text, "^(.-)" .. Admin.SEP .. "(.-)" .. Admin.SEP .. "(.*)$")
	if not action or action == "" or target == "" then
		return nil
	end
	return action, target, arg
end

local function named(p, who)
	local n, d = lower(p.Name), lower(p.DisplayName)
	return n == who or d == who or string.sub(n, 1, #who) == who or string.sub(d, 1, #who) == who
end

function Admin.find(who)
	who = lower(who)
	if Admin.ALL[who] then
		return "all"
	end
	local best
	for _, p in ipairs(ctx.Players:GetPlayers()) do
		if p ~= ctx.LP then
			if lower(p.Name) == who or lower(p.DisplayName) == who then
				return p
			end
			if not best and named(p, who) then
				best = p
			end
		end
	end
	return best
end

function Admin.isMe(target)
	local me = ctx.LP
	target = lower(target)
	return target == lower(me.Name) or target == lower(me.DisplayName)
end

local function charParts()
	local c = ctx.LP.Character
	local hrp = c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso"))
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	return c, hrp, hum
end

local function killSelf()
	local _, _, hum = charParts()
	if hum then
		hum.Health = 0
	end
end

local function explodeSelf()
	local _, hrp = charParts()
	if hrp then
		local e = Instance.new("Explosion")
		e.Position = hrp.Position
		e.BlastRadius = 8
		e.BlastPressure = 0
		e.DestroyJointRadiusPercent = 0
		e.Parent = ws()
	end
	killSelf()
end

local function flingSelf()
	local _, hrp = charParts()
	if not hrp then
		return
	end
	local side = Vector3.new(math.random(-Admin.FLING_SIDE, Admin.FLING_SIDE), 0, math.random(-Admin.FLING_SIDE, Admin.FLING_SIDE))
	hrp.AssemblyLinearVelocity = Vector3.new(0, Admin.FLING_UP, 0) + side
	hrp.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-10, 10), math.random(-10, 10)).Unit * Admin.FLING_SPIN
end

local function freezeSelf(on)
	local _, hrp = charParts()
	if hrp then
		hrp.Anchored = on == true
	end
end

local function clearCage()
	if jail.parts then
		for _, p in ipairs(jail.parts) do
			pcall(function()
				p:Destroy()
			end)
		end
	end
	jail.parts = nil
end

local function buildCage(center)
	clearCage()
	local parts = {}
	local function slab(size, cf, trans, color)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = true
		p.Size = size
		p.CFrame = cf
		p.Material = Enum.Material.Metal
		p.Color = color or Color3.fromRGB(46, 48, 56)
		p.Transparency = trans or 0
		p.Parent = ws()
		parts[#parts + 1] = p
	end
	local W, H = Admin.JAIL_W, Admin.JAIL_H
	local o = center.Position
	local floorY = o.Y - 2.5
	slab(Vector3.new(W + 1, 1, W + 1), CFrame.new(o.X, floorY, o.Z))
	slab(Vector3.new(W + 1, 1, W + 1), CFrame.new(o.X, floorY + H, o.Z))
	local half = W / 2
	local barSize = Vector3.new(0.4, H, 0.4)
	local midY = floorY + H / 2
	for i = 0, Admin.JAIL_BARS - 1 do
		local t = -half + W * (i / (Admin.JAIL_BARS - 1))
		slab(barSize, CFrame.new(o.X + t, midY, o.Z - half), 0, Color3.fromRGB(70, 74, 84))
		slab(barSize, CFrame.new(o.X + t, midY, o.Z + half), 0, Color3.fromRGB(70, 74, 84))
		slab(barSize, CFrame.new(o.X - half, midY, o.Z + t), 0, Color3.fromRGB(70, 74, 84))
		slab(barSize, CFrame.new(o.X + half, midY, o.Z + t), 0, Color3.fromRGB(70, 74, 84))
	end
	jail.parts = parts
end

local function jailSelf()
	local c, hrp = charParts()
	if not hrp then
		return
	end
	jail.on = true
	jail.cf = CFrame.new(hrp.Position)
	buildCage(jail.cf)
	pcall(function()
		c:PivotTo(jail.cf)
	end)
end

local function unjailSelf()
	jail.on = false
	clearCage()
	local c = ctx.LP.Character
	if c and jail.origin then
		pcall(function()
			c:PivotTo(jail.origin)
		end)
	end
end

local function kickSelf(reason)
	reason = (reason and reason ~= "") and reason or "No reason provided"
	pcall(function()
		ctx.LP:Kick("Kicked by Atsuko\nReason - " .. reason)
	end)
end

function Admin.run(action, arg)
	if action == "kill" then
		killSelf()
	elseif action == "loopkill" then
		loopkill = arg == "on"
		if loopkill then
			killSelf()
		end
	elseif action == "explode" then
		explodeSelf()
	elseif action == "fling" then
		flingSelf()
	elseif action == "freeze" then
		freezeSelf(arg == "on")
	elseif action == "jail" then
		if arg == "on" then
			jailSelf()
		else
			unjailSelf()
		end
	elseif action == "kick" then
		kickSelf(arg)
	else
		return false
	end
	return true
end

function Admin.relayed(p)
	if type(p) ~= "table" or p.k ~= Admin.KIND then
		return false
	end
	if ctx.Core.verifyOwner then
		if not ctx.Core.verifyOwner(p) then
			return false
		end
	elseif tonumber(p.u) ~= ctx.Core.OWNER_ID then
		return false
	end
	if ctx.Core.ownerKeyPresent and ctx.Core.ownerKeyPresent() then
		return false
	end
	local action, target, arg = Admin.unpack(p.t)
	if not action or not (target == "all" or Admin.isMe(target)) then
		return false
	end
	local ok = pcall(Admin.run, action, arg)
	return ok
end

local function send(action, name, arg)
	local Chat = ctx.Core.Chat
	if not (Chat and Chat.keyHex) then
		return false, "Your owner key isn't loaded"
	end
	if not Chat.sTopic then
		return false, "This needs a live server"
	end
	return Chat.publish(Chat.payload(Admin.KIND, "s", Admin.pack(action, name, arg)))
end

local VERB = {
	kill = "Killed",
	explode = "Exploded",
	fling = "Flung",
}

local function verbOf(action, arg)
	if VERB[action] then
		return VERB[action]
	end
	if action == "loopkill" then
		return arg == "on" and "Loop-killing" or "Stopped loop-killing"
	end
	if action == "freeze" then
		return arg == "on" and "Froze" or "Unfroze"
	end
	if action == "jail" then
		return arg == "on" and "Jailed" or "Unjailed"
	end
	return "Kicked"
end

function Admin.cmd(action, text, state)
	if not text or text == "" then
		ctx.notify("atadmin", "Who? try " .. action .. " <player> or " .. action .. " all", "error")
		return false
	end
	local who, rest = string.match(text, "^%s*(%S+)%s*(.-)%s*$")
	local hit = Admin.find(who)
	if not hit then
		ctx.notify("atadmin", "No player called " .. who, "error")
		return false
	end
	local all = type(hit) == "string"
	local name = all and "all" or hit.Name
	local arg = action == "kick" and rest or state
	task.spawn(function()
		local ok, why = send(action, name, arg)
		if ok then
			ctx.notify("atadmin", verbOf(action, state or arg) .. " " .. (all and "everyone using the hub" or hit.DisplayName), "info")
		else
			ctx.notify("atadmin", tostring(why or "Couldn't send it"), "error")
		end
	end)
	return true
end

local DEFS = {
	{ "atkill", "atkill <player>", "Kills someone using the hub. atkill all for everyone.", "kill" },
	{ "atloopkill", "atloopkill <player>", "Keeps killing them until atunloopkill.", "loopkill", "on" },
	{ "atunloopkill", "atunloopkill <player>", "Stops loop-killing them.", "loopkill", "off" },
	{ "atexplode", "atexplode <player>", "Explodes them.", "explode" },
	{ "atjail", "atjail <player>", "Traps them in a cage, even when they reset.", "jail", "on" },
	{ "atunjail", "atunjail <player>", "Frees them back to the spawn.", "jail", "off" },
	{ "atfling", "atfling <player>", "Flings them around.", "fling" },
	{ "atfreeze", "atfreeze <player>", "Freezes them in place.", "freeze", "on" },
	{ "atunfreeze", "atunfreeze <player>", "Unfreezes them.", "freeze", "off" },
	{ "atkick", "atkick <player> <reason>", "Kicks them with a reason.", "kick" },
}

local function watchSelf(c)
	local function onSpawn(char)
		local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso")
		if jail.on and jail.cf then
			task.delay(0.1, function()
				if jail.on then
					pcall(function()
						char:PivotTo(jail.cf)
					end)
					buildCage(jail.cf)
				end
			end)
		elseif hrp and not jail.origin then
			jail.origin = hrp.CFrame
		end
		if loopkill then
			task.delay(0.2, killSelf)
		end
	end
	local function keep(conn)
		if c.hubConn then
			c.hubConn(conn)
		end
	end
	pcall(function()
		keep(ctx.LP.CharacterAdded:Connect(onSpawn))
		if ctx.LP.Character then
			onSpawn(ctx.LP.Character)
		end
	end)
end

function Admin.state()
	return { jailed = jail.on, caged = jail.parts ~= nil, origin = jail.origin, loopkill = loopkill }
end

function Admin.init(c)
	ctx = c
	jail = { on = false, cf = nil, parts = nil, origin = nil }
	loopkill = false
	if c.Core.ownerKeyPresent and c.Core.ownerKeyPresent() then
		if c.Core.Dispatch then
			local cmds = {}
			for _, d in ipairs(DEFS) do
				local action, state = d[4], d[5]
				cmds[#cmds + 1] = {
					id = d[1],
					kind = "action",
					usage = d[2],
					desc = d[3],
					needsPlayer = true,
					run = function(arg)
						return Admin.cmd(action, arg, state)
					end,
				}
			end
			c.Core.Dispatch:register("atsukoadmin", "hub", cmds, { label = "Atsuko" })
		end
	else
		watchSelf(c)
	end
	return Admin
end

return Admin
