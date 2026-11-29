--[[
	Aiko AI Integration for Atsuko Hub
	Replaces AtsukoAI.lua with the new Aiko brain
	Place this in Hub/ and require it from your main hub script
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local AikoAI = script.Parent.Parent.AikoAI
if not AikoAI then
	warn("AikoAI folder not found in ServerScriptService")
	return
end

local Aiko = require(AikoAI.Aiko)

local AikoIntegration = {}
AikoIntegration.__index = AikoIntegration

function AikoIntegration.new(hubContext)
	local self = setmetatable({}, AikoIntegration)
	self.hub = hubContext
	self.aiko = Aiko.new({
		personality = {
			name = hubContext.aiName or "Aiko",
			tone = "friendly_expert",
			verbosity = "adaptive",
			use_emojis = true,
		},
		safety = {
			block_malicious_code = true,
			educational_mode = true,
		},
	})
	self.aiko:initialize()
	
	self:setupRemote()
	return self
end

function AikoIntegration:setupRemote()
	local remote = ReplicatedStorage:FindFirstChild("AikoAI")
	if not remote then
		remote = Instance.new("RemoteFunction")
		remote.Name = "AikoAI"
		remote.Parent = ReplicatedStorage
	end
	
	remote.OnServerInvoke = function(player, action, ...)
		if player ~= self.hub.owner then return end
		
		local args = {...}
		local context = {player = player, hub = self.hub}
		
		if action == "chat" then
			local message = args[1]
			context.chat_history = self.hub.aiChatHistory or {}
			local result = self.aiko:ask(message, context)
			self.hub.aiChatHistory = context.chat_history
			return result
			
		elseif action == "generate" then
			local spec = args[1]
			spec.run_context = spec.run_context or "client"
			return self.aiko:generate_code(spec)
			
		elseif action == "fix" then
			local code, error_msg = args[1], args[2]
			return self.aiko:debug_code(code, error_msg)
			
		elseif action == "analyze" then
			local code = args[1]
			return self.aiko:analyze_code(code, {correctness = true, security = true, performance = true, style = true})
			
		elseif action == "optimize" then
			local code, target = args[1], args[2]
			return self.aiko:optimize_code(code, target)
			
		elseif action == "audit" then
			local code = args[1]
			return self.aiko:audit_security(code)
			
		elseif action == "explain" then
			local code, level = args[1], args[2]
			return self.aiko:explain_code(code, level)
			
		elseif action == "design" then
			local requirements = args[1]
			return self.aiko:design_architecture(requirements)
			
		elseif action == "api" then
			local class_name = args[1]
			return self.aiko:get_api_reference(class_name)
			
		elseif action == "search" then
			local query = args[1]
			return self.aiko:search_knowledge(query)
			
		elseif action == "pattern" then
			local name = args[1]
			return self.aiko:get_pattern(name)
			
		elseif action == "best_practice" then
			local category = args[1]
			return self.aiko:get_best_practice(category)
		end
	end
end

function AikoIntegration:chat(message)
	local context = {chat_history = self.hub.aiChatHistory or {}, hub = self.hub}
	local result = self.aiko:ask(message, context)
	self.hub.aiChatHistory = context.chat_history
	return result
end

function AikoIntegration:generateScript(spec)
	spec = spec or {}
	spec.run_context = spec.run_context or "client"
	return self.aiko:generate_code(spec)
end

function AikoIntegration:fixScript(code, error_msg)
	return self.aiko:debug_code(code, error_msg)
end

function AikoIntegration:analyzeScript(code)
	return self.aiko:analyze_code(code, {correctness = true, security = true, performance = true, style = true})
end

function AikoIntegration:optimizeScript(code, target)
	return self.aiko:optimize_code(code, target)
end

function AikoIntegration:auditScript(code)
	return self.aiko:audit_security(code)
end

function AikoIntegration:explainScript(code, level)
	return self.aiko:explain_code(code, level)
end

function AikoIntegration:designSystem(requirements)
	return self.aiko:design_architecture(requirements)
end

function AikoIntegration:getAPI(class_name)
	return self.aiko:get_api_reference(class_name)
end

function AikoIntegration:search(query)
	return self.aiko:search_knowledge(query)
end

function AikoIntegration:getPattern(name)
	return self.aiko:get_pattern(name)
end

function AikoIntegration:getBestPractice(category)
	return self.aiko:get_best_practice(category)
end

return AikoIntegration
