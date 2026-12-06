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
