local Reasoning = {}
Reasoning.__index = Reasoning

function Reasoning.new()
	return setmetatable({
		thinking_depth = 0,
		max_depth = 5,
		thinking_trace = {},
		patterns = {},
	}, Reasoning)
end

function Reasoning:init(aiko)
	self.aiko = aiko
	self.max_depth = aiko.config.reasoning.max_thinking_depth
	self.enable_cot = aiko.config.reasoning.enable_chain_of_thought
	self.enable_self_correction = aiko.config.reasoning.enable_self_correction
	self.enable_adversarial = aiko.config.reasoning.enable_adversarial_check
	self.verification_passes = aiko.config.reasoning.verification_passes
	self:load_thinking_patterns()
end

function Reasoning:load_thinking_patterns()
	self.patterns = {
		decompose = {
			name = "decompose",
			trigger = {"complex", "multiple", "system", "architecture", "design"},
			steps = {"identify_components", "define_interfaces", "plan_integration", "verify_consistency"}
		},
		debug = {
			name = "debug",
			trigger = {"error", "bug", "broken", "not working", "crash", "fail"},
			steps = {"reproduce", "isolate", "hypothesize", "test", "fix", "verify"}
		},
		optimize = {
			name = "optimize",
			trigger = {"slow", "lag", "performance", "optimize", "faster", "memory"},
			steps = {"profile", "identify_bottlenecks", "apply_patterns", "benchmark", "verify"}
		},
		secure = {
			name = "secure",
			trigger = {"security", "exploit", "vulnerability", "safe", "protect"},
			steps = {"threat_model", "identify_vectors", "apply_mitigations", "verify_defense"}
		},
		explain = {
			name = "explain",
			trigger = {"how", "why", "explain", "understand", "learn"},
			steps = {"overview", "detail_components", "show_relationships", "provide_examples"}
		},
		create = {
			name = "create",
			trigger = {"make", "create", "build", "script", "write", "generate"},
			steps = {"requirements", "design", "implement", "test", "document"}
		}
	}
end

function Reasoning:understand(input, context, aiko)
	local understanding = {
		raw_input = input,
		context = context,
		intent = nil,
		primary_skill = nil,
		complexity = "medium",
		requires_code = false,
		requires_analysis = false,
		requires_research = false,
		subtasks = [],
		constraints = [],
		entities = {},
		domain = "roblox_luau",
		confidence = 0,
	}

	understanding = self:classify_intent(input, understanding)
	understanding = self:extract_entities(input, understanding)
	understanding = self:assess_complexity(input, understanding)
	understanding = self:identify_skills(understanding)
	understanding = self:extract_constraints(input, understanding)

	if self.enable_cot then
		understanding.thinking = self:chain_of_thought(input, understanding, aiko)
	end

	return understanding
end

function Reasoning:classify_intent(input, understanding)
	local lower = string.lower(input)

	local intent_patterns = {
		code_generation = {"make", "create", "write", "generate", "build", "script", "give me"},
		debugging = {"fix", "debug", "error", "bug", "broken", "not working", "crash", "fail"},
		analysis = {"analyze", "review", "check", "look at", "examine", "audit"},
		optimization = {"optimize", "faster", "performance", "lag", "slow", "improve", "efficient"},
		security = {"secure", "security", "exploit", "vulnerability", "safe", "protect", "audit"},
		explanation = {"explain", "how", "why", "what", "understand", "teach", "learn"},
		architecture = {"design", "architecture", "structure", "system", "framework", "pattern"},
		research = {"find", "search", "lookup", "reference", "api", "documentation", "best practice"},
		conversation = {"hi", "hello", "hey", "chat", "talk", "thanks", "thank you"}
	}

	local scores = {}
	for intent, keywords in pairs(intent_patterns) do
		scores[intent] = 0
		for _, kw in ipairs(keywords) do
			if string.find(lower, kw, 1, true) then
				scores[intent] = scores[intent] + 1
			end
		end
	end

	local best_intent = "conversation"
	local best_score = 0
	for intent, score in pairs(scores) do
		if score > best_score then
			best_score = score
			best_intent = intent
		end
	end

	understanding.intent = best_intent
	understanding.confidence = math.min(best_score / 3, 1)
	understanding.requires_code = best_intent == "code_generation"
	understanding.requires_analysis = best_intent == "analysis" or best_intent == "security"
	understanding.requires_research = best_intent == "research"

	return understanding
end

function Reasoning:extract_entities(input, understanding)
	local entities = {}

	local class_pattern = "game:GetService%([\"'](%w+)[\"']%)"
	for match in string.gmatch(input, class_pattern) do
		table.insert(entities, {type = "roblox_service", name = match})
	end

	local class_pattern2 = "(%w+)%.new%("
	for match in string.gmatch(input, class_pattern2) do
		table.insert(entities, {type = "roblox_class", name = match})
	end

	local property_pattern = "%.(%w+)%s*="
	for match in string.gmatch(input, property_pattern) do
		table.insert(entities, {type = "property", name = match})
	end

	local function_pattern = "function%s+(%w+)"
	for match in string.gmatch(input, function_pattern) do
		table.insert(entities, {type = "function", name = match})
	end

	local variable_pattern = "local%s+(%w+)%s*="
	for match in string.gmatch(input, variable_pattern) do
		table.insert(entities, {type = "variable", name = match})
	end

	understanding.entities = entities
	return understanding
end

function Reasoning:assess_complexity(input, understanding)
	local complexity_indicators = {
		simple = {"simple", "basic", "quick", "small", "one", "single"},
		medium = {"system", "multiple", "several", "handler", "manager", "module"},
		complex = {"architecture", "framework", "engine", "complex", "advanced", "scalable", "enterprise", "full"}
	}

	local lower = string.lower(input)
	local scores = {simple = 0, medium = 0, complex = 0}

	for level, keywords in pairs(complexity_indicators) do
		for _, kw in ipairs(keywords) do
			if string.find(lower, kw, 1, true) then
				scores[level] = scores[level] + 1
			end
		end
	end

	local code_blocks = select(2, string.gsub(input, "```", "")) / 2
	if code_blocks > 0 then scores.medium = scores.medium + code_blocks end
	if code_blocks > 3 then scores.complex = scores.complex + 1 end

	local lines = select(2, string.gsub(input, "\n", ""))
	if lines > 50 then scores.complex = scores.complex + 1
	elseif lines > 20 then scores.medium = scores.medium + 1 end

	local max_level = "simple"
	local max_score = 0
	for level, score in pairs(scores) do
		if score > max_score then
			max_score = score
			max_level = level
		end
	end

	understanding.complexity = max_level
	return understanding
end

function Reasoning:identify_skills(understanding)
	local skill_map = {
		code_generation = "code_generation",
		debugging = "debugging",
		analysis = "code_analysis",
		optimization = "optimization",
		security = "security_audit",
		explanation = "explainer",
		architecture = "architecture_design",
		research = "knowledge_search",
		conversation = "general"
	}

	understanding.primary_skill = skill_map[understanding.intent] or "general"

	if understanding.intent == "code_generation" and understanding.complexity == "complex" then
		table.insert(understanding.subtasks, "architecture_design")
		table.insert(understanding.subtasks, "code_generation")
		table.insert(understanding.subtasks, "code_analysis")
	elseif understanding.intent == "debugging" then
		table.insert(understanding.subtasks, "code_analysis")
		table.insert(understanding.subtasks, "debugging")
	elseif understanding.intent == "optimization" then
		table.insert(understanding.subtasks, "code_analysis")
		table.insert(understanding.subtasks, "optimization")
	end

	return understanding
end

function Reasoning:extract_constraints(input, understanding)
	local constraints = {}
	local lower = string.lower(input)

	if string.find(lower, "local script") or string.find(lower, "localscript") then
		table.insert(constraints, "run_context:client")
	end
	if string.find(lower, "server script") or string.find(lower, "script") and not string.find(lower, "local") then
		table.insert(constraints, "run_context:server")
	end
	if string.find(lower, "module") or string.find(lower, "require") then
		table.insert(constraints, "type:module")
	end
	if string.find(lower, "ui") or string.find(lower, "gui") or string.find(lower, "interface") then
		table.insert(constraints, "domain:ui")
	end
	if string.find(lower, "network") or string.find(lower, "remote") or string.find(lower, "replicate") then
		table.insert(constraints, "domain:networking")
	end
	if string.find(lower, "data store") or string.find(lower, "datastore") or string.find(lower, "save") then
		table.insert(constraints, "domain:data_persistence")
	end
	if string.find(lower, "physics") or string.find(lower, "collision") or string.find(lower, "raycast") then
		table.insert(constraints, "domain:physics")
	end
	if string.find(lower, "animation") or string.find(lower, "tween") then
		table.insert(constraints, "domain:animation")
	end
	if string.find(lower, "secure") or string.find(lower, "exploit") or string.find(lower, "anti") then
		table.insert(constraints, "focus:security")
	end
	if string.find(lower, "perform") or string.find(lower, "optimiz") or string.find(lower, "lag") then
		table.insert(constraints, "focus:performance")
	end
	if string.find(lower, "clean") or string.find(lower, "readable") or string.find(lower, "maintain") then
		table.insert(constraints, "focus:readability")
	end
	if string.find(lower, "type") or string.find(lower, "strict") or string.find(lower, "luau") then
		table.insert(constraints, "style:typed")
	end
	if string.find(lower, "oop") or string.find(lower, "class") or string.find(lower, "metatable") then
		table.insert(constraints, "style:oop")
	end
	if string.find(lower, "functional") or string.find(lower, "immutable") then
		table.insert(constraints, "style:functional")
	end

	understanding.constraints = constraints
	return understanding
end

function Reasoning:chain_of_thought(input, understanding, aiko)
	local trace = {
		step = 0,
		thoughts = {},
		reasoning_path = {},
		alternatives_considered = {},
		final_confidence = 0,
	}

	local prompt = self:build_cot_prompt(input, understanding, aiko)
	trace.thoughts = self:simulate_thinking(prompt, understanding)
	trace.reasoning_path = self:extract_reasoning_path(trace.thoughts)
	trace.final_confidence = self:calculate_confidence(trace.thoughts)

	self.thinking_trace = trace
	return trace
end

function Reasoning:build_cot_prompt(input, understanding, aiko)
	local lines = {}
	table.insert(lines, "Task: " .. input)
	table.insert(lines, "Intent: " .. understanding.intent)
	table.insert(lines, "Complexity: " .. understanding.complexity)
	table.insert(lines, "Primary Skill: " .. understanding.primary_skill)
	table.insert(lines, "Constraints: " .. table.concat(understanding.constraints, ", "))
	table.insert(lines, "Entities: " .. self:entities_to_string(understanding.entities))
	table.insert(lines, "")
	table.insert(lines, "Think step by step:")
	table.insert(lines, "1. What is the core problem?")
	table.insert(lines, "2. What Roblox APIs are relevant?")
	table.insert(lines, "3. What patterns apply?")
	table.insert(lines, "4. What are potential issues?")
	table.insert(lines, "5. What is the best approach?")

	return table.concat(lines, "\n")
end

function Reasoning:entities_to_string(entities)
	local parts = {}
	for _, e in ipairs(entities) do
		table.insert(parts, e.type .. ":" .. e.name)
	end
	return table.concat(parts, ", ")
end

function Reasoning:simulate_thinking(prompt, understanding)
	local thoughts = {}

	table.insert(thoughts, {
		step = 1,
		type = "problem_analysis",
		content = "Core problem identified: " .. understanding.intent .. " in Roblox Luau context",
		confidence = 0.9
	})

	table.insert(thoughts, {
		step = 2,
		type = "api_relevance",
		content = "Relevant Roblox APIs: " .. self:identify_relevant_apis(understanding),
		confidence = 0.85
	})

	table.insert(thoughts, {
		step = 3,
		type = "pattern_matching",
		content = "Applicable patterns: " .. self:identify_patterns(understanding),
		confidence = 0.8
	})

	table.insert(thoughts, {
		step = 4,
		type = "risk_assessment",
		content = "Potential issues: " .. self:identify_risks(understanding),
		confidence = 0.75
	})

	table.insert(thoughts, {
		step = 5,
		type = "approach_selection",
		content = "Selected approach: " .. self:select_approach(understanding),
		confidence = 0.85
	})

	if understanding.complexity == "complex" then
		table.insert(thoughts, {
			step = 6,
			type = "decomposition",
			content = "Decomposed into subtasks: " .. table.concat(understanding.subtasks, ", "),
			confidence = 0.8
		})
	end

	return thoughts
end

function Reasoning:identify_relevant_apis(understanding)
	local apis = {}

	for _, entity in ipairs(understanding.entities) do
		if entity.type == "roblox_service" then table.insert(apis, entity.name) end
		if entity.type == "roblox_class" then table.insert(apis, entity.name) end
	end

	local intent_apis = {
		code_generation = {"Game", "Players", "Workspace", "RunService", "TweenService", "UserInputService"},
		debugging = {"LogService", "Script", "Debug"},
		optimization = {"RunService", "Stats", "Profiler"},
		security = {"Players", "HttpService", "DataStoreService"},
		ui = {"StarterGui", "PlayerGui", "GuiService", "TweenService"},
		networking = {"ReplicatedStorage", "RemoteEvent", "RemoteFunction", "HttpService"},
		data_persistence = {"DataStoreService", "Players"},
		physics = {"Workspace", "RaycastParams", "CollisionGroup"},
		animation = {"TweenService", "Animation", "Animator"},
	}

	for _, api in ipairs(intent_apis[understanding.intent] or {}) do
		table.insert(apis, api)
	end

	local seen = {}
	local unique = {}
	for _, api in ipairs(apis) do
		if not seen[api] then
			seen[api] = true
			table.insert(unique, api)
		end
	end

	return table.concat(unique, ", ")
end

function Reasoning:identify_patterns(understanding)
	local patterns = {}

	local pattern_map = {
		code_generation = {"Singleton", "Module", "Event-driven", "State machine", "Observer"},
		debugging = {"Error handling", "Logging", "Assertions", "Defensive coding"},
		optimization = {"Object pooling", "Caching", "Lazy loading", "Batching", "Debouncing"},
		security = {"Validation", "Sanitization", "Rate limiting", "Authority", "Encryption"},
		ui = {"Component", "State management", "Data binding", "MVC"},
		networking = {"Client-server", "Prediction", "Reconciliation", "Serialization"},
		data_persistence = {"Cache-aside", "Write-through", "Event sourcing"},
		physics = {"Fixed timestep", "Interpolation", "Broad phase", "Narrow phase"},
		animation = {"Keyframe", "Blending", "State machine", "Procedural"},
		architecture = {"Dependency injection", "Factory", "Builder", "Facade", "Mediator"},
	}

	for _, p in ipairs(pattern_map[understanding.intent] or {}) do
		table.insert(patterns, p)
	end

	for _, constraint in ipairs(understanding.constraints) do
		if string.find(constraint, "style:") then
			local style = string.sub(constraint, 7)
			if style == "oop" then table.insert(patterns, "OOP/Metatables")
			elseif style == "functional" then table.insert(patterns, "Functional")
			elseif style == "typed" then table.insert(patterns, "Type-safe Luau") end
		end
		if string.find(constraint, "focus:") then
			local focus = string.sub(constraint, 7)
			if focus == "security" then table.insert(patterns, "Security-first")
			elseif focus == "performance" then table.insert(patterns, "Performance-oriented")
			elseif focus == "readability" then table.insert(patterns, "Clean code") end
		end
	end

	return table.concat(patterns, ", ")
end

function Reasoning:identify_risks(understanding)
	local risks = {}

	if understanding.intent == "code_generation" then
		table.insert(risks, "API misuse")
		table.insert(risks, "Memory leaks")
		table.insert(risks, "Race conditions")
	end
	if understanding.intent == "debugging" then
		table.insert(risks, "Incomplete fix")
		table.insert(risks, "Regression")
	end
	if understanding.intent == "optimization" then
		table.insert(risks, "Premature optimization")
		table.insert(risks, "Readability loss")
		table.insert(risks, "Correctness regression")
	end
	if understanding.intent == "security" then
		table.insert(risks, "False sense of security")
		table.insert(risks, "Bypass vectors")
	end

	for _, constraint in ipairs(understanding.constraints) do
		if constraint == "run_context:client" then table.insert(risks, "Client-side trust") end
		if constraint == "domain:networking" then table.insert(risks, "Exploit surface") end
		if constraint == "domain:data_persistence" then table.insert(risks, "Data loss") end
	end

	return table.concat(risks, ", ")
end

function Reasoning:select_approach(understanding)
	local approaches = {
		code_generation = "Generate typed, modular, documented Luau with error handling",
		debugging = "Analyze error, trace execution, identify root cause, apply minimal fix",
		analysis = "Static analysis, pattern detection, best practice verification",
		optimization = "Profile first, identify bottlenecks, apply targeted optimizations, verify",
		security = "Threat model, identify vectors, apply defense-in-depth, verify",
		explanation = "Overview, then detail with examples, relate to Roblox concepts",
		architecture = "Requirements -> Components -> Interfaces -> Data flow -> Implementation plan",
		research = "Query knowledge base, synthesize, cite sources",
		conversation = "Friendly, helpful, offer relevant assistance",
	}

	return approaches[understanding.intent] or approaches.conversation
end

function Reasoning:extract_reasoning_path(thoughts)
	local path = {}
	for _, t in ipairs(thoughts) do
		table.insert(path, t.type .. ": " .. t.content)
	end
	return path
end

function Reasoning:calculate_confidence(thoughts)
	local sum = 0
	for _, t in ipairs(thoughts) do
		sum = sum + t.confidence
	end
	return sum / #thoughts
end

function Reasoning:general_solve(task, aiko)
	local understanding = task.understanding
	local result = {
		success = true,
		answer = "",
		code = nil,
		explanation = "",
		reasoning = self.thinking_trace,
		verification = nil,
		metadata = {
			intent = understanding.intent,
			complexity = understanding.complexity,
			skill_used = understanding.primary_skill,
		}
	}

	if understanding.intent == "conversation" then
		result.answer = self:generate_conversation_response(task.input, aiko)
	elseif understanding.intent == "research" then
		local knowledge = aiko.knowledge:search(task.input)
		result.answer = self:synthesize_research(knowledge, task.input)
		result.metadata.sources = knowledge
	else
		result.answer = "I'll help you with that. Let me apply the appropriate skill."
		result.code = "-- Skill execution needed"
	end

	return result
end

function Reasoning:generate_conversation_response(input, aiko)
	local personality = aiko.config.personality
	local responses = {
		greeting = {"Hey! I'm Aiko, your Roblox Luau specialist. What are we building today?", "Hi there! Ready to write some Luau?", "Hello! Aiko here. What script are we working on?"},
		thanks = {"Anytime! Happy scripting!", "You got it! Let me know if you need anything else.", "My pleasure! Keep building awesome things."},
		help = {"I can help with: writing scripts, debugging, optimizing, security audits, architecture design, explaining code, and Roblox API questions. What do you need?", "Just ask! I specialize in Roblox Luau - scripts, systems, patterns, performance, security."},
		default = {"Interesting! Tell me more about what you're working on.", "I'm listening. What's the goal?", "Sounds like a fun project. What do you need help with?"}
	}

	local lower = string.lower(input)
	if string.find(lower, "hi") or string.find(lower, "hello") or string.find(lower, "hey") then
		return responses.greeting[math.random(#responses.greeting)]
	end
	if string.find(lower, "thank") then
		return responses.thanks[math.random(#responses.thanks)]
	end
	if string.find(lower, "help") or string.find(lower, "what can") then
		return responses.help[math.random(#responses.help)]
	end

	return responses.default[math.random(#responses.default)]
end

function Reasoning:synthesize_research(knowledge, query)
	if not knowledge or #knowledge == 0 then
		return "I couldn't find specific information on that. Try rephrasing or ask about a specific Roblox API."
	end

	local lines = {"Here's what I found:"}
	for i, k in ipairs(knowledge) do
		table.insert(lines, i .. ". " .. k.title .. ": " .. k.summary)
		if k.code_example then
			table.insert(lines, "```lua\n" .. k.code_example .. "\n```")
		end
	end
	return table.concat(lines, "\n")
end

function Reasoning:adversarial_critique(result, task, aiko)
	local critique = {
		has_issues = false,
		issues = {},
		severity = "none",
		suggestions = {},
	}

	if result.code then
		local analysis = aiko.analyzer:analyze(result.code, {security = true, performance = true, correctness = true})

		for _, issue in ipairs(analysis.issues or {}) do
			if issue.severity == "critical" or issue.severity == "high" then
				critique.has_issues = true
				table.insert(critique.issues, issue)
				critique.severity = issue.severity
			end
		end

		if not self:checks_requirements(result, task) then
			critique.has_issues = true
			table.insert(critique.issues, {
				type = "requirement_mismatch",
				severity = "high",
				message = "Generated code may not meet all requirements",
			})
		end

		if not self:checks_best_practices(result.code) then
			table.insert(critique.suggestions, "Consider applying Luau best practices")
		end
	end

	if result.answer and string.len(result.answer) < 50 and task.understanding.complexity ~= "simple" then
		table.insert(critique.suggestions, "Response may be too brief for complexity")
	end

	return critique
end

function Reasoning:checks_requirements(result, task)
	local understanding = task.understanding
	local code = result.code or ""

	for _, constraint in ipairs(understanding.constraints) do
		if constraint == "run_context:client" and not string.find(code, "LocalPlayer") and not string.find(code, "PlayerGui") then
			return false
		end
		if constraint == "style:typed" and not string.find(code, "::") and not string.find(code, "type ") then
			return false
		end
		if constraint == "style:oop" and not string.find(code, "setmetatable") and not string.find(code, "__index") then
			return false
		end
		if constraint == "focus:security" and not string.find(code, "Validate") and not string.find(code, "check") then
			return false
		end
	end

	return true
end

function Reasoning:checks_best_practices(code)
	local checks = {
		has_error_handling = string.find(code, "pcall") or string.find(code, "xpcall") or string.find(code, "assert"),
		uses_task = string.find(code, "task%.") ~= nil,
		uses_game_getservice = string.find(code, "GetService") ~= nil,
		no_wait = not string.find(code, "wait%(") or string.find(code, "task.wait"),
		no_spawn = not string.find(code, "spawn%(") or string.find(code, "task.spawn"),
		has_types = string.find(code, "::") or string.find(code, "type "),
	}

	local passed = 0
	for _, v in pairs(checks) do if v then passed = passed + 1 end end
	return passed >= 4
end

function Reasoning:refine_based_on_critique(result, critique, aiko)
	local refined_code = result.code

	for _, issue in ipairs(critique.issues) do
		if issue.type == "requirement_mismatch" then
			refined_code = aiko.skills.code_generation:fix_requirements(refined_code, task.understanding, aiko)
		elseif issue.type == "security" then
			refined_code = aiko.skills.security_audit:harden(refined_code, aiko)
		elseif issue.type == "performance" then
			refined_code = aiko.skills.optimization:optimize(refined_code, "speed", aiko).code
		end
	end

	result.code = refined_code
	result.refined = true
	result.critique_addressed = critique.issues

	return result
end

function Reasoning:verify(result, task, aiko)
	local verification = {
		passes = true,
		checks = {},
		failures = {},
	}

	if result.code then
		local syntax_ok = self:verify_syntax(result.code)
		table.insert(verification.checks, {name = "syntax", passes = syntax_ok})
		if not syntax_ok then
			verification.passes = false
			table.insert(verification.failures, "Syntax error in generated code")
		end

		local types_ok = self:verify_types(result.code)
		table.insert(verification.checks, {name = "type_consistency", passes = types_ok})

		local api_ok = self:verify_api_usage(result.code, aiko)
		table.insert(verification.checks, {name = "api_correctness", passes = api_ok})
		if not api_ok then
			verification.passes = false
			table.insert(verification.failures, "Potential API misuse")
		end

		local pattern_ok = self:verify_patterns(result.code, task.understanding)
		table.insert(verification.checks, {name = "pattern_adherence", passes = pattern_ok})

		local req_ok = self:checks_requirements(result, task)
		table.insert(verification.checks, {name = "requirements", passes = req_ok})
		if not req_ok then
			verification.passes = false
			table.insert(verification.failures, "Requirements not met")
		end
	end

	return verification
end

function Reasoning:verify_syntax(code)
	local success = pcall(function()
		loadstring(code)
	end)
	return success
end

function Reasoning:verify_types(code)
	if not string.find(code, "::") and not string.find(code, "type ") then
		return true
	end

	local issues = 0
	local lines = string.split(code, "\n")
	for _, line in ipairs(lines) do
		if string.find(line, "::") then
			local before, after = string.match(line, "(.+)::(.+)")
			if before and after then
				before = string.gsub(before, "%s+$", "")
				after = string.gsub(after, "^%s+", "")
				if before == "" or after == "" then
					issues = issues + 1
				end
			end
		end
	end
	return issues == 0
end

function Reasoning:verify_api_usage(code, aiko)
	local knowledge = aiko.knowledge
	local suspicious = {
		"wait%(",
		"spawn%(",
		"delay%(",
		"Game%.",
		"Workspace%.",
		"Players%.",
		"math%.randomseed",
		"os%.time",
		"loadstring",
		"getfenv",
		"setfenv",
	}

	for _, pattern in ipairs(suspicious) do
		if string.find(code, pattern) then
			return false
		end
	end

	return true
end

function Reasoning:verify_patterns(code, understanding)
	for _, constraint in ipairs(understanding.constraints) do
		if constraint == "style:typed" then
			if not string.find(code, "::") and not string.find(code, "type ") then
				return false
			end
		end
		if constraint == "style:oop" then
			if not string.find(code, "setmetatable") and not string.find(code, "__index") then
				return false
			end
		end
		if constraint == "focus:performance" then
			if string.find(code, "wait%(") or string.find(code, "spawn%(") then
				return false
			end
		end
	end
	return true
end

function Reasoning:fix_verification_failures(result, verification, aiko)
	for _, failure in ipairs(verification.failures) do
		if string.find(failure, "Syntax") then
			result.code = aiko.skills.code_generation:fix_syntax(result.code, aiko)
		elseif string.find(failure, "API") then
			result.code = aiko.skills.code_generation:fix_api_usage(result.code, aiko)
		elseif string.find(failure, "Requirements") then
			result.code = aiko.skills.code_generation:fix_requirements(result.code, task.understanding, aiko)
		end
	end
	result.verification = verification
	return result
end

return Reasoning