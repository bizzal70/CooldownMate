# CooldownMate

Every ability of yours that is on cooldown, in one bar you can drag anywhere. Each icon has the game's cooldown swirl and a countdown number, soonest ready first. For **World of Warcraft: Forever**.

## What it does

- **Missing buffs:** glowing icons above the bar for the self-buffs you should have up and don't (or that are running out), and gathering tracking that is off. Click one, or press its key (Key Bindings > AddOns > CooldownMate), to cast it. `/cmate buffs` turns it on or off. Works in any game language: the buff names come from the game itself.
- **Shows only what's cooling down.** Use an ability with a cooldown (Judgement, Charge, Frost Nova...) and its icon appears in the bar, counting down. When it is ready again, the icon goes. Spells without a cooldown, and the short wait every spell shares, never show.
- **Works with macros.** It follows the spells you cast, not your buttons, so a spell inside a macro (Holy Strike inside a rotation macro) shows too.
- **Works in fights.** In a fight the game hides cooldown lengths from addons. CooldownMate times the number from the spell's own cooldown, or from how long it lasted the last time it could see it.
- **Drag it anywhere.** It starts locked, just below the middle of the screen: unlock it in the options (or `/cmate unlock`), then drag the bar or any icon. With a controller (or without dragging), use **Move** in the options: Up, Down, Left and Right move it 10 points a press. Lock it to stop it moving and let clicks pass through it.
- **One icon per ability**, even if it sits on two bars.

## Options

New here? **How to use**, at the top of the options (or `/cmate how`), is one short page with the few things to know. It shows by itself the first time a new player opens the options.

Type `/cmate` or click the minimap button (a pocket watch):

- **Lock in place**: stops dragging; with nothing on cooldown the bar hides.
- **Show only in fights**
- **Countdown numbers**: on or off.
- **Look**: icons (a row of squares with a countdown) or bars (a timer bar each, with the spell's name and time left).
- **Size**: small, medium or large.
- **Grows**: to the right, to the left, downwards or upwards.
- **Show the minimap button**
- **Show sample cooldowns**: to see the bar and put it where you like.
- **Move**: Up, Down, Left, Right, 10 points a press (the D-pad reaches them). Sample cooldowns show if the bar would be hidden.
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

## Controller

With the game's controller menus on, a line under the window says what each button does right now, with pictures that match your controller (Xbox, PlayStation or Nintendo).

With a controller, tooltips keep off the window: beside it where there is room. Where there isn't, the button hints say **X Details**; X shows the tooltip under or over the row you're on, and X again puts it away.

## More from this author

Other small addons for World of Warcraft: Forever, all free:

- **[Bizzal's Forever Toolkit](https://www.curseforge.com/wow/addons/bizzals-forever-toolkit)** installs all of these at once with the CurseForge app, and shows in one window which you have, what each adds to the others, and when one needs updating.
- **[MailMate Forever](https://www.curseforge.com/wow/addons/mailmate-forever)** gives you a clean mail window: take everything in a press, and send to your own characters in a press.
- **[BagMate](https://www.curseforge.com/wow/addons/bagmate)** gives you a clean bank window and clean bags: move things in a press, put materials in all at once, and see what each of your characters keeps. Gear your SecondOpinion plan wants gets its own group.
- **[GatherLog](https://www.curseforge.com/wow/addons/gatherlog)** remembers ore, herbs, fishing pools, skinning spots, chests and rares across all your characters, and guides you back to the best spots.
- **[MouseTip](https://www.curseforge.com/wow/addons/mousetip)** shows tooltips at your mouse cursor, or in a corner of the screen when you use a controller.
- **[JunkMate](https://www.curseforge.com/wow/addons/junkmate)** sells junk and repairs at vendors, makes room for loot when your bags are full, and tidies your bank.
- **[AltGlance](https://www.curseforge.com/wow/addons/altglance)** shows all your characters at a glance: level, gold, rested and where you left them, with a profession planner that says what to send to whom.
- **[SwiftQuest](https://www.curseforge.com/wow/addons/swiftquest)** accepts quests and hands them in as soon as you talk to the quest giver, without ever choosing a reward for you, and points out which reward is an upgrade.
- **[SessionRecap](https://www.curseforge.com/wow/addons/sessionrecap)** keeps a running tally of your play session: gold, experience per hour, quests, gathering and loot.
- **[MacroKit](https://www.curseforge.com/wow/addons/macrokit)** adds ready-made macros for your class and spec, for all nine classes, and never overwrites your own.
- **[ZoomPad](https://www.curseforge.com/wow/addons/zoompad)** puts big + and - buttons on screen that zoom the camera, made for handheld touchscreens like the Legion Go and Steam Deck.
- **[GamepadMacros](https://www.curseforge.com/wow/addons/gamepadmacros)** adds ready-made macros for controller players, on a PC or a handheld like the Legion Go or Steam Deck: heal yourself, use a quest item, eat and drink, save and wear gear, leave a group, emotes.
- **[FDR - Flight Data Recorder](https://www.curseforge.com/wow/addons/fdr-flight-data-recorder)** times every flight-master flight and counts your next one down to landing.
- **[AuctionMate](https://www.curseforge.com/wow/addons/auctionmate)** gives you a clean auction house window: what to price things at, shopping lists, and which of your auctions are undercut. With SecondOpinion, its Upgrades tab shows the gear for sale that your AI picked.
- **[TalentMate](https://www.curseforge.com/wow/addons/talentmate)** picks a leveling talent build for your class and the tree you want, from Forever community guides, and says which talent to take with each new point, and why.
- **[SecondOpinion](https://www.curseforge.com/wow/addons/secondopinion)** records your fights, shows what to fix first with the evidence, and writes a report your own AI (Claude, ChatGPT, any chat) can coach you from. Its plan picks your gear: first at the auction house with AuctionMate, and grouped first in your bags with BagMate.
- **[RangeShade](https://www.curseforge.com/wow/addons/rangeshade)** shades action buttons red when your target is out of range, and flashes them when they're ready again.
