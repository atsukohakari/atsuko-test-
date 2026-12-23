local Runner = loadmodule("Testing/mocks/boot_runner.lua")

local env = Runner.boot({ seconds = 3 })
T.ok(env.mainOk, "the hub starts: " .. tostring(env.mainErr))
local Spot = env.core.ctx.Spot

local calls, liked = {}, 130
Spot.connected = function() return true end
Spot.free = function() return false end
Spot.hasScope = function() return true end
Spot.call = function(method, path, body)
	calls[#calls + 1] = method .. " " .. path
	local off = tonumber(string.match(path, "offset=(%d+)")) or 0
	if string.find(path, "/me/tracks", 1, true) then
		local items = {}
		for k = off + 1, math.min(off + 50, liked) do
			items[#items + 1] = { track = { uri = "spotify:track:" .. k, name = "Song " .. k, duration_ms = 1000 } }
		end
		return 200, { items = items, next = off + 50 < liked and "more" or nil }
	end
	if string.find(path, "/me/playlists", 1, true) then
		local items = {}
		for k = off + 1, math.min(off + 50, 70) do
			items[#items + 1] = { id = "p" .. k, name = "List " .. k }
		end
		return 200, { items = items, next = off + 50 < 70 and "more" or nil }
	end
	if path == "/me/player/next" then return 204, nil end
	if method == "PUT" and path == "/me/player/play" then
		Spot.lastPlay = body
		return 204, nil
	end
	return 404, nil
end

T.section("spotify_more: lists go past 50 songs")
local got = Spot.fetchTracks("liked", nil)
T.eq(got and #got, 130, "all 130 liked songs show up")
T.eq(got and got[130].name, "Song 130", "right to the last one")
T.eq(got and got[51].uri, "spotify:track:51", "in order")
local pages = 0
for _, c in ipairs(calls) do
	if string.find(c, "/me/tracks", 1, true) then pages += 1 end
end
T.eq(pages, 3, "loaded 50 at a time")
Spot.fetchPlaylists()
env.run(0.5)
T.eq(#Spot.lists.playlists, 70, "more than 50 playlists show up too")

T.section("spotify_more: a long list still plays")
local uris = {}
for k = 1, 130 do
	uris[k] = "spotify:track:" .. k
end
Spot.playUris(uris, 120)
env.run(0.5)
local sent = Spot.lastPlay and env.core.ctx.jsonDecode(Spot.lastPlay)
T.ok(sent ~= nil and #sent.uris <= 100, "it sends a short batch Spotify takes")
T.eq(sent and sent.uris[1], "spotify:track:120", "starting at the song you tapped")

T.section("spotify_more: tap a song in the queue to jump to it")
calls = {}
Spot.jump(3)
env.run(2)
local skips = 0
for _, c in ipairs(calls) do
	if c == "POST /me/player/next" then skips += 1 end
end
T.eq(skips, 3, "the third song in the queue is three skips away")

T.section("spotify_more: one empty answer doesn't close the island")
do
	local Island = env.core.island
	local NP = env.core.ctx.NP
	local answer = { 200, { is_playing = true, progress_ms = 1000, item = { id = "t1", name = "Snowfall", duration_ms = 200000, artists = { { name = "Oneheart" } } } } }
	local base = Spot.call
	Spot.call = function(method, path, body)
		if method == "GET" and string.find(path, "/me/player?", 1, true) == 1 then
			return answer[1], answer[2]
		end
		return base(method, path, body)
	end
	Spot.cfg.refresh = "test"
	Spot.holdUntil = 0
	Spot.poll()
	env.run(0.5)
	T.eq(NP.hasTrack(), true, "a Spotify song is playing")
	Island.show()
	env.run(1.5)
	T.eq(Island.open, true, "tapping the island opens it")
	answer = { 200, { is_playing = true, progress_ms = 1200, item = nil } }
	Spot.poll()
	env.run(1)
	T.eq(Island.open, true, "Spotify saying nothing for a moment doesn't close it")
	T.eq(Spot.state and Spot.state.title, "Snowfall", "the song is kept")
	answer = { 204, nil }
	Spot.poll()
	env.run(0.2)
	T.eq(Spot.state and Spot.state.title, "Snowfall", "a 204 right after is still just a hiccup")
	answer = { 200, { is_playing = true, progress_ms = 1300, item = { id = "t1", name = "Snowfall", duration_ms = 200000 } } }
	Spot.poll()
	env.run(0.2)
	answer = { 204, nil }
	Spot.poll()
	Spot.poll()
	Spot.poll()
	env.run(1)
	T.eq(Spot.state, nil, "when it keeps saying nothing, the song really stopped")
	T.eq(Island.open, false, "and the island closes")
	Spot.call = base
	Spot.cfg.refresh = ""
end

T.section("spotify_more: timed lyrics follow the song and seek safely")
do
	local MP, NP = env.core.ctx.MP, env.core.ctx.NP
	local info, seek, lyrics, src = NP.info, NP.seek, Spot.lyrics, NP.src
	local song = { src = "spotify", has = true, key = "spot:test", state = { id = "test" }, pos = 0, len = 155, title = "Test" }
	local result = Spot.lyricsFrom({ syncedLyrics = "[00:02]First\n[00:12]Second\n[00:35]Third" })
	local target
	local tr = env.core.LyricsTr
	T.eq(tr.target(), "English", "English is automatic")
	local translate = tr.translate
	tr.translate = function() return { "Hello", "Second", "Third" }, "Japanese" end
	result.lines[1].text = "こんにちは"
	NP.src = "spotify"
	NP.info = function() return song end
	NP.seek = function(_, t) target = t end
	Spot.lyrics = function() return result end
	MP.renderLyrics()
	local ly = MP.ly
	T.eq(ly.cur, 0, "before the first line")
	T.eq(#ly.labels, 3)
	T.eq(ly.labels[2].Parent:FindFirstChild("Time"), nil, "no timestamp gutter")
	T.eq(ly.labels[2].TextXAlignment, Enum.TextXAlignment.Center)
	song.pos = 12
	MP.lyricsTick(true)
	T.eq(ly.cur, 2)
	T.eq(ly.labels[2].Parent.BackgroundTransparency, 0.82)
	local rows = ly.labels
	task.wait(0.2)
	MP.showLyrics(true)
	T.eq(ly.labels, rows, "translation updates the existing rows")
	T.eq(rows[1].Text, 'こんにちは\n<font size="14">(Hello)</font>')
	T.eq(rows[2].Text, "Second", "no duplicate translation")
	local shown, tween = MP.shown, env.core.ctx.UI.tween
	local scrolls = 0
	MP.shown = function(tab) return tab == 2 end
	env.core.ctx.UI.tween = function(o, t, props, ...)
		if o == MP.views[2] and props.CanvasPosition then scrolls += 1 end
		return tween(o, t, props, ...)
	end
	local id = ly.scrollId
	env.core.ctx.Bus.fire("panel", false)
	T.ok(ly.scrollId > id, "closing invalidates delayed scrolling")
	T.eq(ly.scrolling, false)
	MP.showLyrics(true)
	scrolls = 0
	task.wait(0.2)
	T.eq(scrolls, 1, "rapid close and reopen issues only one scroll")
	MP.shown, env.core.ctx.UI.tween = shown, tween
	T.eq(ly.labels, rows, "reopening keeps the list")
	T.eq(ly.cur, 2, "reopening follows the current line")
	ly.userUntil = os.clock() + 3
	song.pos = 36
	MP.lyricsTick(false)
	T.eq(ly.cur, 3, "still highlights during manual scrolling")
	T.ok(ly.userUntil > os.clock())
	ly.userUntil = os.clock() - 0.01
	MP.lyricsTick(false)
	T.eq(ly.userUntil, 0, "resumes on the same line")
	ly.labels[2].Parent.Activated:Fire()
	T.eq(target, 11.85)
	song = { has = true, key = "spot:other", len = 125 }
	ly.labels[1].Parent.Activated:Fire()
	T.eq(target, 11.85, "a stale row cannot seek another track")
	song = { src = "spotify", has = true, key = "spot:plain", state = { id = "plain" }, pos = 1, len = 155, title = "Plain" }
	tr.translate = translate
	song.len = 0
	result = Spot.lyricsFrom({ plainLyrics = "One\nTwo" })
	result.trSame, result.trTarget = true, "English"
	MP.renderLyrics()
	T.eq(ly.status, "plain")
	T.eq(ly.labels[1].Text, "One")
	T.eq(ly.labels[1].Parent.Name, "Lines", "untimed lyrics have no seek button")
	song.len = 100
	result.lines[1].text = "One & two"
	MP.showLyrics(true)
	T.eq(ly.status, "plain", "duration does not create timestamps")
	T.eq(result.lines[1].t, nil)
	T.eq(ly.labels[1].Parent.Name, "Lines")
	song.pos = 60
	MP.lyricsTick(false)
	T.eq(ly.cur, 0)
	T.eq(ly.labels[1].Text, "One & two")
	result = Spot.lyricsFrom({ syncedLyrics = "[00:05]One & two\n[00:09]Two" })
	result.trSame, result.trTarget = true, "English"
	MP.showLyrics(true)
	T.eq(ly.status, "synced")
	song.pos = 5
	MP.lyricsTick(false)
	T.eq(ly.labels[1].Text, "<u>One</u> &amp; two")
	song.pos = 8
	MP.lyricsTick(false)
	T.eq(ly.labels[1].Text, "One &amp; <u>two</u>")
	song.pos = result.lines[2].t
	MP.lyricsTick(false)
	T.eq(ly.cur, 2)
	T.eq(ly.labels[1].Text, "One & two")
	song.pos -= 0.6
	MP.lyricsTick(false)
	T.eq(ly.cur, 2, "small backward poll does not reverse a cue")
	song.pos = 6
	MP.lyricsTick(false)
	T.eq(ly.cur, 1, "backward seek follows playback")
	NP.info, NP.seek, Spot.lyrics, NP.src = info, seek, lyrics, src
end
