local Knowledge = {}

Knowledge.PACKS = { "hub", "luau" }
Knowledge.MIN_SCORE = 4
Knowledge.STOP = {
	a = true, an = true, the = true, i = true, me = true, my = true, you = true, your = true, is = true, are = true, it = true,
	to = true, of = true, ["in"] = true, on = true, ["and"] = true, ["or"] = true, ["do"] = true, does = true, how = true, what = true,
	whats = true, can = true, could = true, please = true, aiko = true, hey = true, with = true, ["for"] = true, about = true,
	that = true, this = true, use = true, work = true, works = true, tell = true, explain = true, why = true, when = true,
	where = true, which = true, be = true, get = true, make = true, there = true, way = true, thing = true,
}

local function tokens(text)
	local out = {}
	for w in string.gmatch(string.lower(tostring(text or "")), "[%w_%-]+") do
		w = string.gsub(w, "'", "")
		if #w >= 2 and not Knowledge.STOP[w] then out[#out + 1] = w end
	end
	return out
end
Knowledge.tokens = tokens

local function valid(entry)
	return type(entry) == "table" and type(entry.id) == "string" and type(entry.text) == "string" and entry.text ~= ""
end

function Knowledge.new(deps)
	local self = { entries = {}, byId = {}, packs = {}, runtime = {} }
	deps = deps or {}

	local function index(entry, source)
		local tagText = table.concat(type(entry.tags) == "table" and entry.tags or {}, " ")
		local item = {
			id = entry.id,
			title = tostring(entry.title or entry.id),
			text = entry.text,
			source = source,
			titleWords = tokens(entry.title or entry.id),
			tagWords = tokens(tagText),
			tagText = string.lower(tagText),
			textWords = tokens(entry.text),
		}
		return item
	end

	function self.addPack(name, pack)
		if type(pack) ~= "table" or type(pack.entries) ~= "table" then return 0 end
		local n = 0
		for _, entry in ipairs(pack.entries) do
			if valid(entry) and not self.byId[name .. ":" .. entry.id] then
				local item = index(entry, name)
				self.byId[name .. ":" .. entry.id] = item
				self.entries[#self.entries + 1] = item
				n += 1
			end
		end
		self.packs[name] = n
		return n
	end

	function self.load()
		for _, name in ipairs(Knowledge.PACKS) do
			if not self.packs[name] and deps.loadPack then
				local ok, pack = pcall(deps.loadPack, name)
				if ok and type(pack) == "table" then self.addPack(name, pack) end
			end
		end
		return self
	end

	function self.setRuntime(world)
		local list = {}
		for _, def in ipairs(type(world) == "table" and world.cmds or {}) do
			if type(def) == "table" and type(def.id) == "string" then
				local aliases = table.concat(type(def.aliases) == "table" and def.aliases or {}, " ")
				local text = (def.name or def.id) .. ": " .. (type(def.desc) == "string" and def.desc or "a hub command") .. " Usage: " .. (world.prefix or ";") .. tostring(def.usage or def.id) .. "."
				list[#list + 1] = index({ id = "cmd_" .. def.id, title = (def.name or def.id) .. " command", tags = { def.id, aliases, "command" }, text = text }, "commands")
			end
		end
		for _, e in ipairs(type(world) == "table" and world.scripts or {}) do
			if type(e) == "table" and type(e.name) == "string" then
				local text = e.name .. " is a script on Main Scripts" .. (e.credit and (", made by " .. tostring(e.credit)) or "") .. "." .. (type(e.about) == "string" and (" " .. e.about) or "")
				list[#list + 1] = index({ id = "script_" .. e.name, title = e.name, tags = { e.name, "script" }, text = text }, "scripts")
			end
		end
		self.runtime = list
	end

	local function score(item, words)
		local s = 0
		for _, w in ipairs(words) do
			for _, t in ipairs(item.tagWords) do
				if t == w then
					s += 4
				elseif #w >= 4 and string.sub(t, 1, #w) == w then
					s += 2
				end
			end
			for _, t in ipairs(item.titleWords) do
				if t == w then s += 3 end
			end
			for _, t in ipairs(item.textWords) do
				if t == w then
					s += 1
					break
				end
			end
		end
		for i = 1, #words - 1 do
			local pair = words[i] .. " " .. words[i + 1]
			if string.find(item.tagText, pair, 1, true) then s += 5 end
		end
		return s
	end

	function self.search(query, k, minScore)
		local words = tokens(query)
		if #words == 0 then return {} end
		local found = {}
		local function consider(item)
			local s = score(item, words)
			if s >= (minScore or Knowledge.MIN_SCORE) then found[#found + 1] = { item = item, score = s } end
		end
		for _, item in ipairs(self.entries) do
			consider(item)
		end
		for _, item in ipairs(self.runtime) do
			consider(item)
		end
		table.sort(found, function(a, b)
			if a.score ~= b.score then return a.score > b.score end
			return a.item.id < b.item.id
		end)
		local out = {}
		for i = 1, math.min(#found, k or 4) do
			out[i] = { id = found[i].item.id, title = found[i].item.title, text = found[i].item.text, source = found[i].item.source, score = found[i].score }
		end
		return out
	end

	function self.answer(query)
		local hits = self.search(query, 1, 6)
		local best = hits[1]
		if not best then return nil end
		local text = best.text
		if #text > 320 then
			local cut = string.find(text, "%. ", 200)
			text = cut and string.sub(text, 1, cut) or (string.sub(text, 1, 317) .. "...")
		end
		return text, best
	end

	function self.snippets(query, k)
		local out = {}
		for _, hit in ipairs(self.search(query, k or 4)) do
			out[#out + 1] = hit.title .. ": " .. hit.text
		end
		return out
	end

	function self.count()
		return #self.entries + #self.runtime
	end

	return self
end

return Knowledge
