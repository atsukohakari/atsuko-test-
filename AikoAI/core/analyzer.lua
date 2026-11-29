local Analyzer = {}
Analyzer.__index = Analyzer

function Analyzer.new()
	return setmetatable({
		rules = {},
		initialized = false,
	}, Analyzer)
end

function Analyzer:init(aiko)
	self.aiko = aiko
	self:load_rules()
	self.initialized = true
end

function Analyzer:load_rules()
	self.rules = {
		correctness = {
			{
				id = "nil_reference",
				name = "Potential Nil Reference",
				pattern = "%.%w+%s*[%(%[%{",
				check = function(code, match, line)
					local before = string.sub(code, 1, match - 1)
					local var = string.match(before, "([%w_]+)%.%w+$")
					if var and not self:_is_guarded(code, var, line) then
						return {
							severity = "high",
							message = "Accessing property on potentially nil variable: " .. var,
							line = line,
							suggestion = "Add nil check: if " .. var .. " then ... end",
						}
					end
				end,
			},
			{
				id = "undefined_global",
				name = "Undefined Global",
				pattern = "[^%w_]([%a_][%w_]*)%s*=",
				check = function(code, match, line, var)
					if not self:_is_local(code, var, line) and not self:_is_global_known(var) then
						return {
							severity = "medium",
							message = "Assignment to undeclared global: " .. var,
							line = line,
							suggestion = "Add 'local' or declare at module level",
						}
					end
				end,
			},
			{
				id = "unused_variable",
				name = "Unused Variable",
				pattern = "local%s+([%w_]+)%s*=",
				check = function(code, match, line, var)
					if not string.find(code, var, match + #var + 1, true) then
						return {
							severity = "low",
							message = "Unused local variable: " .. var,
							line = line,
							suggestion = "Remove or use the variable",
						}
					end
				end,
			},
			{
				id = "missing_return",
				name = "Missing Return",
				pattern = "function%s+[%w_.]+%s*%([^%)]*%)%s*[^:]*$",
				check = function(code, match, line)
					local func_body = self:_get_function_body(code, match)
					if func_body and not string.find(func_body, "return") then
						return {
							severity = "medium",
							message = "Function may not return a value",
							line = line,
							suggestion = "Add explicit return statement",
						}
					end
				end,
			},
			{
				id = "infinite_loop",
				name = "Potential Infinite Loop",
				pattern = "while%s+true%s+do",
				check = function(code, match, line)
					local body = self:_get_loop_body(code, match)
					if body and not string.find(body, "task.wait") and not string.find(body, "break") and not string.find(body, "return") then
						return {
							severity = "critical",
							message = "Infinite loop without yield or break",
							line = line,
							suggestion = "Add task.wait() or break condition",
						}
					end
				end,
			},
			{
				id = "deprecated_wait",
				name = "Deprecated wait()",
				pattern = "wait%s*%(",
				check = function(code, match, line)
					return {
						severity = "medium",
						message = "Using deprecated wait()",
						line = line,
						suggestion = "Use task.wait() instead",
					}
				end,
			},
			{
				id = "deprecated_spawn",
				name = "Deprecated spawn()",
				pattern = "spawn%s*%(",
				check = function(code, match, line)
					return {
						severity = "medium",
						message = "Using deprecated spawn()",
						line = line,
						suggestion = "Use task.spawn() instead",
					}
				end,
			},
			{
				id = "deprecated_delay",
				name = "Deprecated delay()",
				pattern = "delay%s*%(",
				check = function(code, match, line)
					return {
						severity = "medium",
						message = "Using deprecated delay()",
						line = line,
						suggestion = "Use task.delay() instead",
					}
				end,
			},
			{
				id = "global_game",
				name = "Global Game Reference",
				pattern = "Game%.",
				check = function(code, match, line)
					return {
						severity = "low",
						message = "Using deprecated global Game",
						line = line,
						suggestion = "Use 'game' instead",
					}
				end,
			},
			{
				id = "global_workspace",
				name = "Global Workspace Reference",
				pattern = "Workspace%.",
				check = function(code, match, line)
					return {
						severity = "low",
						message = "Using deprecated global Workspace",
						line = line,
						suggestion = "Use 'workspace' instead",
					}
				end,
			},
		},
		security = {
			{
				id = "loadstring_usage",
				name = "loadstring Usage",
				pattern = "loadstring%s*%(",
				check = function(code, match, line)
					return {
						severity = "critical",
						message = "loadstring executes arbitrary code - security risk",
						line = line,
						suggestion = "Avoid loadstring; use ModuleScript require instead",
					}
				end,
			},
			{
				id = "getfenv_usage",
				name = "getfenv Usage",
				pattern = "getfenv%s*%(",
				check = function(code, match, line)
					return {
						severity = "high",
						message = "getfenv exposes environment - security risk",
						line = line,
						suggestion = "Avoid getfenv; use explicit dependencies",
					}
				end,
			},
			{
				id = "setfenv_usage",
				name = "setfenv Usage",
				pattern = "setfenv%s*%(",
				check = function(code, match, line)
					return {
						severity = "high",
						message = "setfenv modifies environment - security risk",
						line = line,
						suggestion = "Avoid setfenv; use explicit dependencies",
					}
				end,
			},
			{
				id = "client_trust",
				name = "Trusting Client Input",
				pattern = "OnServerEvent%s*:%s*Connect%s*%(",
				check = function(code, match, line)
					local handler = self:_get_event_handler(code, match)
					if handler and not self:_has_validation(handler) then
						return {
							severity = "critical",
							message = "Server event handler missing input validation",
							line = line,
							suggestion = "Validate all client-provided arguments on server",
						}
					end
				end,
			},
			{
				id = "remote_no_validation",
				name = "RemoteFunction Without Validation",
				pattern = "OnServerInvoke%s*=",
				check = function(code, match, line)
					local handler = self:_get_function_handler(code, match)
					if handler and not self:_has_validation(handler) then
						return {
							severity = "high",
							message = "RemoteFunction handler missing validation",
							line = line,
							suggestion = "Validate all arguments before processing",
						}
					end
				end,
			},
			{
				id = "datastore_no_pcall",
				name = "DataStore Without Error Handling",
				pattern = "DataStore[^:]*%:[GS]etAsync",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 5)
					if not string.find(context, "pcall") and not string.find(context, "xpcall") then
						return {
							severity = "high",
							message = "DataStore operation without error handling",
							line = line,
							suggestion = "Wrap in pcall/xpcall",
						}
					end
				end,
			},
			{
				id = "http_no_validation",
				name = "HTTP Request Without Validation",
				pattern = "HttpService:RequestAsync",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 10)
					if not string.find(context, "pcall") then
						return {
							severity = "medium",
							message = "HTTP request without error handling",
							line = line,
							suggestion = "Wrap in pcall and validate response",
						}
					end
				end,
			},
			{
				id = "exposed_secret",
				name = "Potential Secret Exposure",
				pattern = "[\"']([%w_]+Key|[%w_]+Token|[%w_]+Secret|webhook[%w_]*)[\"']%s*[:=]%s*[\"'][^\"']+[\"']",
				check = function(code, match, line, secret)
					return {
						severity = "critical",
						message = "Hardcoded secret detected: " .. secret,
						line = line,
						suggestion = "Move secrets to environment variables or secure storage",
					}
				end,
			},
		},
		performance = {
			{
				id = "instance_in_loop",
				name = "Instance Creation in Loop",
				pattern = "Instance.new%s*%(",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 20)
					if string.find(context, "for%s") or string.find(context, "while%s") then
						return {
							severity = "high",
							message = "Creating Instances inside loop - causes GC pressure",
							line = line,
							suggestion = "Use object pooling or create outside loop",
						}
					end
				end,
			},
			{
				id = "property_in_loop",
				name = "Property Access in Loop",
				pattern = "%.%w+%s*=",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 20)
					if string.find(context, "for%s") or string.find(context, "while%s") then
						return {
							severity = "medium",
							message = "Property write in loop - consider batching",
							line = line,
							suggestion = "Batch property changes or cache reference",
						}
					end
				end,
			},
			{
				id = "getservice_in_loop",
				name = "GetService in Loop",
				pattern = "GetService%s*%(",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 20)
					if string.find(context, "for%s") or string.find(context, "while%s") then
						return {
							severity = "high",
							message = "GetService called in loop - cache the service",
							line = line,
							suggestion = "Cache service reference outside loop",
						}
					end
				end,
			},
			{
				id = "pairs_on_array",
				name = "pairs() on Array",
				pattern = "pairs%s*%(",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 10)
					if string.find(context, "%[") and not string.find(context, "ipairs") then
						return {
							severity = "low",
							message = "Using pairs() on array-like table",
							line = line,
							suggestion = "Use ipairs() for arrays",
						}
					end
				end,
			},
			{
				id = "string_concat_loop",
				name = "String Concatenation in Loop",
				pattern = "%.%.%s*=",
				check = function(code, match, line)
					local context = self:_get_context(code, match, 20)
					if string.find(context, "for%s") or string.find(context, "while%s") then
						return {
							severity = "medium",
							message = "String concatenation in loop - use table and concat",
							line = line,
							suggestion = "Build array and use table.concat()",
						}
					end
				end,
			},
			{
				id = "no_object_pool",
				name = "Missing Object Pool",
				pattern = "Instance.new%s*%(",
				check = function(code, match, line)
					local count = select(2, string.gsub(code, "Instance.new", ""))
					if count > 10 then
						return {
							severity = "medium",
							message = "Frequent Instance creation - consider object pooling",
							line = line,
							suggestion = "Implement object pool for reusable instances",
						}
					end
				end,
			},
		},
		style = {
			{
				id = "missing_strict",
				name = "Missing --!strict",
				pattern = "^[^%-]",
				check = function(code, match, line)
					if line == 1 and not string.find(code, "%-%-!strict") then
						return {
							severity = "medium",
							message = "Missing --!strict mode",
							line = line,
							suggestion = "Add --!strict at top of file",
						}
					end
				end,
			},
			{
				id = "missing_types",
				name = "Missing Type Annotations",
				pattern = "function%s+[%w_.]+%s*%(",
				check = function(code, match, line)
					local sig = self:_get_function_signature(code, match)
					if sig and not string.find(sig, ":") and not string.find(sig, "%)%s*:") then
						return {
							severity = "low",
							message = "Function missing type annotations",
							line = line,
							suggestion = "Add parameter and return types",
						}
					end
				end,
			},
			{
				id = "magic_number",
				name = "Magic Number",
				pattern = "[^%w_]([0-9]{3,})[^%w_]",
				check = function(code, match, line, num)
					local n = tonumber(num)
					if n and n > 100 and n ~= 1000 and n ~= 60 and n ~= 3600 then
						return {
							severity = "low",
							message = "Magic number: " .. num,
							line = line,
							suggestion = "Define as named constant",
						}
					end
				end,
			},
			{
				id = "long_function",
				name = "Long Function",
				pattern = "function%s+[%w_.]+%s*%(",
				check = function(code, match, line)
					local body = self:_get_function_body(code, match)
					if body then
						local lines = select(2, string.gsub(body, "\n", "")) + 1
						if lines > 50 then
							return {
								severity = "medium",
								message = "Function exceeds 50 lines (" .. lines .. ")",
								line = line,
								suggestion = "Split into smaller functions",
							}
						end
					end
				end,
			},
		},
	}
end

function Analyzer:analyze(code, options)
	options = options or {}
	local enabled = {
		correctness = options.correctness ~= false,
		security = options.security ~= false,
		performance = options.performance ~= false,
		style = options.style ~= false,
	}

	local issues = {}
	local stats = {
		lines = 0,
		functions = 0,
		classes = 0,
		complexity = 1,
	}

	stats.lines = select(2, string.gsub(code, "\n", "")) + 1

	for category, rules in pairs(self.rules) do
		if enabled[category] then
			for _, rule in ipairs(rules) do
				local matches = self:_find_matches(code, rule.pattern)
				for _, match in ipairs(matches) do
					local line = self:_get_line_number(code, match.pos)
					local captures = match.captures
					local issue = rule.check(code, match.pos, line, table.unpack(captures))
					if issue then
						issue.category = category
						issue.rule_id = rule.id
						issue.rule_name = rule.name
						table.insert(issues, issue)
					end
				end
			end
		end
	end

	stats.functions = select(2, string.gsub(code, "function%s+[%w_.]+%s*%(", ""))
	stats.classes = select(2, string.gsub(code, "setmetatable%s*%(", ""))
	stats.complexity = self:_calculate_complexity(code)

	table.sort(issues, function(a, b)
		local sev_order = {critical = 4, high = 3, medium = 2, low = 1, info = 0}
		return (sev_order[a.severity] or 0) > (sev_order[b.severity] or 0)
	end)

	return {
		success = true,
		issues = issues,
		stats = stats,
		summary = self:_generate_summary(issues, stats),
	}
end

function Analyzer:_find_matches(code, pattern)
	local matches = {}
	local pos = 1
	while true do
		local start, finish, cap1, cap2, cap3 = string.find(code, pattern, pos)
		if not start then break end
		table.insert(matches, {pos = start, finish = finish, captures = {cap1, cap2, cap3}})
		pos = finish + 1
	end
	return matches
end

function Analyzer:_get_line_number(code, pos)
	local line = 1
	for i = 1, pos do
		if string.sub(code, i, i) == "\n" then line = line + 1 end
	end
	return line
end

function Analyzer:_is_guarded(code, var, line)
	local line_start = self:_get_line_start(code, line)
	local line_end = self:_get_line_end(code, line)
	local line_text = string.sub(code, line_start, line_end)
	return string.find(line_text, "if%s+" .. var .. "%s+then") or string.find(line_text, var .. "%s+and%s+")
end

function Analyzer:_is_local(code, var, line)
	local line_start = self:_get_line_start(code, line)
	local before_line = string.sub(code, 1, line_start - 1)
	return string.find(before_line, "local%s+" .. var .. "%s*=") ~= nil
end

function Analyzer:_is_global_known(var)
	local known_globals = {
		"game", "workspace", "script", "owner", "plugin",
		"math", "string", "table", "coroutine", "bit32", "utf8", "os", "debug",
		"Vector2", "Vector3", "CFrame", "Color3", "UDim2", "UDim", "Rect",
		"Ray", "RaycastParams", "OverlapParams", "TweenInfo", "NumberSequence",
		"ColorSequence", "Font", "DateTime", "TimeZone",
		"Enum", "Instance", "require", "pcall", "xpcall", "assert", "error", "warn", "print",
		"task", "shared", "_G", "_VERSION",
	}
	for _, g in ipairs(known_globals) do if g == var then return true end end
	return false
end

function Analyzer:_get_function_body(code, start_pos)
	local paren_count = 0
	local in_func = false
	local body_start = nil

	for i = start_pos, #code do
		local c = string.sub(code, i, i)
		if c == "(" then
			paren_count = paren_count + 1
			in_func = true
		elseif c == ")" then
			paren_count = paren_count - 1
			if paren_count == 0 and in_func then
				body_start = i + 1
				break
			end
		end
	end

	if not body_start then return nil end

	local indent = 0
	local body_end = nil

	for i = body_start, #code do
		local c = string.sub(code, i, i)
		if string.sub(code, i, i + 5) == "function" then indent = indent + 1
		elseif string.sub(code, i, i + 2) == "end" then
			if indent == 0 then
				body_end = i - 1
				break
			else
				indent = indent - 1
			end
		end
	end

	if body_end then
		return string.sub(code, body_start, body_end)
	end
	return nil
end

function Analyzer:_get_loop_body(code, start_pos)
	local body_start = string.find(code, "do", start_pos, true)
	if not body_start then return nil end
	body_start = body_start + 2

	local indent = 0
	for i = body_start, #code do
		if string.sub(code, i, i + 4) == "while" or string.sub(code, i, i + 2) == "for" then indent = indent + 1
		elseif string.sub(code, i, i + 2) == "end" then
			if indent == 0 then return string.sub(code, body_start, i - 1) end
			indent = indent - 1
		end
	end
	return nil
end

function Analyzer:_get_event_handler(code, start_pos)
	local func_start = string.find(code, "function", start_pos, true)
	if not func_start then return nil end
	return self:_get_function_body(code, func_start)
end

function Analyzer:_get_function_handler(code, start_pos)
	return self:_get_event_handler(code, start_pos)
end

function Analyzer:_has_validation(code)
	return string.find(code, "assert") or string.find(code, "if%s") or string.find(code, "typeof") or string.find(code, "type%(")
end

function Analyzer:_get_context(code, pos, radius)
	local start = math.max(1, pos - radius)
	local finish = math.min(#code, pos + radius)
	return string.sub(code, start, finish)
end

function Analyzer:_get_line_start(code, line)
	local pos = 1
	local current = 1
	while current < line and pos <= #code do
		if string.sub(code, pos, pos) == "\n" then current = current + 1 end
		pos = pos + 1
	end
	return pos
end

function Analyzer:_get_line_end(code, line)
	local pos = self:_get_line_start(code, line)
	while pos <= #code and string.sub(code, pos, pos) ~= "\n" do pos = pos + 1 end
	return pos - 1
end

function Analyzer:_get_function_signature(code, start_pos)
	local paren_count = 0
	local sig_end = nil
	for i = start_pos, #code do
		local c = string.sub(code, i, i)
		if c == "(" then paren_count = paren_count + 1
		elseif c == ")" then
			paren_count = paren_count - 1
			if paren_count == 0 then
				sig_end = i
				break
			end
		end
	end
	if sig_end then return string.sub(code, start_pos, sig_end) end
	return nil
end

function Analyzer:_calculate_complexity(code)
	local complexity = 1
	local keywords = {"if", "elseif", "else", "for", "while", "repeat", "until", "and", "or", "case"}
	for _, kw in ipairs(keywords) do
		complexity = complexity + select(2, string.gsub(code, "%f[%w]" .. kw .. "%f[%W]", ""))
	end
	return complexity
end

function Analyzer:_generate_summary(issues, stats)
	local by_severity = {critical = 0, high = 0, medium = 0, low = 0, info = 0}
	local by_category = {correctness = 0, security = 0, performance = 0, style = 0}

	for _, issue in ipairs(issues) do
		by_severity[issue.severity] = (by_severity[issue.severity] or 0) + 1
		by_category[issue.category] = (by_category[issue.category] or 0) + 1
	end

	local lines = {}
	table.insert(lines, string.format("Analysis complete: %d issues found", #issues))
	table.insert(lines, string.format("By severity: %d critical, %d high, %d medium, %d low", by_severity.critical, by_severity.high, by_severity.medium, by_severity.low))
	table.insert(lines, string.format("By category: %d correctness, %d security, %d performance, %d style", by_category.correctness, by_category.security, by_category.performance, by_category.style))
	table.insert(lines, string.format("Code stats: %d lines, %d functions, %d classes, complexity %d", stats.lines, stats.functions, stats.classes, stats.complexity))

	return table.concat(lines, "\n")
end

return Analyzer