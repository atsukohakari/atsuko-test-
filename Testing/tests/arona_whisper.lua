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

T.section("whispers go to the AI, which moves the body")
local calls, asked, said = {}, {}, {}
local answer = {reply = "On my way.", verb = "goto", target = "fountain"}
local mods = {
	arona_state = State,
	ai_chat = {new = function() return {ask = function(text, info, done)
		asked[#asked + 1] = {text = text, senses = info.senses}
		done(answer.reply, nil, answer.verb, answer.target)
	end} end},
	arona_senses = {scan = function() end, describe = function() return "" end, resolve = function() return Vector3.new(5, 0, 5) end},
	arona_path = {
		cancel = function(s) s.path = nil end,
		start = function(s, goal) table.insert(calls, goal.action) s.path = goal return true end,
		step = function() end,
	},
}
local Live = loadmodule("Hub/modules/arona_live.lua")
local ctx = {Core = {LOCAL_DIR = "Testing", loadModule = function(n) return mods[n] end, aronaChatter = false}, LP = env.lp}
local s = {time = 0, pos = Vector3.new(0, 0, 0), face = Vector3.new(0, 0, -1), untilAt = 0, remaining = ""}
T.ok(Live.initBody(s, ctx, function(line) said[#said + 1] = line end))
s.memory:remember("my favorite thing is strawberries")
Live.answer(s, "could you head over to the fountain, do you remember my strawberries?", true)
T.eq(said[#said], "On my way.")
T.eq(calls[1], "goto")
T.eq(asked[1].senses:find("favorite thing", 1, true), nil, "saved private facts are not sent")
answer = {reply = "I love rainy days."}
Live.answer(s, "what do you think about rain", true)
T.eq(said[#said], "I love rainy days.", "it just chats")
T.eq(#calls, 1)
Live.answer(s, "stop", true)
T.eq(s.path, nil)
T.eq(#asked, 2, "stop works without asking the AI")

T.section("Selected body and private Deepseek messages")
T.eq(Core.parseWhisper("/w Deepseek hello"),nil)
Core.characterSkin="deepseek1"
T.eq(Core.parseWhisper("/w Deepseek"),"")
T.eq(Core.parseWhisper("/whisper @DeepSeek, wave"),"wave")
T.eq(Core.parseWhisper("/w Arona hello"),nil)
T.ok(Core.strayWhisper("/wDeepseek private"))
T.ok(Core.strayWhisper("/w Arona private"))
