--[[
	Aiko AI - Client-Side Initialization
	Place this in StarterPlayerScripts or StarterGui
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local LP = Players.LocalPlayer

local remote = ReplicatedStorage:WaitForChild("AikoAI", 10)
if not remote then
	warn("AikoAI RemoteFunction not found. Make sure server script is running.")
	return
end

local AikoClient = {}
AikoClient.__index = AikoClient

function AikoClient.new()
	local self = setmetatable({}, AikoClient)
	self.history = {}
	self.max_history = 20
	return self
end

function AikoClient:ask(message, context)
	context = context or {}
	context.chat_history = self.history
	context.is_client = true

	local result = remote:InvokeServer("ask", message, context)

	table.insert(self.history, {role = "user", content = message, time = os.time()})
	table.insert(self.history, {role = "assistant", content = result.answer or result.explanation or "Done", time = os.time()})

	while #self.history > self.max_history * 2 do
		table.remove(self.history, 1)
		table.remove(self.history, 1)
	end

	return result
end

function AikoClient:generate(spec)
	spec = spec or {}
	spec.run_context = "client"
	return remote:InvokeServer("generate", spec)
end

function AikoClient:fix(code, error_msg)
	return remote:InvokeServer("fix", code, error_msg)
end

function AikoClient:analyze(code)
	return remote:InvokeServer("analyze", code)
end

function AikoClient:optimize(code, target)
	return remote:InvokeServer("optimize", code, target)
end

function AikoClient:audit(code)
	return remote:InvokeServer("audit", code)
end

function AikoClient:explain(code, level)
	return remote:InvokeServer("explain", code, level)
end

function AikoClient:design(requirements)
	return remote:InvokeServer("design", requirements)
end

function AikoClient:api(class_name)
	return remote:InvokeServer("api", class_name)
end

function AikoClient:search(query)
	return remote:InvokeServer("search", query)
end

function AikoClient:pattern(name)
	return remote:InvokeServer("pattern", name)
end

function AikoClient:best_practice(category)
	return remote:InvokeServer("best_practice", category)
end

function AikoClient:clear_history()
	self.history = {}
end

_G.AikoClient = AikoClient.new()

print("Aiko AI Client initialized")
print("Use _G.AikoClient:ask('your question') to chat")
print("Use _G.AikoClient:generate({...}) to generate code")

return _G.AikoClient