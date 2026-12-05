# CooldownMate

Every ability of yours that is on cooldown, in one bar you can drag anywhere. Each icon has the game's cooldown swirl and a countdown number, soonest ready first. For **World of Warcraft: Forever**.

## What it does

- **Shows what's cooling down.** Use an ability with a cooldown (Judgement, Charge, Frost Nova...) and its icon appears in the bar, counting down. When it is ready again, the icon goes.
- **Leaves the global cooldown out.** The short wait every spell shares is not shown, only real cooldowns.
- **Works in fights.** In a fight the game hides cooldown lengths from addons. CooldownMate copies each action button's own swirl, so the game still draws it, and times the number from how long that cooldown lasted the last time it could see it. If it has never seen that cooldown before, the game's own numbers show instead.
- **Drag it anywhere.** Unlocked, drag the bar or any icon. Lock it to stop it moving and let clicks pass through it.
- **One icon per ability**, even if it sits on two bars.

## Options

Type `/cdm` or click the minimap button (a pocket watch):

- **Lock in place**: stops dragging; with nothing on cooldown the bar hides.
- **Show only in fights**
- **Countdown numbers**: on or off.
- **Icon size**: small, medium or large.
- **Grows**: to the right, to the left, downwards or upwards.
- **Show the minimap button**
- **Show sample cooldowns**: to see the bar and put it where you like.
- **Put the bar back in the middle**

## Commands

- `/cdm` (or `/cooldownmate`): the options
- `/cdm lock`, `/cdm unlock`
- `/cdm test`: sample cooldowns
- `/cdm reset`: the bar back to the middle
- `/cdm button`: show or hide the minimap button
- `/cdm find`: look for action buttons again (after changing bar addons)
- `/cdm debug`: what CooldownMate can see, for a bug report
- `/cdm errors`: any errors it noted

## Limits

- It follows what is on your action bars. An ability that isn't on a bar isn't seen.
- The first time an ability goes on cooldown in a fight, CooldownMate may not know its length yet; the game's own numbers show until it does.
