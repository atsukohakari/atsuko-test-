local Mod = loadmodule("Hub/modules/importly.lua")

local KEY = "imp_" .. string.rep("k", 28)

local function fakeNet(script)
	local net = { calls = {}, waits = 0, alive = nil }
	function net.request(method, url, headers, body)
		net.calls[#net.calls + 1] = { method = method, url = url, headers = headers, body = body }
		local reply = script(method, url, #net.calls)
		return reply[1], reply[2] or ""
	end
	net.encode = jsonencode
	net.decode = function(raw)
		local ok, d = pcall(jsondecode, raw)
		return ok and d or nil
	end
	net.urlEncode = function(s)
		return (string.gsub(s, "[^%w%-_%.~]", function(c)
			return string.format("%%%02X", string.byte(c))
		end))
	end
	function net.wait()
		net.waits += 1
	end
	return net
end

local QUEUED = jsonencode({ success = true, data = { jobId = "job-1", status = "queued" } })
local RUNNING = jsonencode({ success = true, data = { jobId = "job-1", status = "running" } })
local DONE = jsonencode({ success = true, data = { jobId = "job-1", status = "completed", result = { mediaUrl = "https://files.importly.io/a/b.mp3?X-Amz-Expires=604800", title = "Night Drive", duration = 207, costInDollars = 0.01 } } })

T.section("importly: the key")
T.eq(Mod.keyProblem(""), "Add your Importly key first")
T.eq(Mod.keyProblem(nil), "Add your Importly key first")
T.eq(Mod.keyProblem("short"), "That doesn't look like an Importly key")
T.eq(Mod.keyProblem("has a space in it somewhere ok"), "That doesn't look like an Importly key")
T.eq(Mod.keyProblem(KEY), nil)
T.eq(Mod.headers(KEY).Authorization, "Bearer " .. KEY, "the key goes in the Authorization header")

T.section("importly: it asks for an mp3 only")
local body = Mod.body("https://www.youtube.com/watch?v=abc")
T.eq(body.url, "https://www.youtube.com/watch?v=abc")
T.eq(body.includeVideo, false, "no video, just the sound")
T.eq(body.audioFormat, "mp3")
T.eq(body.audioQuality, "medium")
T.ok(body.maxCostDollars > 0 and body.maxCostDollars <= 0.25, "a song can never cost much")

T.section("importly: a song goes through")
local steps = {}
local net = fakeNet(function(method, url, n)
	if method == "POST" then
		return { 200, QUEUED }
	end
	if n == 2 then
		return { 200, RUNNING }
	end
	return { 200, DONE }
end)
local res, err = Mod.run(net, KEY, "https://www.youtube.com/watch?v=abc", function(state, id, secs)
	steps[#steps + 1] = state
end)
T.eq(err, nil)
T.eq(res.mediaUrl, "https://files.importly.io/a/b.mp3?X-Amz-Expires=604800", "it hands back the mp3 link")
T.eq(res.title, "Night Drive")
T.eq(res.duration, 207)
T.eq(res.cost, 0.01)
T.eq(net.calls[1].method, "POST")
T.eq(net.calls[1].url, "https://api.importly.io/import")
T.eq(jsondecode(net.calls[1].body).includeVideo, false)
T.eq(net.calls[2].url, "https://api.importly.io/import/status?id=job-1", "then it checks the job")
T.eq(net.waits, 2, "waiting between checks")
T.eq(table.concat(steps, ","), "queued,running", "it reports how far along it is")
for _, c in ipairs(net.calls) do
	T.eq(string.find(c.url, KEY, 1, true), nil, "the key is never in a link")
	T.eq(c.headers.Authorization, "Bearer " .. KEY)
end

T.section("importly: problems in plain words")
local function failWith(code, payload)
	local n2 = fakeNet(function()
		return { code, jsonencode(payload) }
	end)
	local r, e = Mod.run(n2, KEY, "https://youtu.be/x")
	return r, e
end
local _, e1 = failWith(401, { success = false, error = "Unauthorized" })
T.eq(e1, "Importly didn't accept your key")
local _, e2 = failWith(402, { success = false, error = "Payment", code = "INSUFFICIENT_BALANCE" })
T.eq(e2, "Your Importly balance is empty")
local _, e3 = failWith(429, { success = false, error = "Rate limited", retryAfterSeconds = 29.2 })
T.eq(e3, "Too many imports, try again in 30s")
local _, e4 = failWith(400, { success = false, error = "Playlist URLs are not supported", code = "PLAYLIST_NOT_SUPPORTED" })
T.eq(e4, "Paste one video, not a playlist")
local _, e5 = failWith(500, { success = false, error = "Something odd happened" })
T.eq(e5, "Importly: Something odd happened")
local _, e6 = Mod.run(fakeNet(function()
	return { 0, "" }
end), KEY, "https://youtu.be/x")
T.eq(e6, "Couldn't reach Importly")
local _, e7 = Mod.run(fakeNet(function() end), "", "https://youtu.be/x")
T.eq(e7, "Add your Importly key first", "no key, no calls")

T.section("importly: a job that fails")
local _, e8 = Mod.run(fakeNet(function(method)
	if method == "POST" then
		return { 200, QUEUED }
	end
	return { 200, jsonencode({ success = true, data = { jobId = "job-1", status = "failed", code = "VIDEO_PRIVATE", message = "private" } }) }
end), KEY, "https://youtu.be/x")
T.eq(e8, "That video is private")
local _, e9 = Mod.run(fakeNet(function(method)
	if method == "POST" then
		return { 200, QUEUED }
	end
	return { 200, jsonencode({ success = true, data = { jobId = "job-1", status = "completed", result = { mediaUrl = "http://plain.example/x.mp3" } } }) }
end), KEY, "https://youtu.be/x")
T.eq(e9, "Importly finished but sent no file", "only https files are used")

T.section("importly: it keeps trying through a blip, then gives up")
local blips = fakeNet(function(method, url, n)
	if method == "POST" then
		return { 200, QUEUED }
	end
	if n <= 3 then
		return { 0, "" }
	end
	return { 200, DONE }
end)
local okRes = Mod.run(blips, KEY, "https://youtu.be/x")
T.ok(okRes ~= nil, "two missed checks in a row are fine")
local down = fakeNet(function(method)
	if method == "POST" then
		return { 200, QUEUED }
	end
	return { 0, "" }
end)
local _, e10 = Mod.run(down, KEY, "https://youtu.be/x")
T.eq(e10, "Couldn't reach Importly")
T.eq(#down.calls, 1 + Mod.MISSES, "it stops after " .. Mod.MISSES .. " misses")
local tries = Mod.TRIES
Mod.TRIES = 3
local slow = fakeNet(function(method)
	return { 200, method == "POST" and QUEUED or RUNNING }
end)
local _, e11 = Mod.run(slow, KEY, "https://youtu.be/x")
T.eq(e11, "Importly took too long, try again later")
Mod.TRIES = tries
local gone = fakeNet(function(method)
	return { 200, method == "POST" and QUEUED or RUNNING }
end)
gone.alive = function()
	return false
end
local _, e12 = Mod.run(gone, KEY, "https://youtu.be/x")
T.eq(e12, "Stopped", "it stops when the hub closes")

T.section("importly: in the hub, YouTube is owner only")
local Runner = loadmodule("Testing/mocks/boot_runner.lua")
local MP3 = "ID3" .. string.rep("\0", 700)
local seen = {}
local function server(o)
	seen[#seen + 1] = { method = o.Method, url = o.Url, headers = o.Headers, body = o.Body }
	local url = tostring(o.Url)
	if string.find(url, "^https://api%.importly%.io/import/status") then
		return { StatusCode = 200, Body = DONE, Headers = {} }
	end
	if url == "https://api.importly.io/import" then
		return { StatusCode = 200, Body = QUEUED, Headers = {} }
	end
	if string.find(url, "^https://files%.importly%.io/") then
		return { StatusCode = 200, Body = MP3, Headers = {} }
	end
	return { StatusCode = 0, Body = "", StatusMessage = "offline", Headers = {} }
end
local function before()
	_G.http_request = server
	_G.request = server
end

local plain = Runner.boot({ seconds = 8, before = before })
local P = plain.core.ctx.Player
local got
P.download("https://youtu.be/dQw4w9WgXcQ", "", function(ok, res)
	got = { ok, res }
end)
T.eq(got[1], false)
T.eq(got[2], "YouTube songs aren't available right now, use an mp3 link instead", "everyone else can't add YouTube songs")
T.eq(plain.core.YT.list, nil, "and the YouTube search isn't in their Add tab")
for _, r in ipairs(seen) do
	T.eq(string.find(r.url, "importly", 1, true), nil, "nobody else ever calls Importly")
end

local KEYFILE = "atsuko-owner-key:v1:" .. string.rep("ab", 110)
seen = {}
local own = Runner.boot({ seconds = 8, before = before, files = { ["Atsuko Hub/owner.key"] = KEYFILE } })
local OP = own.core.ctx.Player
T.ok(own.core.YT.list ~= nil, "the owner has the YouTube search")
local first
OP.download("https://youtu.be/dQw4w9WgXcQ", "", function(ok, res)
	first = { ok, res }
end)
T.eq(first[1], false)
T.eq(first[2], "Add your Importly key first", "it asks for the key before anything else")
own.hub.S.importlyKey = KEY
local done
OP.download("https://youtu.be/dQw4w9WgXcQ", "", function(ok, res, existed)
	done = { ok, res, existed }
end, { by = "Kaito" })
own.run(12)
T.ok(done ~= nil and done[1] == true, "the owner's YouTube link becomes a song: " .. tostring(done and done[2]))
local t = done[2]
T.eq(t.src, "yt:dQw4w9WgXcQ", "it remembers which video it came from")
T.eq(t.name, "Night Drive", "with the title Importly found")
T.eq(t.by, "Kaito")
local posted
for _, r in ipairs(seen) do
	if r.method == "POST" and r.url == "https://api.importly.io/import" then posted = r end
	T.eq(string.find(r.url, KEY, 1, true), nil, "the key never goes in a link")
end
T.ok(posted ~= nil, "it asked Importly")
T.eq(posted.headers.Authorization, "Bearer " .. KEY)
T.eq(jsondecode(posted.body).url, "https://www.youtube.com/watch?v=dQw4w9WgXcQ")
local again
OP.download("https://www.youtube.com/watch?v=dQw4w9WgXcQ", "", function(ok, res, existed)
	again = { ok, res, existed }
end)
T.eq(again[3], true, "the same video twice just finds the song")
T.eq(own.core.SECRET_SETTINGS.importlyKey, true, "the key is never exported with your settings")
local errs = {}
for _, item in ipairs(own.hub.Log.items or {}) do
	if item.kind == "error" then errs[#errs + 1] = tostring(item.msg) end
end
T.eq(#errs, 0, "no errors: " .. table.concat(errs, " | "))
