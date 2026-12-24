# Arona test build

The ysm-rabbit-test branch enables AI for owners and testers outside safe mode. The companion starts off. Turn on **Settings → AI → Arona AI companion** or use the command bar with `arona`. Disable **Explore nearby terrain** to switch to following. Use `unarona` to remove her.

Try `askarona what do you see?` for a local observation. Arona senses the ground and checks for obstacles using Roblox casts. Other questions use the existing Aiko chat configuration and may reach its configured provider. The companion command disables action execution. Replies from the AI tab also appear above her head. Only the local client sees the character and bubbles. Voice output and the voice connection are disabled while Arona is active.

## Skin setup for a source checkout

The private build includes the converted skin. For a checkout, install Python 3 and Pillow and run these commands from the repository root with your own copy of the archive.

    python3 Testing/tools/arona_skin.py BA_Arona_0.zip Testing/arona.json
    python3 -I Testing/tools/minilua.py run . Testing/tools/test_arona_runtime.lua Testing/tests/rabbit.lua

Copy the generated file to `Atsuko Hub/arona.json` beside the hub settings. Keep the skin out of source control. This conversion uses simplified colored parts, front pixel details and idle, walk and run clips. It omits drawing props and full texture wrapping.
