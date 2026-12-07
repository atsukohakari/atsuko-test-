local M = {}

M.PLACES = { [123974602339071] = true, [12879563417] = true }
M.REMOTE = "01_server"
M.CHUNK = 8
M.WAIT = 8
M.SELF = { ["Last Star"] = true, ["Ban Hammer"] = true }
M.ALIAS = { ["Dubstep Gun (Hub)"] = "Dubstep Gun", ["Dubstep Gun (Original)"] = "Dubstep Gun" }
M.EXTRA = {
	["InternalWar"] = { "17270178857", "17270001635", "17269998373", "17269952801", "17269983359" },
	["Reality Orb Glitcher"] = { "13839976999", "13831200263" },
}
M.RIGS = {
	{ id = "noob", name = "Noob", hats = { "18641046146", "18641077392", "18641142410", "18641157833", "18641187217" } },
	{ id = "black", name = "Black", hats = { "17374846953", "17374851733", "17387616772", "17401151565", "14255528083" } },
	{ id = "white", name = "White", hats = { "14255556501", "14255554762", "12344545199", "12344591101", "14255528083" } },
	{ id = "fedora", name = "Fedora", hats = { "3033910400", "3409612660", "3438342658", "3398308134", "4324158403", "3822880197", "4154538250", "3443038622", "4819740796" } },
}

local ctx = nil
local state = { active = nil, char = nil, given = {}, pd = false, view = nil, controls = nil }

M.env = {
	placeId = function()
		return game.PlaceId
	end,
	replicated = function()
		return game:GetService("ReplicatedStorage")
	end,
	productName = function(placeId)
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(placeId)
		end)
		return ok and type(info) == "table" and info.Name or nil
	end,
	character = function()
		local lp = game:GetService("Players").LocalPlayer
		return lp and lp.Character or nil
	end,
	wait = function(t)
		return task.wait(t)
	end,
	now = function()
		return os.clock()
	end,
}

function M.init(c)
	ctx = c
end

local function digits(value)
	value = tostring(value or "")
	return string.match(value, "^%d+$") and value or nil
end

function M.matches(placeId, hasRemote, name)
	if M.PLACES[tonumber(placeId) or 0] then
		return true
	end
	if not hasRemote or type(name) ~= "string" then
		return false
	end
	return string.find(string.lower(name), "baseplate", 1, true) ~= nil
end

function M.remote(rs)
	local ok, r = pcall(function()
		return rs:FindFirstChild(M.REMOTE)
	end)
	if ok and r ~= nil then
		local isRemote = false
		pcall(function()
			isRemote = r:IsA("RemoteEvent")
		end)
		if isRemote then
			return r
		end
	end
	return nil
end

function M.send(remote, text)
	if not remote then
		return false
	end
	return (pcall(remote.FireServer, remote, "cmd", text))
end

function M.chunks(ids, size)
	size = math.max(1, tonumber(size) or M.CHUNK)
	local out, cur = {}, {}
	for _, id in ipairs(ids) do
		cur[#cur + 1] = id
		if #cur >= size then
			out[#out + 1] = cur
			cur = {}
		end
	end
	if #cur > 0 then
		out[#out + 1] = cur
	end
	return out
end

function M.rig(id)
	for _, r in ipairs(M.RIGS) do
		if r.id == id then
			return r
		end
	end
	return nil
end

local function scriptRows(data, name)
	local scripts = type(data) == "table" and type(data.scripts) == "table" and data.scripts or {}
	local list = scripts[name] or scripts[M.ALIAS[name] or ""] or scripts[(string.gsub(name, "%s*%b()$", ""))]
	return type(list) == "table" and list or {}
end

function M.scriptHats(data, name)
	local out, seen = {}, {}
	if type(name) ~= "string" or M.SELF[name] then
		return out
	end
	local function add(id)
		id = digits(id)
		if id and not seen[id] then
			seen[id] = true
			out[#out + 1] = id
		end
	end
	local rows = scriptRows(data, name)
	local slots, key = {}, nil
	for pass = 1, 2 do
		for _, row in ipairs(rows) do
			local mine = type(row) == "table" and (row.src == "user") == (pass == 1)
			if mine and digits(row.hat) and (row.key == nil or key == nil or row.key == key) then
				local slot = tostring(row.slot or "")
				if slot == "give" then
					add(row.hat)
				elseif not slots[slot] then
					slots[slot] = true
					key = key or row.key
					add(row.hat)
				end
			end
		end
	end
	for _, id in ipairs(M.EXTRA[name] or {}) do
		add(id)
	end
	return out
end

function M.plan(opts)
	opts = opts or {}
	local given = opts.given or {}
	local out, seen = {}, {}
	local function add(id)
		if id and not seen[id] and not given[id] then
			seen[id] = true
			out[#out + 1] = id
		end
	end
	local r = M.rig(opts.rig)
	for _, id in ipairs(r and r.hats or {}) do
		add(id)
	end
	for _, id in ipairs(M.scriptHats(opts.data, opts.name)) do
		add(id)
	end
	return out
end

function M.detect()
	if state.active ~= nil then
		return state.active
	end
	local E = M.env
	local okP, placeId = pcall(E.placeId)
	placeId = okP and placeId or 0
	local okR, rs = pcall(E.replicated)
	local hasRemote = okR and rs ~= nil and M.remote(rs) ~= nil
	local name = nil
	if not M.PLACES[placeId] and hasRemote then
		local okN, n = pcall(E.productName, placeId)
		name = okN and n or nil
	end
	state.active = M.matches(placeId, hasRemote, name)
	return state.active
end

function M.reset()
	state.active = nil
	state.char = nil
	state.given = {}
	state.pd = false
	state.view = nil
	state.controls = nil
end

local function hatCount(char)
	local n = 0
	local ok, kids = pcall(function()
		return char and char:GetChildren() or {}
	end)
	for _, v in ipairs(ok and kids or {}) do
		local isHat = false
		pcall(function()
			isHat = v:IsA("Accessory")
		end)
		if isHat then
			n += 1
		end
	end
	return n
end

local function liveRemote()
	local ok, rs = pcall(M.env.replicated)
	return ok and rs and M.remote(rs) or nil
end

local function follow()
	local char = M.env.character()
	if char ~= state.char then
		state.char = char
		state.given = {}
		state.pd = false
	end
	return char
end

local function alignData()
	local Core = ctx and ctx.Core
	local svc = Core and type(Core.alignment) == "function" and Core.alignment() or nil
	if not svc then
		return nil
	end
	local ok, data = pcall(function()
		return svc:data()
	end)
	return ok and data or nil
end

function M.give(ids)
	local remote = liveRemote()
	if not remote or #ids == 0 then
		return false
	end
	local E = M.env
	local char = follow()
	local before = hatCount(char)
	for i, group in ipairs(M.chunks(ids, M.CHUNK)) do
		if i > 1 then
			E.wait(0.6)
		end
		M.send(remote, "-gh " .. table.concat(group, " "))
	end
	local t0 = E.now()
	while E.now() - t0 < M.WAIT do
		local now = M.env.character()
		if now ~= char or hatCount(now) > before then
			break
		end
		E.wait(0.2)
	end
	E.wait(0.5)
	state.char = M.env.character()
	for _, id in ipairs(ids) do
		state.given[id] = true
	end
	return true
end

function M.prepare(kind, entry, fresh)
	if not M.detect() or not fresh then
		return false
	end
	local remote = liveRemote()
	if not remote then
		return false
	end
	follow()
	local S = ctx and ctx.S or {}
	local ids = M.plan({ rig = S.jabRig, name = type(entry) == "table" and entry.name or nil, data = alignData(), given = state.given })
	if #ids > 0 then
		M.give(ids)
	end
	if kind == "hat" and S.jabPermadeath ~= false and not state.pd then
		state.pd = M.send(liveRemote() or remote, "-pd")
	end
	return true
end

function M.build(view)
	if not ctx or not view then
		return
	end
	local Ctl, S = ctx.Ctl, ctx.S
	if state.view == view and state.controls then
		for _, c in ipairs(state.controls) do
			pcall(c.render, false)
		end
		return
	end
	state.view = view
	state.controls = {}
	local function keep(c)
		if type(c) == "table" then
			state.controls[#state.controls + 1] = c
		end
		return c
	end
	ctx.section(view, "Rigs", 1)
	Ctl.note(view, 2, "The rig your hat reanimation wears here. Its hats and the hats a script uses are given to you with -gh when the script starts.")
	local options = { { "", "None" } }
	for _, r in ipairs(M.RIGS) do
		options[#options + 1] = { r.id, r.name }
	end
	keep(Ctl.choice(view, 3, "Rig", options, function()
		return M.rig(S.jabRig) and S.jabRig or ""
	end, function(v)
		S.jabRig = v
		ctx.saveSettings()
	end))
	Ctl.action(view, 4, "Wear it now", "shirt", false, function()
		local r = M.rig(S.jabRig)
		if not r then
			ctx.notify("Rigs", "Pick a rig first", "info", 2.5)
			return
		end
		task.spawn(function()
			follow()
			local ids = M.plan({ rig = r.id, given = state.given })
			if #ids == 0 then
				ctx.notify("Rigs", "You already have it on", "info", 2.5)
			elseif M.give(ids) then
				ctx.notify("Rigs", r.name .. " rig: " .. #ids .. " hats", "success", 3)
			else
				ctx.notify("Rigs", "Couldn't reach the game's commands", "error", 3)
			end
		end)
	end)
	ctx.section(view, "Reanimation", 10)
	keep(Ctl.toggle(view, 11, "Permadeath", "Sends -pd before a hat reanimation so you don't keep respawning", function()
		return S.jabPermadeath ~= false
	end, function(v)
		S.jabPermadeath = v == true
		ctx.saveSettings()
	end))
end

return M
