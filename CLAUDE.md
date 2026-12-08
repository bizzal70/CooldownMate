# CooldownMate

A draggable bar of the player's abilities on cooldown, each with the game's swirl and a countdown. One addon, one repository: `bizzal70/CooldownMate`. Made 2026-12-05.

## Workflow

- **No local `.git` in Projects.** GitHub holds the history; work in a scratch clone.
- **Layout:** the addon's files sit at the top (`CooldownMate.toc`, `Core.lua`, `Bar.lua`, `Options.lua`, `MinimapButton.lua`, plus the shared `ErrorLog.lua`, `PadClose.lua`, `DPad.lua`). `tests/`, `tools/`, `.github/` are left out of the zip by `.pkgmeta`.
- **Tests:** `python tests/run.py` (Lua 5.1 via `lupa`, fake API in `tests/wow_stub.lua`, a copy of RangeShade's). It also fails on single-backslash texture paths.
- **Releases:** a `v*` tag runs the BigWigs packager. CurseForge project 1854791 (created 2026-12-05; MIT, Combat + Action Bars + HUDs).

## How it works

- Since 0.1.0-test3 it follows casts, not buttons: `UNIT_SPELLCAST_SUCCEEDED` (player) gives the spell ID; `ns.Check` asks `C_Spell.GetSpellCooldown` right away and 0.2 s later. Readable: shown if duration >= 2 s and not `isOnGCD`; the length is remembered in `CooldownMateDB.learned[spellID]`. Hidden (secret) values: shown only on a cast, timed from `GetSpellBaseCooldown` or the remembered length; the swirl gets `C_Spell.GetSpellCooldownDuration`'s object if there is one, else the values as given. `SPELL_UPDATE_COOLDOWN` re-checks what's shown (a reset removes it). Entries expire when their time is up.
- 0.1.0-test1 hooked action buttons' Cooldown widgets (RangeShade's method). In game that filled the bar with every spell and left Judgement stuck: dropped.
- The test log (`Log.lua`, `CooldownMateDB.log`, off since 0.1.0 unless `/cmate log` turns it on) records each CHECK with start/duration/gcd/base/learned, the decision, and each change of the bar.
- Seen in game (2026-12-05): in fights start/duration are secret, `isOnGCD` and the cast event's spell ID are readable, `GetSpellBaseCooldown` gives 10 s for Judgement and Holy Strike (nil for seals).
- Never `HideUIPanel` from addon code (controller taint); the Settings page's button only opens our window.
- Missing buffs (0.2.0, `Buffs.lua`, from MacroKit's Buffs.lua): secure `CooldownMateBuff<n>` buttons in `CooldownMateBuffRow`, placed out of combat above the bar from its GetLeft/GetTop (below when growing up). Not anchored to the bar: a protected button anchored to it would block the bar's in-combat resizing. `CooldownMate_ShowsBuffs()` tells MacroKit 0.21.0+ to hide its row. Key binding `CLICK CooldownMateBuff1:LeftButton` (Bindings.xml); button 1 exists from load.
