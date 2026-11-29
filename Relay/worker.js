import { DurableObject } from "cloudflare:workers";

const MAX_PEERS = 60;
const MAX_LEN = 48000;
const MAX_PER_SEC = 40;
const ROOM = /^\/room\/([0-9A-Za-z-]{1,90})$/;
const VOICE_ROOM = /^\/voice-room\/([0-9A-Za-z-]{1,64})$/;
const AI_MODELS = ["@cf/meta/llama-3.1-8b-instruct-fast", "@cf/meta/llama-3.2-3b-instruct"];
const TTS_MODEL = "@cf/deepgram/aura-2-en";
const TTS_SPEAKERS = new Set(["luna", "asteria", "aurora", "cordelia", "delia", "helena", "hera", "iris", "juno", "ophelia", "pandora", "phoebe", "thalia", "theia", "vesta"]);

function corsHeaders(extra = {}) {
	return {
		"Access-Control-Allow-Origin": "*",
		"Access-Control-Allow-Methods": "GET, POST, OPTIONS",
		"Access-Control-Allow-Headers": "Content-Type",
		...extra,
	};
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
		`You are ${name}, a witty, playful, cute AI VTuber companion inside Atsuko Hub (a Roblox script hub).`,
		`Your vibe is snappy, cheerful, slightly teasing in a friendly way, and helpful. Keep spoken replies concise (1 to 2 short sentences, plain text, NO emojis, NO markdown formatting, NO asterisks) so they sound natural when spoken aloud.`,
		`CRITICAL RULE: Only execute player actions, Hub commands, or script controls when the user asks you to do something. For casual conversation, return "actions": [].`,
		`Live context:`,
		`- User display name: ${player.name || "Player"}`,
		`- Game PlaceId: ${ctx.placeId || "unknown"}`,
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
      <input id="code" placeholder="Pairing code (e.g. aiko-1234)" maxlength="48">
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
  const code = codeEl.value.trim().replace(/[^0-9A-Za-z-]/g, "").slice(0, 48);
  if (!code) { setStatus("Enter the room code from Hub Settings -> AI", "err"); return; }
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

	let rawText = "";
	let lastErr = null;
	for (const model of AI_MODELS) {
		try {
			const res = await env.AI.run(model, {
				messages,
				max_tokens: 280,
				temperature: 0.7,
			});
			rawText = typeof res === "string" ? res : (res?.response || res?.choices?.[0]?.message?.content || "");
			if (rawText) break;
		} catch (err) {
			lastErr = err;
		}
	}
	if (!rawText) {
		return jsonRes({ ok: false, error: String(lastErr || "AI returned empty response") }, 502);
	}
	const parsed = extractJson(rawText);
	if (parsed && typeof parsed.reply === "string") {
		const actions = Array.isArray(parsed.actions) ? parsed.actions.slice(0, 5) : [];
		return jsonRes({ ok: true, reply: parsed.reply.trim(), actions });
	}
	return jsonRes({ ok: true, reply: rawText.replace(/```[\s\S]*?```/g, "").trim().slice(0, 320), actions: [] });
}

async function handleAikoTts(request, env) {
	if (!env || !env.AI) {
		return jsonRes({ ok: false, error: "Workers AI binding is not configured" }, 503);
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
			return handleAikoChat(request, env);
		}
		if (url.pathname === "/aiko/tts" && request.method === "POST") {
			return handleAikoTts(request, env);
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
