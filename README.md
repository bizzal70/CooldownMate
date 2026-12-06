# CooldownMate

Every ability of yours that is on cooldown, in one bar you can drag anywhere. Each icon has the game's cooldown swirl and a countdown number, soonest ready first. For **World of Warcraft: Forever**.

## What it does

- **Shows only what's cooling down.** Use an ability with a cooldown (Judgement, Charge, Frost Nova...) and its icon appears in the bar, counting down. When it is ready again, the icon goes. Spells without a cooldown, and the short wait every spell shares, never show.
- **Works with macros.** It follows the spells you cast, not your buttons, so a spell inside a macro (Holy Strike inside a rotation macro) shows too.
- **Works in fights.** In a fight the game hides cooldown lengths from addons. CooldownMate times the number from the spell's own cooldown, or from how long it lasted the last time it could see it.
- **Drag it anywhere.** Unlocked, drag the bar or any icon. Lock it to stop it moving and let clicks pass through it.
- **One icon per ability**, even if it sits on two bars.

## Options

Type `/cmate` or click the minimap button (a pocket watch):

- **Lock in place**: stops dragging; with nothing on cooldown the bar hides.
- **Show only in fights**
- **Countdown numbers**: on or off.
- **Look**: icons (a row of squares with a countdown) or bars (a timer bar each, with the spell's name and time left).
- **Size**: small, medium or large.
- **Grows**: to the right, to the left, downwards or upwards.
- **Show the minimap button**
- **Show sample cooldowns**: to see the bar and put it where you like.
- **Put the bar back in the middle**

## Commands

- `/cmate` (or `/cooldownmate`): the options
- `/cmate lock`, `/cmate unlock`
- `/cmate bars`, `/cmate icons`: the bars look or the icons look
- `/cmate test`: sample cooldowns
- `/cmate reset`: the bar back to the middle
- `/cmate button`: show or hide the minimap button
- `/cmate debug`: what CooldownMate can see, for a bug report
- `/cmate errors`: any errors it noted
- `/cmate log`: record a log of what it saw, for a bug report (off unless turned on)

## Limits

- Spells only, for now: not items or trinkets.
- If the game hides a spell's cooldown in a fight and CooldownMate has never seen its length, it can't show it that time. Using it once out of a fight teaches it.
