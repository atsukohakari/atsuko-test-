local Memory = {}
Memory.__index = Memory

function Memory.new()
	return setmetatable({
		short_term = {},
		long_term = {},
		preferences = {},
		context_cache = {},
		max_short_term = 50,
		max_long_term = 1000,
		initialized = false,
	}, Memory)
end

function Memory:init(aiko)
	self.aiko = aiko
	self.max_short_term = aiko.config.memory.max_conversation_history
	self.max_long_term = 1000
	self.enable_long_term = aiko.config.memory.enable_long_term_memory
	self.preference_learning = aiko.config.memory.preference_learning
	self.initialized = true
end

function Memory:learn_preferences(task, result, aiko)
	local understanding = task.understanding

	if understanding.intent == "code_generation" and result.code then
		if string.find(result.code, "--!strict") then
			self.preferences.typed_luau = (self.preferences.typed_luau or 0) + 1
		end
		if string.find(result.code, "task%.") then
			self.preferences.modern_api = (self.preferences.modern_api or 0) + 1
		end
		if string.find(result.code, "setmetatable") then
			self.preferences.oop_style = (self.preferences.oop_style or 0) + 1
		end
		if string.find(result.code, "pcall") or string.find(result.code, "xpcall") then
			self.preferences.error_handling = (self.preferences.error_handling or 0) + 1
		end
	end

	if understanding.constraints then
		for _, c in ipairs(understanding.constraints) do
			if string.find(c, "style:") then
				local style = string.sub(c, 7)
				self.preferences[style] = (self.preferences[style] or 0) + 1
			elseif string.find(c, "focus:") then
				local focus = string.sub(c, 7)
				self.preferences["focus_" .. focus] = (self.preferences["focus_" .. focus] or 0) + 1
			elseif string.find(c, "run_context:") then
				local ctx = string.sub(c, 13)
				self.preferences["context_" .. ctx] = (self.preferences["context_" .. ctx] or 0) + 1
			end
		end
	end

	if task.context and task.context.language then
		self.preferences.language = task.context.language
	end
end

function Memory:maybe_store_long_term(task, result, aiko)
	if not self.enable_long_term then return end

	local significance = self:_calculate_significance(task, result)
	if significance < 0.7 then return end

	local entry = {
		id = self:_generate_id(),
		timestamp = os.time(),
		task = {
			input = task.input,
			intent = task.understanding.intent,
			complexity = task.understanding.complexity,
		},
		result = {
			success = result.success,
			has_code = result.code ~= nil,
			skill_used = task.understanding.primary_skill,
		},
		significance = significance,
		tags = self:_extract_tags(task, result),
	}

	table.insert(self.long_term, entry)

	while #self.long_term > self.max_long_term do
		table.remove(self.long_term, 1)
	end
end

function Memory:_calculate_significance(task, result)
	local score = 0.5

	if task.understanding.complexity == "complex" then score = score + 0.2 end
	if task.understanding.complexity == "medium" then score = score + 0.1 end
	if result.code and #result.code > 500 then score = score + 0.1 end
	if result.success == false then score = score + 0.15 end
	if task.understanding.intent == "architecture" then score = score + 0.2 end
	if task.understanding.intent == "security" then score = score + 0.15 end

	return math.min(score, 1.0)
end

function Memory:_extract_tags(task, result)
	local tags = {}

	table.insert(tags, task.understanding.intent)
	table.insert(tags, task.understanding.primary_skill)

	if task.understanding.entities then
		for _, e in ipairs(task.understanding.entities) do
			table.insert(tags, e.type .. ":" .. e.name)
		end
	end

	if result.code then
		if string.find(result.code, "DataStore") then table.insert(tags, "datastore") end
		if string.find(result.code, "RemoteEvent") then table.insert(tags, "networking") end
		if string.find(result.code, "TweenService") then table.insert(tags, "animation") end
		if string.find(result.code, "RunService") then table.insert(tags, "game_loop") end
	end

	return tags
end

function Memory:get_preferences()
	return self.preferences
end

function Memory:get_relevant_memories(query, limit)
	local results = {}
	local lower = string.lower(query)

	for _, entry in ipairs(self.long_term) do
		local relevance = 0
		if string.find(string.lower(entry.task.input), lower, 1, true) then relevance = relevance + 0.5 end
		for _, tag in ipairs(entry.tags) do
			if string.find(string.lower(tag), lower, 1, true) then relevance = relevance + 0.3 end
		end
		if relevance > 0 then
			table.insert(results, {entry = entry, relevance = relevance})
		end
	end

	table.sort(results, function(a, b) return a.relevance > b.relevance end)

	local limited = {}
	for i = 1, math.min(limit or 5, #results) do
		table.insert(limited, results[i].entry)
	end

	return limited
end

function Memory:get_conversation_context(limit)
	local context = {}
	local start = math.max(1, #self.short_term - (limit or 10) + 1)
	for i = start, #self.short_term do
		table.insert(context, self.short_term[i])
	end
	return context
end

function Memory:add_to_short_term(entry)
	table.insert(self.short_term, entry)
	while #self.short_term > self.max_short_term do
		table.remove(self.short_term, 1)
	end
end

function Memory:clear_short_term()
	self.short_term = {}
end

function Memory:clear_long_term()
	self.long_term = {}
end

function Memory:clear_preferences()
	self.preferences = {}
end

function Memory:_generate_id()
	return string.format("%x-%x", os.time(), math.random(0, 0xFFFF))
end

function Memory:export()
	return {
		short_term = self.short_term,
		long_term = self.long_term,
		preferences = self.preferences,
	}
end

function Memory:import(data)
	if data.short_term then self.short_term = data.short_term end
	if data.long_term then self.long_term = data.long_term end
	if data.preferences then self.preferences = data.preferences end
end

return Memory