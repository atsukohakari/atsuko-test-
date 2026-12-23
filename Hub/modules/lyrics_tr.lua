local Tr = {}

Tr.MAX_LINES = 150
Tr.GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
Tr.GEMINI_MODEL = "gemini-3.8-flash"
Tr.RETRY_AFTER = 120

local ctx

local function trim(s)
	return (string.gsub(string.gsub(tostring(s or ""), "^%s+", ""), "%s+$", ""))
end

local function decode(text)
	if type(text) ~= "string" or not ctx.jsonDecode then return nil end
	local ok, d = pcall(ctx.jsonDecode, text)
	if ok and type(d) == "table" then return d end
	local i = string.find(text, "{", 1, true)
	local j = string.match(text, ".*()}")
	if i and j and j > i then
		ok, d = pcall(ctx.jsonDecode, string.sub(text, i, j))
		if ok and type(d) == "table" then return d end
	end
	return nil
end

function Tr.target()
	local S = ctx and ctx.S
	return S and S.lyricsAuto ~= false and trim(S.lyricsLang) or ""
end

local function geminiKey()
	local get = ctx.Core and ctx.Core.aiGet
	if type(get) ~= "function" then return nil end
	local okK, key = pcall(get, "geminiKey")
	if not okK or type(key) ~= "string" or trim(key) == "" then return nil end
	local okM, model = pcall(get, "geminiModel")
	return trim(key), okM and type(model) == "string" and trim(model) ~= "" and trim(model) or Tr.GEMINI_MODEL
end

local function relayUrl()
	local A = ctx.Core and ctx.Core.Aiko
	if A and A.baseUrl then
		local ok, u = pcall(A.baseUrl)
		if ok and type(u) == "string" then return u end
	end
	local R = ctx.Core and ctx.Core.Relay
	if R and R.url then
		local ok, u = pcall(R.url)
		if ok and type(u) == "string" and u ~= "" then
			return (string.gsub(string.gsub(u, "^wss://", "https://"), "^ws://", "http://"))
		end
	end
	return nil
end

local function shape(lines, d)
	if type(d) ~= "table" or type(d.lines) ~= "table" then return nil end
	local out = {}
	for i = 1, #lines do
		local t = d.lines[i]
		local lang = type(d.languages) == "table" and string.lower(trim(d.languages[i])) or ""
		if lang == "en" or lang == "english" then t = "" end
		out[i] = type(t) == "string" and trim(string.gsub(t, "^%d+%.%s*", "")) or ""
	end
	return out, type(d.from) == "string" and trim(d.from) or ""
end

local function viaGemini(lines, target)
	local key, model = geminiKey()
	if not key then return nil end
	local numbered = {}
	for i, l in ipairs(lines) do
		numbered[i] = i .. ". " .. l
	end
	local body = ctx.jsonEncode({
		model = model,
		temperature = 0.2,
		messages = {
			{ role = "system", content = "You translate song lyrics. Detect the language of EACH line independently. Copy English lines verbatim, even in mixed songs. Copy lines already in the target language verbatim. Translate only other lines into " .. target .. ". Keep the same number of lines in the same order, keep empty lines empty and keep names. Return one ISO language code per input line. Answer with JSON only: {\"from\":\"<language name in English>\",\"languages\":[\"en\",\"ja\"],\"lines\":[\"...\"]}" },
			{ role = "user", content = table.concat(numbered, "\n") },
		},
	})
	local ok, code, raw = pcall(ctx.Net.request, "POST", Tr.GEMINI_URL, { ["Content-Type"] = "application/json", Authorization = "Bearer " .. key }, body)
	if not ok or code ~= 200 then return nil, "Gemini said " .. tostring(code) end
	local d = decode(raw)
	local msg = d and type(d.choices) == "table" and d.choices[1] and d.choices[1].message
	local content = type(msg) == "table" and msg.content or nil
	return shape(lines, decode(content))
end

local function viaRelay(lines, target)
	local base = relayUrl()
	if not base then return nil, "add your Relay link or a Gemini key to translate" end
	local headers = { ["Content-Type"] = "application/json" }
	local uid = ctx.LP and tonumber(ctx.LP.UserId)
	if uid then headers["X-Aiko-User"] = tostring(math.floor(uid)) end
	local relayKey = ctx.S and trim(ctx.S.aikoRelayKey)
	if relayKey and relayKey ~= "" then headers["X-Aiko-Key"] = relayKey end
	local ok, code, raw = pcall(ctx.Net.request, "POST", base .. "/aiko/translate", headers, ctx.jsonEncode({ lines = lines, target = target }))
	if not ok then return nil, "the request broke" end
	local d = decode(raw)
	if code ~= 200 or not (d and d.ok) then
		return nil, d and type(d.error) == "string" and d.error or ("the Relay said " .. tostring(code))
	end
	return shape(lines, d)
end

function Tr.translate(lines, target)
	local out, from = viaGemini(lines, target)
	if out then return out, from end
	return viaRelay(lines, target)
end

function Tr.same(from, target)
	from, target = string.lower(trim(from)), string.lower(trim(target))
	return from ~= "" and (from == target or string.find(target, from, 1, true) ~= nil or string.find(from, target, 1, true) ~= nil)
end

local function translateSong(lines, target)
	local out, source = {}, nil
	for start = 1, #lines, Tr.MAX_LINES do
		local texts = {}
		for i = start, math.min(#lines, start + Tr.MAX_LINES - 1) do
			texts[#texts + 1] = tostring(lines[i].text or "")
		end
		local part, from = Tr.translate(texts, target)
		if not part then return nil, from end
		if not source or not Tr.same(from, target) then source = from end
		for i = 1, #texts do out[start + i - 1] = part[i] or "" end
	end
	return out, source
end

function Tr.want(key, res)
	local target = Tr.target()
	if target == "" or type(res) ~= "table" or type(res.lines) ~= "table" or #res.lines == 0 then return false end
	if res.status ~= "synced" and res.status ~= "plain" then return false end
	if res.trTarget == target or res.trBusy then return false end
	if res.trFailedAt and res.trFailedFor == target and os.clock() - res.trFailedAt < Tr.RETRY_AFTER then return false end
	if not (ctx.Net and ctx.Net.request and ctx.jsonEncode) then return false end
	res.trBusy = true
	task.spawn(function()
		local okT, out, from = pcall(translateSong, res.lines, target)
		res.trBusy = false
		if okT and type(out) == "table" then
			res.tr, res.trFrom, res.trTarget, res.trError = out, from, target, nil
			res.trSame = Tr.same(from, target)
			for i, line in ipairs(res.lines) do
				if Tr.line(res, i) then res.trSame = false break end
			end
		else
			res.trError = okT and tostring(from or "the translation didn't come back") or tostring(out)
			res.trFailedAt, res.trFailedFor = os.clock(), target
		end
		if ctx.Bus and ctx.Bus.fire then pcall(ctx.Bus.fire, "spotifyLyrics", key, res) end
	end)
	return true
end

function Tr.line(res, idx)
	if type(res) ~= "table" or res.trTarget ~= Tr.target() or type(res.tr) ~= "table" then return nil end
	local t = res.tr[idx]
	local original = res.lines and res.lines[idx] and trim(res.lines[idx].text)
	if type(t) ~= "string" or t == "" or original == "" or t == original then return nil end
	local function normalized(x)
		return string.lower((string.gsub(x, "[%s%p]", "")))
	end
	if original and normalized(t) == normalized(original) then return nil end
	return t
end

function Tr.note(res)
	local target = Tr.target()
	if target == "" or type(res) ~= "table" then return nil end
	if res.trBusy then return "Translating to " .. target .. "..." end
	if res.trSame then return "Already in " .. target .. "." end
	if res.trTarget == target and res.tr then return "Translated" .. (res.trFrom and res.trFrom ~= "" and (" from " .. res.trFrom) or "") .. " to " .. target .. "." end
	if res.trError then return "Couldn't translate: " .. res.trError end
	return nil
end

function Tr.init(c)
	ctx = c
	return Tr
end

return Tr
