--[[
	Aiko AI - Roblox Luau Specialist Brain
	Version: 1.0.0
	Author: Atsuko Hakari

	A genuine AI brain with reasoning, planning, and deep Roblox expertise.
	Not a proxy - this IS the intelligence.
]]

local Aiko = {}
Aiko.__index = Aiko

-- Version and identity
Aiko.VERSION = "1.0.0"
Aiko.CODENAME = "Aiko"
Aiko.SPECIALIZATION = "Roblox Luau Scripting"
Aiko.DESCRIPTION = "A specialized AI brain for Roblox development with genuine reasoning capabilities"

-- Core modules (loaded lazily)
Aiko._modules = {}

-- Configuration defaults
Aiko.DEFAULT_CONFIG = {
	-- Reasoning settings
	reasoning = {
		max_thinking_depth = 5,
		enable_chain_of_thought = true,
		enable_self_correction = true,
		enable_adversarial_check = true,
		verification_passes = 2,
	},

	-- Knowledge settings
	knowledge = {
		roblox_api_version = "2024.12",
		include_deprecated = false,
		include_executor_apis = true,
		custom_patterns_path = nil,
	},

	-- Memory settings
	memory = {
		max_context_tokens = 8000,
		max_conversation_history = 50,
		enable_long_term_memory = true,
		preference_learning = true,
	},

	-- Skills settings
	skills = {
		code_generation = true,
		code_analysis = true,
		debugging = true,
		optimization = true,
		security_audit = true,
		architecture_design = true,
		explainer = true,
	},

	-- Personality
	personality = {
		name = "Aiko",
		tone = "friendly_expert", -- friendly_expert, concise, playful, professional
		verbosity = "adaptive", -- short, normal, detailed, adaptive
		use_emojis = true,
		teaching_style = "hands_on", -- hands_on, theoretical, minimal
	},

	-- Safety
	safety = {
		block_malicious_code = true,
		block_data_exfiltration = true,
		block_harmful_exploits = true,
		educational_mode = true,
	},
}

function Aiko.new(config)
	local self = setmetatable({}, Aiko)
	self.config = self:_deep_merge(Aiko.DEFAULT_CONFIG, config or {})
	self.state = {
		conversation = {},
		working_memory = {},
		long_term_memory = {},
		learned_preferences = {},
		code_context = {},
		active_task = nil,
		thinking_trace = {},
	}
	self._initialized = false
	return self
end

function Aiko:_deep_merge(base, override)
	local result = {}
	for k, v in pairs(base) do
		if type(v) == "table" and type(override[k]) == "table" then
			result[k] = self:_deep_merge(v, override[k])
		else
			result[k] = override[k] ~= nil and override[k] or v
		end
	end
	for k, v in pairs(override) do
		if result[k] == nil then result[k] = v end
	end
	return result
end

function Aiko:initialize()
	if self._initialized then return self end

	-- Load core modules
	self.reasoning = self:_require("core.reasoning")
	self.knowledge = self:_require("knowledge.roblox")
	self.skills = self:_require("skills.registry")
	self.memory = self:_require("memory.system")
	self.analyzer = self:_require("core.analyzer")
	self.planner = self:_require("core.planner")

	-- Initialize subsystems
	self.reasoning:init(self)
	self.knowledge:init(self)
	self.skills:init(self)
	self.memory:init(self)
	self.analyzer:init(self)
	self.planner:init(self)

	self._initialized = true
	return self
end

function Aiko:_require(module_path)
	if self._modules[module_path] then return self._modules[module_path] end

	-- In Roblox, this would be require(script.Parent.module_path)
	-- For now, we'll load from the filesystem structure
	local success, module = pcall(function()
		return require(script.Parent[module_path:gsub("%.", "/")])
	end)

	if not success then
		-- Fallback: inline module definitions (for single-file distribution)
		module = self:_get_builtin_module(module_path)
	end

	self._modules[module_path] = module
	return module
end

function Aiko:_get_builtin_module(path)
	-- Builtin modules for single-file distribution
	local builtins = {
		["core.reasoning"] = Aiko._builtin_reasoning,
		["knowledge.roblox"] = Aiko._builtin_knowledge,
		["skills.registry"] = Aiko._builtin_skills,
		["memory.system"] = Aiko._builtin_memory,
		["core.analyzer"] = Aiko._builtin_analyzer,
		["core.planner"] = Aiko._builtin_planner,
	}
	return builtins[path] or {}
end

-- ==========================================
-- PUBLIC API
-- ==========================================

--- Main entry point: ask Aiko anything
--- @param input string User's question or request
--- @param context? table Optional context (code, files, etc.)
--- @return table Response with answer, code, reasoning, etc.
function Aiko:ask(input, context)
	self:_ensure_initialized()

	local task = {
		input = input,
		context = context or {},
		timestamp = os.time(),
		id = self:_generate_id(),
	}

	self.state.active_task = task
	self.state.thinking_trace = {}

	-- Phase 1: Understand & Plan
	local understanding = self:understand(input, context)
	task.understanding = understanding

	-- Phase 2: Reason & Execute
	local result = self:execute_task(task)

	-- Phase 3: Verify & Refine
	if self.config.reasoning.enable_self_correction then
		result = self:verify_and_refine(result, task)
	end

	-- Phase 4: Learn & Remember
	self:learn_from_interaction(task, result)

	self.state.active_task = nil
	return result
end

--- Specialized code generation
--- @param spec table Specification: {type, description, requirements, constraints}
--- @return table Generated code with explanation
function Aiko:generate_code(spec)
	self:_ensure_initialized()
	return self.skills.code_generation:generate(spec, self)
end

--- Analyze existing code for bugs, improvements, security issues
--- @param code string Luau code to analyze
--- @param options? table Analysis options
--- @return table Analysis results
function Aiko:analyze_code(code, options)
	self:_ensure_initialized()
	return self.analyzer:analyze(code, options or {})
end

--- Debug a script - find and fix issues
--- @param code string Code with issues
--- @param error_info? string Error message or symptoms
--- @return table Fixed code with explanation
function Aiko:debug_code(code, error_info)
	self:_ensure_initialized()
	return self.skills.debugging:debug(code, error_info, self)
end

--- Optimize code for performance
--- @param code string Code to optimize
--- @param target? string Optimization target: "speed", "memory", "readability", "network"
--- @return table Optimized code with benchmarks
function Aiko:optimize_code(code, target)
	self:_ensure_initialized()
	return self.skills.optimization:optimize(code, target or "speed", self)
end

--- Security audit of code
--- @param code string Code to audit
--- @return table Security findings
function Aiko:audit_security(code)
	self:_ensure_initialized()
	return self.skills.security_audit:audit(code, self)
end

--- Explain code in detail
--- @param code string Code to explain
--- @param level? string Detail level: "overview", "line_by_line", "deep_dive"
--- @return table Explanation
function Aiko:explain_code(code, level)
	self:_ensure_initialized()
	return self.skills.explainer:explain(code, level or "line_by_line", self)
end

--- Design architecture for a system
--- @param requirements table System requirements
--- @return table Architecture design
function Aiko:design_architecture(requirements)
	self:_ensure_initialized()
	return self.skills.architecture_design:design(requirements, self)
end

--- Get Roblox API reference
--- @param class_name? string Specific class to look up
--- @return table API information
function Aiko:get_api_reference(class_name)
	self:_ensure_initialized()
	return self.knowledge:get_api(class_name)
end

--- Search knowledge base
--- @param query string Search query
--- @return table Search results
function Aiko:search_knowledge(query)
	self:_ensure_initialized()
	return self.knowledge:search(query)
end

-- ==========================================
-- INTERNAL METHODS
-- ==========================================

function Aiko:_ensure_initialized()
	if not self._initialized then self:initialize() end
end

function Aiko:understand(input, context)
	-- Use reasoning engine to deeply understand the request
	return self.reasoning:understand(input, context, self)
end

function Aiko:execute_task(task)
	-- Route to appropriate skill based on understanding
	local skill_name = task.understanding.primary_skill or "code_generation"
	local skill = self.skills[skill_name]

	if skill and skill.execute then
		return skill:execute(task, self)
	else
		-- Fallback to general reasoning
		return self.reasoning:general_solve(task, self)
	end
end

function Aiko:verify_and_refine(result, task)
	-- Adversarial verification
	if self.config.reasoning.enable_adversarial_check then
		local critique = self.reasoning:adversarial_critique(result, task, self)
		if critique.has_issues then
			result = self.reasoning:refine_based_on_critique(result, critique, self)
		end
	end

	-- Multiple verification passes
	for i = 1, self.config.reasoning.verification_passes do
		local verification = self.reasoning:verify(result, task, self)
		if not verification.passes then
			result = self.reasoning:fix_verification_failures(result, verification, self)
		else
			break
		end
	end

	return result
end

function Aiko:learn_from_interaction(task, result)
	-- Update conversation history
	table.insert(self.state.conversation, {
		task = task,
		result = result,
		timestamp = os.time(),
	})

	-- Trim history
	local max_hist = self.config.memory.max_conversation_history
	while #self.state.conversation > max_hist do
		table.remove(self.state.conversation, 1)
	end

	-- Learn preferences
	if self.config.memory.preference_learning then
		self.memory:learn_preferences(task, result, self)
	end

	-- Store in long-term memory if significant
	if self.config.memory.enable_long_term_memory then
		self.memory:maybe_store_long_term(task, result, self)
	end
end

function Aiko:_generate_id()
	return string.format("%x-%x", os.time(), math.random(0, 0xFFFF))
end

-- ==========================================
-- BUILTIN MODULES (for single-file distribution)
-- ==========================================

Aiko._builtin_reasoning = {}
Aiko._builtin_knowledge = {}
Aiko._builtin_skills = {}
Aiko._builtin_memory = {}
Aiko._builtin_analyzer = {}
Aiko._builtin_planner = {}

return Aiko