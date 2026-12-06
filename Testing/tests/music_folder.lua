local Runner = loadmodule("Testing/mocks/boot_runner.lua")

local MP3 = "ID3" .. string.rep("x", 600)
local env = Runner.boot({
	seconds = 4,
	files = {
		["Atsuko Hub/music/Cool Artist - Night Drive.mp3"] = MP3,
		["Atsuko Hub/music/plain song.mp3"] = MP3,
		["Atsuko Hub/music/old youtube.webm"] = "\26\69\223\163" .. string.rep("x", 600),
		["Atsuko Hub/player.json"] = '{"lib":[{"id":"w1","name":"Old webm","kind":"file","path":"Atsuko Hub/music/old youtube.webm"}]}',
	},
})
T.ok(env.mainOk, "the hub starts: " .. tostring(env.mainErr))
local core = env.core
local Player = core.ctx.Player

T.section("music_folder: your mp3 files show up by themselves")
T.eq(Player.byId.w1, nil, "the old webm song is gone from the library")
local drive, plain, webm
for _, t in ipairs(Player.lib) do
	if t.name == "Night Drive" then drive = t end
	if t.name == "plain song" then plain = t end
	if string.find(t.path or "", "webm", 1, true) then webm = t end
end
T.ok(drive ~= nil, "Artist - Title files get found without tapping scan")
T.eq(drive and drive.by, "Cool Artist", "with the artist split out")
T.ok(plain ~= nil, "plain names work too")
T.eq(webm, nil, "webm files are skipped")
T.eq(env.files["Atsuko Hub/music/old youtube.webm"] ~= nil, true, "but the webm file itself is left alone")

T.section("music_folder: deleted files leave the library")
env.files["Atsuko Hub/music/plain song.mp3"] = nil
local added, gone = Player.scan()
T.eq(added, 0, "nothing new")
T.eq(gone, 1, "the deleted one is dropped")
T.eq(Player.byId[plain.id], nil)
T.ok(Player.byId[drive.id] ~= nil, "the rest stay")

T.section("music_folder: youtube links say no")
local said
Player.download("https://www.youtube.com/watch?v=dQw4w9WgXcQ", "", function(ok, msg)
	said = { ok, msg }
end)
T.eq(said and said[1], false, "a youtube link is refused")
T.ok(said and string.find(said[2], "mp3", 1, true) ~= nil, "and asks for an mp3")

T.section("music_folder: presets, pitch and effects")
Player.play(drive)
env.run(0.5)
local s = Player.snd
T.ok(s ~= nil, "the song plays through a Sound")
T.ok(Player.fx.pitch ~= nil and Player.fx.chorus ~= nil and Player.fx.distort ~= nil, "the new effects are on the sound")
Player.preset("chipmunk")
T.eq(Player.cfg.pitch, 1.6, "chipmunk raises the pitch")
T.eq(Player.fx.pitch.Enabled, true)
T.eq(Player.presetNow(), "chipmunk")
Player.preset("underwater")
T.eq(Player.cfg.muffle, true, "underwater muffles")
T.eq(Player.cfg.pitch, 1, "and resets the pitch")
T.eq(Player.presetNow(), "underwater")
Player.setFx("tremolo", true)
T.eq(Player.presetNow(), nil, "changing an effect leaves the preset")
Player.preset("normal")
for _, k in ipairs(Player.FX) do
	T.eq(Player.cfg[k], false, "normal turns off " .. k)
end

T.section("music_folder: loop a part")
Player.state = "playing"
s.TimePosition = 10
T.eq(Player.markLoop("a"), true, "set the start")
s.TimePosition = 9
local ok, why = Player.markLoop("b")
T.eq(ok, false, "the end can't be before the start")
T.ok(why ~= nil)
s.TimePosition = 20
T.eq(Player.markLoop("b"), true, "set the end")
s.TimePosition = 21
env.run(0.2)
T.eq(s.TimePosition, 10, "past the end it jumps back to the start")
Player.clearLoop()
T.eq(Player.ab, nil, "clear stops the loop")

T.section("music_folder: sleep after this song")
Player.setSleep(-1)
Player.onEnded()
T.eq(Player.state, "stopped", "the music stops when the song ends")
T.eq(Player.sleepMins, 0, "and the timer turns off")

T.section("music_folder: the music page has no descriptions")
local before = #env.errors
env.hub.Panel.go("player")
env.run(1)
local notes = 0
for _, d in ipairs(env.hub.Pages.player.root:GetDescendants()) do
	if d.Name == "Note" then notes += 1 end
end
T.eq(notes, 0, "no notes on the music page")
for i = 2, 5 do
	env.hub.Panel.setTab(env.hub.Pages.player, i)
	env.run(0.4)
end
T.eq(#env.errors, before, "every tab opens clean: " .. table.concat(env.errors, " / "))
