local B = loadmodule("Hub/modules/baseplate.lua")

local function fakeRemote(log)
	local r = { Name = "01_server" }
	function r:IsA(class)
		return class == "RemoteEvent"
	end
	function r.FireServer(self, kind, text)
		log[#log + 1] = kind .. " " .. text
	end
	return r
end

local function fakeChar(n)
	local c = { kids = {} }
	for i = 1, n do
		c.kids[i] = { IsA = function(_, class)
			return class == "Accessory"
		end }
	end
	function c:GetChildren()
		return self.kids
	end
	return c
end

local function world(opts)
	opts = opts or {}
	local w = { sent = {}, clock = 0, names = 0 }
	w.remote = fakeRemote(w.sent)
	w.char = fakeChar(opts.hats or 2)
	w.rs = { FindFirstChild = function(_, name)
		if name == "01_server" and opts.remote ~= false then
			return w.remote
		end
		return nil
	end }
	local realFire = w.remote.FireServer
	w.remote.FireServer = function(self, kind, text)
		realFire(self, kind, text)
		if string.sub(text, 1, 3) == "-gh" and opts.grows ~= false then
			local _, n = string.gsub(text, "%d+", "")
			for _ = 1, n do
				w.char.kids[#w.char.kids + 1] = { IsA = function(_, class)
					return class == "Accessory"
				end }
			end
		end
	end
	B.env = {
		placeId = function()
			return opts.place or 123974602339071
		end,
		replicated = function()
			return w.rs
		end,
		productName = function()
			w.names += 1
			return opts.name
		end,
		character = function()
			return w.char
		end,
		wait = function(t)
			w.clock += t or 0
		end,
		now = function()
			return w.clock
		end,
	}
	w.S = { jabRig = opts.rig, jabPermadeath = opts.pd }
	w.toasts = {}
	B.init({
		S = w.S,
		saveSettings = function() end,
		notify = function(title, text)
			w.toasts[#w.toasts + 1] = title .. "|" .. text
		end,
		Core = { alignment = function()
			return { data = function()
				return opts.data
			end }
		end },
	})
	B.reset()
	return w
end

T.section("baseplate: finding the game")
T.eq(B.matches(123974602339071, false, nil), true, "Just a baseplate by its place id")
T.eq(B.matches(12879563417, false, nil), true)
T.eq(B.matches(5, true, "Just a baseplate."), true, "a copy with the game's command remote and the name")
T.eq(B.matches(5, false, "Just a baseplate."), false, "the name alone is not enough")
T.eq(B.matches(5, true, "Natural Disaster"), false)
T.eq(B.matches(5, true, nil), false)
do
	local w = world({ place = 77, name = "Just A Baseplate" })
	T.eq(B.detect(), true)
	T.eq(w.names, 1)
	B.detect()
	T.eq(w.names, 1, "it is only worked out once")
	world({ place = 77, remote = false, name = "Just A Baseplate" })
	T.eq(B.detect(), false, "no command remote, no baseplate")
	world({ place = 123974602339071 })
	T.eq(B.detect(), true)
end

T.section("baseplate: the hats a script uses")
local data = { scripts = {
	["Neptunian V"] = {
		{ slot = "sword", key = "corrupt", hat = "4506945409" },
		{ slot = "swordback", key = "corrupt", hat = "4506945409" },
		{ slot = "sword", key = "venom", hat = "121290673270759" },
		{ slot = "swordback", key = "venom", hat = "121290673270759" },
	},
	["Neptunian V Gun"] = {
		{ slot = "sword", hat = "4506945409" },
		{ slot = "sword", hat = "98316054675010" },
		{ slot = "gun", hat = "12215889472" },
		{ slot = "gun", hat = "12830338562" },
		{ slot = "slash", hat = "7583370812" },
		{ slot = "bullet", mesh = "123" },
	},
	["Dubstep Gun"] = { { slot = "extra", hat = "92883337342890" } },
	["Last Star"] = { { slot = "give", hat = "5316479641" }, { slot = "give", hat = "5316539421" } },
	["The Hotline"] = {
		{ slot = "gun", hat = "131577122939956" },
		{ slot = "gun", hat = "555", src = "user" },
	},
} }
T.same(B.scriptHats(data, "Neptunian V"), { "4506945409" }, "one sword, the first one listed")
T.same(B.scriptHats(data, "Neptunian V Gun"), { "4506945409", "12215889472", "7583370812" }, "the first hat for each job, nothing without a hat id")
T.same(B.scriptHats(data, "Dubstep Gun (Hub)"), { "92883337342890" }, "both dubstep guns read the same rows")
T.same(B.scriptHats(data, "Dubstep Gun (Original)"), { "92883337342890" })
T.same(B.scriptHats(data, "Last Star"), {}, "Last Star asks for its swords itself")
T.same(B.scriptHats(data, "Ban Hammer"), {}, "and so does Ban Hammer")
T.same(B.scriptHats(data, "The Hotline"), { "555" }, "a hat you added goes first")
T.same(B.scriptHats(data, "InternalWar"), { "17270178857", "17270001635", "17269998373", "17269952801", "17269983359" }, "the titan hats from the original")
T.same(B.scriptHats(nil, "R6"), {})
T.same(B.scriptHats(data, nil), {})
local real = loadmodule("Alignment/alignment.lua")
T.ok(#B.scriptHats(real, "Master Chief") == 2, "Master Chief gets a rifle and a shotgun from the real list")
T.ok(#B.scriptHats(real, "Neptunian V") == 1, "Neptunian V gets one sword from the real list")

T.section("baseplate: rigs")
T.eq(#B.RIGS, 4)
for _, r in ipairs(B.RIGS) do
	T.ok(#r.hats >= 5, r.name .. " has its hats")
	for _, id in ipairs(r.hats) do
		T.ok(string.match(id, "^%d+$") ~= nil, r.name .. " " .. id)
	end
end
T.eq(B.rig("noob").name, "Noob")
T.eq(B.rig("nothing"), nil)
T.same(B.plan({ rig = "white", name = "Neptunian V", data = data }), { "14255556501", "14255554762", "12344545199", "12344591101", "14255528083", "4506945409" }, "the rig first, then the script's hats")
T.same(B.plan({ rig = "white", name = "Neptunian V", data = data, given = { ["14255528083"] = true, ["4506945409"] = true } }), { "14255556501", "14255554762", "12344545199", "12344591101" }, "hats you already got are not asked for again")
T.same(B.chunks({ 1, 2, 3, 4, 5 }, 2), { { 1, 2 }, { 3, 4 }, { 5 } })

T.section("baseplate: before a reanimation starts")
do
	local w = world({ rig = "black", data = data })
	T.eq(B.prepare("hat", { name = "Neptunian V" }, true), true)
	T.same(w.sent, { "cmd -gh 17374846953 17374851733 17387616772 17401151565 14255528083 4506945409", "cmd -pd" }, "the hats through the game's remote, never the chat, then permadeath")
	B.prepare("hat", { name = "Neptunian V" }, true)
	T.eq(#w.sent, 2, "the same body is not given the same hats or -pd twice")
	w.char = fakeChar(0)
	B.prepare("hat", { name = "Neptunian V" }, true)
	T.eq(#w.sent, 4, "a new body gets them again")
end
do
	local w = world({ data = data, pd = false })
	B.prepare("hat", { name = "Neptunian V" }, true)
	T.same(w.sent, { "cmd -gh 4506945409" }, "permadeath off sends no -pd")
end
do
	local w = world({ data = data })
	B.prepare("limb", { name = "Neptunian V Gun" }, true)
	T.same(w.sent, { "cmd -gh 4506945409 12215889472 7583370812" }, "a limb run gets the hats too, and Gelatek keeps its own permadeath")
end
do
	local w = world({ data = data })
	B.prepare("hat", { name = "Neptunian V" }, false)
	T.eq(#w.sent, 0, "nothing while a reanimation is already up")
	w = world({ place = 5, remote = false, data = data })
	B.prepare("hat", { name = "Neptunian V" }, true)
	T.eq(#w.sent, 0, "nothing in other games")
end
do
	local w = world({ rig = "fedora", data = data, grows = false })
	B.prepare("hat", nil, true)
	T.eq(#w.sent, 3, "nine fedora hats go in two commands, then -pd")
	T.ok(w.clock >= B.WAIT, "it waits for the hats, then goes on without them")
end

T.section("baseplate: the hub")
do
	local host = readsource("Hub/modules/reanim_host.lua")
	T.ok(string.find(host, "c.Core.beforeReanim", 1, true) ~= nil, "the hub's hook is passed on")
	local hub = readsource("Hub/AtsukoHub.lua")
	T.ok(string.find(hub, 'Core.SCRIPT_TABS[#Core.SCRIPT_TABS + 1] = "Rigs"', 1, true) ~= nil, "the Rigs tab is added by mountRigs")
	local at = string.find(hub, "function Core.mountRigs()", 1, true)
	local body = at and string.sub(hub, at, (string.find(hub, "\nend\n", at, true) or at)) or ""
	T.ok(#body > 100)
	T.eq(string.find(body, "notify", 1, true), nil, "no notification when the tab shows up")
	T.ok(string.find(hub, 'Scripts.locked = { [2] = "Limb only works in Just A Baseplate" }', 1, true) ~= nil, "the Limb tab starts locked in every game")
	T.ok(string.find(body, "Scripts.locked[2] = nil", 1, true) ~= nil, "and only Just A Baseplate unlocks it")
	T.ok(string.find(hub, 'S.reanimKind == "limb" and Core.limbOn()', 1, true) ~= nil, "a saved limb choice is ignored in other games")
	T.ok(string.find(host, "c.Core.limbOn", 1, true) ~= nil, "the controller asks the hub before a limb start")
end
