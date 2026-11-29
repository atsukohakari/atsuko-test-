local Aiko = require(script.Parent.Aiko)

local CLI = {}
CLI.__index = CLI

function CLI.new(config)
	local self = setmetatable({}, CLI)
	self.aiko = Aiko.new(config)
	self.aiko:initialize()
	self.running = false
	self.history = {}
	return self
end

function CLI:run()
	self.running = true
	print("Aiko AI v" .. Aiko.VERSION .. " - Roblox Luau Specialist")
	print("Type 'help' for commands, 'exit' to quit")
	print("")

	while self.running do
		io.write("aiko> ")
		local input = io.read()

		if not input then break end

		input = input:gsub("^%s+", ""):gsub("%s+$", "")

		if input == "" then
		elseif input == "exit" or input == "quit" then
			self.running = false
			print("Goodbye!")
		elseif input == "help" then
			self:print_help()
		elseif input == "history" then
			self:print_history()
		elseif input == "clear" then
			self:clear_history()
		elseif input:sub(1, 5) == "load " then
			self:load_file(input:sub(6))
		elseif input:sub(1, 5) == "save " then
			self:save_file(input:sub(6))
		else
			self:process(input)
		end
	end
end

function CLI:process(input)
	table.insert(self.history, input)

	local context = {}
	if self.current_file then
		context.code = self.current_file
		context.file_path = self.current_file_path
	end

	print("Thinking...")
	local result = self.aiko:ask(input, context)

	self:print_result(result)
end

function CLI:print_result(result)
	if result.code then
		print("\n--- Generated Code ---")
		print(result.code)
		print("--- End Code ---\n")
	end

	if result.answer then
		print(result.answer)
	end

	if result.explanation then
		print("\n--- Explanation ---")
		print(result.explanation)
		print("--- End Explanation ---\n")
	end

	if result.findings then
		print("\n--- Security Findings ---")
		for severity, list in pairs(result.findings) do
			if #list > 0 then
				print(string.upper(severity) .. ":")
				for _, f in ipairs(list) do
					print("  - " .. f.message .. " (line " .. (f.line or "?") .. ")")
				end
			end
		end
		print("--- End Findings ---\n")
	end

	if result.design then
		print("\n--- Architecture Design ---")
		print("Overview: " .. (result.design.overview or "N/A"))
		print("Components:")
		for _, c in ipairs(result.design.components or {}) do
			print("  - " .. c.name .. ": " .. c.responsibility)
		end
		print("Patterns: " .. table.concat(result.design.patterns or {}, ", "))
		print("--- End Design ---\n")
	end

	if result.optimized_code then
		print("\n--- Optimized Code ---")
		print(result.optimized_code)
		print("Changes:")
		for _, c in ipairs(result.changes or {}) do
			print("  - " .. c)
		end
		print("--- End Optimized Code ---\n")
	end

	if result.fixed_code then
		print("\n--- Fixed Code ---")
		print(result.fixed_code)
		print("Root cause: " .. (result.root_cause or "Unknown"))
		print("--- End Fixed Code ---\n")
	end

	if not result.code and not result.answer and not result.explanation and not result.findings and not result.design and not result.optimized_code and not result.fixed_code then
		print("Done.")
	end
end

function CLI:print_help()
	print([[
Commands:
  help           - Show this help
  history        - Show command history
  clear          - Clear history
  load <file>    - Load a Lua file as context
  save <file>    - Save last generated code to file
  exit/quit      - Exit Aiko

Special inputs:
  @file.lua      - Load file and analyze it
  !generate <desc> - Generate code from description
  !fix <code>    - Fix code (provide error if known)
  !optimize <code> - Optimize code
  !audit <code>  - Security audit
  !explain <code> - Explain code
  !design <req>  - Design architecture
  ? <query>      - Search knowledge base
  # <pattern>    - Get pattern template
]])
end

function CLI:print_history()
	for i, cmd in ipairs(self.history) do
		print(i .. ": " .. cmd)
	end
end

function CLI:clear_history()
	self.history = {}
	print("History cleared")
end

function CLI:load_file(path)
	local file = io.open(path, "r")
	if not file then
		print("Error: Could not open " .. path)
		return
	end
	self.current_file = file:read("*a")
	self.current_file_path = path
	file:close()
	print("Loaded " .. path .. " (" .. #self.current_file .. " chars)")
end

function CLI:save_file(path)
	if not self.last_code then
		print("No code to save")
		return
	end
	local file = io.open(path, "w")
	if not file then
		print("Error: Could not write " .. path)
		return
	end
	file:write(self.last_code)
	file:close()
	print("Saved to " .. path)
end

return CLI