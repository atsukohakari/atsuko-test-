local Aiko = {}
Aiko.__index = Aiko

local Reasoning = require(script.core.reasoning)
local Knowledge = require(script.knowledge.roblox)
local Skills = require(script.skills.registry)
local Memory = require(script.memory.system)
local Analyzer = require(script.core.analyzer)
local Planner = require(script.core.planner)

Aiko.VERSION = "1.0.0"
Aiko.CODENAME = "Aiko"
Aiko.SPECIALIZATION = "Roblox Luau Scripting"

Aiko.DEFAULT_CONFIG = {
	reasoning = {
		max_thinking_depth = 5,
		enable_chain_of_thought = true,
		enable_self_correction = true,
		enable_adversarial_check = true,
		verification_passes = 2,
	},
	knowledge = {
		roblox_api_version = "2024.12",
		include_deprecated = false,
		include_executor_apis = true,
		custom_patterns_path = nil,
	},
	memory = {
		max_context_tokens = 8000,
		max_conversation_history = 50,
		enable_long_term_memory = true,
		preference_learning = true,
	},
	skills = {
		code_generation = true,
		code_analysis = true,
		debugging = true,
		optimization = true,
		security_audit = true,
		architecture_design = true,
		explainer = true,
	},
	personality = {
		name = "Aiko",
		tone = "friendly_expert",
		verbosity = "adaptive",
		use_emojis = true,
		teaching_style = "hands_on",
	},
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
	self.reasoning = Reasoning.new()
	self.knowledge = Knowledge.new()
	self.skills = Skills.new()
	self.memory = Memory.new()
	self.analyzer = Analyzer.new()
	self.planner = Planner.new()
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

	self.reasoning:init(self)
	self.knowledge:init(self)
	self.skills:init(self)
	self.memory:init(self)
	self.analyzer:init(self)
	self.planner:init(self)

	self._initialized = true
	return self
end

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

	local understanding = self.reasoning:understand(input, context, self)
	task.understanding = understanding

	local plan = self.planner:create_plan(understanding.primary_skill, understanding, context)
	task.plan = plan

	local executed_plan = self.planner:execute_plan(plan, self)
	task.executed_plan = executed_plan

	local result = self:_extract_result(executed_plan, understanding)

	if self.config.reasoning.enable_self_correction then
		result = self.reasoning:verify_and_refine(result, task)
	end

	self.memory:learn_from_interaction(task, result)

	self.state.active_task = nil
	return result
end

function Aiko:_extract_result(plan, understanding)
	if plan.status == "completed" then
		local last_step = plan.steps[#plan.steps]
		if last_step.result and last_step.result.generated then
			return last_step.result.generated
		end
		if last_step.result and last_step.result.fix then
			return last_step.result.fix
		end
		if last_step.result and last_step.result.optimized then
			return last_step.result.optimized
		end
		if last_step.result and last_step.result.vulnerabilities then
			return {
				success = true,
				findings = last_step.result.vulnerabilities,
				summary = "Security audit complete",
			}
		end
		if last_step.result and last_step.result.spec then
			return {
				success = true,
				design = last_step.result.spec,
				summary = "Architecture design complete",
			}
		end
		if last_step.result and last_step.result.concepts then
			return {
				success = true,
				explanation = last_step.result,
				summary = "Code explanation complete",
			}
		end
	end

	return {
		success = plan.status == "completed",
		answer = plan.status == "completed" and "Task completed" or "Task failed: " .. (plan.steps[#plan.steps].error or "Unknown error"),
		plan = plan,
	}
end

function Aiko:generate_code(spec)
	self:_ensure_initialized()
	return self.skills.code_generation:generate(spec, self)
end

function Aiko:analyze_code(code, options)
	self:_ensure_initialized()
	return self.analyzer:analyze(code, options or {})
end

function Aiko:debug_code(code, error_info)
	self:_ensure_initialized()
	return self.skills.debugging:debug(code, error_info, self)
end

function Aiko:optimize_code(code, target)
	self:_ensure_initialized()
	return self.skills.optimization:optimize(code, target or "speed", self)
end

function Aiko:audit_security(code)
	self:_ensure_initialized()
	return self.skills.security_audit:audit(code, self)
end

function Aiko:design_architecture(requirements)
	self:_ensure_initialized()
	return self.skills.architecture_design:design(requirements, self)
end

function Aiko:explain_code(code, level)
	self:_ensure_initialized()
	return self.skills.explainer:explain(code, level or "line_by_line", self)
end

function Aiko:get_api_reference(class_name)
	self:_ensure_initialized()
	return self.knowledge:get_api(class_name)
end

function Aiko:search_knowledge(query)
	self:_ensure_initialized()
	return self.knowledge:search(query)
end

function Aiko:get_pattern(name)
	self:_ensure_initialized()
	return self.knowledge:get_pattern(name)
end

function Aiko:get_best_practice(category)
	self:_ensure_initialized()
	return self.knowledge:get_best_practice(category)
end

function Aiko:_ensure_initialized()
	if not self._initialized then self:initialize() end
end

function Aiko:_generate_id()
	return string.format("%x-%x", os.time(), math.random(0, 0xFFFF))
end

function Aiko:export_state()
	return {
		conversation = self.state.conversation,
		preferences = self.memory:get_preferences(),
		long_term_memory = self.memory.long_term,
		config = self.config,
	}
end

function Aiko:import_state(data)
	if data.conversation then self.state.conversation = data.conversation end
	if data.preferences then self.memory.preferences = data.preferences end
	if data.long_term_memory then self.memory.long_term = data.long_term_memory end
	if data.config then self.config = self:_deep_merge(self.config, data.config) end
end

return Aiko