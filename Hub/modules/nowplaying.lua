local NowPlaying = {}

NowPlaying.KIND = "np"
NowPlaying.SEP = "\31"
NowPlaying.RANGE = 60
NowPlaying.HEIGHT = 3.2
NowPlaying.BOB = 0.18
NowPlaying.FRESH = 600
NowPlaying.RESEND = 2
NowPlaying.CAP = 80
NowPlaying.COLORS = {
	spotify = { 48, 209, 88 },
	music = { 200, 168, 255 },
	pill = { 10, 10, 12 },
	tile = { 24, 24, 28 },
	white = { 245, 245, 247 },
	gray = { 154, 154, 162 },
}

local ctx
local st = { alive = false, now = nil, at = -1e9, lastKey = nil, lastSend = -1e9, gui = nil, parts = nil, shownKey = nil, head = nil }

local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function cut(s)
	s = tostring(s or "")
	if #s > NowPlaying.CAP then
		s = string.sub(s, 1, NowPlaying.CAP)
	end
	return (string.gsub(s, "[%c]", " "))
end

function NowPlaying.summary(info)
	if type(info) ~= "table" or not info.has or not info.playing then
		return nil
	end
	local title = cut(info.title)
	if title == "" then
		return nil
	end
	local src = info.src == "spotify" and "spotify" or "music"
	local artist = src == "spotify" and cut(string.match(info.artist or "", "^([^,]+)") or "") or ""
	return { src = src, title = title, artist = artist }
end

function NowPlaying.pack(s)
	if not s then
		return "stop"
	end
	return s.src .. NowPlaying.SEP .. s.title .. NowPlaying.SEP .. s.artist
end

function NowPlaying.unpack(text)
	text = tostring(text or "")
	if text == "stop" or text == "" then
		return nil
	end
	local src, title, artist = string.match(text, "^(.-)" .. NowPlaying.SEP .. "(.-)" .. NowPlaying.SEP .. "(.*)$")
	if not src or (src ~= "spotify" and src ~= "music") or title == "" then
		return nil
	end
	return { src = src, title = cut(title), artist = src == "spotify" and cut(artist) or "" }
end

function NowPlaying.lines(s)
	if not s then
		return nil
	end
	local kicker = s.src == "spotify" and "Listening on Spotify" or "Music Player"
	return kicker, s.title, s.src == "spotify" and s.artist or ""
end

function NowPlaying.keyOf(s)
	return s and (s.src .. "|" .. s.title .. "|" .. s.artist) or "stop"
end

local function accentOf(s)
	return rgb(NowPlaying.COLORS[s and s.src == "spotify" and "spotify" or "music"])
end

local function ownerChar()
	local p = ctx.Players:GetPlayerByUserId(ctx.Core.OWNER_ID)
	local char = p and p.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	return p, head
end

local function build()
	local UI = ctx.UI
	local C = NowPlaying.COLORS
	local gui = UI.new("BillboardGui", {
		Name = "AtsukoNowPlaying",
		Size = UDim2.fromOffset(220, 54),
		StudsOffsetWorldSpace = Vector3.new(0, NowPlaying.HEIGHT, 0),
		AlwaysOnTop = false,
		MaxDistance = NowPlaying.RANGE,
		LightInfluence = 0,
		ResetOnSpawn = false,
	})
	local pill = UI.new("Frame", {
		Name = "Pill",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 50),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = rgb(C.pill),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
	}, gui)
	UI.corner(pill, 25)
	UI.new("UIStroke", { Thickness = 1, Color = rgb(C.white), Transparency = 0.86 }, pill)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, pill)
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, pill)

	local tile = UI.new("Frame", { Name = "Tile", Size = UDim2.fromOffset(38, 38), BackgroundColor3 = rgb(C.tile), BorderSizePixel = 0, LayoutOrder = 1 }, pill)
	UI.corner(tile, 11)
	local note = UI.icon("music", 18, rgb(C.white), tile, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })

	local meta = UI.new("Frame", { Name = "Meta", AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 2 }, pill)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }, meta)

	local top = UI.new("Frame", { Name = "Top", AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 1 }, meta)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, top)
	local dot = UI.new("Frame", { Name = "Dot", Size = UDim2.fromOffset(6, 6), BackgroundColor3 = accentOf(nil), BorderSizePixel = 0, LayoutOrder = 1 }, top)
	UI.corner(dot, 3)
	local kicker = UI.label(top, { Name = "Kicker", Font = ctx.FONT_B or Enum.Font.GothamBold, Text = "", TextSize = 10, TextColor3 = accentOf(nil), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 })

	local song = UI.label(meta, { Name = "Song", Font = ctx.FONT_B or Enum.Font.GothamBold, Text = "", TextSize = 15, TextColor3 = rgb(C.white), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2 })
	local artist = UI.label(meta, { Name = "Artist", Font = ctx.FONT_M or Enum.Font.Gotham, Text = "", TextSize = 11, TextColor3 = rgb(C.gray), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 3 })

	st.parts = { pill = pill, tile = tile, note = note, dot = dot, kicker = kicker, song = song, artist = artist }
	return gui
end

local function dress(s)
	local P = st.parts
	if not P then
		return
	end
	local kicker, song, artist = NowPlaying.lines(s)
	local accent = accentOf(s)
	P.kicker.Text = kicker or ""
	P.kicker.TextColor3 = accent
	P.dot.BackgroundColor3 = accent
	P.tile.BackgroundColor3 = accent
	P.song.Text = song or ""
	P.artist.Text = artist or ""
	P.artist.Visible = (artist or "") ~= ""
end

function NowPlaying.fresh()
	return st.now ~= nil and (os.clock() - st.at) < NowPlaying.FRESH
end

local function render(t)
	if not st.alive then
		return
	end
	local show = NowPlaying.fresh()
	local _, head = ownerChar()
	if not (show and head) then
		if st.gui then
			st.gui.Enabled = false
		end
		return
	end
	if not st.gui then
		st.gui = build()
	end
	if st.head ~= head then
		st.head = head
		st.gui.Adornee = head
		st.gui.Parent = head
	end
	local key = NowPlaying.keyOf(st.now)
	if st.shownKey ~= key then
		st.shownKey = key
		dress(st.now)
	end
	st.gui.Enabled = true
	st.gui.StudsOffsetWorldSpace = Vector3.new(0, NowPlaying.HEIGHT + math.sin(t * 2) * NowPlaying.BOB, 0)
	if st.parts and st.parts.dot then
		st.parts.dot.BackgroundTransparency = 0.5 + 0.5 * math.abs(math.sin(t * 2.2))
	end
end

function NowPlaying.relayed(p)
	if type(p) ~= "table" or p.k ~= NowPlaying.KIND or tonumber(p.u) ~= ctx.Core.OWNER_ID then
		return false
	end
	st.now = NowPlaying.unpack(p.t)
	st.at = os.clock()
	return true
end

local function broadcast(s)
	local Chat = ctx.Core.Chat
	if not (Chat and Chat.keyHex and Chat.sTopic) then
		return false
	end
	task.spawn(function()
		pcall(Chat.publish, Chat.payload(NowPlaying.KIND, "s", NowPlaying.pack(s)))
	end)
	return true
end

function NowPlaying.onMusic()
	if ctx.LP.UserId ~= ctx.Core.OWNER_ID then
		return
	end
	local info = ctx.Core.musicNow and ctx.Core.musicNow() or nil
	local s = NowPlaying.summary(info)
	local key = NowPlaying.keyOf(s)
	st.now, st.at = s, os.clock()
	if key == st.lastKey then
		return
	end
	st.lastKey = key
	broadcast(s)
end

function NowPlaying.resend()
	if ctx.LP.UserId ~= ctx.Core.OWNER_ID or not st.now or st.resending then
		return
	end
	st.resending = true
	task.delay(NowPlaying.RESEND, function()
		st.resending = false
		if st.alive and st.now then
			broadcast(st.now)
		end
	end)
end

function NowPlaying.state()
	return { alive = st.alive, now = st.now, showing = NowPlaying.fresh(), owner = ctx and ctx.LP.UserId == ctx.Core.OWNER_ID }
end

local function runService()
	local ok, rs = pcall(function()
		return game:GetService("RunService")
	end)
	return ok and rs or nil
end

function NowPlaying.init(c)
	ctx = c
	st.alive = true
	st.now, st.at, st.lastKey, st.gui, st.head, st.shownKey, st.resending = nil, -1e9, nil, nil, nil, nil, false
	local owner = c.LP.UserId == c.Core.OWNER_ID
	local function keep(conn)
		if c.hubConn then
			c.hubConn(conn)
		end
	end
	local RS = runService()
	if RS and RS.Heartbeat then
		st.conn = RS.Heartbeat:Connect(function()
			render(os.clock())
		end)
		keep(st.conn)
	end
	if owner then
		NowPlaying.onMusic()
		pcall(function()
			keep(c.Players.PlayerAdded:Connect(function()
				NowPlaying.resend()
			end))
		end)
	end
	return NowPlaying
end

function NowPlaying.destroy()
	st.alive = false
	if st.conn then
		pcall(function()
			st.conn:Disconnect()
		end)
	end
	if st.gui then
		pcall(function()
			st.gui:Destroy()
		end)
	end
	st.gui, st.parts, st.head = nil, nil, nil
end

return NowPlaying
