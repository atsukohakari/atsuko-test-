# AI Character on main

The hub enables AI for owners and testers outside safe mode. The companion starts off. Turn on **Settings → AI → AI Character** or use the command bar with `aicharacter` or `arona`. Disable **Free roam** to switch to following. **Call Arona back and follow me** brings her to you immediately. Use `unarona` to remove her.

Try `askarona what do you see?` for a local observation. Arona senses the ground and checks for obstacles using Roblox casts. Other questions use the existing Aiko chat configuration and may reach its configured provider. The companion command disables action execution. Replies from the AI tab also appear above her head. Only the local client sees chat bubbles. Voice output and the voice connection are disabled while Arona is active.

## Exploring with Arona

Arona aims for 122% of avatar height, clamped to 7.5–24 studs, based on the character bounds and hip height. Large accessories can affect this estimate. Her white bubble shrinks with camera distance past 18 studs and hides past 65. Settings shows her activity and distance even when the bubble is too far away.

Free roam chooses directions from Arona’s own position. She prefers less visited ground, tries alternate routes around obstructions, and checks overhead clearance and landing space before jumping. Her simulated jumps use the skin's jump animation. She can only explore terrain currently loaded on your client. If she runs out of loaded terrain, use the recall button. This feature moves the cosmetic character only.

Use the command bar to try the following requests.

| Request | Behavior |
| --- | --- |
| `askarona jump` | Attempt a jump in place. The Jump button does the same thing. |
| `askarona explore for 20 seconds then follow me` | Switch modes after a timer. Replace the plan with a movement request or use `askarona cancel plan`. |
| `askarona find sand` | Look for a nearby Roblox material for up to 45 seconds and wait on it if found. Material names describe surfaces, not their colors. |
| `askarona stay here` | Stop until asked to follow or explore. |
| `askarona why did you turn` | Report a recent obstacle or current intent. |
| `askarona where have you been` | Recall up to four recent terrain changes during this session. |
| `askarona be quiet` | Turn off spontaneous chat. Use `askarona talk again` or the **Spontaneous chat** toggle to restore it. |

Ambient chatter, reactions, movement, and the requests above use local rules. No background provider requests are needed for them. Open-ended questions still use your configured AI. The default Aiko provider can use movement and terrain context while Arona is active.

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
