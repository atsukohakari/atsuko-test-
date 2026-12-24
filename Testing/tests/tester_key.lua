local Runner = loadmodule("Testing/mocks/boot_runner.lua")

local TEST_N = "00c9e797e64b2b4a720b0e14e4da7aebcd90f24fdeb5333147eb699e7b845f05568373fc57fd5c5091b14f8208cc9ee3933996e294e0d13659b7e9fdb8430fc491c3caac181b5bc26fa0907a5291a0a5d9599b5d9a35d2e7962b82d72a9e0b3764bf0c384507ba3996e9b6916dfbbf931de39677419941937037a7149742e166bb"
local TEST_NINV = 9965965
local TEST_R2 = "000c208867507a2d3e13f460a0b98608b1c3ff4e2217bafcd897ad2e20daa6c747337112ae86770a420c0c4acd759588a6436463ad9a8bf3dcf4e8426439a70bb78c11d62aad2b1e3c4dbdf90b47d86f023590029fed468b41e19ac68c6d1330dd2e3914264e09ec7c20317c55fa11c8d9f76636fbf8fa401c94844a86f5c20c36"
local TEST_D = "494848e6ea83a4faadae87c0e4d7d6bc7f0ea414b67a053a1064fe83e070c8b434f425341e9ea213af62a754e0480f5bc17c55732a026592bce12e18f22647f6e728a987d135094db529e4b6bbd7b231060ef5d94566146a0240c1344f7d49e7e3230f75c8534117268d78b813c016ccf8a192cfee6296b82e23d5c97f74fd51"
local KEY_ANYONE = "atsuko-tester-key:v1:0:0080e377479709c6f42b3e91564d5464fd7555c23c326e2a714a7cf0ed1d92f06ce6faac226bd3f586ef842c0a64b781db1337142cab99f46184d7d841126bc29851a763f45180a0018b14cabb6fd40bd03105fe1f0097b1591ec6b0c2c3c00a768f525ef78c48847087166b11d6f766c707bdfa53df1de3e1cf075c135cce97c0"
local KEY_ME = "atsuko-tester-key:v1:1:000e18be4a5563fb33be023c84262537548106455c201358715cb17c441ff4a61cc4fb0b4ed0a93e758d7397112a3e2c892e99bf5b44183017f2146a37b75cb4f93e737a8ee0c418fe9a34647a37231744602b307f0b01a4519fcc82a57cfc9d63e12a2a229bf6e26cd9cdccb11b31465bf631d0ff4013834fc80df86ca75875da"
local KEY_OTHER = "atsuko-tester-key:v1:999:000b5747cf7c06179970463a3846cc278d3b1fc89393233c967684533b0ea7fb5e4b9424b94334b2edef365f79e6828a614fbc1f4a2198c417b50be0ff9911aff46ff365d90987069a757d6c53c730dda082b4120713aafdda7f35cecc3cf4ea87494af057bee0947a1c4989740552f91edf0266fdd1bbc396944ba385074ac860"

local real = readsource("Hub/AtsukoHub.lua")
local a, b = string.find(real, "Core.OWNER_KEY = Sec.key%(\"%x+\", %d+, \"%x+\", 43%)")
T.ok(a ~= nil, "the hub has one owner key line")
local patched = string.sub(real, 1, a - 1) .. string.format("Core.OWNER_KEY = Sec.key(%q, %d, %q, 43)", TEST_N, TEST_NINV, TEST_R2) .. string.sub(real, b + 1) .. Runner.TAIL
Runner.source = function()
	return patched
end

local function texts(root, want)
	local found = false
	for _, d in ipairs(root:GetDescendants()) do
		local ok, text = pcall(function()
			return d.Text
		end)
		if ok and text == want then
			found = true
		end
	end
	return found
end

local function guiOf(env)
	return env.hub and env.hub.Gui
end

local function entries(core, repo)
	repo.set({
		{ path = "Scripts/Hat/Plain.lua", name = "Plain", category = "Hat", size = 1, ext = "lua" },
		{ path = "Scripts/Hat/HinaMoves.lua", name = "Hina (moves)", category = "Hat", size = 1, ext = "lua", owner = true },
		{ path = "Scripts/Hat/Soon.lua", name = "Soon", category = "Hat", size = 1, ext = "lua", tester = true },
	})
	local have = {}
	for _, e in ipairs(repo.entries) do
		have[e.name] = true
	end
	return have
end

T.section("tester key: a tester gets everything except atadmin and Hina")
local tester = Runner.boot({ seconds = 6, files = { ["Atsuko Hub/tester.key"] = KEY_ME } })
T.eq(tester.core.canUse("ysm"), true, "tester character access")
for _, command in ipairs({ "arona", "aicharacter", "rabbit" }) do
	T.eq(tester.core.ctx.Cmd.by[command] ~= nil, true, "tester " .. command)
end
T.ok(tester.mainOk, "the hub starts: " .. tostring(tester.mainErr))
T.eq(tester.core.AI_OFF, true, "the AI is off, even for testers")
T.eq(tester.core.aiko(), nil, "and Aiko never loads")
local C = tester.core
T.eq(C.ownerKeyPresent(), false, "a tester isn't the owner")
T.eq(C.testerKeyPresent(), true, "the signed key makes them a tester")
T.eq(C.canUse("designs"), true, "UI designs")
T.eq(C.canUse("dummy"), true, "the dummy")
T.eq(C.canUse("scripts"), true, "scripts made for testers")
T.eq(C.canUse("something new later"), true, "and anything added later")
T.eq(C.canUse("atadmin"), false, "but not atadmin")
T.eq(C.canUse("atbring"), false, "or atbring")
T.eq(C.canUse("hina"), false, "or Hina")
T.eq(C.designOwner(), true, "the UI designs open for them")
T.eq(tester.genv.AtsukoHub.CanUse("designs"), true, "scripts can ask the hub too")
T.eq(tester.genv.AtsukoHub.CanUse("hina"), false)
local have = entries(C, tester.hub.Repo)
T.eq(have["Plain"], true)
T.eq(have["Soon"], true, "scripts marked for testers show up")
T.eq(have["Hina (moves)"], nil, "Hina (moves) stays hidden")
local g = guiOf(tester)
if g then
	T.eq(texts(g, "Tester key"), true, "Settings has a box for the tester key")
	T.eq(texts(g, "Make a tester key"), false, "testers can't make keys")
end

T.section("tester key: the hub checks the signature")
T.eq(C.testerCheck(KEY_ME), true)
T.eq(C.testerCheck(KEY_ANYONE), true, "a key for anyone works")
local ok, why = C.testerCheck(KEY_OTHER)
T.eq(ok, false, "a key made for someone else doesn't")
T.eq(why, "That key was made for someone else")
local forged = string.sub(KEY_ME, 1, #KEY_ME - 1) .. (string.sub(KEY_ME, -1) == "0" and "1" or "0")
T.eq(C.testerCheck(forged), false, "changing one letter breaks it")
T.eq(C.testerCheck("atsuko-tester-key:v1:0:" .. string.rep("ab", 129)), false, "a made up key doesn't work")
T.eq(C.testerCheck("hello"), false)
T.eq(select(2, C.testerCheck("hello")), "That isn't a tester key")
C.TESTER_GEN = 2
T.eq(C.testerCheck(KEY_ME), false, "bumping the generation turns every old key off")
C.TESTER_GEN = 1
T.eq(C.makeTesterKey(0), nil, "a tester can't sign new keys")

T.section("tester key: everyone else")
local plain = Runner.boot({ seconds = 6 })
T.eq(plain.core.canUse("ysm"), false, "plain character access")
for _, command in ipairs({ "arona", "aicharacter", "rabbit" }) do
	T.eq(plain.core.ctx.Cmd.by[command] ~= nil, false, "plain " .. command)
end
T.eq(plain.core.testerKeyPresent(), false)
T.eq(plain.core.canUse("designs"), false, "no key, no tester features")
T.eq(plain.core.designOwner(), false)
local ph = entries(plain.core, plain.hub.Repo)
T.eq(ph["Plain"], true)
T.eq(ph["Soon"], nil, "tester scripts stay hidden")
T.eq(ph["Hina (moves)"], nil)
local stolen = Runner.boot({ seconds = 6, files = { ["Atsuko Hub/tester.key"] = KEY_OTHER } })
T.eq(stolen.core.canUse("ysm"), false, "stolen character access")
for _, command in ipairs({ "arona", "aicharacter", "rabbit" }) do
	T.eq(stolen.core.ctx.Cmd.by[command] ~= nil, false, "stolen " .. command)
end
T.eq(stolen.core.testerKeyPresent(), false, "someone else's key doesn't work for you")
T.eq(stolen.core.canUse("designs"), false)

T.section("tester key: the owner makes them")
local owner = Runner.boot({ seconds = 6, files = { ["Atsuko Hub/owner.key"] = "atsuko-owner-key:v1:" .. TEST_D } })
T.eq(owner.core.canUse("ysm"), true, "owner character access")
for _, command in ipairs({ "arona", "aicharacter", "rabbit" }) do
	T.eq(owner.core.ctx.Cmd.by[command] ~= nil, true, "owner " .. command)
end
local O = owner.core
T.eq(O.ownerKeyPresent(), true)
T.eq(O.canUse("atadmin"), true, "the owner keeps everything")
T.eq(O.canUse("hina"), true)
T.eq(O.makeTesterKey(0), KEY_ANYONE, "a key for anyone")
T.eq(O.makeTesterKey(999), KEY_OTHER, "a key for one player")
local oh = entries(O, owner.hub.Repo)
T.eq(oh["Hina (moves)"], true, "the owner still sees Hina")
T.eq(oh["Soon"], true)
local og = guiOf(owner)
if og then
	T.eq(texts(og, "Make a tester key"), true, "the owner has a button to make one")
end
