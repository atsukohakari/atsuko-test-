# AI Character on main

The hub enables AI for owners and testers outside safe mode. The companion starts off. Turn on **Settings → AI → AI Character** or use the command bar with `aicharacter` or `arona`. Disable **Explore nearby terrain** to switch to following. Use `unarona` to remove her.

Try `askarona what do you see?` for a local observation. Arona senses the ground and checks for obstacles using Roblox casts. Other questions use the existing Aiko chat configuration and may reach its configured provider. The companion command disables action execution. Replies from the AI tab also appear above her head. Only the local client sees chat bubbles. Voice output and the voice connection are disabled while Arona is active.

## Same-server visibility

Everyone running this build with the skin can see nearby characters, including viewers without a tester key. Only owners and testers can turn on their own character. Both clients need WebSocket support, the same hub relay, and a nonempty Roblox JobId. Settings shows whether the relay is connected. Characters outside 180 studs are hidden to limit rendering cost.

The relay uses a room and numeric player aliases derived from the server instance. Pose packets contain the skin ID, offset relative to the player, facing and movement mode. No chat, model files or commands are sent over this channel. The relay does not authenticate player identities. Treat these replicas as purely cosmetic. A modified client could spoof a pose.

## Skin setup for a source checkout

The private skin bundle includes the converted skin. The main loader reads it from the hub settings folder. For a checkout, install Python 3 and Pillow and run these commands from the repository root with your own copy of the archive.

    python3 Testing/tools/arona_skin.py BA_Arona_0.zip Testing/arona.json
    python3 -I Testing/tools/minilua.py run . Testing/tools/test_arona_runtime.lua Testing/tests/rabbit.lua

Copy the generated file to `Atsuko Hub/arona.json` beside the hub settings. Keep the skin out of source control. This conversion uses simplified colored parts, front pixel details and idle, walk and run clips. It omits drawing props and full texture wrapping.
