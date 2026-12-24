local P = {}

P.ANTHROPIC_VERSION = "2023-06-01"
P.LIST = {
	{ id = "openai", name = "OpenAI", url = "https://api.openai.com/v1", link = "https://platform.openai.com/api-keys" },
	{ id = "anthropic", name = "Anthropic", url = "https://api.anthropic.com/v1", kind = "anthropic", link = "https://console.anthropic.com/settings/keys" },
	{ id = "gemini", name = "Gemini", url = "https://generativelanguage.googleapis.com/v1beta/openai", model = "gemini-3.8-flash", link = "https://aistudio.google.com/apikey" },
	{ id = "opencode", name = "OpenCode", url = "https://opencode.ai/inference/openai/v1", link = "https://opencode.ai/docs/zen/" },
	{ id = "openrouter", name = "OpenRouter", url = "https://openrouter.ai/api/v1", link = "https://openrouter.ai/keys" },
	{ id = "groq", name = "Groq", url = "https://api.groq.com/openai/v1", link = "https://console.groq.com/keys" },
	{ id = "mistral", name = "Mistral", url = "https://api.mistral.ai/v1", link = "https://console.mistral.ai/api-keys" },
	{ id = "deepseek", name = "DeepSeek", url = "https://api.deepseek.com/v1", link = "https://platform.deepseek.com/api_keys" },
	{ id = "xai", name = "xAI", url = "https://api.x.ai/v1", link = "https://console.x.ai" },
	{ id = "together", name = "Together", url = "https://api.together.xyz/v1", link = "https://api.together.ai/settings/api-keys" },
	{ id = "custom", name = "Custom", url = "" },
}
P.BY_ID = {}
for _, p in ipairs(P.LIST) do
	P.BY_ID[p.id] = p
end

local function clean(value)
	if type(value) ~= "string" then return "" end
	return (value:gsub("%s", ""))
end

function P.setup(get, id)
	id = id or get("brain")
	local p = P.BY_ID[id]
	if not p then return nil end
	local url = p.url
	if id == "custom" then url = clean(get("customUrl")):gsub("/+$", "") end
	local model = get(id .. "Model")
	model = type(model) == "string" and model:match("^%s*(.-)%s*$") or ""
	if model == "" then model = p.model or "" end
	return { id = id, name = p.name, kind = p.kind or "openai", url = url, key = clean(get(id .. "Key")), model = model }
end

function P.complete(c)
	return c ~= nil and c.url ~= "" and c.key ~= "" and c.model ~= ""
end

function P.stamp(c)
	if not P.complete(c) then return nil end
	local sum = 7
	for i = 1, #c.key do
		sum = (sum * 31 + c.key:byte(i)) % 1000000007
	end
	return c.id .. "|" .. c.url .. "|" .. c.model .. "|" .. #c.key .. "." .. sum
end

function P.ready(get)
	local c = P.setup(get)
	local stamp = P.stamp(c)
	return stamp ~= nil and get("verified") == stamp
end

function P.headers(c)
	if c.kind == "anthropic" then
		return { ["Content-Type"] = "application/json", ["x-api-key"] = c.key, ["anthropic-version"] = P.ANTHROPIC_VERSION }
	end
	return { ["Content-Type"] = "application/json", Authorization = "Bearer " .. c.key }
end

local function anthropicBody(c, messages, opts)
	local system, turns = {}, {}
	for _, m in ipairs(messages) do
		if m.role == "system" then
			system[#system + 1] = m.content
		else
			local last = turns[#turns]
			if last and last.role == m.role then
				last.content = last.content .. "\n" .. m.content
			elseif last or m.role == "user" then
				turns[#turns + 1] = { role = m.role, content = m.content }
			end
		end
	end
	return { model = c.model, max_tokens = opts.maxTokens or 4096, system = table.concat(system, "\n"), messages = turns }
end

local function textOf(c, data)
	if type(data) ~= "table" then return nil end
	local content
	if c.kind == "anthropic" then
		content = data.content
	else
		local choice = type(data.choices) == "table" and data.choices[1]
		content = type(choice) == "table" and type(choice.message) == "table" and choice.message.content
	end
	if type(content) == "table" then
		local parts = {}
		for _, part in ipairs(content) do
			if type(part) == "table" and type(part.text) == "string" then parts[#parts + 1] = part.text end
		end
		content = table.concat(parts)
	end
	if type(content) ~= "string" or content:match("^%s*$") then return nil end
	return content
end

function P.chat(post, json, c, messages, opts)
	opts = opts or {}
	local anthropic = c.kind == "anthropic"
	local url = c.url .. (anthropic and "/messages" or "/chat/completions")
	local payload
	if anthropic then
		payload = anthropicBody(c, messages, opts)
	else
		payload = { model = c.model, messages = messages, temperature = opts.temperature, reasoning_effort = c.id == "gemini" and opts.effort or nil }
	end
	local code, raw, took
	for _ = 1, 3 do
		local body = json.encode(payload)
		if not body then return nil, 0, "" end
		code, raw, took = post(url, P.headers(c), body)
		if code ~= 400 or type(raw) ~= "string" then break end
		local why = raw:lower()
		if payload.reasoning_effort and why:find("reasoning", 1, true) then
			payload.reasoning_effort = nil
		elseif payload.temperature and why:find("temperature", 1, true) then
			payload.temperature = nil
		else
			break
		end
	end
	if code ~= 200 then return nil, code, raw, took end
	return textOf(c, json.decode(raw)), code, raw, took
end

local SKIP = { "embed", "image", "tts", "veo", "audio", "live", "whisper", "moderation", "dall-e", "transcribe", "rerank" }

function P.models(get, json, c)
	local code, raw = get(c.url .. "/models" .. (c.kind == "anthropic" and "?limit=100" or ""), P.headers(c))
	if code ~= 200 then return nil, code, raw end
	local d = json.decode(raw)
	local rows = type(d) == "table" and (type(d.data) == "table" and d.data or d) or {}
	local list = {}
	for _, m in ipairs(rows) do
		local id = type(m) == "table" and type(m.id) == "string" and m.id:gsub("^models/", "")
		if id then
			local low, skip = id:lower(), false
			for _, word in ipairs(SKIP) do
				if low:find(word, 1, true) then skip = true end
			end
			if not skip then list[#list + 1] = id end
		end
	end
	table.sort(list, function(a, b) return a > b end)
	return list, code, raw
end

return P
