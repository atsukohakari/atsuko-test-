local Aiko = require(script.Parent.Aiko)

local function run_tests()
	local passed = 0
	local failed = 0

	local function test(name, fn)
		local ok, err = pcall(fn)
		if ok then
			print("✓ " .. name)
			passed = passed + 1
		else
			print("✗ " .. name .. ": " .. tostring(err))
			failed = failed + 1
		end
	end

	local function assert_equal(a, b, msg)
		if a ~= b then error((msg or "Assertion failed") .. ": expected " .. tostring(b) .. ", got " .. tostring(a)) end
	end

	local function assert_true(v, msg)
		if not v then error(msg or "Expected true") end
	end

	local function assert_false(v, msg)
		if v then error(msg or "Expected false") end
	end

	print("Running Aiko AI Tests...")
	print("")

	test("Aiko initialization", function()
		local aiko = Aiko.new()
		aiko:initialize()
		assert_true(aiko._initialized)
	end)

	test("Configuration merging", function()
		local aiko = Aiko.new({
			reasoning = {max_thinking_depth = 10},
			personality = {name = "TestBot"},
		})
		assert_equal(aiko.config.reasoning.max_thinking_depth, 10)
		assert_equal(aiko.config.reasoning.enable_chain_of_thought, true)
		assert_equal(aiko.config.personality.name, "TestBot")
		assert_equal(aiko.config.personality.tone, "friendly_expert")
	end)

	test("Reasoning - intent classification", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local u1 = aiko.reasoning:understand("make a fly script", {})
		assert_equal(u1.intent, "code_generation")

		local u2 = aiko.reasoning:understand("fix this error: attempt to index nil", {})
		assert_equal(u2.intent, "debugging")

		local u3 = aiko.reasoning:understand("optimize this loop for performance", {})
		assert_equal(u3.intent, "optimization")

		local u4 = aiko.reasoning:understand("audit this for security issues", {})
		assert_equal(u4.intent, "security")
	end)

	test("Reasoning - constraint extraction", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local u = aiko.reasoning:understand("make a local script with typed luau for UI", {})
		assert_true(#u.constraints > 0)
		local has_client = false
		local has_typed = false
		local has_ui = false
		for _, c in ipairs(u.constraints) do
			if c == "run_context:client" then has_client = true end
			if c == "style:typed" then has_typed = true end
			if c == "domain:ui" then has_ui = true end
		end
		assert_true(has_client)
		assert_true(has_typed)
		assert_true(has_ui)
	end)

	test("Reasoning - complexity assessment", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local u1 = aiko.reasoning:understand("simple hello world", {})
		assert_equal(u1.complexity, "simple")

		local u2 = aiko.reasoning:understand("create a full game framework with networking, UI, data persistence, and admin systems", {})
		assert_equal(u2.complexity, "complex")
	end)

	test("Reasoning - entity extraction", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local u = aiko.reasoning:understand("use game:GetService('Players') and TweenService to animate a Part", {})
		local has_players = false
		local has_tween = false
		local has_part = false
		for _, e in ipairs(u.entities) do
			if e.name == "Players" then has_players = true end
			if e.name == "TweenService" then has_tween = true end
			if e.name == "Part" then has_part = true end
		end
		assert_true(has_players)
		assert_true(has_tween)
		assert_true(has_part)
	end)

	test("Knowledge - service database", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local players = aiko.knowledge:get_api("Players")
		assert_true(players ~= nil)
		assert_equal(players.type, "Service")
		assert_true(#players.data.methods > 0)
		assert_true(#players.data.events > 0)
	end)

	test("Knowledge - class database", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local part = aiko.knowledge:get_api("Part")
		assert_true(part ~= nil)
		assert_equal(part.type, "Class")
		assert_equal(part.data.superclass, "BasePart")
	end)

	test("Knowledge - pattern database", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local singleton = aiko.knowledge:get_pattern("Singleton")
		assert_true(singleton ~= nil)
		assert_true(#singleton.template > 0)
		assert_true(#singleton.use_cases > 0)
	end)

	test("Knowledge - best practices", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local type_safety = aiko.knowledge:get_best_practice("Type Safety")
		assert_true(type_safety ~= nil)
		assert_true(#type_safety.rules > 0)
		assert_true(type_safety.examples.good ~= nil)
	end)

	test("Knowledge - search", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local results = aiko.knowledge:search("datastore")
		assert_true(#results > 0)
		local found = false
		for _, r in ipairs(results) do
			if r.title == "DataStoreService" then found = true end
		end
		assert_true(found)
	end)

	test("Analyzer - detects deprecated wait", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
wait(1)
print("done")
]]
		local result = aiko.analyzer:analyze(code, {correctness = true})
		assert_true(#result.issues > 0)
		local found = false
		for _, issue in ipairs(result.issues) do
			if issue.rule_id == "deprecated_wait" then found = true end
		end
		assert_true(found)
	end)

	test("Analyzer - detects loadstring", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
loadstring("print('hi')")()
]]
		local result = aiko.analyzer:analyze(code, {security = true})
		assert_true(#result.issues > 0)
		local found = false
		for _, issue in ipairs(result.issues) do
			if issue.rule_id == "loadstring_usage" then found = true end
		end
		assert_true(found)
	end)

	test("Analyzer - detects instance in loop", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
for i = 1, 100 do
	local p = Instance.new("Part")
	p.Parent = workspace
end
]]
		local result = aiko.analyzer:analyze(code, {performance = true})
		assert_true(#result.issues > 0)
		local found = false
		for _, issue in ipairs(result.issues) do
			if issue.rule_id == "instance_in_loop" then found = true end
		end
		assert_true(found)
	end)

	test("Skills - code generation", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local spec = {
			name = "TestModule",
			type = "module",
			description = "A simple test module",
			requirements = {"Must have a greet function"},
			constraints = {"style:typed"},
		}

		local result = aiko.skills.code_generation:generate(spec, aiko)
		assert_true(result.success)
		assert_true(result.code ~= nil)
		assert_true(#result.code > 0)
		assert_true(string.find(result.code, "--!strict"))
		assert_true(string.find(result.code, "function"))
	end)

	test("Skills - code analysis", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
local function add(a, b)
	return a + b
end

wait(1)
]]
		local result = aiko.skills.code_analysis:analyze(code, {correctness = true, performance = true}, aiko)
		assert_true(result.success)
		assert_true(#result.issues > 0)
	end)

	test("Skills - debugging", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
local player = game.Players.LocalPlayer
print(player.Name)
]]
		local result = aiko.skills.debugging:debug(code, "Attempt to index nil with 'Name'", aiko)
		assert_true(result.success)
		assert_true(result.fixed_code ~= nil)
	end)

	test("Skills - optimization", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
for i = 1, 100 do
	wait(0.1)
	local p = Instance.new("Part")
end
]]
		local result = aiko.skills.optimization:optimize(code, "speed", aiko)
		assert_true(result.success)
		assert_true(result.optimized_code ~= nil)
		assert_true(#result.changes > 0)
	end)

	test("Skills - security audit", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
local RemoteEvent = Instance.new("RemoteEvent")
RemoteEvent.OnServerEvent:Connect(function(player, cmd)
	loadstring(cmd)()
end)
]]
		local result = aiko.skills.security_audit:audit(code, aiko)
		assert_true(result.success)
		assert_true(#result.findings.critical > 0 or #result.findings.high > 0)
		assert_true(result.score < 100)
	end)

	test("Skills - architecture design", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local requirements = {
			description = "Multiplayer FPS game",
			type = "game",
			networking = true,
			ui = true,
			data = true,
		}

		local result = aiko.skills.architecture_design:design(requirements, aiko)
		assert_true(result.success)
		assert_true(#result.design.components > 0)
		assert_true(#result.design.patterns > 0)
	end)

	test("Skills - explanation", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local code = [[
local function factorial(n)
	if n <= 1 then return 1 end
	return n * factorial(n - 1)
end
]]
		local result = aiko.skills.explainer:explain(code, "line_by_line", aiko)
		assert_true(result.success)
		assert_true(result.explanation.overview ~= nil)
		assert_true(#result.explanation.line_by_line > 0)
	end)

	test("Memory - preference learning", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local task = {
			understanding = {
				intent = "code_generation",
				constraints = {"style:typed", "focus:security"},
			},
			context = {},
		}
		local result = {
			success = true,
			code = "--!strict\nlocal function test() end",
		}

		aiko.memory:learn_preferences(task, result, aiko)
		local prefs = aiko.memory:get_preferences()
		assert_true(prefs.typed_luau and prefs.typed_luau > 0)
		assert_true(prefs.focus_security and prefs.focus_security > 0)
	end)

	test("Memory - long term storage", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local task = {
			input = "create a complex system",
			understanding = {intent = "architecture", complexity = "complex", primary_skill = "architecture_design"},
		}
		local result = {success = true, code = string.rep("a", 600)}

		aiko.memory:maybe_store_long_term(task, result, aiko)
		assert_true(#aiko.memory.long_term > 0)
	end)

	test("Planner - plan creation", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local understanding = {intent = "code_generation", primary_skill = "code_generation", constraints = {}}
		local plan = aiko.planner:create_plan("code_generation", understanding, {})

		assert_true(plan ~= nil)
		assert_true(#plan.steps > 0)
		assert_equal(plan.steps[1].name, "analyze_requirements")
	end)

	test("Full pipeline - simple generation", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local result = aiko:ask("make a simple module that adds two numbers", {})
		assert_true(result.success or result.code ~= nil)
	end)

	test("Full pipeline - debugging", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local result = aiko:ask("fix this: local p = game.Players.LocalPlayer; print(p.Nmae)", {code = "local p = game.Players.LocalPlayer; print(p.Nmae)"})
		assert_true(result.success or result.fixed_code ~= nil)
	end)

	test("Full pipeline - knowledge query", function()
		local aiko = Aiko.new()
		aiko:initialize()

		local result = aiko:ask("what is DataStoreService?", {})
		assert_true(result.answer ~= nil or result.code ~= nil)
	end)

	print("")
	print("Results: " .. passed .. " passed, " .. failed .. " failed")

	if failed > 0 then
		error("Some tests failed")
	end

	print("All tests passed!")
end

run_tests()