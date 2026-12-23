local World = loadmodule("Testing/mocks/rbx_world.lua")
local Tr = loadmodule("Hub/modules/lyrics_tr.lua")

World.install({})
local Http = game:GetService("HttpService")
local asked = {}
local fired = {}
local S = { lyricsLang = "English", relayUrl = "" }
local ctx = {
	S = S,
	Core = { Aiko = { baseUrl = function() return "https://relay.test" end } },
	Net = { request = function(method, url, headers, body)
		asked[#asked + 1] = { url = url, body = Http:JSONDecode(body) }
		if string.find(url, "/aiko/translate", 1, true) then
			local d = Http:JSONDecode(body)
			local out = {}
			for i, l in ipairs(d.lines) do
				out[i] = l == "" and "" or ("EN " .. l)
			end
			return 200, Http:JSONEncode({ ok = true, from = "Japanese", target = d.target, lines = out })
		end
		return 0, "offline"
	end },
	jsonEncode = function(v) return Http:JSONEncode(v) end,
	jsonDecode = function(s) return Http:JSONDecode(s) end,
	Bus = { fire = function(name, key) fired[#fired + 1] = name .. ":" .. tostring(key) end },
}
Tr.init(ctx)

T.section("lyrics_tr: lyrics are translated into the language you picked")
local res = { status = "synced", lines = { { t = 1, text = "konnichiwa" }, { t = 2, text = "" }, { t = 3, text = "sayonara" } } }
T.eq(Tr.want("song1", res), true, "it starts translating")
task.wait(0.1)
T.eq(asked[1].body.target, "English")
T.eq(#asked[1].body.lines, 3, "every line goes along")
T.eq(Tr.line(res, 1), "EN konnichiwa", "the first line is translated")
T.eq(Tr.line(res, 2), nil, "an empty line stays empty")
T.ok(string.find(Tr.note(res), "Japanese", 1, true) ~= nil, "it says what language it came from: " .. tostring(Tr.note(res)))
T.eq(fired[1], "spotifyLyrics:song1", "and redraws the lyrics")
T.eq(Tr.want("song1", res), false, "the same song isn't translated twice")
S.lyricsLang = "Spanish"
T.eq(Tr.line(res, 1), nil, "a new language doesn't show the old translation")
T.eq(Tr.want("song1", res), true, "and asks again")
S.lyricsLang = ""
T.eq(Tr.want("song1", res), false, "empty means off")
T.eq(Tr.line(res, 1), nil)

T.section("lyrics_tr: lyrics already in your language are left alone")
S.lyricsLang = "English"
local en = { status = "plain", lines = { { text = "hello" } } }
ctx.Net.request = function()
	return 200, Http:JSONEncode({ ok = true, from = "English", lines = { "hello" } })
end
Tr.want("song2", en)
task.wait(0.1)
T.eq(en.trSame, true)
T.eq(Tr.line(en, 1), nil, "no translation shown")
T.eq(Tr.note(en), "Already in English.")

T.section("lyrics_tr: mixed English and Japanese")
local mixed = { status = "synced", lines = { { text = "Hello" }, { text = "こんにちは" } } }
ctx.Net.request = function()
	return 200, Http:JSONEncode({ ok = true, from = "English", languages = { "en", "ja" }, lines = { "Greetings", "Hi" } })
end
Tr.want("mixed", mixed)
task.wait(0.1)
T.eq(Tr.line(mixed, 1), nil)
T.eq(Tr.line(mixed, 2), "Hi")
T.eq(mixed.trSame, false)

T.section("lyrics_tr: a failure is explained and not retried right away")
local bad = { status = "synced", lines = { { t = 1, text = "x" } } }
ctx.Net.request = function()
	return 429, Http:JSONEncode({ ok = false, quota = true, error = "Cloudflare's free AI limit for today is used up" })
end
Tr.want("song3", bad)
task.wait(0.1)
T.ok(string.find(Tr.note(bad), "free AI limit", 1, true) ~= nil, Tr.note(bad))
T.eq(Tr.want("song3", bad), false, "it waits before trying again")
T.eq(Tr.want("song4", { status = "instrumental", lines = {} }), false, "nothing to translate in an instrumental")

T.section("lyrics_tr: long songs keep line positions across requests")
local long = { status = "synced", lines = {} }
for i = 1, Tr.MAX_LINES + 1 do long.lines[i] = { text = tostring(i) } end
local batches = 0
ctx.Net.request = function(method, url, headers, body)
	local lines = Http:JSONDecode(body).lines
	batches += 1
	for i, line in ipairs(lines) do lines[i] = "translated " .. line end
	return 200, Http:JSONEncode({ ok = true, from = "Japanese", lines = lines })
end
Tr.want("long", long)
task.wait(0.1)
T.eq(batches, 2)
T.eq(Tr.line(long, 151), "translated 151")
S.lyricsAuto = false
T.eq(Tr.target(), "")
T.eq(Tr.line(long, 1), nil)
