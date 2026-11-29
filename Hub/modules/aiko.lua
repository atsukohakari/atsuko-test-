local Aiko = {}

Aiko.NAME = "Aiko"
Aiko.DEFAULT_VOICE = "ashley"
Aiko.VOICES = { { "ashley", "Ashley" }, { "melo", "Melo" }, { "luna", "Luna" }, { "thalia", "Thalia" }, { "phoebe", "Phoebe" } }
Aiko.OLD_VOICE_FILE = "aiko_reply.mp3"
Aiko.KEEP_VOICE_FILES = 3
Aiko.MEMORY_FILE = "aiko.json"
Aiko.MAX_TIMERS = 10
Aiko.GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
Aiko.GEMINI_MODEL = "gemini-3.8-flash"
Aiko.ROOM_LEN = 16
Aiko.LOW_HP = 0.25

local ctx
local brain
local state = {
	alive = false,
	busy = false,
	followTarget = nil,
	followConn = nil,
	voiceSound = nil,
	voicePitchFx = nil,
	voiceGen = 0,
	ws = nil,
	wsRoom = nil,
	wsGen = 0,
	wsStatus = "off",
	recentAt = 0,
	recentText = "",
	said = {},
	conns = {},
	gameName = nil,
	greeted = false,
	lowSince = nil,
	savedMet = 0,
	savedSig = "",
	voiceSeq = 0,
	voiceStamp = 0,
	voiceFiles = {},
	timers = {},
	startedAt = 0,
	lastTalk = 0,
	idleAfter = 300,
	lastJoined = nil,
	relayInfo = nil,
	infoBusy = false,
}

local function trim(s)
	s = tostring(s or "")
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function lower(s)
	return string.lower(tostring(s or ""))
end

local function header(h, name)
	if type(h) ~= "table" then return nil end
	name = string.lower(name)
	for k, v in pairs(h) do
		if type(k) == "string" and string.lower(k) == name then return v end
	end
	return nil
end

local function keep(conn)
	if conn then state.conns[#state.conns + 1] = conn end
	return conn
end

local function httpUrl(url)
	if type(url) ~= "string" then return nil end
	url = trim(url)
	if url == "" then return nil end
	url = string.gsub(url, "/+$", "")
	if string.sub(url, 1, 6) == "wss://" then
		return "https://" .. string.sub(url, 7)
	elseif string.sub(url, 1, 5) == "ws://" then
		return "http://" .. string.sub(url, 6)
	elseif string.sub(url, 1, 8) == "https://" or string.sub(url, 1, 7) == "http://" then
		return url
	end
	return nil
end

local function wsUrl(url)
	local h = httpUrl(url)
	if not h then return nil end
	if string.sub(h, 1, 8) == "https://" then
		return "wss://" .. string.sub(h, 9)
	end
	return "ws://" .. string.sub(h, 8)
end

function Aiko.baseUrl()
	if not ctx then return nil end
	local S = ctx.S
	if S and type(S.relayUrl) == "string" and trim(S.relayUrl) ~= "" then
		local u = httpUrl(S.relayUrl)
		if u then return u end
	end
	local R = ctx.Core and ctx.Core.Relay
	if R and type(R.url) == "function" then
		local ok, got = pcall(R.url)
		local u = ok and httpUrl(got) or nil
		if u then return u end
	end
	if R and type(R.fetchShared) == "function" then
		local ok, shared = pcall(R.fetchShared)
		if ok then
			local u = httpUrl(shared)
			if u then return u end
		end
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
	if #code < 12 then return true end
	if string.match(code, "^aiko%-%d%d%d%d$") then return true end
	return false
end

function Aiko.ensureRoom(fresh)
	if not ctx or not ctx.S then return nil end
	local code = string.gsub(trim(tostring(ctx.S.voiceRoom or "")), "[^%w%-]", "")
	if fresh or code == "" or Aiko.weakRoom(code) then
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
	local clean = trim(text)
	if clean == "" then return nil end
	local low = string.gsub(lower(clean), "[%s%p]+$", "")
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
	if rest then
		return trim(rest)
	end
	return nil
end

function Aiko.claims(text)
	if not ctx or not ctx.S or not state.alive then return false end
	if not (ctx.S.voiceBeta and ctx.S.voiceWake ~= false) then return false end
	return Aiko.parseWake(text) ~= nil
end

local function charHum()
	local lp = ctx and ctx.LP
	local char = lp and lp.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	return char, hum, root
end

local function findPlayer(query)
	if not ctx or not ctx.Players then return nil end
	local q = lower(trim(query))
	if q == "" then return nil end
	local lp = ctx.LP
	local best
	for _, p in ipairs(ctx.Players:GetPlayers()) do
		if p ~= lp then
			local n = lower(p.Name)
			local d = lower(p.DisplayName or "")
			if n == q or d == q then return p end
			if string.sub(n, 1, #q) == q or string.sub(d, 1, #q) == q then
				best = best or p
			elseif string.find(n, q, 1, true) or string.find(d, q, 1, true) then
				best = best or p
			end
		end
	end
	return best
end

local function rootOf(p)
	local c = p and p.Character
	return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart) or nil
end

local function stopFollow()
	state.followTarget = nil
	if state.followConn then
		pcall(function() state.followConn:Disconnect() end)
		state.followConn = nil
	end
end

local function startFollow(target)
	stopFollow()
	if not target then return false end
	state.followTarget = target
	local ok, RunService = pcall(function() return game:GetService("RunService") end)
	if not ok or not RunService then return false end
	local lastMove = 0
	state.followConn = RunService.Heartbeat:Connect(function()
		if not state.alive or state.followTarget ~= target then
			stopFollow()
			return
		end
		local now = os.clock()
		if now - lastMove < 0.2 then return end
		lastMove = now
		local _, hum, root = charHum()
		local tr = rootOf(target)
		if hum and root and tr and (tr.Position - root.Position).Magnitude > 5 then
			pcall(function() hum:MoveTo(tr.Position) end)
		end
	end)
	return true
end

local function findScript(query)
	if not ctx or not ctx.Repo or type(ctx.Repo.entries) ~= "table" then return nil end
	local q = lower(trim(query))
	if q == "" then return nil end
	local best
	for _, e in ipairs(ctx.Repo.entries) do
		local n = lower(e.name or "")
		if n == q then return e end
		if string.find(n, q, 1, true) then best = best or e end
	end
	return best
end

local function sendRobloxChat(msg)
	msg = trim(msg)
	if msg == "" then return false end
	if #msg > 200 then msg = string.sub(msg, 1, 200) end
	state.said[msg] = os.clock()
	local ok1 = pcall(function()
		local tcs = game:GetService("TextChatService")
		local ch = tcs:FindFirstChild("TextChannels")
		local gen = ch and ch:FindFirstChild("RBXGeneral")
		if gen and gen.SendAsync then
			gen:SendAsync(msg)
		else
			error("no channel")
		end
	end)
	if ok1 then return true end
	local ok2, sent = pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		local ev = rs:FindFirstChild("DefaultChatSystemChatEvents")
		local say = ev and ev:FindFirstChild("SayMessageRequest")
		if say then
			say:FireServer(msg, "All")
			return true
		end
		return false
	end)
	return ok2 and sent == true
end

local function cmdDef(name)
	local Cmd = ctx and ctx.Cmd
	return Cmd and Cmd.by and Cmd.by[lower(name)] or nil
end

local function runCmd(name, arg, wantState)
	local Core = ctx and ctx.Core
	local cmd = lower(trim(tostring(name or "")))
	if cmd == "" or string.find(cmd, "[^%w_]") then return false end
	local def = cmdDef(cmd)
	local off = wantState == false
	local prefix = (ctx.S and ctx.S.prefix) or ";"
	local line = prefix .. cmd
	if off then
		if def and def.kind == "toggle" then
			line = prefix .. "un" .. def.id
		elseif string.sub(cmd, 1, 2) ~= "un" then
			line = prefix .. "un" .. cmd
		end
	elseif arg ~= nil and trim(tostring(arg)) ~= "" then
		line = line .. " " .. string.sub(string.gsub(trim(tostring(arg)), "[\r\n]", " "), 1, 120)
	end
	local D = Core and Core.Dispatch
	if D then
		local ok, handled = pcall(function()
			return D:handle(line, "aiko")
		end)
		if ok and handled then return true end
	end
	local Cmd = ctx.Cmd
	if def and Cmd then
		if def.kind == "toggle" and type(Cmd.set) == "function" then
			local ok, res = pcall(Cmd.set, def.id, not off, (not off) and arg or nil)
			return ok and res ~= false
		elseif not off and type(Cmd.run) == "function" then
			local ok, res = pcall(Cmd.run, def.id, arg)
			return ok and res ~= false
		end
	end
	return false
end

function Aiko.execPlayer(act)
	if type(act) ~= "table" then return false end
	local kind = lower(act.action or "")
	local target = trim(tostring(act.target or ""))
	local val = tonumber(act.value)
	local _, hum, root = charHum()

	if kind == "jump" then
		if not hum then return false end
		pcall(function()
			hum.Jump = true
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
		return true
	elseif kind == "sit" then
		if not hum then return false end
		pcall(function() hum.Sit = true end)
		return true
	elseif kind == "stand" then
		if not hum then return false end
		pcall(function()
			hum.Sit = false
			hum.Jump = true
		end)
		return true
	elseif kind == "reset" then
		if cmdDef("reset") and runCmd("reset") then return true end
		if not hum then return false end
		pcall(function() hum.Health = 0 end)
		return true
	elseif kind == "speed" then
		if not (hum and val) then return false end
		pcall(function() hum.WalkSpeed = math.clamp(val, 0, 500) end)
		return true
	elseif kind == "jump_power" then
		if not (hum and val) then return false end
		pcall(function()
			if hum.UseJumpPower ~= false then
				hum.JumpPower = math.clamp(val, 0, 500)
			else
				hum.JumpHeight = math.clamp(val, 0, 200)
			end
		end)
		return true
	elseif kind == "walk_to" then
		local tr = rootOf(findPlayer(target))
		if not (hum and tr) then return false end
		stopFollow()
		pcall(function() hum:MoveTo(tr.Position) end)
		return true
	elseif kind == "follow" then
		return startFollow(findPlayer(target))
	elseif kind == "unfollow" then
		stopFollow()
		return true
	elseif kind == "look_at" then
		local tr = rootOf(findPlayer(target))
		if not (root and tr) then return false end
		pcall(function()
			local pos = tr.Position
			root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
		end)
		return true
	elseif kind == "teleport" then
		local p = findPlayer(target)
		if cmdDef("goto") and p and runCmd("goto", p.Name) then return true end
		local tr = rootOf(p)
		if not (root and tr) then return false end
		pcall(function()
			root.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
		end)
		return true
	elseif kind == "equip" then
		local lp = ctx and ctx.LP
		local bp = lp and lp:FindFirstChildOfClass("Backpack")
		if not (hum and bp) then return false end
		local q = lower(target)
		for _, item in ipairs(bp:GetChildren()) do
			if item:IsA("Tool") and (q == "" or q == "tool" or string.find(lower(item.Name), q, 1, true)) then
				pcall(function() hum:EquipTool(item) end)
				return true
			end
		end
		return false
	elseif kind == "unequip" then
		if not hum then return false end
		pcall(function() hum:UnequipTools() end)
		return true
	elseif kind == "say" then
		return sendRobloxChat(target)
	end
	return false
end

Aiko.PAGE_IDS = {
	home = "home", main = "home",
	scripts = "scripts", script = "scripts",
	commands = "commands", command = "commands", cmds = "commands",
	music = "player", songs = "player", player = "player",
	ai = "ai", chat = "ai",
	running = "running",
	players = "players", people = "players",
	settings = "settings",
	emotes = "emotes",
	editor = "editor",
}

function Aiko.execHub(act)
	if type(act) ~= "table" or not ctx then return false end
	local kind = lower(act.action or "")
	local target = trim(tostring(act.target or ""))
	if kind == "page" then
		local id = Aiko.PAGE_IDS[lower(target)]
		if not id or not (ctx.Panel and ctx.Panel.go) then return false end
		if ctx.Panel.show then pcall(ctx.Panel.show) end
		return (pcall(ctx.Panel.go, id))
	elseif kind == "run_script" then
		local e = findScript(target)
		if e and ctx.Runner and ctx.Runner.run then
			return (pcall(ctx.Runner.run, e))
		end
		return false
	elseif kind == "stop_scripts" then
		stopFollow()
		if ctx.Runner and ctx.Runner.stopAll then pcall(ctx.Runner.stopAll) end
		if ctx.Cmd and ctx.Cmd.stopAll then pcall(ctx.Cmd.stopAll) end
		if ctx.Cmd and type(ctx.Cmd.on) == "table" and type(ctx.Cmd.set) == "function" then
			local ids = {}
			for id, on in pairs(ctx.Cmd.on) do
				if on then ids[#ids + 1] = id end
			end
			for _, id in ipairs(ids) do
				pcall(ctx.Cmd.set, id, false)
			end
		end
		return true
	elseif kind == "reanimate" then
		local R = ctx.Core and ctx.Core.Reanim
		if R and R.toggle then return (pcall(R.toggle)) end
		return false
	elseif kind == "deanimate" then
		local R = ctx.Core and ctx.Core.Reanim
		if R and R.stop then return (pcall(R.stop)) end
		return false
	elseif kind == "music" then
		local MP = ctx.Player
		local op = lower(target)
		local arg = trim(tostring(act.arg or ""))
		if (op == "play" or op == "resume") and arg ~= "" then
			return runCmd("play", arg)
		end
		if not MP then
			if op == "next" or op == "skip" then return runCmd("skip") end
			return runCmd("play")
		end
		local fn
		if op == "pause" or op == "stop" then
			fn = op == "stop" and MP.stop or MP.pause
		elseif op == "resume" or op == "play" or op == "toggle" then
			if MP.state == "paused" and MP.resume then
				fn = MP.resume
			elseif MP.state == "playing" and op == "toggle" then
				fn = MP.pause
			elseif MP.state ~= "playing" then
				return runCmd("play") or (MP.toggle and pcall(MP.toggle)) or false
			else
				return true
			end
		elseif op == "next" or op == "skip" then
			fn = MP.next
		elseif op == "prev" or op == "previous" or op == "back" then
			fn = MP.prev
		elseif target ~= "" then
			return runCmd("play", target)
		end
		if type(fn) ~= "function" then return false end
		return (pcall(fn))
	end
	return false
end

function Aiko.addTimer(sec, text)
	sec = tonumber(sec)
	if not sec or sec <= 0 or not state.alive then return false end
	sec = math.min(sec, 86400)
	if #state.timers >= Aiko.MAX_TIMERS then return false end
	local t = { text = string.sub(trim(tostring(text or "")), 1, 100), done = false, at = os.clock() + sec }
	state.timers[#state.timers + 1] = t
	task.delay(sec, function()
		if not state.alive or t.done then return end
		t.done = true
		for i = #state.timers, 1, -1 do
			if state.timers[i] == t then table.remove(state.timers, i) end
		end
		local line
		if brain then
			line = t.text ~= "" and brain:pick("remind", { x = t.text }) or brain:pick("timeup")
		else
			line = t.text ~= "" and ("Reminder: " .. t.text) or "Time's up!"
		end
		Aiko.say(line, "warn", 8)
	end)
	return true
end

function Aiko.cancelTimers()
	for _, t in ipairs(state.timers) do
		t.done = true
	end
	state.timers = {}
	return true
end

function Aiko.timers()
	return state.timers
end

function Aiko.execAiko(act)
	local kind = lower(act.action or "")
	if kind == "timer" then
		return Aiko.addTimer(act.value, act.target)
	elseif kind == "cancel_timers" then
		return Aiko.cancelTimers()
	end
	return false
end

function Aiko.execActions(actions)
	if type(actions) ~= "table" then return 0 end
	local ran = 0
	for i = 1, math.min(#actions, 5) do
		local a = actions[i]
		if type(a) == "table" then
			local t = lower(a.type or "")
			local ok = false
			if t == "cmd" then
				ok = runCmd(a.name, a.arg, a.state)
			elseif t == "player" then
				ok = Aiko.execPlayer(a)
			elseif t == "hub" then
				ok = Aiko.execHub(a)
			elseif t == "aiko" then
				ok = Aiko.execAiko(a)
			end
			if ok then ran += 1 end
		end
	end
	return ran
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

function Aiko.world()
	local _, hum, myRoot = charHum()
	local function num(v)
		v = tonumber(v)
		return v and math.floor(v + 0.5) or nil
	end
	local jp = nil
	if hum then
		local okJ, got = pcall(function()
			if hum.UseJumpPower ~= false then return hum.JumpPower end
			return hum.JumpHeight
		end)
		jp = okJ and num(got) or nil
	end
	local w = {
		me = {
			name = ctx and ctx.LP and (ctx.LP.DisplayName or ctx.LP.Name) or "Player",
			hp = hum and num(hum.Health) or nil,
			maxHp = hum and num(hum.MaxHealth) or nil,
			speed = hum and num(hum.WalkSpeed) or nil,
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
		prefix = ctx and ctx.S and ctx.S.prefix or ";",
		session = os.clock() - state.startedAt,
		joined = state.lastJoined,
	}
	if ctx and ctx.Players then
		pcall(function()
			w.maxPlayers = tonumber(ctx.Players.MaxPlayers)
		end)
		pcall(function()
			for _, p in ipairs(ctx.Players:GetPlayers()) do
				if p ~= ctx.LP then
					local entry = { name = p.Name, display = p.DisplayName or p.Name }
					pcall(function()
						local r = rootOf(p)
						if r and myRoot then entry.dist = math.floor((r.Position - myRoot.Position).Magnitude + 0.5) end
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
	local Cmd = ctx and ctx.Cmd
	if Cmd and type(Cmd.list) == "table" then
		for _, def in ipairs(Cmd.list) do
			if type(def) == "table" and def.id and not def.hidden then
				w.cmds[#w.cmds + 1] = {
					id = def.id, kind = def.kind, name = def.name, aliases = def.aliases, offNames = def.offNames,
					needsPlayer = def.needsPlayer == true, usage = def.usage,
				}
			end
		end
	end
	if Cmd and type(Cmd.on) == "table" then
		for id, on in pairs(Cmd.on) do
			if on then w.on[id] = true end
		end
	end
	if ctx and ctx.Repo and type(ctx.Repo.entries) == "table" then
		for _, e in ipairs(ctx.Repo.entries) do
			if e and e.name then w.scripts[#w.scripts + 1] = { name = e.name, path = e.path } end
			if #w.scripts >= 200 then break end
		end
	end
	local lp = ctx and ctx.LP
	if lp then
		pcall(function()
			local bp = lp:FindFirstChildOfClass("Backpack")
			if bp then
				w.tools = {}
				for _, item in ipairs(bp:GetChildren()) do
					if item:IsA("Tool") then w.tools[#w.tools + 1] = item.Name end
				end
			end
		end)
	end
	local MP = ctx and ctx.Player
	if MP and type(MP.cur) == "table" then
		w.song = tostring(MP.cur.name or MP.cur.title or "")
		w.playing = MP.state == "playing"
	end
	return w
end

function Aiko.collectContext(world)
	world = world or Aiko.world()
	local players, cmds, active, scripts = {}, {}, {}, {}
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
		if #cmds >= 100 then break end
	end
	for id in pairs(world.on) do
		active[#active + 1] = id
	end
	table.sort(active)
	for _, e in ipairs(world.scripts) do
		scripts[#scripts + 1] = e.name
		if #scripts >= 40 then break end
	end
	return {
		placeId = world.placeId,
		game = world.game,
		player = world.me,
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
	return ((ctx and ctx.Core and ctx.Core.LOCAL_DIR) or "Atsuko Hub") .. "/" .. Aiko.MEMORY_FILE
end

local function loadMemory()
	if not (ctx and ctx.FS and ctx.FS.read and ctx.jsonDecode) then return {} end
	local ok, raw = pcall(ctx.FS.read, memPath())
	local data = ok and type(raw) == "string" and ctx.jsonDecode(raw) or nil
	return type(data) == "table" and data or {}
end

local function memSig()
	local m = brain.mem
	return tostring(m.callMe) .. "|" .. #m.facts .. "|" .. tostring(m.facts[#m.facts]) .. "|" .. tostring(m.affection)
end

local function saveMemory()
	if not (brain and ctx and ctx.FS and ctx.FS.write and ctx.jsonEncode) then return end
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

function Aiko.localThink(text)
	if not brain then
		return "My brain didn't load. Check your internet, then reload the hub.", {}
	end
	local reply, actions = brain:think(text, Aiko.world())
	maybeSave()
	return reply, actions
end

function Aiko.geminiKey()
	if not ctx or not ctx.S or ctx.S.aikoGemini == false then return nil end
	local get = ctx.Core and ctx.Core.aiGet
	if type(get) ~= "function" then return nil end
	local okK, key = pcall(get, "geminiKey")
	if not okK or type(key) ~= "string" or trim(key) == "" then return nil end
	local okM, model = pcall(get, "geminiModel")
	model = okM and type(model) == "string" and trim(model) ~= "" and trim(model) or Aiko.GEMINI_MODEL
	return trim(key), model
end

function Aiko.cloudOn()
	if not ctx or not ctx.S or ctx.S.aikoCloud == false then return false end
	if not (ctx.Net and ctx.Net.request) then return false end
	return Aiko.geminiKey() ~= nil or Aiko.baseUrl() ~= nil
end

local ACTION_TYPES = { cmd = true, player = true, hub = true, aiko = true }

local function cleanActions(list)
	local out = {}
	if type(list) ~= "table" then return out end
	for i = 1, math.min(#list, 5) do
		local a = list[i]
		if type(a) == "table" and ACTION_TYPES[a.type] then
			local c = { type = a.type }
			for _, k in ipairs({ "name", "action", "target", "arg" }) do
				if a[k] ~= nil then c[k] = string.sub(tostring(a[k]), 1, 200) end
			end
			if tonumber(a.value) then c.value = tonumber(a.value) end
			if a.state == true or a.state == false then c.state = a.state end
			out[#out + 1] = c
		end
	end
	return out
end

local function decode(text)
	if not (ctx and ctx.jsonDecode) or type(text) ~= "string" then return nil end
	local ok, d = pcall(ctx.jsonDecode, text)
	return ok and type(d) == "table" and d or nil
end

function Aiko.extractJson(text)
	if type(text) ~= "string" then return nil end
	local d = decode(trim(text))
	if d then return d end
	local fenced = string.match(text, "```[Jj][Ss][Oo][Nn]%s*(.-)```") or string.match(text, "```%s*(.-)```")
	if fenced then
		d = decode(trim(fenced))
		if d then return d end
	end
	local i = string.find(text, "{", 1, true)
	local j = string.match(text, ".*()}")
	if i and j and j > i then return decode(string.sub(text, i, j)) end
	return nil
end

function Aiko.parseAnswer(content, via)
	if type(content) == "table" and type(content.reply) == "string" then
		content = { obj = content }
	end
	local obj = type(content) == "table" and content.obj or Aiko.extractJson(content)
	if type(obj) == "table" and type(obj.reply) == "string" and trim(obj.reply) ~= "" then
		local remember = type(obj.remember) == "string" and trim(obj.remember) or ""
		return string.sub(trim(obj.reply), 1, 400), cleanActions(obj.actions), { via = via, remember = remember ~= "" and string.sub(remember, 1, 120) or nil }
	end
	if type(content) ~= "string" then return nil end
	local plain = trim((string.gsub(content, "```.-```", "")))
	if plain == "" or string.sub(plain, 1, 1) == "{" then return nil end
	return string.sub(plain, 1, 320), {}, { via = via }
end

function Aiko.prompt(world)
	world = world or Aiko.world()
	local c = Aiko.collectContext(world)
	local me = world.me or {}
	local mood = c.mood == "fond" and "You really like this player, they've been sweet to you." or c.mood == "grumpy" and "This player was mean to you earlier. You're a little hurt but you forgive easily." or "You like this player."
	local lines = {
		"You are Aiko, a small AI girl who lives inside Atsuko Hub, a Roblox script hub, and talks with the player like a playful AI streamer.",
		"Personality: quick, dry and a little chaotic. You know you're a tiny AI and joke about it, you go on short funny tangents, you sometimes joke about world domination, and you tease gently but you're never mean. You're loyal, curious and actually helpful. " .. mood,
		"Talk like a person, not an assistant. Keep replies to one or two short sentences of plain text, because they're spoken out loud. No emojis, no markdown, no asterisks, no lists.",
		"Be honest. If you don't know something or can't do it, say so in a funny way instead of making it up.",
		"Keep it family friendly, lots of players are young. Never ask for personal info like real names, addresses or passwords.",
		"Only do things in the game when the player asks you to. For normal talk, actions is an empty list.",
		"",
		"What's going on right now:",
		"- Player: " .. tostring(me.name or "Player") .. (c.callMe ~= "" and (", who wants to be called " .. c.callMe) or ""),
		"- Health " .. tostring(me.hp or "?") .. "/" .. tostring(me.maxHp or "?") .. ", walk speed " .. tostring(me.speed or "?") .. (me.sit and ", sitting" or ""),
		"- Game: " .. tostring(c.game or "unknown") .. ", " .. (#world.people + 1) .. (c.maxPlayers and ("/" .. c.maxPlayers) or "") .. " players, they've been here " .. tostring(c.session or 0) .. " minutes",
		"- Local time: " .. tostring((pcall(os.date, "%H:%M")) and os.date("%H:%M") or "?"),
		"- Song playing: " .. tostring(c.song or "none"),
		"- Nearby players: " .. (#c.players > 0 and table.concat(c.players, "; ") or "nobody"),
		"- Commands that are on: " .. (#c.activeCmds > 0 and table.concat(c.activeCmds, ", ") or "none"),
		"- Hub commands: " .. table.concat(c.commands, ", "),
		"- Scripts: " .. (#c.scripts > 0 and table.concat(c.scripts, ", ") or "none"),
	}
	if #c.facts > 0 then
		lines[#lines + 1] = "- Things the player told you before: " .. table.concat(c.facts, "; ")
	end
	local tail = {
		"",
		"Always answer with JSON only: {\"reply\":\"what you say\",\"actions\":[],\"remember\":\"\"}",
		"Actions you can put in the list (at most 5):",
		"{\"type\":\"cmd\",\"name\":\"<hub command>\",\"arg\":\"<optional>\",\"state\":true} or state false to turn a command off",
		"{\"type\":\"player\",\"action\":\"jump|sit|stand|reset|walk_to|follow|unfollow|look_at|teleport|speed|jump_power|say|equip|unequip\",\"target\":\"<player, tool or chat text>\",\"value\":<number>}",
		"{\"type\":\"hub\",\"action\":\"page|run_script|stop_scripts|reanimate|deanimate|music\",\"target\":\"<page, script name, or play|pause|next|prev|stop>\",\"arg\":\"<song for music play>\"}",
		"{\"type\":\"aiko\",\"action\":\"timer\",\"value\":<seconds>,\"target\":\"<what to remind>\"}",
		"Pages: home, scripts, commands, player (music), ai, running, players, settings, emotes.",
		"Put a short fact in remember only when the player tells you something about themselves worth keeping, otherwise leave it empty.",
		"Example: make me fly -> {\"reply\":\"Wheee. You can fly now.\",\"actions\":[{\"type\":\"cmd\",\"name\":\"fly\",\"state\":true}],\"remember\":\"\"}",
		"Example: i just got my first dog -> {\"reply\":\"A dog? I'm jealous. I only have a cursor.\",\"actions\":[],\"remember\":\"just got their first dog\"}",
	}
	for _, l in ipairs(tail) do
		lines[#lines + 1] = l
	end
	return table.concat(lines, "\n")
end

function Aiko.geminiThink(text, world)
	local key, model = Aiko.geminiKey()
	if not key or not (ctx.Net and ctx.Net.request and ctx.jsonEncode) then return nil end
	local messages = { { role = "system", content = Aiko.prompt(world) } }
	for _, t in ipairs(brain and brain:history() or {}) do
		messages[#messages + 1] = { role = t.role, content = t.content }
	end
	messages[#messages + 1] = { role = "user", content = text }
	local payload = { model = model, messages = messages, temperature = 0.85, reasoning_effort = "low" }
	local headers = { ["Content-Type"] = "application/json", Authorization = "Bearer " .. key }
	local function send()
		local body = ctx.jsonEncode(payload)
		if not body then return false end
		return pcall(ctx.Net.request, "POST", Aiko.GEMINI_URL, headers, body)
	end
	local ok, code, raw = send()
	if ok and code == 400 and type(raw) == "string" and string.find(string.lower(raw), "reasoning", 1, true) then
		payload.reasoning_effort = nil
		ok, code, raw = send()
	end
	if not ok or code ~= 200 then return nil end
	local d = decode(raw)
	local choice = d and type(d.choices) == "table" and d.choices[1]
	local content = type(choice) == "table" and type(choice.message) == "table" and choice.message.content or nil
	if type(content) == "table" then
		local parts = {}
		for _, part in ipairs(content) do
			if type(part) == "table" and type(part.text) == "string" then parts[#parts + 1] = part.text end
		end
		content = table.concat(parts)
	end
	return Aiko.parseAnswer(content, "gemini")
end

function Aiko.relayThink(text, world)
	local base = Aiko.baseUrl()
	if not (base and ctx.Net and ctx.Net.request and ctx.jsonEncode) then return nil end
	local payload = ctx.jsonEncode({
		message = text,
		botName = Aiko.NAME,
		history = brain and brain:history() or {},
		context = Aiko.collectContext(world),
	})
	if not payload then return nil end
	local ok, code, raw = pcall(ctx.Net.request, "POST", base .. "/aiko/chat", { ["Content-Type"] = "application/json" }, payload)
	if not ok or type(code) ~= "number" or code < 200 or code >= 300 or type(raw) ~= "string" then return nil end
	local d = decode(raw)
	if type(d) ~= "table" or d.ok ~= true then return nil end
	return Aiko.parseAnswer({ obj = d }, "relay")
end

function Aiko.cloudThink(text, world)
	if not Aiko.cloudOn() then return nil end
	local r, a, extra = Aiko.geminiThink(text, world)
	if r then return r, a, extra end
	return Aiko.relayThink(text, world)
end

function Aiko.reply(text, opts)
	opts = opts or {}
	text = trim(tostring(text or ""))
	if not ctx or not state.alive then return nil, {}, "off", 0 end
	state.lastTalk = os.clock()
	local world = Aiko.world()
	local reply, actions, via
	if brain then
		reply, actions = brain:tryLocal(text, world)
		if reply then
			via = "local"
			brain:note(text, reply)
		end
	end
	if not reply and text ~= "" and opts.cloud ~= false then
		local extra
		reply, actions, extra = Aiko.cloudThink(text, world)
		if reply then
			via = extra and extra.via or "cloud"
			if brain then
				brain:note(text, reply)
				if extra and extra.remember then brain:addFact(extra.remember) end
			end
		end
	end
	if not reply then
		if brain then
			reply, actions = brain:chat(text, world)
		else
			reply, actions = Aiko.localThink(text)
		end
		via = "local"
	end
	if not state.alive then return nil, {}, "off", 0 end
	actions = actions or {}
	local ran = 0
	if #actions > 0 and opts.exec ~= false then
		ran = Aiko.execActions(actions)
		if ran == 0 then
			reply = brain and brain:fail() or "That didn't work."
		end
	end
	maybeSave()
	return reply, actions, via, ran
end

local function isAudioBytes(data)
	if type(data) ~= "string" or #data < 16 then return false end
	if string.sub(data, 1, 3) == "ID3" or string.sub(data, 1, 4) == "RIFF" or string.sub(data, 1, 4) == "OggS" then
		return true
	end
	local a, b = string.byte(data, 1, 2)
	return a == 255 and b ~= nil and b >= 224
end

function Aiko.stopVoice()
	state.voiceGen = state.voiceGen + 1
	if state.voiceSound then
		pcall(function() state.voiceSound:Stop() end)
	end
end

function Aiko.voiceName()
	local v = ctx and ctx.S and ctx.S.voiceName
	if type(v) ~= "string" or v == "" then return Aiko.DEFAULT_VOICE end
	return v
end

local function voiceDir()
	return ((ctx and ctx.Core and ctx.Core.LOCAL_DIR) or "Atsuko Hub") .. "/sounds"
end

local function dropVoiceFile(path)
	if ctx and ctx.FS and ctx.FS.delete then pcall(ctx.FS.delete, path) end
end

function Aiko.voiceFiles()
	return state.voiceFiles
end

function Aiko.speak(text)
	if not ctx or not state.alive then return false end
	local S = ctx.S
	if not (S and S.voiceBeta and S.voiceSpeak ~= false) then return false end
	text = trim(tostring(text or ""))
	if text == "" then return false end
	if #text > 300 then text = string.sub(text, 1, 300) end
	local base = Aiko.baseUrl()
	local X, FS = ctx.X, ctx.FS
	if not (base and ctx.Net and ctx.Net.request and ctx.HAS_FS and X and X.getcustomasset and FS) then
		return false
	end
	state.voiceGen = state.voiceGen + 1
	local gen = state.voiceGen
	local pitch = math.clamp(tonumber(S.voicePitch) or 1.14, 0.85, 1.45)
	task.spawn(function()
		local okR, code, body, headers = pcall(ctx.Net.request, "POST", base .. "/aiko/tts", { ["Content-Type"] = "application/json" }, ctx.jsonEncode({
			text = text,
			speaker = Aiko.voiceName(),
			pitch = pitch,
		}))
		if not okR or not state.alive or gen ~= state.voiceGen then return end
		if type(code) ~= "number" or code < 200 or code >= 300 or not isAudioBytes(body) then return end
		state.voiceSeq = state.voiceSeq + 1
		local path = voiceDir() .. "/aiko_voice_" .. tostring(state.voiceStamp) .. "_" .. state.voiceSeq .. ".mp3"
		if not FS.write(path, body) then return end
		local okId, assetId = pcall(X.getcustomasset, path)
		if not okId or type(assetId) ~= "string" or assetId == "" then
			dropVoiceFile(path)
			return
		end
		state.voiceFiles[#state.voiceFiles + 1] = path
		while #state.voiceFiles > Aiko.KEEP_VOICE_FILES do
			dropVoiceFile(table.remove(state.voiceFiles, 1))
		end
		if not state.alive or gen ~= state.voiceGen then return end
		local svc = ctx.Core and ctx.Core.SoundService
		if not svc then return end
		local s = state.voiceSound
		if not (s and s.Parent) then
			s = Instance.new("Sound")
			s.Name = "AikoVoice"
			s.Parent = svc
			if ctx.Core.OWN_SOUNDS then ctx.Core.OWN_SOUNDS[s] = true end
			state.voiceSound = s
		end
		pcall(function() s:Stop() end)
		local pitched = lower(header(headers, "x-aiko-pitched") or "") == "yes"
		state.lastVoice = header(headers, "x-aiko-voice")
		s.SoundId = assetId
		s.PlaybackSpeed = pitched and 1 or pitch
		s.Volume = math.clamp((tonumber(S.sfxVolume) or 0.5) * 1.4, 0.2, 1.5)
		s.TimePosition = 0
		pcall(function() s:Play() end)
	end)
	return true
end

local function replyBack(text)
	if state.ws then
		pcall(function()
			state.ws:Send(ctx.jsonEncode({ k = "reply", text = text }))
		end)
	end
end

function Aiko.say(text, kind, dur)
	if not ctx or not state.alive or type(text) ~= "string" or text == "" then return end
	state.lastTalk = os.clock()
	if ctx.notify then ctx.notify(Aiko.NAME, text, kind or "info", dur or 4.5) end
	Aiko.speak(text)
	replyBack(text)
end

function Aiko.ask(text, source)
	if not ctx or not state.alive then return false end
	text = trim(tostring(text or ""))
	if state.busy then
		if ctx.notify then ctx.notify(Aiko.NAME, "Hold on, still thinking...", "info", 1.5) end
		return false
	end
	state.busy = true
	task.spawn(function()
		local ok, reply, actions = pcall(Aiko.reply, text, { source = source })
		state.busy = false
		if not state.alive then return end
		if not ok then
			Aiko.say("Something went wrong in my head. Try again?", "error", 3)
			return
		end
		if reply then
			Aiko.say(reply, (type(actions) == "table" and #actions > 0) and "ok" or "info")
		end
	end)
	return true
end

function Aiko.handleChat(msg)
	if not ctx or not ctx.S or type(msg) ~= "string" then return false end
	local now = os.clock()
	local mine = state.said[trim(msg)]
	if mine and now - mine < 5 then return true end
	if not (ctx.S.voiceBeta and ctx.S.voiceWake ~= false) then return false end
	local prompt = Aiko.parseWake(msg)
	if prompt == nil then return false end
	if msg == state.recentText and now - state.recentAt < 0.8 then return true end
	state.recentText = msg
	state.recentAt = now
	Aiko.ask(prompt, "chat")
	return true
end

function Aiko.reactOn()
	return ctx and ctx.S and ctx.S.voiceBeta == true and ctx.S.aikoReact ~= false and state.alive
end

function Aiko.react(event)
	if not brain or not Aiko.reactOn() then return nil end
	local line = brain:react(event, Aiko.world())
	if line then Aiko.say(line, event == "died" and "warn" or "info", 3.5) end
	return line
end

local function watchHumanoid(hum)
	if not hum then return end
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
	local lp = ctx and ctx.LP
	if not lp then return end
	pcall(function()
		keep(lp.CharacterAdded:Connect(watchCharacter))
	end)
	if lp.Character then watchCharacter(lp.Character) end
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

function Aiko.syncVoice()
	if not ctx or not state.alive then return end
	local S = ctx.S
	if not (S and S.voiceBeta) then
		Aiko.disconnectVoice()
		Aiko.stopVoice()
		return
	end
	Aiko.greet()
	if not state.relayInfo then Aiko.fetchInfo() end
	local base = Aiko.baseUrl()
	local wsBase = wsUrl(base)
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
				if not state.alive or gen ~= state.wsGen then return end
				local msg = ctx.jsonDecode(raw)
				if type(msg) == "table" and msg.k == "voice" and type(msg.text) == "string" then
					local t = trim(msg.text)
					if t ~= "" and #t <= 400 then
						local woke = Aiko.parseWake(t)
						Aiko.ask(woke ~= nil and woke or t, "voice")
					end
				end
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
	if state.infoBusy or not ctx or not (ctx.Net and ctx.Net.request) then return end
	local base = Aiko.baseUrl()
	if not base then return end
	state.infoBusy = true
	task.spawn(function()
		local ok, code, raw = pcall(ctx.Net.request, "GET", base .. "/aiko/status", {})
		state.infoBusy = false
		if not state.alive then return end
		if ok and code == 200 then
			local d = decode(raw)
			if d then
				state.relayInfo = d
				if ctx.Bus and ctx.Bus.fire then pcall(ctx.Bus.fire, "relay") end
			end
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
	if ctx.S.aikoCloud == false then
		brainText = "her own, on this device"
	elseif Aiko.geminiKey() then
		brainText = "Gemini, with your key"
	elseif base then
		brainText = "your Relay"
	else
		brainText = "her own, on this device"
	end
	local voiceText
	if not base then
		voiceText = "none yet, add your Relay link"
	elseif ctx.S.voiceSpeak == false then
		voiceText = "off"
	else
		local info = state.relayInfo
		local want = Aiko.voiceName()
		if want == "ashley" and info and info.azure ~= true then
			voiceText = "Melo. Ashley needs an Azure key on the Relay"
		else
			local label = want
			for _, v in ipairs(Aiko.VOICES) do
				if v[1] == want then label = v[2] end
			end
			voiceText = label
		end
	end
	local text = "On. Brain: " .. brainText .. ". Voice: " .. voiceText
	if state.wsStatus == "connected" then
		text = text .. ". Phone mic connected"
	elseif state.wsStatus == "no websocket" then
		text = text .. ". This executor can't do the phone mic"
	end
	return text, base ~= nil
end

function Aiko.idleLoop()
	task.spawn(function()
		while state.alive do
			task.wait(30)
			if not state.alive then return end
			local S = ctx and ctx.S
			if S and S.voiceBeta and S.aikoChatty and brain and not state.busy then
				if os.clock() - state.lastTalk > state.idleAfter then
					state.idleAfter = 240 + math.random(0, 240)
					Aiko.say(brain:idle(), "info", 4)
				end
			end
		end
	end)
end

function Aiko.init(c)
	ctx = c
	state.alive = true
	local B = ctx.AikoBrain
	if not B and ctx.Core and type(ctx.Core.loadModule) == "function" then
		local ok, got = pcall(ctx.Core.loadModule, "aiko_brain")
		if ok and type(got) == "table" then B = got end
	end
	if type(B) == "table" and type(B.new) == "function" then
		local mem = loadMemory()
		brain = B.new({ callMe = mem.callMe, met = mem.met, facts = mem.facts, affection = mem.affection })
		state.savedMet = brain.mem.met
		state.savedSig = memSig()
	end
	state.startedAt = os.clock()
	state.lastTalk = os.clock()
	state.voiceStamp = os.time()
	dropVoiceFile(voiceDir() .. "/" .. Aiko.OLD_VOICE_FILE)
	if ctx.Players then
		pcall(function()
			keep(ctx.Players.PlayerAdded:Connect(function(p)
				if not state.alive or p == ctx.LP then return end
				state.lastJoined = p.DisplayName or p.Name
				Aiko.react("player_joined")
			end))
		end)
	end
	if ctx.Core then
		ctx.Core.Aiko = Aiko
	end
	if ctx.Bus and ctx.Bus.on then
		ctx.Bus.on("relay", function() Aiko.syncVoice() end)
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
	stopFollow()
	Aiko.disconnectVoice()
	Aiko.stopVoice()
	for _, conn in ipairs(state.conns) do
		pcall(function() conn:Disconnect() end)
	end
	state.conns = {}
	Aiko.cancelTimers()
	if state.voiceSound then
		pcall(function() state.voiceSound:Destroy() end)
		state.voiceSound = nil
	end
	for _, path in ipairs(state.voiceFiles) do
		dropVoiceFile(path)
	end
	state.voiceFiles = {}
	if brain then saveMemory() end
end

return Aiko
