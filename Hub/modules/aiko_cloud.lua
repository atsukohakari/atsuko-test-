local Cloud = {}

Cloud.GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
Cloud.GEMINI_MODEL = "gemini-3.8-flash"
Cloud.MAX_SYSTEM = 8000
Cloud.QUOTA_REST = 600
Cloud.MAX_REPLY = 400
Cloud.MAX_CODE_REPLY = 6000
Cloud.ACTION_TYPES = { cmd = true, player = true, hub = true, aiko = true }
Cloud.FALLBACK_PERSONA = {
	identity = { "You are Aiko, a small playful AI girl who lives inside Atsuko Hub, a Roblox script hub. You are an expert in Roblox Luau and in this hub." },
	style = { "Keep spoken replies to one or two short plain sentences. No emojis or markdown. Be honest when you don't know. Keep it family friendly." },
	thinking = { "Only do things in the game when the player asks you to." },
	format = { "Always answer with JSON only: {\"thought\":\"\",\"reply\":\"what you say\",\"actions\":[],\"remember\":\"\"}" },
	actions = {},
	examples = {},
}

function Cloud.cleanActions(list)
	local out = {}
	if type(list) ~= "table" then return out end
	for i = 1, math.min(#list, 5) do
		local a = list[i]
		if type(a) == "table" and Cloud.ACTION_TYPES[a.type] then
			local c = { type = a.type }
			for _, k in ipairs({ "name", "action", "target", "arg" }) do
				if a[k] ~= nil then c[k] = string.sub(tostring(a[k]), 1, 200) end
			end
			if tonumber(a.value) then
				c.value = tonumber(a.value)
			elseif type(a.value) == "string" or type(a.value) == "boolean" then
				c.value = type(a.value) == "string" and string.sub(a.value, 1, 60) or a.value
			end
			if a.state == true or a.state == false then c.state = a.state end
			out[#out + 1] = c
		end
	end
	return out
end

function Cloud.new(deps)
	local ctx = deps.ctx
	local U = deps.util
	local decode = U.decoder(ctx.jsonDecode)
	local self = {}

	local function persona()
		local p = deps.persona and deps.persona()
		if type(p) == "table" and type(p.identity) == "table" then return p end
		return Cloud.FALLBACK_PERSONA
	end

	function self.geminiKey()
		if not ctx.S or ctx.S.aikoGemini == false then return nil end
		local get = ctx.Core and ctx.Core.aiGet
		if type(get) ~= "function" then return nil end
		local okK, key = pcall(get, "geminiKey")
		if not okK or type(key) ~= "string" or U.trim(key) == "" then return nil end
		local okM, model = pcall(get, "geminiModel")
		model = okM and type(model) == "string" and U.trim(model) ~= "" and U.trim(model) or Cloud.GEMINI_MODEL
		return U.trim(key), model
	end

	function self.on()
		if not ctx.S or ctx.S.aikoCloud == false then return false end
		if not (ctx.Net and ctx.Net.request) then return false end
		return self.geminiKey() ~= nil or deps.baseUrl() ~= nil
	end

	local function section(lines, title, list)
		if type(list) ~= "table" or #list == 0 then return end
		if title then lines[#lines + 1] = title end
		for _, l in ipairs(list) do
			lines[#lines + 1] = l
		end
	end

	function self.prompt(world, text)
		local p = persona()
		local c = deps.context(world)
		local me = world.me or {}
		local lines = {}
		if world.arona then
			lines[#lines + 1] = "You are Arona, a curious companion exploring with the player. Give a short, specific reply for a small speech bubble. Use your current goal, recent terrain and observations to explain decisions or suggest a next step when relevant. Be honest about uncertainty. You can explore, follow, wait and jump when safe. Never claim to see beyond your sensors. Current observations: " .. world.arona
		else
			section(lines, nil, p.identity)
		end
		local mood = c.mood == "fond" and "You really like this player, they've been sweet to you." or c.mood == "grumpy" and "This player was mean to you earlier. You're a little hurt but you forgive easily." or "You like this player."
		lines[#lines + 1] = mood
		section(lines, nil, p.style)
		section(lines, nil, p.thinking)
		lines[#lines + 1] = ""
		lines[#lines + 1] = "What's going on right now:"
		lines[#lines + 1] = "- Player: " .. tostring(me.name or "Player") .. (c.callMe ~= "" and (", who wants to be called " .. c.callMe) or "") .. ", playing on " .. tostring(c.device or "pc")
		lines[#lines + 1] = "- Health " .. tostring(me.hp or "?") .. "/" .. tostring(me.maxHp or "?") .. ", walk speed " .. tostring(me.speed or "?") .. (me.sit and ", sitting" or "")
		lines[#lines + 1] = "- Reanimated: " .. (c.reanimated and ("yes, with " .. tostring(c.reanimation or "a reanimation")) or "no")
		if #c.reanimations > 0 then lines[#lines + 1] = "- Reanimations you can use: " .. table.concat(c.reanimations, ", ") end
		if #c.emotes > 0 then lines[#lines + 1] = "- Dances: " .. table.concat(c.emotes, ", ") end
		lines[#lines + 1] = "- Game: " .. tostring(c.game or "unknown") .. ", " .. (#world.people + 1) .. (c.maxPlayers and ("/" .. c.maxPlayers) or "") .. " players, here for " .. tostring(c.session or 0) .. " minutes"
		lines[#lines + 1] = "- Song playing: " .. tostring(c.song or "none")
		lines[#lines + 1] = "- Nearby players: " .. (#c.players > 0 and table.concat(c.players, "; ") or "nobody")
		lines[#lines + 1] = "- Commands that are on: " .. (#c.activeCmds > 0 and table.concat(c.activeCmds, ", ") or "none")
		lines[#lines + 1] = "- Hub commands: " .. table.concat(c.commands, ", ")
		lines[#lines + 1] = "- Scripts: " .. (#c.scripts > 0 and table.concat(c.scripts, ", ") or "none")
		lines[#lines + 1] = "- Your voice: " .. tostring(c.voice.name) .. ", style " .. tostring(c.voice.style) .. ", pitch " .. tostring(c.voice.pitch)
		if #c.facts > 0 then lines[#lines + 1] = "- Things the player told you before: " .. table.concat(c.facts, "; ") end
		if type(c.recent) == "table" and #c.recent > 0 then lines[#lines + 1] = "- What just happened around you, newest first (other players can't talk to you, only your player can): " .. table.concat(c.recent, "; ") end
		if c.prefs ~= "" then lines[#lines + 1] = "- The player's personal preferences, follow them: " .. c.prefs end
		local notes = deps.knowledge and deps.knowledge.snippets(text or "", 3) or {}
		if #notes > 0 then
			lines[#lines + 1] = ""
			lines[#lines + 1] = "Hub and Luau knowledge for this question:"
			for _, n in ipairs(notes) do
				lines[#lines + 1] = "- " .. n
			end
		end
		lines[#lines + 1] = ""
		section(lines, nil, p.format)
		section(lines, "Actions you can put in the list (at most 5):", p.actions)
		section(lines, "Examples:", p.examples)
		return U.cut(table.concat(lines, "\n"), Cloud.MAX_SYSTEM)
	end

	function self.parse(content, via)
		local obj
		if type(content) == "table" then
			obj = content
		else
			obj = U.extractJson(decode, content)
		end
		if type(obj) == "table" and type(obj.reply) == "string" and U.trim(obj.reply) ~= "" then
			local reply = U.trim(obj.reply)
			local limit = string.find(reply, "\n", 1, true) and Cloud.MAX_CODE_REPLY or Cloud.MAX_REPLY
			local remember = type(obj.remember) == "string" and U.trim(obj.remember) or ""
			return U.cut(reply, limit), Cloud.cleanActions(obj.actions), {
				via = via,
				remember = remember ~= "" and U.cut(remember, 120) or nil,
				thought = type(obj.thought) == "string" and U.cut(obj.thought, 300) or nil,
			}
		end
		if type(content) ~= "string" then return nil end
		local plain = U.trim((string.gsub(content, "```.-```", "")))
		if plain == "" or string.sub(plain, 1, 1) == "{" then return nil end
		return U.cut(plain, 320), {}, { via = via }
	end

	local function history()
		local brain = deps.brain and deps.brain()
		return brain and brain:history() or {}
	end

	function self.gemini(text, system)
		local key, model = self.geminiKey()
		if not key then return nil end
		local messages = { { role = "system", content = system } }
		for _, t in ipairs(history()) do
			messages[#messages + 1] = { role = t.role, content = t.content }
		end
		messages[#messages + 1] = { role = "user", content = text }
		local payload = { model = model, messages = messages, temperature = 0.85, reasoning_effort = "low" }
		local headers = { ["Content-Type"] = "application/json", Authorization = "Bearer " .. key }
		local function send()
			local body = ctx.jsonEncode(payload)
			if not body then return false end
			return pcall(ctx.Net.request, "POST", Cloud.GEMINI_URL, headers, body)
		end
		local ok, code, raw = send()
		if ok and code == 400 and type(raw) == "string" and string.find(string.lower(raw), "reasoning", 1, true) then
			payload.reasoning_effort = nil
			ok, code, raw = send()
		end
		if not ok or code ~= 200 then return nil end
		local d = decode(raw)
		local choice = d and type(d.choices) == "table" and d.choices[1]
		local content = type(choice) == "table" and type(choice.message) == "table" and choice.message.content or nil
		if type(content) == "table" then
			local parts = {}
			for _, part in ipairs(content) do
				if type(part) == "table" and type(part.text) == "string" then parts[#parts + 1] = part.text end
			end
			content = table.concat(parts)
		end
		return self.parse(content, "gemini")
	end

	function self.relay(text, world, system)
		local base = deps.baseUrl()
		if not base then return nil end
		local payload = ctx.jsonEncode({
			message = text,
			botName = "Aiko",
			history = history(),
			context = deps.context(world),
			system = system,
		})
		if not payload then return nil end
		if os.clock() < (self.restUntil or 0) then return nil end
		local ok, code, raw = pcall(ctx.Net.request, "POST", base .. "/aiko/chat", U.relayHeaders(ctx.S, nil, ctx.LP and ctx.LP.UserId), payload)
		if not ok or type(code) ~= "number" or type(raw) ~= "string" then return nil end
		local d = decode(raw)
		if code == 429 and d and (d.quota or d.share) then
			self.restUntil = os.clock() + Cloud.QUOTA_REST
			self.quota = d.quota == true
			self.share = d.share == true
			return nil
		end
		if code < 200 or code >= 300 or type(d) ~= "table" or d.ok ~= true then return nil end
		self.quota = false
		self.share = false
		return self.parse(d, "relay")
	end

	function self.think(text, world)
		if not self.on() then return nil end
		local system = self.prompt(world, text)
		local r, a, extra = self.gemini(text, system)
		if r then return r, a, extra end
		return self.relay(text, world, system)
	end

	return self
end

return Cloud
