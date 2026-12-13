local Mod = {}

Mod.BASE = "https://api.importly.io"
Mod.POLL = 4
Mod.TRIES = 150
Mod.MISSES = 5
Mod.MAX_COST = 0.25
Mod.QUALITY = "medium"
Mod.REASONS = {
	INSUFFICIENT_BALANCE = "Your Importly balance is empty",
	MAX_COST_EXCEEDED = "That one costs more than the limit",
	VIDEO_PRIVATE = "That video is private",
	AGE_RESTRICTED = "That video is age restricted",
	VIDEO_UNAVAILABLE = "That video isn't available",
	GEO_BLOCKED = "That video is blocked where Importly is",
	LIVE_NOT_SUPPORTED = "Live streams can't be imported",
	DRM_PROTECTED = "That song is protected",
	FILE_TOO_LARGE = "That one is too big",
	SOURCE_THROTTLED = "YouTube is slowing Importly down, try again soon",
	PLAYLIST_NOT_SUPPORTED = "Paste one video, not a playlist",
}

function Mod.keyProblem(key)
	if type(key) ~= "string" or key == "" then
		return "Add your Importly key first"
	end
	if #key < 16 or string.find(key, "%s") then
		return "That doesn't look like an Importly key"
	end
	return nil
end

function Mod.headers(key)
	return { Authorization = "Bearer " .. key, ["Content-Type"] = "application/json", Accept = "application/json" }
end

function Mod.body(url)
	return { url = url, includeVideo = false, audioFormat = "mp3", audioQuality = Mod.QUALITY, maxCostDollars = Mod.MAX_COST }
end

function Mod.why(code, d)
	local e = type(d) == "table" and d or {}
	local c = type(e.code) == "string" and e.code or ""
	if Mod.REASONS[c] then
		return Mod.REASONS[c]
	end
	if code == 0 then
		return "Couldn't reach Importly"
	end
	if code == 401 or code == 403 then
		return "Importly didn't accept your key"
	end
	if code == 402 then
		return Mod.REASONS.INSUFFICIENT_BALANCE
	end
	if code == 429 then
		local wait = tonumber(e.retryAfterSeconds)
		return wait and ("Too many imports, try again in " .. math.ceil(wait) .. "s") or "Too many imports, wait a bit"
	end
	local msg = (type(e.error) == "string" and e.error) or (type(e.message) == "string" and e.message) or ""
	if msg ~= "" then
		return "Importly: " .. string.sub(msg, 1, 120)
	end
	return "Importly said " .. tostring(code)
end

function Mod.start(net, key, url)
	local code, raw = net.request("POST", Mod.BASE .. "/import", Mod.headers(key), net.encode(Mod.body(url)))
	local d = net.decode(raw)
	if (code ~= 200 and code ~= 201 and code ~= 202) or type(d) ~= "table" or d.success == false then
		return nil, Mod.why(code, d)
	end
	local data = type(d.data) == "table" and d.data or {}
	if type(data.jobId) ~= "string" or data.jobId == "" then
		return nil, "Importly didn't send a job back"
	end
	return data.jobId
end

function Mod.status(net, key, id)
	local code, raw = net.request("GET", Mod.BASE .. "/import/status?id=" .. net.urlEncode(id), Mod.headers(key))
	local d = net.decode(raw)
	if code ~= 200 or type(d) ~= "table" then
		return nil, nil, Mod.why(code, d)
	end
	if d.success == false then
		return "failed", nil, Mod.why(code, d)
	end
	local data = type(d.data) == "table" and d.data or {}
	local state = tostring(data.status or "")
	if state == "failed" then
		return "failed", nil, Mod.why(code, data)
	end
	if state == "completed" then
		local r = type(data.result) == "table" and data.result or data
		if type(r.mediaUrl) ~= "string" or not string.find(r.mediaUrl, "^https://") then
			return "failed", nil, "Importly finished but sent no file"
		end
		return "completed", {
			mediaUrl = r.mediaUrl,
			title = type(r.title) == "string" and r.title ~= "" and r.title or nil,
			duration = tonumber(r.duration),
			cost = tonumber(r.costInDollars),
		}
	end
	return state ~= "" and state or "queued"
end

function Mod.run(net, key, url, step)
	local bad = Mod.keyProblem(key)
	if bad then
		return nil, bad
	end
	local id, err = Mod.start(net, key, url)
	if not id then
		return nil, err
	end
	if step then
		step("queued", id, 0)
	end
	local misses = 0
	for i = 1, Mod.TRIES do
		net.wait(Mod.POLL)
		if net.alive and not net.alive() then
			return nil, "Stopped"
		end
		local state, res, serr = Mod.status(net, key, id)
		if state == "completed" then
			return res
		end
		if state == "failed" then
			return nil, serr
		end
		if state == nil then
			misses += 1
			if misses >= Mod.MISSES then
				return nil, serr
			end
		else
			misses = 0
			if step then
				step(state, id, i * Mod.POLL)
			end
		end
	end
	return nil, "Importly took too long, try again later"
end

return Mod
