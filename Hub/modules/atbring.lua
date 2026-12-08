local Bring = {}

Bring.WORD = "atbring"
Bring.RADIUS = 4
Bring.GAP = 2
Bring.UNSIT = 0.15

local ctx
local last = -math.huge

function Bring.isCall(text)
	if type(text) ~= "string" then
		return false
	end
	local s = string.lower(string.match(text, "^%s*(.-)%s*$"))
	return string.match(s, "^%p?" .. Bring.WORD .. "$") ~= nil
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
	if tonumber(userId) ~= Core.OWNER_ID or not Bring.isCall(text) then
		return false
	end
	local now = os.clock()
	if now - last < Bring.GAP then
		return false
	end
	last = now
	if LP.UserId == Core.OWNER_ID then
		ctx.notify("atbring", "Bringing everyone using the hub to you", "info")
		return true
	end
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

function Bring.init(c)
	ctx = c
	last = -math.huge
	local function keep(conn)
		if c.hubConn then
			c.hubConn(conn)
		end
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
