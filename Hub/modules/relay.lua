local Relay = {}

Relay.LINK_FILE = "Hub/relay.txt"

local ctx

function Relay.link(text)
	if type(text) ~= "string" then
		return nil
	end
	text = string.match(text, "^%s*(.-)%s*$")
	if text == "" then
		return nil
	end
	text = string.gsub(text, "^https://", "wss://")
	text = string.gsub(text, "^http://", "ws://")
	text = string.gsub(text, "/+$", "")
	if not string.match(text, "^wss?://[%w%.%-]+[%w%.%-:/]*$") or #text > 200 then
		return nil
	end
	return text
end

function Relay.init(context)
	ctx = context
end

function Relay.url()
	local own = Relay.link(ctx and ctx.S and ctx.S.relayUrl)
	if own then
		return own, "yours"
	end
	return Relay.shared, Relay.shared and "hub" or nil
end

function Relay.fetchShared()
	if not ctx or not ctx.Net or not ctx.Repo or type(ctx.Repo.raw) ~= "function" then
		return nil
	end
	local ok, body = ctx.Net.get(ctx.Repo.raw(Relay.LINK_FILE) .. "?t=" .. os.time())
	if ok and type(body) == "string" and #body < 400 then
		Relay.shared = Relay.link(string.match(body, "[^\r\n]*"))
	end
	return Relay.shared
end

function Relay.destroy() end

return Relay
