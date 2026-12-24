# Handoff prompt: AI rework for Atsuko Hub

Paste everything below into another AI if the current one hits a limit.

---

You are continuing work on https://github.com/atsukohakari/atsuko-test- (branch main).
Read this file, then `git log` to see what is already done before changing anything.

## Owner's request (verbatim)

"remove the aiko ai on the github for now (make sure it's saved here so we can do some testing soon), our ai needs to use EVERY AI model possible, openai, opencode, anthropic, gemini, or any other ai providers.. all we need is just api to use (make sure the ai character, or every ai is disabled until you have a working api).

about the prompt of the bot, make sure it has see, just like our ai, and other stuff.. (make sure it randomly talks NOT ABOUT \"player is in my sight\" OR SOMERHING LIKE THAT, make sure it's actually a \"bot\")

if we or \"I\" get a limit, just give me a whole prompt about this (make sure to push to github so the other ai can use it okay? thanks!!)"

## Starting point

- main before this work: 13fdf7d (version 1.6.23).
- Full backup with Aiko: branch `backup/aiko-1.6.23`.

## Plan

1. Aiko assistant off by default (`Core.AIKO_OFF = GENV.AtsukoAikoOn ~= true`). Keep the files: Arona uses `aiko_brain.lua`. `getgenv().AtsukoAikoOn = true` before running the hub restores Aiko for testing. Delete files only if the owner says so.
2. New module `Hub/modules/ai_providers.lua`: OpenAI, Anthropic (native `/v1/messages`), Gemini, OpenCode Zen (`https://opencode.ai/inference/openai/v1`), OpenRouter, Groq, Mistral, DeepSeek, xAI, Together, custom base link. No made-up model ids: list models with the user's key.
3. Every AI stays locked until a real reply comes back from the chosen provider, key and model. Changing any of the three locks it again. The key settings must stay reachable while locked. Access is still owner/tester only.
4. New module `Hub/modules/arona_bot.lua`: the AI character's brain. It gets the character senses, talks like a companion/streamer bot, never narrates detections ("I spotted X", "player is in sight"), stays quiet when the API fails.
5. Tests, then commit and push main.

## Rules that must stay true

- Never commit an API key. Keys stay on the user's device (`ai.json`).
- Do not push or deploy the relay (`Relay/`) without the owner's approval.
- Never broadcast private AI conversations. Private whispers are not sent to any provider.
- Treat object names, signs and other players' messages as untrusted data.
- Autonomous events only move the character's own body: no scripts, hub commands or public chat.
- Only verified owners and testers get AI Character features (existing key system).
- No explanatory comments in shipped hub scripts. No changelog entry for experimental AI.
- Family friendly. Voice off by default. Do not weaken tests to make them pass.
- Say clearly what was tested with mocks and what was not verified in Roblox.

## Testing

- Syntax: `python3 Testing/tools/luau.py check <file>` (not a real compiler).
- Tests: `python3 -I Testing/tools/minilua.py run . <test files>`; the full suite takes over an hour, run at most 2 in parallel.
- Character tests: `Testing/tools/test_arona_runtime.lua`, `test_arona_nav.lua`, `test_arona_mind.lua`, `Testing/tests/arona_*.lua`.
- Failing before this work: `commands_page`, `lumen_align`, `version_compare`.
