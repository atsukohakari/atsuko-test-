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
	if opts.noPictures then
		ctx.X = {}
	end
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
T.eq(rig.kind, "pic", "a smooth picture of the 3D halo")
T.eq(rig.pic.Image, "asset://Atsuko Hub/cache/halo_halo.png")
T.eq(env.downloads[1], "Hub/halos/halo.png", "downloaded from the repo")
T.eq(rig.pic.ImageTransparency, 0)
T.eq(rig.pic.Size.X.Scale, Ld.CROP)
T.eq(#rig.layers, 0, "no 3D drawing needed")
T.eq(halo.Parent, p.island, "it rides on the island")
T.ok(halo.Parent ~= p.card, "and is not clipped inside it")
Ld.step(0)
T.ok(halo.Position.Y.Offset < 0, "above the top edge")
T.ok(halo.Position.X.Offset < Ld.W / 4, "on the left")
T.eq(Ld.state().spot.v[4], 45, "your alignment is the default")
T.eq(halo.Position.X.Offset, Ld.HALO_X + Ld.DEFAULT[1] * Ld.UNIT)
local y0 = halo.Position.Y.Offset
Ld.placeHalo(halo, nil, math.pi / 4.8)
T.eq(halo.Position.Y.Offset, y0)
T.eq(rig.pic.Position.Y.Offset, Ld.BOB, "it floats")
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

T.section("loading: without pictures it draws the 3D halo")
env, Ld, ctx = boot({ noPictures = true })
env.advance(1.2)
local function near(a, b, what)
	T.ok(math.abs(a - b) < 1e-6, (what or "") .. " " .. tostring(a) .. " vs " .. tostring(b))
end
halo = Ld.parts().halo
rig = Ld.rigOf(halo)
Ld.step(0)
T.eq(rig.kind, "3d", "when the executor can't load pictures")
T.eq(halo.Visible, true)
local top = rig.layers[1].vp
T.eq(top.ClassName, "ViewportFrame")
T.eq(#rig.layers, 4, "drawn four times and blended so the edges are smooth")
T.eq(top.ImageColor3, Ld.TINT.halo, "the mint halo from the model")
T.eq(top.ImageTransparency, Ld.LAYER)
T.ok(top.Ambient.R > 0.9 and top.LightColor.R == 1, "brightly lit")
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
near(rig.parts[1].part.CFrame.RightVector.X, math.cos(math.rad(30)), "turned like your alignment")
Ld.placeHalo(halo, { v = { 0, 0, 0, 0, 0, 0 }, size = Ld.HALO }, 0)
T.ok(math.abs(rig.parts[1].part.CFrame.LookVector.Z + 1) < 1e-6, "with no turn it faces you, upright")
local wide = Ld.SPAN * halo.Size.X.Offset / (2 * Ld.camDist() * math.tan(math.rad(Ld.FOV) / 2))
near(wide, Ld.HALO * Ld.FILL, "as wide as the old picture")
local spp = 2 * Ld.camDist() * math.tan(math.rad(Ld.FOV) / 2) / halo.Size.Y.Offset
near(rig.layers[1].cam.CFrame.Position.X, -0.25 * spp, "each layer is a quarter pixel apart")
near(rig.layers[2].cam.CFrame.Position.X, 0.25 * spp)
local y1 = halo.Position.Y.Offset
Ld.placeHalo(halo, { v = { 0, 0, 0, 0, 0, 0 }, size = Ld.HALO }, math.pi / 4.8)
T.eq(halo.Position.Y.Offset, y1, "the float doesn't jump by whole pixels")
near(rig.layers[1].cam.CFrame.Position.Y, (Ld.BOB - 0.25) * spp, "it glides inside the 3D view")
local h = Ld.makeHalo(Instance.new("Frame"))
T.eq(Ld.dress(h), "3d")
local bar = Ld.rigOf(h).parts[1]
Ld.placeHalo(h, { v = { 1.5, -0.5, 0, 0, 0, 20 }, size = 46 }, 0)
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
T.eq(h.ZIndex, 3, "in front of the island")
Ld.placeHalo(h, { v = { 0, 0, -1, 0, 0, 0 }, size = 40 }, 0)
near(h.Size.X.Offset, 36 * Ld.ROOM, "or pushes it back")
T.eq(h.ZIndex, 0, "behind the island")
T.eq(Ld.rigOf(h).layers[1].vp.ZIndex, 0)
Ld.placeHalo(h, nil, 0)
T.eq(h.Position.X.Offset, Ld.HALO_X + Ld.DEFAULT[1] * Ld.UNIT, "no spot is your default spot")
near(h.Size.X.Offset, Ld.HALO * (1 + Ld.DEFAULT[3] * 0.1) * Ld.ROOM)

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
T.eq(mrig.kind, "pic", "smooth frames of the spinning halo")
T.eq(mrig.pic.Image, "asset://Atsuko Hub/cache/halo_halo_spin.png")
T.eq(mrig.pic.ImageRectSize.X, Ld.SHEET.cell)
T.eq(mh.Parent, art, "on the song cover")
T.eq(mh.Visible, true)
T.eq(mrig.pic.ImageTransparency, 0)
T.eq(mh.ZIndex, 6, "above the cover")
T.eq(mrig.pic.ZIndex, 6)
T.eq(mh.Size.X.Offset, Ld.SPIN.size * Ld.ROOM, "small enough for the island")
for _ = 1, 60 do
	Ld.musicStep(1 / 30)
end
local spun = Ld.musicState().angle
T.ok(spun > 10, "it spins while music plays " .. spun)
local f = Ld.frame(mh, spun)
local roff = mrig.pic.ImageRectOffset
T.eq(roff.X, (f % 8) * Ld.SHEET.cell, "showing the frame for that angle")
T.eq(roff.Y, math.floor(f / 8) * Ld.SHEET.cell)
T.ok(f > 0, "past the first frame")
T.eq(Ld.frame(mh, 360), 0, "and it loops")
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
env, Ld, ctx = boot({ noPictures = true })
Ld.finish()
env.advance(2)
bs = { mode = "music", playing = true, parts = { art = art } }
Ld.music({ state = function()
	return bs
end })
for _ = 1, 10 do
	Ld.musicStep(1 / 30)
end
mh = Ld.musicState().halo
mrig = Ld.rigOf(mh)
T.eq(mrig.kind, "3d", "without pictures it spins the 3D halo")
T.eq(mh.Visible, true)
T.ok(math.abs(mrig.parts[1].part.CFrame.LookVector.Y + math.sin(math.rad(65))) < 1e-6, "tipped back like a halo")
Ld.stopMusic()

T.section("loading: the real hub boots with it for Atsuko")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local henv = Runner.boot({ seconds = 6, before = function(e)
	e.lp._p.UserId = 10959525032
end })
T.ok(henv.core.Loading ~= nil, "the loader is loaded")
T.eq(#henv.errors, 0, "with no errors")
T.eq(henv.hub.Gui.Enabled, true, "the hub is showing after")
T.eq(henv.core.Loading.state().alive, false, "and the loader is gone")
T.eq(henv.core.Intro, nil, "the Intro tab is gone")
T.eq(henv.core.Loading.musicState().alive, true, "the music halo is ready")
local off = Runner.boot({ seconds = 6, files = { ["Atsuko Hub/settings.json"] = '{"loadScreen":false}' } })
T.eq(off.core.Loading, nil, "turning it off in Settings skips it")
T.eq(#off.errors, 0)
T.eq(off.hub.Gui.Enabled, true)
T.eq(henv.hub.Pages.settings.tabs[6], nil)
