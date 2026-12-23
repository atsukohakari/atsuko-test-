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
	if opts.design then
		ctx.S.uiDesign = opts.design
		ctx.Core.designOwner = function()
			return opts.owner ~= false
		end
	end
	local mod = loadmodule("Hub/modules/loading.lua")
	mod.SAME_INTRO = opts.ownIntro ~= true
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
T.eq(p.title.Text, Ld.TITLE, "the hub's name on top")
T.eq(p.title.TextTransparency, 0)
T.eq(p.sub.Text, "Downloading Available Files...", "it starts by downloading files")
T.eq(p.edge.Transparency, 0.86, "with a soft edge around the island")
T.eq(#p.segs, #Ld.STEPS, "a bar piece for each real step")
T.eq(p.caption.Text, "Step 1")
T.eq(p.gui.DisplayOrder, 2147483647)
T.ok(p.root.ZIndex > 1, "intro stays above the backdrop")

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

T.section("loading: it checks files without listing their names")
ctx.Net.get("https://raw.githubusercontent.com/x/y/main/Hub/modules/dynbar.lua?t=123")
T.eq(p.sub.Text, "Downloading Available Files...", "no file names flashing by")
T.eq(env.fetched[1], "https://raw.githubusercontent.com/x/y/main/Hub/modules/dynbar.lua?t=123", "and the file still loads")
ctx.Net.get("https://raw.githubusercontent.com/x/y/main/Hub/modules/dynbar.lua?t=456")
T.eq(Ld.state().n, 1, "the same file twice counts once")
T.eq(Ld.label("https://x/Hub/stickers/bell.png"), "bell.png")
T.eq(Ld.label("https://x/Scripts/Hat/FE%20Btools.lua?t=1"), "FE Btools")
for i = 1, 9 do
	ctx.Net.get("https://x/Hub/modules/m" .. i .. ".lua")
end
T.eq(Ld.state().n, 10)
T.eq(p.caption.Text, "Step 1", "downloads do not add counts")

T.section("loading: the five steps the owner asked for")
local wantSteps = { "Downloading Available Files...", "Checking Files...", "Loading...", "Still loading...", "Done!" }
T.eq(#Ld.STEPS, 5)
for i, text in ipairs(wantSteps) do
	T.eq(Ld.STEPS[i].text, text, "step " .. i)
end
T.eq(Ld.DONE, "Done!")
T.eq(Ld.stepOf("gui"), 4, "building the hub is the Still loading step")
T.eq(Ld.stepOf("repo"), 4, "and so are your scripts")
T.eq(Ld.stepOf("done"), nil, "Done! only comes at the end")

T.section("loading: it follows the hub's real steps")
T.eq(Ld.stage("reanim"), true)
T.eq(p.caption.Text, "", "step two clears the caption")
T.eq(p.sub.Text, "Checking Files...")
T.eq(Ld.state().step, 2)
T.eq(Ld.stage("reanim"), false, "the same step never repeats")
T.eq(Ld.stage("hook:chat"), true, "a detail step counts as its group")
T.eq(p.sub.Text, "Loading...")
T.eq(Ld.stage("pack:Fun"), false, "and doesn't repeat the line")
T.eq(Ld.stage("files"), false, "it never goes backwards")
T.eq(Ld.stage("nonsense"), false, "unknown steps are ignored")
T.eq(Ld.state().step, 3)
T.eq(p.caption.Text, "")
for _ = 1, 90 do
	Ld.step(1 / 30)
end
local sh = Ld.state().shown
T.ok(sh > 2 / #Ld.STEPS, "the bar is past the first two steps: " .. sh)
T.ok(sh < 3 / #Ld.STEPS, "but stays inside the step it's on: " .. sh)
T.eq(p.segs[1].fill.Size.X.Scale, 1, "finished steps are full")
T.eq(p.segs[2].fill.Size.X.Scale, 1)
T.ok(p.segs[3].fill.Size.X.Scale > 0 and p.segs[3].fill.Size.X.Scale < 1, "the current step fills up")
T.eq(p.segs[5].fill.Size.X.Scale, 0, "later steps wait")
T.eq(p.pct.Text, math.floor(Ld.state().shown * 100 + 0.5) .. "%")

T.eq(Ld.stage("gui"), true)
T.eq(p.caption.Text, "")
T.section("loading: Loaded! then it flies to the island")
local said = {}
Ld.finish(function()
	said[#said + 1] = "welcome"
end)
T.eq(p.title.Text, Ld.DONE)
T.eq(Ld.state().step, 5, "the last step is Done!")
T.eq(p.pct.Text, "100%")
T.ok(string.find(p.sub.Text, "^Loaded in %d+%.%ds$") ~= nil, "it says how long it took: " .. p.sub.Text)
T.eq(p.caption.Text, "", "no file summary on completion")
T.eq(ctx.Net.get, env.realGet, "the download watcher is removed")
T.eq(env.files["Atsuko Hub/cache/loading.txt"], "10", "it remembers how many files there were")
env.advance(Ld.HOLD + 0.1)
T.eq(Ld.state().moving, true, "it moves after a moment")
ctx.Pill.frame.AbsolutePosition = Vector2.new(432, 51)
ctx.Pill.frame.AbsoluteSize = Vector2.new(216, 36)
p.root.AbsolutePosition = Vector2.new(8, 4)
env.advance(Ld.MOVE + 0.1)
local pf = ctx.Pill.frame
local px = Ld.state().scale
local function near(a, b, what)
	T.ok(math.abs(a * px - b) < 0.001, (what or "") .. " " .. tostring(a * px) .. " vs " .. tostring(b))
end
near(p.island.Position.X.Offset, 532, "uses final bar position relative to loading root")
near(p.island.Position.Y.Offset, 65)
near(p.island.Size.X.Offset, 216, "and the same size")
near(p.island.Size.Y.Offset, 36)
near(p.corner.CornerRadius.Offset, 18)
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
local off = Runner.boot({ seconds = 6, files = { ["Atsuko Hub/settings.json"] = '{"loadScreen":false}' } })
T.eq(off.core.Loading, nil, "turning it off in Settings skips it")
T.eq(#off.errors, 0)
T.eq(off.hub.Gui.Enabled, true)
T.eq(henv.hub.Pages.settings.tabs[6], nil)

T.section("loading: for now every UI design uses the original intro")
do
	for _, id in ipairs({ "original", "pocket", "strip", "drawers", "island", "shade", "radial", "tiles", "deck", "carousel", "pause" }) do
		local e, L2 = boot({ design = id })
		T.eq(L2.state().look, "original", id .. " shows the original intro")
		local q = L2.parts()
		T.eq(q.island.AnchorPoint.X, 0.5, id .. " starts in the middle")
		L2.destroy()
	end
end

T.section("loading: the own intros are still there for later")
do
	local e, L2, c2 = boot({ design = "pocket", owner = false, ownIntro = true })
	T.eq(L2.state().look, "original", "someone without the owner key always gets the normal intro")
	L2.destroy()
	e, L2, c2 = boot({ design = "nope", ownIntro = true })
	T.eq(L2.state().look, "original", "an unknown design uses the normal intro")
	L2.destroy()

	e, L2, c2 = boot({ design = "pocket", ownIntro = true })
	local q = L2.parts()
	T.eq(L2.state().look, "pocket")
	T.eq(q.island.AnchorPoint.X, 0, "Pocket: a small window in the bottom left corner")
	T.eq(q.island.AnchorPoint.Y, 1)
	T.eq(q.island.Position.Y.Scale, 1)
	T.ok(q.island.Position.Y.Offset > -L2.EDGE_GAP, "it starts a little low")
	T.eq(q.halo.Visible, false, "no halo on the pocket intro")
	e.advance(1.2)
	T.eq(q.island.Position.Y.Offset, -L2.EDGE_GAP, "and rises into place")
	T.eq(q.title.TextTransparency, 0, "then its text fades in")
	L2.finish(function() end)
	T.eq(q.title.Text, L2.DONE)
	e.advance(L2.HOLD + L2.MOVE + 0.2)
	T.eq(q.island.Size.X.Offset, L2.DOT, "it shrinks into the dot you tap to open Pocket")
	T.eq(q.corner.CornerRadius.Offset, L2.DOT / 2)
	e.advance(0.5)
	T.eq(L2.state().alive, false)
	T.eq(c2.HUB.gui.Enabled, true, "the hub shows again")

	e, L2, c2 = boot({ design = "strip", ownIntro = true })
	q = L2.parts()
	T.eq(L2.state().look, "strip")
	T.eq(q.island.AnchorPoint.X, 0, "Strip: it starts as a thin bar on the left")
	T.eq(q.island.Size.X.Offset, L2.STRIP_W)
	e.advance(1.2)
	T.eq(q.island.Size.X.Offset, L2.W, "and unfolds to the right")
	L2.finish(function() end)
	e.advance(L2.HOLD + L2.MOVE + 0.2)
	T.eq(q.island.Size.X.Offset, L2.STRIP_W, "it folds back into the bar")
	e.advance(0.5)
	T.eq(L2.state().alive, false)

	e, L2, c2 = boot({ design = "drawers", ownIntro = true })
	q = L2.parts()
	T.eq(L2.state().look, "drawers")
	T.eq(q.island.Size.Y.Scale, 1, "Drawers: a full height drawer")
	T.ok(q.island.Position.X.Offset < -L2.W, "waiting off the left edge")
	e.advance(1.2)
	T.eq(q.island.Position.X.Offset, -L2.DRAWER_PAD, "it slides in from the left")
	T.eq(q.island.Size.Y.Scale, 1)
	L2.finish(function() end)
	e.advance(0.4)
	T.eq(q.island.Size.Y.Scale, 1, "Done! keeps it a drawer")
	e.advance(L2.HOLD + L2.MOVE)
	T.ok(q.island.Position.X.Offset < -L2.W, "then it slides back out")
	e.advance(0.5)
	T.eq(L2.state().alive, false)
end

T.section("loading: the other designs have their own intros too")
do
	local function look(id)
		local e, L2 = boot({ design = id, ownIntro = true })
		return e, L2, L2.parts()
	end
	local e, L2, q = look("island")
	T.eq(q.island.Size.X.Offset, L2.SMALL_W, "Island: it starts as the island")
	e.advance(1.2)
	T.eq(q.island.Size.Y.Offset, L2.H, "and drops open under it")
	L2.finish(function() end)
	e.advance(L2.HOLD + L2.MOVE + 0.6)
	T.eq(q.island.Size.X.Offset, L2.SMALL_W, "then goes back into the island")
	L2.destroy()
	e, L2, q = look("shade")
	T.eq(q.island.Size.X.Scale, 1, "Shade: as wide as the screen")
	T.ok(q.island.Position.Y.Offset < -L2.H, "waiting above the top")
	e.advance(1.2)
	T.eq(q.island.Position.Y.Offset, -L2.ROUND, "it pulls down")
	L2.finish(function() end)
	e.advance(L2.HOLD + L2.MOVE + 0.6)
	T.ok(q.island.Position.Y.Offset < -L2.H, "and goes back up")
	L2.destroy()
	e, L2, q = look("radial")
	T.eq(q.island.AnchorPoint.X, 1, "Radial: bottom right, where its orb is")
	L2.finish(function() end)
	e.advance(L2.HOLD + L2.MOVE + 0.6)
	T.eq(q.island.Size.X.Offset, 52, "it shrinks into the orb")
	L2.destroy()
	e, L2, q = look("tiles")
	T.eq(q.island.AnchorPoint.X, 0, "Tiles: top left, where its grid button is")
	T.eq(q.island.AnchorPoint.Y, 0)
	L2.destroy()
	e, L2, q = look("deck")
	T.eq(q.island.Rotation, 10, "Deck: it comes in tilted, like a dealt card")
	e.advance(1.2)
	T.eq(q.island.Rotation, 0)
	L2.destroy()
	e, L2, q = look("carousel")
	T.eq(q.island.AnchorPoint.Y, 1, "Carousel: it rises from the bottom")
	T.eq(q.island.Position.X.Scale, 0.5)
	L2.destroy()
	e, L2, q = look("pause")
	T.eq(q.island.AnchorPoint.Y, 0.5, "Pause: it slides in on the left")
	L2.finish(function() end)
	e.advance(L2.HOLD + L2.MOVE + 0.6)
	T.eq(q.card.BackgroundTransparency, 1, "and fades away")
	L2.destroy()
end

T.section("loading: on a phone the intros come from the phone buttons")
do
	local function look(id)
		local e, L2 = boot({ design = id, ownIntro = true })
		L2.destroy()
		e.ctx.Core.mobile = function()
			return true
		end
		local mod = loadmodule("Hub/modules/loading.lua")
		mod.init(e.ctx)
		return e, mod, mod.parts()
	end
	local e, L2, q = look("pocket")
	T.eq(L2.phone(), true)
	T.eq(L2.cornerOf("pocket"), "rmid", "Pocket comes from its button on the right")
	T.eq(q.island.AnchorPoint.X, 1)
	T.eq(q.island.Position.Y.Scale, 0.34)
	L2.finish(function() end)
	e.advance(L2.HOLD + L2.MOVE + 0.6)
	T.eq(q.island.Size.X.Offset, 56, "and shrinks into the phone button")
	L2.destroy()
	e, L2, q = look("deck")
	T.eq(q.island.Position.Y.Scale, 0.34, "Deck is dealt in from the right side")
	L2.destroy()
	e, L2, q = look("strip")
	T.eq(q.island.Position.Y.Scale, 0.36, "Strip unfolds from the sliver")
	L2.destroy()
	e, L2, q = look("pause")
	T.eq(L2.cornerOf("pause"), "tbar", "Pause drops from beside Roblox's buttons")
	L2.destroy()
end
