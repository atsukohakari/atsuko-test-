local Util = {}

function Util.trim(s)
	s = tostring(s or "")
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

function Util.lower(s)
	return string.lower(tostring(s or ""))
end

function Util.header(headers, name)
	if type(headers) ~= "table" then return nil end
	name = string.lower(name)
	for k, v in pairs(headers) do
		if type(k) == "string" and string.lower(k) == name then return v end
	end
	return nil
end

function Util.httpUrl(url)
	if type(url) ~= "string" then return nil end
	url = Util.trim(url)
	if url == "" then return nil end
	url = string.gsub(url, "/+$", "")
	if string.sub(url, 1, 6) == "wss://" then
		return "https://" .. string.sub(url, 7)
	elseif string.sub(url, 1, 5) == "ws://" then
		return "http://" .. string.sub(url, 6)
	elseif string.sub(url, 1, 8) == "https://" or string.sub(url, 1, 7) == "http://" then
		return url
	end
	return nil
end

function Util.wsUrl(url)
	local h = Util.httpUrl(url)
	if not h then return nil end
	if string.sub(h, 1, 8) == "https://" then
		return "wss://" .. string.sub(h, 9)
	end
	return "ws://" .. string.sub(h, 8)
end

function Util.decoder(jsonDecode)
	return function(text)
		if type(jsonDecode) ~= "function" or type(text) ~= "string" then return nil end
		local ok, d = pcall(jsonDecode, text)
		return ok and type(d) == "table" and d or nil
	end
end

function Util.extractJson(decode, text)
	if type(text) ~= "string" then return nil end
	local d = decode(Util.trim(text))
	if d then return d end
	local fenced = string.match(text, "```[Jj][Ss][Oo][Nn]%s*(.-)```") or string.match(text, "```%s*(.-)```")
	if fenced then
		d = decode(Util.trim(fenced))
		if d then return d end
	end
	local i = string.find(text, "{", 1, true)
	local j = string.match(text, ".*()}")
	if i and j and j > i then return decode(string.sub(text, i, j)) end
	return nil
end

function Util.clamp(v, lo, hi, fallback)
	v = tonumber(v)
	if not v or v ~= v then return fallback end
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

function Util.oneOf(v, list, fallback)
	for _, item in ipairs(list) do
		local id = type(item) == "table" and item[1] or item
		if id == v then return v end
	end
	return fallback
end

function Util.cut(text, n)
	text = tostring(text or "")
	if #text <= n then return text end
	return string.sub(text, 1, n)
end

local B64 = {}
do
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, #chars do
		B64[string.byte(chars, i)] = i - 1
	end
	B64[string.byte("-")] = 62
	B64[string.byte("_")] = 63
end

function Util.base64Decode(text)
	text = string.gsub(tostring(text or ""), "[^%w%+/%-_]", "")
	local out, chunk = {}, {}
	local n = #text
	local i = 1
	while i <= n do
		local cb, db = string.byte(text, i + 2), string.byte(text, i + 3)
		local a = B64[string.byte(text, i)] or 0
		local b = B64[string.byte(text, i + 1) or 0] or 0
		local c = cb and B64[cb] or nil
		local d = db and B64[db] or nil
		local v = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
		chunk[#chunk + 1] = string.char(math.floor(v / 65536) % 256)
		if c then chunk[#chunk + 1] = string.char(math.floor(v / 256) % 256) end
		if d then chunk[#chunk + 1] = string.char(v % 256) end
		if #chunk >= 3000 then
			out[#out + 1] = table.concat(chunk)
			chunk = {}
		end
		i += 4
	end
	out[#out + 1] = table.concat(chunk)
	return table.concat(out)
end

local function le(n, bytes)
	local t = {}
	for k = 1, bytes do
		t[k] = string.char(n % 256)
		n = math.floor(n / 256)
	end
	return table.concat(t)
end

function Util.wav(pcm, rate, channels, bits)
	channels, bits = channels or 1, bits or 16
	local align = channels * bits // 8
	return "RIFF" .. le(36 + #pcm, 4) .. "WAVEfmt " .. le(16, 4) .. le(1, 2) .. le(channels, 2) .. le(rate, 4) .. le(rate * align, 4) .. le(align, 2) .. le(bits, 2) .. "data" .. le(#pcm, 4) .. pcm
end

function Util.relayHeaders(S, extra, userId)
	local h = { ["Content-Type"] = "application/json" }
	if tonumber(userId) then h["X-Aiko-User"] = tostring(math.floor(tonumber(userId))) end
	local key = S and type(S.aikoRelayKey) == "string" and Util.trim(S.aikoRelayKey) or ""
	if key ~= "" then h["X-Aiko-Key"] = key end
	for k, v in pairs(extra or {}) do
		h[k] = v
	end
	return h
end

function Util.words(text)
	local out = {}
	for w in string.gmatch(Util.lower(text), "[%w_]+") do
		out[#out + 1] = w
	end
	return out
end

return Util
