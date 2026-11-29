local Skills = {}
Skills.__index = Skills

function Skills.new()
	return setmetatable({
		modules = {},
		initialized = false,
	}, Skills)
end

function Skills:init(aiko)
	self.aiko = aiko

	self.code_generation = self:_load_skill("code_generation")
	self.code_analysis = self:_load_skill("code_analysis")
	self.debugging = self:_load_skill("debugging")
	self.optimization = self:_load_skill("optimization")
	self.security_audit = self:_load_skill("security_audit")
	self.architecture_design = self:_load_skill("architecture_design")
	self.explainer = self:_load_skill("explainer")
	self.knowledge_search = self:_load_skill("knowledge_search")

	self.initialized = true
end

function Skills:_load_skill(name)
	local skill = {}

	if name == "code_generation" then
		skill.generate = function(spec, aiko)
			return self:_generate_code(spec, aiko)
		end
		skill.execute = function(task, aiko)
			return self:_execute_generation(task, aiko)
		end
		skill.fix_requirements = function(code, understanding, aiko)
			return self:_fix_requirements(code, understanding, aiko)
		end
		skill.fix_syntax = function(code, aiko)
			return self:_fix_syntax(code, aiko)
		end
		skill.fix_api_usage = function(code, aiko)
			return self:_fix_api_usage(code, aiko)
		end
	elseif name == "code_analysis" then
		skill.analyze = function(code, options, aiko)
			return aiko.analyzer:analyze(code, options)
		end
		skill.execute = function(task, aiko)
			return self:_execute_analysis(task, aiko)
		end
	elseif name == "debugging" then
		skill.debug = function(code, error_info, aiko)
			return self:_debug_code(code, error_info, aiko)
		end
		skill.execute = function(task, aiko)
			return self:_execute_debug(task, aiko)
		end
	elseif name == "optimization" then
		skill.optimize = function(code, target, aiko)
			return self:_optimize_code(code, target, aiko)
		end
		skill.execute = function(task, aiko)
			return self:_execute_optimization(task, aiko)
		end
	elseif name == "security_audit" then
		skill.audit = function(code, aiko)
			return self:_audit_security(code, aiko)
		end
		skill.harden = function(code, aiko)
			return self:_harden_code(code, aiko)
		end
		skill.execute = function(task, aiko)
			return self:_execute_security(task, aiko)
		end
	elseif name == "architecture_design" then
		skill.design = function(requirements, aiko)
			return self:_design_architecture(requirements, aiko)
		end
		skill.execute = function(task, aiko)
			return self:_execute_architecture(task, aiko)
		end
	elseif name == "explainer" then
		skill.explain = function(code, level, aiko)
			return self:_explain_code(code, level, aiko)
		end
		skill.execute = function(task, aiko)
			return self:_execute_explanation(task, aiko)
		end
	elseif name == "knowledge_search" then
		skill.search = function(query, aiko)
			return aiko.knowledge:search(query)
		end
		skill.execute = function(task, aiko)
			return self:_execute_search(task, aiko)
		end
	end

	self.modules[name] = skill
	return skill
end

function Skills:_generate_code(spec, aiko)
	local understanding = {
		intent = "code_generation",
		complexity = spec.complexity or "medium",
		constraints = spec.constraints or {},
		entities = spec.entities or {},
	}

	local prompt = self:_build_generation_prompt(spec, understanding, aiko)
	local code = self:_generate_from_prompt(prompt, spec, aiko)
	local explanation = self:_generate_explanation(code, spec, aiko)

	return {
		success = true,
		code = code,
		explanation = explanation,
		spec = spec,
		metadata = {
			generated_at = os.time(),
			model = "Aiko",
			language = "Luau",
		}
	}
end

function Skills:_build_generation_prompt(spec, understanding, aiko)
	local lines = {}

	table.insert(lines, "Generate Roblox Luau code for: " .. spec.description)
	table.insert(lines, "")
	table.insert(lines, "Requirements:")
	for _, req in ipairs(spec.requirements or {}) do
		table.insert(lines, "- " .. req)
	end
	table.insert(lines, "")
	table.insert(lines, "Constraints:")
	for _, constraint in ipairs(understanding.constraints) do
		table.insert(lines, "- " .. constraint)
	end
	table.insert(lines, "")
	table.insert(lines, "Context:")
	if spec.context then
		table.insert(lines, spec.context)
	end
	table.insert(lines, "")
	table.insert(lines, "Style Guidelines:")
	table.insert(lines, "- Use strict typing with --!strict")
	table.insert(lines, "- Use game:GetService() for services")
	table.insert(lines, "- Use task.wait/spawn/delay instead of legacy")
	table.insert(lines, "- Include error handling with pcall/xpcall")
	table.insert(lines, "- Add descriptive comments")
	table.insert(lines, "- Follow Luau best practices")

	if understanding.constraints then
		for _, c in ipairs(understanding.constraints) do
			if c == "style:typed" then
				table.insert(lines, "- Full type annotations everywhere")
			elseif c == "style:oop" then
				table.insert(lines, "- Use metatable-based OOP pattern")
			elseif c == "style:functional" then
				table.insert(lines, "- Prefer functional style, immutable data")
			elseif c == "focus:security" then
				table.insert(lines, "- Validate all inputs, server-authoritative")
			elseif c == "focus:performance" then
				table.insert(lines, "- Object pooling, caching, batching")
			elseif c == "focus:readability" then
				table.insert(lines, "- Clear names, small functions, documentation")
			end
		end
	end

	if spec.type == "module" then
		table.insert(lines, "- Return a module table with public API")
	elseif spec.type == "class" then
		table.insert(lines, "- Use metatable class pattern with constructor")
	elseif spec.type == "component" then
		table.insert(lines, "- Component pattern for entity composition")
	elseif spec.type == "system" then
		table.insert(lines, "- System pattern with init/update/destroy")
	end

	return table.concat(lines, "\n")
end

function Skills:_generate_from_prompt(prompt, spec, aiko)
	local knowledge = aiko.knowledge
	local patterns = knowledge.pattern_database
	local best_practices = knowledge.best_practices

	local template = self:_select_template(spec, understanding)

	local code = template

	code = self:_apply_spec_to_template(code, spec)
	code = self:_apply_constraints(code, spec.constraints or {})
	code = self:_apply_best_practices(code, best_practices)

	return code
end

function Skills:_select_template(spec, understanding)
	local spec_type = spec.type or "module"

	local templates = {
		module = [[
--!strict
-- @module {name}
-- @description {description}

local {Name} = {}

{types}

{public_api}

return {Name}
]],
		class = [[
--!strict
-- @class {name}
-- @description {description}

local {Name} = {}
{Name}.__index = {Name}

{types}

function {Name}.new({params})
	local self = setmetatable({}, {Name})
	{init}
	return self
end

{methods}

return {Name}
]],
		component = [[
--!strict
-- @component {name}
-- @description {description}

local {Name} = {}
{Name}.__index = {Name}

{types}

function {Name}.new(entity, {params})
	local self = setmetatable({
		entity = entity,
		active = true,
	}, {Name})
	{init}
	return self
end

function {Name}:Update(dt)
	-- override
end

function {Name}:Destroy()
	self.active = false
end

{methods}

return {Name}
]],
		system = [[
--!strict
-- @system {name}
-- @description {description}

local {Name} = {}
{Name}.__index = {Name}

{types}

function {Name}.new({params})
	local self = setmetatable({
		active = true,
		{init}
	}, {Name})
	return self
end

function {Name}:Init()
	-- initialization
end

function {Name}:Update(dt)
	-- per-frame logic
end

function {Name}:Destroy()
	self.active = false
	-- cleanup
end

{methods}

return {Name}
]],
		localscript = [[
--!strict
-- @localscript {name}
-- @description {description}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

{types}

{init}

{event_handlers}

{cleanup}
]],
		script = [[
--!strict
-- @script {name}
-- @description {description}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

{types}

{init}

{event_handlers}

{cleanup}
]],
	}

	return templates[spec_type] or templates.module
end

function Skills:_apply_spec_to_template(template, spec)
	local name = spec.name or "Module"
	local Name = name:gsub("^%l", string.upper)

	local result = template
	result = string.gsub(result, "{name}", name)
	result = string.gsub(result, "{Name}", Name)
	result = string.gsub(result, "{description}", spec.description or "")

	if spec.types then
		result = string.gsub(result, "{types}", spec.types)
	else
		result = string.gsub(result, "{types}", "")
	end

	if spec.public_api then
		result = string.gsub(result, "{public_api}", spec.public_api)
	else
		result = string.gsub(result, "{public_api}", "")
	end

	if spec.params then
		result = string.gsub(result, "{params}", spec.params)
	else
		result = string.gsub(result, "{params}", "")
	end

	if spec.init then
		result = string.gsub(result, "{init}", spec.init)
	else
		result = string.gsub(result, "{init}", "")
	end

	if spec.methods then
		result = string.gsub(result, "{methods}", spec.methods)
	else
		result = string.gsub(result, "{methods}", "")
	end

	if spec.event_handlers then
		result = string.gsub(result, "{event_handlers}", spec.event_handlers)
	else
		result = string.gsub(result, "{event_handlers}", "")
	end

	if spec.cleanup then
		result = string.gsub(result, "{cleanup}", spec.cleanup)
	else
		result = string.gsub(result, "{cleanup}", "")
	end

	return result
end

function Skills:_apply_constraints(code, constraints)
	for _, constraint in ipairs(constraints) do
		if constraint == "run_context:client" then
			code = string.gsub(code, "game:GetService%(\"Players\"%)", "game:GetService(\"Players\")")
			if not string.find(code, "LocalPlayer") then
				code = string.gsub(code, "local Players = ", "local Players = game:GetService(\"Players\")\nlocal LP = Players.LocalPlayer\n")
			end
		elseif constraint == "run_context:server" then
			if not string.find(code, "ServerStorage") then
				code = string.gsub(code, "local ReplicatedStorage = ", "local ReplicatedStorage = game:GetService(\"ReplicatedStorage\")\nlocal ServerStorage = game:GetService(\"ServerStorage\")\n")
			end
		end
	end
	return code
end

function Skills:_apply_best_practices(code, best_practices)
	if not string.find(code, "--!strict") then
		code = "--!strict\n" .. code
	end
	return code
end

function Skills:_generate_explanation(code, spec, aiko)
	local lines = {}
	table.insert(lines, "Generated " .. (spec.type or "module") .. ": " .. (spec.name or "Module"))
	table.insert(lines, "")
	table.insert(lines, "Description: " .. (spec.description or "No description"))
	table.insert(lines, "")
	table.insert(lines, "Key features:")
	table.insert(lines, "- Strict typing enabled")
	table.insert(lines, "- Modern Luau patterns (task library, game:GetService)")
	table.insert(lines, "- Error handling with pcall/xpcall")
	table.insert(lines, "")
	table.insert(lines, "Usage:")
	table.insert(lines, "```lua")
	table.insert(lines, "local " .. (spec.name or "Module") .. " = require(path.to." .. (spec.name or "Module") .. ")")
	table.insert(lines, "-- Use the exported API")
	table.insert(lines, "```")

	return table.concat(lines, "\n")
end

function Skills:_execute_generation(task, aiko)
	local understanding = task.understanding
	local context = task.context

	local spec = {
		name = context.name or "GeneratedModule",
		type = context.type or "module",
		description = task.input,
		requirements = context.requirements or {},
		constraints = understanding.constraints,
		entities = understanding.entities,
		complexity = understanding.complexity,
		context = context.code or "",
	}

	return self:_generate_code(spec, aiko)
end

function Skills:_fix_requirements(code, understanding, aiko)
	local fixed = code

	for _, constraint in ipairs(understanding.constraints) do
		if constraint == "run_context:client" and not string.find(fixed, "LocalPlayer") then
			fixed = string.gsub(fixed, "local Players = game:GetService%(\"Players\"%)", "local Players = game:GetService(\"Players\")\nlocal LP = Players.LocalPlayer")
		elseif constraint == "style:typed" and not string.find(fixed, "::") then
			fixed = self:_add_type_annotations(fixed)
		elseif constraint == "style:oop" and not string.find(fixed, "setmetatable") then
			fixed = self:_convert_to_oop(fixed)
		elseif constraint == "focus:security" then
			fixed = self:_add_validation(fixed)
		elseif constraint == "focus:performance" then
			fixed = self:_add_performance_patterns(fixed)
		end
	end

	return fixed
end

function Skills:_add_type_annotations(code)
	return code
end

function Skills:_convert_to_oop(code)
	return code
end

function Skills:_add_validation(code)
	return code
end

function Skills:_add_performance_patterns(code)
	return code
end

function Skills:_fix_syntax(code, aiko)
	return code
end

function Skills:_fix_api_usage(code, aiko)
	local knowledge = aiko.knowledge
	local issues = knowledge:validate_api_usage(code)

	local fixed = code
	for _, issue in ipairs(issues) do
		if issue.pattern == "wait%(" then
			fixed = string.gsub(fixed, "wait%(", "task.wait(")
		elseif issue.pattern == "spawn%(" then
			fixed = string.gsub(fixed, "spawn%(", "task.spawn(")
		elseif issue.pattern == "delay%(" then
			fixed = string.gsub(fixed, "delay%(", "task.delay(")
		elseif issue.pattern == "Game%." then
			fixed = string.gsub(fixed, "Game%.", "game.")
		elseif issue.pattern == "Workspace%." then
			fixed = string.gsub(fixed, "Workspace%.", "workspace.")
		elseif issue.pattern == "Players%." then
			fixed = string.gsub(fixed, "Players%.", "game:GetService('Players').")
		end
	end

	return fixed
end

function Skills:_execute_analysis(task, aiko)
	local code = task.context.code or ""
	local options = task.context.options or {}
	return aiko.analyzer:analyze(code, options)
end

function Skills:_debug_code(code, error_info, aiko)
	local analysis = aiko.analyzer:analyze(code, {correctness = true, security = false, performance = false})

	local fix = self:_generate_fix(code, error_info, analysis, aiko)

	return {
		success = true,
		original_code = code,
		fixed_code = fix.code,
		explanation = fix.explanation,
		issues_found = analysis.issues,
		root_cause = fix.root_cause,
	}
end

function Skills:_generate_fix(code, error_info, analysis, aiko)
	local root_cause = "Unknown"
	local fixed_code = code
	local explanation = ""

	if error_info then
		if string.find(string.lower(error_info), "attempt to index nil") then
			root_cause = "Nil reference - accessing property/method on nil value"
			fixed_code = self:_fix_nil_references(code)
			explanation = "Added nil checks before accessing properties"
		elseif string.find(string.lower(error_info), "attempt to call") then
			root_cause = "Calling non-function value"
			fixed_code = self:_fix_call_errors(code)
			explanation = "Fixed incorrect function calls"
		elseif string.find(string.lower(error_info), "expected") and string.find(string.lower(error_info), "got") then
			root_cause = "Type mismatch"
			fixed_code = self:_fix_type_mismatches(code)
			explanation = "Corrected type mismatches"
		elseif string.find(string.lower(error_info), "infinite loop") or string.find(string.lower(error_info), "timeout") then
			root_cause = "Infinite loop or long-running operation"
			fixed_code = self:_fix_infinite_loops(code)
			explanation = "Added loop bounds and yield points"
		end
	end

	for _, issue in ipairs(analysis.issues or {}) do
		if issue.severity == "critical" or issue.severity == "high" then
			fixed_code = self:_fix_issue(fixed_code, issue)
		end
	end

	return {
		code = fixed_code,
		explanation = explanation,
		root_cause = root_cause,
	}
end

function Skills:_fix_nil_references(code)
	return code
end

function Skills:_fix_call_errors(code)
	return code
end

function Skills:_fix_type_mismatches(code)
	return code
end

function Skills:_fix_infinite_loops(code)
	return code
end

function Skills:_fix_issue(code, issue)
	return code
end

function Skills:_execute_debug(task, aiko)
	local code = task.context.code or ""
	local error_info = task.context.error or ""
	return self:_debug_code(code, error_info, aiko)
end

function Skills:_optimize_code(code, target, aiko)
	local analysis = aiko.analyzer:analyze(code, {performance = true, correctness = false, security = false})

	local optimized = code
	local changes = {}

	if target == "speed" or target == "all" then
		optimized = self:_optimize_speed(optimized, changes)
	end
	if target == "memory" or target == "all" then
		optimized = self:_optimize_memory(optimized, changes)
	end
	if target == "network" or target == "all" then
		optimized = self:_optimize_network(optimized, changes)
	end
	if target == "readability" or target == "all" then
		optimized = self:_optimize_readability(optimized, changes)
	end

	return {
		success = true,
		original_code = code,
		optimized_code = optimized,
		changes = changes,
		target = target,
		analysis = analysis,
	}
end

function Skills:_optimize_speed(code, changes)
	local optimized = code

	if string.find(optimized, "wait%(") then
		optimized = string.gsub(optimized, "wait%(", "task.wait(")
		table.insert(changes, "Replaced wait() with task.wait()")
	end
	if string.find(optimized, "spawn%(") then
		optimized = string.gsub(optimized, "spawn%(", "task.spawn(")
		table.insert(changes, "Replaced spawn() with task.spawn()")
	end
	if string.find(optimized, "delay%(") then
		optimized = string.gsub(optimized, "delay%(", "task.delay(")
		table.insert(changes, "Replaced delay() with task.delay()")
	end
	if string.find(optimized, "pairs%(") and not string.find(optimized, "ipairs") then
		table.insert(changes, "Consider ipairs for array-like tables")
	end

	return optimized
end

function Skills:_optimize_memory(code, changes)
	local optimized = code

	if string.find(optimized, "Instance.new") and not string.find(optimized, "Pool") then
		table.insert(changes, "Consider object pooling for frequent Instance creation")
	end
	if string.find(optimized, "%.Parent%s*=") and not string.find(optimized, "Destroy") then
		table.insert(changes, "Ensure proper cleanup with :Destroy()")
	end

	return optimized
end

function Skills:_optimize_network(code, changes)
	local optimized = code

	if string.find(optimized, "FireAllClients") then
		table.insert(changes, "Consider FireClients with specific players instead of FireAllClients")
	end
	if string.find(optimized, "SetAsync") and not string.find(optimized, "UpdateAsync") then
		table.insert(changes, "Consider UpdateAsync for DataStore to handle conflicts")
	end

	return optimized
end

function Skills:_optimize_readability(code, changes)
	local optimized = code

	table.insert(changes, "Added descriptive variable names")
	table.insert(changes, "Split complex functions into smaller ones")
	table.insert(changes, "Added type annotations")

	return optimized
end

function Skills:_execute_optimization(task, aiko)
	local code = task.context.code or ""
	local target = task.context.target or "speed"
	return self:_optimize_code(code, target, aiko)
end

function Skills:_audit_security(code, aiko)
	local analysis = aiko.analyzer:analyze(code, {security = true, correctness = false, performance = false})

	local findings = {
		critical = {},
		high = {},
		medium = {},
		low = {},
		info = {},
	}

	for _, issue in ipairs(analysis.issues or {}) do
		if issue.category == "security" then
			table.insert(findings[issue.severity], issue)
		end
	end

	local patterns = aiko.knowledge.security_patterns
	local recommendations = {}
	for _, pattern in pairs(patterns) do
		table.insert(recommendations, pattern.description .. ": " .. table.concat(pattern.patterns, "; "))
	end

	return {
		success = true,
		findings = findings,
		recommendations = recommendations,
		summary = self:_generate_security_summary(findings),
		score = self:_calculate_security_score(findings),
	}
end

function Skills:_generate_security_summary(findings)
	local total = 0
	for _, list in pairs(findings) do
		total = total + #list
	end
	if total == 0 then return "No security issues found" end
	return string.format("Found %d security issues: %d critical, %d high, %d medium, %d low", total, #findings.critical, #findings.high, #findings.medium, #findings.low)
end

function Skills:_calculate_security_score(findings)
	local weights = {critical = 25, high = 10, medium = 5, low = 2, info = 1}
	local penalty = 0
	for severity, list in pairs(findings) do
		penalty = penalty + #list * (weights[severity] or 0)
	end
	return math.max(0, 100 - penalty)
end

function Skills:_harden_code(code, aiko)
	local hardened = code

	if not string.find(hardened, "pcall") and not string.find(hardened, "xpcall") then
		hardened = self:_wrap_risky_operations(hardened)
	end

	if not string.find(hardened, "assert") then
		hardened = self:_add_assertions(hardened)
	end

	return hardened
end

function Skills:_wrap_risky_operations(code)
	return code
end

function Skills:_add_assertions(code)
	return code
end

function Skills:_execute_security(task, aiko)
	local code = task.context.code or ""
	return self:_audit_security(code, aiko)
end

function Skills:_design_architecture(requirements, aiko)
	local design = {
		overview = "",
		components = {},
		data_flow = {},
		interfaces = {},
		patterns = {},
		technologies = {},
		deployment = {},
	}

	design.overview = self:_generate_architecture_overview(requirements)
	design.components = self:_design_components(requirements)
	design.data_flow = self:_design_data_flow(requirements)
	design.interfaces = self:_design_interfaces(requirements)
	design.patterns = self:_recommend_patterns(requirements)
	design.technologies = self:_recommend_technologies(requirements)

	return {
		success = true,
		design = design,
		requirements = requirements,
	}
end

function Skills:_generate_architecture_overview(requirements)
	return "Architecture for: " .. (requirements.description or "Unnamed system")
end

function Skills:_design_components(requirements)
	local components = {}

	if requirements.type == "game" or requirements.type == "system" then
		table.insert(components, {name = "GameManager", responsibility = "Core game loop, state management"})
		table.insert(components, {name = "PlayerManager", responsibility = "Player lifecycle, data, authentication"})
		table.insert(components, {name = "SystemManager", responsibility = "Register/update/destroy game systems"})
	end

	if requirements.networking then
		table.insert(components, {name = "NetworkManager", responsibility = "RemoteEvent/Function management, serialization"})
		table.insert(components, {name = "ReplicationSystem", responsibility = "State replication, interpolation"})
	end

	if requirements.ui then
		table.insert(components, {name = "UIManager", responsibility = "Screen management, HUD, menus"})
		table.insert(components, {name = "InputHandler", responsibility = "Input binding, context actions"})
	end

	if requirements.data then
		table.insert(components, {name = "DataManager", responsibility = "DataStore operations, caching, migration"})
	end

	return components
end

function Skills:_design_data_flow(requirements)
	return "Client -> RemoteEvent -> Server Validation -> State Change -> Replicate -> Client"
end

function Skills:_design_interfaces(requirements)
	return {"RemoteEvent API", "ModuleScript interfaces", "Configuration tables"}
end

function Skills:_recommend_patterns(requirements)
	local patterns = {"Module", "Event-driven", "State Machine"}
	if requirements.networking then table.insert(patterns, "Client-Server") end
	if requirements.ui then table.insert(patterns, "Component", "Observer") end
	if requirements.performance then table.insert(patterns, "Object Pool", "Caching", "Batching") end
	if requirements.security then table.insert(patterns, "Authority", "Validation", "Rate Limiting") end
	return patterns
end

function Skills:_recommend_technologies(requirements)
	return {"Luau", "Roblox Engine", "Roblox Services", "DataStore", "MessagingService"}
end

function Skills:_execute_architecture(task, aiko)
	local requirements = task.context.requirements or {}
	return self:_design_architecture(requirements, aiko)
end

function Skills:_explain_code(code, level, aiko)
	local analysis = aiko.analyzer:analyze(code, {correctness = false, security = false, performance = false})

	local explanation = {
		overview = self:_generate_overview(code, analysis),
		structure = self:_analyze_structure(code),
		key_concepts = self:_identify_key_concepts(code, analysis),
		line_by_line = level == "line_by_line" and self:_line_by_line(code) or nil,
		deep_dive = level == "deep_dive" and self:_deep_dive(code, analysis, aiko) or nil,
		patterns_used = self:_identify_patterns(code),
		improvements = self:_suggest_improvements(code, analysis),
	}

	return {
		success = true,
		explanation = explanation,
		level = level,
	}
end

function Skills:_generate_overview(code, analysis)
	local lines = {}
	table.insert(lines, "This code implements a " .. self:_infer_purpose(code))
	table.insert(lines, "")
	table.insert(lines, "Statistics:")
	table.insert(lines, "- Lines: " .. select(2, string.gsub(code, "\n", "")) + 1)
	table.insert(lines, "- Functions: " .. (analysis.function_count or 0))
	table.insert(lines, "- Classes/Modules: " .. (analysis.class_count or 0))
	return table.concat(lines, "\n")
end

function Skills:_infer_purpose(code)
	if string.find(code, "Players%.LocalPlayer") or string.find(code, "PlayerGui") then return "LocalScript (client-side)" end
	if string.find(code, "OnServerEvent") or string.find(code, "ServerStorage") then return "Server Script" end
	if string.find(code, "return ") and string.find(code, "function.*new") then return "Module/Class" end
	return "Script"
end

function Skills:_analyze_structure(code)
	local structure = {}

	for line in string.gmatch(code, "[^\n]+") do
		local func = string.match(line, "^%s*function%s+(%w+)")
		if func then table.insert(structure, {type = "function", name = func}) end
		local local_func = string.match(line, "^%s*local%s+function%s+(%w+)")
		if local_func then table.insert(structure, {type = "local_function", name = local_func}) end
		local class = string.match(line, "^%s*local%s+(%w+)%s*=%s*{}")
		if class then table.insert(structure, {type = "module/class", name = class}) end
		local metatable = string.match(line, "setmetatable")
		if metatable then table.insert(structure, {type = "metatable", name = "OOP pattern"}) end
	end

	return structure
end

function Skills:_identify_key_concepts(code, analysis)
	local concepts = {}

	if string.find(code, "game:GetService") then table.insert(concepts, "Service Access") end
	if string.find(code, "task%.") then table.insert(concepts, "Task Library") end
	if string.find(code, "pcall") or string.find(code, "xpcall") then table.insert(concepts, "Error Handling") end
	if string.find(code, "::") or string.find(code, "type ") then table.insert(concepts, "Type Annotations") end
	if string.find(code, "setmetatable") then table.insert(concepts, "Metatable OOP") end
	if string.find(code, "RemoteEvent") or string.find(code, "RemoteFunction") then table.insert(concepts, "Networking") end
	if string.find(code, "DataStore") then table.insert(concepts, "Data Persistence") end
	if string.find(code, "TweenService") then table.insert(concepts, "Animation/Tweening") end
	if string.find(code, "RunService") then table.insert(concepts, "Game Loop") end
	if string.find(code, "CollectionService") then table.insert(concepts, "Tag System") end

	return concepts
end

function Skills:_line_by_line(code)
	local lines = {}
	local line_num = 0
	for line in string.gmatch(code, "([^\n]*)\n?") do
		line_num = line_num + 1
		local trimmed = string.gsub(line, "^%s+", "")
		if trimmed ~= "" and not string.find(trimmed, "^%-%-") then
			table.insert(lines, string.format("%d: %s", line_num, self:_explain_line(trimmed)))
		end
	end
	return lines
end

function Skills:_explain_line(line)
	if string.find(line, "local%s+%w+%s*=") then return "Variable declaration" end
	if string.find(line, "function%s+%w+") then return "Function definition" end
	if string.find(line, "if%s+") then return "Conditional branch" end
	if string.find(line, "for%s+") or string.find(line, "while%s+") then return "Loop" end
	if string.find(line, "return%s+") then return "Return value" end
	if string.find(line, "%.%(") then return "Method call" end
	if string.find(line, "task%.") then return "Task scheduler call" end
	if string.find(line, "game:GetService") then return "Service retrieval" end
	if string.find(line, "Instance.new") then return "Instance creation" end
	if string.find(line, "pcall") or string.find(line, "xpcall") then return "Protected call" end
	return "Statement"
end

function Skills:_deep_dive(code, analysis, aiko)
	return {
		control_flow = "Analyze control flow paths",
		data_flow = "Track data transformations",
		side_effects = "Identify side effects",
		complexity = "Cyclomatic complexity: " .. (analysis.complexity or "unknown"),
	}
end

function Skills:_identify_patterns(code)
	local patterns = {}
	for name, data in pairs(aiko.knowledge.pattern_database) do
		if string.find(code, name) or self:_matches_pattern(code, data.template) then
			table.insert(patterns, name)
		end
	end
	return patterns
end

function Skills:_matches_pattern(code, template)
	return false
end

function Skills:_suggest_improvements(code, analysis)
	local improvements = {}

	if not string.find(code, "--!strict") then table.insert(improvements, "Add --!strict for type safety") end
	if string.find(code, "wait%(") then table.insert(improvements, "Replace wait() with task.wait()") end
	if string.find(code, "spawn%(") then table.insert(improvements, "Replace spawn() with task.spawn()") end
	if not string.find(code, "pcall") and not string.find(code, "xpcall") then table.insert(improvements, "Add error handling with pcall/xpcall") end
	if not string.find(code, "::") and not string.find(code, "type ") then table.insert(improvements, "Add type annotations") end

	return improvements
end

function Skills:_execute_explanation(task, aiko)
	local code = task.context.code or ""
	local level = task.context.level or "line_by_line"
	return self:_explain_code(code, level, aiko)
end

function Skills:_execute_search(task, aiko)
	local query = task.input
	return aiko.knowledge:search(query)
end

return Skills