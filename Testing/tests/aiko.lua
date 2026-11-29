local World = loadmodule("Testing/mocks/rbx_world.lua")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local Aiko = loadmodule("Hub/modules/aiko.lua")

T.section("aiko: wake word parsing")
do
	T.eq(Aiko.parseWake("hey aiko make me fly"), "make me fly", "hey aiko")
	T.eq(Aiko.parseWake("Aiko, jump"), "jump", "aiko comma")
	T.eq(Aiko.parseWake("hey ai open music"), "open music", "hey ai")
	T.eq(Aiko.parseWake("aiko"), "", "bare aiko")
	T.eq(Aiko.parseWake("hey aiko"), "", "bare hey aiko")
	T.eq(Aiko.parseWake("hello everyone"), nil, "normal chat ignored")
	T.eq(Aiko.parseWake("aikoism is cool"), nil, "word starting with aiko ignored")
end

T.section("aiko: local intent engine and player control")
do
	local env = World.install({})
	local Http = game:GetService("HttpService")
	local LP = game:GetService("Players").LocalPlayer
	local ran = {}
	local S = { prefix = ";", voiceBeta = true, voiceSpeak = true, voicePitch = 1.14, voiceWake = true, voiceRoom = "", relayUrl = "", sfxVolume = 0.5 }
	local fakeCore = {
		LOCAL_DIR = "Atsuko Hub",
		Dispatch = {
			handle = function(self, line)
				ran[#ran + 1] = line
				return true
			end,
		},
		Relay = { url = function() return nil end },
		SoundService = game:GetService("SoundService"),
		OWN_SOUNDS = {},
	}
	local pageTarget
	Aiko.init({
		Core = fakeCore,
		S = S,
		LP = LP,
		Players = game:GetService("Players"),
		Cmd = { list = { { id = "fly", kind = "toggle" }, { id = "noclip", kind = "toggle" } }, active = {} },
		Repo = { entries = { { name = "AK47", path = "Scripts/Hat/AK47.lua" } } },
		Panel = { show = function() end, go = function(id) pageTarget = id end },
		jsonEncode = function(v) return Http:JSONEncode(v) end,
		jsonDecode = function(s) return Http:JSONDecode(s) end,
		saveSettings = function() end,
	})

	local r1, a1 = Aiko.localThink("can you make me fly")
	T.ok(type(r1) == "string" and #r1 > 0, "reply text present")
	T.eq(a1[1].type, "cmd", "fly command matched")
	T.eq(a1[1].name, "fly", "fly id")
	T.eq(Aiko.execActions(a1), 1, "execActions ran fly")
	T.eq(ran[1], ";fly", "dispatched ;fly")

	local _, a2 = Aiko.localThink("turn it off")
	T.eq(a2[1].name, "fly", "remembers last command")
	T.eq(a2[1].state, false, "turns it off")

	local _, a3 = Aiko.localThink("set speed to 85")
	T.eq(a3[1].type, "player", "player speed matched")
	T.eq(Aiko.execActions(a3), 1, "speed action ran")
	local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	T.eq(hum.WalkSpeed, 85, "walkspeed updated on humanoid")

	local _, a4 = Aiko.localThink("sit down")
	T.eq(Aiko.execActions(a4), 1, "sit ran")
	T.eq(hum.Sit, true, "humanoid sitting")

	local _, a5 = Aiko.localThink("open music")
	T.eq(Aiko.execActions(a5), 1, "page switch ran")
	T.eq(pageTarget, "music", "switched to music page")

	T.eq(Aiko.handleChat("hello world"), false, "normal chat ignored")
	T.eq(Aiko.handleChat("hey aiko jump"), true, "wake chat handled")
	Aiko.destroy()
end

T.section("aiko: Voice Feature (beta) toggle in Settings -> AI")
do
	local env = Runner.boot({ seconds = 6 })
	local hub = env.hub
	local S = hub.S
	T.eq(S.voiceBeta, false, "voiceBeta is off by default")
	hub.Panel.show("settings")
	env.run(1)
	hub.Panel.setTab(hub.Pages.settings, 3)
	env.run(1)
	local v = hub.Pages.settings.views[3]
	local found
	for _, d in ipairs(v:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == "Voice Feature (beta)" then
			found = d
			break
		end
	end
	T.ok(found ~= nil, "Settings -> AI has Voice Feature (beta)")
	local btn = found
	while btn and not btn:IsA("TextButton") do
		btn = btn.Parent
	end
	T.ok(btn ~= nil, "Voice Feature toggle row exists")
	btn.Activated:Fire()
	env.run(0.3)
	T.eq(S.voiceBeta, true, "tapping enables Voice Feature (beta)")
	btn.Activated:Fire()
	env.run(0.3)
	T.eq(S.voiceBeta, false, "tapping again disables Voice Feature (beta)")
end
