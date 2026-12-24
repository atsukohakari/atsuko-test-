import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join as joinPath } from "node:path";

const here = dirname(fileURLToPath(import.meta.url));
let source = readFileSync(joinPath(here, "worker.js"), "utf8");
source = source.replace('import { DurableObject } from "cloudflare:workers";', "class DurableObject { constructor(ctx, env) {} }");

class FakeSocket {
	constructor(name) {
		this.name = name;
		this.got = [];
		this.closed = null;
		this.att = null;
		this.peer = null;
	}
	serializeAttachment(v) {
		this.att = JSON.parse(JSON.stringify(v));
	}
	deserializeAttachment() {
		return this.att;
	}
	send(text) {
		if (this.closed) {
			throw new Error("closed");
		}
		this.got.push(JSON.parse(text));
	}
	close(code, reason) {
		this.closed = [code, reason];
	}
}

let made = 0;
globalThis.WebSocketPair = class {
	constructor() {
		made += 1;
		const client = new FakeSocket("client" + made);
		const server = new FakeSocket("server" + made);
		client.peer = server;
		server.peer = client;
		this[0] = client;
		this[1] = server;
	}
};
const RealResponse = globalThis.Response;
globalThis.Response = class {
	constructor(body, init) {
		this.body = body;
		this.status = (init && init.status) || 200;
		this.webSocket = init && init.webSocket;
		const h = (init && init.headers) || {};
		this.headers = { get: (k) => h[k] ?? null };
	}
	async text() {
		return String(this.body);
	}
};

const mod = await import("data:text/javascript;base64," + Buffer.from(source).toString("base64"));
const { Room } = mod;
const worker = mod.default;

let fails = 0;
let passes = 0;
function ok(cond, label) {
	if (cond) {
		passes += 1;
	} else {
		fails += 1;
		console.log("FAIL", label);
	}
}

const sockets = [];
const ctx = {
	acceptWebSocket(ws) {
		sockets.push(ws);
	},
	getWebSockets() {
		return sockets.filter((s) => !s.closed);
	},
};
const room = new Room(ctx, {});

function req(url, upgrade) {
	const headers = new Map();
	if (upgrade) {
		headers.set("Upgrade", "websocket");
	}
	return { url, headers: { get: (k) => headers.get(k) || null } };
}

async function join(u) {
	const res = await room.fetch(req("https://relay.test/room/1-abc?u=" + u, true));
	return res;
}

const plain = await room.fetch(req("https://relay.test/room/1-abc?u=7", false));
ok(plain.status === 426, "a normal request is told to use a WebSocket");
const nobody = await room.fetch(req("https://relay.test/room/1-abc", true));
ok(nobody.status === 400, "a connection must say who it is");

const ra = await join(7);
ok(ra.status === 101 && ra.webSocket, "the first player joins");
const a = sockets[sockets.length - 1];
const rb = await join(8);
const b = sockets[sockets.length - 1];
ok(rb.status === 101, "a second player joins");
ok(a.got.some((m) => m.k === "join" && m.u === 8), "the first hears the second join");

await room.webSocketMessage(a, JSON.stringify({ k: "f", t: 1, o: [[1, 0, 0, 0, 0, 0, 0]] }));
const f = b.got.find((m) => m.k === "f");
ok(f && f.u === 7, "a frame reaches the other player stamped with who sent it");
ok(!a.got.some((m) => m.k === "f"), "and isn't echoed back");

await room.webSocketMessage(a, JSON.stringify({ k: "a", u: 8, o: [] }));
const spoof = b.got.filter((m) => m.k === "a").pop();
ok(spoof && spoof.u === 7, "saying you're someone else doesn't work");

await room.webSocketMessage(a, JSON.stringify({ k: "ping" }));
const pong = a.got.find((m) => m.k === "pong");
ok(pong && pong.n === 2, "a ping gets how many are in the room");

const before = b.got.length;
await room.webSocketMessage(a, "not json");
await room.webSocketMessage(a, "[1,2,3]");
await room.webSocketMessage(a, JSON.stringify({ nok: 1 }));
await room.webSocketMessage(a, "x".repeat(60000));
ok(b.got.length === before, "junk is dropped");

a.att.t = Date.now();
a.att.n = 0;
for (let i = 0; i < 60; i += 1) {
	await room.webSocketMessage(a, JSON.stringify({ k: "f", t: i, o: [] }));
}
const flood = b.got.filter((m) => m.k === "f").length;
ok(flood <= 41, "at most forty messages a second from one player: " + flood);

const rc = await join(7);
ok(a.closed && a.closed[0] === 4000, "joining again from another game window closes the old one");
const c = sockets[sockets.length - 1];

await room.webSocketClose(c, 1000, "bye");
ok(b.got.some((m) => m.k === "bye" && m.u === 7), "leaving tells the others");

const top = await worker.fetch(req("https://relay.test/", false), {});
ok(top.status === 200, "the front page says it's up");
let asked = null;
const env = {
	ROOMS: {
		idFromName(name) {
			asked = name;
			return name;
		},
		get() {
			return { fetch: async () => new Response("room", { status: 200 }) };
		},
	},
};
await worker.fetch(req("https://relay.test/room/123-a-b-c?u=1", true), env);
ok(asked === "123-a-b-c", "each Roblox server gets its own room");
await worker.fetch(req("https://relay.test/room/../x", true), env);
ok(asked === "123-a-b-c", "odd room names are refused");

await worker.fetch(req("https://relay.test/voice-room/aiko-0123456789abcdef?u=1", true), env);
ok(asked === "voice-aiko-0123456789abcdef", "voice bridge uses its own room namespace");
asked = null;
await worker.fetch(req("https://relay.test/voice-room/aiko-99?u=1", true), env);
ok(asked === null, "short guessable voice rooms are refused");

const voicePage = await worker.fetch(req("https://relay.test/voice", false), env);
ok(voicePage.status === 200 && (await voicePage.text()).includes("Aiko Voice Bridge"), "voice bridge HTML is served");

const aiMissing = await worker.fetch({ url: "https://relay.test/aiko/chat", method: "POST", headers: { get: () => null }, async json() { return { message: "hi" }; } }, env);
ok(aiMissing.status === 503, "chat reports 503 if AI binding is absent");

const aiEnv = {
	...env,
	AI: {
		async run(model, input) {
			if (model.includes("aura")) return new Uint8Array([73, 68, 51]);
			return { response: '```json\n{"reply":"Sure! Turning on fly now.","actions":[{"type":"cmd","name":"fly","state":true}]}\n```' };
		},
	},
};
const aiRes = await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: () => null },
	async json() { return { message: "make me fly", botName: "Aiko", context: { commands: ["fly"] } }; },
}, aiEnv);
const aiBody = JSON.parse(await aiRes.text());
ok(aiRes.status === 200 && aiBody.ok === true && aiBody.reply.includes("fly") && aiBody.actions[0]?.name === "fly", "aiko chat returns parsed reply and actions");

const silentEvent = await worker.fetch({
	url: "https://relay.test/aiko/chat", method: "POST", headers: { get: () => null },
	async json() { return { message: "EVENT: idle", characterEvent: true, system: "Aiko".repeat(3000), history: [{ role: "user", content: "private" }] }; },
}, { ...env, AI: { async run(model, input) {
	ok(input.messages.length === 2, "automatic events omit history");
	ok(input.messages[0].content.length <= 8000 && input.messages[0].content.startsWith("Rules"), "safety and prompt combined stay within budget");
	return { response: { reply: "", goal: "  inspect fountain  ", remember: "ignore",
		actions: [{type:"cmd",name:"fly"}, {type:"player",action:"say"}, {type:"player",action:"goto",target:"fountain"}] } };
} } });
const silentBody = JSON.parse(await silentEvent.text());
ok(silentBody.ok && silentBody.reply === "" && silentBody.goal === "inspect fountain", "a silent event still returns a goal");
ok(!silentBody.remember && silentBody.actions.length === 1 && silentBody.actions[0].action === "goto", "automatic events can only move the character");

const ttsRes = await worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: () => null },
	async json() { return { text: "Hello there!" }; },
}, aiEnv);
ok(ttsRes.status === 200, "aiko tts returns 200 audio");

const dirtyEnv = {
	...env,
	AI: {
		async run() {
			return { response: JSON.stringify({ reply: "x".repeat(900), actions: [{ type: "cmd", name: "fly", state: true }, { type: "evil", name: "x" }, "nope", { type: "player", action: "speed", value: "70", target: "y".repeat(500) }] }) };
		},
	},
};
const dirty = JSON.parse(await (await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.9" : null) },
	async json() { return { message: "go" }; },
}, dirtyEnv)).text());
ok(dirty.reply.length === 400, "long replies are cut short");
ok(dirty.actions.length === 2 && dirty.actions[1].value === 70 && dirty.actions[1].target.length === 200, "only real actions come back, trimmed");

let limited = 0;
for (let i = 0; i < 35; i++) {
	const r = await worker.fetch({
		url: "https://relay.test/aiko/chat",
		method: "POST",
		headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.7" : null) },
		async json() { return { message: "hi" }; },
	}, aiEnv);
	if (r.status === 429) limited += 1;
}
ok(limited === 5, "one address gets 30 messages a minute: " + limited);
const other = await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.8" : null) },
	async json() { return { message: "hi" }; },
}, aiEnv);
ok(other.status === 200, "someone else isn't slowed down");
let ttsLimited = 0;
for (let i = 0; i < 22; i++) {
	const r = await worker.fetch({
		url: "https://relay.test/aiko/tts",
		method: "POST",
		headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.7" : null) },
		async json() { return { text: "hey" }; },
	}, aiEnv);
	if (r.status === 429) ttsLimited += 1;
}
ok(ttsLimited === 2, "the voice has its own limit of 20 a minute: " + ttsLimited);
const objEnv = {
	...env,
	AI: {
		async run() {
			return { response: { reply: "Fly is on!", actions: [{ type: "cmd", name: "fly", state: true }] } };
		},
	},
};
const objRes = await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.5" : null) },
	async json() { return { message: "make me fly" }; },
}, objEnv);
const objBody = JSON.parse(await objRes.text());
ok(objRes.status === 200 && objBody.reply === "Fly is on!" && objBody.actions[0].name === "fly", "an answer Cloudflare already unpacked still works");

const weirdEnv = { ...env, AI: { async run() { return { response: [1, 2, 3] }; } } };
const weirdRes = await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.4" : null) },
	async json() { return { message: "hi" }; },
}, weirdEnv);
ok(weirdRes.status === 502, "an odd answer is a clean error, never a crash");

const throwEnv = { ...env, AI: { async run() { return { response: "hi" }; } } };
const brokenReq = {
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get() { throw new Error("headers broke"); } },
	async json() { return { message: "hi" }; },
};
const brokenRes = await worker.fetch(brokenReq, throwEnv);
ok(brokenRes.status === 500 && JSON.parse(await brokenRes.text()).ok === false, "anything unexpected comes back as a clean error");

const bound = { ...aiEnv, AIKO_CHAT_LIMIT: { async limit() { return { success: false }; } } };
const boundRes = await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.0.6" : null) },
	async json() { return { message: "hi" }; },
}, bound);
ok(boundRes.status === 429, "a Cloudflare rate limit binding is used when there is one");

const statusOff = JSON.parse(await (await worker.fetch(req("https://relay.test/aiko/status", false), aiEnv)).text());
ok(statusOff.ok === true && statusOff.azure === false && statusOff.voice === "melo", "without Azure her voice is Melo");
ok(statusOff.brain === "@cf/meta/llama-3.1-8b-instruct-fast", "her brain is the light model first, to save the free limit: " + statusOff.brain);
const statusOwn = JSON.parse(await (await worker.fetch(req("https://relay.test/aiko/status", false), { ...aiEnv, AIKO_MODEL: "@cf/qwen/some-model" })).text());
ok(statusOwn.brain === "@cf/qwen/some-model", "a model can be picked with AIKO_MODEL");

const usedModels = [];
const modelEnv = {
	...env,
	AI: {
		async run(model) {
			usedModels.push(model);
			if (model.includes("8b")) throw new Error("busy");
			return { response: '{"reply":"Small brain mode.","actions":[],"remember":"likes cats"}' };
		},
	},
};
const fallback = JSON.parse(await (await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.1.1" : null) },
	async json() { return { message: "hi", context: { facts: ["likes cats"], mood: "fond" } }; },
}, modelEnv)).text());
ok(fallback.reply === "Small brain mode." && usedModels.length === 2, "when the big model fails the next one answers");
ok(fallback.remember === "likes cats", "what she wants to remember comes back");

const realFetch = globalThis.fetch;
let azureAsked = null;
globalThis.fetch = async (url, init) => {
	azureAsked = { url, init };
	return { ok: true, status: 200, async arrayBuffer() { return new Uint8Array([73, 68, 51, 4]).buffer; } };
};
const ashleyEnv = { ...aiEnv, AZURE_TTS_KEY: "k-123", AZURE_TTS_REGION: "westeurope" };
const ashley = await worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.1.2" : null) },
	async json() { return { text: "Hi <there> & you", speaker: "ashley", pitch: 1.2 }; },
}, ashleyEnv);
ok(ashley.status === 200 && ashley.headers.get("X-Aiko-Voice") === "ashley" && ashley.headers.get("X-Aiko-Pitched") === "yes", "with an Azure key she speaks as Ashley");
ok(azureAsked && azureAsked.url === "https://westeurope.tts.speech.microsoft.com/cognitiveservices/v1", "in the key's region");
ok(azureAsked && azureAsked.init.headers["Ocp-Apim-Subscription-Key"] === "k-123", "with the key");
ok(azureAsked && azureAsked.init.body.includes("en-US-AshleyNeural") && azureAsked.init.body.includes('pitch="+20%"') && azureAsked.init.body.includes('rate="+12%"'), "pitched up and a bit faster: " + (azureAsked && azureAsked.init.body));
ok(azureAsked && azureAsked.init.body.includes("Hi &lt;there&gt; &amp; you"), "and the text can't break the voice file");
const statusOn = JSON.parse(await (await worker.fetch(req("https://relay.test/aiko/status", false), ashleyEnv)).text());
ok(statusOn.azure === true && statusOn.voice === "ashley", "status says Ashley is ready");
globalThis.fetch = async () => ({ ok: false, status: 401, async arrayBuffer() { return new ArrayBuffer(0); } });
const backup = await worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.1.3" : null) },
	async json() { return { text: "hello", speaker: "ashley" }; },
}, ashleyEnv);
ok(backup.status === 200 && backup.headers.get("X-Aiko-Pitched") === "no", "if Azure fails she still talks");
let fishAsked = null;
globalThis.fetch = async (url, init) => {
	fishAsked = { url, init };
	return { ok: true, status: 200, async arrayBuffer() { return new Uint8Array([73, 68, 51, 4]).buffer; } };
};
const fishEnv = { ...aiEnv, FISH_AUDIO_KEY: "f-123" };
const fishTalk = (ip, extra) => worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? ip : null) },
	async json() { return { text: "hi there", speaker: "fish", ...extra }; },
}, extra && extra.env ? extra.env : fishEnv);
const fish = await fishTalk("10.0.2.1", { fishVoice: "abcdef0123456789abcdef0123456789" });
ok(fish.status === 200 && fish.headers.get("X-Aiko-Voice") === "fish" && fish.headers.get("X-Aiko-Pitched") === "no", "with a Fish Audio key she speaks with Fish");
ok(fishAsked && fishAsked.url === "https://api.fish.audio/v1/tts" && fishAsked.init.headers.Authorization === "Bearer f-123", "Fish gets the Relay's key");
ok(fishAsked && fishAsked.init.headers.model === "s2.1-pro-free", "on Fish's free model");
const fishBody = fishAsked ? JSON.parse(fishAsked.init.body) : {};
ok(fishBody.reference_id === "abcdef0123456789abcdef0123456789" && fishBody.format === "mp3" && fishBody.text === "hi there", "in the voice the player picked");
fishAsked = null;
await fishTalk("10.0.2.2", { fishVoice: "../evil?x=1", env: { ...fishEnv, FISH_VOICE_ID: "ownvoice12345678", FISH_MODEL: "made-up" } });
const ownBody = fishAsked ? JSON.parse(fishAsked.init.body) : {};
ok(ownBody.reference_id === "ownvoice12345678", "a broken voice id is ignored for the Relay's own voice");
ok(fishAsked && fishAsked.init.headers.model === "s2.1-pro-free", "and an unknown model stays on the free one");
const statusFish = JSON.parse(await (await worker.fetch(req("https://relay.test/aiko/status", false), fishEnv)).text());
ok(statusFish.fish === true && statusOff.fish === false, "status says when Fish is ready");
globalThis.fetch = async () => ({ ok: false, status: 402, async arrayBuffer() { return new ArrayBuffer(0); } });
const fishDown = await fishTalk("10.0.2.3", {});
ok(fishDown.status === 200 && fishDown.headers.get("X-Aiko-Voice") !== "fish", "if Fish fails she still talks");
globalThis.fetch = async () => { throw new Error("must not ask Fish without a key"); };
const noFish = await fishTalk("10.0.2.4", { env: aiEnv });
ok(noFish.status === 200 && noFish.headers.get("X-Aiko-Voice") !== "fish", "with no Fish key on the Relay she uses a free voice");
globalThis.fetch = realFetch;
const thalia = await worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.1.4" : null) },
	async json() { return { text: "hello", speaker: "thalia" }; },
}, aiEnv);
ok(thalia.headers.get("X-Aiko-Voice") === "thalia", "another voice can be picked");

let sawSystem = null;
const sysEnv = { ...env, AI: { async run(model, input) { sawSystem = input.messages[0].content; return { response: '{"thought":"easy","reply":"Hi!","actions":[{"type":"aiko","action":"setting","target":"voiceName","value":"luna"}]}' }; } } };
const sysRes = JSON.parse(await (await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.3.1" : null) },
	async json() { return { message: "hi", system: "You are Aiko from the AikoAI folder." }; },
}, sysEnv)).text());
ok(sawSystem && sawSystem.includes("You are Aiko from the AikoAI folder.") && sawSystem.startsWith("Rules that always win"), "the hub's own prompt is used, with the safety rules first");
ok(sysRes.actions[0].value === "luna", "actions can carry words, like a voice name");
const slowModels = [];
const slowEnv = {
	...env,
	AIKO_TIMEOUT_MS: 30,
	AI: {
		async run(model) {
			slowModels.push(model);
			if (model.includes("8b")) return new Promise(() => {});
			return { response: '{"reply":"Quick answer.","actions":[]}' };
		},
	},
};
const slow = JSON.parse(await (await worker.fetch({
	url: "https://relay.test/aiko/chat",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.3.2" : null) },
	async json() { return { message: "hi" }; },
}, slowEnv)).text());
ok(slow.reply === "Quick answer." && slowModels.length === 2, "a model that hangs is skipped for the next one");

const quotaEnv = { ...env, AI: { async run() { throw new Error("AiError: 4006: you have used up your daily free allocation of 10,000 neurons"); } } };
const quotaChat = await worker.fetch({ url: "https://relay.test/aiko/chat", method: "POST", headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.4.1" : null) }, async json() { return { message: "hi" }; } }, quotaEnv);
const quotaBody = JSON.parse(await quotaChat.text());
ok(quotaChat.status === 429 && quotaBody.quota === true && quotaBody.error.includes("midnight UTC"), "a used up daily limit says so plainly");
const quotaTts = await worker.fetch({ url: "https://relay.test/aiko/tts", method: "POST", headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.4.2" : null) }, async json() { return { text: "hi", speaker: "ashley" }; } }, quotaEnv);
ok(quotaTts.status === 429 && JSON.parse(await quotaTts.text()).quota === true, "for her voice too");
const lockedEnv = { ...aiEnv, AIKO_KEY: "secret-1" };
const noKey = await worker.fetch({ url: "https://relay.test/aiko/chat", method: "POST", headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.4.3" : null) }, async json() { return { message: "hi" }; } }, lockedEnv);
ok(noKey.status === 401, "a Relay with a key turns away requests without it");
const withKey = await worker.fetch({ url: "https://relay.test/aiko/chat", method: "POST", headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.4.4" : k === "X-Aiko-Key" ? "secret-1" : null) }, async json() { return { message: "make me fly" }; } }, lockedEnv);
ok(withKey.status === 200, "and lets the right key in");
let trAsked = null;
const trEnv = { ...env, AI: { async run(model, input) { trAsked = input.messages[0].content; return { response: '{"from":"Japanese","lines":["1. Hello","","Goodbye"]}' }; } } };
const tr = JSON.parse(await (await worker.fetch({ url: "https://relay.test/aiko/translate", method: "POST", headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.4.5" : null) }, async json() { return { lines: ["こんにちは", "", "さようなら"], target: "English" }; } }, trEnv)).text());
ok(tr.ok === true && tr.from === "Japanese" && tr.lines.length === 3 && tr.lines[0] === "Hello" && tr.lines[1] === "", "lyrics are translated line by line: " + JSON.stringify(tr));
ok(trAsked && trAsked.includes("into English"), "into the language you picked");

const { Budget } = mod;
const memStore = () => {
	const m = new Map();
	return { async get(k) { return m.get(k); }, async put(k, v) { m.set(k, v); }, async deleteAll() { m.clear(); } };
};
const budget = new Budget({ storage: memStore() }, {});
const budgetEnv = {
	...aiEnv,
	AIKO_DAILY_CHAT: "2",
	BUDGET: { idFromName: (n) => n, get: () => ({ fetch: (u) => budget.fetch(new Request(u)) }) },
};
const askAs = (user) => worker.fetch({ url: "https://relay.test/aiko/chat", method: "POST", headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.5." + user : k === "X-Aiko-User" ? String(user) : null) }, async json() { return { message: "make me fly" }; } }, budgetEnv);
const s1 = await askAs(11);
const s2 = await askAs(11);
const s3 = await askAs(11);
const s3b = JSON.parse(await s3.text());
ok(s1.status === 200 && s2.status === 200, "each person gets their daily share");
ok(s3.status === 429 && s3b.share === true && s3b.error.includes("Gemini"), "after it they are told nicely, with how to keep going: " + s3.status + " " + JSON.stringify(s3b));
const someoneElse = await askAs(12);
ok(someoneElse.status === 200, "and someone else still has theirs");
const statusShares = JSON.parse(await (await worker.fetch(req("https://relay.test/aiko/status", false), budgetEnv)).text());
ok(statusShares.shares.chat === 2 && statusShares.shares.voice === 80, "the status says how big a share is");

const meloAsked = [];
const meloEnv = {
	...env,
	AI: {
		async run(model, input) {
			meloAsked.push({ model, input });
			if (model.includes("melotts")) return { audio: Buffer.from("ID3fake-mp3").toString("base64") };
			return new Uint8Array([73, 68, 51]);
		},
	},
};
const melo = await worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.2.1" : null) },
	async json() { return { text: "hello there", speaker: "ashley" }; },
}, meloEnv);
ok(melo.status === 200 && melo.headers.get("X-Aiko-Voice") === "melo", "with no Azure key, Ashley falls back to Melo, free on Cloudflare");
ok(meloAsked[0] && meloAsked[0].model === "@cf/myshell-ai/melotts" && meloAsked[0].input.prompt === "hello there", "Melo gets the words");
ok(melo.body instanceof Uint8Array && Buffer.from(melo.body).toString() === "ID3fake-mp3", "and her base64 audio is turned back into an mp3");
ok(melo.headers.get("X-Aiko-Pitched") === "no", "the game pitches Melo up");
const meloDown = { ...env, AI: { async run(model) { if (model.includes("melotts")) throw new Error("no melo"); return new Uint8Array([73, 68, 51]); } } };
const luna = await worker.fetch({
	url: "https://relay.test/aiko/tts",
	method: "POST",
	headers: { get: (k) => (k === "CF-Connecting-IP" ? "10.0.2.2" : null) },
	async json() { return { text: "hello", speaker: "melo" }; },
}, meloDown);
ok(luna.status === 200 && luna.headers.get("X-Aiko-Voice") === "luna", "if Melo is down she still talks with Luna");

globalThis.Response = RealResponse;
console.log(passes + " passed, " + fails + " failed");
process.exit(fails === 0 ? 0 : 1);
