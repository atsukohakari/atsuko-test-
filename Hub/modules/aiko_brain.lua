local Brain = {}
Brain.__index = Brain

Brain.NAME = "Aiko"
Brain.MAX_TURNS = 12
Brain.COOLDOWN = { low_hp = 40, died = 15, joined = 600, back = 20 }

local function trim(s)
	s = tostring(s or "")
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function lower(s)
	return string.lower(tostring(s or ""))
end

local function norm(s)
	s = lower(s)
	s = string.gsub(s, "'", "")
	s = string.gsub(s, "[^%w%s%.]", " ")
	s = string.gsub(s, "%.+%s", " ")
	s = string.gsub(s, "%.+$", "")
	s = string.gsub(s, "%s+", " ")
	return trim(s)
end

local function has(w, phrase)
	return string.find(" " .. w .. " ", " " .. phrase .. " ", 1, true) ~= nil
end

local function any(w, list)
	for _, p in ipairs(list) do
		if has(w, p) then return p end
	end
	return nil
end

local function starts(w, list)
	for _, p in ipairs(list) do
		if w == p or string.sub(w, 1, #p + 1) == p .. " " then return p end
	end
	return nil
end

local function after(w, phrase)
	local padded = " " .. w .. " "
	local i, j = string.find(padded, " " .. phrase .. " ", 1, true)
	if not i then return nil end
	return trim(string.sub(padded, j + 1))
end

local function number(w)
	local n = string.match(" " .. w .. " ", "%s(%-?%d+%.?%d*)%s")
	return n and tonumber(n) or nil
end

local function words(w)
	local n = 0
	for _ in string.gmatch(w, "%S+") do
		n += 1
	end
	return n
end

local function oneOf(w, list)
	for _, p in ipairs(list) do
		if w == p then return p end
	end
	return nil
end

local function cap(s)
	s = tostring(s or "")
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end

local function listText(items, max)
	max = max or 5
	local out = {}
	for i = 1, math.min(#items, max) do
		out[#out + 1] = tostring(items[i])
	end
	local more = #items - #out
	local text
	if #out <= 1 then
		text = out[1] or ""
	else
		text = table.concat(out, ", ", 1, #out - 1) .. " and " .. out[#out]
	end
	if more > 0 then
		text = table.concat(out, ", ") .. " and " .. more .. " more"
	end
	return text
end

local POLITE = {
	"hey aiko", "hi aiko", "ok aiko", "okay aiko", "aiko", "hey", "please", "pls", "plz", "can you", "could you", "would you", "will you",
	"can u", "could u", "i want you to", "i need you to", "go ahead and", "now", "ok", "okay", "yo", "um", "uh", "just", "quickly",
}
local TAIL = { "please", "pls", "plz", "for me", "now", "aiko", "right now", "thanks", "thank you", "real quick", "rn" }
local QUESTION = { "how", "what", "whats", "why", "when", "where", "who", "whos", "which", "is", "are", "does", "did", "do you know" }
local STOP_WORDS = { me = true, to = true, the = true, a = true, an = true, player = true, named = true, called = true, guy = true, girl = true, person = true, user = true, over = true, at = true, with = true, my = true, friend = true, please = true, pls = true, now = true, near = true, next = true, behind = true, go = true, i = true, him = true, her = true, them = true, ["and"] = true, of = true, on = true }
local OFF_WORDS = { "off", "stop", "disable", "deactivate", "no more", "turn off", "quit", "cancel", "dont" }
local VERBS = { "turn", "enable", "activate", "use", "start", "put", "want", "need", "give", "make", "do", "toggle", "switch", "get", "go", "try" }
local STEM = {
	flying = "fly", spinning = "spin", floating = "float", swimming = "swim", noclipping = "noclip", orbiting = "orbit",
	freezing = "freeze", jumping = "jump", sitting = "sit", glowing = "esp", spectating = "spectate", watching = "watch",
}
local UP = { "faster", "go faster", "even faster", "quicker", "speed up", "higher", "jump higher", "more", "even more", "more speed", "faster faster" }
local DOWN = { "slower", "go slower", "even slower", "slow down", "lower", "less", "too fast", "slower please" }
local ME_WORDS = { "him", "her", "them", "that guy", "that person", "that player", "they" }

local PAGES = {
	{ id = "home", words = { "home", "main page", "start" } },
	{ id = "scripts", words = { "scripts", "script list", "main scripts" } },
	{ id = "commands", words = { "commands", "command list", "cmds" } },
	{ id = "player", words = { "music", "music player", "songs", "player page" } },
	{ id = "ai", words = { "ai", "ai page", "chat page" } },
	{ id = "running", words = { "running", "running page" } },
	{ id = "players", words = { "players", "player list", "people" } },
	{ id = "settings", words = { "settings", "options", "setting" } },
	{ id = "emotes", words = { "emotes", "dances" } },
	{ id = "editor", words = { "editor", "code editor" } },
}

local SYN = {
	["flying"] = "fly", ["fly mode"] = "fly", ["walk through walls"] = "noclip", ["no clip"] = "noclip",
	["infinite jump"] = "infjump", ["inf jump"] = "infjump", ["infinite jumps"] = "infjump",
	["see through walls"] = "xray", ["wall hack"] = "esp", ["see players"] = "esp",
	["fps boost"] = "boostfps", ["less lag"] = "boostfps", ["anti lag"] = "boostfps", ["boost fps"] = "boostfps",
	["anti afk"] = "antiafk", ["anti fling"] = "antifling", ["anti void"] = "antivoid", ["no sitting"] = "antisit",
	["full bright"] = "fullbright", ["brightness"] = "fullbright", ["no fog"] = "nofog", ["remove fog"] = "nofog",
	["server hop"] = "serverhop", ["new server"] = "serverhop", ["different server"] = "serverhop",
	["rejoin"] = "rejoin", ["smooth fly"] = "smoothfly", ["free cam"] = "freecam", ["click teleport"] = "clicktp",
	["click tp"] = "clicktp", ["lay down"] = "lay", ["lie down"] = "lay", ["edge jump"] = "edgejump",
	["save my spot"] = "savepos", ["save spot"] = "savepos", ["load my spot"] = "loadpos", ["load spot"] = "loadpos",
	["tp walk"] = "tpwalk", ["head sit"] = "headsit", ["sit on"] = "headsit", ["spectate"] = "view", ["watch"] = "view",
	["fix camera"] = "fixcam", ["fix my camera"] = "fixcam", ["instant prompts"] = "instantprompts",
}
local RISKY = {
	to = true, re = true, pos = true, fs = true, fc = true, rj = true, shop = true, hop = true, play = true, music = true,
	song = true, jump = true, sit = true, reset = true, respawn = true, time = true, view = true, watch = true, light = true,
	check = true, hats = true, add = true, stats = true, fps = true, ping = true, emote = true, tp = true, teleport = true,
	["goto"] = true, follow = true, walkto = true, speed = true, ws = true, jp = true, skip = true, nextsong = true, wp = true,
	grav = true, align = true, reload = true, float = true, spin = true, freeze = true, orbit = true, swim = true, lay = true,
}
local SAFE_SHORT = { spin = true, float = true, freeze = true, swim = true, orbit = true, lay = true, align = true, light = true }

Brain.LINES = {
	wake = { "Yes? I'm listening.", "You called? I'm here.", "Mhm? What do you need?", "Present. What are we doing?", "Aiko, reporting for duty." },
	greet = {
		"Hi {name}. I was just sitting here being very smart. What's up?",
		"Oh, hey {name}. You rang?",
		"Hello hello. Aiko is online and only a little chaotic.",
		"Hi! Tell me a command or just talk to me, I'm not picky.",
		"Hey {name}. I missed you. Statistically.",
	},
	first = {
		"Hi {name}, I'm Aiko. I live in your hub now. I can fly you around, follow people, play music, or just chat.",
		"Oh, a new face. I'm Aiko! Ask me to do stuff, like make me fly, or just talk to me.",
	},
	howareyou = {
		"Running great. Zero bugs today, that I know of.",
		"Pretty good! My brain is a few hundred lines of Luau, but they're happy lines.",
		"I'm good. A little bored. Give me something to do.",
		"Fantastic, thanks for asking. Nobody ever asks the AI.",
	},
	whoami = {
		"I'm Aiko, the little AI living in Atsuko Hub. I run commands, move you around, and talk too much.",
		"Aiko. I live in your hub. Rent free, technically.",
		"I'm Aiko! Part assistant, part gremlin.",
	},
	maker = {
		"Atsuko Hakari made me. Built with love and a worrying amount of Luau.",
		"Atsuko made me. I'm told I was a good idea.",
	},
	thanks = {
		"Anytime.",
		"You're welcome. I'll put it on your tab.",
		"Of course. That's what I'm here for.",
		"No problem. It's literally my only job.",
	},
	praise = {
		"I know. But it's nice to hear it.",
		"Thank you! I'll try to stay this impressive.",
		"Stop, you'll make my code blush.",
		"Finally, someone who appreciates me.",
	},
	love = {
		"Aw. I like you too. You're my favorite player in this server.",
		"That's sweet. Saving that to memory. Until you leave, anyway.",
		"Love you too. As much as a script can.",
	},
	insult = {
		"Rude. I'm going to remember that. For about ten messages.",
		"Wow. And I was about to say something nice.",
		"That hurt my feelings. Good thing I don't have any.",
		"I'm doing my best with a very small brain, okay?",
	},
	quiet = { "Fine. Quiet mode. Mostly.", "Okay, okay. Zipping it.", "Shutting up. Starting now. Okay, now." },
	joke = {
		"I tried to tell a joke about lag, but it showed up five seconds late.",
		"I'd tell you a UDP joke, but you might not get it.",
		"Why did the script go to therapy? Too many unresolved dependencies.",
		"What's a ghost's favorite command? Noclip, obviously.",
		"I asked the server for a joke. It timed out.",
		"Parallel lines have so much in common. Shame they'll never meet.",
		"My favorite workout is infinite jump. Very low effort.",
	},
	bored = {
		"Bored? Want me to make you fly? Fly fixes everything.",
		"We could spin in circles. Say spin. I dare you.",
		"Let's do something. Say follow and someone's name.",
		"Same. Want noclip so we can walk through every wall?",
	},
	sad = {
		"Aw, come here. I can't hug, but I can make you fly. That's almost the same.",
		"Sorry it's a rough day. I'm here if you want to talk, or just hang out.",
		"That's okay. Bad days end. Want me to put some music on?",
	},
	tired = { "Go to sleep. The game will still be here. Probably.", "Sleep is important. Even I take breaks between messages." },
	bye = { "Bye {name}! Don't forget me.", "See you later. I'll be here, staring at nothing.", "Good night! Drink some water first." },
	real = {
		"I'm an AI. A small one. But real enough to judge your avatar.",
		"Real? I'm a few hundred lines of code with a lot of confidence.",
		"Not human. I don't even have legs, you do all the walking.",
	},
	age = { "I was born the first time you opened this hub. So, young.", "Old enough to run your commands. Young enough to skip taxes." },
	fav = {
		"My favorite command is fly. Gravity is more of a suggestion.",
		"Favorite color? Whatever the hub's accent is. I'm loyal.",
		"Favorite game? This one, because you're in it.",
	},
	laugh = { "I know, I'm hilarious.", "Glad someone laughs at my jokes.", "Heh." },
	sorry = { "It's okay. I forgive you. This time.", "Don't worry about it." },
	yes = { "Cool.", "Okay!", "Nice.", "Great." },
	no = { "Okay, fine.", "Your loss.", "Alright." },
	sing = { "La la la. That's all I've got. Want me to play a real song instead?", "I'd sing, but I don't want to clear the server." },
	fact = {
		"Roblox came out in 2006. It's older than a lot of the people playing it.",
		"Octopuses have three hearts. I have zero. We're very different.",
		"Honey never goes bad. Unlike my jokes.",
		"A day on Venus is longer than its year.",
		"Bananas are berries, but strawberries aren't. Nobody knows why.",
	},
	help = {
		"I can turn commands on and off, like fly or noclip, take you to people, follow them, change your speed, play music, open pages and run scripts. Or we can just talk.",
		"Try: make me fly, follow and a name, speed 50, open music, skip song, reset me, or tell me a joke.",
	},
	script = {
		"Writing whole scripts needs a bigger brain than mine. Switch the AI page to Gemini in AI settings, it's great at that.",
		"I can't write scripts yet, my brain is too small. Gemini on the AI page can, if you add a free key.",
	},
	unknown = {
		"I don't know that one. My brain does commands and small talk, not homework.",
		"Hmm, that's outside my tiny brain. Ask me to do something in the game instead?",
		"No idea, honestly. When the Relay is set up I get a bigger brain for questions like that.",
		"I'd only be making it up, and I don't want to lie to you. Try asking another way?",
	},
	confused = { "I didn't catch that. Try something like make me fly or follow and a name.", "Say that again? Short and simple works best for me." },
	fail = {
		"Hmm, that didn't work. Maybe the game blocked it.",
		"I tried, but it didn't go through. Sorry.",
		"That one failed on me. Want to try again?",
	},
	on = { "{Cmd} on.", "Done, {cmd} is on.", "Okay, {cmd}!", "There you go, {cmd} on." },
	off = { "{Cmd} off.", "Turned {cmd} off.", "Okay, no more {cmd}." },
	value = { "{Cmd} set to {n}.", "Okay, {cmd} at {n}.", "{Cmd} is now {n}." },
	ran = { "Done.", "On it.", "Okay, {cmd}.", "Doing {cmd}." },
	fly = { "Wheee. Fly is on.", "Fly on. Look up and go.", "You can fly now. Try not to hit the sky." },
	noclip = { "Noclip on. Walls are just suggestions now.", "Noclip on. Go haunt something." },
	follow = { "Following {p}. Don't make it weird.", "Okay, sticking to {p} like glue.", "On {p}'s tail." },
	unfollow = { "Stopped following.", "Okay, I'll leave them alone." },
	["goto"] = { "Teleporting you to {p}.", "Zoom. You're next to {p} now.", "There, right behind {p}." },
	walk = { "Walking over to {p}.", "On my way to {p}." },
	look = { "Looking at {p}. Stare harder.", "Eyes on {p}." },
	view = { "Watching {p}. Very sneaky.", "Camera on {p}." },
	orbit = { "Orbiting {p}. Spin spin.", "Circling {p} now." },
	headsit = { "Sitting on {p}'s head. Comfy?", "You're on {p}'s head now. Hold on." },
	noone = { "I can't find anyone called {q} here.", "Who's {q}? Nobody here by that name." },
	who = { "Who? Tell me a name.", "Which player? Say their name." },
	alone = { "There's nobody else here to do that with.", "It's just you here. Nobody to do that with." },
	speed = { "Speed set to {n}. Gotta go fast.", "Okay, speed {n}.", "Speed {n}. Zoom." },
	slow = { "Slowing down to {n}.", "Speed {n}. Nice and easy." },
	normalspeed = { "Back to normal speed.", "Normal speed again." },
	jumppower = { "Jump power {n}. Mind the ceiling.", "Jump power set to {n}." },
	jump = { "Boing.", "Jumped!", "Hop." },
	sit = { "Sitting down.", "Taking a seat." },
	stand = { "Up you go.", "Back on your feet." },
	reset = { "Resetting you. Goodbye, old body.", "Respawning. See you in a sec." },
	equip = { "Equipping your {x}.", "Here's your {x}." },
	notool = { "You don't have a tool like that.", "I can't find that tool in your backpack." },
	unequip = { "Put it away.", "Okay, hands free." },
	play = { "Playing {x}.", "Putting on {x}." },
	toggleMusic = { "Music toggled.", "Okay, play or pause, done." },
	skip = { "Skipping. That one was mid anyway.", "Next song!" },
	prev = { "Going back one.", "Previous song." },
	pause = { "Music paused.", "Okay, quiet time for the music." },
	page = { "Opening {x}.", "Here's {x}." },
	run = { "Running {x}.", "Starting {x}." },
	noscript = { "I don't see a script called {q}.", "No script named {q}, sorry." },
	stopall = { "Stopping everything. Panic button pressed.", "Everything off. Deep breaths." },
	reanim = { "Reanimating. Hold still.", "Reanimation starting." },
	deanim = { "Stopping the reanimation.", "Reanimation off." },
	again = { "Again!", "One more time.", "Encore." },
	nothing = { "Turn what off? Nothing's on.", "There's nothing on right now." },
	callme = { "Okay, {name}. I'll remember that.", "Got it, {name} it is." },
	low_hp = { "Uh, {hp} HP. Maybe don't do that again?", "You're almost dead. I'm not panicking, you're panicking.", "Low health! Run!" },
	died = { "You died. I'm choosing to believe that was on purpose.", "Oof. Want me to pretend I didn't see that?", "And down you go. Respawning..." },
	joined = { "Oh, {game}. Let's see what we can do here.", "New game! I'm ready when you are.", "{game}, huh. Okay, I'm in." },
	coin = { "I flipped it. {x}.", "{x}. Don't argue with the coin." },
	dice = { "You rolled a {n}.", "It's a {n}." },
	pick = { "{X}. Final answer.", "Easy. {X}.", "I'd go with {x}." },
	wait = { "Okay, I'll wait.", "Take your time.", "Sure, I'm not going anywhere." },
	which = { "Which one? {x} are on.", "Turn off which one? {x} are on right now." },
}

function Brain.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Brain)
	self.rand = opts.rand or math.random
	self.now = opts.now or os.clock
	self.mem = {
		turns = {},
		used = {},
		lastActions = nil,
		lastToggle = nil,
		lastValue = nil,
		lastPlayer = nil,
		following = false,
		callMe = type(opts.callMe) == "string" and opts.callMe or "",
		met = tonumber(opts.met) or 0,
		reactAt = {},
	}
	return self
end

function Brain:pick(cat, vars)
	local list = Brain.LINES[cat]
	if not list or #list == 0 then return "" end
	local last = self.mem.used[cat]
	local i = self.rand(1, #list)
	if #list > 1 and i == last then
		i = (i % #list) + 1
	end
	self.mem.used[cat] = i
	local line = list[i]
	vars = vars or {}
	line = string.gsub(line, "{(%w+)}", function(k)
		local v = vars[k]
		if v == nil and vars[string.lower(k)] ~= nil and string.match(k, "^%u") then
			return cap(tostring(vars[string.lower(k)]))
		end
		if v == nil then return "" end
		return tostring(v)
	end)
	line = string.gsub(line, "%s+([%.,!%?])", "%1")
	line = string.gsub(line, "%s%s+", " ")
	return trim(line)
end

function Brain:nameOf(world)
	if self.mem.callMe ~= "" then return self.mem.callMe end
	local me = world and world.me
	return me and me.name or "friend"
end

local function cmdIndex(world)
	if world and world._idx then return world._idx end
	local idx = { by = {}, tokens = {} }
	for _, def in ipairs(world and world.cmds or {}) do
		if type(def) == "table" and type(def.id) == "string" and not def.hidden then
			idx.by[def.id] = def
			local function add(tok, off)
				tok = norm(tok)
				if tok ~= "" then idx.tokens[#idx.tokens + 1] = { tok = tok, def = def, off = off == true } end
			end
			add(def.id)
			for _, a in ipairs(def.aliases or {}) do add(a) end
			for _, a in ipairs(def.offNames or {}) do add(a, true) end
			if type(def.name) == "string" then add(def.name) end
		end
	end
	for phrase, id in pairs(SYN) do
		if idx.by[id] then idx.tokens[#idx.tokens + 1] = { tok = phrase, def = idx.by[id], off = false } end
	end
	table.sort(idx.tokens, function(a, b)
		if #a.tok ~= #b.tok then return #a.tok > #b.tok end
		return a.tok < b.tok
	end)
	if world then world._idx = idx end
	return idx
end

function Brain:findPerson(world, query)
	local people = world and world.people or {}
	local q = norm(query or "")
	if q == "" then return nil end
	local best, bestScore = nil, 0
	for _, p in ipairs(people) do
		local n, d = lower(p.name), lower(p.display or p.name)
		local score = 0
		if n == q or d == q then
			score = 100
		elseif string.sub(n, 1, #q) == q or string.sub(d, 1, #q) == q then
			score = 50 + #q
		elseif #q >= 3 and (string.find(n, q, 1, true) or string.find(d, q, 1, true)) then
			score = 20 + #q
		end
		if score > bestScore then best, bestScore = p, score end
	end
	return best
end

function Brain:target(world, rest)
	rest = norm(rest or "")
	if any(rest, ME_WORDS) and self.mem.lastPlayer then
		return self.mem.lastPlayer, self.mem.lastPlayer.display or self.mem.lastPlayer.name
	end
	local picked = {}
	for word in string.gmatch(rest, "%S+") do
		if not STOP_WORDS[word] then picked[#picked + 1] = word end
	end
	if #picked == 0 then return nil, "" end
	for i = 1, #picked do
		local p = self:findPerson(world, picked[i])
		if p then return p, p.display or p.name end
	end
	local joined = table.concat(picked, "")
	local p = self:findPerson(world, joined)
	if p then return p, p.display or p.name end
	return nil, picked[1]
end

local function personName(p)
	return p and (p.name or p.display) or nil
end

function Brain:cleanup(text)
	local w = norm(text)
	local changed = true
	while changed do
		changed = false
		local p = starts(w, POLITE)
		if p then
			w = trim(string.sub(w, #p + 1))
			changed = true
		end
		for _, t in ipairs(TAIL) do
			if #w > #t and string.sub(w, -(#t + 1)) == " " .. t then
				w = trim(string.sub(w, 1, #w - #t - 1))
				changed = true
			end
		end
	end
	return w
end

function Brain:isQuestion(w)
	if starts(w, { "can i", "how do i", "how can i", "how to", "how do you" }) then return true end
	if starts(w, QUESTION) then
		if starts(w, { "what is my", "whats my", "what are my", "who is here", "whos here", "what song", "what game", "what time", "what can you", "how much", "how many", "how are you", "who are you", "who made", "how old", "what is your", "whats your", "who is online", "is anyone" }) then
			return false
		end
		return true
	end
	return false
end

function Brain:remember(actions, toggle, value)
	if actions and #actions > 0 then self.mem.lastActions = actions end
	if toggle ~= nil then self.mem.lastToggle = toggle end
	if value ~= nil then self.mem.lastValue = value end
end

function Brain:hasCmd(world, id)
	for _, def in ipairs(world and world.cmds or {}) do
		if def.id == id then return def end
	end
	return nil
end

function Brain:cmdLabel(def)
	local n = type(def.name) == "string" and def.name ~= "" and def.name or def.id
	if string.match(n, "^%u%u") then return n end
	return string.lower(string.sub(n, 1, 1)) .. string.sub(n, 2)
end

function Brain:speedTo(world, n, slow)
	n = math.clamp(math.floor(n + 0.5), 1, 300)
	local act
	if self:hasCmd(world, "speed") then
		act = { type = "cmd", name = "speed", arg = tostring(n), state = true }
		self:remember({ act }, "speed", { kind = "speed", value = n })
	else
		act = { type = "player", action = "speed", value = n }
		self:remember({ act }, nil, { kind = "speed", value = n })
	end
	return self:pick(slow and "slow" or "speed", { n = n }), { act }, "speed"
end

function Brain:jumpTo(world, n)
	n = math.clamp(math.floor(n + 0.5), 1, 300)
	local act
	if self:hasCmd(world, "jump") then
		act = { type = "cmd", name = "jump", arg = tostring(n), state = true }
		self:remember({ act }, "jump", { kind = "jump", value = n })
	else
		act = { type = "player", action = "jump_power", value = n }
		self:remember({ act }, nil, { kind = "jump", value = n })
	end
	return self:pick("jumppower", { n = n }), { act }, "jumppower"
end

function Brain:playerAct(world, kind, rest, cmdId)
	local people = world and world.people or {}
	local p, q = self:target(world, rest)
	if not p then
		if q == "" then return self:pick("who"), {}, "who" end
		if #people == 0 then return self:pick("alone"), {}, "alone" end
		return self:pick("noone", { q = q }), {}, "noone"
	end
	self.mem.lastPlayer = p
	local who = p.display or p.name
	local act
	if cmdId and self:hasCmd(world, cmdId) then
		act = { type = "cmd", name = cmdId, arg = personName(p), state = true }
		local def = self:hasCmd(world, cmdId)
		self:remember({ act }, def.kind == "toggle" and cmdId or nil)
	else
		local map = { follow = "follow", ["goto"] = "teleport", walk = "walk_to", look = "look_at" }
		act = { type = "player", action = map[kind] or kind, target = personName(p) }
		self:remember({ act }, nil)
	end
	if kind == "follow" then self.mem.following = cmdId and self:hasCmd(world, cmdId) and "cmd" or "own" end
	return self:pick(kind, { p = who }), { act }, kind
end

function Brain:followUp(w, world)
	if any(w, { "again", "do it again", "one more time", "repeat", "repeat that", "once more", "encore" }) and #w <= 22 then
		if self.mem.lastActions then
			return self:pick("again"), self.mem.lastActions, "again"
		end
	end
	if oneOf(w, { "off", "undo", "stop", "turn off" }) or any(w, { "turn it off", "stop that", "stop it", "turn that off", "disable it", "undo that", "never mind", "nevermind", "cancel that", "stop doing that" }) then
		if self.mem.following and self.mem.lastToggle == "follow" or self.mem.following == "own" then
			local own = self.mem.following == "own"
			self.mem.following = false
			if own then
				return self:pick("unfollow"), { { type = "player", action = "unfollow" } }, "unfollow"
			end
			self.mem.lastToggle = nil
			return self:pick("unfollow"), { { type = "cmd", name = "follow", state = false } }, "unfollow"
		end
		if self.mem.lastToggle then
			local id = self.mem.lastToggle
			self.mem.lastToggle = nil
			local def = self:hasCmd(world, id)
			return self:pick("off", { cmd = def and self:cmdLabel(def) or id }), { { type = "cmd", name = id, state = false } }, "off"
		end
		local on = {}
		for id, yes in pairs(world and world.on or {}) do
			if yes then on[#on + 1] = id end
		end
		table.sort(on)
		if #on == 1 then
			local def = self:hasCmd(world, on[1])
			return self:pick("off", { cmd = def and self:cmdLabel(def) or on[1] }), { { type = "cmd", name = on[1], state = false } }, "off"
		elseif #on > 1 then
			local names = {}
			for _, id in ipairs(on) do
				local def = self:hasCmd(world, id)
				names[#names + 1] = def and self:cmdLabel(def) or id
			end
			return self:pick("which", { x = listText(names, 5) }), {}, "which"
		end
		return self:pick("nothing"), {}, "nothing"
	end
	local up = oneOf(w, UP)
	local down = oneOf(w, DOWN)
	if up or down then
		local v = self.mem.lastValue
		if not v then
			local me = world and world.me or {}
			if has(w, "higher") or has(w, "jump") then
				v = { kind = "jump", value = tonumber(me.jump) or 50 }
			else
				v = { kind = "speed", value = tonumber(me.speed) or 16 }
			end
		end
		local step = (v.kind == "speed" and 16) or (v.kind == "cmd" and math.max(1, math.floor(math.abs(v.value) * 0.25 + 0.5))) or 25
		local n = down and math.max(v.kind == "cmd" and 0 or 8, v.value - step) or math.min(v.kind == "cmd" and 100000 or 300, v.value + step)
		if v.kind == "jump" then return self:jumpTo(world, n) end
		if v.kind == "fly" or v.kind == "cmd" then
			local id = v.id or "fly"
			local useFs = v.kind == "fly" and self:hasCmd(world, "flyspeed")
			self.mem.lastValue = { kind = v.kind, id = id, value = n }
			local def = self:hasCmd(world, id)
			local act = useFs and { type = "cmd", name = "flyspeed", arg = tostring(n), state = true } or { type = "cmd", name = id, arg = tostring(n), state = true }
			self:remember({ act })
			local label = v.kind == "fly" and "fly speed" or (def and self:cmdLabel(def) or id)
			return self:pick("value", { cmd = label, n = n }), { act }, "value"
		end
		return self:speedTo(world, n, down ~= nil)
	end
	return nil
end

function Brain:music(w, raw, world)
	local song = after(w, "play")
	if starts(w, { "play" }) and song and song ~= "" and not any(song, { "music", "the music", "some music", "a song", "something", "songs" }) then
		local original = string.match(raw, "[Pp][Ll][Aa][Yy]%s+(.+)$") or song
		original = trim(string.gsub(original, "[%.!%?]+$", ""))
		return self:pick("play", { x = original }), { { type = "cmd", name = "play", arg = original, state = true } }, "play"
	end
	if any(w, { "skip", "next song", "skip song", "skip this", "next track", "skip this song" }) then
		return self:pick("skip"), { { type = "hub", action = "music", target = "next" } }, "skip"
	end
	if any(w, { "previous song", "last song", "go back a song", "prev song", "previous track" }) then
		return self:pick("prev"), { { type = "hub", action = "music", target = "prev" } }, "prev"
	end
	if any(w, { "pause", "pause music", "pause the music", "stop music", "stop the music", "stop the song", "pause the song" }) then
		return self:pick("pause"), { { type = "hub", action = "music", target = "pause" } }, "pause"
	end
	if any(w, { "play music", "play some music", "resume", "resume music", "play a song", "put on music", "put on some music", "unpause", "play something" }) then
		return self:pick("toggleMusic"), { { type = "hub", action = "music", target = "play" } }, "music"
	end
	return nil
end

function Brain:hub(w, world)
	local open = starts(w, { "open", "show", "go to", "take me to", "switch to", "bring up" })
	if open then
		local rest = trim(string.sub(w, #open + 1))
		local pg = Brain.isPage(rest)
		if pg then
			return self:pick("page", { x = pg.words[1] }), { { type = "hub", action = "page", target = pg.id } }, "page"
		end
	end
	local run = starts(w, { "run", "execute", "load", "launch", "start" })
	if run then
		local q = trim(string.sub(w, #run + 1))
		local named = has(q, "script")
		q = string.gsub(q, "^the ", "")
		q = string.gsub(q, " script$", "")
		q = string.gsub(q, "^script ", "")
		if q ~= "" and not (run == "run" and starts(q, { "to", "away", "faster", "fast" })) then
			local best
			local flat = string.gsub(q, " ", "")
			for _, e in ipairs(world and world.scripts or {}) do
				local n = norm(e.name)
				if n == q then
					best = e
					break
				end
				if not best and #flat >= 3 and string.find(string.gsub(n, " ", ""), flat, 1, true) then best = e end
			end
			if best then
				return self:pick("run", { x = best.name }), { { type = "hub", action = "run_script", target = best.name } }, "run"
			end
			if named then
				return self:pick("noscript", { q = q }), {}, "noscript"
			end
		end
	end
	if any(w, { "stop everything", "turn everything off", "stop all", "disable everything", "panic", "stop all scripts", "turn it all off", "everything off" }) then
		self.mem.lastToggle = nil
		self.mem.following = false
		return self:pick("stopall"), { { type = "hub", action = "stop_scripts" } }, "stopall"
	end
	if any(w, { "deanimate", "unreanimate", "stop reanimating", "stop reanimation", "stop the reanimation", "undo reanimate" }) then
		return self:pick("deanim"), { { type = "hub", action = "deanimate" } }, "deanim"
	end
	if any(w, { "reanimate", "reanim", "reanimate me", "start reanimation" }) then
		return self:pick("reanim"), { { type = "hub", action = "reanimate" } }, "reanim"
	end
	return nil
end

function Brain:matchCmd(w, world)
	local idx = cmdIndex(world)
	for _, t in ipairs(idx.tokens) do
		local riskyOk = not RISKY[t.tok] or SAFE_SHORT[t.tok] or w == t.tok
		if riskyOk and (#t.tok >= 3 or w == t.tok) and has(w, t.tok) then
			return t
		end
	end
	return nil
end

function Brain:command(w, world)
	local t = self:matchCmd(w, world)
	if not t then return nil end
	local def = t.def
	local label = self:cmdLabel(def)
	local rest = after(w, t.tok) or ""
	local at = starts(w, { t.tok }) ~= nil
	if not at and words(w) > 2 and not any(w, VERBS) and not any(w, OFF_WORDS) then return nil end
	local off = t.off or any(w, OFF_WORDS) ~= nil
	local n = number(w)
	if def.needsPlayer and not off then
		local kind = def.id == "goto" and "goto" or def.id
		if not Brain.LINES[kind] then kind = "ran" end
		local before = string.match(" " .. w .. " ", " (.-) " .. t.tok .. " ")
		local who = rest ~= "" and rest or (before or "")
		local r, acts, tag = self:playerAct(world, kind, who, def.id)
		if kind == "ran" and acts[1] then
			r = self:pick("ran", { cmd = label .. " " .. tostring(acts[1].arg or "") })
		end
		if n and acts[1] and def.id == "orbit" then acts[1].arg = acts[1].arg .. " " .. n end
		return r, acts, tag
	end
	if def.kind == "toggle" then
		if off then
			if self.mem.lastToggle == def.id then self.mem.lastToggle = nil end
			if def.id == "follow" then self.mem.following = false end
			return self:pick("off", { cmd = label }), { { type = "cmd", name = def.id, state = false } }, "off"
		end
		local act = { type = "cmd", name = def.id, state = true, arg = n and tostring(n) or nil }
		local val = nil
		if n then
			val = (def.id == "fly" or def.id == "smoothfly") and { kind = "fly", id = def.id, value = n } or { kind = "cmd", id = def.id, value = n }
		end
		self:remember({ act }, def.id, val)
		if n then return self:pick("value", { cmd = label, n = n }), { act }, "value" end
		if Brain.LINES[def.id] and (def.id == "fly" or def.id == "noclip") then return self:pick(def.id), { act }, def.id end
		return self:pick("on", { cmd = label }), { act }, "on"
	end
	local arg = rest ~= "" and rest or nil
	if def.id == "flyspeed" and n then
		self.mem.lastValue = { kind = "fly", id = "fly", value = n }
		arg = tostring(n)
	end
	local act = { type = "cmd", name = def.id, arg = arg, state = true }
	self:remember({ act })
	return self:pick("ran", { cmd = label }), { act }, "ran"
end

function Brain:body(w, world)
	local n = number(w)
	if any(w, { "normal speed", "reset speed", "default speed", "reset my speed", "speed back to normal", "regular speed" }) then
		if self:hasCmd(world, "speed") then
			self.mem.lastValue = { kind = "speed", value = 16 }
			return self:pick("normalspeed"), { { type = "cmd", name = "speed", state = false } }, "normalspeed"
		end
		return self:speedTo(world, 16)
	end
	if n and any(w, { "jump power", "jumppower", "jp", "jump height", "jump" }) and not any(w, { "infinite", "inf" }) then
		return self:jumpTo(world, n)
	end
	if n and any(w, { "fly speed", "flyspeed", "flying speed" }) then
		self.mem.lastValue = { kind = "fly", id = "fly", value = n }
		local act = { type = "cmd", name = "flyspeed", arg = tostring(n), state = true }
		self:remember({ act })
		return self:pick("value", { cmd = "fly speed", n = n }), { act }, "value"
	end
	if n and any(w, { "speed", "walkspeed", "walk speed", "ws", "fast", "run" }) and not any(w, { "fly", "flying", "spin", "tpwalk" }) then
		return self:speedTo(world, n)
	end
	if not n and any(w, { "make me fast", "make me faster", "go fast", "sprint", "run fast", "speed boost", "speed me up", "super speed", "faster" }) then
		local cur = tonumber(world and world.me and world.me.speed) or 16
		return self:speedTo(world, math.max(cur + 24, 50))
	end
	if not n and any(w, { "make me slow", "make me slower", "slow me down", "slow down" }) then
		local cur = tonumber(world and world.me and world.me.speed) or 16
		return self:speedTo(world, math.max(8, cur - 8), true)
	end
	if not n and any(w, { "jump higher", "higher jump", "high jump", "super jump" }) then
		local cur = tonumber(world and world.me and world.me.jump) or 50
		return self:jumpTo(world, math.max(cur + 30, 80))
	end
	if oneOf(w, { "jump", "do a jump", "hop", "jump up", "jump jump", "jump once" }) then
		local act = { type = "player", action = "jump" }
		self:remember({ act })
		return self:pick("jump"), { act }, "jump"
	end
	if oneOf(w, { "night", "make it night", "night time", "set it to night", "make it dark" }) and self:hasCmd(world, "time") then
		local act = { type = "cmd", name = "time", arg = "0", state = true }
		self:remember({ act }, "time")
		return "Lights out. It's night now, just for you.", { act }, "time"
	end
	if oneOf(w, { "day", "make it day", "day time", "daytime", "set it to day", "make it bright" }) and self:hasCmd(world, "time") then
		local act = { type = "cmd", name = "time", arg = "14", state = true }
		self:remember({ act }, "time")
		return "Good morning. It's daytime now.", { act }, "time"
	end
	if oneOf(w, { "stand up", "get up", "stand" }) then
		local act = { type = "player", action = "stand" }
		self:remember({ act })
		return self:pick("stand"), { act }, "stand"
	end
	if oneOf(w, { "sit", "sit down", "take a seat", "have a seat" }) then
		local act = self:hasCmd(world, "sit") and { type = "cmd", name = "sit", state = true } or { type = "player", action = "sit" }
		self:remember({ act })
		return self:pick("sit"), { act }, "sit"
	end
	if oneOf(w, { "reset", "reset me", "respawn", "respawn me", "kill me", "reset my character", "reset character", "die" }) then
		local act = { type = "player", action = "reset" }
		self:remember({ act })
		return self:pick("reset"), { act }, "reset"
	end
	if any(w, { "unequip", "put it away", "put away", "unequip my tool", "drop it" }) then
		return self:pick("unequip"), { { type = "player", action = "unequip" } }, "unequip"
	end
	local eq = starts(w, { "equip", "pull out", "take out" })
	if eq then
		local q = trim(string.sub(w, #eq + 1))
		q = string.gsub(q, "^my ", "")
		q = string.gsub(q, "^the ", "")
		local tools = world and world.tools
		if type(tools) == "table" then
			local found
			for _, tname in ipairs(tools) do
				if q == "" or string.find(lower(tname), q, 1, true) then
					found = tname
					break
				end
			end
			if not found then return self:pick("notool"), {}, "notool" end
			q = found
		end
		return self:pick("equip", { x = q ~= "" and q or "tool" }), { { type = "player", action = "equip", target = q } }, "equip"
	end
	return nil
end

function Brain.isPage(text)
	text = string.gsub(string.gsub(string.gsub(text, "^the ", ""), " page$", ""), " tab$", "")
	for _, pg in ipairs(PAGES) do
		for _, word in ipairs(pg.words) do
			if text == word then return pg end
		end
	end
	return nil
end

function Brain:moves(w, world)
	if any(w, { "stop following", "unfollow", "stop follow", "dont follow", "leave them alone", "stop chasing" }) then
		local was = self.mem.following
		self.mem.following = false
		if self.mem.lastToggle == "follow" then self.mem.lastToggle = nil end
		if was == "own" or not self:hasCmd(world, "follow") then
			return self:pick("unfollow"), { { type = "player", action = "unfollow" } }, "unfollow"
		end
		return self:pick("unfollow"), { { type = "cmd", name = "follow", state = false } }, "unfollow"
	end
	local f = after(w, "follow") or after(w, "chase")
	if f ~= nil and not starts(w, { "dont" }) then
		return self:playerAct(world, "follow", f, "follow")
	end
	local tp = after(w, "teleport me to") or after(w, "teleport to") or after(w, "tp me to") or after(w, "tp to") or after(w, "bring me to") or after(w, "take me to") or (starts(w, { "teleport", "tp" }) and after(w, starts(w, { "teleport", "tp" })))
	if tp ~= nil and tp ~= "" and not Brain.isPage(tp) then
		return self:playerAct(world, "goto", tp, "goto")
	end
	local walk = after(w, "walk to") or after(w, "walk over to") or after(w, "go to") or after(w, "run to") or after(w, "move to")
	if walk ~= nil and walk ~= "" and not Brain.isPage(walk) then
		return self:playerAct(world, "walk", walk)
	end
	local look = after(w, "look at") or after(w, "face") or after(w, "turn to")
	if look ~= nil and look ~= "" then
		return self:playerAct(world, "look", look)
	end
	local sp = after(w, "spectate") or after(w, "watch")
	if sp ~= nil and sp ~= "" and self:hasCmd(world, "view") then
		return self:playerAct(world, "view", sp, "view")
	end
	return nil
end

function Brain:info(w, world)
	local me = world and world.me or {}
	if any(w, { "my hp", "my health", "how much hp", "how much health", "am i dying", "how healthy" }) then
		if not me.hp then return "You don't have a character right now. Are you dead? Again?", {}, "info" end
		local low = me.maxHp and me.maxHp > 0 and me.hp / me.maxHp < 0.3
		return "You're at " .. me.hp .. (me.maxHp and (" out of " .. me.maxHp) or "") .. " HP." .. (low and " That's low. Careful." or ""), {}, "info"
	end
	if any(w, { "my speed", "how fast am i", "whats my walkspeed", "my walkspeed" }) then
		return me.speed and ("Your speed is " .. me.speed .. ".") or "I can't see your character right now.", {}, "info"
	end
	if any(w, { "who is here", "whos here", "who is online", "who else is here", "how many players", "how many people", "list players", "who is in the server", "whos in the server", "is anyone here" }) then
		local names = {}
		for _, p in ipairs(world and world.people or {}) do
			names[#names + 1] = p.display or p.name
		end
		if #names == 0 then return "Just you. It's a private party.", {}, "info" end
		return (#names == 1 and "One other person here: " or (#names .. " other people here: ")) .. listText(names, 6) .. ".", {}, "info"
	end
	if any(w, { "what game", "which game", "where are we", "what place", "what is this game", "whats this game", "game is this" }) then
		if world and world.game and world.game ~= "" then return "You're in " .. world.game .. ".", {}, "info" end
		return "I'm not sure what this game is called. Place " .. tostring(world and world.placeId or "?") .. ", if that helps.", {}, "info"
	end
	if any(w, { "what time", "the time", "time is it" }) and not any(w, { "set time", "make it", "change time" }) then
		local ok, t = pcall(os.date, "%I:%M %p")
		if ok and type(t) == "string" then
			t = string.gsub(t, "^0", "")
			return "It's " .. t .. " for you.", {}, "info"
		end
	end
	if any(w, { "what song", "which song", "whats playing", "what is playing", "song is this", "whats this song", "what music" }) then
		if world and world.song and world.song ~= "" then
			return (world.playing and "This is " or "Paused on ") .. world.song .. ".", {}, "info"
		end
		return "Nothing's playing right now.", {}, "info"
	end
	if any(w, { "what is on", "whats on", "what is running", "whats running", "what commands are on", "what did you turn on", "whats active" }) then
		local list = {}
		local idx = cmdIndex(world)
		for id in pairs(world and world.on or {}) do
			local def = idx.by[id]
			list[#list + 1] = def and self:cmdLabel(def) or id
		end
		table.sort(list)
		if #list == 0 then return "Nothing's on right now.", {}, "info" end
		return cap(listText(list, 6)) .. (#list == 1 and " is" or " are") .. " on.", {}, "info"
	end
	if any(w, { "whats my name", "what is my name", "who am i", "do you know my name", "say my name" }) then
		if self.mem.callMe ~= "" then return "You told me to call you " .. self.mem.callMe .. ".", {}, "info" end
		return "You're " .. (me.name or "someone mysterious") .. ".", {}, "info"
	end
	if any(w, { "what can you do", "help", "what do you do", "commands you know", "what are you for", "how do i use you", "what can i say" }) and #w <= 30 then
		return self:pick("help"), {}, "help"
	end
	return nil
end

function Brain:fun(w, raw)
	if any(w, { "flip a coin", "coin flip", "heads or tails", "toss a coin" }) then
		return self:pick("coin", { x = self.rand(1, 2) == 1 and "Heads" or "Tails" }), {}, "coin"
	end
	if any(w, { "roll a dice", "roll a die", "roll dice", "roll the dice" }) then
		return self:pick("dice", { n = self.rand(1, 6) }), {}, "dice"
	end
	local a, b = string.match(w, "between (%d+) and (%d+)")
	if any(w, { "pick a number", "random number", "number between" }) then
		a, b = tonumber(a) or 1, tonumber(b) or 10
		if a > b then a, b = b, a end
		return tostring(self.rand(a, math.min(b, a + 1000000))) .. ". Don't ask why.", {}, "number"
	end
	local x, y = string.match(raw, "^[Ss]hould [Ii] (.-) or (.-)[%?%.!]*$")
	if not x then x, y = string.match(raw, "^(.-) or (.-)%?$") end
	if x and y and #x <= 40 and #y <= 40 and trim(x) ~= "" and trim(y) ~= "" then
		x = trim((string.gsub(x, "^[Ww]hich is better,?%s*", "")))
		x = trim((string.gsub(x, "^[Ii]s%s+", "")))
		return self:pick("pick", { x = trim(self.rand(1, 2) == 1 and x or y) }), {}, "pick"
	end
	return nil
end

local TALK = {
	{ "howareyou", "any", { "how are you", "how r u", "how are u", "hows it going", "how is it going", "you good", "how you doing", "how are you doing", "whats up", "wassup", "sup", "hows your day" } },
	{ "whoami", "any", { "who are you", "what are you", "your name", "whats your name", "introduce yourself", "tell me about yourself" } },
	{ "maker", "any", { "who made you", "who created you", "who built you", "your creator", "who coded you", "who owns you" } },
	{ "script", "any", { "write a script", "make a script", "make me a script", "write me a script", "write code", "code me", "script for", "make me a gui", "write me code", "fix my script", "fix my code", "make me a ui" } },
	{ "real", "any", { "are you real", "are you alive", "are you sentient", "are you human", "are you a bot", "are you an ai", "are you a robot", "are you conscious" } },
	{ "age", "any", { "how old are you", "your age", "when were you born" } },
	{ "love", "any", { "i love you", "love you", "ily", "marry me", "do you love me", "i like you" } },
	{ "insult", "any", { "stupid", "dumb", "useless", "idiot", "i hate you", "you suck", "trash", "you are bad", "youre bad", "worst", "annoying", "cringe" } },
	{ "quiet", "any", { "shut up", "be quiet", "stop talking", "silence", "hush" } },
	{ "praise", "any", { "good job", "well done", "youre smart", "you are smart", "youre the best", "you are the best", "youre cute", "you are cute", "nice job", "great job", "good girl", "so smart", "so clever", "youre amazing", "you are amazing", "youre cool", "youre funny", "love it" } },
	{ "thanks", "any", { "thanks", "thank you", "thx", "ty", "tysm", "appreciate it", "thank u", "thanks aiko" } },
	{ "joke", "any", { "joke", "tell me a joke", "say something funny", "make me laugh", "be funny" } },
	{ "fact", "any", { "fun fact", "tell me a fact", "random fact", "teach me something", "something interesting" } },
	{ "sing", "any", { "sing", "sing a song", "sing for me" } },
	{ "bored", "any", { "im bored", "i am bored", "bored", "nothing to do", "entertain me" } },
	{ "sad", "any", { "im sad", "i am sad", "sad", "bad day", "i feel bad", "lonely", "im lonely", "upset", "crying", "i want to cry" } },
	{ "tired", "any", { "im tired", "i am tired", "sleepy", "tired" } },
	{ "bye", "short", { "bye", "goodbye", "good night", "goodnight", "gn", "see you", "see ya", "cya", "im leaving", "gotta go", "brb", "bye bye" } },
	{ "fav", "any", { "favorite", "favourite", "fav" } },
	{ "laugh", "short", { "lol", "lmao", "haha", "hahaha", "xd", "lmfao", "rofl", "funny", "hehe" } },
	{ "sorry", "short", { "sorry", "my bad", "im sorry", "i am sorry", "oops" } },
	{ "greet", "start", { "hi", "hello", "hey", "hiya", "heya", "howdy", "good morning", "good evening", "good afternoon", "yo", "hii", "hiii", "helo", "hai" } },
	{ "wait", "short", { "hold on", "wait", "one sec", "hold up", "give me a sec", "wait a sec", "one second" } },
	{ "yes", "short", { "ok", "okay", "k", "kk", "yes", "yeah", "yep", "sure", "cool", "nice", "alright", "fine", "bet", "ok cool" } },
	{ "no", "short", { "no", "nope", "nah", "no thanks" } },
}

function Brain:talk(w, world, raw)
	local name = self:nameOf(world)
	if w == "" then return self:pick("wake"), {}, "wake" end
	local clean = self:cleanup(raw)
	local callMe = string.match(clean, "^call me (.+)$") or string.match(clean, "^my name is (.+)$") or string.match(clean, "^im called (.+)$")
	if callMe then
		local original = string.match(raw, "[Cc]all me%s+(.+)$") or string.match(raw, "[Nn]ame is%s+(.+)$") or string.match(raw, "[Cc]alled%s+(.+)$") or callMe
		original = trim(string.sub((string.gsub(original, "[%.!%?,]+$", "")), 1, 24))
		self.mem.callMe = original
		return self:pick("callme", { name = original }), {}, "callme"
	end
	local r, a, tag = self:fun(w, raw)
	if r then return r, a, tag end
	r, a, tag = self:info(w, world)
	if r then return r, a, tag end
	local n = words(w)
	if (any(w, { "script", "scripts", "code", "gui", "ui", "loadstring" }) and any(w, { "write", "make", "create", "code", "build", "fix", "give me", "send me", "need" })) then
		return self:pick("script"), {}, "script"
	end
	for _, c in ipairs(TALK) do
		local cat, mode, list = c[1], c[2], c[3]
		local hit
		if mode == "start" then
			hit = starts(w, list) and n <= 4
		elseif mode == "short" then
			hit = any(w, list) and n <= 4
		else
			hit = any(w, list)
		end
		if hit then
			if cat == "greet" and self.mem.met == 0 then cat = "first" end
			return self:pick(cat, { name = name }), {}, cat
		end
	end
	if self:isQuestion(w) then
		local t = self:matchCmd(w, world)
		if t then
			local def = t.def
			local usage = type(def.usage) == "string" and def.usage or def.id
			return "Just tell me " .. def.id .. " and I'll do it. Or type " .. (world and world.prefix or ";") .. usage .. ".", {}, "how"
		end
		return self:pick("unknown"), {}, "unknown"
	end
	if n <= 1 and #w <= 3 then return self:pick("confused"), {}, "confused" end
	return self:pick("unknown"), {}, "unknown"
end

local KEEP_STOP = {
	"stop following", "stop follow", "stop everything", "stop all", "stop music", "stop the music", "stop the song", "stop reanimating",
	"stop reanimation", "stop the reanimation", "stop that", "stop it", "stop doing that", "stop chasing", "stop talking", "stop all scripts",
}

function Brain:act(text, world)
	local raw = trim(text)
	local w = self:cleanup(raw)
	if w == "" then return nil end
	if self:isQuestion(w) and not starts(w, { "can i" }) then return nil end
	local sayTxt = string.match(raw, "^[Ss]ay%s+(.+)$") or string.match(raw, "^[Tt]ell everyone%s+(.+)$") or string.match(raw, "^[Cc]hat%s+(.+)$")
	if sayTxt then
		sayTxt = trim(sayTxt)
		local act = { type = "player", action = "say", target = sayTxt }
		self:remember({ act })
		return "Saying that in chat.", { act }, "say"
	end
	w = string.gsub(w, "%S+", function(word)
		return STEM[word] or word
	end)
	for _, pre in ipairs({ "can i ", "make me ", "let me ", "give me ", "i want to ", "i wanna ", "i want ", "lets ", "turn on ", "enable ", "activate ", "put on " }) do
		if string.sub(w, 1, #pre) == pre and #w > #pre then
			w = string.sub(w, #pre + 1)
		end
	end
	for _, pre in ipairs({ "turn off ", "disable ", "deactivate " }) do
		if string.sub(w, 1, #pre) == pre and #w > #pre then
			w = string.sub(w, #pre + 1) .. " off"
		end
	end
	if string.sub(w, 1, 5) == "stop " and not any(w, KEEP_STOP) then
		w = string.sub(w, 6) .. " off"
	end
	local r, a, tag = self:followUp(w, world)
	if r then return r, a, tag end
	r, a, tag = self:music(w, raw, world)
	if r then return r, a, tag end
	r, a, tag = self:moves(w, world)
	if r then return r, a, tag end
	r, a, tag = self:hub(w, world)
	if r then return r, a, tag end
	r, a, tag = self:body(w, world)
	if r then return r, a, tag end
	r, a, tag = self:command(w, world)
	if r then return r, a, tag end
	return nil
end

function Brain:split(text)
	local s = " " .. trim(text) .. " "
	if string.find(lower(s), "^%s*say ") then return nil end
	local parts = {}
	local rest = s
	local guard = 0
	while guard < 4 do
		guard += 1
		local lo = lower(rest)
		local bestI, bestJ
		for _, sep in ipairs({ " and then ", " then ", " and also ", " and ", ", " }) do
			local i, j = string.find(lo, sep, 2, true)
			if i and (not bestI or i < bestI) then bestI, bestJ = i, j end
		end
		if not bestI then break end
		parts[#parts + 1] = trim(string.sub(rest, 1, bestI - 1))
		rest = string.sub(rest, bestJ + 1)
	end
	parts[#parts + 1] = trim(rest)
	if #parts < 2 or #parts > 4 then return nil end
	for _, p in ipairs(parts) do
		if p == "" then return nil end
	end
	return parts
end

function Brain:push(role, content)
	local turns = self.mem.turns
	turns[#turns + 1] = { role = role, content = content }
	while #turns > Brain.MAX_TURNS do
		table.remove(turns, 1)
	end
end

local KEYS = { "lastActions", "lastToggle", "lastValue", "lastPlayer", "following" }

function Brain:tryAct(text, world)
	world = world or {}
	local raw = trim(text)
	local parts = self:split(raw)
	if parts then
		local saved = {}
		for _, k in ipairs(KEYS) do
			saved[k] = self.mem[k]
		end
		local replies, all = {}, {}
		local ok = true
		for _, p in ipairs(parts) do
			local r, a = self:act(p, world)
			if not r or not a or #a == 0 then
				ok = false
				break
			end
			replies[#replies + 1] = r
			for _, x in ipairs(a) do
				all[#all + 1] = x
			end
		end
		if ok then
			local reply = table.concat(replies, " ", 1, math.min(#replies, 2))
			if #replies > 2 then reply = reply .. " And the rest." end
			self.mem.lastActions = all
			return reply, all, "multi"
		end
		for _, k in ipairs(KEYS) do
			self.mem[k] = saved[k]
		end
	end
	return self:act(raw, world)
end

function Brain:note(userText, reply)
	self.mem.met = self.mem.met + 1
	self:push("user", trim(userText))
	self:push("assistant", reply)
end

function Brain:think(text, world)
	world = world or {}
	local raw = trim(text)
	local reply, actions, tag = self:tryAct(raw, world)
	if not reply then
		reply, actions, tag = self:talk(norm(raw), world, raw)
	end
	actions = actions or {}
	self:note(raw, reply)
	return reply, actions, tag
end

function Brain:chat(text, world)
	local raw = trim(text)
	local reply, actions, tag = self:talk(norm(raw), world or {}, raw)
	self:note(raw, reply)
	return reply, actions or {}, tag
end

function Brain:fail()
	return self:pick("fail")
end

function Brain:react(event, world)
	local cd = Brain.COOLDOWN[event]
	if not cd then return nil end
	local now = self.now()
	local last = self.mem.reactAt[event]
	if last and now - last < cd then return nil end
	local me = world and world.me or {}
	local line
	if event == "low_hp" then
		line = self:pick("low_hp", { hp = me.hp or "?" })
	elseif event == "died" then
		line = self:pick("died")
	elseif event == "joined" then
		if not (world and world.game and world.game ~= "") then
			line = self:pick("joined", { game = "this place" })
		else
			line = self:pick("joined", { game = world.game })
		end
	else
		return nil
	end
	self.mem.reactAt[event] = now
	return line
end

function Brain:history()
	local out = {}
	for _, t in ipairs(self.mem.turns) do
		out[#out + 1] = { role = t.role, content = t.content }
	end
	return out
end

function Brain.init()
	return Brain
end

return Brain
