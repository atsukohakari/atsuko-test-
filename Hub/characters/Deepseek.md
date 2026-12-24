# Deepseek

In the ai-rework build, open AI Characters in settings, select Deepseek and enable AI Character. The same owner or tester key and verified AI connection used for Arona are required. Both bodies use Aiko and share memory. Switching bodies restarts the active character and clears the current movement order.

Use Hub Chat or the Hub command bar for local whispers. Try `/w Deepseek stay`, followed by `/w Deepseek wave`, `/w Deepseek dance`, `/w Deepseek sit` or `/w Deepseek jumping jacks`. Emotes play once while idle. Walking or jumping interrupts them. Nearby authorized users running a compatible build can see movements through the character relay. The relay carries no whisper text.

## Asset credits

Adapted from Big_deepseek_unpacked.zip. Original model by 流风_LF of 映素作坊, animation adaptation by 艾雷克亚 and translation by vV_CL. The original model and the adapted deepseek.json are licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

This adaptation uses the primary rig, sampled texture colors, selected front details and eight clips with numeric rotation and translation tracks. The Hub uses rigid parts, linear interpolation and procedural tail motion. YSM expressions, stretch tracks, alternate costume geometry and Minecraft physics are omitted. Navigation drives jump height.

To regenerate the data with Python 3 and Pillow installed, run `python3 Testing/tools/deepseek_skin.py /path/to/Big_deepseek_unpacked.zip` from the repository root.
