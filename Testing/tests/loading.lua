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
local rig = Ld.rigOf(halo)
local top = rig.layers[1].vp
T.eq(top.ClassName, "ViewportFrame", "a real 3D halo")
T.eq(#rig.layers, 4, "drawn four times and blended so the edges are smooth")
T.eq(top.ImageColor3, Ld.TINT.halo, "the mint halo from the model")
T.eq(top.ImageTransparency, Ld.LAYER)
T.ok(top.Ambient.R > 0.9 and top.LightColor.R == 1, "brightly lit")
T.eq(#env.downloads, 0, "nothing to download")
T.eq(halo.Parent, p.island, "it rides on the island")
T.ok(halo.Parent ~= p.card, "and is not clipped inside it")
T.ok(halo.Position.Y.Offset < 0, "above the top edge")
T.ok(halo.Position.X.Offset < Ld.W / 4, "on the left")
T.eq(#rig.parts, 17 * 4, "four frames and a bar like Arisu's, in each layer")
T.eq(top.CurrentCamera, rig.layers[1].cam)
T.eq(rig.layers[1].cam.FieldOfView, Ld.FOV)
local lo, hi = 1e9, -1e9
for _, r in ipairs(rig.parts) do
	T.eq(r.part.Parent.Parent, halo)
	lo = math.min(lo, r.at.Position.X - r.part.Size.X / 2)
	hi = math.max(hi, r.at.Position.X + r.part.Size.X / 2)
end
T.ok(math.abs(lo + 5) < 0.01 and math.abs(hi - 5) < 0.01, "centered " .. lo .. " " .. hi)
T.eq(Ld.state().spot.v[4], 45, "your alignment is the default")
Ld.placeHalo(halo, { v = { 0, 0, 0, 0, 0, 0 }, size = Ld.HALO }, 0)
T.ok(math.abs(rig.parts[1].part.CFrame.LookVector.Z + 1) < 1e-6, "with no turn it faces you, upright")
local wide = Ld.SPAN * halo.Size.X.Offset / (2 * Ld.camDist() * math.tan(math.rad(Ld.FOV) / 2))
T.ok(math.abs(wide - Ld.HALO * Ld.FILL) < 1e-6, "as wide as the old picture")
local spp = 2 * Ld.camDist() * math.tan(math.rad(Ld.FOV) / 2) / halo.Size.Y.Offset
T.ok(math.abs(rig.layers[1].cam.CFrame.Position.X + 0.25 * spp) < 1e-9, "each layer is a quarter pixel apart")
T.ok(math.abs(rig.layers[2].cam.CFrame.Position.X - 0.25 * spp) < 1e-9)
local y0 = halo.Position.Y.Offset
Ld.placeHalo(halo, { v = { 0, 0, 0, 0, 0, 0 }, size = Ld.HALO }, math.pi / 4.8)
T.eq(halo.Position.Y.Offset, y0, "the float doesn't jump by whole pixels")
T.ok(math.abs(rig.layers[1].cam.CFrame.Position.Y - (Ld.BOB - 0.25) * spp) < 1e-9, "it glides inside the 3D view")
T.eq(Ld.pickHalo(), "halo", "only the one halo for now")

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
env, Ld, ctx = boot({ files = { ["Atsuko Hub/intro.json"] = '{"pink":{"v":[0,2,0,0,0,0],"size":30},"cyan":{"v":[1.5,-0.5,0,0,0,20],"size":46}}' } })
ctx.jsonDecode = jsondecode
ctx.jsonEncode = jsonencode
local spots = Ld.readSpots()
T.eq(spots.halo.size, 46, "your cyan spot carries over")
T.eq(spots.halo.v[1], 1.5)
T.eq(spots.pink, nil)
local h = Ld.makeHalo(Instance.new("Frame"))
local bar = Ld.rigOf(h).parts[1]
local function near(a, b, what)
	T.ok(math.abs(a - b) < 1e-6, (what or "") .. " " .. tostring(a) .. " vs " .. tostring(b))
end
Ld.placeHalo(h, spots.halo, 0)
T.eq(h.Position.X.Offset, Ld.HALO_X + 15, "Move X goes right")
T.eq(h.Position.Y.Offset, Ld.HALO_Y + 5 - 23, "Move Y goes up")
near(bar.part.CFrame.RightVector.Y, math.sin(math.rad(20)), "Turn Z turns it like the Alignment window")
near(bar.part.CFrame.Position.X, (CFrame.Angles(0, 0, math.rad(20)) * bar.at).Position.X, "around its middle")
near(h.Size.X.Offset, 46 * Ld.ROOM, "a turn keeps its size")
Ld.placeHalo(h, { v = { 0, 0, 0, 60, 0, 0 }, size = 40 }, 0)
near(bar.part.CFrame.UpVector.Y, 0.5, "Turn X tips it in 3D")
near(bar.part.CFrame.UpVector.Z, math.sin(math.rad(60)))
Ld.placeHalo(h, { v = { 0, 0, 0, 0, 60, 0 }, size = 40 }, 0)
near(bar.part.CFrame.RightVector.X, 0.5, "Turn Y turns it sideways")
Ld.placeHalo(h, { v = { 0, 0, 2, 0, 0, 0 }, size = 40 }, 0)
near(h.Size.X.Offset, 48 * Ld.ROOM, "Move Z brings it closer")
near(bar.part.CFrame.RightVector.X, 1, "and the turn goes back")
T.eq(h.ZIndex, 3, "in front of the island")
Ld.placeHalo(h, { v = { 0, 0, -1, 0, 0, 0 }, size = 40 }, 0)
near(h.Size.X.Offset, 36 * Ld.ROOM, "or pushes it back")
T.eq(h.ZIndex, 0, "behind the island")
Ld.placeHalo(h, nil, 0)
T.eq(h.Position.X.Offset, Ld.HALO_X + Ld.DEFAULT[1] * Ld.UNIT, "no spot is your default spot")
near(h.Size.X.Offset, Ld.HALO * (1 + Ld.DEFAULT[3] * 0.1) * Ld.ROOM)
local junk = Ld.cleanSpot({ v = { "x", 1 / 0 }, size = 9999 })
T.eq(junk.v[1], Ld.DEFAULT[1], "junk is ignored")
T.eq(junk.size, Ld.HALO)
local ok = Ld.writeSpots(spots)
T.ok(ok)
local back = jsondecode(env.files["Atsuko Hub/intro.json"])
T.eq(back.halo.size, 46, "it saves to your folder")
T.eq(back.pink.size, 30, "and keeps the old pink spot")

T.section("loading: Play shows it again without hiding the hub")
env, Ld, ctx = boot()
Ld.finish()
env.advance(2)
T.eq(Ld.state().alive, false)
local said = 0
local started = Ld.demo(function()
	said = said + 1
end, { "dynbar", "sticker" }, "halo", { v = { 1, 0, 0, 0, 0, 0 }, size = 50 })
T.eq(started, true)
T.eq(Ld.demo(function() end, {}), false, "only one at a time")
T.eq(Ld.state().demo, true)
T.eq(Ld.state().halo, "halo", "with the halo")
T.eq(Ld.state().spot.size, 50, "where you put it")
T.eq(ctx.HUB.gui.Enabled, true, "the hub stays")
T.eq(ctx.Net.get, env.realGet, "nothing is watched")
env.advance(1.5)
T.eq(Ld.rigOf(Ld.parts().halo).layers[1].vp.ImageColor3, Ld.TINT.halo)
T.ok(string.find(Ld.parts().sub.Text, "dynbar", 1, true) ~= nil or string.find(Ld.parts().sub.Text, "sticker", 1, true) ~= nil, "it shows the files")
env.advance(6)
T.eq(Ld.state().alive, false, "then it finishes")
T.eq(said, 1, "with the welcome")
T.eq(env.files["Atsuko Hub/cache/loading.txt"], nil, "and doesn't change the count")

T.section("loading: the halo spins on the music island")
env, Ld, ctx = boot()
Ld.finish()
env.advance(2)
local art = Instance.new("ImageLabel")
art.Parent = Instance.new("Frame")
art.ZIndex = 5
local bs = { mode = "music", playing = true, parts = { art = art } }
T.eq(Ld.music({ state = function()
	return bs
end }), true)
Ld.musicStep(0.1)
local mh = Ld.musicState().halo
local mrig = Ld.rigOf(mh)
T.eq(mrig.layers[1].vp.ClassName, "ViewportFrame", "the 3D halo")
T.eq(#mrig.layers, 4, "smooth like the other one")
T.eq(mh.Parent, art, "on the song cover")
T.eq(mh.Visible, true)
T.eq(mrig.layers[1].vp.ImageColor3, Ld.TINT.halo)
T.eq(mrig.layers[1].vp.ImageTransparency, Ld.LAYER)
T.eq(mh.ZIndex, 6, "above the cover")
T.eq(mrig.layers[4].vp.ZIndex, 6)
T.eq(mh.Size.X.Offset, Ld.SPIN.size * Ld.ROOM, "small enough for the island")
for _ = 1, 60 do
	Ld.musicStep(1 / 30)
end
local spun = Ld.musicState().angle
T.ok(spun > 10, "it spins while music plays " .. spun)
local mbar = mrig.parts[1].part
T.ok(math.abs(mbar.CFrame.LookVector.Y + math.sin(math.rad(65))) < 1e-6, "tipped back like a halo")
bs.playing = false
for _ = 1, 90 do
	Ld.musicStep(1 / 30)
end
local paused = Ld.musicState().angle
Ld.musicStep(1 / 30)
T.ok(math.abs(Ld.musicState().angle - paused) < 0.5, "and slows to a stop when paused")
T.eq(mh.Visible, true, "still there while paused")
bs.mode = "script"
Ld.musicStep(1 / 30)
T.eq(mh.Visible, false, "it hides when the island shows something else")
Ld.stopMusic()
T.eq(Ld.musicState().alive, false)
T.eq(mh.Destroyed, true, "and goes away when stopped")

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
T.eq(henv.core.Loading.musicState().alive, true, "the music halo is ready")
local tabs = henv.hub.Pages.settings.tabs
T.eq(tabs[#tabs], "Intro", "at the end of Settings")
