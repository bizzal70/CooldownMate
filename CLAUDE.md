# CooldownMate

A draggable bar of the player's abilities on cooldown, each with the game's swirl and a countdown. One addon, one repository: `bizzal70/CooldownMate`. Made 2026-12-05.

## Workflow

- **No local `.git` in Projects.** GitHub holds the history; work in a scratch clone.
- **Layout:** the addon's files sit at the top (`CooldownMate.toc`, `Core.lua`, `Bar.lua`, `Options.lua`, `MinimapButton.lua`, plus the shared `ErrorLog.lua`, `PadClose.lua`, `DPad.lua`). `tests/`, `tools/`, `.github/` are left out of the zip by `.pkgmeta`.
- **Tests:** `python tests/run.py` (Lua 5.1 via `lupa`, fake API in `tests/wow_stub.lua`, a copy of RangeShade's). It also fails on single-backslash texture paths.
- **Releases:** a `v*` tag runs the BigWigs packager. No CurseForge project yet: add `## X-Curse-Project-ID` to the TOC once there is one.

## How it works

- Same method as RangeShade's flash (Flash.lua): `hooksecurefunc` on each action button's Cooldown (`SetCooldown`, `SetCooldownFromDurationObject`, `SetCooldownDuration`, `Clear`) and `HookScript("OnCooldownDone")`. Buttons: the standard bar names plus an `EnumerateFrames` scan for any button with an `action` (the controller layout's buttons), again 2 s and 10 s after login.
- Secret values: nothing reads cooldown lengths from the API. The game's arguments are packed and handed unchanged to our own `CooldownFrameTemplate` swirl. When they are plain (out of a fight), start and duration are kept and the length is remembered per icon in `CooldownMateDB.learned`; in a fight the number is timed from that, else the swirl's own countdown numbers show (`SetHideCountdownNumbers(false)`).
- Under 2 s is the global cooldown: a plain one is ignored; a hidden one shows only once it has run 2 s (a GCD swirl ends first and its `OnCooldownDone` removes it).
- Keyed by icon texture, so one ability on two buttons shows once. `ns.Done(key)` drops an entry that ran out by our own clock and its button links, so a later swirl ending elsewhere doesn't hand it on.
- Not seen in game yet (2026-12-05): whether Forever calls `SetCooldown` or the duration-object form on action buttons, whether the values are secret in fights, and whether `GameTooltip:SetAction` works for the icon tooltips. `/cdm debug` counts readable vs hidden calls.
- Never `HideUIPanel` from addon code (controller taint); the Settings page's button only opens our window.
