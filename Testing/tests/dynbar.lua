local Bar = loadmodule("Hub/modules/dynbar.lua")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")

T.section("dynbar: what the bar shows")
T.eq(Bar.mode({}), "rest", "nothing on, it rests")
T.eq(Bar.mode({ song = "Snowfall", playing = true }), "music", "a song")
T.eq(Bar.mode({ scripts = { { name = "Ban Hammer" } } }), "script", "a script")
T.eq(Bar.mode({ song = "Snowfall", scripts = { { name = "Ban Hammer" } }, aiko = { state = "thinking" } }), "aiko", "Aiko comes first while she's busy")
T.eq(Bar.mode({ aiko = { state = "nonsense" } }), "rest", "an unknown Aiko state is ignored")
T.eq(Bar.mode({ song = "Snowfall", scripts = { { name = "x" } } }, 0, 0), "music", "a song and a script take turns")
T.eq(Bar.mode({ song = "Snowfall", scripts = { { name = "x" } } }, Bar.SWAP + 0.1, 0), "script")
T.eq(Bar.mode({ song = "Snowfall", scripts = { { name = "x" } } }, Bar.SWAP * 2 + 0.1, 0), "music")
T.eq(Bar.elapsed(134), "02:14")
T.eq(Bar.elapsed(3725), "1:02:05")
T.eq(Bar.elapsed(-5), "00:00")

T.section("dynbar: the real hub uses the new bar")
local env = Runner.boot({ seconds = 6 })
local hub, core = env.hub, env.core
local before = #env.errors
local Pill = core.ctx.Pill
local D = core.DynBar
T.ok(D ~= nil, "the bar module is loaded")
if D then
	env.run(1)
	local st = D.state()
	T.eq(st.mode, "rest", "it starts resting")
	T.eq(Pill.frame.Size.Y.Offset, Bar.REST_H, "small and quiet")
	T.eq(st.parts.title.Visible, false, "an empty black pill, like a phone")
	T.eq(st.parts.lens.Visible, true, "with the camera on the right")
	T.eq(Pill.frame.BackgroundColor3, D.BLACK, "pure black")
	T.eq(Pill.frame.BackgroundTransparency, 0, "and solid")
	T.eq(st.parts.stroke and st.parts.stroke.Transparency, 1, "with no outline")
	T.eq(st.size.X.Offset, Bar.REST_W, "the small idle size")
	T.eq(Pill.fps.Visible, false, "the old FPS chip is gone")
	T.eq(Pill.ping.Visible, false, "and the ping chip")
	T.eq(st.parts.bubble, nil, "no logo circle next to the bar")
	T.eq(Pill.logo.Visible, false, "and the hub picture is hidden")
	hub.Panel.closeAll()
	env.run(0.6)
	local opened = false
	local realShow = hub.Panel.show
	hub.Panel.show = function()
		opened = true
	end
	Pill.frame.Activated:Fire()
	hub.Panel.show = realShow
	T.eq(opened, true, "tapping the bar itself opens the hub")
	local mode, w, h = D.update({ song = "Unwelcome School", playing = true, scripts = {} })
	T.eq(mode, "music")
	T.eq(h, Bar.TALL_H, "taller with a song")
	T.eq(D.state().size.Y.Offset, Bar.TALL_H, "and it grows to that size")
	T.eq(w, Bar.MUSIC_W, "it stretches out sideways")
	T.eq(D.state().parts.title.Visible, false, "the song name waits for the big island")
	T.eq(D.state().parts.art.Visible, true, "the song's own picture sits on the left")
	T.eq(D.state().parts.art.Image, "", "a song with no cover keeps the picture empty")
	T.eq(D.state().parts.artNote and D.state().parts.artNote.Visible, true, "and shows a music note instead of the hub logo")
	D.update({ song = "Snowfall", playing = true, art = "rbxasset://cover.png", scripts = {} })
	T.eq(D.state().parts.art.Image, "rbxasset://cover.png", "a song with a cover shows its cover")
	T.eq(D.state().parts.artNote.Visible, false)
	T.eq(Pill.logo.Visible, false, "and the hub picture stays hidden")
	T.eq(D.state().parts.bars[1].Visible, true, "with bars on the right")
	T.ok(D.state().parts.bars[Bar.BARS].Position.X.Offset + 3 <= Bar.MUSIC_W - 10, "inside the pill")
	D.beat(0.1, 1)
	local h1 = D.state().parts.bars[2].Size.Y.Offset
	D.beat(0.37, 1)
	T.ok(D.state().parts.bars[2].Size.Y.Offset ~= h1 or D.state().parts.bars[1].Size.Y.Offset > 4, "the bars move")
	mode, w, h = D.update({ scripts = { { name = "Ban Hammer", path = "Scripts/Hat/BanHammer.lua", since = os.clock() - 134 } }, reanim = "FDless", now = os.clock() })
	T.eq(mode, "script")
	local P = D.state().parts
	T.eq(P.title.Text, "Ban Hammer")
	T.ok(string.find(P.sub.Text, "FDless", 1, true) ~= nil and string.find(P.sub.Text, "02:1", 1, true) ~= nil, "which reanimation and how long: " .. P.sub.Text)
	T.eq(P.stop.Visible, true, "with a stop button")
	local stoppedPath = nil
	local realStop = core.ctx.Runner.stop
	core.ctx.Runner.stop = function(path)
		stoppedPath = path
	end
	P.stop.Activated:Fire()
	core.ctx.Runner.stop = realStop
	T.eq(stoppedPath, "Scripts/Hat/BanHammer.lua", "and the button stops that script")
	T.ok(w <= Bar.MAX_W, "never too wide")
	mode = D.update({ aiko = { state = "thinking" } })
	T.eq(mode, "aiko")
	T.eq(D.state().parts.sub.Text, "thinking", "Aiko shows what she's doing")
	mode = D.update({ aiko = { state = "listening" } })
	T.eq(D.state().parts.sub.Text, "listening")
	mode = D.update({})
	T.eq(mode, "rest")
	T.eq(D.state().parts.stop.Visible, false, "the stop button goes away")
	Pill.frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	D.update({})
	T.eq(Pill.frame.BackgroundColor3, D.BLACK, "a theme change can't turn it grey")
	core.refreshBar()
	env.run(1)
	T.eq(D.state().mode, "rest", "the hub's own refresh works")
end
T.eq(#env.errors, before, "no errors: " .. table.concat(env.errors, " / "))
