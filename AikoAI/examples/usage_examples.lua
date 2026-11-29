local Aiko = require(script.Parent.Aiko)

local aiko = Aiko.new()
aiko:initialize()

print("=== Aiko AI Usage Examples ===\n")

print("--- Example 1: Generate a fly script ---")
local result1 = aiko:ask("make a fly script with E to start and Q to stop", {})
print("Result: " .. (result1.code and "Generated code" or "No code"))
if result1.code then print(result1.code:sub(1, 200) .. "...") end

print("\n--- Example 2: Debug code ---")
local buggy_code = [[
local player = game.Players.LocalPlayer
local character = player.Character
print(character.Humanoid.Health)
]]
local result2 = aiko:ask("fix this code", {code = buggy_code, error = "attempt to index nil with 'Character'"})
print("Fixed code: " .. (result2.fixed_code and "Yes" or "No"))
if result2.fixed_code then print(result2.fixed_code:sub(1, 200) .. "...") end

print("\n--- Example 3: Optimize code ---")
local slow_code = [[
for i = 1, 1000 do
    wait(0.01)
    local part = Instance.new("Part")
    part.Parent = workspace
    part.Position = Vector3.new(i, 0, 0)
end
]]
local result3 = aiko:ask("optimize this for performance", {code = slow_code})
print("Optimized: " .. (result3.optimized_code and "Yes" or "No"))
if result3.optimized_code then print(result3.optimized_code:sub(1, 200) .. "...") end

print("\n--- Example 4: Security audit ---")
local unsafe_code = [[
local RemoteEvent = Instance.new("RemoteEvent")
RemoteEvent.OnServerEvent:Connect(function(player, code)
    loadstring(code)()
end)
]]
local result4 = aiko:ask("audit this for security", {code = unsafe_code})
print("Security score: " .. (result4.score or "N/A"))
if result4.findings then
    for sev, list in pairs(result4.findings) do
        if #list > 0 then print("  " .. sev .. ": " .. #list .. " issues") end
    end
end

print("\n--- Example 5: Architecture design ---")
local result5 = aiko:ask("design a multiplayer RPG system with inventory, combat, and quests", {})
print("Design: " .. (result5.design and "Generated" or "No design"))
if result5.design then
    print("Components: " .. #result5.design.components)
    for _, c in ipairs(result5.design.components) do print("  - " .. c.name) end
end

print("\n--- Example 6: Explain code ---")
local code_to_explain = [[
local function quickSort(arr, low, high)
    if low < high then
        local pi = partition(arr, low, high)
        quickSort(arr, low, pi - 1)
        quickSort(arr, pi + 1, high)
    end
end
]]
local result6 = aiko:ask("explain this quicksort implementation", {code = code_to_explain})
print("Explanation: " .. (result6.explanation and "Generated" or "No explanation"))

print("\n--- Example 7: API reference ---")
local result7 = aiko:ask("how do I use TweenService?", {})
print("Answer: " .. (result7.answer and "Yes" or "No"))

print("\n--- Example 8: Search knowledge ---")
local result8 = aiko:search_knowledge("object pool")
print("Results: " .. #result8)
for _, r in ipairs(result8) do print("  - " .. r.title .. " (" .. r.type .. ")") end

print("\n--- Example 9: Get pattern ---")
local pattern = aiko:get_pattern("State Machine")
if pattern then print("Pattern: " .. pattern.name .. " - " .. pattern.description) end

print("\n--- Example 10: Best practice ---")
local bp = aiko:get_best_practice("Performance")
if bp then print("Rules: " .. #bp.rules) for _, r in ipairs(bp.rules) do print("  - " .. r) end end

print("\n--- Example 11: Direct skill usage ---")
local spec = {
    name = "WeaponSystem",
    type = "system",
    description = "Server-authoritative weapon system with hit validation",
    requirements = {
        "Support multiple weapon types",
        "Client-side prediction with server reconciliation",
        "Damage falloff by distance",
        "Headshot multiplier",
    },
    constraints = {"focus:security", "focus:performance", "style:typed"},
}
local gen_result = aiko:generate_code(spec)
print("Generated: " .. (gen_result.success and "Yes" or "No"))
print("Code length: " .. #gen_result.code)

print("\n--- Example 12: Analyze code ---")
local analysis = aiko:analyze_code(gen_result.code, {correctness = true, security = true, performance = true, style = true})
print("Issues found: " .. #analysis.issues)
print("Summary: " .. analysis.summary)

print("\n--- Example 13: State export/import ---")
local state = aiko:export_state()
print("Exported: conversation=" .. #state.conversation .. ", preferences=" .. (next(state.preferences) and "yes" or "no"))

local aiko2 = Aiko.new()
aiko2:initialize()
aiko2:import_state(state)
print("Imported successfully")

print("\n=== All examples completed ===")