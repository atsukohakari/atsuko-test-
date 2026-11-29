local Aiko = {}

Aiko.NAME = "Aiko"
Aiko.SPEAKER = "luna"
Aiko.MAX_HISTORY = 10
Aiko.VOICE_FILE = "aiko_reply.mp3"

local ctx
local state = {
	alive = false,
	busy = false,
	history = {},
	lastCmd = nil,
	lastArg = nil,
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
}

local function trim(s)
	s = tostring(s or "")
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function lower(s)
	return string.lower(tostring(s or ""))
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
		local u = httpUrl(R.url())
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

function Aiko.ensureRoom()
	if not ctx or not ctx.S then return "aiko-0000" end
	local code = trim(tostring(ctx.S.voiceRoom or ""))
	code = string.gsub(code, "[^%w%-]", "")
	if code == "" then
		local id = ctx.LP and tonumber(ctx.LP.UserId) or 1000
		local tag = math.abs(id) % 10000
		code = string.format("aiko-%04d", tag)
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
	local low = lower(clean)
	if low == "aiko" or low == "hey aiko" or low == "hi aiko" or low == "hey ai" or low == "ok aiko" then
		return ""
	end
	local rest = string.match(clean, "^[Hh][Ee][Yy]%s+[Aa][Ii][Kk][Oo][%s,:;!%-]+(.+)$")
		or string.match(clean, "^[Hh][Ii]%s+[Aa][Ii][Kk][Oo][%s,:;!%-]+(.+)$")
		or string.match(clean, "^[Oo][Kk]%s+[Aa][Ii][Kk][Oo][%s,:;!%-]+(.+)$")
		or string.match(clean, "^[Aa][Ii][Kk][Oo][%s,:;!%-]+(.+)$")
		or string.match(clean, "^[Hh][Ee][Yy]%s+[Aa][Ii][%s,:;!%-]+(.+)$")
		or string.match(clean, "^[Oo][Kk]%s+[Aa][Ii][%s,:;!%-]+(.+)$")
		or string.match(clean, "^[Aa][Ii][,:;!]+%s*(.+)$")
	if rest then
		return trim(rest)
	end
	return nil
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

local function charHum()
	local lp = ctx and ctx.LP
	local char = lp and lp.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	return char, hum, root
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
		local tc = target.Character
		local tr = tc and (tc:FindFirstChild("HumanoidRootPart") or tc.PrimaryPart)
		if hum and root and tr then
			local dist = (tr.Position - root.Position).Magnitude
			if dist > 5 then
				pcall(function() hum:MoveTo(tr.Position) end)
			end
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
	local ok2 = pcall(function()
		local rs = game:GetService("ReplicatedStorage")
		local ev = rs:FindFirstChild("DefaultChatSystemChatEvents")
		local say = ev and ev:FindFirstChild("SayMessageRequest")
		if say then say:FireServer(msg, "All") end
	end)
	return ok2
end

local function runCmd(name, arg, wantState)
	local Core = ctx and ctx.Core
	local D = Core and Core.Dispatch
	if not D then return false end
	local cmd = trim(tostring(name or ""))
	if cmd == "" then return false end
	local prefix = (ctx.S and ctx.S.prefix) or ";"
	local line = prefix .. cmd
	if wantState == false and string.sub(lower(cmd), 1, 2) ~= "un" then
		local Cmd = ctx.Cmd
		if Cmd and Cmd.by and Cmd.by[lower(cmd)] and Cmd.by[lower(cmd)].kind == "toggle" then
			line = prefix .. "un" .. cmd
		end
	end
	if arg ~= nil and trim(tostring(arg)) ~= "" and wantState ~= false then
		line = line .. " " .. trim(tostring(arg))
	end
	local ok, handled = pcall(function()
		return D:handle(line, "aiko")
	end)
	if ok and handled then
		state.lastCmd = cmd
		state.lastArg = arg
		return true
	end
	if ctx.Cmd and type(ctx.Cmd.run) == "function" then
		local ok2, res = pcall(ctx.Cmd.run, lower(cmd), arg)
		if ok2 and res ~= false then
			state.lastCmd = cmd
			state.lastArg = arg
			return true
		end
	end
	return false
end

function Aiko.execPlayer(act)
	if type(act) ~= "table" then return false end
	local kind = lower(act.action or "")
	local target = trim(tostring(act.target or ""))
	local val = tonumber(act.value)
	local char, hum, root = charHum()

	if kind == "jump" then
		if hum then
			pcall(function()
				hum.Jump = true
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end)
			return true
		end
		return false
	elseif kind == "sit" then
		if hum then
			pcall(function() hum.Sit = true end)
			return true
		end
		return false
	elseif kind == "stand" then
		if hum then
			pcall(function()
				hum.Sit = false
				hum.Jump = true
			end)
			return true
		end
		return false
	elseif kind == "reset" then
		if ctx and ctx.Runner and ctx.Runner.respawn then
			pcall(ctx.Runner.respawn)
			return true
		elseif hum then
			pcall(function() hum.Health = 0 end)
			return true
		end
		return false
	elseif kind == "speed" then
		if hum and val then
			pcall(function() hum.WalkSpeed = math.clamp(val, 0, 500) end)
			return true
		end
		return false
	elseif kind == "jump_power" then
		if hum and val then
			pcall(function()
				if hum.UseJumpPower ~= false then
					hum.JumpPower = math.clamp(val, 0, 500)
				else
					hum.JumpHeight = math.clamp(val, 0, 200)
				end
			end)
			return true
		end
		return false
	elseif kind == "walk_to" then
		local p = findPlayer(target)
		local tr = p and p.Character and (p.Character:FindFirstChild("HumanoidRootPart") or p.Character.PrimaryPart)
		if hum and tr then
			stopFollow()
			pcall(function() hum:MoveTo(tr.Position) end)
			return true
		end
		return false
	elseif kind == "follow" then
		local p = findPlayer(target)
		return startFollow(p)
	elseif kind == "unfollow" then
		stopFollow()
		return true
	elseif kind == "look_at" then
		local p = findPlayer(target)
		local tr = p and p.Character and (p.Character:FindFirstChild("HumanoidRootPart") or p.Character.PrimaryPart)
		if root and tr then
			pcall(function()
				local pos = tr.Position
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
			end)
			return true
		end
		return false
	elseif kind == "teleport" then
		local p = findPlayer(target)
		local tr = p and p.Character and (p.Character:FindFirstChild("HumanoidRootPart") or p.Character.PrimaryPart)
		if root and tr then
			pcall(function()
				root.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
			end)
			return true
		end
		return false
	elseif kind == "equip" then
		local lp = ctx and ctx.LP
		local bp = lp and lp:FindFirstChildOfClass("Backpack")
		if hum and bp then
			local q = lower(target)
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") and (q == "" or string.find(lower(item.Name), q, 1, true)) then
					pcall(function() hum:EquipTool(item) end)
					return true
				end
			end
		end
		return false
	elseif kind == "unequip" then
		if hum then
			pcall(function() hum:UnequipTools() end)
			return true
		end
		return false
	elseif kind == "say" then
		return sendRobloxChat(target)
	end
	return false
end

function Aiko.execHub(act)
	if type(act) ~= "table" or not ctx then return false end
	local kind = lower(act.action or "")
	local target = trim(tostring(act.target or ""))
	if kind == "page" then
		local map = {
			home = "home", main = "home",
			scripts = "scripts", script = "scripts",
			commands = "commands", command = "commands", cmds = "commands",
			music = "music", songs = "music", player = "music",
			ai = "ai", chat = "ai",
			running = "running",
			players = "players",
			settings = "settings",
			emotes = "emotes",
		}
		local id = map[lower(target)] or lower(target)
		if ctx.Panel and ctx.Panel.go then
			pcall(ctx.Panel.show)
			pcall(ctx.Panel.go, id)
			return true
		end
	elseif kind == "run_script" then
		local e = findScript(target)
		if e and ctx.Runner and ctx.Runner.run then
			pcall(ctx.Runner.run, e)
			return true
		end
	elseif kind == "stop_scripts" then
		stopFollow()
		if ctx.Runner and ctx.Runner.stopAll then pcall(ctx.Runner.stopAll) end
		if ctx.Cmd and ctx.Cmd.stopAll then pcall(ctx.Cmd.stopAll) end
		return true
	elseif kind == "reanimate" then
		local R = ctx.Core and ctx.Core.Reanim
		if R and R.toggle then
			pcall(R.toggle)
			return true
		end
	elseif kind == "deanimate" then
		local R = ctx.Core and ctx.Core.Reanim
		if R and R.stop then
			pcall(R.stop)
			return true
		end
	elseif kind == "music" then
		local MP = ctx.Player
		if not MP then return false end
		local op = lower(target)
		if op == "pause" then
			pcall(MP.pause)
			return true
		elseif op == "resume" or op == "play" then
			if act.arg and trim(tostring(act.arg)) ~= "" and MP.command then
				pcall(MP.command, trim(tostring(act.arg)))
			else
				pcall(MP.resume)
			end
			return true
		elseif op == "toggle" then
			pcall(MP.toggle)
			return true
		elseif op == "next" or op == "skip" then
			pcall(MP.next)
			return true
		elseif op == "prev" or op == "previous" or op == "back" then
			pcall(MP.prev)
			return true
		elseif op == "stop" then
			pcall(MP.stop)
			return true
		elseif target ~= "" and MP.command then
			pcall(MP.command, target)
			return true
		end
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
			end
			if ok then ran += 1 end
		end
	end
	return ran
end

function Aiko.collectContext()
	local char, hum = charHum()
	local players = {}
	if ctx and ctx.Players then
		for _, p in ipairs(ctx.Players:GetPlayers()) do
			if p ~= ctx.LP then
				players[#players + 1] = p.DisplayName ~= p.Name and (p.DisplayName .. " (@" .. p.Name .. ")") or p.Name
			end
			if #players >= 20 then break end
		end
	end
	local cmds, active = {}, {}
	if ctx and ctx.Cmd and type(ctx.Cmd.list) == "table" then
		for _, def in ipairs(ctx.Cmd.list) do
			if def and def.id then
				cmds[#cmds + 1] = def.id
			end
			if #cmds >= 100 then break end
		end
	end
	if ctx and ctx.Cmd and type(ctx.Cmd.active) == "table" then
		for id, on in pairs(ctx.Cmd.active) do
			if on then active[#active + 1] = id end
		end
	end
	local scripts = {}
	if ctx and ctx.Repo and type(ctx.Repo.entries) == "table" then
		for _, e in ipairs(ctx.Repo.entries) do
			if e and e.name then scripts[#scripts + 1] = e.name end
			if #scripts >= 40 then break end
		end
	end
	return {
		placeId = game and game.PlaceId or 0,
		player = {
			name = ctx and ctx.LP and ctx.LP.DisplayName or "Player",
			hp = hum and math.floor(hum.Health + 0.5) or nil,
			maxHp = hum and math.floor(hum.MaxHealth + 0.5) or nil,
			speed = hum and math.floor(hum.WalkSpeed + 0.5) or nil,
			sit = hum and hum.Sit == true or false,
		},
		players = players,
		commands = cmds,
		activeCmds = active,
		scripts = scripts,
	}
end

function Aiko.localThink(text)
	local low = lower(trim(text))
	if low == "" then
		return "Hey! Aiko here. What do you want me to do?", {}
	end
	local num = string.match(low, "(%d+)")

	if string.find(low, "stop everything") or string.find(low, "turn everything off") or low == "stop all" then
		return "Stopping everything right now!", { { type = "hub", action = "stop_scripts" } }
	end
	if string.find(low, "stop follow") or string.find(low, "unfollow") then
		return "Okay, I'll stop following them.", { { type = "player", action = "unfollow" } }
	end
	local followWho = string.match(low, "follow%s+([%w_]+)")
	if followWho then
		return "Following " .. followWho .. " now!", { { type = "player", action = "follow", target = followWho } }
	end
	local walkWho = string.match(low, "walk to%s+([%w_]+)") or string.match(low, "go to%s+([%w_]+)")
	if walkWho then
		return "Walking over to " .. walkWho .. "!", { { type = "player", action = "walk_to", target = walkWho } }
	end
	local tpWho = string.match(low, "teleport to%s+([%w_]+)") or string.match(low, "tp to%s+([%w_]+)")
	if tpWho then
		return "Zipping you over to " .. tpWho .. "!", { { type = "player", action = "teleport", target = tpWho } }
	end
	if string.find(low, "turn it off") or string.find(low, "stop that") or low == "off" then
		if state.lastCmd then
			return "Turning " .. state.lastCmd .. " off!", { { type = "cmd", name = state.lastCmd, state = false } }
		end
	end
	if (string.find(low, "faster") or string.find(low, "speed up")) and state.lastCmd then
		local nextVal = (tonumber(state.lastArg) or 50) + 25
		return "Boosting " .. state.lastCmd .. " to " .. nextVal .. "!", { { type = "cmd", name = state.lastCmd, arg = tostring(nextVal), state = true } }
	end
	if string.find(low, "stop fly") or string.find(low, "unfly") then
		return "Turning off fly!", { { type = "cmd", name = "fly", state = false } }
	end
	if string.find(low, "fly") then
		return "Sure! Turning on fly for you!", { { type = "cmd", name = "fly", arg = num, state = true } }
	end
	if string.find(low, "noclip") then
		local off = string.find(low, "stop") or string.find(low, "off")
		return off and "Noclip is off now!" or "Noclip on! Try not to fall through the floor.", { { type = "cmd", name = "noclip", state = not off } }
	end
	if string.find(low, "sprint") or string.find(low, "walkspeed") or (string.find(low, "speed") and num) then
		if num then
			return "Setting your speed to " .. num .. "!", { { type = "player", action = "speed", value = tonumber(num) } }
		end
		return "Speed boost on!", { { type = "cmd", name = "sprint", state = true } }
	end
	if string.find(low, "jump") then
		if num then
			return "Setting jump power to " .. num .. "!", { { type = "player", action = "jump_power", value = tonumber(num) } }
		end
		return "Boing!", { { type = "player", action = "jump" } }
	end
	if string.find(low, "sit") then
		return "Taking a seat!", { { type = "player", action = "sit" } }
	end
	if string.find(low, "stand") then
		return "Back on your feet!", { { type = "player", action = "stand" } }
	end
	if string.find(low, "reset") or string.find(low, "respawn") then
		return "Resetting your character!", { { type = "player", action = "reset" } }
	end
	if string.find(low, "reanimate") then
		return "Starting reanimation!", { { type = "hub", action = "reanimate" } }
	end
	if string.find(low, "deanimate") then
		return "Stopping reanimation!", { { type = "hub", action = "deanimate" } }
	end
	if string.find(low, "next song") or string.find(low, "skip song") then
		return "Skipping to the next track!", { { type = "hub", action = "music", target = "next" } }
	end
	if string.find(low, "pause music") or string.find(low, "stop music") then
		return "Pausing the music.", { { type = "hub", action = "music", target = "pause" } }
	end
	if string.find(low, "play music") or string.find(low, "resume music") then
		return "Playing music!", { { type = "hub", action = "music", target = "play" } }
	end
	for _, pageId in ipairs({ "home", "scripts", "commands", "music", "ai", "running", "players", "settings", "emotes" }) do
		if string.find(low, "open " .. pageId) or string.find(low, "show " .. pageId) then
			return "Opening " .. pageId .. "!", { { type = "hub", action = "page", target = pageId } }
		end
	end
	local sayTxt = string.match(text, "^[Ss]ay%s+(.+)$")
	if sayTxt then
		return "Saying that in chat!", { { type = "player", action = "say", target = sayTxt } }
	end
	if string.find(low, "how are you") then
		return "Running at full brainpower and ready to cause harmless chaos! What should we do?", {}
	end
	if string.find(low, "who are you") or string.find(low, "your name") then
		return "I'm Aiko, your Atsuko Hub AI! Tell me what to do or just hang out with me.", {}
	end
	if string.find(low, "hello") or string.find(low, "hi") or string.find(low, "hey") then
		return "Hey! Tell me a command, a player action, or just chat with me.", {}
	end
	return "I heard you, though my online AI relay isn't connected yet. Try a command like make me fly, follow someone, or deploy your Relay!", {}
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

function Aiko.speak(text)
	if not ctx or not state.alive then return false end
	local S = ctx.S
	if not (S and S.voiceBeta and S.voiceSpeak ~= false) then return false end
	text = trim(tostring(text or ""))
	if text == "" then return false end
	if #text > 300 then text = string.sub(text, 1, 300) end
	local base = Aiko.baseUrl()
	local X, FS = ctx.X, ctx.FS
	if not (base and ctx.Net and ctx.Net.request and ctx.HAS_FS and X and X.getcustomasset) then
		return false
	end
	state.voiceGen = state.voiceGen + 1
	local gen = state.voiceGen
	task.spawn(function()
		local code, body = ctx.Net.request("POST", base .. "/aiko/tts", { ["Content-Type"] = "application/json" }, ctx.jsonEncode({
			text = text,
			speaker = Aiko.SPEAKER,
		}))
		if not state.alive or gen ~= state.voiceGen then return end
		if code < 200 or code >= 300 or not isAudioBytes(body) then return end
		local dir = (ctx.Core and ctx.Core.LOCAL_DIR or "Atsuko Hub") .. "/sounds"
		if FS.mkdir then pcall(FS.mkdir, dir) end
		local path = dir .. "/" .. Aiko.VOICE_FILE
		if not FS.write(path, body) then return end
		local okId, assetId = pcall(X.getcustomasset, path)
		if not okId or type(assetId) ~= "string" or assetId == "" then return end
		if not state.alive or gen ~= state.voiceGen then return end
		local svc = ctx.Core and ctx.Core.SoundService
		if not svc then return end
		local s = state.voiceSound
		if not (s and s.Parent) then
			s = Instance.new("Sound")
			s.Name = "AikoVoice"
			s.Parent = svc
			if ctx.Core.OWN_SOUNDS then ctx.Core.OWN_SOUNDS[s] = true end
			local okFx, fx = pcall(Instance.new, "PitchShiftSoundEffect")
			if okFx and fx then
				fx.Name = "AikoPitch"
				fx.Parent = s
				state.voicePitchFx = fx
			end
			state.voiceSound = s
		end
		local pitch = math.clamp(tonumber(S.voicePitch) or 1.14, 0.85, 1.45)
		if state.voicePitchFx then
			state.voicePitchFx.Octave = pitch
		end
		s.SoundId = assetId
		s.Volume = math.clamp((tonumber(S.sfxVolume) or 0.5) * 1.4, 0.2, 1.5)
		s.TimePosition = 0
		pcall(function() s:Play() end)
	end)
	return true
end

local function pushHistory(role, content)
	state.history[#state.history + 1] = { role = role, content = content }
	while #state.history > Aiko.MAX_HISTORY do
		table.remove(state.history, 1)
	end
end

local function replyBack(text)
	if state.ws then
		pcall(function()
			state.ws:Send(ctx.jsonEncode({ k = "reply", text = text }))
		end)
	end
end

function Aiko.ask(text, source)
	if not ctx or not state.alive then return false end
	text = trim(tostring(text or ""))
	if text == "" then
		local greet = "Hey! I'm Aiko. Tell me what you want me to do!"
		if ctx.notify then ctx.notify(Aiko.NAME, greet, "info", 3) end
		Aiko.speak(greet)
		replyBack(greet)
		return true
	end
	if state.busy then
		if ctx.notify then ctx.notify(Aiko.NAME, "Hold on, still thinking...", "info", 1.5) end
		return false
	end
	state.busy = true
	task.spawn(function()
		local reply, actions
		local base = Aiko.baseUrl()
		if base and ctx.Net and ctx.Net.request then
			local payload = ctx.jsonEncode({
				message = text,
				botName = Aiko.NAME,
				history = state.history,
				context = Aiko.collectContext(),
			})
			local code, raw = ctx.Net.request("POST", base .. "/aiko/chat", { ["Content-Type"] = "application/json" }, payload)
			if code >= 200 and code < 300 and type(raw) == "string" then
				local decoded = ctx.jsonDecode(raw)
				if type(decoded) == "table" and decoded.ok == true and type(decoded.reply) == "string" and decoded.reply ~= "" then
					reply = decoded.reply
					actions = type(decoded.actions) == "table" and decoded.actions or {}
				end
			end
		end
		if not reply then
			reply, actions = Aiko.localThink(text)
		end
		state.busy = false
		if not state.alive then return end
		pushHistory("user", text)
		pushHistory("assistant", reply)
		if type(actions) == "table" and #actions > 0 then
			Aiko.execActions(actions)
		end
		if ctx.notify then ctx.notify(Aiko.NAME, reply, "ok", 4.5) end
		Aiko.speak(reply)
		replyBack(reply)
	end)
	return true
end

function Aiko.handleChat(msg)
	if not ctx or not ctx.S then return false end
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
					Aiko.ask(msg.text, "voice")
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

function Aiko.status()
	if not (ctx and ctx.S and ctx.S.voiceBeta) then return "Off", false end
	local base = Aiko.baseUrl()
	if not base then
		return "On (offline brain only; set Relay link to enable full AI + voice)", false
	end
	if state.wsStatus == "connected" then
		return "Connected (room " .. Aiko.ensureRoom() .. ")", true
	elseif state.wsStatus == "no websocket" then
		return "AI + TTS ready (no WebSocket for phone mic)", true
	end
	return "AI + TTS ready (room " .. Aiko.ensureRoom() .. ")", true
end

function Aiko.init(c)
	ctx = c
	state.alive = true
	if ctx.Core then
		ctx.Core.Aiko = Aiko
	end
	if ctx.Bus and ctx.Bus.on then
		ctx.Bus.on("relay", function() Aiko.syncVoice() end)
	end
	if not (ctx.Core and ctx.Core.Boot and ctx.Core.Boot.safe) then
		task.delay(2, function()
			if state.alive then Aiko.syncVoice() end
		end)
	end
	return Aiko
end

function Aiko.destroy()
	state.alive = false
	stopFollow()
	Aiko.disconnectVoice()
	Aiko.stopVoice()
	if state.voiceSound then
		pcall(function() state.voiceSound:Destroy() end)
		state.voiceSound = nil
	end
end

return Aiko
