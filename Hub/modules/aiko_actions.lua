local Actions = {}

Actions.MAX_ACTIONS = 5
Actions.MAX_TIMERS = 10
Actions.MAX_TIMER = 86400
Actions.MAX_PREFS = 1500
Actions.EMOTE_WAIT = 4
Actions.SAID_FOR = 5

Actions.PAGE_IDS = {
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

Actions.KEY_ALIASES = {
	space = "Space", spacebar = "Space", enter = "Return", ["return"] = "Return", tab = "Tab", backspace = "Backspace",
	shift = "LeftShift", lshift = "LeftShift", rshift = "RightShift", ctrl = "LeftControl", control = "LeftControl",
	alt = "LeftAlt", up = "Up", down = "Down", left = "Left", right = "Right", capslock = "CapsLock",
	["0"] = "Zero", ["1"] = "One", ["2"] = "Two", ["3"] = "Three", ["4"] = "Four", ["5"] = "Five",
	["6"] = "Six", ["7"] = "Seven", ["8"] = "Eight", ["9"] = "Nine",
}

Actions.SETTINGS = {
	voiceName = { kind = "choice", list = { "ashley", "melo", "luna", "thalia", "phoebe", "leda", "zephyr", "kore", "fish" } },
	voiceStyle = { kind = "choice", list = { "clean", "robot", "echo", "radio", "room", "chipmunk" } },
	voicePitch = { kind = "number", lo = 0.9, hi = 1.35 },
	voiceVolume = { kind = "number", lo = 0, hi = 2 },
	voiceSpeak = { kind = "bool" },
	voiceWake = { kind = "bool" },
	aikoChatty = { kind = "bool" },
	aikoReact = { kind = "bool" },
	aikoCloud = { kind = "bool" },
}

function Actions.keyName(text)
	local name = string.lower(string.gsub(tostring(text or ""), "%s+", ""))
	if name == "" or name == "escape" or name == "esc" then return nil end
	local alias = Actions.KEY_ALIASES[name]
	if alias then return alias end
	if string.match(name, "^%a$") then return string.upper(name) end
	if string.match(name, "^f%d%d?$") then
		local n = tonumber(string.sub(name, 2))
		if n and n >= 1 and n <= 12 then return "F" .. n end
	end
	return nil
end

function Actions.new(deps)
	local ctx = deps.ctx
	local U = deps.util
	local trim, lower = U.trim, U.lower
	local self = { timers = {}, said = {}, followTarget = nil, followConn = nil }

	local function alive()
		return deps.alive == nil or deps.alive()
	end

	local function charHum()
		local lp = ctx.LP
		local char = lp and lp.Character
		if not char then return nil, nil, nil end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
		return char, hum, root
	end
	self.charHum = charHum

	local function rootOf(p)
		local c = p and p.Character
		return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart) or nil
	end
	self.rootOf = rootOf

	local function findPlayer(query)
		if not ctx.Players then return nil end
		local q = lower(trim(query))
		if q == "" then return nil end
		local best
		for _, p in ipairs(ctx.Players:GetPlayers()) do
			if p ~= ctx.LP then
				local n, d = lower(p.Name), lower(p.DisplayName or "")
				if n == q or d == q then return p end
				if not best and (string.find(n, q, 1, true) or string.find(d, q, 1, true)) then best = p end
			end
		end
		return best
	end

	function self.stopFollow()
		self.followTarget = nil
		if self.followConn then
			pcall(function() self.followConn:Disconnect() end)
			self.followConn = nil
		end
	end

	local function startFollow(target)
		self.stopFollow()
		if not target then return false, "I can't find that player" end
		local okRS, RunService = pcall(function() return game:GetService("RunService") end)
		if not okRS or not RunService then return false end
		self.followTarget = target
		local lastMove = 0
		self.followConn = RunService.Heartbeat:Connect(function()
			if not alive() or self.followTarget ~= target then
				self.stopFollow()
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
		local entries = ctx.Repo and ctx.Repo.entries
		if type(entries) ~= "table" then return nil end
		local q = lower(trim(query))
		if q == "" then return nil end
		local best
		for _, e in ipairs(entries) do
			local n = lower(e.name or "")
			if n == q then return e end
			if not best and string.find(n, q, 1, true) then best = e end
		end
		return best
	end

	function self.saidRecently(msg)
		local at = self.said[trim(msg)]
		return at ~= nil and os.clock() - at < Actions.SAID_FOR
	end

	local function sendChat(msg)
		msg = U.cut(trim(msg), 200)
		if msg == "" then return false end
		self.said[msg] = os.clock()
		local okNew = pcall(function()
			local channels = game:GetService("TextChatService"):FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if not (general and general.SendAsync) then error("no channel") end
			general:SendAsync(msg)
		end)
		if okNew then return true end
		local okOld, sent = pcall(function()
			local events = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
			local say = events and events:FindFirstChild("SayMessageRequest")
			if not say then return false end
			say:FireServer(msg, "All")
			return true
		end)
		return okOld and sent == true, "this game's chat didn't take it"
	end

	local function cmdDef(name)
		local by = ctx.Cmd and ctx.Cmd.by
		return by and by[lower(name)] or nil
	end
	self.cmdDef = cmdDef

	function self.runCmd(name, arg, wantState)
		local cmd = lower(trim(tostring(name or "")))
		if cmd == "" or string.find(cmd, "[^%w_]") then return false end
		local def = cmdDef(cmd)
		if cmd == "reset" or cmd == "refresh" or cmd == "respawn" or cmd == "re" or (def and (def.id == "reset" or def.id == "refresh")) then
			if deps.hush then deps.hush() end
		end
		local off = wantState == false
		local prefix = (ctx.S and ctx.S.prefix) or ";"
		local line = prefix .. cmd
		if off then
			line = prefix .. "un" .. (def and def.kind == "toggle" and def.id or cmd)
		elseif arg ~= nil and trim(tostring(arg)) ~= "" then
			line = line .. " " .. U.cut(string.gsub(trim(tostring(arg)), "[\r\n]", " "), 120)
		end
		local D = ctx.Core and ctx.Core.Dispatch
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
		if def then return false end
		return false, "there's no " .. cmd .. " command"
	end

	local function vim()
		if ctx.VIM then return ctx.VIM end
		local ok, svc = pcall(function() return game:GetService("VirtualInputManager") end)
		return ok and svc or nil
	end

	function self.pressKey(name, hold)
		local key = Actions.keyName(name)
		if not key then return false, "I don't know a key called " .. tostring(name) end
		local okK, code = pcall(function() return Enum.KeyCode[key] end)
		if not okK or code == nil then return false, "I don't know a key called " .. tostring(name) end
		local v = vim()
		if not v then return false, "your executor can't press keys for me" end
		local okDown = pcall(function() v:SendKeyEvent(true, code, false, game) end)
		if not okDown then return false, "your executor can't press keys for me" end
		local wait = U.clamp(hold, 0, 10, 0.05)
		task.delay(wait, function()
			pcall(function() v:SendKeyEvent(false, code, false, game) end)
		end)
		return true
	end

	function self.click(right)
		local v = vim()
		if not v then return false, "your executor can't click for me" end
		local cam = workspace.CurrentCamera
		local size = cam and cam.ViewportSize
		local x, y = size and size.X / 2 or 400, size and size.Y / 2 or 300
		local button = right and 1 or 0
		local ok = pcall(function()
			v:SendMouseButtonEvent(x, y, button, true, game, 0)
			v:SendMouseButtonEvent(x, y, button, false, game, 0)
		end)
		return ok, not ok and "your executor can't click for me" or nil
	end

	function self.player(act)
		local kind = lower(act.action or "")
		local target = trim(tostring(act.target or ""))
		local val = tonumber(act.value)
		local _, hum, root = charHum()
		if kind == "press_key" then
			return self.pressKey(target, val)
		elseif kind == "click" then
			return self.click(lower(target) == "right")
		elseif kind == "say" then
			return sendChat(target)
		elseif kind == "unfollow" then
			self.stopFollow()
			return true
		elseif kind == "follow" then
			return startFollow(findPlayer(target))
		elseif kind == "reset" then
			if deps.hush then deps.hush() end
			if cmdDef("reset") and self.runCmd("reset") then return true end
			if not hum then return false, "you don't have a character right now" end
			pcall(function() hum.Health = 0 end)
			return true
		end
		if not hum then return false, "you don't have a character right now" end
		if kind == "jump" then
			pcall(function()
				hum.Jump = true
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end)
			return true
		elseif kind == "sit" then
			pcall(function() hum.Sit = true end)
			return true
		elseif kind == "stand" then
			pcall(function()
				hum.Sit = false
				hum.Jump = true
			end)
			return true
		elseif kind == "speed" then
			if not val then return false end
			pcall(function() hum.WalkSpeed = math.clamp(val, 0, 500) end)
			return true
		elseif kind == "jump_power" then
			if not val then return false end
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
			if not tr then return false, "I can't find that player" end
			self.stopFollow()
			pcall(function() hum:MoveTo(tr.Position) end)
			return true
		elseif kind == "look_at" then
			local tr = rootOf(findPlayer(target))
			if not (root and tr) then return false, "I can't find that player" end
			pcall(function()
				local pos = tr.Position
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
			end)
			return true
		elseif kind == "teleport" then
			local p = findPlayer(target)
			if not p then return false, "I can't find that player" end
			if cmdDef("goto") and self.runCmd("goto", p.Name) then return true end
			local tr = rootOf(p)
			if not (root and tr) then return false, "I can't reach them right now" end
			pcall(function() root.CFrame = tr.CFrame * CFrame.new(0, 0, 3) end)
			return true
		elseif kind == "equip" then
			local bp = ctx.LP and ctx.LP:FindFirstChildOfClass("Backpack")
			if not bp then return false end
			local q = lower(target)
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") and (q == "" or q == "tool" or string.find(lower(item.Name), q, 1, true)) then
					pcall(function() hum:EquipTool(item) end)
					return true
				end
			end
			return false, "you don't have a tool like that"
		elseif kind == "unequip" then
			pcall(function() hum:UnequipTools() end)
			return true
		end
		return false
	end

	local function reanim()
		return ctx.Core and ctx.Core.Reanim or nil
	end

	function self.reanimations()
		local R = reanim()
		local reg = R and R.reg
		local out = {}
		if not reg then return out end
		for _, kind in ipairs({ "hat", "limb" }) do
			local okL, list = pcall(function() return reg:list(kind) end)
			for _, p in ipairs(okL and type(list) == "table" and list or {}) do
				if type(p) == "table" and p.id then
					local okOff, off = pcall(function() return reg.isOff and reg.isOff(p.id) end)
					out[#out + 1] = { id = p.id, name = p.name or p.id, kind = p.kind or kind, off = okOff and off == true }
				end
			end
		end
		return out
	end

	function self.findReanimation(query)
		local q = lower(trim(query))
		q = trim(string.gsub(string.gsub(q, "reanimat%a*", ""), "reanim", ""))
		if q == "" then return nil end
		local best
		for _, p in ipairs(self.reanimations()) do
			local id, name = lower(p.id), lower(p.name)
			if id == q or name == q then return p end
			if not best and (string.find(name, q, 1, true) or string.find(id, q, 1, true) or string.find(q, id, 1, true)) then best = p end
		end
		return best
	end

	local function waitUntil(check, seconds)
		local t0 = os.clock()
		while os.clock() - t0 < seconds and alive() do
			if check() then return true end
			task.wait(0.1)
		end
		return check()
	end

	function self.reanimate(target)
		local R = reanim()
		if not R then return false, "reanimation isn't ready yet" end
		if deps.hush then deps.hush() end
		target = trim(tostring(target or ""))
		if target == "" then
			if R.toggle then return (pcall(R.toggle)) end
			return false
		end
		local p = self.findReanimation(target)
		if not p then return false, "there's no reanimation called " .. target end
		if p.off then return false, p.name .. " is turned off for now" end
		local reg = R.reg
		local okSel, why = pcall(function() return reg:select(p.kind, p.id) end)
		if not okSel then return false, tostring(why) end
		local active = R.provider and R.provider()
		local current = R.current and R.current()
		if current and active and active.id == p.id then return true end
		if not R.startSolo then return false, "this hub can't start a reanimation by name" end
		task.spawn(function()
			if current and R.stop then
				pcall(R.stop)
				waitUntil(function() return not (R.current and R.current()) and not R.busy end, 8)
			end
			if alive() then pcall(R.startSolo, p.kind) end
		end)
		return true
	end

	local function emotes()
		local EP = ctx.Core and ctx.Core.EmotesPage
		if not EP then return nil end
		if EP.ensure then pcall(EP.ensure) end
		return EP
	end

	function self.reanimated()
		if type(ctx.reanimated) ~= "function" then return false end
		local ok, on = pcall(ctx.reanimated)
		return ok and on == true
	end

	function self.dance(name)
		if not self.reanimated() then return false, "I can only dance while you're reanimated" end
		local EP = emotes()
		if not EP then return false, "the emotes aren't here" end
		waitUntil(function() return EP.lib ~= nil and (not EP.lib.ready or EP.lib.ready()) end, Actions.EMOTE_WAIT)
		local E = EP.lib
		if not E then return false, "the dances are still loading, try again in a second" end
		name = trim(tostring(name or ""))
		local pick
		if name == "" or lower(name) == "random" then
			local list = E.list and E.list() or {}
			if #list == 0 then return false, "there are no dances yet" end
			pick = list[math.random(1, #list)]
		else
			local m = E.find and E.find(name)
			if not m then return false, "I don't know a dance called " .. name end
			pick = m.Name
		end
		local ok, res = pcall(EP.play or E.play, pick)
		if ok and res ~= false then
			self.lastDance = pick
			return true
		end
		return false, "that dance didn't start"
	end

	function self.stopDance()
		local EP = ctx.Core and ctx.Core.EmotesPage
		local E = EP and EP.lib
		if not (E and E.stop) then return false end
		return (pcall(E.stop))
	end

	function self.hub(act)
		local kind = lower(act.action or "")
		local target = trim(tostring(act.target or ""))
		if kind == "page" then
			local id = Actions.PAGE_IDS[lower(target)]
			if not id or not (ctx.Panel and ctx.Panel.go) then return false end
			if ctx.Panel.show then pcall(ctx.Panel.show) end
			return (pcall(ctx.Panel.go, id))
		elseif kind == "run_script" then
			local e = findScript(target)
			if not e then return false, "I don't see a script called " .. target end
			if not (ctx.Runner and ctx.Runner.run) then return false end
			return (pcall(ctx.Runner.run, e))
		elseif kind == "stop_scripts" then
			self.stopFollow()
			if ctx.Runner and ctx.Runner.stopAll then pcall(ctx.Runner.stopAll) end
			if ctx.Cmd and ctx.Cmd.stopAll then pcall(ctx.Cmd.stopAll) end
			return true
		elseif kind == "reanimate" then
			return self.reanimate(target)
		elseif kind == "deanimate" then
			local R = reanim()
			if not (R and R.stop) then return false end
			if deps.hush then deps.hush() end
			return (pcall(R.stop))
		elseif kind == "emote" then
			return self.dance(target)
		elseif kind == "emote_stop" then
			return self.stopDance()
		elseif kind == "music" then
			return self.music(lower(target), trim(tostring(act.arg or "")))
		end
		return false
	end

	function self.music(op, arg)
		local MP = ctx.Player
		if (op == "play" or op == "resume") and arg ~= "" then return self.runCmd("play", arg) end
		if not MP then
			if op == "next" or op == "skip" then return self.runCmd("skip") end
			return self.runCmd("play")
		end
		local fn
		if op == "pause" then
			fn = MP.pause
		elseif op == "stop" then
			fn = MP.stop
		elseif op == "play" or op == "resume" or op == "toggle" then
			if MP.state == "paused" then
				fn = MP.resume
			elseif MP.state == "playing" then
				if op ~= "toggle" then return true end
				fn = MP.pause
			else
				return self.runCmd("play")
			end
		elseif op == "next" or op == "skip" then
			fn = MP.next
		elseif op == "prev" or op == "previous" or op == "back" then
			fn = MP.prev
		elseif op ~= "" then
			return self.runCmd("play", op)
		end
		if type(fn) ~= "function" then return false end
		return (pcall(fn))
	end

	function self.addTimer(sec, text)
		sec = tonumber(sec)
		if not sec or sec <= 0 or not alive() then return false end
		if #self.timers >= Actions.MAX_TIMERS then return false, "I already have ten timers going" end
		sec = math.min(sec, Actions.MAX_TIMER)
		local t = { text = U.cut(trim(tostring(text or "")), 100), done = false, at = os.clock() + sec }
		self.timers[#self.timers + 1] = t
		task.delay(sec, function()
			if not alive() or t.done then return end
			t.done = true
			for i = #self.timers, 1, -1 do
				if self.timers[i] == t then table.remove(self.timers, i) end
			end
			local brain = deps.brain and deps.brain()
			local line
			if brain then
				line = t.text ~= "" and brain:pick("remind", { x = t.text }) or brain:pick("timeup")
			else
				line = t.text ~= "" and ("Reminder: " .. t.text) or "Time's up!"
			end
			if deps.say then deps.say(line, "warn", 8) end
		end)
		return true
	end

	function self.cancelTimers()
		for _, t in ipairs(self.timers) do
			t.done = true
		end
		self.timers = {}
		return true
	end

	function self.prefs(mode, text)
		local get, set = ctx.Core and ctx.Core.aiGet, ctx.Core and ctx.Core.aiSet
		if type(get) ~= "function" or type(set) ~= "function" then return false, "the AI page isn't loaded" end
		local okG, cur = pcall(get, "prefs")
		cur = okG and type(cur) == "string" and cur or ""
		text = trim(tostring(text or ""))
		local nextValue
		if mode == "clear" then
			nextValue = ""
		elseif mode == "set" then
			nextValue = text
		else
			if text == "" then return false end
			nextValue = cur == "" and text or (cur .. "\n" .. text)
		end
		nextValue = U.cut(nextValue, Actions.MAX_PREFS)
		local okS, res = pcall(set, "prefs", nextValue)
		return okS and res ~= false
	end

	function self.setting(key, value)
		local spec = Actions.SETTINGS[key]
		local S = ctx.S
		if not spec or not S then return false, "I can't change that" end
		local v
		if spec.kind == "bool" then
			if value == true or value == "true" or value == "on" or value == 1 then
				v = true
			elseif value == false or value == "false" or value == "off" or value == 0 then
				v = false
			end
		elseif spec.kind == "number" then
			v = U.clamp(value, spec.lo, spec.hi, nil)
		elseif spec.kind == "choice" then
			v = U.oneOf(lower(value), spec.list, nil)
		end
		if v == nil then return false, "that isn't a value I can use" end
		S[key] = v
		if ctx.saveSettings then pcall(ctx.saveSettings) end
		if deps.changed then deps.changed(key, v) end
		return true
	end

	function self.aiko(act)
		local kind = lower(act.action or "")
		if kind == "timer" then
			return self.addTimer(act.value, act.target)
		elseif kind == "cancel_timers" then
			return self.cancelTimers()
		elseif kind == "prefs" then
			return self.prefs(lower(act.arg or "add"), act.target)
		elseif kind == "setting" then
			local value = act.value
			if value == nil then value = act.arg end
			if value == nil then value = act.state end
			return self.setting(tostring(act.target or ""), value)
		end
		return false
	end

	function self.run(list)
		if type(list) ~= "table" then return 0, nil end
		local ran, why = 0, nil
		for i = 1, math.min(#list, Actions.MAX_ACTIONS) do
			local a = list[i]
			if type(a) == "table" then
				local t = lower(a.type or "")
				if i > 1 and lower(a.action or "") == "press_key" then task.wait(0.1) end
				local okCall, ok, reason = pcall(function()
					if t == "cmd" then
						return self.runCmd(a.name, a.arg, a.state)
					elseif t == "player" then
						return self.player(a)
					elseif t == "hub" then
						return self.hub(a)
					elseif t == "aiko" then
						return self.aiko(a)
					end
					return false
				end)
				if okCall and ok then
					ran += 1
				elseif why == nil then
					why = okCall and reason or nil
				end
			end
		end
		return ran, why
	end

	function self.destroy()
		self.stopFollow()
		self.cancelTimers()
	end

	return self
end

return Actions
