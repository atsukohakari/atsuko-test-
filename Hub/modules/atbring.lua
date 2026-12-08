local Bring = {}

Bring.WORD = "atbring"
Bring.KIND = "bring"
Bring.ALL = { all = true, everyone = true, others = true }
Bring.RADIUS = 4
Bring.GAP = 2
Bring.FRESH = 120
Bring.UNSIT = 0.15

local ctx
local last = -math.huge

local function lower(s)
	return string.lower(tostring(s or ""))
end

local function named(p, who)
	local n, d = lower(p.Name), lower(p.DisplayName)
	return n == who or d == who or string.sub(n, 1, #who) == who or string.sub(d, 1, #who) == who
end

function Bring.find(who)
	who = lower(who)
	if Bring.ALL[who] then
		return who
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

function Bring.spot(target, userId)
	local a = math.rad((tonumber(userId) or 0) % 360)
	local at = target.Position
	local pos = at + Vector3.new(math.cos(a) * Bring.RADIUS, 0, math.sin(a) * Bring.RADIUS)
	return CFrame.lookAt(pos, Vector3.new(at.X, pos.Y, at.Z))
end

local function rootOf(player)
	local char = player and player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return char, root
end

local function move(char, root, target)
	return pcall(function()
		char:PivotTo(Bring.spot(target, ctx.LP.UserId))
		root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end)
end

function Bring.heard(who, fromId)
	local Core, LP = ctx.Core, ctx.LP
	who = lower(who)
	if (Core.ownerKeyPresent and Core.ownerKeyPresent()) or who == "" or not (Bring.ALL[who] or named(LP, who)) then
		return false
	end
	local now = os.clock()
	if now - last < Bring.GAP then
		return false
	end
	last = now
	local _, target = rootOf(ctx.Players:GetPlayerByUserId(tonumber(fromId) or Core.OWNER_ID))
	local char, root = rootOf(LP)
	if not (target and char and root) then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		hum.Sit = false
		task.delay(Bring.UNSIT, function()
			move(char, root, target)
		end)
		return true
	end
	return move(char, root, target)
end

function Bring.relayed(p)
	if type(p) ~= "table" or p.k ~= Bring.KIND then
		return false
	end
	if ctx.Core.verifyOwner then
		if not ctx.Core.verifyOwner(p) then
			return false
		end
	elseif tonumber(p.u) ~= ctx.Core.OWNER_ID then
		return false
	end
	if math.abs(os.time() - (tonumber(p.ts) or 0)) > Bring.FRESH then
		return false
	end
	return Bring.heard(p.t, p.u)
end

function Bring.send(name)
	local Chat = ctx.Core.Chat
	if not (Chat and Chat.keyHex) then
		return false, "Your owner key isn't loaded"
	end
	if not Chat.sTopic then
		return false, "This needs a live server"
	end
	return Chat.publish(Chat.payload(Bring.KIND, "s", name))
end

function Bring.run(arg)
	if not arg or arg == "" then
		ctx.notify("atbring", "Who? atbring <player> or atbring all", "error")
		return false
	end
	local hit = Bring.find(string.match(arg, "^%s*(%S+)"))
	if not hit then
		ctx.notify("atbring", "No player called " .. arg, "error")
		return false
	end
	local all = type(hit) == "string"
	task.spawn(function()
		local ok, why = Bring.send(all and hit or hit.Name)
		if ok then
			ctx.notify("atbring", all and "Bringing everyone using the hub" or ("Bringing " .. hit.DisplayName), "info")
		else
			ctx.notify("atbring", tostring(why or "Couldn't send it"), "error")
		end
	end)
	return true
end

function Bring.init(c)
	ctx = c
	last = -math.huge
	if (c.Core.ownerKeyPresent and c.Core.ownerKeyPresent()) and c.Core.Dispatch then
		c.Core.Dispatch:register("atsuko", "hub", { {
			id = Bring.WORD,
			kind = "action",
			usage = "atbring <player>",
			desc = "Brings someone using the hub to you. atbring all brings everyone.",
			needsPlayer = true,
			run = Bring.run,
		} }, { label = "Atsuko" })
	end
	return Bring
end

return Bring
