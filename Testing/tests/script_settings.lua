local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local henv = Runner.boot({ seconds = 6 })
local core, hub = henv.core, henv.hub
local genv = henv.genv

local probe = { on = false, power = 3, part = "Head", pressed = 0, status = "Looking for your main" }
genv.SettingsProbe = probe

local SRC = [[
local g = (typeof(getgenv) == "function" and getgenv()) or _G
local p = g.SettingsProbe
g.AtsukoHub.Settings.register({
	{ name = "Practice dummy", kind = "switch", get = function() return p.on end, set = function(v) p.on = v end },
	{ name = "Power", kind = "slider", min = 1, max = 10, step = 1, get = function() return p.power end, set = function(v) p.power = v end },
	{ name = "Body part", kind = "choice", options = { "Random", "Head", "Torso", "Right Arm" }, get = function() return p.part end, set = function(v) p.part = v end },
	{ name = "Heal", kind = "button", press = function() p.pressed = p.pressed + 1 end },
	{ name = "Status", kind = "info", get = function() return p.status end },
	{ name = "Broken", kind = "switch" },
	{ name = "", kind = "switch", get = function() return true end, set = function() end },
	{ name = "Wrong kind", kind = "wizard", get = function() return 1 end, set = function() end },
})
while true do
	task.wait(1)
end
]]

local entry = {
	path = "Scripts/Hat/SettingsProbe.lua",
	name = "Settings Probe",
	category = "Hat",
	size = #SRC,
	remote = function()
		return true, SRC, "net"
	end,
}

local function all(root, pred)
	local out = {}
	for _, d in ipairs(root:GetDescendants()) do
		if pred(d) then
			out[#out + 1] = d
		end
	end
	return out
end

local function section()
	return all(hub.Root, function(d)
		return d.Name == "ScriptSettings"
	end)[1]
end

local function rows()
	local s = section()
	local out = {}
	for _, c in ipairs(s and s:GetChildren() or {}) do
		if c.Name == "Setting" then
			out[#out + 1] = c
		end
	end
	table.sort(out, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return out
end

local function texts(root)
	local out = {}
	for _, d in ipairs(all(root, function(x)
		return x:IsA("TextLabel") or x:IsA("TextButton")
	end)) do
		out[#out + 1] = d.Text
	end
	return table.concat(out, " | ")
end

local function tap(b)
	b.Activated:Fire()
end

T.section("script_settings: nothing shows for a script without settings")
do
	hub.Detail.open(entry)
	henv.run(1)
	local s = section()
	T.ok(s ~= nil, "the panel has a settings section")
	T.eq(s and s.Visible, false, "hidden while there is nothing to set")
end

T.section("script_settings: a running script's settings sit right on its panel")
do
	hub.Runner.run(entry)
	henv.run(2)
	local s = section()
	T.eq(s.Visible, true, "the section shows once the script hands over its settings")
	T.ok(string.find(texts(s), "SETTINGS", 1, true) ~= nil, "with a SETTINGS heading")
	local list = rows()
	T.eq(#list, 5, "the five good settings, the broken ones are left out: " .. texts(s))
	T.ok(string.find(texts(list[5]), "STATUS", 1, true) ~= nil and string.find(texts(list[5]), "Looking for your main", 1, true) ~= nil, "an info line shows text, nothing to tap")
	probe.status = "Paired with Main"
	hub.Bus.fire("scriptSettings", entry.path)
	henv.run(0.2)
	T.ok(string.find(texts(list[5]), "Paired with Main", 1, true) ~= nil, "and it updates when the script says so")
	T.ok(string.find(texts(list[1]), "Practice dummy", 1, true) ~= nil, "a switch first, in the script's order")
	T.ok(string.find(texts(list[2]), "Power", 1, true) ~= nil, "then the slider")
	T.ok(string.find(texts(list[3]), "Body part", 1, true) ~= nil and string.find(texts(list[3]), "Head", 1, true) ~= nil, "then the choice with its value")
	T.ok(string.find(texts(list[4]), "Heal", 1, true) ~= nil, "then the button")
	T.eq(s.LayoutOrder, 4, "right under Reanimate and Deanimate")
	tap(list[1])
	henv.run(0.5)
	T.eq(probe.on, true, "tapping the switch turns it on in the script")
	tap(list[3])
	henv.run(0.2)
	T.eq(probe.part, "Torso", "tapping the choice moves to the next option")
	T.ok(string.find(texts(list[3]), "Torso", 1, true) ~= nil, "and shows it")
	tap(list[3])
	tap(list[3])
	henv.run(0.2)
	T.eq(probe.part, "Random", "and wraps around to the first")
	local btn = all(list[4], function(d)
		return d:IsA("TextButton") or d:IsA("ImageButton")
	end)[1] or list[4]
	tap(list[4])
	henv.run(0.2)
	T.eq(probe.pressed, 1, "the button runs once per tap")
	T.ok(btn ~= nil, "the button row exists")
	probe.on = false
	hub.Bus.fire("scriptSettings", entry.path)
	henv.run(0.2)
	local knob = all(list[1], function(d)
		return d.Name == "Knob"
	end)[1]
	T.ok(knob ~= nil and knob.Position.X.Offset == 2, "a change made elsewhere shows on the switch")
	T.eq(core.perScript(entry.path).hasSettings, true, "the hub remembers this script has settings")
end

T.section("script_settings: stopped, the panel says where the settings come from")
do
	hub.Runner.stop(entry.path)
	henv.run(2)
	local s = section()
	T.eq(s.Visible, true, "the section stays for a script known to have settings")
	T.eq(#rows(), 0, "but no live controls")
	T.ok(string.find(texts(s), "Reanimate it first", 1, true) ~= nil, "it says to reanimate first: " .. texts(s))
end

T.section("script_settings: the moveset kit hands its switches to the hub")
do
	local kit = readsource("Hub/Moveset.lua")
	T.ok(string.find(kit, "h.Settings.register", 1, true) ~= nil, "the kit registers settings with the hub")
	local uhh = readsource("Hub/UhhMoveset.lua")
	T.ok(string.find(uhh, "K.setting(def)", 1, true) ~= nil, "every moveset switch, slider, choice and button becomes a setting")
	T.ok(string.find(uhh, "(tonumber(Kit.version) or 0) < 2", 1, true) ~= nil, "an old kit from before is swapped for the new one")
end
