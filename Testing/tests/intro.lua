local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local PNG = "\137PNG\r\n\26\n" .. string.rep("x", 40)
local OWNER = 10959525032

local function boot(opts)
	opts = opts or {}
	local env = Mock.install(opts)
	local ctx = env.ctx
	env.files = opts.files or {}
	env.notes = {}
	env.opened = {}
	env.win = false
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
	ctx.jsonEncode = jsonencode
	ctx.jsonDecode = jsondecode
	ctx.Core.LOCAL_DIR = "Atsuko Hub"
	ctx.Core.OWNER_ID = OWNER
	ctx.Core.mods = { dynbar = {}, sticker = {} }
	ctx.Core.fileSource = function()
		return PNG
	end
	ctx.Net = { get = function()
		return true, "body"
	end }
	ctx.HUB = { gui = Instance.new("ScreenGui") }
	ctx.LP = { UserId = opts.user or OWNER, DisplayName = "Atsuko" }
	ctx.GENV = {}
	ctx.notify = function(title, text)
		env.notes[#env.notes + 1] = title .. ": " .. tostring(text)
	end
	ctx.copyText = function(text)
		env.copied = text
	end
	ctx.section = function() end
	local api
	ctx.Core.Align = {
		cur = 1,
		open = function()
			api = ctx.GENV.AtsukoAlign
			env.opened[#env.opened + 1] = api
			env.win = true
			api.focus(ctx.Core.Align.cur)
		end,
	}
	ctx.Win = {
		isOpen = function()
			return env.win
		end,
		close = function()
			env.win = false
			if api then
				api.open = false
			end
			ctx.Bus.fire("align")
		end,
	}
	ctx.Panel = {
		buildTabs = function()
			env.built = (env.built or 0) + 1
		end,
		setTab = function(pg, i)
			pg.tab = i
		end,
	}
	ctx.Ctl = {
		choice = function(v, o, title, options, get, set)
			env.choice = { options = options, get = get, set = set, render = function() end }
			return env.choice
		end,
		buttons = function(v, o, list)
			env.buttons = list
			return {}
		end,
		note = function(v, o, text)
			env.note = text
		end,
	}
	local Ld = loadmodule("Hub/modules/loading.lua")
	Ld.init(ctx)
	Ld.finish()
	env.advance(2)
	ctx.Core.Loading = Ld
	local views = {}
	for i = 1, 7 do
		views[i] = Instance.new("ScrollingFrame")
	end
	ctx.page = { tabs = { "General", "Themes", "AI", "Commands", "About" }, views = views, frame = Instance.new("Frame"), tab = 1 }
	local mod = loadmodule("Hub/modules/intro.lua")
	mod.init(ctx)
	return env, mod, ctx, Ld
end

T.section("intro: a tab only Atsuko sees")
local env, In, ctx, Ld = boot()
T.eq(ctx.page.tabs[6], "Intro", "it is the last Settings tab")
T.ok((env.built or 0) > 0, "the tabs are drawn again")
T.eq(In.parts().view, ctx.page.views[6])
T.eq(env.note, "Only you can see this tab for now")

T.section("intro: a preview of the loading island and its halo")
local p = In.parts().preview
T.eq(p.title.Text, "Loading.. Please wait!")
T.eq(p.island.Size.X.Offset, Ld.W, "the island like the real one")
env.advance(0.2)
T.eq(Ld.rigOf(p.halo).layers[1].vp.ImageColor3, Ld.TINT.halo, "the mint halo from the model")
T.eq(p.halo.Visible, true)
In.parts().view.Visible = true
In.step(0)
T.eq(p.halo.Position.X.Offset, Ld.HALO_X + Ld.DEFAULT[1] * Ld.UNIT, "your alignment is the default")
T.eq(env.choice, nil, "no halo picker, there is only one")

T.section("intro: Align opens the Alignment window for the halo")
local names = {}
for _, b in ipairs(env.buttons) do
	names[#names + 1] = b[2]
end
T.eq(table.concat(names, ","), "Align,Play,Copy")
ctx.GENV.AtsukoAlign = "script api"
env.buttons[1][3]()
local api = env.opened[1]
T.ok(type(api) == "table", "the window opens")
T.eq(ctx.GENV.AtsukoAlign, api, "with the halo in it")
T.eq(api.alive(), true)
T.eq(api.tabs[1], "Halo")
T.eq(#api.tabs, 1, "just the one")
T.eq(api.rows, nil, "every Move and Turn row shows, like the Alignment window")
T.eq(api.optList[1][2], "Size", "and a size")
T.eq(api.get(1)[5], 30, "it starts at your alignment")
api.put(1, { 0, 0, 0, 0, 0, 0 })
api.set(1, 1, 2)
api.set(1, 2, 1)
api.set(1, 6, 15)
api.setOpt("size", 46)
In.step(0)
T.eq(p.halo.Position.X.Offset, Ld.HALO_X + 20, "it moves right")
T.eq(p.halo.Position.Y.Offset, Ld.HALO_Y - 10 - 23, "and up")
local bar = Ld.rigOf(p.halo).parts[1].part
T.ok(math.abs(bar.CFrame.RightVector.Y - math.sin(math.rad(15))) < 1e-6, "and turns")
api.set(1, 6, 0)
api.set(1, 4, 60)
In.step(0)
T.ok(math.abs(bar.CFrame.UpVector.Y - 0.5) < 1e-6, "Turn X tips it in 3D")
api.set(1, 4, 0)
api.set(1, 3, -1)
In.step(0)
T.eq(p.halo.ZIndex, 0, "Move Z can put it behind the island")
api.set(1, 3, 0)
api.set(1, 6, 15)
In.step(0)
T.ok(math.abs(p.halo.Size.X.Offset - 46 * Ld.ROOM) < 1e-6, "and grows")
T.eq(api.opts().size, 46)
api.setOpt("size", 999)
T.eq(api.opts().size, 46, "only the sizes it offers")
T.eq(api.dirty, true)
local ok = api.save()
T.eq(ok, true, "Save works")
local saved = jsondecode(env.files["Atsuko Hub/intro.json"])
T.eq(saved.halo.size, 46, "and goes to your folder")
T.eq(saved.halo.v[1], 2)
T.eq(Ld.readSpots().halo.v[6], 15, "the loading screen reads it")
api.focus(2)
T.eq(In.state().cur, 1, "there is no second halo")
api.reset(1)
T.eq(api.get(1)[1], Ld.DEFAULT[1], "Reset goes back to your alignment")
T.eq(api.get(1)[4], Ld.DEFAULT[4])
T.eq(api.opts().size, Ld.HALO)
api.load()
T.eq(api.get(1)[1], 2, "Load brings back what you saved")
ctx.Win.close("align")
T.eq(In.state().aligning, false, "closing the window ends it")
T.eq(ctx.GENV.AtsukoAlign, "script api", "and gives the window back to your script")

T.section("intro: Copy and Play")
local text = env.buttons[3][3]()
T.eq(text, "Halo: move 2, 1, 0 / turn 0, 0, 15 / size 46", "Copy gives the halo")
T.eq(env.copied, text)
api.focus(1)
T.eq(env.buttons[2][3](), true, "Play starts the intro")
T.eq(Ld.state().demo, true)
T.eq(Ld.state().halo, "halo", "with the halo you are lining up")
T.eq(Ld.state().spot.size, 46)
env.advance(8)
T.eq(Ld.state().alive, false)
T.eq(env.notes[#env.notes], "Welcome Atsuko: Thank you for using my script! <3", "and ends with the welcome")

T.section("intro: it cleans up")
In.destroy()
T.eq(ctx.page.tabs[6], nil, "the tab goes away")

T.section("intro: nobody else gets it")
local _, In2, ctx2 = boot({ user = 1 })
T.eq(ctx2.page.tabs[6], nil)
T.eq(In2.state().alive, false)
