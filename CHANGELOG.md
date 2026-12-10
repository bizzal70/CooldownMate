# CooldownMate

## 0.2.1

- **Paladins: Blessing of Light and Salvation count.** With either one on you (or its Greater version, or Greater Sanctuary), the missing-buffs row no longer asks you to cast Might.

## 0.2.0

- **Missing buffs above the bar.** Glowing icons for the self-buffs you should have up and don't (your blessing and aura, armor, Fortitude, Inner Fire, shields, aspects, Battle Shout and more), or that are about to run out, plus gathering tracking that is off. Click one to cast it. Any blessing, aura, armor or aspect counts, so your choice is respected.
- **A key for it:** Key Bindings > AddOns > CooldownMate > Cast a missing buff (handy on a controller).
- Options: "Show missing buffs" and "Include gathering tracking"; `/cmate buffs` turns it on or off.
- In a fight the row stays as it was (the game allows no change then); a clicked icon still hides at once.
- With MacroKit 0.21.0+, MacroKit's own missing-buffs row hides while this one is on.

## 0.1.4

- **Cooldowns stay on the bar from one enemy to the next.** Pulling the next enemy with another spell (its global cooldown) no longer takes a cooldown off the bar while it is still running.
- **Cast again in a fight, it counts from the new cast.** Before, a spell cast again while its old icon still showed kept the old countdown, and then went away while it was really on cooldown.

## 0.1.3

- **A fresh install starts locked,** so there's no empty drag strip on screen until you want to move the bar. Unlock it in the options or with `/cmate unlock`. If you already unlocked or locked it, your choice stays.

## 0.1.2

- **The controller cursor does less in the background:** it only looks the window over while a controller is in use, and once a second (not four times) while it stays on one button.
- **The shared controller fixes the other addons got on 4 Dec:** the game's yellow pointer is put away if it stays on screen after a window closes.

## 0.1.1

- **Lighter in fights:** the bar no longer re-sizes and re-places every icon ten times a second (only when what it shows changes), and the test log's lines are only written when the log is on. Errors from other addons cost less.

## 0.1.0

First release.
- **Only real cooldowns**, in a bar you can drag anywhere: use an ability with a cooldown (Judgement, Charge, Frost Nova...) and it appears, counting down, and goes when it is ready. Spells without a cooldown, and the short wait every spell shares, never show.
- **Works with macros**: it follows the spells you cast, so a spell inside a macro shows too.
- **Works in fights**, where the game hides cooldown lengths from addons: it times them from the spell's own cooldown.
- **Two looks**: icons with a swirl and a countdown, or timer bars with the spell's name and time left.
- Lock in place, show only in fights, countdown numbers, size, which way it grows, sample cooldowns (on and off), minimap button. Type /cmate.

## 0.1.0-test6

- **Sample cooldowns switch on and off.** The options button (and `/cmate test`) shows them, and a second click hides them at once instead of waiting for them to run out.

## 0.1.0-test5

- **The command is now `/cmate`** (or `/cooldownmate`). `/cdm` is the game's own: it opens its Cooldown Settings, so CooldownMate's options and commands never came up.

## 0.1.0-test4

- **New look: bars.** A timer bar for each cooldown, with the spell's name and the time left, emptying as it runs (like Forever Cooldown Bars). Choose it under Look in the options, or type `/cmate bars` (`/cmate icons` goes back).

## 0.1.0-test3

- **Only real cooldowns.** It now follows the spells you cast and asks the game about each one, instead of watching every action button, which filled the bar with every spell after each global cooldown.
- Spells cast from inside a macro show too.
- A test log (on in test builds, `/cmate log` to turn off) of every cast, what the game said about its cooldown, and what the bar showed.

## 0.1.0-test1

First test build.
- A bar of your abilities on cooldown, each with the game's swirl and a countdown, soonest ready first.
- The global cooldown is left out; one icon per ability even if it is on two bars.
- Works in fights: the game's swirl is copied as it is, and the number is timed from the last time that cooldown could be read.
- Drag it anywhere; lock it in place; show only in fights; icon size; which way it grows; sample cooldowns; minimap button.
