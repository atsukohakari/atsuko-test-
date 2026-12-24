local World = loadmodule("Testing/mocks/rbx_world.lua")
World.install({})
local P = loadmodule("Hub/modules/ai_providers.lua")
local Http = game:GetService("HttpService")
local json = {
	encode = function(v) return Http:JSONEncode(v) end,
	decode = function(v)
		local ok, d = pcall(Http.JSONDecode, Http, v)
		return ok and d or nil
	end,
}
local cfg = {}
local function get(f) return cfg[f] end

T.section("ai_providers: nothing is unlocked without a tested key")
T.eq(P.ready(get), false)
cfg.brain, cfg.openaiKey = "openai", "sk-one"
T.eq(P.ready(get), false, "a pasted key is not enough")
cfg.openaiModel = "some-model"
cfg.verified = P.stamp(P.setup(get))
T.eq(P.ready(get), true)
cfg.openaiKey = "sk-two"
T.eq(P.ready(get), false, "a new key locks it again")
cfg.openaiKey, cfg.openaiModel = "sk-one", "other-model"
T.eq(P.ready(get), false, "so does a new model")
T.eq(string.find(cfg.verified, "sk-one", 1, true), nil, "the stamp doesn't hold the key")

T.section("ai_providers: OpenAI style")
cfg.openaiModel = "some-model"
local sent = {}
local function post(url, headers, body)
	local d = json.decode(body)
	sent[#sent + 1] = { url = url, headers = headers, body = d }
	if d.temperature then return 400, "temperature is not supported" end
	return 200, json.encode({ choices = { { message = { content = "hi" } } } })
end
local reply = P.chat(post, json, P.setup(get), { { role = "user", content = "x" } }, { temperature = 0.5 })
T.eq(reply, "hi")
T.eq(#sent, 2, "asked again without temperature")
T.eq(sent[1].url, "https://api.openai.com/v1/chat/completions")
T.eq(sent[1].headers.Authorization, "Bearer sk-one")

T.section("ai_providers: Anthropic")
cfg.anthropicKey, cfg.anthropicModel = "ak", "m"
sent = {}
reply = P.chat(function(url, headers, body)
	sent[1] = { url = url, headers = headers, body = json.decode(body) }
	return 200, json.encode({ content = { { type = "text", text = "yo" } } })
end, json, P.setup(get, "anthropic"), { { role = "system", content = "s" }, { role = "assistant", content = "old" }, { role = "user", content = "a" }, { role = "user", content = "b" } })
T.eq(reply, "yo")
T.eq(sent[1].url, "https://api.anthropic.com/v1/messages")
T.eq(sent[1].headers["x-api-key"], "ak")
T.eq(sent[1].headers["anthropic-version"], "2023-06-01")
T.eq(sent[1].headers.Authorization, nil)
T.eq(sent[1].body.system, "s")
T.eq(#sent[1].body.messages, 1, "starts with the user and merges turns")
T.eq(sent[1].body.messages[1].content, "a\nb")

T.section("ai_providers: model list")
local list = P.models(function()
	return 200, json.encode({ data = { { id = "models/b" }, { id = "text-embed-1" }, { id = "a" } } })
end, json, P.setup(get))
T.eq(table.concat(list, ","), "b,a")

T.section("ai_providers: the hub stays locked until a key is tested")
do
	local Runner = loadmodule("Testing/mocks/boot_runner.lua")
	local env = Runner.boot({ seconds = 6, before = function(e) e.genv.AtsukoAIOn = true end })
	local core = env.core
	T.eq(core.aiUnlocked(), false)
	T.eq(core.aiko(), nil, "Aiko doesn't load")
	local c = { brain = "openai", openaiKey = "sk", openaiModel = "m" }
	c.verified = P.stamp(P.setup(function(f) return c[f] end))
	for k, v in pairs(c) do core.aiSet(k, v) end
	env.run(1)
	T.eq(core.aiUnlocked(), true)
	T.ok(core.Aiko ~= nil, "Aiko wakes up once the key is good")
	core.aiSet("openaiKey", "changed")
	env.run(1)
	T.eq(core.aiUnlocked(), false)
	T.eq(core.Aiko, nil, "and goes away when the key changes")
end
