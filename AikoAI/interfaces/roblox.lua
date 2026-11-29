local Aiko = require(script.Parent.Aiko)

local RobloxInterface = {}
RobloxInterface.__index = RobloxInterface

function RobloxInterface.new(config)
	local self = setmetatable({}, RobloxInterface)
	self.aiko = Aiko.new(config)
	self.aiko:initialize()
	self.chat_history = {}
	self.max_history = 20
	return self
end

function RobloxInterface:send(message, context)
	local full_context = context or {}
	full_context.chat_history = self.chat_history
	full_context.platform = "roblox"

	local result = self.aiko:ask(message, full_context)

	table.insert(self.chat_history, {role = "user", content = message, timestamp = os.time()})
	table.insert(self.chat_history, {role = "assistant", content = result.answer or result.explanation or "Done", timestamp = os.time()})

	while #self.chat_history > self.max_history * 2 do
		table.remove(self.chat_history, 1)
		table.remove(self.chat_history, 1)
	end

	return result
end

function RobloxInterface:generate_script(spec)
	local spec_with_context = spec or {}
	spec_with_context.platform = "roblox"
	spec_with_context.run_context = spec_with_context.run_context or "client"
	return self.aiko:generate_code(spec_with_context)
end

function RobloxInterface:fix_script(code, error_msg)
	return self.aiko:debug_code(code, error_msg)
end

function RobloxInterface:analyze_script(code)
	return self.aiko:analyze_code(code, {correctness = true, security = true, performance = true, style = true})
end

function RobloxInterface:optimize_script(code, target)
	return self.aiko:optimize_code(code, target)
end

function RobloxInterface:audit_script(code)
	return self.aiko:audit_security(code)
end

function RobloxInterface:explain_script(code, level)
	return self.aiko:explain_code(code, level)
end

function RobloxInterface:design_system(requirements)
	return self.aiko:design_architecture(requirements)
end

function RobloxInterface:ask_about_api(class_name)
	return self.aiko:get_api_reference(class_name)
end

function RobloxInterface:search(query)
	return self.aiko:search_knowledge(query)
end

function RobloxInterface:get_pattern(name)
	return self.aiko:get_pattern(name)
end

function RobloxInterface:clear_history()
	self.chat_history = {}
end

function RobloxInterface:export_state()
	return self.aiko:export_state()
end

function RobloxInterface:import_state(data)
	self.aiko:import_state(data)
end

local function create_remote_interface(aiko_interface)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local remote = Instance.new("RemoteFunction")
	remote.Name = "AikoAI"
	remote.Parent = ReplicatedStorage

	remote.OnServerInvoke = function(player, action, ...)
		if action == "ask" then
			local message, context = ...
			local result = aiko_interface:send(message, context)
			return result
		elseif action == "generate" then
			local spec = ...
			return aiko_interface:generate_script(spec)
		elseif action == "fix" then
			local code, error_msg = ...
			return aiko_interface:fix_script(code, error_msg)
		elseif action == "analyze" then
			local code = ...
			return aiko_interface:analyze_script(code)
		elseif action == "optimize" then
			local code, target = ...
			return aiko_interface:optimize_script(code, target)
		elseif action == "audit" then
			local code = ...
			return aiko_interface:audit_script(code)
		elseif action == "explain" then
			local code, level = ...
			return aiko_interface:explain_script(code, level)
		elseif action == "design" then
			local requirements = ...
			return aiko_interface:design_system(requirements)
		elseif action == "api" then
			local class_name = ...
			return aiko_interface:ask_about_api(class_name)
		elseif action == "search" then
			local query = ...
			return aiko_interface:search(query)
		elseif action == "pattern" then
			local name = ...
			return aiko_interface:get_pattern(name)
		end
	end

	return remote
end

local function create_client_interface()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local remote = ReplicatedStorage:WaitForChild("AikoAI")

	local client = {}

	function client:ask(message, context)
		return remote:InvokeServer("ask", message, context)
	end

	function client:generate(spec)
		return remote:InvokeServer("generate", spec)
	end

	function client:fix(code, error_msg)
		return remote:InvokeServer("fix", code, error_msg)
	end

	function client:analyze(code)
		return remote:InvokeServer("analyze", code)
	end

	function client:optimize(code, target)
		return remote:InvokeServer("optimize", code, target)
	end

	function client:audit(code)
		return remote:InvokeServer("audit", code)
	end

	function client:explain(code, level)
		return remote:InvokeServer("explain", code, level)
	end

	function client:design(requirements)
		return remote:InvokeServer("design", requirements)
	end

	function client:api(class_name)
		return remote:InvokeServer("api", class_name)
	end

	function client:search(query)
		return remote:InvokeServer("search", query)
	end

	function client:pattern(name)
		return remote:InvokeServer("pattern", name)
	end

	return client
end

RobloxInterface.create_remote_interface = create_remote_interface
RobloxInterface.create_client_interface = create_client_interface

return RobloxInterface