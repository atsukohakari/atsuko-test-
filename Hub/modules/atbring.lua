local Bring = {}

Bring.WORD = "atbring"
Bring.KIND = "bringInvite"
Bring.ALL = { all = true, everyone = true, others = true }
Bring.RADIUS = 4
Bring.GAP = 2
Bring.FRESH = 90
Bring.UNSIT = 0.15

local ctx
local last = -math.huge

local function lower(s)
	return string.lower(tostring(s or ""))
end

function Bring.find(who)
	who = lower(who):match("^%s*(.-)%s*$")
	if who == "" then return nil end
	if Bring.ALL[who] then return "all" end
	local match, ambiguous
	for _, p in ipairs(ctx.Players:GetPlayers()) do
		if p ~= ctx.LP then
			local name, display = lower(p.Name), lower(p.DisplayName)
			if name == who then return p end
			if name:sub(1, #who) == who or display:sub(1, #who) == who then
				if match then ambiguous = true end
				match = p
			end
		end
	end
	if ambiguous then return nil, "Multiple matches. Use the full username." end
	return match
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

function Bring.relayed(p)
	if type(p) ~= "table" or p.k ~= Bring.KIND or p.c ~= "s" then return false end
	local core, lp = ctx.Core, ctx.LP
	if not core.verifyOwner or not core.verifyOwner(p) or core.ownerKeyPresent() then return false end
	if math.abs(os.time() - (tonumber(p.ts) or 0)) > Bring.FRESH then return false end
	if p.t ~= "all" and lower(p.t) ~= lower(lp.Name) then return false end
	local id = tonumber(p.u)
	local host = id and ctx.Players:GetPlayerByUserId(id)
	local char, root = rootOf(lp)
	local _, target = rootOf(host)
	local now = os.clock()
	if not root or not target or host == lp or now - last < Bring.GAP then return false end
	last = now
	local answered = false
	local function valid()
		return (not ctx.HUB or ctx.HUB.alive) and lp.Character == char
			and ctx.Players:GetPlayerByUserId(id) == host and select(2, rootOf(host)) == target
			and select(2, rootOf(lp)) == root and os.clock() - now <= 12
	end
	local shown = core.notices and core.notices.invite and core.notices:invite(host.Name, function(accepted)
		if answered then return end
		answered = true
		if not accepted or not valid() then return end
		local function join()
			if valid() and not move(char, root, target) then
				ctx.notify("atbring", "Couldn't move your character", "error")
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.SeatPart then
			hum.Sit = false
			task.delay(Bring.UNSIT, join)
		else
			join()
		end
	end)
	if not shown then ctx.notify("atbring", "Couldn't show the invitation", "error") end
	return shown
end

function Bring.send(name)
	local Chat = ctx.Core.Chat
	if Chat and Chat.keyState == "checking" then return false, "Owner key verification is still in progress" end
	if not (Chat and Chat.keyHex) then
		return false, "Your owner key isn't loaded"
	end
	if ctx.S and ctx.S.chatOn == false then return false, "Enable Hub Chat to send invitations" end
	if Chat.start and not Chat.running then Chat.start() end
	if Chat.err and not Chat.running then return false, Chat.err end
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
	local hit, reason = Bring.find(arg)
	if not hit then
		ctx.notify("atbring", reason or "No player called " .. arg, "error")
		return false
	end
	local all = type(hit) == "string"
	task.spawn(function()
		local ok, why = Bring.send(all and hit or hit.Name)
		if ok then
			ctx.notify("atbring", all and "Invitation sent to Hub Chat" or ("Invitation sent for @" .. hit.Name .. ". Waiting for their choice."), "info")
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
			desc = "Invite a Hub Chat user to join you. Use all to invite everyone. Each player chooses whether to join.",
			needsPlayer = true,
			run = Bring.run,
		} }, { label = "Atsuko" })
	end
	return Bring
end

return Bring
