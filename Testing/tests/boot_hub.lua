local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local boot = Runner.boot

local function check(label, env, allowed)
	T.ok(env.mainOk, label .. ": the main chunk finished: " .. tostring(env.mainErr))
	local inst = env.genv.__AtsukoHubInstance
	T.ok(type(inst) == "table" and inst.ready == true, label .. ": the hub says it is ready")
	local bad = {}
	for _, line in ipairs(env.errors or {}) do
		local fine = false
		for _, pat in ipairs(allowed or {}) do
			if string.find(line, pat, 1, true) then
				fine = true
			end
		end
		if not fine then
			bad[#bad + 1] = line
		end
	end
	T.eq(#bad, 0, label .. ": no unexpected error lines: " .. table.concat(bad, " | "))
	local steps, where = stepmax()
	print(label .. ": longest stretch without a pause " .. steps .. " steps near " .. where .. ", warnings " .. #env.warns)
	for i, w in ipairs(env.warns) do
		if i <= 5 then
			print("  warn: " .. w)
		end
	end
end

T.section("boot: a desktop executor with every function")
local desk = boot({})
check("desktop", desk)
T.ok(desk.core.Loading ~= nil, "everyone gets the loading screen")
T.eq(desk.core.Loading.state().alive, false, "and it is gone once the hub is up")
T.eq(desk.hub.Gui.Enabled, true)
T.eq(desk.core.Intro, nil, "the Intro tab is gone")
T.eq(desk.hub.Pages.settings.tabs[6], nil)

T.section("boot: a phone")
check("phone", boot({ touch = true, viewW = 800, viewH = 360 }))

T.section("boot: an executor with no hooking functions")
check("nohooks", boot({ without = { "hookmetamethod", "hookfunction", "getnamecallmethod", "newcclosure", "checkcaller", "setnamecallmethod", "getrawmetatable", "getconnections", "isexecutorclosure" } }))

T.section("boot: an executor with no file functions (GitHub mode, offline)")
check("nofiles", boot({ without = { "writefile", "readfile", "isfile", "isfolder", "makefolder", "delfile", "listfiles", "appendfile", "delfolder" } }), { "" })

T.section("boot: an executor with files but no listfiles")
check("nolist", boot({ without = { "listfiles" } }), { "" })

T.section("boot: no character yet")
check("nochar", boot({ character = false }))

T.section("boot: a broken settings file and a broken hat file")
check("broken", boot({ files = { ["Atsuko Hub/settings.json"] = "{not json at all", ["Atsuko Hub/alignment_user.lua"] = "return { rows = ", ["Atsuko Hub/cache/alignment.lua"] = "garbage(" } }))

T.section("boot: settings from an older hub")
check("older", boot({ files = { ["Atsuko Hub/settings.json"] = '{"prefix":"/","theme":"dark","animations":true,"openOnLoad":true,"favorites":{"Scripts/Hat/x.lua":true},"recent":["Scripts/Hat/x.lua"]}' } }))

T.section("boot: someone else with a UI design saved still gets the original hub")
local other = boot({ files = { ["Atsuko Hub/settings.json"] = '{"uiDesign":"pocket","uiSize":"xsmall"}' } })
check("other", other)
T.eq(other.hub.Pages.settings.tabs[6], nil, "no UI Designs tab without the owner key")
T.eq(other.core.UIDesigns, nil, "the designs module never loads")
T.eq(other.core.shellMode, "original", "the hub keeps its normal layout")
T.eq(other.core.designScale(), 1, "and its normal size")

T.section("boot: the owner gets the UI Designs tab")
local KEY = "atsuko-owner-key:v1:" .. string.rep("ab", 110)
local own = boot({ files = { ["Atsuko Hub/owner.key"] = KEY } })
check("owner", own)
T.eq(own.hub.Pages.settings.tabs[6], "UI Designs", "the owner sees the tab")
T.ok(own.core.UIDesigns ~= nil, "the designs module loaded")
T.eq(own.core.shellMode, "original")
own.hub.Panel.go("settings")
own.run(1)
own.hub.Panel.setTab(own.hub.Pages.settings, 6)
own.run(1)
for _, step in ipairs({ { "tiles", "window" }, { "drawers", "sidebar" }, { "island", "original" }, { "pocket", "window" }, { "strip", "original" }, { "radial", "original" }, { "shade", "original" }, { "deck", "original" }, { "pause", "sidebar" }, { "carousel", "original" }, { "original", "original" } }) do
	T.eq(own.core.UIDesigns.use(step[1]), true, "the owner can switch to " .. step[1])
	own.run(1)
	T.eq(own.hub.S.uiDesign, step[1])
	T.eq(own.core.shellMode, step[2], step[1] .. " uses the " .. step[2] .. " shell")
	own.hub.Panel.go("home")
	own.run(1)
	own.hub.Panel.go("players")
	own.run(1)
	own.hub.Panel.closeAll()
	own.run(1)
	own.hub.Panel.go("settings")
	own.run(1)
end
T.eq(own.core.dockSpot(), own.hub.S.dockPos, "back on Original the dock goes back where you had it")
own.core.UIDesigns.use("strip")
T.eq(own.core.dockSpot(), "left", "Strip puts the dock on the left")
own.hub.S.uiSize = "xsmall"
own.core.applyDesign()
T.eq(own.core.designScale(), 0.76, "Extra small shrinks the hub")
own.core.UIDesigns.try("pocket")
own.run(1)
T.eq(own.core.shellMode, "window", "a trial switches the shell")
T.eq(own.hub.S.uiDesign, "strip", "without saving it")
own.run(11)
T.eq(own.core.shellMode, "original", "and switches back after ten seconds")
own.hub.S.uiSize = "normal"
own.core.UIDesigns.use("original")
own.run(1)
check("owner after switching", own)
