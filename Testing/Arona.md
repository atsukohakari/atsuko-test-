# AI Character on main

The hub enables AI for owners and testers outside safe mode. The companion starts off. Turn on **Settings → AI → AI Character** or use the command bar with `aicharacter` or `arona`. Disable **Explore nearby terrain** to switch to following. Use `unarona` to remove her.

Try `askarona what do you see?` for a local observation. Arona senses the ground and checks for obstacles using Roblox casts. Other questions use the existing Aiko chat configuration and may reach its configured provider. The companion command disables action execution. Replies from the AI tab also appear above her head. Only the local client sees chat bubbles. Voice output and the voice connection are disabled while Arona is active.

## Same-server visibility

Only owners and testers can spawn or view characters. The hub checks the existing keys before loading the skin or joining the character relay. Both clients need WebSocket support, the same hub relay, and a nonempty Roblox JobId. Settings shows whether the relay is connected. Characters outside 180 studs are hidden to limit rendering cost.

The relay uses a room and numeric player aliases derived from the server instance. Pose packets contain the skin ID, offset relative to the player, facing and movement mode. No chat, model files or commands are sent over this channel. The relay does not authenticate player identities. Treat these replicas as purely cosmetic. A modified client could spoof a pose.

## Model loading

The hub automatically loads `Hub/characters/arona.json` from main through its file cache. No installer is needed. Older local copies are a fallback if the download and cache are unavailable. The model data is public. Client-side access checks apply to the standard hub and cannot restrict modified copies.

To run the mock checks from a clean checkout, use the following command.

    python3 -I Testing/tools/minilua.py run . Testing/tools/test_arona_runtime.lua Testing/tests/rabbit.lua

To regenerate the converted data from your own copy of the archive, use Python 3 and Pillow.

    python3 Testing/tools/arona_skin.py BA_Arona_0.zip Hub/characters/arona.json

The conversion uses simplified colored parts, front pixel details and idle, walk and run clips. It omits drawing props and full texture wrapping.
