import { DurableObject } from "cloudflare:workers";

const MAX_PEERS = 60;
const MAX_LEN = 48000;
const MAX_PER_SEC = 40;
const ROOM = /^\/room\/([0-9A-Za-z-]{1,90})$/;
const VOICE_ROOM = /^\/voice-room\/([0-9A-Za-z-]{12,64})$/;
const AI_MODELS = ["@cf/meta/llama-3.1-8b-instruct-fast", "@cf/meta/llama-3.2-3b-instruct"];
const TTS_MODEL = "@cf/deepgram/aura-2-en";
const LIMITS = { chat: { max: 30, windowMs: 60000 }, tts: { max: 20, windowMs: 60000 } };
const ACTION_TYPES = new Set(["cmd", "player", "hub"]);
const hits = new Map();
const TTS_SPEAKERS = new Set(["luna", "asteria", "aurora", "cordelia", "delia", "helena", "hera", "iris", "juno", "ophelia", "pandora", "phoebe", "thalia", "theia", "vesta"]);

function corsHeaders(extra = {}) {
	return {
		"Access-Control-Allow-Origin": "*",
		"Access-Control-Allow-Methods": "GET, POST, OPTIONS",
		"Access-Control-Allow-Headers": "Content-Type",
		...extra,
	};
}

function clientKey(request) {
	const h = request && request.headers;
	let ip = null;
	if (h && typeof h.get === "function") {
		ip = h.get("CF-Connecting-IP") || h.get("X-Forwarded-For");
	}
	return String(ip || "anon").split(",")[0].trim().slice(0, 64) || "anon";
}

function allowLocal(kind, key, now = Date.now()) {
	const lim = LIMITS[kind];
	if (!lim) return true;
	const id = kind + ":" + key;
	let e = hits.get(id);
	if (!e || now - e.start >= lim.windowMs) {
		e = { start: now, n: 0 };
		hits.set(id, e);
	}
	e.n += 1;
	if (hits.size > 5000) {
		for (const [k, v] of hits) {
			if (now - v.start >= lim.windowMs) hits.delete(k);
		}
	}
	return e.n <= lim.max;
}

async function allowed(kind, request, env) {
	const key = clientKey(request);
	if (!allowLocal(kind, key)) return false;
	const binding = env && (kind === "tts" ? env.AIKO_TTS_LIMIT : env.AIKO_CHAT_LIMIT);
	if (binding && typeof binding.limit === "function") {
		try {
			const r = await binding.limit({ key });
			if (r && r.success === false) return false;
		} catch (e) {}
	}
	return true;
}

function cleanActions(list) {
	if (!Array.isArray(list)) return [];
	const out = [];
	for (const a of list.slice(0, 5)) {
		if (!a || typeof a !== "object" || !ACTION_TYPES.has(a.type)) continue;
		const c = { type: a.type };
		for (const k of ["name", "action", "target", "arg"]) {
			if (a[k] !== undefined && a[k] !== null) c[k] = String(a[k]).slice(0, 200);
		}
		if (Number.isFinite(Number(a.value)) && a.value !== null && a.value !== "") c.value = Number(a.value);
		if (a.state === true || a.state === false) c.state = a.state;
		out.push(c);
	}
	return out;
}

function jsonRes(obj, status = 200) {
	return new Response(JSON.stringify(obj), {
		status,
		headers: corsHeaders({ "Content-Type": "application/json; charset=utf-8" }),
	});
}

function extractJson(text) {
	if (typeof text !== "string") return null;
	const clean = text.trim();
	try {
		return JSON.parse(clean);
	} catch (e) {}
	const fenced = clean.match(/```(?:json)?\s*([\s\S]*?)```/i);
	if (fenced) {
		try {
			return JSON.parse(fenced[1].trim());
		} catch (e) {}
	}
	const start = clean.indexOf("{");
	const end = clean.lastIndexOf("}");
	if (start >= 0 && end > start) {
		try {
			return JSON.parse(clean.slice(start, end + 1));
		} catch (e) {}
	}
	return null;
}

function buildAikoSystemPrompt(botName, context) {
	const name = (typeof botName === "string" && botName.trim()) ? botName.trim().slice(0, 24) : "Aiko";
	const ctx = context && typeof context === "object" ? context : {};
	const player = ctx.player && typeof ctx.player === "object" ? ctx.player : {};
	const cmds = Array.isArray(ctx.commands) ? ctx.commands.slice(0, 140).join(", ") : "";
	const scripts = Array.isArray(ctx.scripts) ? ctx.scripts.slice(0, 60).join(", ") : "";
	const players = Array.isArray(ctx.players) ? ctx.players.slice(0, 30).join(", ") : "";
	const pages = Array.isArray(ctx.pages) ? ctx.pages.slice(0, 20).join(", ") : "home, scripts, commands, music, ai, running, players, settings";

	return [
		`You are ${name}, a small AI companion who lives inside Atsuko Hub (a Roblox script hub) and talks like a playful AI streamer.`,
		`Personality: quick, dry, a bit chaotic, self-aware about being a tiny AI, teases gently but is never mean, and actually helpful. Family friendly, lots of players are young. Never ask for personal info.`,
		`Keep spoken replies short (1 to 2 sentences, plain text, NO emojis, NO markdown, NO asterisks) so they sound natural out loud. If you don't know something, say so honestly instead of making it up.`,
		ctx.callMe ? `The user asked you to call them ${String(ctx.callMe).slice(0, 24)}.` : ``,
		`CRITICAL RULE: Only execute player actions, Hub commands, or script controls when the user asks you to do something. For casual conversation, return "actions": [].`,
		`Live context:`,
		`- User display name: ${player.name || "Player"}`,
		`- Game: ${ctx.game ? String(ctx.game).slice(0, 80) : "unknown"} (PlaceId ${ctx.placeId || "unknown"})`,
		`- Song playing in the hub: ${ctx.song ? String(ctx.song).slice(0, 80) : "none"}`,
		`- Character HP: ${player.hp ?? "?"}/${player.maxHp ?? "?"}, WalkSpeed: ${player.speed ?? "?"}, Sitting: ${player.sit ? "yes" : "no"}`,
		`- Nearby players in server: ${players || "none listed"}`,
		`- Active commands right now: ${Array.isArray(ctx.activeCmds) && ctx.activeCmds.length ? ctx.activeCmds.join(", ") : "none"}`,
		`- Registered hub commands: ${cmds || "fly, sprint, noclip, tp, jump, sit, god, fling, orbit, esp"}`,
		`- Available scripts: ${scripts || "none listed"}`,
		`- Hub pages: ${pages}`,
		``,
		`Always respond with STRICT JSON ONLY (no extra text outside JSON):`,
		`{"reply":"short spoken reply","actions":[...]}`,
		`Action formats you may put inside "actions":`,
		`1) Hub command: {"type":"cmd","name":"<command_id>","arg":"<optional argument>","state":true|false|null} (use state:false or "un"+name to stop a toggle command like fly/noclip/sprint)`,
		`2) Player control: {"type":"player","action":"jump|sit|stand|reset|walk_to|follow|unfollow|look_at|teleport|speed|jump_power|say|equip|unequip","target":"<player name, tool name, or chat text>","value":<number if speed/jump_power>}`,
		`3) Hub control: {"type":"hub","action":"page|run_script|stop_scripts|reanimate|deanimate|music","target":"<page id, script name, reanim id, or play/pause/next/prev/stop>","arg":"<optional>"}`,
		`Never invent dangerous actions or leak secrets. If a user asks to chat, be fun and engaging and keep "actions": [].`,
	].join("\n");
}

function voiceHtml() {
	return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<title>Aiko Voice Bridge - Atsuko Hub</title>
<style>
:root{--bg:#0e0e14;--card:#171722;--stroke:#2a2a3d;--accent:#c8a8ff;--text:#f1f1f7;--sub:#9c9cb8;--ok:#5be39b;--warn:#ffcb6b;--err:#ff6b7a}
*{box-sizing:border-box;font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif}
body{margin:0;background:var(--bg);color:var(--text);min-height:100vh;display:flex;justify-content:center;padding:18px}
.wrap{width:100%;max-width:460px;display:flex;flex-direction:column;gap:14px}
.card{background:var(--card);border:1px solid var(--stroke);border-radius:16px;padding:16px}
h1{margin:0 0 4px;font-size:20px;color:var(--accent)}
p{margin:0;color:var(--sub);font-size:13px;line-height:1.4}
.row{display:flex;gap:8px;align-items:center;margin-top:10px}
input{flex:1;background:#101018;border:1px solid var(--stroke);border-radius:10px;padding:10px 12px;color:var(--text);font-size:14px;outline:none}
input:focus{border-color:var(--accent)}
button{border:0;border-radius:12px;padding:10px 14px;font-weight:600;font-size:14px;cursor:pointer;background:var(--accent);color:#14101f;transition:.15s}
button.sec{background:#232334;color:var(--text);border:1px solid var(--stroke)}
button.mic{width:100%;padding:18px;font-size:16px;border-radius:16px;margin-top:10px}
button.mic.on{background:var(--ok);color:#081c11}
button:disabled{opacity:.45;cursor:not-allowed}
.status{font-size:12px;margin-top:8px;color:var(--sub)}
.status.ok{color:var(--ok)}
.status.err{color:var(--err)}
.chk{display:flex;align-items:center;gap:8px;margin-top:10px;font-size:13px;color:var(--sub);cursor:pointer}
.chk input{flex:none;width:16px;height:16px}
.log{display:flex;flex-direction:column;gap:8px;max-height:280px;overflow:auto;margin-top:8px}
.msg{padding:9px 12px;border-radius:10px;font-size:13px;line-height:1.35;background:#11111a;border:1px solid #222233}
.msg.aiko{border-color:#423466;background:#1a1629}
.msg b{color:var(--accent);font-size:11px;display:block;margin-bottom:2px}
</style>
</head>
<body>
<div class="wrap">
  <div class="card">
    <h1>Aiko Voice Bridge</h1>
    <p>Speak into your phone or PC mic to talk with Aiko inside Roblox.</p>
    <div class="row">
      <input id="code" placeholder="Room code from the hub (Settings, AI)" maxlength="64">
      <button id="connBtn" class="sec">Connect</button>
    </div>
    <div id="st" class="status">Not connected</div>
    <label class="chk"><input id="wake" type="checkbox" checked> Require wake word ("Hey Aiko" or "Hey AI")</label>
    <button id="micBtn" class="mic" disabled>Start Listening</button>
    <div class="row">
      <input id="txt" placeholder="Or type to Aiko..." maxlength="300">
      <button id="sendBtn" class="sec" disabled>Send</button>
    </div>
  </div>
  <div class="card">
    <p>Conversation</p>
    <div id="log" class="log"></div>
  </div>
</div>
<script>
const qs = new URLSearchParams(location.search);
const codeEl = document.getElementById("code");
const connBtn = document.getElementById("connBtn");
const micBtn = document.getElementById("micBtn");
const sendBtn = document.getElementById("sendBtn");
const txtEl = document.getElementById("txt");
const wakeEl = document.getElementById("wake");
const stEl = document.getElementById("st");
const logEl = document.getElementById("log");

codeEl.value = qs.get("code") || localStorage.getItem("aiko_code") || "";
let ws = null, listening = false, rec = null;

function setStatus(text, cls) {
  stEl.textContent = text;
  stEl.className = "status" + (cls ? " " + cls : "");
}
function addMsg(who, text, isAiko) {
  const d = document.createElement("div");
  d.className = "msg" + (isAiko ? " aiko" : "");
  const b = document.createElement("b");
  b.textContent = who;
  d.appendChild(b);
  d.appendChild(document.createTextNode(text));
  logEl.prepend(d);
}
function sendText(text, force) {
  const raw = (text || "").trim();
  if (!raw || !ws || ws.readyState !== 1) return;
  let final = raw;
  if (!force && wakeEl.checked) {
    const m = raw.match(/^(?:hey\\s+|ok\\s+|hi\\s+)?(?:aiko|ai)[,\\s]+(.+)$/i);
    if (!m) {
      setStatus("Heard (no wake word): " + raw, "");
      return;
    }
    final = m[1].trim();
  }
  ws.send(JSON.stringify({ k: "voice", text: final }));
  addMsg("You", final, false);
  setStatus("Sent to Aiko!", "ok");
}
function connect() {
  const code = codeEl.value.trim().replace(/[^0-9A-Za-z-]/g, "").slice(0, 64);
  if (code.length < 12) { setStatus("Paste the full room code from the hub (Settings, AI)", "err"); return; }
  codeEl.value = code;
  localStorage.setItem("aiko_code", code);
  if (ws) { try { ws.close(); } catch (e) {} }
  const proto = location.protocol === "https:" ? "wss:" : "ws:";
  ws = new WebSocket(proto + "//" + location.host + "/voice-room/" + code + "?u=1");
  setStatus("Connecting...", "");
  ws.onopen = () => {
    setStatus("Connected to room " + code, "ok");
    micBtn.disabled = false;
    sendBtn.disabled = false;
  };
  ws.onclose = () => {
    setStatus("Disconnected", "err");
    micBtn.disabled = true;
    sendBtn.disabled = true;
    if (listening) toggleMic();
  };
  ws.onmessage = (ev) => {
    try {
      const m = JSON.parse(ev.data);
      if (m && m.k === "reply" && m.text) addMsg("Aiko", m.text, true);
    } catch (e) {}
  };
}
function toggleMic() {
  const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
  if (!SR) { setStatus("Speech recognition is not supported in this browser; use the text box below.", "err"); return; }
  if (listening) {
    listening = false;
    try { rec && rec.stop(); } catch (e) {}
    micBtn.textContent = "Start Listening";
    micBtn.classList.remove("on");
    return;
  }
  rec = new SR();
  rec.lang = "en-US";
  rec.interimResults = false;
  rec.continuous = true;
  rec.onresult = (ev) => {
    for (let i = ev.resultIndex; i < ev.results.length; i++) {
      if (ev.results[i].isFinal) {
        sendText(ev.results[i][0].transcript, false);
      }
    }
  };
  rec.onerror = (ev) => {
    setStatus("Mic error: " + ev.error, "err");
    if (ev.error === "not-allowed" || ev.error === "service-not-allowed") {
      listening = false;
      micBtn.textContent = "Start Listening";
      micBtn.classList.remove("on");
    }
  };
  rec.onend = () => {
    if (listening) { try { rec.start(); } catch (e) {} }
  };
  listening = true;
  micBtn.textContent = "Listening... (Tap to Stop)";
  micBtn.classList.add("on");
  try { rec.start(); } catch (e) { setStatus("Could not start mic", "err"); }
}
connBtn.onclick = connect;
micBtn.onclick = toggleMic;
sendBtn.onclick = () => { sendText(txtEl.value, true); txtEl.value = ""; };
txtEl.onkeydown = (e) => { if (e.key === "Enter") { sendBtn.click(); } };
if (codeEl.value) connect();
</script>
</body>
</html>`;
}

export class Room extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		this.ctx = ctx;
	}

	peers() {
		return this.ctx.getWebSockets();
	}

	broadcast(from, text) {
		for (const peer of this.peers()) {
			if (peer !== from) {
				try {
					peer.send(text);
				} catch (e) {}
			}
		}
	}

	async fetch(request) {
		if (request.headers.get("Upgrade") !== "websocket") {
			return new Response("Atsuko Hub relay", { status: 426 });
		}
		const url = new URL(request.url);
		const u = (url.searchParams.get("u") || "").replace(/[^0-9]/g, "").slice(0, 16);
		if (!u) {
			return new Response("missing user", { status: 400 });
		}
		for (const peer of this.peers()) {
			const a = peer.deserializeAttachment() || {};
			if (a.u === u) {
				try {
					peer.close(4000, "joined again");
				} catch (e) {}
			}
		}
		if (this.peers().length >= MAX_PEERS) {
			return new Response("room full", { status: 503 });
		}
		const pair = new WebSocketPair();
		const [client, server] = Object.values(pair);
		this.ctx.acceptWebSocket(server);
		server.serializeAttachment({ u: u, t: Date.now(), n: 0 });
		this.broadcast(server, JSON.stringify({ k: "join", u: Number(u) }));
		return new Response(null, { status: 101, webSocket: client });
	}

	async webSocketMessage(ws, message) {
		if (typeof message !== "string" || message.length > MAX_LEN) {
			return;
		}
		const a = ws.deserializeAttachment() || {};
		const now = Date.now();
		if (now - (a.t || 0) >= 1000) {
			a.t = now;
			a.n = 0;
		}
		a.n = (a.n || 0) + 1;
		ws.serializeAttachment(a);
		if (a.n > MAX_PER_SEC) {
			return;
		}
		let data;
		try {
			data = JSON.parse(message);
		} catch (e) {
			return;
		}
		if (!data || typeof data !== "object" || Array.isArray(data) || typeof data.k !== "string") {
			return;
		}
		if (data.k === "ping") {
			try {
				ws.send(JSON.stringify({ k: "pong", n: this.peers().length }));
			} catch (e) {}
			return;
		}
		data.u = Number(a.u);
		this.broadcast(ws, JSON.stringify(data));
	}

	gone(ws) {
		const a = ws.deserializeAttachment() || {};
		if (a.u) {
			this.broadcast(ws, JSON.stringify({ k: "bye", u: Number(a.u) }));
		}
	}

	async webSocketClose(ws, code, reason) {
		this.gone(ws);
		try {
			ws.close(code, reason);
		} catch (e) {}
	}

	async webSocketError(ws) {
		this.gone(ws);
	}
}

async function handleAikoChat(request, env) {
	if (!env || !env.AI) {
		return jsonRes({ ok: false, error: "Workers AI binding is not configured" }, 503);
	}
	if (!(await allowed("chat", request, env))) {
		return jsonRes({ ok: false, error: "Too many messages, wait a minute" }, 429);
	}
	let body;
	try {
		body = await request.json();
	} catch (e) {
		return jsonRes({ ok: false, error: "Invalid JSON body" }, 400);
	}
	const message = typeof body?.message === "string" ? body.message.trim().slice(0, 800) : "";
	if (!message) {
		return jsonRes({ ok: false, error: "Missing message" }, 400);
	}
	const messages = [{ role: "system", content: buildAikoSystemPrompt(body.botName, body.context) }];
	if (Array.isArray(body.history)) {
		for (const m of body.history.slice(-10)) {
			if (m && (m.role === "user" || m.role === "assistant") && typeof m.content === "string") {
				messages.push({ role: m.role, content: m.content.slice(0, 600) });
			}
		}
	}
	messages.push({ role: "user", content: message });

	let got = null;
	let lastErr = null;
	for (const model of AI_MODELS) {
		try {
			const res = await env.AI.run(model, {
				messages,
				max_tokens: 280,
				temperature: 0.7,
			});
			got = modelText(res);
			if (got) break;
		} catch (err) {
			lastErr = err;
		}
	}
	if (!got) {
		return jsonRes({ ok: false, error: String(lastErr || "AI returned empty response") }, 502);
	}
	const parsed = typeof got === "object" ? got : extractJson(got);
	if (parsed && typeof parsed === "object" && typeof parsed.reply === "string" && parsed.reply.trim()) {
		return jsonRes({ ok: true, reply: parsed.reply.trim().slice(0, 400), actions: cleanActions(parsed.actions) });
	}
	if (typeof got !== "string") {
		return jsonRes({ ok: false, error: "AI answered in a shape Aiko can't read" }, 502);
	}
	const plain = got.replace(/```[\s\S]*?```/g, "").trim().slice(0, 320);
	if (!plain) {
		return jsonRes({ ok: false, error: "AI returned empty response" }, 502);
	}
	return jsonRes({ ok: true, reply: plain, actions: [] });
}

function modelText(res) {
	if (typeof res === "string") return res.trim() ? res : null;
	if (!res || typeof res !== "object") return null;
	const candidates = [res.response, res.result && res.result.response, res.choices && res.choices[0] && res.choices[0].message && res.choices[0].message.content];
	for (const c of candidates) {
		if (typeof c === "string" && c.trim()) return c;
		if (c && typeof c === "object" && !Array.isArray(c)) return c;
	}
	return null;
}

async function handleAikoTts(request, env) {
	if (!env || !env.AI) {
		return jsonRes({ ok: false, error: "Workers AI binding is not configured" }, 503);
	}
	if (!(await allowed("tts", request, env))) {
		return jsonRes({ ok: false, error: "Too many voice lines, wait a minute" }, 429);
	}
	let body;
	try {
		body = await request.json();
	} catch (e) {
		return jsonRes({ ok: false, error: "Invalid JSON body" }, 400);
	}
	const text = typeof body?.text === "string" ? body.text.trim().slice(0, 320) : "";
	if (!text) {
		return jsonRes({ ok: false, error: "Missing text" }, 400);
	}
	const speaker = TTS_SPEAKERS.has(body?.speaker) ? body.speaker : "luna";
	try {
		const audio = await env.AI.run(TTS_MODEL, {
			text,
			speaker,
			encoding: "mp3",
		});
		return new Response(audio, {
			status: 200,
			headers: corsHeaders({
				"Content-Type": "audio/mpeg",
				"Cache-Control": "no-store",
			}),
		});
	} catch (err) {
		return jsonRes({ ok: false, error: String(err || "TTS failed") }, 502);
	}
}

export default {
	async fetch(request, env) {
		if (request.method === "OPTIONS") {
			return new Response(null, { status: 204, headers: corsHeaders() });
		}
		const url = new URL(request.url);
		if (url.pathname === "/voice" || url.pathname === "/voice/") {
			return new Response(voiceHtml(), {
				status: 200,
				headers: { "Content-Type": "text/html; charset=utf-8" },
			});
		}
		if (url.pathname === "/aiko/chat" && request.method === "POST") {
			try {
				return await handleAikoChat(request, env);
			} catch (err) {
				return jsonRes({ ok: false, error: "Aiko's Relay hit a problem: " + String(err && err.message || err).slice(0, 160) }, 500);
			}
		}
		if (url.pathname === "/aiko/tts" && request.method === "POST") {
			try {
				return await handleAikoTts(request, env);
			} catch (err) {
				return jsonRes({ ok: false, error: "Aiko's voice hit a problem: " + String(err && err.message || err).slice(0, 160) }, 500);
			}
		}
		const vm = url.pathname.match(VOICE_ROOM);
		if (vm) {
			const id = env.ROOMS.idFromName("voice-" + vm[1]);
			return env.ROOMS.get(id).fetch(request);
		}
		const m = url.pathname.match(ROOM);
		if (!m) {
			return new Response("Atsuko Hub relay is up", { status: 200 });
		}
		const id = env.ROOMS.idFromName(m[1]);
		return env.ROOMS.get(id).fetch(request);
	},
};
