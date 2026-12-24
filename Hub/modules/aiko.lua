local Aiko = {}

Aiko.NAME = "Aiko"
Aiko.MEMORY_FILE = "aiko.json"
Aiko.ROOM_LEN = 16
Aiko.LOW_HP = 0.25
Aiko.QUIET_AFTER = 12
Aiko.HEARD_FOR = 3
Aiko.MAX_VOICE_TEXT = 400
Aiko.GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
Aiko.KEEP_VOICE_FILES = 3
Aiko.MODULES = { "aiko_util", "aiko_brain", "aiko_actions", "aiko_voice", "aiko_cloud", "aiko_knowledge", "aiko_watch" }
Aiko.WATCH_GAP = 40
Aiko.MENTION_GAP = 15
Aiko.WATCH_CHANCE = { mention = 1, died = 0.6, joined = 0.5, left = 0.4, tool = 0.4, chat = 0.12 }

local ctx
local U
local brain, actions, voice, cloud, knowledge, persona, watch
local state = {}

local function fresh()
	return {
		alive = false,
		busy = false,
		ws = nil,
		wsRoom = nil,
		wsGen = 0,
		wsStatus = "off",
		recentAt = 0,
		recentText = "",
		conns = {},
		gameName = nil,
		greeted = false,
		lowSince = nil,
		savedMet = 0,
		savedSig = "",
		startedAt = 0,
		lastTalk = 0,
		idleAfter = 300,
		lastJoined = nil,
		relayInfo = nil,
		infoBusy = false,
		bodyQuietAt = -1e9,
		heardAt = -1e9,
		watchAt = -1e9,
	}
end
state = fresh()

local function keep(conn)
	if conn then state.conns[#state.conns + 1] = conn end
	return conn
end

local function fire(name)
	if ctx and ctx.Bus and ctx.Bus.fire then pcall(ctx.Bus.fire, name) end
end

local function need(name)
	local injected = ctx.AikoModules and ctx.AikoModules[name]
	if injected then return injected end
	if name == "aiko_brain" and ctx.AikoBrain then return ctx.AikoBrain end
	local load = ctx.Core and ctx.Core.loadModule
	if type(load) ~= "function" then return nil end
	local ok, mod = pcall(load, name)
	return ok and type(mod) == "table" and mod or nil
end

local function loadData(path, injected)
	if injected ~= nil then return injected end
	local load = ctx.Core and ctx.Core.loadModule
	if type(load) ~= "function" then return nil end
	local ok, data = pcall(load, "@" .. path)
	return ok and type(data) == "table" and data or nil
end

function Aiko.baseUrl()
	if not ctx then return nil end
	local S = ctx.S
	if S and type(S.relayUrl) == "string" and U.trim(S.relayUrl) ~= "" then
		local u = U.httpUrl(S.relayUrl)
		if u then return u end
	end
	local R = ctx.Core and ctx.Core.Relay
	if R and type(R.url) == "function" then
		local ok, got = pcall(R.url)
		local u = ok and U.httpUrl(got) or nil
		if u then return u end
	end
	if R and type(R.fetchShared) == "function" then
		local ok, shared = pcall(R.fetchShared)
		local u = ok and U.httpUrl(shared) or nil
		if u then return u end
	end
	return nil
end

function Aiko.newRoomCode()
	local hex = ""
	pcall(function()
		local g = game:GetService("HttpService"):GenerateGUID(false)
		hex = string.lower((string.gsub(tostring(g), "[^%x]", "")))
	end)
	if #hex < Aiko.ROOM_LEN or string.match(hex, "^0+$") then
		local t = {}
		for i = 1, Aiko.ROOM_LEN do
			t[i] = string.format("%x", math.random(0, 15))
		end
		hex = table.concat(t)
	end
	return "aiko-" .. string.sub(hex, 1, Aiko.ROOM_LEN)
end

function Aiko.weakRoom(code)
	code = tostring(code or "")
	return #code < 12 or string.match(code, "^aiko%-%d%d%d%d$") ~= nil
end

function Aiko.ensureRoom(renew)
	if not ctx or not ctx.S then return nil end
	local code = string.gsub(U.trim(tostring(ctx.S.voiceRoom or "")), "[^%w%-]", "")
	if renew or code == "" or Aiko.weakRoom(code) then
		code = Aiko.newRoomCode()
		ctx.S.voiceRoom = code
		if ctx.saveSettings then pcall(ctx.saveSettings) end
	end
	return code
end

function Aiko.voiceLink()
	local base = Aiko.baseUrl()
	local code = Aiko.ensureRoom()
	if not base then return nil, code end
	return base .. "/voice?code=" .. code, code
end

function Aiko.parseWake(text)
	local clean = (string.gsub(string.gsub(tostring(text or ""), "^%s+", ""), "%s+$", ""))
	if clean == "" then return nil end
	local low = string.gsub(string.lower(clean), "[%s%p]+$", "")
	if low == "aiko" or low == "hey aiko" or low == "hi aiko" or low == "hey ai" or low == "ok aiko" or low == "okay aiko" then
		return ""
	end
	local rest = string.match(clean, "^[Hh][Ee][Yy]%s+[Aa][Ii][Kk][Oo][%s,:;!%-%.]+(.+)$")
		or string.match(clean, "^[Hh][Ii]%s+[Aa][Ii][Kk][Oo][%s,:;!%-%.]+(.+)$")
		or string.match(clean, "^[Oo][Kk][Aa]?[Yy]?%s+[Aa][Ii][Kk][Oo][%s,:;!%-%.]+(.+)$")
		or string.match(clean, "^[Aa][Ii][Kk][Oo][%s,:;!%-%.]+(.+)$")
		or string.match(clean, "^[Hh][Ee][Yy]%s+[Aa][Ii][%s,:;!%-%.]+(.+)$")
		or string.match(clean, "^[Oo][Kk]%s+[Aa][Ii][%s,:;!%-%.]+(.+)$")
		or string.match(clean, "^[Aa][Ii][,:;!]+%s*(.+)$")
	if rest then return (string.gsub(string.gsub(rest, "^%s+", ""), "%s+$", "")) end
	return nil
end

function Aiko.claims(text)
	if not ctx or not ctx.S or not state.alive then return false end
	if not (ctx.S.voiceBeta and ctx.S.voiceWake ~= false) then return false end
	return Aiko.parseWake(text) ~= nil
end

local function gameName()
	if state.gameName ~= nil then return state.gameName or nil end
	state.gameName = false
	task.spawn(function()
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
		end)
		if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
			state.gameName = info.Name
		end
	end)
	return nil
end

local function device()
	local ok, kind = pcall(function()
		local uis = game:GetService("UserInputService")
		if uis.TouchEnabled and not uis.KeyboardEnabled then return "phone" end
		if uis.GamepadEnabled and not uis.KeyboardEnabled then return "console" end
		return "pc"
	end)
	return ok and kind or "pc"
end

local function rounded(v)
	v = tonumber(v)
	return v and math.floor(v + 0.5) or nil
end

local function readPrefs()
	local get = ctx.Core and ctx.Core.aiGet
	if type(get) ~= "function" then return "" end
	local ok, p = pcall(get, "prefs")
	return ok and type(p) == "string" and p or ""
end

local function emoteNames()
	local EP = ctx.Core and ctx.Core.EmotesPage
	local E = EP and EP.lib
	if not (E and E.list) then return {} end
	local ok, list = pcall(E.list)
	if not ok or type(list) ~= "table" then return {} end
	local out = {}
	for i = 1, math.min(#list, 40) do
		out[i] = tostring(list[i])
	end
	return out
end

function Aiko.world()
	local _, hum, myRoot = actions.charHum()
	local jp = nil
	if hum then
		local okJ, got = pcall(function()
			if hum.UseJumpPower ~= false then return hum.JumpPower end
			return hum.JumpHeight
		end)
		jp = okJ and rounded(got) or nil
	end
	local S = ctx.S or {}
	local w = {
		me = {
			name = ctx.LP and (ctx.LP.DisplayName or ctx.LP.Name) or "Player",
			hp = hum and rounded(hum.Health) or nil,
			maxHp = hum and rounded(hum.MaxHealth) or nil,
			speed = hum and rounded(hum.WalkSpeed) or nil,
			jump = jp,
			sit = hum and hum.Sit == true or false,
		},
		people = {},
		cmds = {},
		on = {},
		scripts = {},
		tools = nil,
		placeId = game and game.PlaceId or 0,
		game = gameName(),
		prefix = S.prefix or ";",
		session = os.clock() - state.startedAt,
		joined = state.lastJoined,
		device = device(),
		reanimated = actions.reanimated(),
		reanimations = actions.reanimations(),
		voice = { name = voice and voice.name() or "ashley", style = voice and voice.style() or "clean", pitch = U.clamp(S.voicePitch, 0.85, 1.45, 1.14), volume = U.clamp(S.voiceVolume, 0, 2, 1) },
		prefs = readPrefs(),
		recent = watch and watch.recent(8) or {},
	}
	if ctx.Core and ctx.Core.Arona then w.arona = ctx.Core.Arona.context() end
	local R = ctx.Core and ctx.Core.Reanim
	if w.reanimated and R and R.provider then
		local ok, p = pcall(R.provider)
		if ok and type(p) == "table" then w.reanimation = p.name or p.id end
	end
	w.emotes = w.reanimated and emoteNames() or {}
	if ctx.Players then
		pcall(function()
			w.maxPlayers = tonumber(ctx.Players.MaxPlayers)
		end)
		pcall(function()
			for _, p in ipairs(ctx.Players:GetPlayers()) do
				if p ~= ctx.LP then
					local entry = { name = p.Name, display = p.DisplayName or p.Name }
					pcall(function()
						local r = actions.rootOf(p)
						if r and myRoot then entry.dist = rounded((r.Position - myRoot.Position).Magnitude) end
					end)
					pcall(function()
						entry.age = tonumber(p.AccountAge)
					end)
					w.people[#w.people + 1] = entry
				end
				if #w.people >= 40 then break end
			end
		end)
	end
	local Cmd = ctx.Cmd
	if Cmd and type(Cmd.list) == "table" then
		for _, def in ipairs(Cmd.list) do
			if type(def) == "table" and def.id and not def.hidden then
				w.cmds[#w.cmds + 1] = {
					id = def.id, kind = def.kind, name = def.name, aliases = def.aliases, offNames = def.offNames,
					needsPlayer = def.needsPlayer == true, usage = def.usage, desc = def.desc,
				}
			end
		end
	end
	if Cmd and type(Cmd.on) == "table" then
		for id, on in pairs(Cmd.on) do
			if on then w.on[id] = true end
		end
	end
	if ctx.Repo and type(ctx.Repo.entries) == "table" then
		for _, e in ipairs(ctx.Repo.entries) do
			if e and e.name then w.scripts[#w.scripts + 1] = { name = e.name, path = e.path, credit = e.credit } end
			if #w.scripts >= 200 then break end
		end
	end
	if ctx.LP then
		pcall(function()
			local bp = ctx.LP:FindFirstChildOfClass("Backpack")
			if not bp then return end
			w.tools = {}
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") then w.tools[#w.tools + 1] = item.Name end
			end
		end)
	end
	local MP = ctx.Player
	if MP and type(MP.cur) == "table" then
		w.song = tostring(MP.cur.name or MP.cur.title or "")
		w.playing = MP.state == "playing"
	end
	return w
end

function Aiko.collectContext(world)
	world = world or Aiko.world()
	local players, cmds, active, scripts, reanims = {}, {}, {}, {}, {}
	local sorted = {}
	for _, p in ipairs(world.people) do
		sorted[#sorted + 1] = p
	end
	table.sort(sorted, function(a, b)
		return (a.dist or 1e9) < (b.dist or 1e9)
	end)
	for _, p in ipairs(sorted) do
		local label = p.display ~= p.name and (p.display .. " (@" .. p.name .. ")") or p.name
		if p.dist then label = label .. ", " .. p.dist .. " studs away" end
		players[#players + 1] = label
		if #players >= 20 then break end
	end
	for _, def in ipairs(world.cmds) do
		cmds[#cmds + 1] = def.id
		if #cmds >= 70 then break end
	end
	for id in pairs(world.on) do
		active[#active + 1] = id
	end
	table.sort(active)
	for _, e in ipairs(world.scripts) do
		scripts[#scripts + 1] = e.name
		if #scripts >= 25 then break end
	end
	for _, p in ipairs(world.reanimations or {}) do
		reanims[#reanims + 1] = p.id .. (p.off and " (off for now)" or "")
	end
	return {
		placeId = world.placeId,
		game = world.game,
		player = world.me,
		device = world.device,
		reanimated = world.reanimated == true,
		reanimation = world.reanimation,
		reanimations = reanims,
		emotes = world.emotes or {},
		voice = world.voice or {},
		prefs = U.cut(world.prefs or "", 600),
		recent = world.recent or {},
		callMe = brain and brain.mem.callMe or "",
		facts = brain and brain:factsText(10) or {},
		mood = brain and brain:mood() or "fine",
		session = math.floor((world.session or 0) / 60),
		maxPlayers = world.maxPlayers,
		players = players,
		commands = cmds,
		activeCmds = active,
		scripts = scripts,
		song = world.song,
		pages = { "home", "scripts", "commands", "player", "ai", "running", "players", "settings", "emotes" },
	}
end

local function memPath()
	return ((ctx.Core and ctx.Core.LOCAL_DIR) or "Atsuko Hub") .. "/" .. Aiko.MEMORY_FILE
end

local function loadMemory()
	if not (ctx.FS and ctx.FS.read) then return {} end
	local ok, raw = pcall(ctx.FS.read, memPath())
	local data = ok and U.decoder(ctx.jsonDecode)(raw) or nil
	return data or {}
end

local function memSig()
	local m = brain.mem
	return tostring(m.callMe) .. "|" .. #m.facts .. "|" .. tostring(m.facts[#m.facts]) .. "|" .. tostring(m.affection)
end

local function saveMemory()
	if not (brain and ctx.FS and ctx.FS.write and ctx.jsonEncode) then return end
	state.savedMet = brain.mem.met
	state.savedSig = memSig()
	local enc = ctx.jsonEncode({ callMe = brain.mem.callMe, met = brain.mem.met, facts = brain.mem.facts, affection = brain.mem.affection })
	if enc then pcall(ctx.FS.write, memPath(), enc) end
end

local function maybeSave()
	if not brain then return end
	if memSig() ~= state.savedSig or state.savedMet == 0 or brain.mem.met - state.savedMet >= 10 then
		saveMemory()
	end
end

function Aiko.forget()
	if not brain then return false end
	brain.mem.facts = {}
	brain.mem.callMe = ""
	brain.mem.affection = 0
	saveMemory()
	return true
end

function Aiko.brain()
	return brain
end

function Aiko.knowledge()
	return knowledge
end

function Aiko.geminiKey()
	return cloud and cloud.geminiKey() or nil
end

function Aiko.cloudOn()
	return cloud ~= nil and cloud.on()
end

function Aiko.prompt(world, text)
	return cloud and cloud.prompt(world or Aiko.world(), text or "") or ""
end

function Aiko.localThink(text)
	if not brain then return "My brain didn't load. Check your internet, then reload the hub.", {} end
	local reply, acts = brain:think(text, Aiko.world())
	maybeSave()
	return reply, acts
end

local function knowledgeAnswer(text)
	if not (knowledge and brain) then return nil end
	local w = brain:cleanup(text)
	if not (brain:isQuestion(w) or string.match(w, "^explain ") or string.match(w, "^tell me about ")) then return nil end
	return knowledge.answer(text)
end

function Aiko.characterEvent(key,context,recent)
	if not state.alive or not cloud or state.busy or not (ctx.Core and ctx.Core.Arona and ctx.Core.aronaEvents) then return nil end
	local world={characterEvent=true,people={},cmds={},me={},arona=context.." Recent topics to avoid: "..table.concat(recent," / ")}
	return cloud.think("EVENT: "..key,world)
end

function Aiko.reply(text, opts)
	opts = opts or {}
	text = U.trim(tostring(text or ""))
	if not ctx or not state.alive then return nil, {}, "off", 0 end
	state.lastTalk = os.clock()
	local actor=ctx.Core and ctx.Core.Arona
	local hubRequest=actor and opts.source=="ai" and text:lower():match("^hub%s+")
	if hubRequest then text=text:sub(#hubRequest+1) end
	if actor and not hubRequest then
		local observation=actor.observation(text)
		if observation then return observation, {}, "local", 0 end
	end
	local session=actor and actor.session()
	local world = Aiko.world()
	if actor and not hubRequest then world.arona=actor.context(text) end
	if hubRequest then world.arona=nil end
	local goal
	if knowledge then knowledge.setRuntime(world) end
	local reply, acts, via
	if brain then
		reply, acts = brain:tryLocal(text, world)
		if reply then
			via = "local"
			brain:note(text, reply)
		end
	end
	if not reply and text ~= "" and opts.cloud ~= false and cloud then
		local extra
		reply, acts, extra = cloud.think(text, world)
		if reply then
			goal = extra and extra.goal
			via = extra and extra.via or "cloud"
			state.lastThought = extra and extra.thought or nil
			if brain then
				brain:note(text, reply)
				if extra and extra.remember and not actor then brain:addFact(extra.remember) end
			end
		end
	end
	if not reply then
		local answer = knowledgeAnswer(text)
		if answer then
			reply, acts, via = answer, {}, "knowledge"
			if brain then brain:note(text, reply) end
		elseif brain then
			reply, acts = brain:chat(text, world)
			via = "local"
		else
			reply, acts = Aiko.localThink(text)
			via = "local"
		end
	end
	if not state.alive then return nil, {}, "off", 0 end
	acts = acts or {}
	local ran = 0
	if actor and (ctx.Core.Arona~=actor or actor.session()~=session) then return nil,{},"cancelled",0 end
	if #acts > 0 and opts.exec ~= false then
		local why
		local body=false
		for _,a in ipairs(acts) do
			if type(a)=="table" and a.type=="player" then body=true end
		end
		if actor and body and not hubRequest then
			ran,why=actor.actions(acts,goal)
			if ran>0 and why then reply=why end
		else
			ran,why=actions.run(acts)
		end
		if ran == 0 then
			if why then
				local sentence = (string.gsub(U.trim(why), "^%l", string.upper))
				reply = sentence .. "."
			else
				reply = brain and brain:fail() or "That didn't work."
			end
		end
	end
	maybeSave()
	return reply, acts, via, ran
end

function Aiko.execActions(list)
	local ran = actions.run(list)
	return ran
end

function Aiko.execPlayer(act)
	return actions.player(act)
end

function Aiko.execHub(act)
	return actions.hub(act)
end

function Aiko.timers()
	return actions.timers
end

function Aiko.voice()
	return voice
end

function Aiko.voiceFiles()
	return voice and voice.files or {}
end

function Aiko.voiceCheck()
	if not voice then return false, "Her voice didn't load" end
	return voice.check()
end

function Aiko.speak(text, opts)
	if ctx and ctx.Core and ctx.Core.Arona and not (opts and opts.character) then return false end
	if not voice then return false end
	return voice.speak(U.cut(text, Aiko.MAX_VOICE_TEXT), opts)
end

function Aiko.stopVoice()
	if voice then voice.stop() end
end

function Aiko.barState()
	if not state.alive then return nil end
	if voice and voice.speaking then return { state = "speaking", sound = voice.sound } end
	if state.busy then return { state = "thinking" } end
	if os.clock() - state.heardAt < Aiko.HEARD_FOR then return { state = "listening" } end
	return nil
end

local function replyBack(text)
	if not state.ws then return end
	pcall(function()
		state.ws:Send(ctx.jsonEncode({ k = "reply", text = text }))
	end)
end

function Aiko.say(text, kind, dur)
	if not ctx or not state.alive or type(text) ~= "string" or text == "" then return end
	state.lastTalk = os.clock()
	if ctx.Core and ctx.Core.Arona then return ctx.Core.Arona.say(text) end
	if ctx.notify then ctx.notify(Aiko.NAME, text, kind or "info", dur or 4.5) end
	Aiko.speak(text)
	replyBack(text)
end

function Aiko.ask(text, source)
	if not ctx or not state.alive then return false end
	text = U.trim(tostring(text or ""))
	if state.busy then
		if ctx.notify then ctx.notify(Aiko.NAME, "Hold on, still thinking...", "info", 1.5) end
		return false
	end
	state.busy = true
	fire("aiko")
	task.spawn(function()
		local ok, reply, acts = pcall(Aiko.reply, text, { source = source })
		state.busy = false
		fire("aiko")
		if not state.alive then return end
		if not ok then
			Aiko.say("Something went wrong in my head. Try again?", "error", 3)
			return
		end
		if reply then Aiko.say(reply, (type(acts) == "table" and #acts > 0) and "ok" or "info") end
	end)
	return true
end

function Aiko.handleChat(msg)
	if not ctx or not ctx.S or type(msg) ~= "string" then return false end
	if actions and actions.saidRecently(msg) then return true end
	if not (ctx.S.voiceBeta and ctx.S.voiceWake ~= false) then return false end
	local prompt = Aiko.parseWake(msg)
	if prompt == nil then return false end
	local now = os.clock()
	if msg == state.recentText and now - state.recentAt < 0.8 then return true end
	state.recentText = msg
	state.recentAt = now
	Aiko.ask(prompt, "chat")
	return true
end

function Aiko.reactOn()
	return ctx ~= nil and ctx.S ~= nil and ctx.S.voiceBeta == true and ctx.S.aikoReact ~= false and state.alive
end

function Aiko.hush()
	state.bodyQuietAt = os.clock()
end

function Aiko.quietBody()
	if os.clock() - state.bodyQuietAt < Aiko.QUIET_AFTER then return true end
	local R = ctx and ctx.Core and ctx.Core.Reanim
	if R and (R.busy or R.starting) then return true end
	return actions ~= nil and actions.reanimated()
end

function Aiko.react(event)
	if ctx and ctx.Core and ctx.Core.Arona then return nil end
	if not brain or not Aiko.reactOn() then return nil end
	if (event == "died" or event == "low_hp") and Aiko.quietBody() then return nil end
	local line = brain:react(event, Aiko.world())
	if line then Aiko.say(line, event == "died" and "warn" or "info", 3.5) end
	return line
end

local function watchHumanoid(hum)
	keep(hum.HealthChanged:Connect(function(hp)
		if not state.alive then return end
		local max = tonumber(hum.MaxHealth) or 100
		if max <= 0 or hp <= 0 then return end
		if hp / max <= Aiko.LOW_HP then
			if not state.lowSince then
				state.lowSince = os.clock()
				Aiko.react("low_hp")
			end
		elseif hp / max > 0.5 then
			state.lowSince = nil
		end
	end))
	keep(hum.Died:Connect(function()
		if not state.alive then return end
		state.lowSince = nil
		Aiko.react("died")
	end))
end

local function watchCharacter(char)
	if not char then return end
	task.spawn(function()
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum and char.WaitForChild then
			local ok, got = pcall(char.WaitForChild, char, "Humanoid", 10)
			hum = ok and got or nil
		end
		if state.alive and hum then pcall(watchHumanoid, hum) end
	end)
end

function Aiko.watch()
	local lp = ctx.LP
	if not lp then return end
	pcall(function()
		keep(lp.CharacterAdded:Connect(watchCharacter))
	end)
	if lp.Character then watchCharacter(lp.Character) end
end

function Aiko.watchOn()
	return ctx ~= nil and ctx.S ~= nil and ctx.S.voiceBeta == true and ctx.S.aikoWatch ~= false and state.alive
end

function Aiko.observe(ev)
	if ctx and ctx.Core and ctx.Core.Arona then return nil end
	if type(ev) ~= "table" then return nil end
	if ev.kind == "joined" then state.lastJoined = ev.who end
	if not (brain and Aiko.watchOn()) then return nil end
	local gap = ev.kind == "mention" and Aiko.MENTION_GAP or Aiko.WATCH_GAP
	local t = os.clock()
	if t - state.watchAt < gap or state.busy then return nil end
	local chance = Aiko.WATCH_CHANCE[ev.kind] or 0
	if chance < 1 and math.random() > chance then return nil end
	local line = brain:watchLine(ev)
	if not line then return nil end
	state.watchAt = t
	Aiko.say(line, "info", 4)
	return line
end

function Aiko.events()
	return watch and watch.events or {}
end

function Aiko.greet()
	if state.greeted or not Aiko.reactOn() then return end
	state.greeted = true
	gameName()
	task.delay(4, function()
		if Aiko.reactOn() then Aiko.react("joined") end
	end)
end

function Aiko.disconnectVoice()
	state.wsGen = state.wsGen + 1
	state.wsRoom = nil
	if state.ws then
		pcall(function() state.ws:Close() end)
		state.ws = nil
	end
	state.wsStatus = "off"
end

local function onRoomMessage(raw)
	local msg = U.decoder(ctx.jsonDecode)(raw)
	if not msg then return end
	if msg.k == "listen" then
		state.heardAt = os.clock()
		fire("aiko")
	elseif msg.k == "voice" and type(msg.text) == "string" then
		local t = U.trim(msg.text)
		if t ~= "" and #t <= Aiko.MAX_VOICE_TEXT then
			local woke = Aiko.parseWake(t)
			Aiko.ask(woke ~= nil and woke or t, "voice")
		end
	end
end

function Aiko.syncVoice()
	if not ctx or not state.alive then return end
	local S = ctx.S
	if (ctx.Core and ctx.Core.Arona) or not (S and S.voiceBeta) then
		Aiko.disconnectVoice()
		Aiko.stopVoice()
		return
	end
	Aiko.greet()
	if not state.relayInfo then Aiko.fetchInfo() end
	local wsBase = U.wsUrl(Aiko.baseUrl())
	local room = Aiko.ensureRoom()
	if not wsBase or not (ctx.X and ctx.X.wsConnect) then
		state.wsStatus = wsBase and "no websocket" or "no relay"
		return
	end
	if state.ws and state.wsRoom == room then return end
	Aiko.disconnectVoice()
	state.wsGen = state.wsGen + 1
	local gen = state.wsGen
	state.wsRoom = room
	state.wsStatus = "connecting"
	task.spawn(function()
		local uid = tostring(ctx.LP and ctx.LP.UserId or 1000)
		local ok, ws = pcall(ctx.X.wsConnect, wsBase .. "/voice-room/" .. room .. "?u=" .. uid)
		if not state.alive or gen ~= state.wsGen or not ok or not ws then
			if gen == state.wsGen then state.wsStatus = "offline" end
			return
		end
		state.ws = ws
		state.wsStatus = "connected"
		if ws.OnMessage and ws.OnMessage.Connect then
			ws.OnMessage:Connect(function(raw)
				if state.alive and gen == state.wsGen then onRoomMessage(raw) end
			end)
		end
		if ws.OnClose and ws.OnClose.Connect then
			ws.OnClose:Connect(function()
				if state.ws == ws then
					state.ws = nil
					state.wsStatus = "disconnected"
				end
			end)
		end
	end)
end

function Aiko.fetchInfo()
	if state.infoBusy or not (ctx and ctx.Net and ctx.Net.request) then return end
	local base = Aiko.baseUrl()
	if not base then return end
	state.infoBusy = true
	task.spawn(function()
		local ok, code, raw = pcall(ctx.Net.request, "GET", base .. "/aiko/status", {})
		state.infoBusy = false
		if not state.alive then return end
		local d = ok and code == 200 and U.decoder(ctx.jsonDecode)(raw) or nil
		if d then
			state.relayInfo = d
			fire("relay")
		end
	end)
end

function Aiko.relayInfo()
	return state.relayInfo
end

function Aiko.status()
	if not (ctx and ctx.S and ctx.S.voiceBeta) then return "Off", false end
	local base = Aiko.baseUrl()
	local brainText
	if ctx.S.aikoCloud == false or not cloud then
		brainText = "her own, on this device"
	elseif cloud.geminiKey() then
		brainText = "Gemini, with your key"
	elseif base then
		brainText = "your Relay"
	else
		brainText = "her own, on this device"
	end
	local voiceText
	local want = voice and voice.name() or "ashley"
	local info = state.relayInfo
	local fishKey = voice and voice.fishKey()
	if ctx.S.voiceSpeak == false then
		voiceText = "off"
	elseif want == "fish" then
		if fishKey then
			voiceText = "Fish Audio, with your key" .. (voice.fishVoice() and "" or ", its default voice until you paste one in Fish voice")
		elseif base and info and info.fish == true then
			voiceText = "Fish Audio, through your Relay"
		elseif base then
			voiceText = "Melo. Fish Audio needs your free Fish key (Settings, AI) or one on the Relay"
		else
			voiceText = "none yet, add your free Fish key (Settings, AI)"
		end
	elseif not base then
		voiceText = fishKey and "Fish Audio, with your key" or "none yet, add your Relay link"
	else
		if want == "ashley" and info and info.azure ~= true then
			voiceText = "Melo. Ashley needs an Azure key on the Relay"
		else
			voiceText = string.upper(string.sub(want, 1, 1)) .. string.sub(want, 2)
		end
	end
	if cloud and cloud.quota then brainText = brainText .. " (Cloudflare's free limit is used up for today, so she thinks on her own)" end
	if cloud and cloud.share then brainText = brainText .. " (you used today's share of the shared Relay. Add your own free Gemini key on the AI page to keep going)" end
	local text = "On. Brain: " .. brainText .. ". Voice: " .. voiceText
	if knowledge then text = text .. ". Knows " .. knowledge.count() .. " things" end
	if state.wsStatus == "connected" then
		text = text .. ". Mic connected"
	elseif state.wsStatus == "no websocket" then
		text = text .. ". This executor can't do the mic link"
	end
	return text, base ~= nil
end

function Aiko.idleLoop()
	task.spawn(function()
		while state.alive do
			task.wait(30)
			if not state.alive then return end
			local S = ctx.S
			if not (ctx.Core and ctx.Core.Arona) and S and S.voiceBeta and S.aikoChatty and brain and not state.busy and os.clock() - state.lastTalk > state.idleAfter then
				state.idleAfter = 240 + math.random(0, 240)
				Aiko.say(brain:idle(), "info", 4)
			end
		end
	end)
end

local function build()
	local Brain = need("aiko_brain")
	if Brain and type(Brain.new) == "function" then
		local mem = loadMemory()
		brain = Brain.new({ callMe = mem.callMe, met = mem.met, facts = mem.facts, affection = mem.affection })
		state.savedMet = brain.mem.met
		state.savedSig = memSig()
	end
	local Actions = need("aiko_actions")
	actions = Actions.new({
		ctx = ctx,
		util = U,
		alive = function() return state.alive end,
		hush = Aiko.hush,
		say = function(text, kind, dur) Aiko.say(text, kind, dur) end,
		brain = function() return brain end,
	})
	local Voice = need("aiko_voice")
	if Voice then
		Aiko.fishId = Voice.fishId
		voice = Voice.new({
			ctx = ctx,
			util = U,
			alive = function() return state.alive end,
			baseUrl = Aiko.baseUrl,
			geminiKey = function() return cloud and cloud.geminiKey() or nil end,
			notify = function(text)
				if ctx.notify then ctx.notify(Aiko.NAME, text, "warn", 4) end
			end,
			onState = function() fire("aiko") end,
		})
		voice.clearOld()
	end
	persona = loadData("AikoAI/persona", ctx.AikoPersona)
	local Knowledge = need("aiko_knowledge")
	if Knowledge then
		knowledge = Knowledge.new({
			loadPack = function(name)
				local packs = ctx.AikoPacks
				return loadData("AikoAI/knowledge/" .. name, packs and packs[name] or nil)
			end,
		}).load()
	end
	local Watch = need("aiko_watch")
	if Watch then
		watch = Watch.new({
			ctx = ctx,
			util = U,
			alive = function() return state.alive end,
			onEvent = function(ev) Aiko.observe(ev) end,
		}).start()
	end
	local Cloud = need("aiko_cloud")
	if Cloud then
		cloud = Cloud.new({
			ctx = ctx,
			providers = ctx.Core.loadModule and ctx.Core.loadModule("ai_providers") or nil,
			util = U,
			baseUrl = Aiko.baseUrl,
			brain = function() return brain end,
			context = Aiko.collectContext,
			knowledge = knowledge,
			persona = function() return persona end,
		})
	end
end

function Aiko.init(c)
	ctx = c
	state = fresh()
	U = need("aiko_util")
	if not U then error("aiko_util didn't load", 0) end
	state.alive = true
	state.startedAt = os.clock()
	state.lastTalk = os.clock()
	build()
	if ctx.Core then ctx.Core.Aiko = Aiko end
	if ctx.Bus and ctx.Bus.on then
		ctx.Bus.on("relay", function() Aiko.syncVoice() end)
		ctx.Bus.on("reanim", function() Aiko.hush() end)
		ctx.Bus.on("running", function() Aiko.hush() end)
	end
	Aiko.watch()
	if not (ctx.Core and ctx.Core.Boot and ctx.Core.Boot.safe) then
		task.delay(2, function()
			if state.alive then Aiko.syncVoice() end
		end)
		if not ctx.NoIdle then Aiko.idleLoop() end
	end
	return Aiko
end

function Aiko.destroy()
	state.alive = false
	Aiko.disconnectVoice()
	for _, conn in ipairs(state.conns) do
		pcall(function() conn:Disconnect() end)
	end
	state.conns = {}
	if actions then actions.destroy() end
	if watch then watch.destroy() end
	if voice then voice.destroy() end
	if brain then saveMemory() end
end

return Aiko
