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
