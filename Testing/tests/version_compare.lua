local src = readsource("Hub/AtsukoHub.lua")
local from = string.find(src, "\tlocal function parts(v)", 1, true)
T.section("version_compare: the real helpers are found in the hub")
T.ok(from ~= nil, "parts helper present")
local _, upto = string.find(src, "\tfunction Ver%.cmp%(a, b%)\n.-\n\tend\n", from or 1)
T.ok(upto ~= nil, "Ver.cmp present")
local chunk = "local Ver = {}\ndo\n" .. string.sub(src, from, upto) .. "end\nreturn Ver"
local build = loadstring(chunk)
T.ok(type(build) == "function", "extracted block compiles")
local Ver = build()
local cmp = Ver.cmp

T.section("version_compare: ordering")
T.eq(cmp("1.5.0", "1.3.0"), 1)
T.eq(cmp("1.3.0", "1.2.9"), 1)
T.eq(cmp("1.5.0", "1.2.9"), 1)
T.eq(cmp("1.10.0", "1.9.0"), 1)
T.eq(cmp("1.9.0", "1.10.0"), -1)
T.eq(cmp("1.2.9", "1.5.0"), -1)
T.eq(cmp("1.3.0", "1.3.0"), 0)
T.eq(cmp("2.0.0", "1.99.99"), 1)
T.eq(cmp("1.99.99", "2.0.0"), -1)
T.eq(cmp("0.0.1", "0.0.0"), 1)
T.eq(cmp("1.5.10", "1.5.9"), 1)
T.eq(cmp("1.5.9", "1.5.10"), -1)
T.eq(cmp("10.0.0", "9.9.9"), 1)
T.eq(cmp("1.6.2.5", "1.6.2"), 1, "a medium update after a big one is newer")
T.eq(cmp("1.6.3", "1.6.2.5"), 1, "and the next big one is newer than that")
T.eq(cmp("1.6.2.5", "1.6.2.5"), 0)

T.section("version_compare: short, padded and messy input")
T.eq(cmp("1.3", "1.3.0"), 0)
T.eq(cmp("1.3.1", "1.3"), 1)
T.eq(cmp("1", "1.0.0"), 0)
T.eq(cmp("v1.5.0", "1.5.0"), 0)
T.eq(cmp("Beta v1.5.0", "1.4.9"), 1)
T.eq(cmp("1.5.0\n", "1.5.0"), 0)
T.eq(cmp("  1.5.0  ", "1.5.0"), 0)
T.eq(cmp("", "1.0.0"), -1)
T.eq(cmp(nil, "1.0.0"), -1)
T.eq(cmp("1.0.0", nil), 1)
T.eq(cmp(nil, nil), 0)
T.eq(cmp("001.005.000", "1.5.0"), 0)

T.section("version_compare: antisymmetry and transitivity over a grid")
local grid = {}
for a = 0, 3 do
	for b = 0, 12 do
		for c = 0, 11 do
			grid[#grid + 1] = a .. "." .. b .. "." .. c
		end
	end
end
local bad = 0
for i = 1, #grid, 7 do
	for j = 1, #grid, 11 do
		if cmp(grid[i], grid[j]) ~= -cmp(grid[j], grid[i]) then
			bad = bad + 1
		end
	end
end
T.eq(bad, 0)
local ordered = 0
for i = 2, #grid do
	if cmp(grid[i], grid[i - 1]) == 1 then
		ordered = ordered + 1
	end
end
T.eq(ordered, #grid - 1, "the grid is generated in ascending order")

T.section("version_compare: the shipped version lines agree")
local fileVersion = readsource("Hub/version.txt")
local hubVersion = string.match(src, 'local HUB_VERSION = "([%d%.]+)"')
local changelogTop = string.match(src, 'Core%.CHANGELOG = {%s*{ version = "([%d%.]+)"')
local txtTop = string.match(readsource("Hub/changelog.txt"), "^v([%d%.]+)\n")
T.eq(fileVersion, hubVersion, "version.txt matches HUB_VERSION exactly")
T.eq(changelogTop, hubVersion, "top Core.CHANGELOG entry matches")
T.eq(txtTop, hubVersion, "top changelog.txt block matches")
T.eq(string.match(src, "^%-%-"), nil, "the hub starts with code, not a header comment")
T.ok(string.match(hubVersion or "", "^%d+%.%d+%.%d+[%.%d]*$") ~= nil, "the version looks like a version: " .. tostring(hubVersion))
T.eq(cmp(hubVersion, "1.3.0"), 1)

T.section("version_compare: live release checks")
local start = string.find(src, "local Ver = {", 1, true)
local stop = string.find(src, "function Ver.showNews()", start, true)
local reloadStart = string.find(src, "Core.reloading = false", stop, true)
local reloadEnd = string.find(src, "function Core.reportReload(", reloadStart, true)
local factory = loadstring([[
return function(Net, X, Core, HUB, S, GENV, notify)
	local HOME_REPO, HUB_DIR, HUB_VERSION = "mock/", "Hub", "1.2.3"
	local Panel = { page = "player", open = true }
	local Bus = { fire = function() end }
	local Util = { firstLine = tostring }
	local Origin = {}
]] .. string.sub(src, start, stop - 1) .. "end\n" .. string.sub(src, reloadStart, reloadEnd - 1) .. "return Ver end")()
local settings, hub, core, globals = { autoUpdate = true }, { alive = true }, { Boot = {}, VTAG = "v" }, {}
local manifest, bundle = "1.2.3", "1.2.3"
local reads, downloads, compiled, launched = 0, 0, 0, 0
local Net = { get = function(url)
	if string.find(url, "version.txt", 1, true) then
		reads += 1
		return true, manifest
	end
	downloads += 1
	if not bundle then return false, "offline" end
	return true, string.rep(" ", 1024) .. '\nlocal HUB_VERSION = "' .. bundle .. '"'
end }
local X = { loadstring = function()
	compiled += 1
	return function()
		launched += 1
	end
end }
local warnings = {}
local live = factory(Net, X, core, hub, settings, globals, function(title, text, kind)
	if title == "Outdated script" and kind == "warn" then warnings[#warnings + 1] = text end
end)
T.eq(live.parse("v1.2.3.4\n"), "1.2.3.4")
T.eq(live.parse("1.2.3.4.5"), nil)
T.eq(live.parse("<html>1.2.4</html>"), nil)
T.eq(live.parse("1.2.4-beta"), nil)
local function poll()
	live.check(false)
	task.wait(0.05)
end
core.Boot.safe = true
poll()
T.eq(reads, 0, "safe mode skips polling")
core.Boot.safe = false
poll()
T.eq(downloads, 0, "the current release stays running")
manifest = "1.2.3.5"
settings.autoUpdate = false
poll()
T.eq(live.latest, manifest)
T.eq(downloads, 0, "notification only")
T.eq(warnings[1], "Running v1.2.3 · v1.2.3.5 available. Open Home to update.")
poll()
T.eq(#warnings, 1, "no repeated warnings on background checks")
live.check(true)
task.wait(0.05)
T.eq(#warnings, 2, "manual checks always answer")
task.wait(3.1)
settings.autoUpdate = true
poll()
T.eq(compiled, 0, "stale source never reaches the compiler")
bundle = nil
poll()
T.eq(downloads, 2, "transient failures allow a retry")
bundle = manifest
poll()
live.update()
poll()
T.eq(compiled, 1, "only one matching release is prepared")
T.eq(globals.__AtsukoHubReload.page, "player")
T.eq(globals.__AtsukoHubReload.open, true)
task.wait(0.5)
T.eq(launched, 1, "exactly one replacement")

T.section("version_compare: failed releases stop retrying")
core.reloading = false
manifest, bundle = "1.2.4", nil
local prior = downloads
poll()
T.eq(#warnings, 3, "automatic updates also warn for each new release")
T.eq(warnings[3], "Running v1.2.3 · v1.2.4 available. Updating soon.")
T.eq(live.updating, true, "warning stays visible before restart")
task.wait(3.1)
for _ = 1, 5 do poll() end
T.eq(downloads - prior, 3, "a broken release has a bounded retry budget")
T.eq(launched, 1, "no replacement on failure")
manifest = "1.2.5"
poll()
T.eq(downloads - prior, 4, "a newer release gets its own retry budget")
hub.alive = false
poll()
T.eq(downloads - prior, 4, "a closed hub stops checking")

T.section("reload: delayed chat echo across hub replacement")
local first = string.find(src, "local pending = GENV.__AtsukoHubReload", 1, true)
local last = string.find(src, "local function onChat(msg, via)", first, true)
local install = loadstring("return function(Core, GENV, S, Util) " .. string.sub(src, first, last - 1) .. " end")()
local util = { trim = function(x) return string.match(x, "^%s*(.-)%s*$") end }
for _, command in ipairs({ "-reload", ";reload" }) do
	local shared, old, new = {}, { CHAT_ECHO = 4 }, { CHAT_ECHO = 4 }
	install(old, shared, {}, util)
	T.eq(old.heardTwice(command, "sending", 10), false)
	local ver = factory(Net, X, old, { alive = true }, settings, shared, function() end)
	local runs = 0
	local function launch() runs += 1 end
	old.reload(launch)
	old.reload(launch)
	task.wait(0.5)
	T.eq(runs, 1, "only one launch while pending")
	install(new, shared, {}, util)
	shared.__AtsukoHubReload = nil
	T.eq(new.heardTwice(";other", "sending", 11), false)
	T.eq(new.heardTwice(command, "chatted", 12), true, "late echo consumed by replacement")
	T.eq(new.heardTwice(command, "chatted", 12.1), false, "intentional repeat still runs")
	T.eq(new.heardTwice(command, "sending", 20), false, "expired echoes do not block reload")
end
