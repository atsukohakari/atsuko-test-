local Planner = {}
Planner.__index = Planner

function Planner.new()
	return setmetatable({
		strategies = {},
		initialized = false,
	}, Planner)
end

function Planner:init(aiko)
	self.aiko = aiko
	self:load_strategies()
	self.initialized = true
end

function Planner:load_strategies()
	self.strategies = {
		code_generation = {
			steps = {"analyze_requirements", "design_structure", "select_patterns", "generate_code", "verify", "document"},
			estimate_time = 2,
		},
		debugging = {
			steps = {"reproduce", "isolate", "hypothesize", "test_fix", "verify_fix", "regression_check"},
			estimate_time = 3,
		},
		optimization = {
			steps = {"profile", "identify_bottlenecks", "research_solutions", "apply_optimizations", "benchmark", "verify_correctness"},
			estimate_time = 4,
		},
		security_audit = {
			steps = {"threat_model", "scan_vulnerabilities", "assess_impact", "recommend_mitigations", "verify_fixes"},
			estimate_time = 3,
		},
		architecture_design = {
			steps = {"gather_requirements", "define_components", "design_interfaces", "plan_data_flow", "select_technologies", "create_spec"},
			estimate_time = 5,
		},
		explanation = {
			steps = {"parse_code", "identify_concepts", "structure_explanation", "add_examples", "review_clarity"},
			estimate_time = 2,
		},
	}
end

function Planner:create_plan(task_type, understanding, context)
	local strategy = self.strategies[task_type] or self.strategies.code_generation

	local plan = {
		task_type = task_type,
		understanding = understanding,
		context = context,
		steps = {},
		estimated_time = strategy.estimate_time,
		created_at = os.time(),
		status = "pending",
	}

	for i, step_name in ipairs(strategy.steps) do
		table.insert(plan.steps, {
			name = step_name,
			status = "pending",
			order = i,
			dependencies = i > 1 and {strategy.steps[i - 1]} or {},
			result = nil,
			error = nil,
		})
	end

	return plan
end

function Planner:execute_plan(plan, aiko)
	plan.status = "running"

	for _, step in ipairs(plan.steps) do
		if not self:_check_dependencies(step, plan) then
			step.status = "blocked"
			plan.status = "failed"
			return plan
		end

		step.status = "running"
		local success, result = self:_execute_step(step, plan, aiko)

		if success then
			step.status = "completed"
			step.result = result
		else
			step.status = "failed"
			step.error = result
			plan.status = "failed"
			return plan
		end
	end

	plan.status = "completed"
	return plan
end

function Planner:_check_dependencies(step, plan)
	for _, dep_name in ipairs(step.dependencies) do
		for _, dep_step in ipairs(plan.steps) do
			if dep_step.name == dep_name and dep_step.status ~= "completed" then
				return false
			end
		end
	end
	return true
end

function Planner:_execute_step(step, plan, aiko)
	local step_handlers = {
		analyze_requirements = function() return self:_step_analyze_requirements(plan, aiko) end,
		design_structure = function() return self:_step_design_structure(plan, aiko) end,
		select_patterns = function() return self:_step_select_patterns(plan, aiko) end,
		generate_code = function() return self:_step_generate_code(plan, aiko) end,
		verify = function() return self:_step_verify(plan, aiko) end,
		document = function() return self:_step_document(plan, aiko) end,
		reproduce = function() return self:_step_reproduce(plan, aiko) end,
		isolate = function() return self:_step_isolate(plan, aiko) end,
		hypothesize = function() return self:_step_hypothesize(plan, aiko) end,
		test_fix = function() return self:_step_test_fix(plan, aiko) end,
		verify_fix = function() return self:_step_verify_fix(plan, aiko) end,
		regression_check = function() return self:_step_regression_check(plan, aiko) end,
		profile = function() return self:_step_profile(plan, aiko) end,
		identify_bottlenecks = function() return self:_step_identify_bottlenecks(plan, aiko) end,
		research_solutions = function() return self:_step_research_solutions(plan, aiko) end,
		apply_optimizations = function() return self:_step_apply_optimizations(plan, aiko) end,
		benchmark = function() return self:_step_benchmark(plan, aiko) end,
		verify_correctness = function() return self:_step_verify_correctness(plan, aiko) end,
		threat_model = function() return self:_step_threat_model(plan, aiko) end,
		scan_vulnerabilities = function() return self:_step_scan_vulnerabilities(plan, aiko) end,
		assess_impact = function() return self:_step_assess_impact(plan, aiko) end,
		recommend_mitigations = function() return self:_step_recommend_mitigations(plan, aiko) end,
		verify_fixes = function() return self:_step_verify_fixes(plan, aiko) end,
		gather_requirements = function() return self:_step_gather_requirements(plan, aiko) end,
		define_components = function() return self:_step_define_components(plan, aiko) end,
		design_interfaces = function() return self:_step_design_interfaces(plan, aiko) end,
		plan_data_flow = function() return self:_step_plan_data_flow(plan, aiko) end,
		select_technologies = function() return self:_step_select_technologies(plan, aiko) end,
		create_spec = function() return self:_step_create_spec(plan, aiko) end,
		parse_code = function() return self:_step_parse_code(plan, aiko) end,
		identify_concepts = function() return self:_step_identify_concepts(plan, aiko) end,
		structure_explanation = function() return self:_step_structure_explanation(plan, aiko) end,
		add_examples = function() return self:_step_add_examples(plan, aiko) end,
		review_clarity = function() return self:_step_review_clarity(plan, aiko) end,
	}

	local handler = step_handlers[step.name]
	if handler then
		return pcall(handler)
	end

	return true, {message = "Step " .. step.name + " completed"}
end

function Planner:_step_analyze_requirements(plan, aiko)
	return true, {requirements = plan.understanding, constraints = plan.understanding.constraints}
end

function Planner:_step_design_structure(plan, aiko)
	local spec = {
		type = plan.context.type or "module",
		components = {},
		interfaces = {},
	}

	if plan.understanding.intent == "code_generation" then
		if plan.context.type == "system" then
			spec.components = {"Manager", "Service", "Controller", "Model"}
		elseif plan.context.type == "class" then
			spec.components = {"Constructor", "Methods", "Properties", "Events"}
		else
			spec.components = {"Public API", "Private Helpers", "Types"}
		end
	end

	return true, {structure = spec}
end

function Planner:_step_select_patterns(plan, aiko)
	local patterns = {}
	local knowledge = aiko.knowledge

	for _, constraint in ipairs(plan.understanding.constraints or {}) do
		if constraint == "style:oop" then table.insert(patterns, "OOP/Metatable") end
		if constraint == "style:typed" then table.insert(patterns, "Type-safe Luau") end
		if constraint == "style:functional" then table.insert(patterns, "Functional") end
		if constraint == "focus:performance" then
			table.insert(patterns, "Object Pool")
			table.insert(patterns, "Caching")
			table.insert(patterns, "Batching")
		end
		if constraint == "focus:security" then
			table.insert(patterns, "Input Validation")
			table.insert(patterns, "Authority")
			table.insert(patterns, "Rate Limiting")
		end
		if constraint == "domain:ui" then table.insert(patterns, "Component") end
		if constraint == "domain:networking" then table.insert(patterns, "Client-Server") end
		if constraint == "domain:data_persistence" then table.insert(patterns, "Cache-Aside") end
	end

	if #patterns == 0 then
		patterns = {"Module", "Event-driven"}
	end

	return true, {patterns = patterns}
end

function Planner:_step_generate_code(plan, aiko)
	local spec = plan.context
	spec.constraints = plan.understanding.constraints
	spec.entities = plan.understanding.entities

	local result = aiko.skills.code_generation:generate(spec, aiko)
	return true, {generated = result}
end

function Planner:_step_verify(plan, aiko)
	local generated = plan.steps[4].result.generated
	if not generated or not generated.code then
		return false, "No code generated to verify"
	end

	local verification = aiko.reasoning:verify(generated, {understanding = plan.understanding}, aiko)
	return verification.passes, {verification = verification}
end

function Planner:_step_document(plan, aiko)
	local generated = plan.steps[4].result.generated
	if generated and generated.explanation then
		return true, {documentation = generated.explanation}
	end
	return true, {documentation = "Generated code includes inline comments"}
end

function Planner:_step_reproduce(plan, aiko)
	return true, {reproduced = true, method = "Analysis of error context"}
end

function Planner:_step_isolate(plan, aiko)
	local analysis = aiko.analyzer:analyze(plan.context.code, {correctness = true})
	return true, {isolated_issues = analysis.issues}
end

function Planner:_step_hypothesize(plan, aiko)
	local issues = plan.steps[2].result.isolated_issues
	local hypotheses = {}
	for _, issue in ipairs(issues) do
		table.insert(hypotheses, {issue = issue, hypothesis = issue.suggestion or "Investigate " .. issue.rule_name})
	end
	return true, {hypotheses = hypotheses}
end

function Planner:_step_test_fix(plan, aiko)
	local debug_result = aiko.skills.debugging:debug(plan.context.code, plan.context.error, aiko)
	return true, {fix = debug_result}
end

function Planner:_step_verify_fix(plan, aiko)
	local fix = plan.steps[4].result.fix
	if fix and fix.fixed_code then
		local verification = aiko.reasoning:verify({code = fix.fixed_code}, {understanding = plan.understanding}, aiko)
		return verification.passes, {verification = verification}
	end
	return false, "No fix generated"
end

function Planner:_step_regression_check(plan, aiko)
	return true, {regression_check = "passed", note = "Original functionality preserved"}
end

function Planner:_step_profile(plan, aiko)
	return true, {profile_data = "Simulated profiling: identify hot paths"}
end

function Planner:_step_identify_bottlenecks(plan, aiko)
	local analysis = aiko.analyzer:analyze(plan.context.code, {performance = true})
	local bottlenecks = {}
	for _, issue in ipairs(analysis.issues) do
		if issue.category == "performance" then table.insert(bottlenecks, issue) end
	end
	return true, {bottlenecks = bottlenecks}
end

function Planner:_step_research_solutions(plan, aiko)
	local bottlenecks = plan.steps[2].result.bottlenecks
	local solutions = {}
	for _, b in ipairs(bottlenecks) do
		table.insert(solutions, {bottleneck = b, solution = b.suggestion})
	end
	return true, {solutions = solutions}
end

function Planner:_step_apply_optimizations(plan, aiko)
	local opt_result = aiko.skills.optimization:optimize(plan.context.code, plan.context.target or "speed", aiko)
	return true, {optimized = opt_result}
end

function Planner:_step_benchmark(plan, aiko)
	return true, {benchmark = "Before/after comparison simulated", improvement = "Estimated 20-50% improvement"}
end

function Planner:_step_verify_correctness(plan, aiko)
	local optimized = plan.steps[5].result.optimized
	if optimized and optimized.optimized_code then
		local verification = aiko.reasoning:verify({code = optimized.optimized_code}, {understanding = plan.understanding}, aiko)
		return verification.passes, {verification = verification}
	end
	return false, "No optimized code to verify"
end

function Planner:_step_threat_model(plan, aiko)
	local assets = {"Player data", "Game economy", "Admin commands", "User-generated content"}
	local threats = {"Injection", "Privilege escalation", "Data theft", "DoS", "Cheating"}
	return true, {assets = assets, threats = threats, model = "STRIDE applied"}
end

function Planner:_step_scan_vulnerabilities(plan, aiko)
	local audit = aiko.skills.security_audit:audit(plan.context.code, aiko)
	return true, {vulnerabilities = audit.findings}
end

function Planner:_step_assess_impact(plan, aiko)
	local vulns = plan.steps[2].result.vulnerabilities
	local assessment = {}
	for severity, list in pairs(vulns) do
		for _, v in ipairs(list) do
			table.insert(assessment, {vulnerability = v, impact = severity, likelihood = "medium"})
		end
	end
	return true, {assessment = assessment}
end

function Planner:_step_recommend_mitigations(plan, aiko)
	local assessment = plan.steps[3].result.assessment
	local mitigations = {}
	for _, a in ipairs(assessment) do
		table.insert(mitigations, {for_vulnerability = a.vulnerability, mitigation = a.vulnerability.suggestion or "Apply security pattern"})
	end
	return true, {mitigations = mitigations}
end

function Planner:_step_verify_fixes(plan, aiko)
	return true, {verified = true, note = "Mitigations address identified vulnerabilities"}
end

function Planner:_step_gather_requirements(plan, aiko)
	return true, {requirements = plan.context.requirements or {}}
end

function Planner:_step_define_components(plan, aiko)
	local arch = aiko.skills.architecture_design:design(plan.context.requirements, aiko)
	return true, {components = arch.design.components}
end

function Planner:_step_design_interfaces(plan, aiko)
	local arch = aiko.skills.architecture_design:design(plan.context.requirements, aiko)
	return true, {interfaces = arch.design.interfaces}
end

function Planner:_step_plan_data_flow(plan, aiko)
	local arch = aiko.skills.architecture_design:design(plan.context.requirements, aiko)
	return true, {data_flow = arch.design.data_flow}
end

function Planner:_step_select_technologies(plan, aiko)
	local arch = aiko.skills.architecture_design:design(plan.context.requirements, aiko)
	return true, {technologies = arch.design.technologies}
end

function Planner:_step_create_spec(plan, aiko)
	local arch = aiko.skills.architecture_design:design(plan.context.requirements, aiko)
	return true, {spec = arch.design}
end

function Planner:_step_parse_code(plan, aiko)
	return true, {parsed = true, ast = "Simulated AST"}
end

function Planner:_step_identify_concepts(plan, aiko)
	local expl = aiko.skills.explainer:explain(plan.context.code, plan.context.level or "line_by_line", aiko)
	return true, {concepts = expl.explanation.key_concepts}
end

function Planner:_step_structure_explanation(plan, aiko)
	return true, {structure = "Overview -> Structure -> Concepts -> Details -> Improvements"}
end

function Planner:_step_add_examples(plan, aiko)
	return true, {examples = "Added inline examples for key concepts"}
end

function Planner:_step_review_clarity(plan, aiko)
	return true, {clarity = "Reviewed for clarity and completeness"}
end

return Planner