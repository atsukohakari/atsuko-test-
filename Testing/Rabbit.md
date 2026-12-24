# Rabbit 01 test

Use the branch copy of Hub/AtsukoHub.lua. It points at the test branch for its modules. Return to the main build after testing.

1. Download rabbit1.json from the private preview or build it locally below.
2. Place it beside the hub settings as `Atsuko Hub/rabbit1.json`.
3. Open the test build with existing owner or tester access. Enter `rabbit` in the command bar. Use `unrabbit` to stop.
4. Walk, turn, stop, respawn, and talk to Aiko if available. Look for following, idle motion, a listening turn, thinking tilt and speaking nod. Check frame rate before and after.

The companion is cosmetic and local. It does not navigate obstacles, replace the avatar or replicate to other players. The hub checks access at command registration and startup. Client-side checks cannot enforce confidentiality against someone editing their copy.

## Rebuild the data

Use the [pinned Rabbit archive](https://github.com/Elaina69/Yes-Steve-Model-Repo/blob/1749b46467acea11694891c01ede24914b22dc6c/Uncategorized/_Rabbit_1.zip). The converter reads geometry, idle and walk rotations, and rabbit1.png only. It omits weapon subtrees and most alternate expressions. It samples one color per box, so UV details and transparency differ. Blinks, head movement, mouth selection and spring motion are procedural.

Run from the repository root with Python 3 and Pillow installed.

```sh
python3 Testing/tools/rabbit_skin.py _Rabbit_1.zip Testing/rabbit1.json
python3 -I Testing/tools/minilua.py run . Testing/tests/rabbit.lua Testing/tools/test_rabbit_runtime.lua
```

Keep the generated skin data out of git. The mock checks data loading, frame submission and cleanup. Live performance needs testing in Roblox.
