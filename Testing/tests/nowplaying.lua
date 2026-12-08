local Mock = loadmodule("Testing/mocks/roblox_mock.lua")
local env = Mock.install()
local Signal = env.Signal
local OWNER = 10959525032

local NP = loadmodule("Hub/modules/nowplaying.lua")

T.section("nowplaying: it reads what you're listening to")
T.eq(NP.summary(nil), nil)
T.eq(NP.summary({ has = true, playing = false, title = "x", src = "spotify" }), nil, "nothing while paused")
T.eq(NP.summary({ has = false, playing = true, title = "", src = "spotify" }), nil)
local s = NP.summary({ has = true, playing = true, title = "Blinding Lights", artist = "The Weeknd, Max", src = "spotify" })
T.eq(s.src, "spotify")
T.eq(s.title, "Blinding Lights")
T.eq(s.artist, "The Weeknd", "just the first artist")
local m = NP.summary({ has = true, playing = true, title = "midnight_drive.mp3", artist = "anything", src = "local" })
T.eq(m.src, "music", "the music player")
T.eq(m.artist, "", "shows the song only, no artist")

T.section("nowplaying: it packs small for the relay")
T.eq(NP.pack(nil), "stop")
T.same(NP.unpack(NP.pack(s)), s, "a song survives the round trip")
T.same(NP.unpack(NP.pack(m)), m)
T.eq(NP.unpack("stop"), nil)
T.eq(NP.unpack("junk"), nil)
local k1, song1, art1 = NP.lines(s)
T.eq(k1, "Listening on Spotify")
T.eq(song1, "Blinding Lights")
T.eq(art1, "The Weeknd")
local k2, song2, art2 = NP.lines(m)
T.eq(k2, "Music Player")
T.eq(song2, "midnight_drive.mp3")
T.eq(art2, "")

local made
local UI = {}
local function mk(class)
	local o = { ClassName = class, Name = class, Children = {} }
	function o:FindFirstChild(n)
		for _, c in ipairs(self.Children) do
			if c.Name == n then
				return c
			end
		end
		return nil
	end
	function o:Destroy()
		self.Destroyed = true
	end
	made[#made + 1] = o
	return o
end
function UI.new(class, props, parent)
	local o = mk(class)
	if props then
		for k, v in pairs(props) do
			o[k] = v
		end
	end
	if parent then
		o.Parent = parent
		if parent.Children then
			parent.Children[#parent.Children + 1] = o
		end
	end
	return o
end
function UI.corner(o, r)
	return UI.new("UICorner", { CornerRadius = r }, o)
end
function UI.icon(name, size, color, parent, props)
	local o = UI.new("ImageLabel", props, parent)
	o.Name = "Icon"
	return o
end
function UI.label(parent, props)
	return UI.new("TextLabel", props, parent)
end

local function findMade(class, name)
	for _, o in ipairs(made) do
		if o.ClassName == class and not o.Destroyed and (not name or o.Name == name) then
			return o
		end
	end
	return nil
end

local function boot(meId, music)
	made = {}
	local RS = { Heartbeat = Signal.new() }
	_G.game = { GetService = function(_, n)
		return n == "RunService" and RS or nil
	end }
	local head = mk("Part")
	head.Name = "Head"
	local ownerChar = { FindFirstChild = function(_, n)
		return n == "Head" and head or nil
	end }
	local owner = { UserId = OWNER, Character = ownerChar }
	local me = meId == OWNER and owner or { UserId = meId }
	local list = { owner }
	local pubs = {}
	local ctx = {
		Core = {
			OWNER_ID = OWNER,
			musicNow = function()
				return music
			end,
			Chat = {
				keyHex = "abc",
				sTopic = "atsukohub-s-x",
				payload = function(kind, ch, text)
					return { k = kind, c = ch, t = text, u = tostring(OWNER) }
				end,
				publish = function(p)
					pubs[#pubs + 1] = p
					return true
				end,
			},
		},
		LP = me,
		UI = UI,
		FONT_B = "bold",
		FONT_M = "med",
		hubConn = function() end,
		Players = {
			PlayerAdded = Signal.new(),
			GetPlayerByUserId = function(_, id)
				for _, p in ipairs(list) do
					if p.UserId == id then
						return p
					end
				end
				return nil
			end,
		},
	}
	NP.init(ctx)
	return ctx, RS, head, pubs
end

T.section("nowplaying: your hub sends your song over the hidden relay")
local music = { has = true, playing = true, title = "Song A", artist = "Artist", src = "spotify" }
local ctx, RS, head, pubs = boot(OWNER, music)
env.advance(0.05)
T.eq(#pubs, 1, "it sends once when you start")
T.eq(pubs[1].k, "np", "as a now-playing message, not a chat line")
T.eq(pubs[1].c, "s", "only to this server")
T.same(NP.unpack(pubs[1].t), { src = "spotify", title = "Song A", artist = "Artist" })

T.section("nowplaying: the pill floats above your head")
RS.Heartbeat:Fire()
local gui = findMade("BillboardGui")
T.ok(gui ~= nil and gui.Enabled == true, "the pill shows")
T.eq(gui.Adornee, head, "right on your head")
T.eq(gui.Parent, head)
T.ok(gui.MaxDistance and gui.MaxDistance > 0, "only when people are near")
T.ok(gui.StudsOffsetWorldSpace.Y > 2, "above the head, not on the face")
T.eq(findMade("TextLabel", "Song").Text, "Song A", "it names the song")
T.eq(findMade("TextLabel", "Kicker").Text, "Listening on Spotify")
T.eq(NP.state().showing, true)

T.section("nowplaying: it only sends again when the song changes")
music.title = "Song B"
NP.onMusic()
env.advance(0.05)
T.eq(#pubs, 2, "a new song sends an update")
NP.onMusic()
env.advance(0.05)
T.eq(#pubs, 2, "the same song does not spam the relay")

T.section("nowplaying: a new player gets your song sent to them")
ctx.Players.PlayerAdded:Fire({ UserId = 555 })
env.advance(NP.RESEND + 0.1)
T.eq(#pubs, 3, "it resends once when someone joins")
T.same(NP.unpack(pubs[3].t), { src = "spotify", title = "Song B", artist = "Artist" })

T.section("nowplaying: when you stop, the pill goes away")
music.has = false
NP.onMusic()
env.advance(0.05)
T.eq(pubs[#pubs].t, "stop", "it tells everyone to hide it")
RS.Heartbeat:Fire()
T.eq(findMade("BillboardGui").Enabled, false, "the pill disappears")
T.eq(NP.state().showing, false)

T.section("nowplaying: other people's hubs show it above Atsuko")
local vctx, vRS, vhead = boot(222, nil)
env.advance(0.05)
local function npPayload(text, u)
	return { k = "np", u = tostring(u or OWNER), t = text }
end
T.eq(NP.relayed(npPayload(NP.pack(m))), true, "it takes Atsuko's now-playing")
vRS.Heartbeat:Fire()
local vgui = findMade("BillboardGui")
T.ok(vgui ~= nil and vgui.Enabled == true, "the pill shows on their screen")
T.eq(vgui.Adornee, vhead, "above Atsuko")
T.eq(findMade("TextLabel", "Song").Text, "midnight_drive.mp3")
T.eq(findMade("TextLabel", "Artist").Visible, false, "the music player shows no artist line")

T.section("nowplaying: a viewer ignores anyone but Atsuko")
T.eq(NP.relayed(npPayload(NP.pack(s), 333)), false, "not from another player")
T.eq(NP.relayed({ k = "msg", u = tostring(OWNER), t = NP.pack(s) }), false, "not a different message")
NP.relayed(npPayload("stop"))
vRS.Heartbeat:Fire()
T.eq(findMade("BillboardGui").Enabled, false, "stop hides it for them too")
