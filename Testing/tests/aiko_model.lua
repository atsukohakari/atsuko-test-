local World = loadmodule("Testing/mocks/rbx_world.lua")
local Util = loadmodule("Hub/modules/aiko_util.lua")
local Actions = loadmodule("Hub/modules/aiko_actions.lua")
local Knowledge = loadmodule("Hub/modules/aiko_knowledge.lua")
local Cloud = loadmodule("Hub/modules/aiko_cloud.lua")
local Brain = loadmodule("Hub/modules/aiko_brain.lua")
local Aiko = loadmodule("Hub/modules/aiko.lua")
local PERSONA = loadmodule("AikoAI/persona.lua")
local HUB = loadmodule("AikoAI/knowledge/hub.lua")
local LUAU = loadmodule("AikoAI/knowledge/luau.lua")

T.section("aiko_model: the knowledge packs are clean")
do
	for _, pack in ipairs({ HUB, LUAU }) do
		local seen = {}
		T.ok(#pack.entries >= 25, pack.pack .. " has plenty of entries: " .. #pack.entries)
		for _, e in ipairs(pack.entries) do
			T.ok(type(e.id) == "string" and not seen[e.id], pack.pack .. " ids are unique: " .. tostring(e.id))
			seen[e.id] = true
			T.ok(type(e.text) == "string" and #e.text > 30 and #e.text <= 420, e.id .. " has a useful text")
			T.ok(type(e.tags) == "table" and #e.tags > 0, e.id .. " has tags")
			T.ok(not string.find(e.text, "[\128-\255]"), e.id .. " is plain text")
		end
	end
	T.ok(type(PERSONA.identity) == "table" and #PERSONA.actions >= 10, "the persona lists her actions")
	local allText = table.concat(PERSONA.identity, " ") .. table.concat(PERSONA.thinking, " ")
	T.ok(string.find(allText, "Aiko", 1, true) ~= nil and string.find(allText, "refresh", 1, true) ~= nil, "and knows refresh keeps your spot")
end

T.section("aiko_model: she finds the right knowledge")
do
	local K = Knowledge.new({ loadPack = function(name)
		return name == "hub" and HUB or LUAU
	end }).load()
	T.eq(K.count(), #HUB.entries + #LUAU.entries, "both packs are loaded")
	local hits = K.search("how do I reanimate with fdless")
	T.ok(hits[1] and (hits[1].id == "reanimate" or hits[1].id == "fdless"), "reanimating: " .. tostring(hits[1] and hits[1].id))
	hits = K.search("how do i make a keybind with userinputservice")
	T.eq(hits[1] and hits[1].id, "input", "keybinds")
	hits = K.search("what does live view do, it lags")
	T.eq(hits[1] and hits[1].id, "liveview", "live view")
	hits = K.search("can aiko hear me in voice chat")
	T.eq(hits[1] and hits[1].id, "mic", "voice chat")
	T.eq(#K.search("banana sandwich"), 0, "nothing for things she doesn't know")
	local answer = K.answer("how do I add a gun hat")
	T.ok(answer and string.find(answer, "add", 1, true) ~= nil, "a short answer: " .. tostring(answer))
	K.setRuntime({ prefix = ";", cmds = { { id = "orbit", name = "Orbit", usage = "orbit <player> [radius]", desc = "Circle around a player." } }, scripts = { { name = "Last Star", credit = "Someone" } } })
	hits = K.search("how does orbit work")
	T.eq(hits[1] and hits[1].id, "cmd_orbit", "the hub's own commands are known too")
	T.ok(string.find(hits[1].text, ";orbit <player>", 1, true) ~= nil, "with how to type them")
	hits = K.search("who made last star")
	T.eq(hits[1] and hits[1].id, "script_Last Star", "and its scripts")
end

T.section("aiko_model: her prompt is built from the AikoAI folder")
do
	World.install({})
	local K = Knowledge.new({ loadPack = function(name)
		return name == "hub" and HUB or LUAU
	end }).load()
	local ctx = { S = { aikoCloud = true }, jsonDecode = function(s) return game:GetService("HttpService"):JSONDecode(s) end, Core = {} }
	local C = Cloud.new({
		ctx = ctx,
		util = Util,
		baseUrl = function() return nil end,
		knowledge = K,
		persona = function() return PERSONA end,
		context = function()
			return { callMe = "Kai", mood = "fond", device = "phone", reanimated = true, reanimation = "FDless", reanimations = { "fdless" }, emotes = { "Griddy" }, voice = { name = "melo", style = "clean", pitch = 1.2 }, prefs = "keep it short", facts = { "you love cats" }, players = {}, activeCmds = {}, commands = { "fly" }, scripts = {} }
		end,
	})
	local p = C.prompt({ me = { name = "Kai" }, people = {} }, "how do i add hats")
	for _, needle in ipairs({ "You are Aiko", "playing on phone", "Reanimated: yes, with FDless", "Dances: Griddy", "keep it short", "you love cats", "Adding hats", "press_key", "thought" }) do
		T.ok(string.find(p, needle, 1, true) ~= nil, "the prompt has " .. needle)
	end
	T.ok(#p <= Cloud.MAX_SYSTEM, "and stays under the size limit")
	local reply, acts, extra = C.parse('{"thought":"they want fly","reply":"Fly on.","actions":[{"type":"cmd","name":"fly","state":true},{"type":"nope"}],"remember":""}', "relay")
	T.eq(reply, "Fly on.")
	T.eq(#acts, 1, "only real actions")
	T.eq(extra.thought, "they want fly", "her thought is kept for her, not said")
	reply = C.parse("```lua\nprint(1)\n```\nHere you go", "gemini")
	T.eq(reply, "Here you go", "plain text answers still work")
	local codeReply = C.parse({ reply = "Here's a script:\nlocal x = 1\nprint(x)", actions = {} }, "gemini")
	T.ok(string.find(codeReply, "print(x)", 1, true) ~= nil, "code replies keep their lines")
end

local function actionsWith(over)
	World.install({})
	local said = {}
	local saved = 0
	local prefs = "be nice"
	local S = { prefix = ";", voicePitch = 1.14 }
	local ctx = {
		S = S,
		LP = game:GetService("Players").LocalPlayer,
		Players = game:GetService("Players"),
		Core = {
			aiGet = function(f) return f == "prefs" and prefs or nil end,
			aiSet = function(f, v)
				if f == "prefs" then prefs = v end
				return true
			end,
		},
		saveSettings = function() saved = saved + 1 end,
	}
	for k, v in pairs(over or {}) do
		ctx[k] = v
	end
	local A = Actions.new({ ctx = ctx, util = Util, say = function(t) said[#said + 1] = t end })
	return A, ctx, { said = said, prefs = function() return prefs end, saved = function() return saved end }
end

T.section("aiko_model: she presses keys for you")
do
	local events = {}
	local vim = {}
	function vim.SendKeyEvent(self, down, code, rep, g)
		events[#events + 1] = (down and "down " or "up ") .. tostring(code)
	end
	function vim.SendMouseButtonEvent(self, x, y, button, down)
		events[#events + 1] = "mouse " .. button .. (down and " down" or " up")
	end
	local A = actionsWith({ VIM = vim })
	T.eq(A.pressKey("m"), true, "pressing M")
	T.eq(events[1], "down " .. tostring(Enum.KeyCode.M))
	task.wait(0.2)
	T.eq(events[2], "up " .. tostring(Enum.KeyCode.M), "and letting go")
	T.eq(A.pressKey("space", 1), true)
	task.wait(0.5)
	T.eq(#events, 3, "a held key isn't let go too soon")
	task.wait(0.7)
	T.eq(#events, 4, "but is after the time")
	local ok, why = A.pressKey("escape")
	T.eq(ok, false, "never escape, that opens the menu")
	ok, why = A.pressKey("banana")
	T.ok(not ok and string.find(why, "banana", 1, true) ~= nil, "unknown keys say so")
	T.eq(Actions.keyName("1"), "One")
	T.eq(Actions.keyName("F2"), "F2")
	T.eq(Actions.keyName("shift"), "LeftShift")
	T.eq(A.click(), true, "a click")
	T.eq(events[#events], "mouse 0 up")
	local B = actionsWith({ VIM = false })
	ok, why = B.pressKey("e")
	T.eq(ok, false)
end

T.section("aiko_model: she picks the reanimation you name")
do
	local started, stopped = {}, 0
	local reg = { S = {} }
	local providers = {
		{ id = "atsuko", name = "Script Reanimate", kind = "hat" },
		{ id = "fdless", name = "FDless", kind = "hat" },
	}
	function reg.list(self, kind)
		local out = {}
		for _, p in ipairs(providers) do
			if p.kind == kind then out[#out + 1] = p end
		end
		return out
	end
	function reg.isOff(id)
		return id == "atsuko"
	end
	function reg.select(self, kind, id)
		self.S.picked = id
		return true
	end
	local current = nil
	local R = { reg = reg }
	function R.current() return current end
	function R.provider() return current and { id = current } or nil end
	function R.startSolo(kind)
		started[#started + 1] = kind
		current = reg.S.picked
	end
	function R.stop()
		stopped = stopped + 1
		current = nil
	end
	local A, ctx = actionsWith()
	ctx.Core.Reanim = R
	T.eq(A.findReanimation("fdless reanimate").id, "fdless")
	T.eq(A.findReanimation("script reanimate").id, "atsuko")
	local ok, why = A.reanimate("script reanimate")
	T.eq(ok, false, "Script Reanimate is off for now")
	T.ok(string.find(why, "off", 1, true) ~= nil, why)
	ok = A.reanimate("fdless")
	task.wait(0.1)
	T.eq(ok, true)
	T.eq(reg.S.picked, "fdless", "FDless is picked")
	T.eq(started[1], "hat", "and started")
	ok = A.reanimate("fdless")
	T.eq(ok, true, "asking again while it runs is fine")
	T.eq(#started, 1, "and doesn't start it twice")
	ok, why = A.reanimate("potato")
	T.eq(ok, false)
end

T.section("aiko_model: she dances only while you're reanimated")
do
	local played = {}
	local E = {}
	function E.list() return { "Griddy", "Orange Justice", "Floss" } end
	function E.find(name)
		if string.lower(name) == "griddy" then return { Name = "Griddy" } end
		return nil
	end
	function E.ready() return true end
	function E.stop() played[#played + 1] = "stop" end
	local EP = { lib = E }
	function EP.ensure() end
	function EP.play(name)
		played[#played + 1] = name
		return true
	end
	local on = false
	local A, ctx = actionsWith({ reanimated = function() return on end })
	ctx.Core.EmotesPage = EP
	local ok, why = A.dance("")
	T.eq(ok, false, "not reanimated, no dance")
	T.ok(string.find(why, "reanimated", 1, true) ~= nil, why)
	on = true
	ok = A.dance("")
	T.eq(ok, true, "a random dance")
	T.ok(played[1] == "Griddy" or played[1] == "Orange Justice" or played[1] == "Floss", "from the list: " .. tostring(played[1]))
	ok = A.dance("griddy")
	T.eq(played[2], "Griddy", "or the one you asked for")
	ok, why = A.dance("moonwalk")
	T.eq(ok, false, "a dance that isn't there says so")
	T.eq(A.stopDance(), true)
	T.eq(played[#played], "stop")
end

T.section("aiko_model: she changes your preferences and her own settings")
do
	local A, ctx, got = actionsWith()
	T.eq(A.prefs("add", "I like short answers"), true)
	T.eq(got.prefs(), "be nice\nI like short answers", "added on a new line")
	A.prefs("set", "call me Kai")
	T.eq(got.prefs(), "call me Kai", "set replaces them")
	A.prefs("clear")
	T.eq(got.prefs(), "", "and clear empties them")
	T.eq(A.setting("voiceName", "luna"), true)
	T.eq(ctx.S.voiceName, "luna")
	T.eq(A.setting("voicePitch", 5), true)
	T.eq(ctx.S.voicePitch, 1.35, "pitch stays in range")
	T.eq(A.setting("voiceSpeak", "false"), true)
	T.eq(ctx.S.voiceSpeak, false)
	local ok = A.setting("voiceName", "darth vader")
	T.eq(ok, false, "a voice that isn't there is refused")
	ok = A.setting("prefix", "!")
	T.eq(ok, false, "she can only change her own settings")
	T.ok(got.saved() >= 3, "and saves them")
end

T.section("aiko_model: offline she still answers hub questions")
do
	World.install({})
	local Http = game:GetService("HttpService")
	local ctx = {
		Core = { LOCAL_DIR = "Atsuko Hub", SoundService = game:GetService("SoundService") },
		AikoBrain = Brain,
		AikoModules = { aiko_util = Util, aiko_actions = Actions, aiko_voice = loadmodule("Hub/modules/aiko_voice.lua"), aiko_cloud = Cloud, aiko_knowledge = Knowledge },
		AikoPersona = PERSONA,
		AikoPacks = { hub = HUB, luau = LUAU },
		S = { prefix = ";", voiceBeta = true, aikoCloud = false },
		LP = game:GetService("Players").LocalPlayer,
		Players = game:GetService("Players"),
		Cmd = { list = {}, by = {}, on = {} },
		jsonEncode = function(v) return Http:JSONEncode(v) end,
		jsonDecode = function(s) return Http:JSONDecode(s) end,
		NoIdle = true,
	}
	Aiko.init(ctx)
	local reply, acts, via = Aiko.reply("how does live view work")
	T.eq(via, "knowledge", "she answers from what she knows")
	T.ok(string.find(reply, "Live view", 1, true) ~= nil or string.find(reply, "hub users", 1, true) ~= nil, reply)
	reply, acts, via = Aiko.reply("what is task.wait")
	T.eq(via, "knowledge")
	reply, acts, via = Aiko.reply("what is the capital of france")
	T.eq(via, "local", "and is honest about the rest")
	local text = Aiko.status()
	T.ok(string.find(text, "Knows", 1, true) ~= nil, "the status says how much she knows: " .. text)
	Aiko.destroy()
end
