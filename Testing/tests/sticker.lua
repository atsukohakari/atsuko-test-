local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local PNG = "\137PNG\r\n\26\n" .. string.rep("x", 40)

local function boot(opts)
	opts = opts or {}
	local env = Mock.install(opts)
	local ctx = env.ctx
	env.files = opts.files or {}
	env.downloads = {}
	env.notes = {}
	env.hold = false
	ctx.HAS_FS = true
	ctx.FS = {
		read = function(p)
			return env.files[p]
		end,
		write = function(p, d)
			env.files[p] = d
			return true
		end,
		folder = function() end,
	}
	ctx.X = { getcustomasset = function(p)
		return "asset://" .. p
	end }
	ctx.Core.LOCAL_DIR = "Atsuko Hub"
	ctx.Core.fileSource = function(rel)
		env.downloads[#env.downloads + 1] = rel
		return PNG
	end
	ctx.Core.DynBar = { held = function()
		return env.hold
	end }
	ctx.notify = function(title, text)
		env.notes[#env.notes + 1] = text
	end
	ctx.HUB = { hidden = false }
	for k, v in pairs(opts.S or {}) do
		ctx.S[k] = v
	end
	local mod = loadmodule("Hub/modules/sticker.lua")
	mod.init(ctx)
	mod.step(0)
	return env, mod, ctx
end

T.section("sticker: a round bubble sits next to the island")
local env, St, ctx = boot({ S = { animations = false } })
local b = St.parts().bubble
T.eq(St.state().shown, true, "it shows on its own")
T.eq(b.Visible, true)
T.eq(b.Size.X.Offset, 26, "as tall as the island")
T.eq(b.Size.Y.Offset, 26, "and round")
T.eq(St.parts().corner.CornerRadius.Offset, 13)
T.eq(b.Position.X.Offset, 640 + 75 + St.GAP, "just to the right of it")
T.eq(b.Position.Y.Offset, 10, "on the same line")
T.eq(b.BackgroundColor3, Color3.new(0, 0, 0), "black like the island")
T.eq(env.downloads[1], "Hub/stickers/bell.png", "the default sticker is downloaded once")
T.eq(env.files["Atsuko Hub/cache/sticker_bell.png"], PNG, "and kept for next time")
local lab = St.parts().labels[1]
T.eq(lab.Image, "asset://Atsuko Hub/cache/sticker_bell.png")
T.eq(lab.ImageRectSize.X, 240, "one frame at a time")
T.eq(lab.ImageRectSize.Y, 240)

T.section("sticker: it moves like a gif")
St.step(5 / 25 + 0.001)
T.eq(St.state().frame, 5)
T.eq(lab.ImageRectOffset.X, 240, "frame 6 is on the second row")
T.eq(lab.ImageRectOffset.Y, 240)
St.step(7 / 25)
T.eq(St.state().frame, 0, "and loops back")

T.section("sticker: a tap opens it like the music island")
b.Activated:Fire()
T.eq(St.state().open, true)
T.eq(St.parts().catcher.Visible, true, "a tap outside closes it")
T.eq(b.ZIndex, St.Z_OPEN)
env.advance(0.6)
local cw, ch = St.cardSize(1)
T.eq(b.Size.X.Offset, cw, "a square sticker opens square")
T.eq(b.Size.Y.Offset, ch)
T.eq(b.Position.X.Offset, 640 + 75 + St.GAP, "it grows out from the bubble")
T.eq(St.parts().corner.CornerRadius.Offset, St.ROUND)
St.parts().catcher.Activated:Fire()
env.advance(0.5)
T.eq(St.state().open, false)
T.eq(b.Size.X.Offset, 26, "back to a bubble")
T.eq(St.parts().corner.CornerRadius.Offset, 13)

T.section("sticker: one island at a time")
b.Activated:Fire()
env.advance(0.6)
ctx.Pill.frame.Activated:Fire()
T.eq(St.state().open, false, "tapping the island closes it")
env.advance(0.5)
b.Activated:Fire()
env.advance(0.6)
env.hold = true
St.step(0.016)
T.eq(St.state().open, false, "a notification or the music island closes it")
T.eq(St.state().shown, false, "and hides the bubble")
env.advance(0.5)
T.eq(b.Visible, false)
env.hold = false
St.step(0.016)
T.eq(b.Visible, true, "it comes back after")
T.eq(b.Size.X.Offset, 26)
ctx.Pill.frame.Visible = false
St.step(0.016)
env.advance(0.5)
T.eq(b.Visible, false, "no top bar, no bubble")
ctx.Pill.frame.Visible = true
ctx.S.stickerOn = false
St.step(0.016)
env.advance(0.5)
T.eq(b.Visible, false, "it can be turned off")
ctx.S.stickerOn = true
St.step(0.016)
T.eq(b.Visible, true)

T.section("sticker: on the right side it sits on the left")
ctx.Pill.frame.AnchorPoint = Vector2.new(1, 0)
ctx.Pill.frame.Position = UDim2.new(1, -12, 0, 6)
St.step(0.016)
T.eq(b.Position.X.Offset, 1280 - 12 - 150 - St.GAP, "next to it, inside the screen")
T.eq(b.AnchorPoint.X, 1, "and opens toward the middle")

T.section("sticker: it floats and glides on the outside")
do
	local fenv, fSt, fctx = boot({ S = { animations = true } })
	local fb = fSt.parts().bubble
	local fbase = 640 + 75 + fSt.GAP
	fSt.step(0.016)
	local p1 = fb.Position
	fSt.step(0.25)
	local p2 = fb.Position
	T.ok(p1.X.Offset ~= p2.X.Offset or p1.Y.Offset ~= p2.Y.Offset, "it keeps gently moving on its own")
	T.ok(math.abs(p1.X.Offset - fbase) <= fSt.FLOAT + 0.5, "while staying right beside the island")
	fctx.Pill.frame.Position = UDim2.new(0, 200, 0, 6)
	fSt.step(0.016)
	local mid = fb.Position.X.Offset
	fSt.step(5)
	local done = fb.Position.X.Offset
	T.ok(math.abs(done - mid) > 20, "and glides over when the island moves instead of snapping")
end

T.section("sticker: other stickers and their shapes")
env, St, ctx = boot({ S = { sticker = "giggle" } })
T.eq(#St.parts().labels, 2, "a long one comes in two sheets")
St.step(16 / 12 + 0.001)
T.eq(St.state().sheet, 2, "it moves on to the second sheet")
T.eq(St.parts().labels[1].Visible, false)
T.eq(St.parts().labels[2].Visible, true)
local gw, gh = St.cardSize(248 / 236)
T.ok(gw > gh, "a wider sticker opens wider")
local vw, vh = St.cardSize(16 / 9)
T.eq(vw, 252)
T.eq(vh, 147)
local pw, ph = St.cardSize(9 / 16)
T.eq(pw, 136, "a tall one opens tall")
T.eq(ph, 232)

T.section("sticker: your own")
T.eq(St.parse("123456789").image, "rbxassetid://123456789", "an image ID")
T.eq(St.parse("dance.mp4").path, "Atsuko Hub/stickers/dance.mp4", "a video in the stickers folder")
T.eq(St.parse("Atsuko Hub/stickers/cat.png").path, "Atsuko Hub/stickers/cat.png")
local nope, why = St.parse("cat.gif")
T.eq(nope, nil)
T.ok(string.find(why, "MP4", 1, true) ~= nil, "a gif says to save it as a video")
T.eq((St.parse("../secret.png")), nil, "no going outside the folder")
env, St, ctx = boot({ S = { sticker = "own", stickerOwn = "dance.mp4" }, files = { ["Atsuko Hub/stickers/dance.mp4"] = "video" } })
local vf = St.parts().media[1]
T.eq(vf.ClassName, "VideoFrame", "a video file plays as a moving sticker")
T.eq(vf.Video, "asset://Atsuko Hub/stickers/dance.mp4")
T.eq(vf.Looped, true)
T.eq(vf.Volume, 0, "with no sound")
T.eq(St.state().shown, true)
ctx.S.stickerOwn = "gone.png"
St.reload()
St.step(0.016)
T.ok(string.find(env.notes[1] or "", "Atsuko Hub/stickers", 1, true) ~= nil, "a missing file says where to put it")
T.eq(St.state().shown, false)

T.section("sticker: settings")
local rows = {}
local function row()
	return Instance.new("Frame")
end
env, St, ctx = boot()
ctx.Ctl = {
	toggle = function(v, o, title, _, get, set)
		rows[title] = { get = get, set = set, row = row() }
		return rows[title]
	end,
	input = function(v, o, title, ph, get, set)
		rows[title] = { ph = ph, get = get, set = set, row = row(), render = function() end }
		return rows[title]
	end,
}
ctx.saveSettings = function() end
ctx.T.tabSel, ctx.T.card2 = "tabSel", "card2"
local made = St.settings(Instance.new("Frame"), 39)
local cells = {}
for _, c in ipairs(made.choice.cells) do
	cells[#cells + 1] = c.btn
end
T.eq(#cells, 9, "eight stickers and your own")
for i = 1, 8 do
	T.eq(cells[i].Text, tostring(i), "sticker " .. i .. " is just a number")
end
T.eq(cells[9].Text, "Your own")
T.eq(cells[1].BackgroundColor3, ctx.T.tabSel, "the first one is picked")
T.eq(cells[5].Position.Y.Offset, 0, "five on the first line")
T.eq(cells[6].Position.Y.Offset, St.CELL + 6, "the rest on the second")
T.eq(cells[9].Size.X.Scale, 2 / 5, "your own is wider")
local own = rows["Your own sticker"]
T.eq(own.row.Visible, false, "the file box only shows for your own")
cells[2].Activated:Fire()
St.step(0.016)
env.advance(0.3)
T.eq(cells[2].BackgroundColor3, ctx.T.tabSel, "a tap picks it")
T.eq(cells[1].BackgroundColor3, ctx.T.card2)
T.eq(ctx.S.sticker, "typing")
T.eq(St.state().media.def.id, "typing")
cells[8].Activated:Fire()
St.step(0.016)
T.eq(St.state().media.def.id, "s8", "the new ones work too")
T.eq(St.state().media.def.sheets[1], "sticker8.png")
own.set("123456789")
T.eq(ctx.S.sticker, "own", "typing your own picks it")
T.eq(own.row.Visible, true)
St.step(0.016)
T.eq(St.state().media.image, "rbxassetid://123456789")
rows["Sticker next to the island"].set(false)
T.eq(ctx.S.stickerOn, false)

T.section("sticker: the real hub loads it")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local henv = Runner.boot({ seconds = 4 })
T.ok(henv.core.Sticker ~= nil, "the sticker module is loaded")
T.eq(#henv.errors, 0, "with no errors")
