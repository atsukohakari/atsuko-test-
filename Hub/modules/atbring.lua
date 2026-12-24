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

local pending
local function close(invite)
	if pending ~= invite then return end
	pending = nil
	if invite.card then invite.card:Destroy() end
end

local function respond(invite, accepted)
	if pending ~= invite then return end
	if not accepted or os.clock() >= invite.expires then
		close(invite)
		return
	end
	local lp, host = ctx.LP, invite.host
	if (ctx.HUB and not ctx.HUB.alive) or ctx.Players:GetPlayerByUserId(host.UserId) ~= host then
		close(invite)
		return
	end
	local char, root = rootOf(lp)
	local _, target = rootOf(host)
	if not root or not target then
		local msg = "Character still loading. Try Join again."
		if invite.status then invite.status.Text = msg else ctx.notify("atbring", msg, "warn") end
		return
	end
	close(invite)
	local function join()
		if ctx.HUB and not ctx.HUB.alive then return end
		if lp.Character ~= char or ctx.Players:GetPlayerByUserId(host.UserId) ~= host
			or select(2, rootOf(host)) ~= target or select(2, rootOf(lp)) ~= root
			or not move(char, root, target) then
			ctx.notify("atbring", "Couldn't move your character. Request a new invitation.", "error")
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		hum.Sit = false
		task.delay(Bring.UNSIT, join)
	else
		join()
	end
end

local function show(invite)
	local ui, theme = ctx.UI, ctx.T
	if not (ctx.Root and ui and theme) then
		local router = ctx.Core.notices
		return router and router.invite and router:invite(invite.host.Name, function(choice)
			respond(invite, choice == true)
		end)
	end
	if invite.card then invite.card:Destroy() end
	local card = ui.new("Frame", {
		Name = "BringInvitation", AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(math.min(320, ctx.L.W - 20), 116),
		BackgroundColor3 = theme.card, BorderSizePixel = 0, ZIndex = 5200,
	}, ctx.Root)
	invite.card = card
	ui.corner(card, 18)
	ui.stroke(card, theme.stroke, 1, 0.25)
	ui.label(card, {
		Text = "Move next to @" .. invite.host.Name .. "?", Font = ctx.FONT_B, TextSize = 14,
		Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 22), ZIndex = 5201,
	})
	invite.status = ui.label(card, {
		Text = "Join to move your character in this server.", TextSize = 12, TextColor3 = theme.sub,
		Position = UDim2.fromOffset(16, 33), Size = UDim2.new(1, -32, 0, 26), TextWrapped = true, ZIndex = 5201,
	})
	local function choice(label, accept)
		local button = ui.button(card, {
			Name = label, Text = label, AutoButtonColor = true, ZIndex = 5201,
			Position = UDim2.new(accept and 0.5 or 0, accept and 4 or 12, 0, 65),
			Size = UDim2.new(0.5, -16, 0, 39),
			BackgroundColor3 = accept and ctx.accentColor() or theme.card2,
			TextColor3 = accept and theme.ink or theme.text,
		})
		ui.corner(button, 12)
		button.Activated:Connect(function() respond(invite, accept) end)
	end
	choice("Decline", false)
	choice("Join", true)
	return true
end

function Bring.inbox()
	if not pending or os.clock() >= pending.expires then
		ctx.notify("Invitations", "No pending invitation. Both players need Hub Chat enabled in the same server.", "info")
		return false
	end
	return show(pending)
end

function Bring.relayed(p)
	if type(p) ~= "table" or p.k ~= Bring.KIND or p.c ~= "s" then return false end
	local core, lp = ctx.Core, ctx.LP
	if not core.verifyOwner or not core.verifyOwner(p) then return false end
	if math.abs(os.time() - (tonumber(p.ts) or 0)) > Bring.FRESH then return false end
	if p.t ~= "all" and lower(p.t) ~= lower(lp.Name) then return false end
	local id = tonumber(p.u)
	local host = id and ctx.Players:GetPlayerByUserId(id)
	local now = os.clock()
	if not host or host == lp or now - last < Bring.GAP then return false end
	last = now
	if pending then close(pending) end
	local invite = { host = host, expires = now + 30 }
	pending = invite
	task.delay(30, function() close(invite) end)
	local ok, shown = pcall(show, invite)
	if not ok or not shown then
		ctx.notify("Invitation from @" .. host.Name, "Open atinvites in the command bar.", "info")
	end
	return true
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
			ctx.notify("atbring", all and "Relay accepted the invitation. Delivery unconfirmed." or ("Relay accepted the invite for @" .. hit.Name .. ". Delivery unconfirmed."), "info")
		else
			ctx.notify("atbring", tostring(why or "Couldn't send it"), "error")
		end
	end)
	return true
end

function Bring.init(c)
	if pending then close(pending) end
	ctx = c
	last = -math.huge
	if c.Core.Dispatch then
		c.Core.Dispatch:register("bringInbox", "hub", { {
			id = "atinvites", kind = "action", usage = "atinvites",
			desc = "Show your pending invitation to join another player.", run = Bring.inbox,
		} }, { label = "Atsuko" })
	end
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
