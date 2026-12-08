local Bring = {}

Bring.WORD = "atbring"
Bring.ALL = { all = true, everyone = true, others = true }
Bring.RADIUS = 4
Bring.GAP = 2
Bring.UNSIT = 0.15

local ctx
local last = -math.huge

local function lower(s)
	return string.lower(tostring(s or ""))
end

function Bring.parse(text)
	if type(text) ~= "string" then
		return nil
	end
	local who = string.match(lower(text), "^%s*%p?" .. Bring.WORD .. "%s+(%S+)%s*$")
	return who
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
	local ok = pcall(function()
		char:PivotTo(Bring.spot(target, ctx.LP.UserId))
		root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end)
	if ok then
		ctx.notify(ctx.Core.OWNER_TAG, "Brought you here", "info")
	end
	return ok
end

function Bring.heard(userId, text)
	local Core, LP = ctx.Core, ctx.LP
	if tonumber(userId) ~= Core.OWNER_ID or LP.UserId == Core.OWNER_ID then
		return false
	end
	local who = Bring.parse(text)
	if not who or not (Bring.ALL[who] or named(LP, who)) then
		return false
	end
	local now = os.clock()
	if now - last < Bring.GAP then
		return false
	end
	last = now
	local _, target = rootOf(ctx.Players:GetPlayerByUserId(Core.OWNER_ID))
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

function Bring.send(text)
	local sent = false
	pcall(function()
		local channels = game:GetService("TextChatService"):FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general then
			general:SendAsync(text)
			sent = true
		end
	end)
	if not sent then
		pcall(function()
			local events = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
			local say = events and events:FindFirstChild("SayMessageRequest")
			if say then
				say:FireServer(text, "All")
				sent = true
			end
		end)
	end
	return sent
end

function Bring.run(arg, info)
	local Core = ctx.Core
	if not arg or arg == "" then
		ctx.notify("atbring", "Who? atbring <player> or atbring all", "error")
		return false
	end
	local hit = Bring.find(string.match(arg, "^%s*(%S+)"))
	if not hit then
		ctx.notify("atbring", "No player called " .. arg, "error")
		return false
	end
	local name = type(hit) == "string" and hit or hit.Name
	local typed = info and info.source == "chat" and not (Core.chatHook and Core.chatHook.active)
	if not typed and not Bring.send(Bring.WORD .. " " .. name) then
		ctx.notify("atbring", "Couldn't send it in chat", "error")
		return false
	end
	ctx.notify("atbring", type(hit) == "string" and "Bringing everyone using the hub" or ("Bringing " .. hit.DisplayName), "info")
	return true
end

function Bring.init(c)
	ctx = c
	last = -math.huge
	local function keep(conn)
		if c.hubConn then
			c.hubConn(conn)
		end
	end
	if c.LP.UserId == c.Core.OWNER_ID and c.Core.Dispatch then
		c.Core.Dispatch:register("atsuko", "hub", { {
			id = Bring.WORD,
			kind = "action",
			usage = "atbring <player>",
			desc = "Brings someone using the hub to you. atbring all brings everyone.",
			needsPlayer = true,
			run = Bring.run,
		} }, { label = "Atsuko" })
		return Bring
	end
	pcall(function()
		local tcs = c.TextChatService or game:GetService("TextChatService")
		keep(tcs.MessageReceived:Connect(function(msg)
			local src = msg.TextSource
			if src then
				Bring.heard(src.UserId, msg.Text)
			end
		end))
	end)
	local function watch(p)
		if p.UserId == c.Core.OWNER_ID then
			pcall(function()
				keep(p.Chatted:Connect(function(text)
					Bring.heard(p.UserId, text)
				end))
			end)
		end
	end
	pcall(function()
		for _, p in ipairs(c.Players:GetPlayers()) do
			watch(p)
		end
		keep(c.Players.PlayerAdded:Connect(watch))
	end)
	return Bring
end

return Bring
