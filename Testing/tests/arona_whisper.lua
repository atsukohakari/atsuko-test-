local env = loadmodule("Testing/mocks/rbx_world.lua").install()
_G.utf8 = _G.utf8 or {}
utf8.offset = utf8.offset or function(s,n) if #s>=n then return n end end

local hub = readsource("Hub/AtsukoHub.lua")
local from = assert(hub:find("function Core.parseWhisper", 1, true))
local to = assert(hub:find("function Core.whisper(body)", 1, true))
local Core = assert(loadstring("local Core = {} " .. hub:sub(from, to - 1) .. " return Core"))()

T.section("whisper parsing")
T.eq(Core.parseWhisper("/w Arona"), "")
T.eq(Core.parseWhisper("  /W ARONA hello there"), "hello there")
T.eq(Core.parseWhisper("/whisper @Arona follow me"), "follow me")
T.eq(Core.parseWhisper("/w Arona, stay"), "stay")
T.eq(Core.parseWhisper("/w Bob hi"), nil)
T.eq(Core.parseWhisper("hello /w Arona"), nil)

T.section("mistyped whispers never leave the client")
for _, text in ipairs({"/w Aronna secret", "/wArona secret", "/whisper Aronna secret", "/ w Arona secret", ";w arona secret", "/w", "/w bob secret", "/whisperArona x"}) do
	T.ok(Core.parseWhisper(text) ~= nil or Core.strayWhisper(text), text)
end
for _, text in ipairs({"hello", "/wave", "we are here", "/e dance", "what is /w for"}) do
	T.ok(not Core.strayWhisper(text), text)
end

T.section("movement phrases")
local Brain = loadmodule("Hub/modules/aiko_brain.lua")
for text, want in pairs({
	["follow me"] = "follow", ["stay"] = "stop", ["stop"] = "stop", ["jump"] = "jump", ["look around"] = "explore",
	["go to the fountain"] = "goto", ["save this place as Home"] = "save_place", ["return to Home"] = "goto",
	["go home"] = "goto", ["patrol between Home and Shop"] = "patrol", ["wander"] = "wander",
	["explore for 20 seconds"] = "explore", ["resume"] = "resume",
}) do
	local order = Brain.characterOrder(text)
	T.eq(order and order.action, want)
end

T.section("private memory stays local")
local State = loadmodule("Hub/modules/arona_state.lua")
local memory = State.new({Core = {LOCAL_DIR = "Testing"}, LP = env.lp})
memory:remember("my favorite thing is strawberries")
memory:saveSpot("Treehouse", Vector3.new(1, 2, 3))
local q = "do you remember my favorite strawberries and the Treehouse spots"
T.ok(memory:describe(q):find("strawberries", 1, true))
local shared = memory:describe(q, true)
T.ok(not shared:find("strawberries", 1, true))
T.ok(not shared:find("Treehouse", 1, true))

T.section("multi step orders")
local calls = {}
local mods = {
	aiko_brain = Brain, arona_state = State,
	arona_senses = {scan = function() end, describe = function() return "" end, resolve = function() return Vector3.new(5, 0, 5) end},
	arona_path = {
		cancel = function(s) s.path = nil end,
		start = function(s, goal) table.insert(calls, goal.action) s.path = goal return true end,
		step = function(s)
			if s.path then s.path = nil return "done", "arrived" end
		end,
	},
}
local Live = loadmodule("Hub/modules/arona_live.lua")
local ctx = {Core = {LOCAL_DIR = "Testing", loadModule = function(n) return mods[n] end, aronaChatter = false}, LP = env.lp}
local s = {time = 0, pos = Vector3.new(0, 0, 0), face = Vector3.new(0, 0, -1), untilAt = 0, remaining = "",
	brainModule = {answer = function() end, describe = function() return "" end, context = function() return "" end}}
T.ok(Live.initBody(s, ctx, function() end))
Live.answer(s, "go to the fountain then explore for 20 seconds", true)
T.eq(calls[1], "goto")
T.eq(#s.queue, 1)
Live.answer(s, "what do you see?", true)
T.eq(#s.queue, 1)
Live.step(s, nil, 0.1)
T.eq(calls[2], "explore")
Live.answer(s, "go to the fountain then go to the shop", true)
Live.answer(s, "stop", true)
T.eq(s.queue, nil)
T.eq(s.path, nil)

T.section("Selected body and private Deepseek messages")
T.eq(Core.parseWhisper("/w Deepseek hello"),nil)
Core.characterSkin="deepseek1"
T.eq(Core.parseWhisper("/w Deepseek"),"")
T.eq(Core.parseWhisper("/whisper @DeepSeek, wave"),"wave")
T.eq(Core.parseWhisper("/w Arona hello"),nil)
T.ok(Core.strayWhisper("/wDeepseek private"))
T.ok(Core.strayWhisper("/w Arona private"))
