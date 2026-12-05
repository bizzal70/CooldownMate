# CooldownMate

A draggable bar of the player's abilities on cooldown, each with the game's swirl and a countdown. One addon, one repository: `bizzal70/CooldownMate`. Made 2026-12-05.

## Workflow

- **No local `.git` in Projects.** GitHub holds the history; work in a scratch clone.
- **Layout:** the addon's files sit at the top (`CooldownMate.toc`, `Core.lua`, `Bar.lua`, `Options.lua`, `MinimapButton.lua`, plus the shared `ErrorLog.lua`, `PadClose.lua`, `DPad.lua`). `tests/`, `tools/`, `.github/` are left out of the zip by `.pkgmeta`.
- **Tests:** `python tests/run.py` (Lua 5.1 via `lupa`, fake API in `tests/wow_stub.lua`, a copy of RangeShade's). It also fails on single-backslash texture paths.
- **Releases:** a `v*` tag runs the BigWigs packager. No CurseForge project yet: add `## X-Curse-Project-ID` to the TOC once there is one.

## How it works

- Since 0.1.0-test3 it follows casts, not buttons: `UNIT_SPELLCAST_SUCCEEDED` (player) gives the spell ID; `ns.Check` asks `C_Spell.GetSpellCooldown` right away and 0.2 s later. Readable: shown if duration >= 2 s and not `isOnGCD`; the length is remembered in `CooldownMateDB.learned[spellID]`. Hidden (secret) values: shown only on a cast, timed from `GetSpellBaseCooldown` or the remembered length; the swirl gets `C_Spell.GetSpellCooldownDuration`'s object if there is one, else the values as given. `SPELL_UPDATE_COOLDOWN` re-checks what's shown (a reset removes it). Entries expire when their time is up.
- 0.1.0-test1 hooked action buttons' Cooldown widgets (RangeShade's method). In game that filled the bar with every spell and left Judgement stuck: dropped.
- The test log (`Log.lua`, `CooldownMateDB.log`, on unless `/cmate log` turns it off) records each CHECK with start/duration/gcd/base/learned, the decision, and each change of the bar.
- Not seen in game yet (2026-12-05): whether the cast event's spell ID or the cooldown values are hidden in fights, and whether `GetSpellBaseCooldown` has data for Forever's spells. The log answers all three.
- Never `HideUIPanel` from addon code (controller taint); the Settings page's button only opens our window.
