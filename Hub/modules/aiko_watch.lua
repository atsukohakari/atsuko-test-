local Watch = {}

Watch.MAX_EVENTS = 30
Watch.QUOTE = 60
Watch.KINDS = { chat = true, joined = true, left = true, died = true, tool = true, mention = true }

function Watch.describe(ev)
	if ev.kind == "chat" or ev.kind == "mention" then return ev.who .. " said: " .. ev.text end
	if ev.kind == "joined" then return ev.who .. " joined" end
	if ev.kind == "left" then return ev.who .. " left" end
	if ev.kind == "died" then return ev.who .. " died" end
	if ev.kind == "tool" then return ev.who .. " took out " .. ev.text end
	return ev.who .. " " .. tostring(ev.text or ev.kind)
end

function Watch.new(deps)
	local ctx = deps.ctx
	local U = deps.util
	local now = deps.now or os.clock
	local self = { events = {}, conns = {}, watched = setmetatable({}, { __mode = "k" }) }

	local function alive()
		return deps.alive == nil or deps.alive()
	end

	local function keep(conn)
		if conn then self.conns[#self.conns + 1] = conn end
		return conn
	end

	local function nameOf(p)
		local ok, n = pcall(function()
			return p.DisplayName ~= "" and p.DisplayName or p.Name
		end)
		return ok and tostring(n) or "someone"
	end

	function self.add(kind, who, text)
		if not Watch.KINDS[kind] or not alive() then return nil end
		local ev = { kind = kind, who = tostring(who or "someone"), text = U.cut(U.trim(tostring(text or "")), Watch.QUOTE), at = now() }
		self.events[#self.events + 1] = ev
		while #self.events > Watch.MAX_EVENTS do
			table.remove(self.events, 1)
		end
		if deps.onEvent then pcall(deps.onEvent, ev) end
		return ev
	end

	function self.heard(p, text)
		if not p or p == ctx.LP or type(text) ~= "string" then return nil end
		text = U.trim(text)
		if text == "" then return nil end
		local key = nameOf(p) .. "|" .. text
		if self.lastKey == key and now() - (self.lastAt or -1e9) < 2 then return nil end
		self.lastKey, self.lastAt = key, now()
		local low = string.lower(text)
		local mentions = string.find(low, "aiko", 1, true) ~= nil
		if not mentions and ctx.LP then
			local mine = string.lower(nameOf(ctx.LP))
			mentions = #mine >= 3 and string.find(low, mine, 1, true) ~= nil
		end
		return self.add(mentions and "mention" or "chat", nameOf(p), text)
	end

	function self.recent(n)
		local out = {}
		for i = #self.events, math.max(1, #self.events - (n or 8) + 1), -1 do
			out[#out + 1] = Watch.describe(self.events[i])
		end
		return out
	end

	local function watchCharacter(p, char)
		if not char or self.watched[char] then return end
		self.watched[char] = true
		pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				keep(hum.Died:Connect(function()
					self.add("died", nameOf(p))
				end))
			end
			keep(char.ChildAdded:Connect(function(child)
				local okT, isTool = pcall(function() return child:IsA("Tool") end)
				if okT and isTool then self.add("tool", nameOf(p), child.Name) end
			end))
		end)
	end

	local function watchPlayer(p)
		if p == ctx.LP then return end
		pcall(function()
			keep(p.CharacterAdded:Connect(function(char)
				watchCharacter(p, char)
			end))
			if p.Character then watchCharacter(p, p.Character) end
			keep(p.Chatted:Connect(function(msg)
				self.heard(p, msg)
			end))
		end)
	end

	function self.start()
		local Players = ctx.Players
		if not Players then return self end
		pcall(function()
			for _, p in ipairs(Players:GetPlayers()) do
				watchPlayer(p)
			end
			keep(Players.PlayerAdded:Connect(function(p)
				if p == ctx.LP then return end
				watchPlayer(p)
				self.add("joined", nameOf(p))
			end))
			keep(Players.PlayerRemoving:Connect(function(p)
				if p ~= ctx.LP then self.add("left", nameOf(p)) end
			end))
		end)
		pcall(function()
			local tcs = game:GetService("TextChatService")
			keep(tcs.MessageReceived:Connect(function(msg)
				local src = msg.TextSource
				local p = src and Players:GetPlayerByUserId(src.UserId)
				if p and p ~= ctx.LP then self.heard(p, msg.Text) end
			end))
		end)
		return self
	end

	function self.destroy()
		for _, c in ipairs(self.conns) do
			pcall(function() c:Disconnect() end)
		end
		self.conns = {}
	end

	return self
end

return Watch
