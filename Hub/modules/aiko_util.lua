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

function Util.words(text)
	local out = {}
	for w in string.gmatch(Util.lower(text), "[%w_]+") do
		out[#out + 1] = w
	end
	return out
end

return Util
