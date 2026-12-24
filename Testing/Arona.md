# AI Character on main

The hub enables AI for owners and testers outside safe mode. The companion starts off. Turn on **Settings → AI → AI Character** or use the command bar with `aicharacter` or `arona`. Disable **Free roam** to switch to following. **Call Arona back and follow me** brings her to you immediately. Use `unarona` to remove her.

## Private whispers

Type `/w Arona` in Hub Chat or the command bar, or use **Whisper to Arona** in Settings on phones, to open a local window. `/w Arona follow me` sends one line. Whispers are not sent to hub chat, the character relay or an AI provider, and are not voiced. Mistyped forms such as `/w Aronna` are refused in Hub Chat and the command bar.

Do not rely on Roblox's own chat box for whispers. It is only intercepted while **Hide commands from chat** is on and the executor can hook chat; otherwise Roblox handles `/w` itself.

Facts and saved places stay on your device and are left out of the context sent to an AI provider. **Use AI provider for world events** is off by default.

## Exploring with Arona

Arona aims for 122% of avatar height, clamped to 7.5–24 studs, based on the character bounds and hip height. Large accessories can affect this estimate. Her white bubble shrinks with camera distance past 18 studs and hides past 65. Settings shows her activity and distance even when the bubble is too far away.

Free roam chooses directions from Arona’s own position. She prefers less visited ground, tries alternate routes around obstructions, and checks overhead clearance and landing space before jumping. Her simulated jumps use the skin's jump animation. She can only explore terrain currently loaded on your client. If she runs out of loaded terrain, use the recall button. This feature moves the cosmetic character only.

| Whisper | Behavior |
| --- | --- |
| `follow me`, `stay`, `stop`, `jump` | Basic movement. |
| `look around`, `wander`, `explore for 20 seconds` | Roam within the configured distance. |
| `go to fountain` | Walk to a named object she can sense. |
| `save this place as Home`, `return to Home`, `go home` | Save and revisit a place in this game. |
| `patrol between Home and Shop` | Walk between two to eight places. |
| `go to fountain then wander` | Up to five steps in order. |
| `resume` | Return to a paused route. |
| `what do you see?`, `why did you stop` | Answer from senses and the last result. |
| `remember that my ...` | Keep a short local fact. |

Movement and offline answers need no provider.

## Same-server visibility

Only owners and testers can spawn or view characters. The hub checks the existing keys before loading the skin or joining the character relay. Both clients need WebSocket support, the same hub relay, and a nonempty Roblox JobId. Settings shows whether the relay is connected. Characters outside 180 studs of the viewer are hidden to limit rendering cost. A pose can be shared up to 4096 studs from the owner while the owner is loaded on the viewer’s client.

The relay uses a room and numeric player aliases derived from the server instance. Pose packets contain the skin ID, offset relative to the player, facing, avatar-relative height, jump progress and movement mode. No chat, model files or commands are sent over this channel. The relay does not authenticate player identities. Treat these replicas as purely cosmetic. A modified client could spoof a pose.

## Model loading

The hub automatically loads `Hub/characters/arona.json` from main through its file cache. No installer is needed. Older local copies are a fallback if the download and cache are unavailable. The model data is public. Client-side access checks apply to the standard hub and cannot restrict modified copies.

To run the mock checks from a clean checkout, use the following command.

    python3 -I Testing/tools/minilua.py run . Testing/tools/test_arona_runtime.lua Testing/tools/test_arona_nav.lua Testing/tools/test_arona_mind.lua Testing/tests/rabbit.lua

To regenerate the converted data from your own copy of the archive, use Python 3 and Pillow.

    python3 Testing/tools/arona_skin.py BA_Arona_0.zip Hub/characters/arona.json

The conversion uses simplified colored parts, front pixel details and idle, walk, run and jump clips. It omits drawing props and full texture wrapping.
