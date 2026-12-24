local Voice = {}

Voice.DEFAULT = "ashley"
Voice.VOICES = { { "ashley", "Ashley" }, { "melo", "Melo" }, { "luna", "Luna" }, { "thalia", "Thalia" }, { "phoebe", "Phoebe" }, { "leda", "Leda" }, { "zephyr", "Zephyr" }, { "kore", "Kore" }, { "fish", "Fish Audio" } }
Voice.GEMINI_VOICES = { leda = "Leda", zephyr = "Zephyr", kore = "Kore" }
Voice.GEMINI_TTS_MODEL = "gemini-2.5-flash-preview-tts"
Voice.GEMINI_TTS_URL = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent"
Voice.FISH_URL = "https://api.fish.audio/v1/tts"
Voice.FISH_MODEL = "s2.1-pro-free"
Voice.FISH_ERRORS = {
	[400] = "Fish Audio didn't know that voice. Paste its link again in Settings, AI, Fish voice",
	[401] = "Fish Audio didn't take your key. Check Settings, AI, Fish Audio key",
	[402] = "Fish Audio wants credits for this. Its free model shouldn't, so check your Fish account",
	[429] = "Fish Audio is busy, give her a moment",
}
Voice.NATURAL_PITCH = 1.14
Voice.QUOTA_TEXT = "Cloudflare's free AI limit for today is used up. It comes back after midnight UTC, or add a Gemini key (AI page) or a free Fish Audio key (Settings, AI)"
Voice.SHARE_TEXT = "you've used today's share of her shared voice. It comes back after midnight UTC, or add a Gemini key (AI page) or a free Fish Audio key (Settings, AI)"
Voice.STYLES = { { "clean", "Clean" }, { "robot", "Robot" }, { "echo", "Echo" }, { "radio", "Radio" }, { "room", "Room" }, { "chipmunk", "Chipmunk" } }
Voice.STYLE_FX = {
	robot = { { "DistortionSoundEffect", { Level = 0.1 } }, { "FlangeSoundEffect", { Depth = 0.45, Mix = 0.85, Rate = 5 } } },
	echo = { { "EchoSoundEffect", { Delay = 0.18, Feedback = 0.3, DryLevel = 0, WetLevel = -8 } } },
	radio = { { "EqualizerSoundEffect", { LowGain = -25, MidGain = 6, HighGain = -10 } }, { "DistortionSoundEffect", { Level = 0.18 } } },
	room = { { "ReverbSoundEffect", { DecayTime = 1.2, Density = 1, Diffusion = 1, DryLevel = 0, WetLevel = -10 } } },
}
Voice.CHIPMUNK = 1.3
Voice.KEEP_FILES = 3
Voice.MAX_QUEUE = 4
Voice.CHUNK = 220
Voice.LOAD_WAIT = 2
Voice.OLD_FILE = "aiko_reply.mp3"

function Voice.isAudio(data)
	if type(data) ~= "string" or #data < 16 then return false end
	local head3, head4 = string.sub(data, 1, 3), string.sub(data, 1, 4)
	if head3 == "ID3" or head4 == "RIFF" or head4 == "OggS" then return true end
	local a, b = string.byte(data, 1, 2)
	return a == 255 and b ~= nil and b >= 224
end

function Voice.fishId(text)
	text = tostring(text or "")
	local id = string.match(text, "/m/([%w_%-]+)") or string.match(text, "^%s*([%w_%-]+)%s*$")
	if id and #id >= 8 and #id <= 64 then return id end
	return nil
end

function Voice.clean(text)
	text = tostring(text or "")
	text = string.gsub(text, "https?://%S+", "a link")
	text = string.gsub(text, "[\240-\244][\128-\191]*", "")
	text = string.gsub(text, "[%*_`#~>|%[%]{}<>]", "")
	text = string.gsub(text, "%s+", " ")
	return (string.gsub(string.gsub(text, "^%s+", ""), "%s+$", ""))
end

function Voice.chunks(text, size)
	size = size or Voice.CHUNK
	local out = {}
	local rest = text
	while #rest > size do
		local cut
		local i = 1
		while true do
			local j = string.find(rest, "[%.!%?]%s", i)
			if not j or j > size then break end
			cut = j
			i = j + 1
		end
		if not cut then
			cut = size
			local sp = string.find(string.reverse(string.sub(rest, 1, size)), " ", 1, true)
			if sp then cut = size - sp end
		end
		out[#out + 1] = (string.gsub(string.sub(rest, 1, cut), "%s+$", ""))
		rest = (string.gsub(string.sub(rest, cut + 1), "^%s+", ""))
	end
	if rest ~= "" then out[#out + 1] = rest end
	return out
end

function Voice.new(deps)
	local ctx = deps.ctx
	local U = deps.util
	local self = {
		queue = {},
		files = {},
		working = false,
		speaking = false,
		sound = nil,
		gen = 0,
		seq = 0,
		stamp = os.time(),
		error = nil,
		failNoted = false,
		lastVoice = nil,
	}

	local function alive()
		return deps.alive == nil or deps.alive()
	end

	local function changed()
		if deps.onState then pcall(deps.onState, self.speaking) end
	end

	local function dir()
		return ((ctx.Core and ctx.Core.LOCAL_DIR) or "Atsuko Hub") .. "/sounds"
	end

	local function drop(path)
		if ctx.FS and ctx.FS.delete then pcall(ctx.FS.delete, path) end
	end

	function self.name()
		return U.oneOf(ctx.S and ctx.S.voiceName, Voice.VOICES, Voice.DEFAULT)
	end

	function self.style()
		return U.oneOf(ctx.S and ctx.S.voiceStyle, Voice.STYLES, "clean")
	end

	function self.fishKey()
		local key = ctx.S and ctx.S.aikoFishKey
		if type(key) ~= "string" or U.trim(key) == "" then return nil end
		return U.trim(key)
	end

	function self.fishVoice()
		return Voice.fishId(ctx.S and ctx.S.aikoFishVoice)
	end

	function self.check()
		if not alive() then return false, "Aiko isn't running" end
		local S = ctx.S or {}
		if not S.voiceBeta then return false, "Turn on Enable Aiko first (Settings, AI)" end
		if S.voiceSpeak == false then return false, "Speak out loud is off" end
		if not deps.baseUrl() and not (deps.geminiKey and deps.geminiKey()) and not self.fishKey() then return false, "Her voice needs your Relay link (Main Scripts, Setup, Relay link), a Gemini key on the AI page or a free Fish Audio key (Settings, AI)" end
		if not (ctx.Net and ctx.Net.request) then return false, "Your executor can't send web requests, so she can't talk" end
		if not (ctx.HAS_FS and ctx.FS and ctx.X and ctx.X.getcustomasset) then return false, "Your executor can't play custom sounds, so she can only write" end
		return true
	end

	local function fail(why)
		self.error = why
		if self.failNoted then return end
		self.failNoted = true
		if deps.notify then deps.notify("Her voice didn't load: " .. why) end
	end

	local decode = U.decoder(ctx.jsonDecode)

	local function fetchGemini(text, voiceName, pitch)
		local key = deps.geminiKey and deps.geminiKey()
		if not key then return nil, Voice.GEMINI_VOICES[self.name()] and "this voice needs a Gemini key on the AI page" or nil end
		local body = ctx.jsonEncode({
			contents = { { parts = { { text = text } } } },
			generationConfig = { responseModalities = { "AUDIO" }, speechConfig = { voiceConfig = { prebuiltVoiceConfig = { voiceName = voiceName } } } },
		})
		local url = string.format(Voice.GEMINI_TTS_URL, Voice.GEMINI_TTS_MODEL)
		local ok, code, raw = pcall(ctx.Net.request, "POST", url, { ["Content-Type"] = "application/json", ["x-goog-api-key"] = key }, body)
		if not ok then return nil, "the request to Gemini broke" end
		if code ~= 200 then return nil, code == 429 and "Gemini's free voice limit is used up for now" or ("Gemini said " .. tostring(code)) end
		local d = decode(raw)
		local cand = d and type(d.candidates) == "table" and d.candidates[1]
		local parts = cand and cand.content and cand.content.parts
		local inline = type(parts) == "table" and parts[1] and parts[1].inlineData
		if not (inline and type(inline.data) == "string") then return nil, "Gemini sent no audio" end
		local rate = tonumber(string.match(tostring(inline.mimeType or ""), "rate=(%d+)")) or 24000
		local wav = U.wav(U.base64Decode(inline.data), rate, 1, 16)
		return wav, nil, { ["X-Aiko-Pitched"] = "no", ["X-Aiko-Voice"] = string.lower(voiceName) }, pitch, "wav"
	end

	local function fetchFish(text, key, pitch)
		local payload = { text = text, format = "mp3", latency = "balanced", normalize = true, reference_id = self.fishVoice() }
		local headers = { ["Content-Type"] = "application/json", Authorization = "Bearer " .. key, model = Voice.FISH_MODEL }
		local ok, code, body = pcall(ctx.Net.request, "POST", Voice.FISH_URL, headers, ctx.jsonEncode(payload))
		if not ok then return nil, "the request to Fish Audio broke" end
		if code ~= 200 then return nil, Voice.FISH_ERRORS[code] or ("Fish Audio said " .. tostring(code)) end
		if not Voice.isAudio(body) then return nil, "Fish Audio sent something that isn't audio" end
		return body, nil, { ["X-Aiko-Pitched"] = "no", ["X-Aiko-Voice"] = "fish" }, pitch, "mp3"
	end

	local function fetchRelay(text, pitch)
		local okR, code, body, headers = pcall(ctx.Net.request, "POST", deps.baseUrl() .. "/aiko/tts", U.relayHeaders(ctx.S, nil, ctx.LP and ctx.LP.UserId), ctx.jsonEncode({
			text = text,
			speaker = self.name(),
			pitch = pitch,
			fishVoice = self.name() == "fish" and self.fishVoice() or nil,
		}))
		if not okR then return nil, "the request broke" end
		if type(code) ~= "number" or code < 200 or code >= 300 then
			local d = decode(body)
			if d and d.quota then return nil, Voice.QUOTA_TEXT, nil, nil, nil, true end
			if d and d.share then return nil, Voice.SHARE_TEXT, nil, nil, nil, true end
			if d and d.locked then return nil, "your Relay is locked. Put its key in Settings, AI, Relay key" end
			return nil, code == 429 and "too many lines in a minute, give her a moment" or ("the Relay said " .. tostring(code))
		end
		if not Voice.isAudio(body) then return nil, "the Relay sent something that isn't audio. Deploy the newest Relay" end
		return body, nil, headers, pitch, "mp3"
	end

	local function fetch(text)
		local pitch = U.clamp(ctx.S.voicePitch, 0.85, 1.45, 1.14)
		local name = self.name()
		local gemini = Voice.GEMINI_VOICES[name]
		if gemini then return fetchGemini(text, gemini, pitch) end
		local fishKey = self.fishKey()
		local fishWhy
		if fishKey and (name == "fish" or not deps.baseUrl()) then
			local b, why, h, p, e = fetchFish(text, fishKey, pitch)
			if b then return b, nil, h, p, e end
			fishWhy = why
		end
		if not deps.baseUrl() then
			local b, why, h, p, e = fetchGemini(text, "Leda", pitch)
			if b then return b, nil, h, p, e end
			if name == "fish" and not fishKey then return nil, "Fish Audio needs your free Fish key in Settings, AI, Fish Audio key" end
			return nil, fishWhy or why
		end
		local body, why, headers, p, ext, quota = fetchRelay(text, pitch)
		if body then return body, why, headers, p, ext end
		if quota and deps.geminiKey and deps.geminiKey() then
			local b2, why2, h2, p2, e2 = fetchGemini(text, "Leda", pitch)
			if b2 then return b2, nil, h2, p2, e2 end
		end
		if quota and fishKey and not fishWhy then
			local b3, why3, h3, p3, e3 = fetchFish(text, fishKey, pitch)
			if b3 then return b3, nil, h3, p3, e3 end
		end
		return nil, fishWhy or why
	end

	local function save(body, ext)
		self.seq = self.seq + 1
		local path = dir() .. "/aiko_voice_" .. tostring(self.stamp) .. "_" .. self.seq .. "." .. (ext or "mp3")
		if not ctx.FS.write(path, body) then return nil, "couldn't save the sound file" end
		local okId, assetId = pcall(ctx.X.getcustomasset, path)
		if not okId or type(assetId) ~= "string" or assetId == "" then
			drop(path)
			return nil, "your executor couldn't load the sound"
		end
		self.files[#self.files + 1] = path
		while #self.files > Voice.KEEP_FILES do
			drop(table.remove(self.files, 1))
		end
		return assetId
	end

	local function makeSound(assetId, speed)
		local S = ctx.S
		local snd = Instance.new("Sound")
		snd.Name = "AikoVoice"
		snd.SoundId = assetId
		snd.Volume = U.clamp(S.voiceVolume, 0, 2, 1)
		snd.PlaybackSpeed = speed
		for _, fx in ipairs(Voice.STYLE_FX[self.style()] or {}) do
			pcall(function()
				local e = Instance.new(fx[1])
				for k, v in pairs(fx[2]) do
					e[k] = v
				end
				e.Parent = snd
			end)
		end
		snd.Parent = ctx.Core.SoundService
		if ctx.Core.OWN_SOUNDS then ctx.Core.OWN_SOUNDS[snd] = true end
		return snd
	end

	local function playing(snd)
		local p = snd.IsPlaying
		if p == nil then p = snd.Playing end
		return p == true
	end

	local function play(text, gen)
		local body, why, headers, pitch, ext = fetch(text)
		if not alive() or gen ~= self.gen then return end
		if not body then return fail(why or "her voice isn't set up") end
		local assetId, saveWhy = save(body, ext)
		if not assetId then return fail(saveWhy) end
		if not (ctx.Core and ctx.Core.SoundService) then return end
		self.failNoted = false
		self.error = nil
		local pitched = U.lower(U.header(headers, "x-aiko-pitched") or "") == "yes"
		self.lastVoice = U.header(headers, "x-aiko-voice")
		local speed = pitched and 1 or pitch
		if self.lastVoice == "fish" then speed = pitch / Voice.NATURAL_PITCH end
		if self.style() == "chipmunk" then speed = speed * Voice.CHIPMUNK end
		local snd = makeSound(assetId, speed)
		self.last = snd
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ snd })
		end)
		local t0 = os.clock()
		while not snd.IsLoaded and os.clock() - t0 < Voice.LOAD_WAIT and alive() and gen == self.gen do
			task.wait(0.05)
		end
		if not alive() or gen ~= self.gen then
			pcall(function() snd:Destroy() end)
			return
		end
		self.sound = snd
		self.speaking = true
		changed()
		pcall(function() snd:Play() end)
		local length = tonumber(snd.TimeLength) or 0
		local limit = (length > 0 and (length / math.max(speed, 0.1)) or (#text / 13)) + 1.5
		local started = os.clock()
		task.wait(0.15)
		while alive() and gen == self.gen and snd.Parent and os.clock() - started < limit do
			if not playing(snd) and os.clock() - started > 0.6 then break end
			task.wait(0.1)
		end
		if self.sound == snd then
			self.sound = nil
			self.speaking = false
			changed()
		end
		pcall(function() snd:Destroy() end)
	end

	function self.stop()
		self.gen = self.gen + 1
		self.queue = {}
		local snd = self.sound
		self.sound = nil
		if snd then
			pcall(function()
				snd:Stop()
				snd:Destroy()
			end)
		end
		if self.speaking then
			self.speaking = false
			changed()
		end
	end

	function self.speak(text, opts)
		opts = opts or {}
		if not self.check() then return false end
		text = Voice.clean(text)
		if text == "" then return false end
		if opts.interrupt ~= false then self.stop() end
		for _, piece in ipairs(Voice.chunks(text)) do
			if #self.queue < Voice.MAX_QUEUE then self.queue[#self.queue + 1] = piece end
		end
		if self.working then return true end
		self.working = true
		task.spawn(function()
			while alive() and #self.queue > 0 do
				local piece = table.remove(self.queue, 1)
				local okP, err = pcall(play, piece, self.gen)
				if not okP then fail(tostring(err)) end
			end
			self.working = false
		end)
		return true
	end

	function self.clearOld()
		drop(dir() .. "/" .. Voice.OLD_FILE)
	end

	function self.destroy()
		self.stop()
		for _, path in ipairs(self.files) do
			drop(path)
		end
		self.files = {}
	end

	return self
end

return Voice
