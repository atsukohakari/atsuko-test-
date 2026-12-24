local World = loadmodule("Testing/mocks/rbx_world.lua")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local Brain = loadmodule("Hub/modules/aiko_brain.lua")
local Aiko = loadmodule("Hub/modules/aiko.lua")
local MODS = {
	aiko_util = loadmodule("Hub/modules/aiko_util.lua"),
	aiko_actions = loadmodule("Hub/modules/aiko_actions.lua"),
	aiko_voice = loadmodule("Hub/modules/aiko_voice.lua"),
	aiko_cloud = loadmodule("Hub/modules/aiko_cloud.lua"),
	aiko_knowledge = loadmodule("Hub/modules/aiko_knowledge.lua"),
}
local Providers = loadmodule("Hub/modules/ai_providers.lua")
local function verified(cfg)
	cfg.brain = "gemini"
	cfg.verified = Providers.stamp(Providers.setup(function(f) return cfg[f] end))
	return cfg
end
local function unlock(e)
	e.genv.AtsukoAIOn = true
	e.genv.__AtsukoAIConfig = verified({ geminiKey = "g-key" })
end
local PERSONA = loadmodule("AikoAI/persona.lua")
local PACKS = { hub = loadmodule("AikoAI/knowledge/hub.lua"), luau = loadmodule("AikoAI/knowledge/luau.lua") }

local function brainWorld()
	return {
		me = { name = "Kai", hp = 80, maxHp = 100, speed = 16, jump = 50 },
		people = { { name = "bobby123", display = "Bob", dist = 42, age = 412 }, { name = "xXSlayerXx", display = "Slayer", dist = 12, age = 30 } },
		session = 754,
		maxPlayers = 12,
		cmds = {
			{ id = "emote", kind = "toggle", name = "Emote" },
			{ id = "fly", kind = "toggle", name = "Fly", offNames = { "unfly" }, usage = "fly [speed]" },
			{ id = "noclip", kind = "toggle", name = "Noclip", offNames = { "clip", "unnoclip" } },
			{ id = "speed", kind = "toggle", name = "Speed", aliases = { "ws", "walkspeed" }, offNames = { "unspeed" } },
			{ id = "jump", kind = "toggle", name = "Jump power", aliases = { "jp" }, offNames = { "unjump" } },
			{ id = "esp", kind = "toggle", name = "ESP", offNames = { "unesp" } },
			{ id = "nofog", kind = "toggle", name = "No fog", offNames = { "fog", "unnofog" } },
			{ id = "follow", kind = "toggle", name = "Follow", needsPlayer = true, offNames = { "unfollow" } },
			{ id = "goto", kind = "action", name = "Go to player", needsPlayer = true, aliases = { "to", "tp", "teleport" } },
			{ id = "serverhop", kind = "action", name = "Server hop", aliases = { "shop", "hop" } },
			{ id = "play", kind = "action", name = "Play music", aliases = { "music", "song" } },
		},
		on = {},
		scripts = { { name = "AK47" }, { name = "Ban Hammer" } },
		game = "Natural Disaster Survival",
		song = "Snowfall",
		playing = true,
		tools = { "Sword" },
		prefix = ";",
	}
end

local function newBrain()
	local n = 0
	return Brain.new({ rand = function(a, b)
		n = n + 1
		return a + (n % (b - a + 1))
	end, now = function()
		return n
	end })
end

T.section("aiko_brain: commands she understands on her own")
do
	local b, w = newBrain(), brainWorld()
	local _, a = b:think("can you make me fly", w)
	T.same(a, { { type = "cmd", name = "fly", state = true } }, "make me fly turns fly on")
	_, a = b:think("turn it off", w)
	T.same(a, { { type = "cmd", name = "fly", state = false } }, "turn it off remembers it was fly")
	_, a = b:think("please turn on esp for me", w)
	T.eq(a[1].name, "esp", "polite words don't get in the way")
	_, a = b:think("disable esp", w)
	T.eq(a[1].state, false, "disable turns it off")
	_, a = b:think("no fog", w)
	T.eq(a[1].state, true, "no fog is a command, not a no")
	_, a = b:think("speed 50", w)
	T.same(a, { { type = "cmd", name = "speed", arg = "50", state = true } }, "speed uses the hub's speed command so the game can't undo it")
	local r
	r, a = b:think("faster", w)
	T.eq(a[1].arg, "66", "faster goes up from the last speed")
	_, a = b:think("jump", w)
	T.same(a, { { type = "player", action = "jump" } }, "jump alone just jumps")
	_, a = b:think("jump power 120", w)
	T.eq(a[1].name, "jump", "jump power with a number sets jump power")
	_, a = b:think("server hop", w)
	T.eq(a[1].name, "serverhop", "server hop isn't a jump")
	_, a = b:think("fly and noclip", w)
	T.eq(#a, 2, "two things at once")
	T.eq(a[2].name, "noclip")
	_, a = b:think("again", w)
	T.eq(#a, 2, "again repeats the last thing")
	r, a = b:think("say hello everyone!", w)
	T.eq(a[1].action, "say")
	T.eq(a[1].target, "hello everyone!", "say keeps the words exactly")
end

T.section("aiko_brain: people, pages, music and scripts")
do
	local b, w = newBrain(), brainWorld()
	local r, a = b:think("follow bob", w)
	T.same(a, { { type = "cmd", name = "follow", arg = "bobby123", state = true } }, "follow finds Bob by display name")
	T.ok(string.find(r, "Bob", 1, true) ~= nil, "and says his name: " .. r)
	_, a = b:think("turn it off", w)
	T.same(a, { { type = "cmd", name = "follow", state = false } }, "turn it off stops following")
	_, a = b:think("teleport me to him", w)
	T.eq(a[1].arg, "bobby123", "him means the last person")
	r, a = b:think("tp to nobody", w)
	T.eq(#a, 0, "no one called that, nothing happens")
	T.ok(string.find(r, "nobody", 1, true) ~= nil, "and she says so: " .. r)
	_, a = b:think("go to settings", w)
	T.same(a, { { type = "hub", action = "page", target = "settings" } }, "go to settings opens the page, it doesn't walk")
	_, a = b:think("open music", w)
	T.eq(a[1].target, "player", "music is the player page")
	_, a = b:think("run ban hammer", w)
	T.same(a, { { type = "hub", action = "run_script", target = "Ban Hammer" } })
	r, a = b:think("run the xyz script", w)
	T.eq(#a, 0, "a script that isn't there doesn't run")
	_, a = b:think("play snowfall", w)
	T.same(a, { { type = "cmd", name = "play", arg = "snowfall", state = true } })
	_, a = b:think("skip song", w)
	T.eq(a[1].target, "next")
	r = b:think("what song is this", w)
	T.eq(r, "This is Snowfall.")
end

T.section("aiko_brain: she talks, remembers and is honest")
do
	local b, w = newBrain(), brainWorld()
	local r, a, tag = b:think("hello", w)
	T.eq(tag, "first", "the first hello introduces her")
	T.eq(#a, 0, "chatting does nothing in the game")
	r, a, tag = b:think("hello", w)
	T.eq(tag, "greet", "after that it's a normal hello")
	r = b:think("call me Kai-chan", w)
	T.ok(string.find(r, "Kai-chan", 1, true) ~= nil, "she keeps your capitals: " .. r)
	r = b:think("whats my name", w)
	T.ok(string.find(r, "Kai-chan", 1, true) ~= nil, "and remembers it")
	local j1 = b:think("tell me a joke", w)
	local j2 = b:think("tell me a joke", w)
	T.ok(j1 ~= j2, "no same joke twice in a row")
	r, a = b:think("how much hp do i have", w)
	T.eq(r, "You're at 80 out of 100 HP.")
	r = b:think("who is here", w)
	T.eq(r, "2 other people here: Bob and Slayer.")
	r = b:think("what game is this", w)
	T.eq(r, "You're in Natural Disaster Survival.")
	r, a, tag = b:think("how do i fly", w)
	T.eq(tag, "how", "a question about a command explains it")
	T.eq(#a, 0, "and doesn't just do it")
	r, a, tag = b:think("i love esp so much", w)
	T.eq(#a, 0, "talking about a command isn't asking for it")
	r, a, tag = b:think("what is the capital of france", w)
	T.eq(tag, "unknown", "she doesn't make things up")
	r, a, tag = b:think("write me a fly script", w)
	T.eq(tag, "script", "she says scripts need a bigger brain")
	T.eq(#a, 0)
	r, a, tag = b:think("", w)
	T.eq(tag, "wake")
	T.ok(#b:history() > 0, "she keeps the last few messages")
	T.ok(#b:history() <= Brain.MAX_TURNS)
	for _, cat in ipairs({ "joke", "greet", "unknown", "fail", "died" }) do
		T.ok(#Brain.LINES[cat] >= 3, cat .. " has a few ways to say it")
	end
	for cat, lines in pairs(Brain.LINES) do
		for _, line in ipairs(lines) do
			T.ok(not string.find(line, "[\128-\255]"), "plain text only in " .. cat)
		end
	end
end

T.section("aiko_brain: reactions wait between each other")
do
	local t = 0
	local b = Brain.new({ now = function()
		return t
	end })
	local w = brainWorld()
	w.me.hp = 12
	local line = b:react("low_hp", w)
	T.ok(line ~= nil and line ~= "", "low health gets a line")
	T.eq(b:react("low_hp", w), nil, "not again right away")
	t = Brain.COOLDOWN.low_hp + 1
	T.ok(b:react("low_hp", w) ~= nil, "but again later")
	T.ok(b:react("died", w) ~= nil)
	T.eq(b:react("nonsense", w), nil, "unknown events are ignored")
end

T.section("aiko_brain: skills that never need the internet")
do
	local b, w = newBrain(), brainWorld()
	local r, a, tag = b:think("what's 12 * 7", w)
	T.eq(tag, "math")
	T.ok(string.find(r, "84", 1, true) ~= nil, "12 times 7 is 84: " .. r)
	r = b:think("what is 15% of 200", w)
	T.ok(string.find(r, "30", 1, true) ~= nil, "percent works: " .. r)
	r = b:think("10 divided by 4", w)
	T.ok(string.find(r, "2.5", 1, true) ~= nil, "decimals work: " .. r)
	r, a, tag = b:think("5 / 0", w)
	T.eq(tag, "math", "dividing by zero gets a joke, not a crash")
	T.eq(Brain.calc("2^10"), 1024)
	T.eq(Brain.calc("(1+2)*3"), 9)
	T.eq(Brain.calc("2+"), nil, "broken sums give nothing")
	T.eq(Brain.mathOf("speed 50"), nil, "a command with a number is not a sum")
	r, a, tag = b:think("speed 50", w)
	T.eq(a[1].name, "speed")
	r, a = b:think("remind me in 5 minutes to drink water", w)
	T.same(a, { { type = "aiko", action = "timer", value = 300, target = "drink water" } }, "a reminder")
	r, a = b:think("remind me to stretch in 30 seconds", w)
	T.eq(a[1].value, 30)
	T.eq(a[1].target, "stretch", "the words can come first too")
	r, a = b:think("set a timer for 2 minutes", w)
	T.eq(a[1].value, 120, "a plain timer")
	r, a = b:think("remind me in 2 days to sleep", w)
	T.eq(#a, 0, "longer than a day is too long")
	r, a = b:think("cancel my timers", w)
	T.eq(a[1].action, "cancel_timers")
	b:think("remember that I love cats", w)
	b:think("my favorite color is Purple", w)
	r = b:think("what's my favorite color", w)
	T.ok(string.find(r, "Purple", 1, true) ~= nil, "she knows your favorite color: " .. r)
	r = b:think("what do you know about me", w)
	T.ok(string.find(r, "you love cats", 1, true) ~= nil, "and says it back to you: " .. r)
	b:think("forget that cats", w)
	r = b:think("what do you know about me", w)
	T.ok(string.find(r, "cats", 1, true) == nil, "forgetting one thing works")
	b:think("forget everything", w)
	T.eq(#b.mem.facts, 0, "and forgetting everything")
	r = b:think("who is closest", w)
	T.ok(string.find(r, "Slayer", 1, true) ~= nil and string.find(r, "12", 1, true) ~= nil, "the closest player and how far: " .. r)
	r = b:think("how far is bob", w)
	T.ok(string.find(r, "42", 1, true) ~= nil, r)
	r = b:think("how old is bob's account", w)
	T.ok(string.find(r, "412", 1, true) ~= nil, r)
	r, a = b:think("follow the closest player", w)
	T.eq(a[1].arg, "xXSlayerXx", "the closest one is followed")
	r = b:think("how long have i been playing", w)
	T.ok(string.find(r, "12 minutes", 1, true) ~= nil, r)
	r = b:think("how full is the server", w)
	T.ok(string.find(r, "3", 1, true) ~= nil and string.find(r, "12", 1, true) ~= nil, r)
	r, a, tag = b:think("dance", w)
	T.eq(tag, "needreanim", "dancing needs a reanimation")
	T.eq(#a, 0, "so nothing happens yet")
	r, a = b:think("wave", w)
	T.same(a, { { type = "cmd", name = "emote", arg = "wave", state = true } }, "a wave works without one")
	w.reanimated = true
	r, a = b:think("do a dance for me", w)
	T.same(a, { { type = "hub", action = "emote", target = "" } }, "reanimated, she picks a random dance")
	r, a = b:think("do the griddy dance", w)
	T.eq(a[1].target, "griddy", "or the one you name")
	r, a = b:think("stop dancing", w)
	T.eq(a[1].action, "emote_stop")
	w.reanimated = false
end

T.section("aiko_brain: games that remember what she asked")
do
	local b, w = newBrain(), brainWorld()
	local r, a, tag = b:think("tell me a riddle", w)
	T.eq(tag, "riddle")
	local p = b.mem.pending
	T.ok(p ~= nil and p.kind == "riddle", "she waits for your answer")
	r, a, tag = b:think("is it a " .. p.answers[1], w)
	T.eq(tag, "right", "the right answer counts")
	T.eq(b.mem.pending, nil)
	b:think("tell me a riddle", w)
	r, a, tag = b:think("potato", w)
	T.eq(tag, "wrong", "a wrong answer gets another try")
	r, a, tag = b:think("i give up", w)
	T.eq(tag, "reveal", "giving up tells you the answer")
	b:think("quiz me", w)
	T.eq(b.mem.pending.kind, "trivia")
	r, a, tag = b:think("fly", w)
	T.eq(a[1] and a[1].name, "fly", "a command in the middle of a game still works")
	T.eq(b.mem.pending, nil, "and ends the game")
	r, a, tag = b:think("rock paper scissors", w)
	T.eq(tag, "rps")
	r, a, tag = b:think("rock", w)
	T.eq(tag, "rps", "she plays back")
	r, a, tag = b:think("magic 8 ball will i win", w)
	T.eq(tag, "ball")
	r = b:think("count to 5", w)
	T.eq(r, "1, 2, 3, 4, 5.")
	r = b:think("repeat after me I am the best", w)
	T.eq(r, "I am the best")
	local r1 = b:think("rate my avatar", w)
	local r2 = b:think("rate my avatar", w)
	T.ok(string.match(r1, "%d+") == string.match(r2, "%d+"), "the same thing gets the same score")
	r, a, tag = b:think("tell me a story", w)
	T.eq(tag, "story")
	T.ok(#r > 40, "a little story: " .. r)
end

T.section("aiko_brain: she gets fond of you, or a bit hurt")
do
	local b, w = newBrain(), brainWorld()
	b:think("hello", w)
	for _ = 1, 7 do
		b:think("you're the best", w)
	end
	T.eq(b:mood(), "fond", "lots of nice words")
	local r, a, tag = b:think("hello", w)
	T.eq(tag, "greet_fond", "she's happy to see you")
	r, a, tag = b:think("do you like me", w)
	T.ok(string.find(r, "favorite", 1, true) ~= nil or string.find(r, "really like", 1, true) ~= nil, r)
	for _ = 1, 8 do
		b:think("you're stupid", w)
	end
	T.eq(b:mood(), "grumpy", "lots of mean words")
	r, a, tag = b:think("how are you", w)
	T.eq(tag, "grumpy")
	T.ok(b:react("player_joined", { joined = "Bob" }) ~= nil, "she notices people joining")
	T.eq(b:react("player_joined", { joined = "Slayer" }), nil, "but not every single one")
end

local function fakeCtx(opts)
	opts = opts or {}
	local Http = game:GetService("HttpService")
	local LP = game:GetService("Players").LocalPlayer
	local ran = {}
	local S = { prefix = ";", voiceBeta = true, voiceSpeak = false, voicePitch = 1.14, voiceWake = true, voiceRoom = opts.room or "", relayUrl = opts.relay or "", sfxVolume = 0.5 }
	local saved = 0
	local files = {}
	local pageTarget
	local requests = {}
	local ctx = {
		Core = {
			loadModule = function(name) if name == "ai_providers" then return Providers end end,
			LOCAL_DIR = "Atsuko Hub",
			Dispatch = { handle = function(self, line)
				ran[#ran + 1] = line
				if opts.refuse then return false end
				return true
			end },
			SoundService = game:GetService("SoundService"),
			OWN_SOUNDS = {},
		},
		AikoBrain = Brain,
		AikoModules = MODS,
		AikoPersona = PERSONA,
		AikoPacks = PACKS,
		S = S,
		LP = LP,
		Players = game:GetService("Players"),
		Cmd = {
			list = { { id = "fly", kind = "toggle", name = "Fly" }, { id = "noclip", kind = "toggle", name = "Noclip" } },
			by = { fly = { id = "fly", kind = "toggle" }, noclip = { id = "noclip", kind = "toggle" } },
			on = {},
		},
		Repo = { entries = { { name = "AK47", path = "Scripts/Hat/AK47.lua" } } },
		Panel = { show = function() end, go = function(id) pageTarget = id end },
		FS = { read = function(p) return files[p] end, write = function(p, d) files[p] = d return true end, delete = function(p) files[p] = nil end },
		NoIdle = true,
		jsonEncode = function(v) return Http:JSONEncode(v) end,
		jsonDecode = function(s)
			local ok, v = pcall(function() return Http:JSONDecode(s) end)
			return ok and v or nil
		end,
		saveSettings = function() saved = saved + 1 end,
		notify = function() end,
		Net = { request = function(method, url, headers, body)
			requests[#requests + 1] = { method = method, url = url, body = body }
			if opts.cloud then return opts.cloud(url, body) end
			return 0, "offline"
		end },
	}
	if opts.aiGet then ctx.Core.aiGet = opts.aiGet end
	return ctx, { ran = ran, saved = function() return saved end, files = files, page = function() return pageTarget end, requests = requests }
end

T.section("aiko: the mic room code can't be guessed")
do
	World.install({})
	local ctx, got = fakeCtx({ room = "aiko-1234" })
	Aiko.init(ctx)
	local code = Aiko.ensureRoom()
	T.ok(code ~= "aiko-1234", "an old four digit code is replaced: " .. tostring(code))
	T.ok(#code >= 20, "the new one is long")
	T.ok(string.match(code, "^aiko%-%x+$") ~= nil, "letters and numbers only")
	T.eq(ctx.S.voiceRoom, code, "and it's saved")
	T.ok(got.saved() >= 1)
	T.eq(Aiko.ensureRoom(), code, "it stays the same after that")
	local fresh = Aiko.ensureRoom(true)
	T.ok(fresh ~= code, "a new one can be made on purpose")
	T.eq(Aiko.weakRoom("aiko-0042"), true)
	T.eq(Aiko.weakRoom("short"), true)
	T.eq(Aiko.weakRoom("my-own-long-room-code"), false, "a long code you picked is kept")
	Aiko.destroy()
end

T.section("aiko: wake word and chat")
do
	T.eq(Aiko.parseWake("hey aiko make me fly"), "make me fly", "hey aiko")
	T.eq(Aiko.parseWake("Aiko, jump"), "jump", "aiko comma")
	T.eq(Aiko.parseWake("hey ai open music"), "open music", "hey ai")
	T.eq(Aiko.parseWake("aiko"), "", "bare aiko")
	T.eq(Aiko.parseWake("hey aiko!"), "", "bare hey aiko with a mark")
	T.eq(Aiko.parseWake("hello everyone"), nil, "normal chat ignored")
	T.eq(Aiko.parseWake("aikoism is cool"), nil, "word starting with aiko ignored")
	World.install({})
	local ctx = fakeCtx()
	Aiko.init(ctx)
	T.eq(Aiko.claims("hey aiko jump"), true, "she claims her own messages")
	T.eq(Aiko.claims("hello"), false)
	ctx.S.voiceWake = false
	T.eq(Aiko.claims("hey aiko jump"), false, "not when the wake word is off")
	ctx.S.voiceWake = true
	ctx.S.voiceBeta = false
	T.eq(Aiko.claims("hey aiko jump"), false, "or when the voice feature is off")
	T.eq(Aiko.handleChat("hey aiko jump"), false)
	ctx.S.voiceBeta = true
	T.eq(Aiko.handleChat("hello world"), false, "normal chat ignored")
	T.eq(Aiko.handleChat("hey aiko jump"), true, "wake chat handled")
	Aiko.destroy()
end

T.section("aiko: she does it herself, and says when it fails")
do
	World.install({})
	local ctx, got = fakeCtx()
	Aiko.init(ctx)
	local reply, actions, via, ran = Aiko.reply("make me fly")
	T.eq(via, "local", "a command never needs the internet")
	T.eq(ran, 1)
	T.eq(got.ran[1], ";fly", "dispatched ;fly")
	reply, actions, via, ran = Aiko.reply("turn it off")
	T.eq(got.ran[2], ";unfly", "and off again")
	reply, actions, via, ran = Aiko.reply("set speed to 85")
	local hum = game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	T.eq(hum.WalkSpeed, 85, "without a speed command she sets it on your humanoid")
	reply, actions, via, ran = Aiko.reply("sit down")
	T.eq(hum.Sit, true, "humanoid sitting")
	Aiko.reply("open music")
	T.eq(got.page(), "player", "switched to the music page")
	T.eq(#got.requests, 0, "with no Relay nothing is sent anywhere")
	Aiko.destroy()

	World.install({})
	local ctx2 = fakeCtx({ refuse = true })
	Aiko.init(ctx2)
	reply, actions, via, ran = Aiko.reply("noclip")
	T.eq(ran, 0, "the hub said no")
	local honest = false
	for _, line in ipairs(Brain.LINES.fail) do
		if line == reply then honest = true end
	end
	T.ok(honest, "so she says it didn't work: " .. tostring(reply))
	Aiko.destroy()
end

T.section("aiko: the bigger brain answers what she can't")
do
	World.install({})
	local Http = game:GetService("HttpService")
	local asked = 0
	local ctx, got = fakeCtx({ relay = "https://relay.test", cloud = function(url, body)
		if string.find(url, "/aiko/chat", 1, true) then
			asked = asked + 1
			local sent = Http:JSONDecode(body)
			T.ok(type(sent.history) == "table", "she sends what you talked about")
			T.ok(type(sent.context) == "table" and sent.context.player ~= nil, "and what's going on in the game")
			return 200, Http:JSONEncode({ ok = true, reply = "Paris. Even I know that one.", actions = { { type = "evil" }, { type = "cmd", name = "noclip", state = true } } })
		end
		return 0, "offline"
	end })
	Aiko.init(ctx)
	local reply, actions, via = Aiko.reply("what is the capital of france")
	T.eq(via, "relay")
	T.eq(reply, "Paris. Even I know that one.")
	T.eq(#actions, 1, "only real actions are kept")
	T.eq(got.ran[1], ";noclip")
	reply, actions, via = Aiko.reply("make me fly")
	T.eq(via, "local", "a command is still done right here")
	T.eq(asked, 1, "without asking the Relay")
	ctx.S.aikoCloud = false
	reply, actions, via = Aiko.reply("what is the capital of spain")
	T.eq(via, "local", "with the bigger brain off she answers herself")
	T.eq(asked, 1)
	Aiko.destroy()

	World.install({})
	local ctx2 = fakeCtx({ relay = "https://relay.test" })
	Aiko.init(ctx2)
	reply, actions, via = Aiko.reply("what is the capital of france")
	T.eq(via, "local", "when the Relay is down she still answers")
	T.ok(type(reply) == "string" and reply ~= "")
	Aiko.destroy()
end

T.section("aiko: she remembers your name between games")
do
	World.install({})
	local ctx, got = fakeCtx()
	Aiko.init(ctx)
	Aiko.reply("call me Kai")
	Aiko.destroy()
	local saved = got.files["Atsuko Hub/aiko.json"]
	T.ok(type(saved) == "string" and string.find(saved, "Kai", 1, true) ~= nil, "saved in aiko.json")
	local ctx2 = fakeCtx()
	ctx2.FS = ctx.FS
	Aiko.init(ctx2)
	local reply = Aiko.reply("whats my name")
	T.ok(string.find(reply, "Kai", 1, true) ~= nil, "and knows it next time: " .. tostring(reply))
	Aiko.destroy()
end

T.section("aiko: she ignores what she said herself")
do
	World.install({})
	local ctx = fakeCtx()
	Aiko.init(ctx)
	Aiko.execPlayer({ action = "say", target = "aiko is the best" })
	T.eq(Aiko.handleChat("aiko is the best"), true, "her own chat line is swallowed, not answered")
	Aiko.destroy()
end

T.section("aiko: reactions only with the voice feature on")
do
	World.install({})
	local ctx = fakeCtx()
	local said = {}
	ctx.notify = function(title, text)
		said[#said + 1] = text
	end
	Aiko.init(ctx)
	ctx.S.voiceBeta = false
	T.eq(Aiko.react("died"), nil, "off means quiet")
	ctx.S.voiceBeta = true
	ctx.S.aikoReact = false
	T.eq(Aiko.react("died"), nil, "and reacting can be turned off by itself")
	ctx.S.aikoReact = true
	T.ok(Aiko.react("died") ~= nil, "on, she says something")
	T.eq(#said, 1, "on the island")
	Aiko.destroy()
end

T.section("aiko: every voice line gets its own file, so she never repeats an old one")
do
	World.install({})
	local Http = game:GetService("HttpService")
	local pitched = "no"
	local sent = {}
	local ctx, got = fakeCtx({ relay = "https://relay.test", cloud = function(url, body)
		if string.find(url, "/aiko/tts", 1, true) then
			sent[#sent + 1] = Http:JSONDecode(body)
			return 200, "ID3" .. string.rep("x", 40) .. #sent, { ["X-Aiko-Pitched"] = pitched, ["X-Aiko-Voice"] = "luna" }
		end
		return 0, "offline"
	end })
	ctx.S.voiceSpeak = true
	ctx.HAS_FS = true
	ctx.X = { getcustomasset = function(p)
		return "rbxasset://" .. p
	end }
	Aiko.init(ctx)
	local V = Aiko.voice()
	T.eq(Aiko.voiceCheck(), true, "everything a voice needs is here")
	T.eq(Aiko.speak("first line"), true)
	task.wait(3)
	T.eq(Aiko.speak("second line"), true)
	task.wait(3)
	local files = Aiko.voiceFiles()
	T.eq(#files, 2, "two lines, two files")
	T.ok(files[1] ~= files[2], "with different names")
	T.ok(got.files[files[2]] ~= nil, "saved in the hub folder")
	T.eq(sent[1].speaker, "ashley", "she asks for Ashley")
	T.near(sent[1].pitch, 1.14, 1e-6, "with your pitch")
	T.eq(sent[2].text, "second line", "the second line asks for the second text")
	T.eq(V.last and V.last.SoundId, "rbxasset://" .. files[2], "and plays its own file, not the first one")
	T.near(V.last and V.last.PlaybackSpeed, 1.14, 1e-6, "Luna is sped up and pitched up in game")
	pitched = "yes"
	Aiko.speak("third line")
	task.wait(3)
	T.eq(V.last and V.last.PlaybackSpeed, 1, "Ashley comes pitched from the Relay, so no double pitch")
	ctx.S.voiceStyle = "robot"
	Aiko.speak("four")
	task.wait(3)
	T.ok(V.last and V.last:FindFirstChildOfClass("DistortionSoundEffect") ~= nil, "the robot style adds its effects")
	ctx.S.voiceStyle = "chipmunk"
	Aiko.speak("five")
	task.wait(3)
	T.near(V.last and V.last.PlaybackSpeed, 1.3, 1e-6, "chipmunk is faster still")
	files = Aiko.voiceFiles()
	T.eq(#files, Aiko.KEEP_VOICE_FILES, "only the last few files are kept")
	local left = 0
	for path in pairs(got.files) do
		if string.find(path, "aiko_voice_", 1, true) then left = left + 1 end
	end
	T.eq(left, Aiko.KEEP_VOICE_FILES, "old ones are deleted")
	local long = string.rep("This is a long sentence that keeps going. ", 12)
	local before = #sent
	Aiko.speak(long)
	task.wait(60)
	T.ok(#sent - before >= 2, "a long reply is spoken in pieces, not cut off: " .. (#sent - before))
	Aiko.destroy()
	left = 0
	for path in pairs(got.files) do
		if string.find(path, "aiko_voice_", 1, true) then left = left + 1 end
	end
	T.eq(left, 0, "and all of them are removed when the hub closes")
end

T.section("aiko: Test voice says why she can't talk")
do
	World.install({})
	local ctx = fakeCtx()
	Aiko.init(ctx)
	ctx.S.voiceSpeak = true
	local ok, why = Aiko.voiceCheck()
	T.eq(ok, false)
	T.ok(string.find(why or "", "Relay", 1, true) ~= nil, "no Relay link: " .. tostring(why))
	ctx.S.voiceSpeak = false
	ok, why = Aiko.voiceCheck()
	T.ok(string.find(why or "", "Speak out loud", 1, true) ~= nil, tostring(why))
	ctx.S.voiceBeta = false
	ok, why = Aiko.voiceCheck()
	T.ok(string.find(why or "", "Enable Aiko", 1, true) ~= nil, tostring(why))
	Aiko.destroy()
end

T.section("aiko: reminders go off on time")
do
	World.install({})
	local ctx = fakeCtx()
	local said = {}
	ctx.notify = function(title, text)
		said[#said + 1] = text
	end
	Aiko.init(ctx)
	local reply, actions, via, ran = Aiko.reply("remind me in 5 seconds to stretch")
	T.eq(ran, 1, "the timer is set")
	T.eq(#Aiko.timers(), 1)
	task.wait(6)
	T.eq(#Aiko.timers(), 0, "it went off")
	local reminded = false
	for _, line in ipairs(said) do
		if string.find(line, "stretch", 1, true) then reminded = true end
	end
	T.ok(reminded, "and she reminded you: " .. table.concat(said, " / "))
	Aiko.reply("set a timer for 1 minute")
	T.eq(#Aiko.timers(), 1)
	Aiko.reply("cancel my timers")
	T.eq(#Aiko.timers(), 0, "timers can be cancelled")
	local before = #said
	task.wait(61)
	T.eq(#said, before, "a cancelled timer stays quiet")
	Aiko.destroy()
end

T.section("aiko: she thinks with your Gemini key first")
do
	World.install({})
	local Http = game:GetService("HttpService")
	local asked = {}
	local mode = "json"
	local ctx, got = fakeCtx({
		relay = "https://relay.test",
		aiGet = function(field)
			return verified({ geminiKey = "g-key" })[field]
		end,
		cloud = function(url, body)
			if string.find(url, "generativelanguage", 1, true) then
				local d = Http:JSONDecode(body)
				asked[#asked + 1] = d
				if mode == "reasoning" and d.reasoning_effort then
					return 400, "reasoning_effort is not supported"
				end
				return 200, Http:JSONEncode({ choices = { { message = { content = "```json\n{\"reply\":\"Hi from my big brain.\",\"actions\":[],\"remember\":\"has a dog named Mochi\"}\n```" } } } })
			end
			if string.find(url, "/aiko/chat", 1, true) then
				return 200, Http:JSONEncode({ ok = true, reply = "Relay here.", actions = {} })
			end
			return 0, "offline"
		end,
	})
	Aiko.init(ctx)
	local reply, actions, via = Aiko.reply("what's the meaning of life")
	T.eq(via, "gemini", "your key is used first")
	T.eq(reply, "Hi from my big brain.")
	T.eq(asked[1].model, "gemini-3.8-flash", "with the default model")
	T.eq(asked[1].messages[1].role, "system")
	T.ok(string.find(asked[1].messages[1].content, "Aiko", 1, true) ~= nil, "she knows who she is")
	T.ok(string.find(asked[1].messages[1].content, "JSON", 1, true) ~= nil, "and how to answer")
	local facts = Aiko.brain().mem.facts
	T.eq(facts[#facts], "has a dog named Mochi", "what the AI wanted to remember is saved")
	local relayCalls = 0
	for _, r in ipairs(got.requests) do
		if string.find(r.url, "/aiko/chat", 1, true) then relayCalls = relayCalls + 1 end
	end
	T.eq(relayCalls, 0, "the Relay isn't asked")
	mode = "reasoning"
	reply, actions, via = Aiko.reply("tell me something cool")
	T.eq(via, "gemini", "a model that can't think less is asked again without it")
	T.eq(asked[#asked].reasoning_effort, nil)
	ctx.S.aikoGemini = false
	reply, actions, via = Aiko.reply("tell me something else")
	T.eq(via, "relay", "with your key turned off she uses the Relay")
	T.eq(reply, "Relay here.")
	reply, actions, via = Aiko.reply("make me fly")
	T.eq(via, "local", "commands stay instant and free")
	Aiko.destroy()
end

T.section("aiko: what she knows about you is kept between games")
do
	World.install({})
	local ctx, got = fakeCtx()
	Aiko.init(ctx)
	Aiko.reply("remember that I love cats")
	for _ = 1, 3 do
		Aiko.reply("you're the best")
	end
	Aiko.destroy()
	local ctx2 = fakeCtx()
	ctx2.FS = ctx.FS
	Aiko.init(ctx2)
	local reply = Aiko.reply("what do you know about me")
	T.ok(string.find(reply, "cats", 1, true) ~= nil, "she still knows: " .. tostring(reply))
	T.ok(Aiko.brain().mem.affection >= 3, "and still likes you")
	T.eq(Aiko.forget(), true)
	T.eq(#Aiko.brain().mem.facts, 0, "until you make her forget")
	Aiko.destroy()
end

T.section("aiko: Enable Aiko in Settings, AI")
do
	local env = Runner.boot({ seconds = 6, before = unlock })
	local hub, core = env.hub, env.core
	local S = hub.S
	T.eq(S.voiceBeta, false, "voiceBeta is off by default")
	T.eq(S.aikoReact, true, "reactions default on")
	T.eq(S.aikoCloud, true, "the bigger brain defaults on")
	T.eq(S.aikoGemini, true, "your Gemini key is used if you have one")
	T.eq(S.aikoChatty, false, "she doesn't talk by herself unless you want her to")
	T.eq(S.voiceName, "ashley", "Ashley is the voice")
	T.eq(core.AI_NAME, "Aiko", "the AI is called Aiko")
	hub.Panel.show("settings")
	env.run(1)
	hub.Panel.setTab(hub.Pages.settings, 3)
	env.run(1)
	local v = hub.Pages.settings.views[3]
	local found
	for _, d in ipairs(v:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == "Enable Aiko" then
			found = d
			break
		end
	end
	T.ok(found ~= nil, "Settings, AI has Enable Aiko")
	local btn = found
	while btn and not btn:IsA("TextButton") do
		btn = btn.Parent
	end
	T.ok(btn ~= nil, "the Enable Aiko row exists")
	btn.Activated:Fire()
	env.run(0.5)
	T.eq(S.voiceBeta, true, "tapping turns Aiko on")
	T.ok(core.Aiko ~= nil, "Aiko is loaded")
	T.ok(core.Aiko and core.Aiko.brain() ~= nil, "with her own brain")
	T.ok(#S.voiceRoom >= 20, "a long room code is made: " .. tostring(S.voiceRoom))
	btn.Activated:Fire()
	env.run(0.3)
	T.eq(S.voiceBeta, false, "tapping again turns her off")
end

T.section("aiko: the AI page talks with Aiko's own brain once a key is tested")
do
	local env = Runner.boot({ seconds = 6, before = unlock })
	local hub, core = env.hub, env.core
	local before = #env.errors
	hub.Panel.go("ai")
	env.run(2)
	local api = hub.Pages.ai and hub.Pages.ai.api
	T.ok(api ~= nil, "the AI page loads")
	if api then
		T.eq(api.cfg.provider, "aiko", "Aiko is the default")
		T.eq(api.name(), "Aiko", "and that's her name")
		T.eq(api.ready(), true, "ready once a key has been tested")
		api.send("make me fly")
		env.run(1.5)
		local last = api.msgs[#api.msgs]
		T.eq(last and last.role, "assistant", "she answered: " .. tostring(last and last.content))
		T.ok(core.ctx.Cmd.on.fly ~= nil, "and fly is really on")
		api.send("tell me a joke")
		env.run(1.5)
		last = api.msgs[#api.msgs]
		T.eq(last and last.role, "assistant", "she chats too")
	end
	T.eq(#env.errors, before, "no errors: " .. table.concat(env.errors, " / "))
end

T.section("aiko: the AI is off for now")
do
	local env = Runner.boot({ seconds = 4 })
	local hub, core = env.hub, env.core
	local before = #env.errors
	T.eq(core.AI_OFF, true, "the hub ships with the AI off")
	T.eq(core.aiko(), nil, "Aiko never loads")
	T.eq(core.Aiko, nil)
	T.eq(core.mods.aiko, nil, "her module isn't even fetched")
	hub.Panel.go("ai")
	env.run(1)
	T.ok(hub.Panel.page ~= "ai", "the AI page doesn't open")
	T.eq(hub.Pages.ai.api, nil, "and the AI part isn't downloaded")
	hub.Panel.go("settings")
	hub.Panel.setTab(hub.Pages.settings, 3)
	env.run(0.5)
	local enable, off = false, false
	for _, d in ipairs(hub.Pages.settings.views[3]:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == "Enable Aiko" then enable = true end
		if d:IsA("TextLabel") and d.Text == "The AI is off for now." then off = true end
	end
	T.eq(enable, false, "Settings, AI has no Aiko switches")
	T.eq(off, true, "it just says the AI is off")
	T.eq(hub.Ed.aiBtn.Visible, false, "the editor's AI button is hidden")
	T.eq(#env.errors, before, "no errors: " .. table.concat(env.errors, " / ", before + 1))
end
