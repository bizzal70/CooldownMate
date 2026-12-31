# CooldownMate

## 0.6.1

- **Easier to find in the game's addon list:** it now sits under one heading with the other addons, Bizzal's Forever Toolkit.

## 0.6.0

- **New: How to use.** One short page with pictures: what shows on screen, moving it, changing how it looks, and missing buffs. New players see it once, the first time they open the options. Everyone can open it with **How to use** at the top of the options, or `/cmate how`.
- **Your controller's own button names everywhere:** PlayStation and Nintendo controllers get their own button names in CooldownMate's texts.
- New file: needs a full restart of the game (not just /reload).

## 0.5.1

- **New players are told what CooldownMate does** the first time they log in with it, and where its options are. If you already use it, nothing changes.

## 0.5.0

- **With a controller, tooltips no longer cover the window.** With room beside the window, the tooltip sits there. With no room, as on a handheld, the list stays clear and the line of button hints says **X Details**: X shows the tooltip under or over the row you're on, and keeps showing it as you move. X again puts it away. X keeps its usual job when there is nothing to show.
- **The game's "Equipped" tooltip no longer lies on top of the window** unless you hold Shift or asked for details with X.

## 0.4.0

- **With a controller, a line under the window says what each button does right now,** and changes as you move. The pictures match your controller: Cross and Circle on PlayStation, A and B on Xbox, Nintendo's own letters. They only show while the game's controller cursor is on the window.
- New file: needs a full restart of the game (not just /reload).

## 0.3.4

- **Druids are no longer asked to cast Omen of Clarity.** It is a passive in Forever, so its icon above the bar could never be cleared.

## 0.3.3

- **B, A, X and Y no longer stop working after you close a window by touching the screen.** Back on the controller, the closed window still held them.

## 0.3.2

- The minimap button's tooltip goes away when you press the button, so it no longer covers the window it opens (seen with a controller).

## 0.3.1

- Chat lines now start with the suite's gold-brown name color, the same as the rest of Bizzal's Forever addons. (it was teal).
- With a controller, B closes the loot window again while one of CooldownMate's windows is open (it used to close CooldownMate's window and leave the loot up).
- Missing buffs work in any game language: the buff, tracking and spell names now come from the game itself (one Forever spell ID each, from Wowhead's WoW Forever pages), so German, French and other clients see and cast the right buffs. English clients are unchanged.
- **Sanctity Aura counts as an aura,** so a Retribution paladin running it is no longer told an aura is missing.
- Under the hood: the shared controller files (PadClose.lua, DPad.lua) are now the same in every addon of the suite.
- Under the hood: README's "More from this author" list refreshed (handhelds like the Legion Go, current descriptions).
- **The addon list's description mentions the missing buffs** shown above the bar. Under the hood: README's "More from this author" list refreshed.
- Under the hood: a German-client test (tests/test_buffs_lang.lua), plus a check that every Forever spell in the lists has an ID.
- Under the hood: when something inside the addon goes wrong, the error log keeps every answer the code was giving back (a function returning a gap, like 1, nil, 3, lost the 3).

## 0.3.0

- **Move the bar without a mouse.** The options have a **Move** row: Up, Down, Left and Right move the bar 10 points a press, and the controller's D-pad reaches them. If the bar would be hidden (locked with nothing on cooldown), sample cooldowns show so you can see where it goes. **Put the bar back in the middle** is just below.
- **The button in Options > AddOns closes the game's Settings first**, so CooldownMate's options no longer open hidden behind it.
- **/cmate help** lists errors once (it was there twice) and now lists **/cmate log**.
- **Smoother in fights:** the missing-buffs row is looked at no more than four times a second when your buffs change in a burst, and only sets up an icon again when its spell changes. The bar is no longer redrawn on every cooldown update from the game; it still goes at once when a cooldown ends early.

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
