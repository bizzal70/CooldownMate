-- CooldownMate end to end against the fake API: spells you cast that go on
-- a real cooldown show in the bar with a countdown, and nothing else does;
-- the options, minimap button, commands and test log work.
local function check(cond, what) if not cond then error("CHECK FAILED: " .. what, 2) end; io.write("pass  ", what, "\n") end
local function RunAfters() local list = AFTERS; AFTERS = {}; for _, fn in ipairs(list) do fn() end end

-- Our own swirls remember what they were given.
local baseCreate = CreateFrame
CreateFrame = function(kind, name, parent, template)
    local f = baseCreate(kind, name, parent, template)
    if kind == "Cooldown" then
        rawset(f, "SetCooldown", function(self, s, d) self.__cd = { s, d } end)
        rawset(f, "Clear", function(self) self.__cd = nil end)
        rawset(f, "SetHideCountdownNumbers", function(self, v) self.__hideNumbers = v end)
    end
    return f
end

-- The spells: name, icon, base cooldown (ms), and their cooldown right now.
local JUDGEMENT, STRIKE, SEAL, HAMMER, MYSTERY = 20271, 678, 20154, 853, 999
local SPELLS = {
    [JUDGEMENT] = { "Judgement", "icon-judgement", 10000 },
    [STRIKE] = { "Holy Strike", "icon-strike", 0 },          -- Forever's base data may say nothing
    [SEAL] = { "Seal of Righteousness", "icon-seal", 0 },
    [HAMMER] = { "Hammer of Justice", "icon-hammer", 60000 },
    [MYSTERY] = { "Mystery", "icon-mystery", 0 },
}
local CD = {}   -- spellID -> { startTime, duration, isOnGCD }
-- In a fight the game hides cooldown values: here, stand-ins only the
-- swirl may take (nothing else can read them).
local HIDE = false
local function Hidden(v) if HIDE then return { secret = v } end return v end
issecretvalue = function(v) return type(v) == "table" and v.secret ~= nil end
C_Spell = {
    GetSpellName = function(id) return SPELLS[id] and SPELLS[id][1] end,
    GetSpellTexture = function(id) return SPELLS[id] and SPELLS[id][2] end,
    GetSpellCooldown = function(id)
        local c = CD[id] or { startTime = 0, duration = 0, isOnGCD = false }
        return { startTime = Hidden(c.startTime), duration = Hidden(c.duration), isOnGCD = Hidden(c.isOnGCD), isEnabled = true }
    end,
}
GetSpellBaseCooldown = function(id) return SPELLS[id] and SPELLS[id][3] or 0, 1500 end
local function Cast(id, duration, gcd)
    CD[id] = { startTime = NOW, duration = duration, isOnGCD = gcd or false }
    Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", id)
    RunAfters()
end

local ns = LoadAddon(ADDON_DIR, "CooldownMate")
Fire("ADDON_LOADED", "CooldownMate")
check(not ns.LogOn(), "the log is off to begin with")
ns.db.logging = true
Fire("PLAYER_LOGIN")
local bar = CooldownMateBar

local function Shown()
    local list = {}
    for _, f in ipairs(Frames()) do
        if rawget(f, "entry") and f.__shown and f.texture then list[#list + 1] = f end
    end
    table.sort(list, function(a, b) return (a.entry.left or 1e9) < (b.entry.left or 1e9) end)
    return list
end
local function Tick(seconds)
    NOW = NOW + seconds
    ns.Refresh()
end

-- 1. Locked at first (a fresh install shows no drag strip); unlocked and
-- with nothing on cooldown, a strip to drag.
check(ns.db.locked and not bar.__shown, "a fresh install starts locked, with nothing showing")
SlashCmdList.COOLDOWNMATE("unlock")
check(bar.__shown and not ns.db.locked, "unlocked and empty, the bar shows a strip to drag")

-- 2. Judgement, 10 seconds: shown, counting down.
Cast(JUDGEMENT, 10)
local icons = Shown()
check(#icons == 1 and icons[1].entry.texture == "icon-judgement", "a spell on cooldown gets an icon")
do
    local icon, sized = icons[1], 0
    local SetSize = icon.SetSize
    rawset(icon, "SetSize", function(self, ...) sized = sized + 1; return SetSize(self, ...) end)
    Tick(0.1); Tick(0.1)
    check(sized == 0, "counting down ten times a second doesn't size and place the icons again")
    rawset(icon, "SetSize", nil)
end
check(icons[1].text.__text == "10", "with its countdown: " .. tostring(icons[1].text.__text))
check(icons[1].cooldown.__cd and icons[1].cooldown.__cd[2] == 10, "and a swirl with the game's values")

-- 3. Only the global cooldown, or none at all: never shown.
Cast(STRIKE, 1.5, true)
Cast(SEAL, 1.5)
Cast(MYSTERY, 0)
check(#Shown() == 1, "spells with only the global cooldown, or none, are not shown (no bar full of spells)")

-- 4. Holy Strike with a real cooldown (cast from inside a macro: no button needed).
Cast(STRIKE, 6)
icons = Shown()
check(#icons == 2 and icons[1].entry.name == "Holy Strike", "a spell cast from a macro shows too, soonest ready first")
check(icons[1].__point[1] == "LEFT" and icons[2].__point[4] == ns.Size().px + 4, "laid out to the right")
Tick(4)
check(Shown()[1].text.__text == "2.0" and Shown()[2].text.__text == "6", "the numbers count down: " .. Shown()[1].text.__text .. ", " .. Shown()[2].text.__text)
Tick(2.1)
check(#Shown() == 1 and Shown()[1].entry.name == "Judgement", "Holy Strike goes when it's ready")
Tick(4)
check(#Shown() == 0, "and Judgement too")
check(ns.db.learned[JUDGEMENT] == 10 and ns.db.learned[STRIKE] == 6, "their lengths are remembered for fights")

-- 5. A cooldown that ends early (a reset): gone at the next update.
Cast(HAMMER, 60)
check(#Shown() == 1, "Hammer of Justice shows")
CD[HAMMER] = { startTime = 0, duration = 0 }
Fire("SPELL_UPDATE_COOLDOWN")
check(#Shown() == 0, "reset early: gone at once")

-- 6. In a fight with the values hidden: timed from what is known.
HIDE = true
IN_COMBAT = true
GetSpellBaseCooldown = function(id) return SPELLS[id] and SPELLS[id][3] or 0, 1500 end
Cast(STRIKE, 6)
Cast(HAMMER, 60)
Cast(MYSTERY, 1.5, true)
icons = Shown()
check(#icons == 2, "hidden values: spells with a known cooldown show, an unknown one doesn't: " .. #icons)
check(icons[1].entry.name == "Holy Strike" and icons[1].text.__text == "6", "Holy Strike timed from last time: " .. tostring(icons[1].text.__text))
check(math.abs(icons[2].entry.left - 60) < 0.5 and icons[2].entry.length == 60, "Hammer from its base cooldown: " .. tostring(icons[2].entry.left))
check(icons[1].cooldown.__cd ~= nil, "the swirl still gets the game's values")
Fire("SPELL_UPDATE_COOLDOWN")
check(#Shown() == 2, "an update with hidden values keeps them")
Tick(6.1)
check(#Shown() == 1, "Holy Strike goes when its time is up")
Tick(55)
check(#Shown() == 0, "and Hammer too")
HIDE = false
IN_COMBAT = false

-- 6b. Between pulls: the next spell's global cooldown doesn't take away a
-- cooldown that's still running.
Cast(JUDGEMENT, 10)
Tick(2)
CD[JUDGEMENT] = { startTime = NOW, duration = 1.5, isOnGCD = true }
Fire("SPELL_UPDATE_COOLDOWN")
check(#Shown() == 1 and Shown()[1].entry.name == "Judgement", "the global cooldown of the next pull keeps Judgement on the bar")
CD[JUDGEMENT] = { startTime = 0, duration = 0, isOnGCD = false }
Fire("SPELL_UPDATE_COOLDOWN")
check(#Shown() == 0, "and it still goes when the game says it's ready")

-- 6c. In a fight, cast again on the next enemy: it starts over.
HIDE = true
IN_COMBAT = true
Cast(STRIKE, 6)
Tick(5.2)
Cast(STRIKE, 6)
Tick(0.2)
ns.Check(STRIKE, "cast")
Tick(1.8)
check(#Shown() == 1 and math.abs(Shown()[1].entry.left - 4) < 0.3, "cast again in a fight, it counts from the new cast (a second look a moment later changes nothing): " .. tostring(Shown()[1] and Shown()[1].entry.left))
Tick(4.1)
check(#Shown() == 0, "and goes when its time is up")
HIDE = false
IN_COMBAT = false

-- 7. Locked and empty: hidden.
SlashCmdList.COOLDOWNMATE("lock")
check(ns.db.locked and not bar.__shown, "locked with nothing on cooldown, the bar hides")
Cast(JUDGEMENT, 10)
check(bar.__shown, "and shows when something is on cooldown")

-- 8. Only in fights.
ns.db.onlyInFights = true
ns.Refresh()
check(not bar.__shown, "only in fights: hidden out of a fight")
IN_COMBAT = true
ns.Refresh()
check(bar.__shown, "shown in one")
IN_COMBAT = false
ns.db.onlyInFights = false
Tick(11)

-- 9. The bars look: a timer bar each, with the spell's name and time left,
-- stacked downwards.
SlashCmdList.COOLDOWNMATE("bars")
check(ns.Look().key == "bars", "/cmate bars switches to the bars look")
Cast(JUDGEMENT, 10)
Cast(HAMMER, 60)
icons = Shown()
check(#icons == 2 and icons[1].timer.__shown and icons[1].label.__text == "Judgement" and icons[1].time.__text == "10",
    "each cooldown gets a bar with its name and time: " .. tostring(icons[1].label.__text) .. " " .. tostring(icons[1].time.__text))
check(not icons[1].text.__shown, "no big number on the picture then")
check(icons[2].__point[1] == "TOP" and icons[2].__point[5] == -(28 + 4), "bars stack downwards: " .. tostring(icons[2].__point[5]))
local filled
icons[1].timer.SetValue = function(_, v) filled = v end
Tick(5)
check(math.abs(filled - 0.5) < 0.01, "the bar empties as time runs: " .. tostring(filled))
SlashCmdList.COOLDOWNMATE("icons")
icons = Shown()
check(not icons[1].timer.__shown and icons[1].text.__shown, "/cmate icons goes back to the icons")
Tick(60)
check(#Shown() == 0, "both run out")

-- 10. Samples and moving.
SlashCmdList.COOLDOWNMATE("test")
check(#Shown() == 4, "/cmate test shows four sample cooldowns")
SlashCmdList.COOLDOWNMATE("test")
check(#Shown() == 0, "and again hides them at once")
SlashCmdList.COOLDOWNMATE("test")
Tick(91)
check(#Shown() == 0, "left alone, they run out")
SlashCmdList.COOLDOWNMATE("unlock")
bar.__scripts.OnDragStop(bar)
check(type(ns.db.point) == "table" and ns.db.point[1] == "CENTER", "dragging saves where the bar is")
SlashCmdList.COOLDOWNMATE("reset")
check(ns.db.point == nil and bar.__point[4] == 0 and bar.__point[5] == -180, "/cmate reset puts it back")

-- 11. Numbers.
check(ns.FormatSeconds(125) == "3m" and ns.FormatSeconds(59.2) == "60" and ns.FormatSeconds(2.04) == "2.0",
    "numbers read as minutes, seconds, and tenths at the end")

-- 12. The options window.
SlashCmdList.COOLDOWNMATE("")
local window = CooldownMateOptions
check(window and window.__shown, "/cmate opens the options")
local rows = {}
for _, f in ipairs(Frames()) do if rawget(f, "label") and f.__scripts.OnClick then rows[f.label.__text] = f end end
rows["Lock in place (clicks go through it)"].__scripts.OnClick()
check(ns.db.locked, "the lock box locks it")
rows["Size: Medium"].__scripts.OnClick()
check(ns.db.size == "large", "the size button goes to the next size")
rows["Look: icons"].__scripts.OnClick()
check(ns.db.look == "bars", "the look button switches to bars")
rows["Grows: to the right"].__scripts.OnClick()
check(ns.db.grow == "left", "the grow button goes to the next direction")
local sample = rows["Show sample cooldowns"]
sample.__scripts.OnClick()
check(ns.Testing() and sample.label.__text == "Hide sample cooldowns", "the sample button shows them, and then says Hide")
sample.__scripts.OnClick()
check(not ns.Testing() and #Shown() == 0, "clicked again, they go at once")
rows["Show the minimap button"].__scripts.OnClick()
check(not ns.db.minimapButton and not CooldownMateMinimapButton.__shown, "the minimap button can be hidden")

-- 13. The test log recorded the casts, decisions and the bar.
local checks, bars, hidden, ignored = 0, 0, 0, 0
for _, line in ipairs(CooldownMateDB.log or {}) do
    if line:find(" CHECK Judgement #20271 (cast)", 1, true) then checks = checks + 1 end
    if line:find(" BAR ", 1, true) then bars = bars + 1 end
    if line:find("secret", 1, true) then hidden = hidden + 1 end
    if line:find("no known cooldown", 1, true) then ignored = ignored + 1 end
end
check(checks > 0 and bars > 0 and hidden > 0 and ignored > 0, ("the test log has casts (%d), the bar (%d), hidden values (%d) and what was left out (%d)"):format(checks, bars, hidden, ignored))
SlashCmdList.COOLDOWNMATE("log")
check(not ns.LogOn(), "/cmate log turns it off")

-- 13b. Missing buffs above the bar (0.2.0, from MacroKit).
do
    local KNOWN = { ["Blessing of Might"] = 19740, ["Devotion Aura"] = 465, ["Find Minerals"] = 2580 }
    local AURAS = {}
    UnitClass = function() return "Paladin", "PALADIN", 2 end
    C_Spell.GetSpellInfo = function(name) local id = KNOWN[name]; return id and { spellID = id, name = name } or nil end
    C_Spell.GetSpellTexture = function() return 135906 end
    IsPlayerSpell = function(id) return id ~= nil end
    C_UnitAuras = { GetAuraDataBySpellName = function(_, name) return AURAS[name] end }
    local tracking = false
    C_Minimap = { GetNumTrackingTypes = function() return 1 end,
        GetTrackingInfo = function() return { name = "Find Minerals", active = tracking } end }
    check(ns.db.buffs and ns.db.tracking, "missing buffs and tracking are on for a fresh install")
    ns.RefreshBuffs()
    local icons = ns.BuffIcons()
    local spells = {}
    for _, b in ipairs(icons) do if b.__shown then spells[#spells + 1] = b.spell end end
    check(table.concat(spells, ",") == "Blessing of Might,Devotion Aura,Find Minerals" and CooldownMateBuffRow.__shown,
        "a paladin with no blessing, no aura and Find Minerals off sees all three: " .. table.concat(spells, ","))
    check(CooldownMateBuff1 == icons[1], "the first icon has the name its key binding clicks")
    AURAS["Blessing of Wisdom"] = { expirationTime = NOW + 600, duration = 600 }
    AURAS["Retribution Aura"] = { expirationTime = 0, duration = 0 }
    tracking = true
    ns.RefreshBuffs()
    check(not CooldownMateBuffRow.__shown and not icons[1].__shown, "any blessing and any aura count; with everything up the row hides")
    AURAS["Blessing of Wisdom"] = { expirationTime = NOW + 60, duration = 600 }
    ns.RefreshBuffs()
    check(icons[1].__shown and icons[1].spell == "Blessing of Might" and icons[1].time.__text == "1:00",
        "a long buff under two minutes shows with its time")
    IN_COMBAT = true
    AURAS["Blessing of Wisdom"] = { expirationTime = NOW + 600, duration = 600 }
    ns.RefreshBuffs()
    check(icons[1].__shown, "in a fight the row stays as it was")
    IN_COMBAT = false
    Fire("PLAYER_REGEN_ENABLED")
    check(not icons[1].__shown, "and catches up when the fight ends")
    AURAS["Blessing of Wisdom"] = nil
    AURAS["Blessing of Salvation"] = { expirationTime = NOW + 600, duration = 600 }
    ns.RefreshBuffs()
    check(not icons[1].__shown or icons[1].spell ~= "Blessing of Might", "Salvation on you counts as a blessing: no Might nag")
    AURAS["Blessing of Salvation"] = nil
    SlashCmdList.COOLDOWNMATE("buffs")
    check(not ns.db.buffs and not CooldownMateBuffRow.__shown and not CooldownMate_ShowsBuffs(), "/cmate buffs turns it off, and tells MacroKit")
    SlashCmdList.COOLDOWNMATE("buffs")
    check(CooldownMateBuffRow.__shown and CooldownMate_ShowsBuffs(), "and on again")
    UnitClass = nil
end

-- 14. Nothing went wrong along the way.
check(#(CooldownMateDB.errorLog or {}) == 0, "no errors were noted")
