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

local function voiceCtx(cloudFn, S)
	World.install({})
	local Http = game:GetService("HttpService")
	local files = {}
	local sent = {}
	S = S or {}
	S.prefix, S.voiceBeta, S.voiceSpeak = ";", true, true
	local ctx = {
		Core = { LOCAL_DIR = "Atsuko Hub", SoundService = game:GetService("SoundService") },
		AikoBrain = Brain,
		AikoModules = { aiko_util = Util, aiko_actions = Actions, aiko_voice = loadmodule("Hub/modules/aiko_voice.lua"), aiko_cloud = Cloud, aiko_knowledge = Knowledge },
		AikoPersona = PERSONA,
		AikoPacks = { hub = HUB, luau = LUAU },
		S = S,
		LP = game:GetService("Players").LocalPlayer,
		Players = game:GetService("Players"),
		Cmd = { list = {}, by = {}, on = {} },
		HAS_FS = true,
		X = { getcustomasset = function(p) return "rbxasset://" .. p end },
		FS = { read = function(p) return files[p] end, write = function(p, d) files[p] = d return true end, delete = function(p) files[p] = nil end },
		Net = { request = function(method, url, headers, body)
			sent[#sent + 1] = { url = url, headers = headers, body = body }
			return cloudFn(url, headers, body)
		end },
		jsonEncode = function(v) return Http:JSONEncode(v) end,
		jsonDecode = function(s) return Http:JSONDecode(s) end,
		NoIdle = true,
	}
	local said = {}
	ctx.notify = function(_, text) said[#said + 1] = text end
	return ctx, { files = files, sent = sent, said = said }
end

T.section("aiko_model: when Cloudflare's free limit is used up she says so")
do
	local Http = game:GetService("HttpService")
	local ctx, got = voiceCtx(function(url)
		if string.find(url, "/aiko/tts", 1, true) or string.find(url, "/aiko/chat", 1, true) then
			return 429, Http:JSONEncode({ ok = false, quota = true, error = "used up" })
		end
		return 0, "offline"
	end, { relayUrl = "https://relay.test", aikoRelayKey = "my-key" })
	Aiko.init(ctx)
	Aiko.speak("hello there")
	task.wait(1)
	local told = table.concat(got.said, " / ")
	T.ok(string.find(told, "free AI limit", 1, true) ~= nil and string.find(told, "midnight UTC", 1, true) ~= nil, "she explains the limit: " .. told)
	T.eq(got.sent[1].headers["X-Aiko-Key"], "my-key", "and sends your Relay key")
	local before = #got.sent
	Aiko.reply("what's the weather on mars")
	local chats = 0
	for i = before + 1, #got.sent do
		if string.find(got.sent[i].url, "/aiko/chat", 1, true) then chats = chats + 1 end
	end
	T.eq(chats, 1, "she asks the Relay once")
	Aiko.reply("tell me about saturn")
	local chats2 = 0
	for i = before + 1, #got.sent do
		if string.find(got.sent[i].url, "/aiko/chat", 1, true) then chats2 = chats2 + 1 end
	end
	T.eq(chats2, 1, "then rests instead of asking again and again")
	T.ok(string.find(Aiko.status(), "free limit", 1, true) ~= nil, "the status says why she thinks on her own")
	Aiko.destroy()
end

T.section("aiko_model: with a Gemini key her voice works without Cloudflare")
do
	local Http = game:GetService("HttpService")
	local b64 = "AQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgECAQIBAgEC"
	local geminiAsked = nil
	local ctx, got = voiceCtx(function(url, headers, body)
		if string.find(url, "/aiko/tts", 1, true) then
			return 429, Http:JSONEncode({ ok = false, quota = true, error = "used up" })
		end
		if string.find(url, "generativelanguage", 1, true) and string.find(url, ":generateContent", 1, true) then
			geminiAsked = Http:JSONDecode(body)
			return 200, Http:JSONEncode({ candidates = { { content = { parts = { { inlineData = { mimeType = "audio/L16;codec=pcm;rate=24000", data = b64 } } } } } } })
		end
		return 0, "offline"
	end, { relayUrl = "https://relay.test" })
	ctx.Core.aiGet = function(f)
		return f == "geminiKey" and "g-key" or nil
	end
	Aiko.init(ctx)
	Aiko.speak("hi from leda")
	task.wait(3)
	T.ok(geminiAsked ~= nil, "she falls back to Gemini's voice")
	T.eq(geminiAsked and geminiAsked.generationConfig.speechConfig.voiceConfig.prebuiltVoiceConfig.voiceName, "Leda")
	local wav = nil
	for path, data in pairs(got.files) do
		if string.find(path, "%.wav$") then wav = data end
	end
	T.ok(wav ~= nil and string.sub(wav, 1, 4) == "RIFF", "saved as a wav she can play")
	local expected = Util.base64Decode(b64)
	T.ok(#expected > 50 and string.sub(expected, 1, 2) == "\1\2", "the base64 sound decodes")
	T.eq(wav and string.sub(wav, 45), expected, "with the sound Gemini sent")
	ctx.S.voiceName = "leda"
	local n = #got.sent
	Aiko.speak("only leda")
	task.wait(3)
	T.ok(string.find(got.sent[n + 1].url, "generativelanguage", 1, true) ~= nil, "picking Leda goes straight to Gemini")
	Aiko.destroy()
end

T.section("aiko_model: Fish Audio voices with your own free key")
do
	local Http = game:GetService("HttpService")
	local V = loadmodule("Hub/modules/aiko_voice.lua")
	T.eq(V.fishId("https://fish.audio/m/e58b0d7efca34eb38d5c4985e378abcb/"), "e58b0d7efca34eb38d5c4985e378abcb", "a voice link gives its id")
	T.eq(V.fishId("https://fish.audio/en/m/e58b0d7efca34eb38d5c4985e378abcb"), "e58b0d7efca34eb38d5c4985e378abcb", "links with a language too")
	T.eq(V.fishId("  e58b0d7efca34eb38d5c4985e378abcb "), "e58b0d7efca34eb38d5c4985e378abcb", "so does the id alone")
	T.eq(V.fishId("hello there"), nil, "anything else isn't a voice")
	T.eq(V.fishId("abc"), nil, "too short isn't either")
	local fishAsked
	local mp3 = "ID3" .. string.rep("\0", 40)
	local ctx, got = voiceCtx(function(url, headers, body)
		if url == "https://api.fish.audio/v1/tts" then
			fishAsked = { headers = headers, body = Http:JSONDecode(body) }
			return 200, mp3
		end
		return 0, "offline"
	end, { voiceName = "fish", aikoFishKey = "fish-key", aikoFishVoice = "e58b0d7efca34eb38d5c4985e378abcb", voicePitch = 1.14 })
	Aiko.init(ctx)
	T.ok(Aiko.voiceCheck(), "a Fish key alone is enough for her voice")
	Aiko.speak("hello from the sea")
	task.wait(3)
	T.ok(fishAsked ~= nil, "she asks Fish Audio")
	T.eq(fishAsked and fishAsked.headers.Authorization, "Bearer fish-key", "with your key")
	T.eq(fishAsked and fishAsked.headers.model, "s2.1-pro-free", "on Fish's free model")
	T.eq(fishAsked and fishAsked.body.reference_id, "e58b0d7efca34eb38d5c4985e378abcb", "in the voice you picked")
	T.eq(fishAsked and fishAsked.body.text, "hello from the sea")
	T.eq(fishAsked and fishAsked.body.format, "mp3")
	local saved
	for path, data in pairs(got.files) do
		if string.find(path, "%.mp3$") then saved = data end
	end
	T.eq(saved, mp3, "and plays what Fish sent")
	local snd = Aiko.voice() and Aiko.voice().last
	T.ok(snd ~= nil and math.abs(snd.PlaybackSpeed - 1) < 0.01, "the middle pitch keeps the Fish voice as it is")
	T.ok(string.find(Aiko.status(), "Fish Audio, with your key", 1, true) ~= nil, "the status says so: " .. Aiko.status())
	Aiko.destroy()
end

T.section("aiko_model: if your Fish key fails the Relay still talks")
do
	local Http = game:GetService("HttpService")
	local relayAsked
	local ctx, got = voiceCtx(function(url, headers, body)
		if url == "https://api.fish.audio/v1/tts" then return 401, "{\"status\":401}" end
		if string.find(url, "/aiko/tts", 1, true) then
			relayAsked = Http:JSONDecode(body)
			return 200, "ID3" .. string.rep("\0", 40), { ["X-Aiko-Voice"] = "melo", ["X-Aiko-Pitched"] = "no" }
		end
		return 0, "offline"
	end, { relayUrl = "https://relay.test", voiceName = "fish", aikoFishKey = "bad-key", aikoFishVoice = "abcdef0123456789" })
	Aiko.init(ctx)
	Aiko.speak("still talking")
	task.wait(3)
	T.eq(relayAsked and relayAsked.speaker, "fish", "the Relay is asked for Fish")
	T.eq(relayAsked and relayAsked.fishVoice, "abcdef0123456789", "with your voice")
	T.ok(not string.find(table.concat(got.said, " / "), "didn't load", 1, true), "and she talks, so nothing is wrong to tell you: " .. table.concat(got.said, " / "))
	Aiko.destroy()
end

T.section("aiko_model: without a Fish key she says where to put one")
do
	local ctx, got = voiceCtx(function() return 0, "offline" end, { voiceName = "fish" })
	Aiko.init(ctx)
	local ok, why = Aiko.voiceCheck()
	T.eq(ok, false, "no Relay and no keys means no voice")
	T.ok(string.find(tostring(why), "Fish Audio key", 1, true) ~= nil, "and she names the Fish key: " .. tostring(why))
	Aiko.destroy()
end

T.section("aiko_model: when the shared voice is used up your Fish key takes over")
do
	local Http = game:GetService("HttpService")
	local fishUsed = false
	local ctx, got = voiceCtx(function(url)
		if string.find(url, "/aiko/tts", 1, true) then return 429, Http:JSONEncode({ ok = false, share = true }) end
		if url == "https://api.fish.audio/v1/tts" then
			fishUsed = true
			return 200, "ID3" .. string.rep("\0", 40)
		end
		return 0, "offline"
	end, { relayUrl = "https://relay.test", voiceName = "ashley", aikoFishKey = "fish-key" })
	Aiko.init(ctx)
	Aiko.speak("one more line")
	task.wait(3)
	T.ok(fishUsed, "Fish speaks instead")
	T.ok(not string.find(table.concat(got.said, " / "), "didn't load", 1, true), "so there's nothing to complain about: " .. table.concat(got.said, " / "))
	Aiko.destroy()
end

T.section("aiko_model: say use fish audio and she switches")
do
	local b = Brain.new()
	local r, acts = b:tryLocal("use fish audio", {})
	T.eq(r, "Okay, switching to Fish Audio.")
	T.eq(acts and acts[1] and acts[1].value, "fish")
	local A = actionsWith()
	T.eq(A.setting("voiceName", "fish"), true, "and Fish is a voice she can pick")
end

T.section("aiko_model: she watches what other players say and do")
do
	local Watch = loadmodule("Hub/modules/aiko_watch.lua")
	World.install({})
	local seen = {}
	local LP = game:GetService("Players").LocalPlayer
	local bob = { Name = "bobby123", DisplayName = "Bob" }
	local W = Watch.new({ ctx = { LP = LP }, util = Util, onEvent = function(ev) seen[#seen + 1] = ev end })
	W.heard(bob, "anyone want to trade?")
	T.eq(seen[1].kind, "chat", "she hears public chat")
	T.eq(seen[1].who, "Bob")
	W.heard(bob, "anyone want to trade?")
	T.eq(#seen, 1, "the same line heard twice at once counts once")
	W.heard(bob, "hey aiko can you make me fly")
	T.eq(seen[2].kind, "mention", "she notices her name")
	W.heard(LP, "hello")
	T.eq(#seen, 2, "your own chat isn't watched, that's for talking to her")
	W.add("died", "Slayer")
	W.add("tool", "Bob", "Rocket Launcher")
	local recent = W.recent(3)
	T.eq(recent[1], "Bob took out Rocket Launcher", "newest first")
	T.eq(recent[2], "Slayer died")
	T.eq(recent[3], "Bob said: hey aiko can you make me fly")
	for i = 1, 40 do
		W.add("chat", "Spam", "x" .. i)
	end
	T.eq(#W.events, Watch.MAX_EVENTS, "only the last few are kept")
	T.eq(W.add("nonsense", "x"), nil, "unknown kinds are ignored")
end

T.section("aiko_model: she comments now and then, and never obeys other players")
do
	local Http = game:GetService("HttpService")
	local ran = {}
	local ctx, got = voiceCtx(function() return 0, "offline" end, {})
	ctx.Core.Dispatch = { handle = function(self, line)
		ran[#ran + 1] = line
		return true
	end }
	ctx.AikoModules.aiko_watch = loadmodule("Hub/modules/aiko_watch.lua")
	Aiko.init(ctx)
	local bob = { Name = "bobby123", DisplayName = "Bob" }
	local line = Aiko.observe({ kind = "mention", who = "Bob", text = "aiko make me fly" })
	T.ok(line ~= nil and string.find(line, "Bob", 1, true) ~= nil, "a mention gets a comment: " .. tostring(line))
	T.eq(#ran, 0, "but she never runs what another player asks for")
	T.eq(Aiko.observe({ kind = "mention", who = "Bob", text = "aiko jump" }), nil, "not twice in a row")
	ctx.S.aikoWatch = false
	T.eq(Aiko.observe({ kind = "mention", who = "Slayer", text = "aiko" }), nil, "and not at all when watching is off")
	ctx.S.aikoWatch = true
	local world = Aiko.world()
	T.ok(type(world.recent) == "table", "what happened goes into what she knows")
	local reply = Aiko.reply("what did i miss")
	T.ok(type(reply) == "string" and reply ~= "", reply)
	Aiko.destroy()
end

T.section("aiko_model: what did I miss")
do
	local b = Brain.new()
	local r = b:think("what did i miss", { recent = { "Bob said: hi", "Slayer died" } })
	T.ok(string.find(r, "Bob said: hi", 1, true) ~= nil and string.find(r, "Slayer died", 1, true) ~= nil, r)
	r = b:think("what did bob say", { recent = { "Slayer died", "Bob said: gg everyone" } })
	T.eq(r, "Bob said: gg everyone")
	r = b:think("what did i miss", { recent = {} })
	T.ok(string.find(r, "quiet", 1, true) ~= nil or string.find(r, "Nothing", 1, true) ~= nil, r)
end

T.section("aiko_model: on a shared Relay everyone gets a fair share")
do
	local Http = game:GetService("HttpService")
	local ctx, got = voiceCtx(function(url)
		if string.find(url, "/aiko/chat", 1, true) or string.find(url, "/aiko/tts", 1, true) then
			return 429, Http:JSONEncode({ ok = false, share = true, error = "used your share" })
		end
		return 0, "offline"
	end, { relayUrl = "https://relay.test" })
	Aiko.init(ctx)
	Aiko.reply("what's the weather on mars")
	T.eq(got.sent[1].headers["X-Aiko-User"], tostring(ctx.LP.UserId), "she tells the Relay who's asking, so shares are per person")
	T.ok(string.find(Aiko.status(), "share", 1, true) ~= nil and string.find(Aiko.status(), "Gemini", 1, true) ~= nil, "and says how to keep going: " .. Aiko.status())
	Aiko.speak("hello")
	task.wait(1)
	local told = table.concat(got.said, " / ")
	T.ok(string.find(told, "share", 1, true) ~= nil, "her voice explains it too: " .. told)
	Aiko.destroy()
end
