local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local PNG = "\137PNG\r\n\26\n" .. string.rep("x", 40)

local function boot(opts)
	opts = opts or {}
	local env = Mock.install(opts)
	local ctx = env.ctx
	env.files = opts.files or {}
	env.downloads = {}
	env.fetched = {}
	ctx.HAS_FS = true
	ctx.FS = {
		read = function(p)
			return env.files[p]
		end,
		write = function(p, d)
			env.files[p] = d
			return true
		end,
	}
	ctx.X = { getcustomasset = function(p)
		return "asset://" .. p
	end }
	ctx.Core.LOCAL_DIR = "Atsuko Hub"
	ctx.Core.fileSource = function(rel)
		env.downloads[#env.downloads + 1] = rel
		return PNG
	end
	ctx.Net = { get = function(url)
		env.fetched[#env.fetched + 1] = url
		return true, "body"
	end }
	env.realGet = ctx.Net.get
	ctx.HUB = { gui = Instance.new("ScreenGui") }
	ctx.HUB.gui.Enabled = true
	ctx.L.scale = 1
	local mod = loadmodule("Hub/modules/loading.lua")
	mod.init(ctx)
	return env, mod, ctx
end

T.section("loading: an island in the middle of the screen")
local env, Ld, ctx = boot()
local p = Ld.parts()
T.eq(p.gui.ClassName, "ScreenGui", "it has its own screen")
T.eq(p.gui.IgnoreGuiInset, true)
T.ok(p.gui.DisplayOrder > 1000, "above the hub")
T.eq(p.island.AnchorPoint.X, 0.5, "in the middle")
T.eq(p.island.AnchorPoint.Y, 0.5)
T.eq(p.island.Position.X.Scale, 0.5)
T.eq(p.island.Position.Y.Scale, 0.5)
T.eq(p.card.BackgroundColor3, Color3.new(0, 0, 0), "black like the island")
T.eq(ctx.HUB.gui.Enabled, false, "the hub waits behind it")
env.advance(1.2)
T.eq(p.island.Size.X.Offset, Ld.W, "it grows open")
T.eq(p.island.Size.Y.Offset, Ld.H)
T.eq(p.title.Text, "Loading.. Please wait!")
T.eq(p.title.TextTransparency, 0)

T.section("loading: the halo sits outside the top left corner")
local halo = p.halo
T.eq(halo.Visible, true)
T.ok(halo.Image == "asset://Atsuko Hub/cache/halo_pink.png" or halo.Image == "asset://Atsuko Hub/cache/halo_cyan.png", "pink or cyan")
T.eq(env.downloads[1], "Hub/halos/" .. Ld.state().halo, "downloaded from the repo")
T.eq(halo.Parent, p.island, "it rides on the island")
T.ok(halo.Parent ~= p.card, "and is not clipped inside it")
T.eq(halo.AnchorPoint.Y, 1, "its bottom sits")
T.ok(halo.Position.Y.Offset <= 0, "above the top edge")
T.ok(halo.Position.X.Offset < Ld.W / 4, "on the left")
T.eq(halo.Rotation or 0, 0, "upright like the picture")
local seen = {}
for _ = 1, 40 do
	seen[Ld.pickHalo()] = true
end
T.ok(seen["pink.png"] and seen["cyan.png"], "a random one each time")

T.section("loading: it shows what is downloading")
ctx.Net.get("https://raw.githubusercontent.com/x/y/main/Hub/modules/dynbar.lua?t=123")
T.eq(p.sub.Text, "Downloading dynbar", "the file being downloaded")
T.eq(env.fetched[1], "https://raw.githubusercontent.com/x/y/main/Hub/modules/dynbar.lua?t=123", "and the download still happens")
T.eq(Ld.label("https://x/Hub/stickers/bell.png"), "bell.png")
T.eq(Ld.label("https://x/Scripts/Hat/FE%20Btools.lua?t=1"), "FE Btools")
for i = 1, 9 do
	ctx.Net.get("https://x/Hub/modules/m" .. i .. ".lua")
end
T.eq(Ld.state().n, 10)
for _ = 1, 60 do
	Ld.step(1 / 30)
end
T.ok(Ld.state().shown > 0.2, "the bar fills as files come in")
T.ok(Ld.state().shown < 0.93, "but never says done early")
T.eq(p.pct.Text, math.floor(Ld.state().shown * 100 + 0.5) .. "%")

T.section("loading: Loaded! then it flies to the island")
local said = {}
Ld.finish(function()
	said[#said + 1] = "welcome"
end)
T.eq(p.title.Text, "Loaded!")
T.eq(p.pct.Text, "100%")
T.eq(ctx.Net.get, env.realGet, "the download watcher is removed")
T.eq(env.files["Atsuko Hub/cache/loading.txt"], "10", "it remembers how many files there were")
env.advance(Ld.HOLD + 0.1)
T.eq(Ld.state().moving, true, "it moves after a moment")
env.advance(Ld.MOVE + 0.1)
local pf = ctx.Pill.frame
local px = Ld.state().scale
local function near(a, b, what)
	T.ok(math.abs(a * px - b) < 0.001, (what or "") .. " " .. tostring(a * px) .. " vs " .. tostring(b))
end
near(p.island.Position.X.Offset, 640, "to where the island is on screen")
near(p.island.Position.Y.Offset, 10 + 13)
near(p.island.Size.X.Offset, 150, "and the same size")
near(p.island.Size.Y.Offset, 26)
near(p.corner.CornerRadius.Offset, 13)
T.eq(ctx.HUB.gui.Enabled, true, "the hub shows again")
env.advance(0.5)
T.eq(Ld.state().alive, false, "then it is gone")
T.eq(said[1], "welcome", "and the welcome shows")
T.eq(pf.Visible, true)

T.section("loading: it never gets stuck")
env, Ld, ctx = boot({ files = { ["Atsuko Hub/cache/loading.txt"] = "30" } })
T.eq(Ld.state().total, 30, "it uses the count from last time")
for _ = 1, Ld.QUIET + 2 do
	Ld.step(1)
end
T.eq(Ld.state().done, true, "it closes if nothing loads for a while")
env.advance(2)
T.eq(ctx.HUB.gui.Enabled, true)
local late = false
Ld.finish(function()
	late = true
end)
env.advance(0.1)
T.eq(late, true, "the welcome still shows")

T.section("loading: your halo spot is used")
env, Ld, ctx = boot({ files = { ["Atsuko Hub/intro.json"] = '{"pink":{"v":[1.5,-0.5,0,0,0,20],"size":46},"cyan":{"v":[0,2,0,0,0,0],"size":30}}' } })
ctx.jsonDecode = jsondecode
ctx.jsonEncode = jsonencode
local spots = Ld.readSpots()
T.eq(spots.pink.size, 46)
T.eq(spots.cyan.v[2], 2)
local h = Instance.new("ImageLabel")
Ld.placeHalo(h, spots.pink, 0)
T.eq(h.Position.X.Offset, Ld.HALO_X + 15, "Move X goes right")
T.eq(h.Position.Y.Offset, Ld.HALO_Y + 5, "Move Y goes up")
T.eq(h.Rotation, -20, "Turn Z turns it like the Alignment window")
T.ok(math.abs(h.Size.X.Offset - 46) < 1e-6, "a flat turn keeps its size")
T.ok(math.abs(h.Size.Y.Offset - 46) < 1e-6)
Ld.placeHalo(h, { v = { 0, 0, 0, 60, 0, 0 }, size = 40 }, 0)
T.ok(math.abs(h.Size.Y.Offset - 20) < 1e-6, "Turn X tips it back so it looks shorter")
T.ok(math.abs(h.Size.X.Offset - 40) < 1e-6)
Ld.placeHalo(h, { v = { 0, 0, 0, 0, 60, 0 }, size = 40 }, 0)
T.ok(math.abs(h.Size.X.Offset - 20) < 1e-6, "Turn Y turns it sideways so it looks thinner")
Ld.placeHalo(h, { v = { 0, 0, 2, 0, 0, 0 }, size = 40 }, 0)
T.ok(math.abs(h.Size.X.Offset - 48) < 1e-6, "Move Z brings it closer")
T.eq(h.ZIndex, 3, "in front of the island")
Ld.placeHalo(h, { v = { 0, 0, -1, 0, 0, 0 }, size = 40 }, 0)
T.ok(math.abs(h.Size.X.Offset - 36) < 1e-6, "or pushes it back")
T.eq(h.ZIndex, 0, "behind the island")
Ld.placeHalo(h, nil, 0)
T.eq(h.Position.X.Offset, Ld.HALO_X, "no spot is the default spot")
T.eq(h.Size.X.Offset, Ld.HALO)
local junk = Ld.cleanSpot({ v = { "x", 1 / 0 }, size = 9999 })
T.eq(junk.v[1], 0, "junk is ignored")
T.eq(junk.size, Ld.HALO)
local ok = Ld.writeSpots(spots)
T.ok(ok)
T.ok(string.find(env.files["Atsuko Hub/intro.json"], "46", 1, true) ~= nil, "it saves to your folder")

T.section("loading: Play shows it again without hiding the hub")
env, Ld, ctx = boot()
Ld.finish()
env.advance(2)
T.eq(Ld.state().alive, false)
local said = 0
local started = Ld.demo(function()
	said = said + 1
end, { "dynbar", "sticker" }, "cyan.png", { v = { 1, 0, 0, 0, 0, 0 }, size = 50 })
T.eq(started, true)
T.eq(Ld.demo(function() end, {}), false, "only one at a time")
T.eq(Ld.state().demo, true)
T.eq(Ld.state().halo, "cyan.png", "with the halo you picked")
T.eq(Ld.state().spot.size, 50, "where you put it")
T.eq(ctx.HUB.gui.Enabled, true, "the hub stays")
T.eq(ctx.Net.get, env.realGet, "nothing is watched")
env.advance(1.5)
T.ok(string.find(Ld.parts().sub.Text, "dynbar", 1, true) ~= nil or string.find(Ld.parts().sub.Text, "sticker", 1, true) ~= nil, "it shows the files")
env.advance(6)
T.eq(Ld.state().alive, false, "then it finishes")
T.eq(said, 1, "with the welcome")
T.eq(env.files["Atsuko Hub/cache/loading.txt"], nil, "and doesn't change the count")

T.section("loading: the real hub boots with it for Atsuko")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local henv = Runner.boot({ seconds = 6, before = function(e)
	e.lp._p.UserId = 10959525032
end })
T.ok(henv.core.Loading ~= nil, "the loader is loaded")
T.eq(#henv.errors, 0, "with no errors")
T.eq(henv.hub.Gui.Enabled, true, "the hub is showing after")
T.eq(henv.core.Loading.state().alive, false, "and the loader is gone")
T.ok(henv.core.Intro ~= nil, "the Intro tab is there")
local tabs = henv.hub.Pages.settings.tabs
T.eq(tabs[#tabs], "Intro", "at the end of Settings")
