# CooldownMate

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
