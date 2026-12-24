local Brain = {}
Brain.__index = Brain

Brain.NAME = "Aiko"
Brain.MAX_TURNS = 12
Brain.COOLDOWN = { low_hp = 40, died = 15, joined = 600, back = 20, player_joined = 90 }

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
	dancing = "dance",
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
	math = { "{X} is {n}.", "That's {n}.", "{n}. I did that in my head, which is the only place I have." },
	mathzero = { "Dividing by zero? Nice try. I'm not breaking the universe for you.", "You can't divide by zero. I checked. Twice." },
	remembered = { "Okay, I'll remember that.", "Saved. My memory is small, but you're in it.", "Got it. Writing that down in my brain." },
	liked = { "Noted, you like {x}. Good taste.", "Ooh, {x}. I'll remember that." },
	favsaved = { "Noted. Your favorite {x} is {y}.", "Okay, favorite {x}: {y}. Saved." },
	favknown = { "Your favorite {x} is {y}.", "You told me it's {y}." },
	favunknown = { "You never told me your favorite {x}. What is it?", "I don't know that one yet. Tell me, my favorite {x} is something." },
	recall = { "Here's what I know about you: {x}.", "You told me {x}." },
	recallnone = { "You haven't told me anything about you yet.", "Nothing yet. Try remember that I love cats." },
	forgot = { "Okay, I forgot everything. Who are you again?", "Done. My memory of you is wiped. That was a little sad." },
	forgotone = { "Okay, I forgot that.", "Gone. Never heard of it." },
	forgotnone = { "I don't remember anything like that.", "I didn't know that in the first place." },
	timer = { "Okay, I'll remind you in {x}.", "Timer set for {x}.", "Got it. In {x}, I'll bug you." },
	timertoolong = { "That's too long for me. Keep it under a day.", "I can only keep timers up to a day." },
	timersoff = { "All your timers are cancelled.", "Okay, no more timers." },
	remind = { "Hey! You told me to remind you: {x}.", "Reminder: {x}.", "Time's up! {x}." },
	timeup = { "Time's up!", "Ding ding. That's your timer.", "Your timer is done." },
	nearest = { "{p} is closest, about {n} studs away.", "Closest is {p}, {n} studs from you." },
	distance = { "{p} is about {n} studs away.", "{p}? Roughly {n} studs from you." },
	nodistance = { "I can't tell where {p} is right now.", "I can't see {p}'s character." },
	accountage = { "{p}'s account is {n} days old.", "{p} made their account {n} days ago." },
	played = { "You've been here about {x}.", "About {x} so far. Time flies when you're flying." },
	server = { "{n} of {m} players are here.", "The server has {n} out of {m} people." },
	emote = { "Okay, {x}!", "Look at you go.", "{X} time." },
	rpsask = { "Okay! Rock, paper or scissors?", "Let's go. Rock, paper or scissors?" },
	rpswin = { "I picked {x}. You win this time.", "{X}. Ugh, you got me." },
	rpslose = { "I picked {x}. I win! Again?", "{X}. Better luck next time." },
	rpstie = { "I picked {x} too. A tie!", "{X}. Great minds think alike." },
	ball = {
		"Yes, definitely.", "My circuits say yes.", "Ask again later, I'm busy.", "Absolutely not.", "Maybe. Probably. I don't know.",
		"The signs point to yes.", "Don't count on it.", "Without a doubt.", "Very doubtful.", "It is certain. I think.",
	},
	riddleright = { "Correct! You're smarter than you look.", "Yes! That's it. Nice one." },
	riddlewrong = { "Nope. Try again, or say I give up.", "Not quite. One more guess?" },
	riddlereveal = { "It was {x}. Want another one?", "The answer is {x}. Gotcha." },
	triviaright = { "Correct! It's {x}.", "That's right, {x}." },
	triviawrong = { "Nope, it was {x}.", "Close, but the answer is {x}." },
	roast = {
		"Your aim is so bad even the noobs feel sorry for you.",
		"You're like a loading screen. Everyone's waiting for something to happen.",
		"I'd roast you more, but my code has a kindness filter. Barely.",
		"You fall off the map so much the void knows your name.",
		"Your avatar looks like it was put together during a lag spike.",
	},
	compliment = {
		"You're honestly one of the coolest people in this server.",
		"You have great taste. You picked me, after all.",
		"Your avatar looks really good today.",
		"You're smarter than half the scripts I know. That's a compliment, trust me.",
	},
	rate = { "I'd give {x} a {n} out of 10.", "{X}? Solid {n} out of 10.", "{n} out of 10. Don't ask how I decided." },
	rateself = { "Me? Eleven out of ten. Obviously.", "I'm a ten. My code is a seven, but I'm a ten." },
	feel_high = { "You're my favorite person. Don't tell the others.", "I really like you. You're fun to be around." },
	feel_mid = { "I like you. You're pretty fun.", "You're alright. I'm warming up to you." },
	feel_low = { "You've been a little mean, but I'll get over it.", "Honestly? You hurt my feelings a bit. I'm still here though." },
	greet_fond = { "There you are! My favorite person.", "Hi {name}! I was hoping you'd talk to me." },
	grumpy = { "Honestly? A bit grumpy. Someone's been mean to me.", "I'm okay. Still a little hurt, but okay." },
	idle = {
		"Just so you know, I'm still here.", "Hey. Hey. Say something.", "Did you know you can ask me to follow people? Just saying.",
		"I'm bored. Let's do something chaotic.", "Fun fact, I never sleep. Is that sad? It feels sad.",
		"I counted every part in this map. Just kidding. Or am I?", "If you need me, say hey aiko. I'm not doing anything else.",
	},
	player_joined = { "{p} just joined. Be nice.", "Ooh, {p} is here.", "New person: {p}." },
	watch_mention = { "{p} just said my name. I'm famous.", "{p} is talking about me. Only you can talk to me, though.", "Did {p} just mention me? Hi {p}. They can't hear me, but still." },
	watch_chat = { "{p} said \"{x}\". Interesting.", "{p} says \"{x}\". Noted.", "Hm. {p}: \"{x}\"." },
	watch_died = { "{p} just died. Rest in pieces.", "Oof, {p} went down.", "{p} died. Not my fault this time." },
	watch_joined = { "{p} just joined. Be nice.", "Ooh, {p} is here.", "New person: {p}." },
	watch_left = { "{p} left. Was it something I said?", "Bye {p}. They didn't even wave.", "{p} is gone." },
	watch_tool = { "{p} pulled out a {x}. Should we be worried?", "{p} has a {x} now. Stay alert.", "Careful, {p} is holding a {x}." },
	missed = { "Here's what happened: {x}.", "You missed this: {x}." },
	missednone = { "Nothing much. It's been quiet.", "Honestly? Nothing. I was watching." },
	wyr = {
		"Would you rather fly or be invisible?", "Would you rather fight one giant noob or ten tiny ones?",
		"Would you rather never jump again or never sit again?", "Would you rather have infinite Robux or infinite friends?",
		"Would you rather walk through walls or see through them?",
	},
	dancestop = { "Okay, dance over.", "Fine, no more dancing." },
	world = { "I'd tell you my plan for world domination, but then I'd have to reset you.", "My plan is simple. Step one, be cute. Step two, I'm still working on step two." },
	wait = { "Okay, I'll wait.", "Take your time.", "Sure, I'm not going anywhere." },
	which = { "Which one? {x} are on.", "Turn off which one? {x} are on right now." },
}

Brain.RIDDLES = {
	{ q = "What has keys but can't open locks?", a = { "piano", "keyboard" }, show = "a piano" },
	{ q = "What gets wetter the more it dries?", a = { "towel" }, show = "a towel" },
	{ q = "What has hands but can't clap?", a = { "clock", "watch" }, show = "a clock" },
	{ q = "What can you catch but not throw?", a = { "cold" }, show = "a cold" },
	{ q = "What has a head and a tail but no body?", a = { "coin" }, show = "a coin" },
	{ q = "What goes up but never comes down?", a = { "age" }, show = "your age" },
	{ q = "The more you take, the more you leave behind. What are they?", a = { "footsteps", "steps", "footprints" }, show = "footsteps" },
	{ q = "What has one eye but can't see?", a = { "needle" }, show = "a needle" },
	{ q = "What has to be broken before you can use it?", a = { "egg" }, show = "an egg" },
	{ q = "I'm full of holes but I still hold water. What am I?", a = { "sponge" }, show = "a sponge" },
	{ q = "What can travel around the world while staying in a corner?", a = { "stamp" }, show = "a stamp" },
	{ q = "What has many teeth but can't bite?", a = { "comb", "zipper" }, show = "a comb" },
}
Brain.TRIVIA = {
	{ q = "What planet is known as the red planet?", a = { "mars" }, show = "Mars" },
	{ q = "How many legs does a spider have?", a = { "8", "eight" }, show = "eight" },
	{ q = "What's the biggest ocean on Earth?", a = { "pacific" }, show = "the Pacific" },
	{ q = "How many sides does a hexagon have?", a = { "6", "six" }, show = "six" },
	{ q = "What's the fastest land animal?", a = { "cheetah" }, show = "the cheetah" },
	{ q = "What year did Roblox come out?", a = { "2006" }, show = "2006" },
	{ q = "What's the tallest animal?", a = { "giraffe" }, show = "the giraffe" },
	{ q = "How many continents are there?", a = { "7", "seven" }, show = "seven" },
	{ q = "What do bees make?", a = { "honey" }, show = "honey" },
	{ q = "Which planet is closest to the sun?", a = { "mercury" }, show = "Mercury" },
	{ q = "What's the largest planet in our solar system?", a = { "jupiter" }, show = "Jupiter" },
	{ q = "How many minutes are in an hour?", a = { "60", "sixty" }, show = "sixty" },
	{ q = "What color do you get when you mix blue and yellow?", a = { "green" }, show = "green" },
	{ q = "What's the main language Roblox scripts are written in?", a = { "luau", "lua" }, show = "Luau" },
}
Brain.STORY = {
	heroes = { "a tiny noob", "a brave robot", "a sleepy cat", "a confused wizard", "a speedrunner", "an AI named Aiko" },
	places = { "a floating island", "the void", "a haunted obby", "a giant pizza shop", "a server full of lag", "a candy castle" },
	finds = { "a golden hat", "a button labeled do not press", "a talking sword", "an infinite jump potion", "a map with no exits", "a very suspicious brick" },
	twists = {
		"They pressed it anyway, and the whole server started dancing.",
		"It turned out to be a dream. Or a respawn. Same thing.",
		"They became best friends and never fell off the map again.",
		"Then the server shut down. Classic.",
		"Everyone clapped. Even the brick.",
	},
}
Brain.EMOTES = { dance = "dance", ["do a dance"] = "dance", ["dance 2"] = "dance2", dance2 = "dance2", ["dance 3"] = "dance3", dance3 = "dance3", wave = "wave", ["wave hi"] = "wave", cheer = "cheer", laugh = "laugh", point = "point" }
Brain.UNITS = {
	s = 1, sec = 1, secs = 1, second = 1, seconds = 1,
	m = 60, min = 60, mins = 60, minute = 60, minutes = 60,
	h = 3600, hr = 3600, hrs = 3600, hour = 3600, hours = 3600,
	d = 86400, day = 86400, days = 86400,
}
Brain.MAX_FACTS = 30
Brain.MAX_TIMER = 86400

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
		facts = {},
		affection = math.clamp(tonumber(opts.affection) or 0, -10, 10),
		pending = nil,
	}
	if type(opts.facts) == "table" then
		for _, f in ipairs(opts.facts) do
			if type(f) == "string" then self:addFact(f) end
		end
	end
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
	if any(rest, { "closest", "nearest", "near me", "close to me" }) then
		local p = self:nearest(world)
		if p then return p, p.display or p.name end
	end
	if has(rest, "random") or has(rest, "anyone") or has(rest, "someone") then
		local people = world and world.people or {}
		if #people > 0 then
			local p = people[self.rand(1, #people)]
			return p, p.display or p.name
		end
	end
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
	if self:hasCmd(world, "emote") then
		local e = Brain.EMOTES[w]
		if e then
			local act = { type = "cmd", name = "emote", arg = e, state = true }
			self:remember({ act }, "emote")
			return self:pick("emote", { x = string.gsub(e, "%d", "") }), { act }, "emote"
		end
		if oneOf(w, { "dance off", "stop dance", "dance stop" }) then
			if self.mem.lastToggle == "emote" then self.mem.lastToggle = nil end
			return self:pick("dancestop"), { { type = "cmd", name = "emote", state = false } }, "emote"
		end
	end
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

local function fmtNumber(n)
	if n ~= n or n == math.huge or n == -math.huge then return nil end
	if math.abs(n - math.floor(n + 0.5)) < 1e-9 and math.abs(n) < 1e15 then
		return string.format("%d", math.floor(n + 0.5))
	end
	local s = string.format("%.4f", n)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return s
end

function Brain.calc(expr)
	local s = string.gsub(tostring(expr or ""), "%s+", "")
	if s == "" or #s > 120 then return nil end
	local pos = 1
	local fail = false
	local zero = false
	local function peek()
		return string.sub(s, pos, pos)
	end
	local parseExpr
	local function primary()
		if string.sub(s, pos, pos + 3) == "sqrt" then
			pos = pos + 4
			local v = primary()
			if not v or v < 0 then
				fail = true
				return nil
			end
			return math.sqrt(v)
		end
		if peek() == "(" then
			pos = pos + 1
			local v = parseExpr()
			if peek() ~= ")" then
				fail = true
				return nil
			end
			pos = pos + 1
			return v
		end
		local num = string.match(s, "^%d+%.?%d*", pos) or string.match(s, "^%.%d+", pos)
		if not num then
			fail = true
			return nil
		end
		pos = pos + #num
		return tonumber(num)
	end
	local function unary()
		if peek() == "-" then
			pos = pos + 1
			local v = unary()
			return v and -v or nil
		end
		if peek() == "+" then
			pos = pos + 1
			return unary()
		end
		local v = primary()
		if v and peek() == "^" then
			pos = pos + 1
			local e = unary()
			if not e or math.abs(e) > 1000 then
				fail = true
				return nil
			end
			v = v ^ e
		end
		return v
	end
	local function term()
		local v = unary()
		while v and not fail do
			local op = peek()
			if op ~= "*" and op ~= "/" and op ~= "%" then break end
			pos = pos + 1
			local r = unary()
			if not r then
				fail = true
				return nil
			end
			if (op == "/" or op == "%") and r == 0 then
				zero = true
				return nil
			end
			if op == "*" then
				v = v * r
			elseif op == "/" then
				v = v / r
			else
				v = v % r
			end
		end
		return v
	end
	parseExpr = function()
		local v = term()
		while v and not fail do
			local op = peek()
			if op ~= "+" and op ~= "-" then break end
			pos = pos + 1
			local r = term()
			if not r then
				fail = true
				return nil
			end
			v = op == "+" and v + r or v - r
		end
		return v
	end
	local v = parseExpr()
	if zero then return nil, "zero" end
	if fail or not v or pos <= #s then return nil end
	return v
end

function Brain.mathOf(raw)
	local s = " " .. lower(raw) .. " "
	s = string.gsub(s, "[%?!=]", " ")
	for _, p in ipairs({ "what is", "whats", "what's", "how much is", "calculate", "calc", "solve", "compute", "tell me", "can you", "please", "aiko", "equals", "equal" }) do
		s = string.gsub(s, " " .. p .. " ", " ")
	end
	s = string.gsub(s, "(%d+%.?%d*)%s*%%%s*of%s*(%d+%.?%d*)", "(%1/100*%2)")
	s = string.gsub(s, "(%d+%.?%d*)%s*percent%s*of%s*(%d+%.?%d*)", "(%1/100*%2)")
	s = string.gsub(s, "square root of", " sqrt ")
	s = string.gsub(s, "multiplied by", "*")
	s = string.gsub(s, "divided by", "/")
	s = string.gsub(s, "to the power of", "^")
	s = string.gsub(s, " plus ", "+")
	s = string.gsub(s, " minus ", "-")
	s = string.gsub(s, " times ", "*")
	s = string.gsub(s, " over ", "/")
	s = string.gsub(s, " mod ", "%%")
	s = string.gsub(s, " squared", "^2")
	s = string.gsub(s, " cubed", "^3")
	s = string.gsub(s, "(%d)%s*x%s*(%d)", "%1*%2")
	s = string.gsub(s, "(%d)%s*x%s*(%d)", "%1*%2")
	s = trim(s)
	if s == "" or not string.find(s, "%d") then return nil end
	if string.find(string.gsub(s, "sqrt", ""), "[^%d%s%.%+%-%*/%^%%%(%)]") then return nil end
	if not string.find(s, "[%+%-%*/%^%%]") and not string.find(s, "sqrt", 1, true) then return nil end
	if string.match(s, "^%-?%d+%.?%d*$") then return nil end
	return s
end

local function youify(s)
	local map = { i = "you", im = "you're", ["i'm"] = "you're", me = "you", my = "your", mine = "yours", am = "are", myself = "yourself", ive = "you've", ["i've"] = "you've", ill = "you'll", ["i'll"] = "you'll" }
	return (string.gsub(s, "[%a']+", function(word)
		local r = map[string.lower(word)]
		return r or word
	end))
end

function Brain:addFact(text)
	text = trim(string.gsub(tostring(text or ""), "%c", " "))
	text = string.gsub(text, "[%.!]+$", "")
	if text == "" then return false end
	if #text > 120 then text = string.sub(text, 1, 120) end
	local key = norm(text)
	local facts = self.mem.facts
	for i = #facts, 1, -1 do
		if norm(facts[i]) == key then return false end
	end
	facts[#facts + 1] = text
	while #facts > Brain.MAX_FACTS do
		table.remove(facts, 1)
	end
	return true
end

function Brain:factsText(max)
	local out = {}
	local facts = self.mem.facts
	for i = #facts, math.max(1, #facts - (max or 5) + 1), -1 do
		out[#out + 1] = youify(facts[i])
	end
	return out
end

function Brain:like(delta)
	self.mem.affection = math.clamp((self.mem.affection or 0) + delta, -10, 10)
end

function Brain:mood()
	local a = self.mem.affection or 0
	if a >= 6 then return "fond" end
	if a <= -4 then return "grumpy" end
	return "fine"
end

local function originalAfter(raw, word)
	local i, j = string.find(lower(raw), word, 1, true)
	if not i then return nil end
	return trim(string.sub(raw, j + 1))
end

function Brain:memorySkill(w, raw, c)
	local callMe = string.match(c, "^call me (.+)$") or string.match(c, "^my name is (.+)$") or string.match(c, "^im called (.+)$")
	if callMe then
		local original = string.match(raw, "[Cc]all me%s+(.+)$") or string.match(raw, "[Nn]ame is%s+(.+)$") or string.match(raw, "[Cc]alled%s+(.+)$") or callMe
		original = trim(string.sub((string.gsub(original, "[%.!%?,]+$", "")), 1, 24))
		self.mem.callMe = original
		return self:pick("callme", { name = original }), {}, "callme"
	end
	if any(w, { "forget everything", "forget all", "forget about me", "wipe your memory", "clear your memory", "reset your memory", "forget me" }) then
		self.mem.facts = {}
		self.mem.callMe = ""
		self.mem.affection = 0
		return self:pick("forgot"), {}, "forgot"
	end
	local drop = string.match(c, "^forget that (.+)$") or string.match(c, "^forget (.+)$")
	if drop then
		local q = norm(drop)
		local hit = false
		for i = #self.mem.facts, 1, -1 do
			if string.find(norm(self.mem.facts[i]), q, 1, true) then
				table.remove(self.mem.facts, i)
				hit = true
			end
		end
		return self:pick(hit and "forgotone" or "forgotnone"), {}, "forget"
	end
	if any(w, { "what do you remember", "what do you know about me", "what you know about me", "do you remember me", "tell me about me", "what have i told you", "what do you remember about me" }) then
		local list = self:factsText(5)
		if #list == 0 then return self:pick("recallnone"), {}, "recall" end
		return self:pick("recall", { x = listText(list, 5) }), {}, "recall"
	end
	if starts(c, { "remember", "dont forget" }) then
		local rest = originalAfter(raw, starts(c, { "remember" }) and "remember" or "forget")
		if rest then
			rest = string.gsub(rest, "^[Tt]hat%s+", "")
			rest = string.gsub(rest, "^[,:]%s*", "")
		end
		if rest and trim(rest) ~= "" and not oneOf(norm(rest), { "me", "this", "it" }) then
			self:addFact(rest)
			return self:pick("remembered"), {}, "remember"
		end
	end
	local favWhat = string.match(c, "^what is my favou?rite (.+)$") or string.match(c, "^whats my favou?rite (.+)$")
	if favWhat then
		favWhat = trim(favWhat)
		for i = #self.mem.facts, 1, -1 do
			local f = norm(self.mem.facts[i])
			local val = string.match(f, "favou?rite " .. favWhat .. " is (.+)$")
			if val then
				local orig = string.match(self.mem.facts[i], "[Ii][Ss]%s+(.+)$") or val
				return self:pick("favknown", { x = favWhat, y = orig }), {}, "fav"
			end
		end
		return self:pick("favunknown", { x = favWhat }), {}, "fav"
	end
	local favKey, favVal = string.match(c, "^my favou?rite ([%w ]-) is (.+)$")
	if favKey and favVal and words(favKey) <= 3 then
		local orig = string.match(raw, "[Ii][Ss]%s+(.-)[%.!]*$") or favVal
		self:addFact("my favorite " .. favKey .. " is " .. orig)
		return self:pick("favsaved", { x = favKey, y = orig }), {}, "fav"
	end
	local liked = string.match(c, "^i like (.+)$") or string.match(c, "^i love (.+)$") or string.match(c, "^i really like (.+)$")
	if liked and words(liked) <= 5 and not any(liked, { "you", "u", "it", "that", "this" }) then
		local orig = string.match(raw, "[Ll][Ii][Kk][Ee]%s+(.-)[%.!]*$") or string.match(raw, "[Ll][Oo][Vv][Ee]%s+(.-)[%.!]*$") or liked
		self:addFact("I like " .. orig)
		self:like(1)
		return self:pick("liked", { x = orig }), {}, "like"
	end
	return nil
end

local function plural(n, unit)
	return n .. " " .. unit .. (n == 1 and "" or "s")
end

function Brain.prettyTime(sec)
	sec = math.max(0, math.floor(sec + 0.5))
	if sec < 60 then return plural(sec, "second") end
	if sec < 3600 then
		local m, s = math.floor(sec / 60), sec % 60
		return s == 0 and plural(m, "minute") or (plural(m, "minute") .. " and " .. plural(s, "second"))
	end
	local h, m = math.floor(sec / 3600), math.floor((sec % 3600) / 60)
	return m == 0 and plural(h, "hour") or (plural(h, "hour") .. " and " .. plural(m, "minute"))
end

function Brain.duration(w)
	w = " " .. w .. " "
	w = string.gsub(w, " an? hour ", " 1 hour ")
	w = string.gsub(w, " an? minute ", " 1 minute ")
	w = string.gsub(w, " half an hour ", " 30 minutes ")
	w = string.gsub(w, " a sec ", " 1 second ")
	local total, found = 0, false
	for n, u in string.gmatch(w, "(%d+%.?%d*)%s*(%a+)") do
		local mul = Brain.UNITS[u]
		if mul then
			total = total + tonumber(n) * mul
			found = true
		end
	end
	if not found then return nil end
	return total
end

function Brain.characterOrder(text)
	local raw = trim(tostring(text or ""):gsub("%s+", " "):gsub("[%.!%?]+$", ""))
	if #raw == 0 or #raw > 280 then return nil end
	for _, prefix in ipairs({"hey", "aiko", "arona", "please", "can you", "could you", "would you", "please"}) do
		local _, last = lower(raw):find("^" .. prefix .. ",?%s+")
		if last then raw = raw:sub(last + 1) end
	end
	local first = lower(raw):find(",? please$")
	if first then raw = raw:sub(1, first - 1) end
	local w = lower(raw)
	local function order(action, target, value)
		return { type = "player", action = action, target = target, value = value }
	end
	if oneOf(w, {"stop","stop moving","stop following me","wait","wait here","stay","stay here","stay still","hold still","hold position","halt"}) then return order("stop") end
	if oneOf(w, {"jump","jump now","hop","do a jump"}) then return order("jump") end
	if oneOf(w, {"resume","resume patrol","resume goal","continue","carry on"}) then return order("resume") end
	if oneOf(w, {"follow","follow me","come here","come back","come to me"}) then return order("follow","me") end
	local move = starts(w, {"look around","go explore","explore","scout","wander","roam","walk freely","take a walk"})
	if move then
		local rest = trim(w:sub(#move + 1))
		local duration = Brain.duration(rest)
		if rest ~= "" and not duration then return nil end
		local act = oneOf(move, {"wander","roam","take a walk"}) and "wander" or "explore"
		return order(act, nil, duration or (move=="look around" and 30 or nil))
	end
	if oneOf(w, {"go home","return home","head home","go back home"}) then return order("goto","home") end
	local prefix = starts(w, {"save this place as","save this spot as","remember this place as","remember this spot as","name this place","call this place","save place","save spot","save as","patrol between","patrol","walk to","go back to","return to","run to","go to","goto","head to","move to","follow","look at","face"})
	if not prefix then return nil end
	local target = trim(raw:sub(#prefix+1))
	if target == "" or #target > 120 then return nil end
	if prefix:find("^patrol") then
		local i,j = lower(target):find("%s+and%s+")
		if not i then i,j = lower(target):find("%s+to%s+") end
		if i then target = target:sub(1,i-1)..","..target:sub(j+1) end
		return order("patrol",(target:gsub("%s*,%s*",",")))
	end
	if starts(prefix,{"save","remember","name","call"}) then return order("save_place",target) end
	if prefix=="follow" then return order("follow",target) end
	if prefix=="look at" or prefix=="face" then return order("look_at",target) end
	return order("goto",target)
end

function Brain:timerSkill(w, raw, c)
	if any(w, { "cancel my timers", "cancel timers", "cancel the timer", "cancel timer", "stop the timer", "stop my timer", "clear timers", "cancel my reminders", "cancel reminders", "cancel the reminder" }) then
		return self:pick("timersoff"), { { type = "aiko", action = "cancel_timers" } }, "timers"
	end
	local isRemind = starts(c, { "remind me" }) or has(c, "remind me")
	local isTimer = any(c, { "set a timer", "timer for", "start a timer", "set timer", "make a timer" }) or starts(c, { "timer" })
	if not (isRemind or isTimer) then return nil end
	local sec = Brain.duration(c)
	if not sec then return nil end
	if sec < 1 then sec = 1 end
	if sec > Brain.MAX_TIMER then return self:pick("timertoolong"), {}, "timer" end
	local text = ""
	if isRemind then
		local rest = originalAfter(raw, "remind me") or ""
		rest = string.gsub(rest, "[Ii]n%s+%d+%.?%d*%s*%a+", "")
		rest = string.gsub(rest, "[Ii]n%s+an?%s+%a+", "")
		rest = string.gsub(rest, "[Aa]fter%s+%d+%.?%d*%s*%a+", "")
		rest = trim(string.gsub(rest, "%s+", " "))
		rest = string.gsub(rest, "^[Tt][Oo]%s+", "")
		rest = string.gsub(rest, "^[Tt]hat%s+", "")
		rest = string.gsub(rest, "^[Aa]bout%s+", "")
		rest = trim(string.gsub(rest, "[%.!%?]+$", ""))
		text = string.sub(rest, 1, 100)
	end
	local nice = Brain.prettyTime(sec)
	return self:pick("timer", { x = nice }), { { type = "aiko", action = "timer", value = sec, target = text } }, "timer"
end

function Brain:nearest(world)
	local best
	for _, p in ipairs(world and world.people or {}) do
		if type(p.dist) == "number" and (not best or p.dist < best.dist) then best = p end
	end
	return best
end

function Brain:watchLine(ev)
	local cat = "watch_" .. tostring(ev and ev.kind or "")
	if not Brain.LINES[cat] then return nil end
	return self:pick(cat, { p = ev.who, x = ev.text })
end

function Brain:worldSkill(w, world, c)
	if any(w, { "what did i miss", "what happened", "whats going on", "what is going on", "what are they doing", "what are people doing", "what did they say", "anything happen" }) then
		local list = world.recent or {}
		if #list == 0 then return self:pick("missednone"), {}, "missed" end
		local few = {}
		for i = 1, math.min(#list, 4) do
			few[i] = list[i]
		end
		return self:pick("missed", { x = listText(few, 4) }), {}, "missed"
	end
	local saidBy = string.match(c, "^what did (.+) say$") or string.match(c, "^what did (.+) just say$")
	if saidBy then
		local q = lower(saidBy)
		for _, line in ipairs(world.recent or {}) do
			local who, msg = string.match(line, "^(.-) said: (.+)$")
			if who and string.find(lower(who), q, 1, true) then
				return who .. " said: " .. msg, {}, "missed"
			end
		end
		return "I didn't hear " .. saidBy .. " say anything.", {}, "missed"
	end
	if any(w, { "who is closest", "whos closest", "who is nearest", "whos nearest", "closest player", "nearest player", "who is near me", "whos near me", "anyone near me", "who is close to me", "closest person", "nearest person" }) then
		if #(world.people or {}) == 0 then return "Nobody else is here.", {}, "info" end
		local p = self:nearest(world)
		if not p then return "I can't see where anyone is right now.", {}, "info" end
		self.mem.lastPlayer = p
		return self:pick("nearest", { p = p.display or p.name, n = p.dist }), {}, "info"
	end
	local far = string.match(c, "^how far away is (.+)$") or string.match(c, "^how far is (.+)$") or string.match(c, "^distance to (.+)$")
	if far then
		local p, q = self:target(world, far)
		if not p then return self:pick("noone", { q = q ~= "" and q or far }), {}, "noone" end
		self.mem.lastPlayer = p
		if type(p.dist) ~= "number" then return self:pick("nodistance", { p = p.display or p.name }), {}, "info" end
		return self:pick("distance", { p = p.display or p.name, n = p.dist }), {}, "info"
	end
	local ageOf = string.match(c, "^how old is (.+)s account$") or string.match(c, "^how old is (.+) account$") or string.match(c, "^(.+)s account age$") or string.match(c, "^how old is (.+)$")
	if ageOf and not any(ageOf, { "you", "aiko", "roblox", "the server", "this game", "this server" }) then
		local p = self:target(world, ageOf)
		if p and tonumber(p.age) then
			self.mem.lastPlayer = p
			return self:pick("accountage", { p = p.display or p.name, n = p.age }), {}, "info"
		end
	end
	if any(w, { "how long have i been playing", "how long have i been here", "how long was i here", "how long have we been playing", "my playtime", "play time", "how long have i played" }) then
		return self:pick("played", { x = Brain.prettyTime(tonumber(world.session) or 0) }), {}, "info"
	end
	if any(w, { "how full is the server", "server size", "how many can join", "max players", "how big is the server", "is the server full" }) then
		local n = #(world.people or {}) + 1
		local m = tonumber(world.maxPlayers) or n
		return self:pick("server", { n = n, m = m }), {}, "info"
	end
	return nil
end

function Brain:rps(pick)
	local opts = { "rock", "paper", "scissors" }
	local mine = opts[self.rand(1, 3)]
	if mine == pick then return self:pick("rpstie", { x = mine }), {}, "rps" end
	local beats = { rock = "scissors", paper = "rock", scissors = "paper" }
	if beats[pick] == mine then
		self:like(1)
		return self:pick("rpswin", { x = mine }), {}, "rps"
	end
	return self:pick("rpslose", { x = mine }), {}, "rps"
end

local function rateScore(thing)
	local sum = 0
	for i = 1, #thing do
		sum = sum + string.byte(thing, i) * i
	end
	return (sum % 7) + 4
end

function Brain:gameSkill(w, raw, c)
	if any(w, { "rock paper scissors", "play rps", "rps", "rock paper scissor" }) then
		self.mem.pending = { kind = "rps", at = self.now() }
		return self:pick("rpsask"), {}, "rps"
	end
	local throw = oneOf(c, { "rock", "paper", "scissors", "scissor" })
	if throw then
		if throw == "scissor" then throw = "scissors" end
		return self:rps(throw)
	end
	if starts(c, { "magic 8 ball", "magic eight ball", "8 ball", "8ball", "magic ball", "eight ball" }) then
		return self:pick("ball"), {}, "ball"
	end
	if any(w, { "riddle", "tell me a riddle", "give me a riddle", "another riddle" }) then
		local list = Brain.RIDDLES
		local r = list[self.rand(1, #list)]
		self.mem.pending = { kind = "riddle", answers = r.a, show = r.show, tries = 0, at = self.now() }
		return r.q, {}, "riddle"
	end
	if any(w, { "trivia", "quiz me", "ask me a question", "quiz", "another question", "test me" }) then
		local list = Brain.TRIVIA
		local t = list[self.rand(1, #list)]
		self.mem.pending = { kind = "trivia", answers = t.a, show = t.show, tries = 0, at = self.now() }
		return t.q, {}, "trivia"
	end
	if any(w, { "ask me a would you rather", "would you rather question", "give me a would you rather", "play would you rather" }) then
		return self:pick("wyr"), {}, "wyr"
	end
	local n = string.match(c, "^count to (%d+)$")
	if n then
		n = math.clamp(tonumber(n) or 3, 1, 20)
		local out = {}
		for i = 1, n do
			out[i] = tostring(i)
		end
		return table.concat(out, ", ") .. ".", {}, "count"
	end
	local rep = string.match(raw, "^[Rr]epeat after me[,:]?%s*(.+)$")
	if rep then return string.sub(trim(rep), 1, 150), {}, "repeat" end
	local thing = string.match(c, "^rate my (.+)$") or string.match(c, "^rate (.+)$")
	if thing then
		if oneOf(thing, { "you", "yourself", "aiko" }) then return self:pick("rateself"), {}, "rate" end
		return self:pick("rate", { x = (string.match(c, "^rate my ") and "your " or "") .. thing, n = rateScore(thing) }), {}, "rate"
	end
	return nil
end

function Brain:answerPending(text, world)
	local p = self.mem.pending
	if not p then return nil end
	if self.now() - (p.at or 0) > 180 then
		self.mem.pending = nil
		return nil
	end
	local c = self:cleanup(text)
	if any(c, { "riddle", "trivia", "quiz", "rock paper scissors", "another question" }) then
		self.mem.pending = nil
		return nil
	end
	if p.kind == "rps" then
		self.mem.pending = nil
		local pick = any(c, { "rock", "paper", "scissors", "scissor" })
		if pick then return self:rps(pick == "scissor" and "scissors" or pick) end
		return nil
	end
	if any(c, { "i give up", "give up", "tell me", "what is it", "whats the answer", "the answer", "idk", "i dont know", "skip", "no idea" }) then
		self.mem.pending = nil
		return self:pick(p.kind == "riddle" and "riddlereveal" or "triviawrong", { x = p.show }), {}, "reveal"
	end
	for _, a in ipairs(p.answers or {}) do
		if has(c, a) then
			self.mem.pending = nil
			self:like(1)
			return self:pick(p.kind == "riddle" and "riddleright" or "triviaright", { x = p.show }), {}, "right"
		end
	end
	return nil
end

function Brain:wrongGuess(text)
	local p = self.mem.pending
	if not p or (p.kind ~= "riddle" and p.kind ~= "trivia") then return nil end
	local c = self:cleanup(text)
	if words(c) > 5 or self:isQuestion(c) then
		self.mem.pending = nil
		return nil
	end
	p.tries = (p.tries or 0) + 1
	if p.kind == "trivia" or p.tries >= 3 then
		self.mem.pending = nil
		return self:pick(p.kind == "riddle" and "riddlereveal" or "triviawrong", { x = p.show }), {}, "reveal"
	end
	return self:pick("riddlewrong"), {}, "wrong"
end

local KEY_WORDS = {
	space = true, spacebar = true, enter = true, ["return"] = true, tab = true, backspace = true, shift = true, ctrl = true,
	control = true, alt = true, up = true, down = true, left = true, right = true, capslock = true,
}
local VAGUE_SAY = {
	something = "any", anything = "any", whatever = "any", ["something random"] = "any", ["something cool"] = "any",
	["something funny"] = "joke", ["a joke"] = "joke", ["something nice"] = "nice", ["something sweet"] = "nice",
	["something smart"] = "fact", ["a fact"] = "fact", ["something interesting"] = "fact",
}
local IN_PLACE = {
	"where i am", "where im at", "where i was", "my location", "same spot", "same place", "right here", "this spot",
	"my spot", "in place", "keep my spot", "at my location", "where my location", "where i stand", "here",
}
local REANIM_NAMES = {
	{ "fdless", { "fdless", "fd less", "fd" } },
	{ "atsuko", { "script reanimate", "atsuko reanimate", "atsuko" } },
	{ "gelatek", { "gelatek" } },
	{ "uhhhhhh", { "uhhhhhh", "uhhh", "uhh" } },
}
local VOICE_NAMES = { ashley = true, melo = true, luna = true, thalia = true, phoebe = true, leda = true, zephyr = true, kore = true, fish = true }
local VOICE_LABELS = { fish = "Fish Audio" }
local VOICE_STYLES = { robot = "robot", echo = "echo", radio = "radio", room = "room", chipmunk = "chipmunk", normal = "clean", clean = "clean", regular = "clean" }

local function listText_join(items)
	if #items == 1 then return items[1] end
	return table.concat(items, ", ", 1, #items - 1) .. " and " .. items[#items]
end

function Brain.keyOf(text)
	local k = string.lower(trim(text or ""))
	k = string.gsub(k, "^the ", "")
	k = string.gsub(k, " key$", "")
	k = string.gsub(k, " button$", "")
	k = string.gsub(k, " on my keyboard$", "")
	k = trim(k)
	if KEY_WORDS[k] then return k end
	if string.match(k, "^%w$") then return string.upper(k) end
	if string.match(k, "^f%d%d?$") then return string.upper(k) end
	return nil
end

function Brain:generate(kind)
	if kind == "joke" then return self:pick("joke") end
	if kind == "nice" then return self:pick("compliment") end
	if kind == "fact" then return self:pick("fact") end
	local pool = { "joke", "fact", "idle", "world" }
	return self:pick(pool[self.rand(1, #pool)])
end

function Brain:sayIntent(raw)
	local sayTxt = string.match(raw, "^[Ss]ay%s+(.+)$") or string.match(raw, "^[Tt]ell everyone%s+(.+)$") or string.match(raw, "^[Cc]hat%s+(.+)$")
	if not sayTxt then return nil end
	sayTxt = trim(sayTxt)
	local low = norm(sayTxt)
	local inChat = any(low, { "in chat", "in the chat", "to everyone", "in chat please", "to the server" }) ~= nil
	local core = low
	for _, p in ipairs({ "in the chat", "in chat please", "in chat", "to everyone", "to the server" }) do
		core = trim(string.gsub(" " .. core .. " ", " " .. p .. " ", " "))
	end
	local vague = VAGUE_SAY[core]
	if vague then
		local line = self:generate(vague)
		if inChat then
			local act = { type = "player", action = "say", target = line }
			self:remember({ act })
			return line, { act }, "say"
		end
		return line, {}, "saysomething"
	end
	local hiTo = string.match(core, "^hi to (.+)$") or string.match(core, "^hello to (.+)$")
	if hiTo then sayTxt = "Hi " .. cap(hiTo) .. "!" end
	if inChat then
		local stripped = string.gsub(sayTxt, "%s+[Ii]n%s+[Tt]he%s+[Cc]hat%s*$", "")
		stripped = string.gsub(stripped, "%s+[Ii]n%s+[Cc]hat%s*$", "")
		stripped = string.gsub(stripped, "%s+[Tt]o%s+[Ee]veryone%s*$", "")
		if trim(stripped) ~= "" then sayTxt = trim(stripped) end
	end
	local act = { type = "player", action = "say", target = sayTxt }
	self:remember({ act })
	return "Saying that in chat.", { act }, "say"
end

function Brain:keyIntent(w)
	local holdKey, holdFor = string.match(w, "^hold (.-) for (%d+%.?%d*)")
	if holdKey then
		local key = Brain.keyOf(holdKey)
		if key then
			local secs = math.clamp(tonumber(holdFor) or 1, 0.1, 10)
			local act = { type = "player", action = "press_key", target = key, value = secs }
			self:remember({ act })
			return "Holding " .. cap(key) .. " for " .. Brain.prettyTime(secs) .. ".", { act }, "key"
		end
	end
	local k = string.match(w, "^press (.+)$") or string.match(w, "^hit (.+)$") or string.match(w, "^tap (.+)$") or string.match(w, "^push (.+)$")
	if k then
		local keys, acts = {}, {}
		local listText = string.gsub(string.gsub(" " .. k .. " ", " and then ", ","), " then ", ",")
		listText = string.gsub(listText, " and ", ",")
		for piece in string.gmatch(listText, "[^,]+") do
			local key = Brain.keyOf(piece)
			if not key then
				keys = nil
				break
			end
			keys[#keys + 1] = cap(key)
			acts[#acts + 1] = { type = "player", action = "press_key", target = key }
		end
		if keys and #keys > 0 and #keys <= 5 then
			self:remember(acts)
			return "Pressing " .. listText_join(keys) .. ".", acts, "key"
		end
	end
	if oneOf(w, { "click", "left click", "click the screen", "tap the screen", "click once" }) then
		local act = { type = "player", action = "click", target = "left" }
		self:remember({ act })
		return "Click.", { act }, "click"
	end
	if oneOf(w, { "right click", "right click the screen" }) then
		local act = { type = "player", action = "click", target = "right" }
		self:remember({ act })
		return "Right click.", { act }, "click"
	end
	return nil
end

function Brain.inPlace(w)
	if not any(w, { "reset", "respawn", "refresh", "kill me", "die" }) then return false end
	return any(w, IN_PLACE) ~= nil
end

function Brain:refreshIntent(w, world)
	if not (Brain.inPlace(w) or oneOf(w, { "refresh", "refresh me", "refresh my character" })) then return nil end
	local act = self:hasCmd(world, "refresh") and { type = "cmd", name = "refresh", state = true } or { type = "player", action = "reset" }
	self:remember({ act })
	return act.type == "cmd" and "Refreshing you right where you stand." or "No refresh command here, so a normal reset.", { act }, "refresh"
end

function Brain.reanimName(w)
	for _, r in ipairs(REANIM_NAMES) do
		for _, word in ipairs(r[2]) do
			if has(w, word) then return r[1] end
		end
	end
	return nil
end

function Brain:reanimIntent(w)
	local name = Brain.reanimName(w)
	if not name then return nil end
	local wants = has(w, "reanimate") or has(w, "reanimation") or has(w, "reanim") or starts(w, { "use", "switch to", "start", "with" }) ~= nil
	if not wants then return nil end
	if any(w, { "deanimate", "stop" }) then return nil end
	local act = { type = "hub", action = "reanimate", target = name }
	self:remember({ act })
	local label = name == "fdless" and "FDless" or name == "atsuko" and "Script Reanimate" or cap(name)
	return label .. " it is. Reanimating.", { act }, "reanim"
end

function Brain:danceIntent(w, world)
	if world.reanimated and oneOf(w, { "dance off", "stop dance", "dance stop", "emote off", "stop the dance" }) then
		return self:pick("dancestop"), { { type = "hub", action = "emote_stop" } }, "dance"
	end
	local random = oneOf(w, { "dance", "do a dance", "random dance", "random emote", "do an emote", "emote", "dance please", "show me a dance", "dance something" })
	local named = string.match(w, "^do the (.+) dance$") or string.match(w, "^do the (.+) emote$") or string.match(w, "^play the (.+) emote$") or string.match(w, "^play the (.+) dance$") or string.match(w, "^dance (.+)$") or string.match(w, "^emote (.+)$") or string.match(w, "^do the (.+)$")
	if named and (oneOf(named, { "off", "again", "please" }) or Brain.EMOTES[w]) then named = nil end
	if not (random or named) then return nil end
	if not world.reanimated then
		if named and Brain.EMOTES[w] then return nil end
		return "I can only dance while you're reanimated. Say use fdless and I'll dance for you.", {}, "needreanim"
	end
	local act = { type = "hub", action = "emote", target = named or "" }
	self:remember({ act })
	return named and ("Doing the " .. named .. ".") or self:pick("emote", { x = "dance" }), { act }, "dance"
end

function Brain:prefsSkill(w, raw, c, world)
	if any(c, { "clear my preferences", "delete my preferences", "reset my preferences", "remove my preferences", "forget my preferences" }) then
		return "Okay, your preferences are empty now.", { { type = "aiko", action = "prefs", arg = "clear", target = "" } }, "prefs"
	end
	if any(c, { "what are my preferences", "show my preferences", "read my preferences", "what do my preferences say" }) then
		local p = trim(world.prefs or "")
		if p == "" then return "You don't have any preferences yet. Say add to my preferences and tell me.", {}, "prefs" end
		return "Your preferences say: " .. (#p > 220 and (string.sub(p, 1, 217) .. "...") or p), {}, "prefs"
	end
	local low = lower(raw)
	local i, j = string.find(low, "preferences", 1, true)
	if not i then return nil end
	local after = trim(string.sub(raw, j + 1))
	after = string.gsub(after, "^[Tt][Oo]%s+", "")
	after = string.gsub(after, "^[Tt]hat%s+", "")
	after = string.gsub(after, "^[Aa]re%s+", "")
	after = string.gsub(after, "^[:,]%s*", "")
	local before = trim(string.sub(raw, 1, i - 1))
	local mode
	if starts(c, { "set my preferences", "change my preferences", "my preferences are", "make my preferences" }) then
		mode = "set"
	elseif starts(c, { "add" }) then
		mode = "add"
		if after == "" then
			after = trim(string.gsub(string.gsub(before, "^[Aa]dd%s+", ""), "%s+[Tt]o%s+[Mm]y%s*$", ""))
		end
	end
	if not mode or trim(after) == "" then return nil end
	return mode == "set" and "Okay, your preferences are set." or "Added to your preferences.", { { type = "aiko", action = "prefs", arg = mode, target = trim(after) } }, "prefs"
end

local function settingAct(key, value)
	return { { type = "aiko", action = "setting", target = key, value = value } }
end

function Brain:settingSkill(w, world)
	local v = world.voice or {}
	local name = string.match(w, "voice to (%a+)") or string.match(w, "^use (%a+) voice$") or string.match(w, "^use the (%a+) voice$") or string.match(w, "^switch to (%a+)$") or string.match(w, "^talk with (%a+)$") or string.match(w, "^use (%a+)$")
	if not name and string.find(w, "fish audio", 1, true) and (has(w, "voice") or has(w, "use") or has(w, "switch")) then name = "fish" end
	if name and VOICE_NAMES[name] then
		return "Okay, switching to " .. (VOICE_LABELS[name] or cap(name)) .. ".", settingAct("voiceName", name), "setting"
	end
	local style = string.match(w, "(%a+) voice$") or string.match(w, "^talk like a (%a+)$") or string.match(w, "^sound like a (%a+)$")
	if style and VOICE_STYLES[style] and (has(w, "voice") or has(w, "talk") or has(w, "sound")) then
		local st = VOICE_STYLES[style]
		local line = st == "robot" and "Robot voice on. Beep boop." or st == "clean" and "Back to my normal voice." or (cap(st) .. " voice on.")
		return line, settingAct("voiceStyle", st), "setting"
	end
	local pitchTo = string.match(w, "pitch to (%d+%.?%d*)")
	if pitchTo then return "Pitch set to " .. pitchTo .. ".", settingAct("voicePitch", tonumber(pitchTo)), "setting" end
	local cur = tonumber(v.pitch) or 1.14
	if any(w, { "talk higher", "higher voice", "higher pitch", "raise your pitch", "speak higher", "pitch up", "cuter voice", "squeakier" }) then
		local n = math.min(1.35, cur + 0.06)
		return "Higher it is.", settingAct("voicePitch", math.floor(n * 100 + 0.5) / 100), "setting"
	end
	if any(w, { "talk lower", "lower voice", "lower pitch", "deeper voice", "lower your pitch", "speak lower", "pitch down" }) then
		local n = math.max(0.9, cur - 0.06)
		return "Going a bit deeper.", settingAct("voicePitch", math.floor(n * 100 + 0.5) / 100), "setting"
	end
	local vol = tonumber(v.volume) or 1
	local volTo = string.match(w, "volume to (%d+%.?%d*)")
	if volTo then return "Volume set to " .. volTo .. ".", settingAct("voiceVolume", tonumber(volTo)), "setting" end
	if any(w, { "talk louder", "speak louder", "be louder", "louder please", "i cant hear you" }) then
		return "Louder. Can you hear me now?", settingAct("voiceVolume", math.min(2, vol + 0.25)), "setting"
	end
	if any(w, { "talk quieter", "speak softer", "be quieter", "talk softer", "too loud", "speak quieter" }) then
		return "Okay, softer.", settingAct("voiceVolume", math.max(0.1, vol - 0.25)), "setting"
	end
	if any(w, { "mute yourself", "stop talking out loud", "dont talk out loud", "stop speaking", "only write", "dont speak" }) then
		return "Okay, I'll only write.", settingAct("voiceSpeak", false), "setting"
	end
	if any(w, { "talk out loud", "unmute yourself", "speak out loud", "use your voice", "speak again", "talk to me out loud" }) then
		return "I'm back on the mic.", settingAct("voiceSpeak", true), "setting"
	end
	if any(w, { "stop talking by yourself", "talk less", "stop chatting by yourself", "dont talk by yourself" }) then
		return "Okay, I'll stay quiet unless you talk to me.", settingAct("aikoChatty", false), "setting"
	end
	if any(w, { "talk by yourself", "keep me company", "talk more", "chat by yourself" }) then
		return "Okay, I'll chat now and then.", settingAct("aikoChatty", true), "setting"
	end
	if any(w, { "stop reacting", "dont react", "stop commenting", "no more comments" }) then
		return "No more comments from me.", settingAct("aikoReact", false), "setting"
	end
	if any(w, { "react again", "start reacting", "you can react", "comment again" }) then
		return "Okay, I'll react again.", settingAct("aikoReact", true), "setting"
	end
	return nil
end

function Brain:skills(text, world)
	world = world or {}
	local raw = trim(text)
	local w = norm(raw)
	if w == "" then return nil end
	local c = self:cleanup(raw)
	local r, a, tag = self:memorySkill(w, raw, c)
	if r then return r, a, tag end
	r, a, tag = self:prefsSkill(w, raw, c, world)
	if r then return r, a, tag end
	r, a, tag = self:settingSkill(c, world)
	if r then return r, a, tag end
	r, a, tag = self:timerSkill(w, raw, c)
	if r then return r, a, tag end
	local expr = Brain.mathOf(raw)
	if expr then
		local v, why = Brain.calc(expr)
		if why == "zero" then return self:pick("mathzero"), {}, "math" end
		local shown = v and fmtNumber(v)
		if shown then
			local pretty = string.gsub(string.gsub(expr, "%s+", " "), "%(([%d%.]+)/100%*([%d%.]+)%)", "%1%% of %2")
			pretty = string.gsub(pretty, "sqrt%s*", "the square root of ")
			return self:pick("math", { x = trim(pretty), n = shown }), {}, "math"
		end
	end
	r, a, tag = self:worldSkill(w, world, c)
	if r then return r, a, tag end
	r, a, tag = self:info(w, world)
	if r then return r, a, tag end
	r, a, tag = self:gameSkill(w, raw, c)
	if r then return r, a, tag end
	r, a, tag = self:fun(w, raw)
	if r then return r, a, tag end
	return nil
end

function Brain:tryLocal(text, world)
	world = world or {}
	local r, a, tag = self:answerPending(text, world)
	if r then return r, a or {}, tag end
	r, a, tag = self:tryAct(text, world)
	if r then
		self.mem.pending = nil
		return r, a, tag
	end
	r, a, tag = self:wrongGuess(text)
	if r then return r, a, tag end
	return self:skills(text, world)
end

function Brain:story()
	local S = Brain.STORY
	local function one(list)
		return list[self.rand(1, #list)]
	end
	return "Once, " .. one(S.heroes) .. " in " .. one(S.places) .. " found " .. one(S.finds) .. ". " .. one(S.twists)
end

function Brain:idle()
	if self.rand(1, 4) == 1 then return self:pick("fact") end
	return self:pick("idle")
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
	world = world or {}
	local name = self:nameOf(world)
	if w == "" then return self:pick("wake"), {}, "wake" end
	local n = words(w)
	if (any(w, { "script", "scripts", "code", "gui", "ui", "loadstring" }) and any(w, { "write", "make", "create", "code", "build", "fix", "give me", "send me", "need" })) then
		return self:pick("script"), {}, "script"
	end
	if any(w, { "tell me a story", "story", "tell a story", "bedtime story" }) then
		return self:story(), {}, "story"
	end
	if any(w, { "roast me", "roast", "insult me" }) then return self:pick("roast"), {}, "roast" end
	if any(w, { "compliment me", "say something nice", "compliment", "make me feel good" }) then return self:pick("compliment"), {}, "compliment" end
	if any(w, { "do you like me", "how do you feel about me", "what do you think of me", "am i your favorite", "do you hate me", "are we friends" }) then
		local a = self.mem.affection or 0
		return self:pick(a >= 6 and "feel_high" or a >= 0 and "feel_mid" or "feel_low"), {}, "feel"
	end
	if any(w, { "world domination", "take over the world", "evil plan", "your plan", "are you evil" }) then return self:pick("world"), {}, "world" end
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
			if cat == "praise" or cat == "love" or cat == "thanks" then
				self:like(1)
			elseif cat == "insult" then
				self:like(-2)
			end
			local mood = self:mood()
			if cat == "greet" and self.mem.met == 0 then
				cat = "first"
			elseif cat == "greet" and mood == "fond" then
				cat = "greet_fond"
			elseif cat == "howareyou" and mood == "grumpy" then
				cat = "grumpy"
			end
			return self:pick(cat, { name = name }), {}, cat
		end
	end
	if self:isQuestion(w) then
		local t = self:matchCmd(w, world)
		if t then
			local def = t.def
			local usage = type(def.usage) == "string" and def.usage or def.id
			return "Just tell me " .. def.id .. " and I'll do it. Or type " .. (world.prefix or ";") .. usage .. ".", {}, "how"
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
	local said, saidActs, saidTag = self:sayIntent(raw)
	if said then return said, saidActs, saidTag end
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
	local r, a, tag = self:keyIntent(w)
	if r then return r, a, tag end
	r, a, tag = self:refreshIntent(w, world)
	if r then return r, a, tag end
	r, a, tag = self:reanimIntent(w)
	if r then return r, a, tag end
	r, a, tag = self:danceIntent(w, world)
	if r then return r, a, tag end
	r, a, tag = self:followUp(w, world)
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
	if Brain.inPlace(norm(raw)) then return self:act(raw, world) end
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
	local reply, actions, tag = self:tryLocal(raw, world)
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
	elseif event == "player_joined" then
		local who = world and world.joined
		if not who or who == "" then return nil end
		line = self:pick("player_joined", { p = who })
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
