--[[
	Aiko AI - Server-Side Initialization
	Place this in ServerScriptService
]]

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AikoAI = script.Parent.AikoAI
if not AikoAI then
	warn("AikoAI not found. Place the AikoAI folder in ServerScriptService")
	return
end

local Aiko = require(AikoAI.Aiko)

local aiko = Aiko.new({
	personality = {
		name = "Aiko",
		tone = "friendly_expert",
	},
	safety = {
		block_malicious_code = true,
		educational_mode = true,
	},
})

aiko:initialize()

local remote = Instance.new("RemoteFunction")
remote.Name = "AikoAI"
remote.Parent = ReplicatedStorage

remote.OnServerInvoke = function(player, action, ...)
	local args = {...}

	if action == "ask" then
		local message, context = args[1], args[2]
		context = context or {}
		context.player = player
		context.is_server = true
		return aiko:ask(message, context)

	elseif action == "generate" then
		local spec = args[1]
		spec = spec or {}
		spec.run_context = "server"
		return aiko:generate_code(spec)

	elseif action == "fix" then
		local code, error_msg = args[1], args[2]
		return aiko:debug_code(code, error_msg)

	elseif action == "analyze" then
		local code = args[1]
		return aiko:analyze_code(code, {correctness = true, security = true, performance = true, style = true})

	elseif action == "optimize" then
		local code, target = args[1], args[2]
		return aiko:optimize_code(code, target)

	elseif action == "audit" then
		local code = args[1]
		return aiko:audit_security(code)

	elseif action == "explain" then
		local code, level = args[1], args[2]
		return aiko:explain_code(code, level)

	elseif action == "design" then
		local requirements = args[1]
		return aiko:design_architecture(requirements)

	elseif action == "api" then
		local class_name = args[1]
		return aiko:get_api_reference(class_name)

	elseif action == "search" then
		local query = args[1]
		return aiko:search_knowledge(query)

	elseif action == "pattern" then
		local name = args[1]
		return aiko:get_pattern(name)

	elseif action == "best_practice" then
		local category = args[1]
		return aiko:get_best_practice(category)
	end
end

_G.AikoAI = aiko

print("Aiko AI Server initialized - RemoteFunction 'AikoAI' available in ReplicatedStorage")
print("Version: " .. Aiko.VERSION)
print("Specialization: " .. Aiko.SPECIALIZATION)

return aiko