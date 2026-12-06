local Relay = loadmodule("Hub/modules/relay.lua")

T.section("relay: links")
do
	T.eq(Relay.link("https://atsuko-relay.someone.workers.dev/"), "wss://atsuko-relay.someone.workers.dev", "an https link is kept")
	T.eq(Relay.link("  wss://x.dev  "), "wss://x.dev")
	T.eq(Relay.link(""), nil)
	T.eq(Relay.link("ftp://x"), nil)
	T.eq(Relay.link("wss://x.dev/<script>"), nil)
	T.eq(Relay.link(5), nil)
	local asked
	Relay.init({ S = { relayUrl = "" }, Repo = { raw = function(p) return "https://raw.test/" .. p end }, Net = { get = function(u)
		asked = u
		return true, "https://shared.workers.dev\n"
	end } })
	T.eq(Relay.url(), nil, "no link yet")
	T.eq(Relay.fetchShared(), "wss://shared.workers.dev", "the shared link comes from Hub/relay.txt")
	T.ok(asked and string.find(asked, "Hub/relay.txt", 1, true) ~= nil, asked)
	local u, whose = Relay.url()
	T.eq(u, "wss://shared.workers.dev")
	T.eq(whose, "hub")
	Relay.init({ S = { relayUrl = "https://mine.workers.dev" } })
	u, whose = Relay.url()
	T.eq(u, "wss://mine.workers.dev", "your own link comes first")
	T.eq(whose, "yours")
end

T.section("relay: live view is gone")
do
	T.eq(Relay.start, nil, "nothing connects to show bodies")
	T.eq(Relay.new, nil, "and the live view engine is gone")
	local src = readsource("Hub/AtsukoHub.lua")
	T.eq(string.find(src, '"Live view"', 1, true), nil, "no Live view switch in Main Scripts > Setup")
	T.eq(string.find(src, "relayHideReal", 1, true), nil, "nor its settings")
	T.ok(string.find(src, 'Ctl.input(v, 21, "Relay link"', 1, true) ~= nil, "the Relay link box stays for Aiko and lyrics")
	T.ok(string.find(src, 'local mod = Core.loadModule("relay")', 1, true) ~= nil, "the hub still loads the link")
	local K = readsource("AikoAI/knowledge/hub.lua")
	T.ok(string.find(K, "Live view was taken out", 1, true) ~= nil, "Aiko knows it's gone")
end

T.section("relay: the real hub")
do
	local Runner = loadmodule("Testing/mocks/boot_runner.lua")
	local env = Runner.boot({ seconds = 6 })
	T.ok(env.mainOk, "the hub starts: " .. tostring(env.mainErr))
	local R = env.core.Relay
	T.ok(R ~= nil, "the relay link module is loaded")
	T.eq(R and R.live, nil, "with no live view")
	T.eq(#env.errors, 0, "no errors: " .. table.concat(env.errors, " / "))
end
