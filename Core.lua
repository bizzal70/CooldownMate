local addonName, ns = ...

-- CooldownMate: the spells you have just used that are now on cooldown, in
-- one bar you can drag anywhere, each with a swirl and a countdown, gone
-- when ready.
--
-- How it knows: it follows the spells you cast (UNIT_SPELLCAST_SUCCEEDED),
-- however you cast them: a button, a key, or a spell inside a macro (Holy
-- Strike inside Ret Rotation has no button of its own). After each cast it
-- asks the game whether that spell is now on a real cooldown. A spell with
-- no cooldown, or only the global cooldown every spell shares, never shows.
-- (0.1.0-test1 watched the action buttons' swirls instead, and filled the
-- bar with every spell after each global cooldown.)
--
-- In a fight the game may hide cooldown values from addons ("secret"
-- values: they can be handed to the game's own widgets, but not read). So:
--   - readable: shown when its cooldown is 2 seconds or more and the game
--     doesn't say it is only the global cooldown; the length is remembered;
--   - hidden: shown when the spell's own base cooldown (game data), or the
--     length remembered from last time, is 2 seconds or more; the swirl
--     gets the game's values unchanged, the number is timed from that length.

ns.MIN_SECONDS = 2.0

local defaults = {
    locked = true,         -- kept in place; /cmate unlock or the options to drag it
    look = "icons",        -- "icons" (a row of squares) or "bars" (a timer bar each), see ns.LOOKS
    size = "medium",       -- icon size, see ns.SIZES
    grow = "right",        -- which way the bar grows, see ns.GROWS
    onlyInFights = false,  -- show the bar only in a fight
    numbers = true,        -- the countdown number on each icon
    maxIcons = 10,
    buffs = true,          -- missing self-buffs above the bar, click to cast (Buffs.lua)
    tracking = true,       -- and gathering tracking that is switched off
    minimapButton = true,
    minimapAngle = 3.6,
    learned = {},          -- spell ID -> how long its cooldown lasted, last time it could be read
}

ns.LOOKS = {
    { key = "icons", label = "Icons" },
    { key = "bars", label = "Bars" },
}
-- px: an icon's side; barWidth: a timer bar's length in the bars look.
ns.SIZES = {
    { key = "small", label = "Small", px = 32, barWidth = 150 },
    { key = "medium", label = "Medium", px = 40, barWidth = 180 },
    { key = "large", label = "Large", px = 52, barWidth = 220 },
}
ns.GROWS = {
    { key = "right", label = "To the right" },
    { key = "left", label = "To the left" },
    { key = "down", label = "Downwards" },
    { key = "up", label = "Upwards" },
}

local function Pick(list, key)
    for _, entry in ipairs(list) do if entry.key == key then return entry end end
    return list[1]
end
function ns.Size() return Pick(ns.SIZES, ns.db and ns.db.size) end
function ns.Grow() return Pick(ns.GROWS, ns.db and ns.db.grow) end
function ns.Look() return Pick(ns.LOOKS, ns.db and ns.db.look) end
-- The next one in a list after the current key (the options cycle through).
function ns.NextKey(list, key)
    for index, entry in ipairs(list) do
        if entry.key == key then return list[index % #list + 1].key end
    end
    return list[1].key
end

function ns.Print(msg)
    print("|cffd9a066CooldownMate|r: " .. tostring(msg))
end

-- A value an addon may read (not hidden by the game in a fight).
local function Plain(value)
    return value ~= nil and not (issecretvalue and issecretvalue(value))
end
ns.Plain = Plain

function ns.InFight()
    if InCombatLockdown and InCombatLockdown() then return true end
    return UnitAffectingCombat and UnitAffectingCombat("player") == true or false
end

local function Pack(...)
    return { n = select("#", ...), ... }
end

---------------------------------------------------------------------------
-- Asking the game about a spell
---------------------------------------------------------------------------

-- start, duration, isOnGCD (each may be hidden), or nothing.
function ns.SpellCooldown(spellID)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
        if ok and type(info) == "table" then return info.startTime, info.duration, info.isOnGCD end
    end
    if GetSpellCooldown then
        local ok, start, duration = pcall(GetSpellCooldown, spellID)
        if ok then return start, duration, nil end
    end
end

-- The spell's own cooldown in seconds, from game data (not the current one).
function ns.BaseCooldown(spellID)
    for _, fn in ipairs({ GetSpellBaseCooldown or false, C_Spell and C_Spell.GetSpellBaseCooldown or false }) do
        if fn then
            local ok, ms = pcall(fn, spellID)
            if ok and Plain(ms) and type(ms) == "number" and ms > 0 then return ms / 1000 end
        end
    end
end

function ns.SpellTexture(spellID)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, texture = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and texture then return texture end
    end
end

function ns.SpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok and name then return name end
    end
    return "spell " .. tostring(spellID)
end

---------------------------------------------------------------------------
-- What is on cooldown
--
-- ns.running[spellID] = {
--   key, spellID, name, texture,
--   started,          GetTime() when we first saw it go on cooldown
--   start, duration,  the game's values when they can be read, else nil
--   length,           how long it lasts when hidden (base or remembered)
--   method, args,     what the swirl gets, handed on unchanged
--   test,             a sample (/cmate test)
-- }
---------------------------------------------------------------------------
ns.running = {}
ns.seen = { casts = 0, shown = 0, gcd = 0, hidden = 0 }

function ns.Done(key)
    local entry = ns.running[key]
    if entry and not entry.test then ns.Log("  -> ready: " .. tostring(entry.name)) end
    ns.running[key] = nil
end

-- The swirl's values: a duration object if the game has one, else the
-- start and duration as the game gave them (readable or not).
local function SwirlFor(spellID, start, duration)
    if C_Spell and C_Spell.GetSpellCooldownDuration then
        local ok, object = pcall(C_Spell.GetSpellCooldownDuration, spellID)
        if ok and object ~= nil then return "SetCooldownFromDurationObject", Pack(object) end
    end
    return "SetCooldown", Pack(start, duration)
end

-- Looks at one spell now: adds it, updates it, or lets it go.
function ns.Check(spellID, why)
    if type(spellID) ~= "number" or not ns.db then return end
    local start, duration, onGCD = ns.SpellCooldown(spellID)
    local entry = ns.running[spellID]
    -- Built only with logging on: this runs for every spell several times
    -- per global cooldown in a fight.
    if ns.LogOn() then
        ns.Log(("CHECK %s #%d (%s): start %s, duration %s, gcd %s, base %s, learned %s"):format(ns.SpellName(spellID), spellID, why or "?",
            ns.ShowValue(start), ns.ShowValue(duration), ns.ShowValue(onGCD), ns.ShowValue(ns.BaseCooldown(spellID)), ns.ShowValue(ns.db.learned[spellID])))
    end
    if Plain(duration) and Plain(start) then
        local gcd = Plain(onGCD) and onGCD == true
        if duration < ns.MIN_SECONDS or gcd then
            if gcd or duration > 0 then ns.seen.gcd = ns.seen.gcd + 1 end
            -- Ready, or only the global cooldown: not shown. But while the
            -- global cooldown runs (pulling the next enemy with another
            -- spell), the game says "global cooldown" for a spell still on
            -- its own cooldown too: one shown stays until its time is up.
            if entry then
                local left = ns.Remaining(entry)
                if not gcd or not left or left <= 0.5 then ns.Done(spellID) end
            end
            return
        end
        if not entry or entry.start ~= start then
            entry = entry or { key = spellID, spellID = spellID, started = GetTime() }
            ns.running[spellID] = entry
            entry.start, entry.duration, entry.length = start, duration, nil
            entry.method, entry.args = SwirlFor(spellID, start, duration)
            ns.Log(("  -> on cooldown %.1fs (readable)"):format(duration))
        end
        ns.db.learned[spellID] = math.floor(duration * 10 + 0.5) / 10
    else
        ns.seen.hidden = ns.seen.hidden + 1
        -- A cast that went off means the spell was ready: one still shown
        -- from before (timed a little long) starts again from now. The
        -- second look at the same cast, a moment later, leaves it be.
        if entry and why == "cast" and not entry.test and GetTime() - (entry.started or 0) > 1 then
            ns.Log("  -> cast again: starts over")
            ns.running[spellID] = nil
            entry = nil
        end
        -- Already shown: timed from its length. Otherwise only a cast starts one.
        if entry or why ~= "cast" then return end
        local base = ns.BaseCooldown(spellID)
        local length = base or ns.db.learned[spellID]
        if not (length and length >= ns.MIN_SECONDS) then
            ns.Log("  -> hidden values, no known cooldown: not shown")
            return
        end
        entry = { key = spellID, spellID = spellID, started = GetTime(), length = length }
        entry.method, entry.args = SwirlFor(spellID, start, duration)
        ns.running[spellID] = entry
        ns.Log(("  -> on cooldown about %.1fs (hidden values; from %s)"):format(length, base and "its base cooldown" or "last time"))
    end
    entry.name = entry.name or ns.SpellName(spellID)
    entry.texture = entry.texture or ns.SpellTexture(spellID)
    ns.seen.shown = ns.seen.shown + 1
end

-- How many seconds are left, and whether that is exact (read from the
-- game) or worked out from its length; nil when not known.
function ns.Remaining(entry, now)
    now = now or GetTime()
    if entry.start and entry.duration then
        return entry.start + entry.duration - now, true
    end
    if entry.length then return entry.started + entry.length - now, false end
end

-- Every spell on the bar looked at again (the game changed a cooldown:
-- a reset, a reduction, or one ran out).
-- True when that changed what the bar shows (one ended, or started over).
function ns.CheckAll(why)
    local keys, before, starts = {}, {}, {}
    for key, entry in pairs(ns.running) do
        if not entry.test then
            keys[#keys + 1] = key
            before[key], starts[key] = entry, entry.start
        end
    end
    for _, key in ipairs(keys) do ns.Check(key, why) end
    for _, key in ipairs(keys) do
        local entry = ns.running[key]
        if entry ~= before[key] or (entry and entry.start ~= starts[key]) then return true end
    end
    return false
end

-- Sample cooldowns, to see the bar and put it where you like.
local SAMPLES = {
    { "Interface\\Icons\\Spell_Holy_Heal", 8 },
    { "Interface\\Icons\\Spell_Fire_Fireball02", 15 },
    { "Interface\\Icons\\Ability_Warrior_Charge", 25 },
    { "Interface\\Icons\\Spell_Nature_Lightning", 90 },
}
-- Whether the samples are showing.
function ns.Testing()
    for _, entry in pairs(ns.running) do
        if entry.test then return true end
    end
    return false
end

-- Samples on, or off again if they are showing.
function ns.Test()
    if ns.Testing() then
        for key, entry in pairs(ns.running) do
            if entry.test then ns.running[key] = nil end
        end
        if ns.Refresh then ns.Refresh() end
        return false
    end
    local now = GetTime()
    for index, sample in ipairs(SAMPLES) do
        local key = "sample" .. index
        ns.running[key] = {
            key = key, test = true, texture = sample[1], started = now, name = "Sample",
            method = "SetCooldown", args = Pack(now, sample[2]), start = now, duration = sample[2],
        }
    end
    if ns.Refresh then ns.Refresh() end
    return true
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
BINDING_HEADER_COOLDOWNMATE = "CooldownMate"
_G["BINDING_NAME_CLICK CooldownMateBuff1:LeftButton"] = "Cast a missing buff"

SLASH_COOLDOWNMATE1 = "/cooldownmate"
SLASH_COOLDOWNMATE2 = "/cmate"
SlashCmdList.COOLDOWNMATE = function(msg)
    local command = (msg or ""):lower():match("^%s*(%S*)") or ""
    local rest = (msg or ""):match("^%s*%S+%s*(.-)%s*$")
    if command == "" then
        ns.ToggleOptions()
    elseif command == "how" or command == "howto" then
        ns.ShowHowTo(ns.OptionsShown() and CooldownMateOptions or nil)
    elseif command == "lock" or command == "unlock" then
        ns.db.locked = command == "lock"
        ns.Print(ns.db.locked and "Locked in place." or "Unlocked: drag the bar, or use Move in the options (/cmate).")
        ns.Refresh(); ns.RefreshOptions()
    elseif command == "bars" or command == "icons" then
        ns.db.look = command
        ns.Print(command == "bars" and "Showing a timer bar for each cooldown." or "Showing a row of icons.")
        ns.Refresh(); ns.RefreshOptions()
    elseif command == "test" then
        ns.Print(ns.Test() and "Showing sample cooldowns. /cmate test again hides them." or "Sample cooldowns hidden.")
        if ns.RefreshOptions then ns.RefreshOptions() end
    elseif command == "reset" then
        ns.db.point = nil
        ns.PlaceBar()
        ns.Print("The bar is back in the middle of the screen.")
    elseif command == "button" then
        ns.db.minimapButton = not ns.db.minimapButton
        ns.UpdateMinimapButton()
        ns.Print("Minimap button " .. (ns.db.minimapButton and "shown." or "hidden. /cmate opens the options."))
        ns.RefreshOptions()
    elseif command == "buffs" then
        ns.db.buffs = not ns.db.buffs
        ns.Print(ns.db.buffs and "Showing missing buffs above the bar: click one, or press its key, to cast it."
            or "No longer showing missing buffs.")
        ns.Try("RefreshBuffs", ns.RefreshBuffs); ns.RefreshOptions()
    elseif command == "errors" then
        ns.ErrorCommand(rest)
    elseif command == "log" then
        ns.LogCommand(rest)
    elseif command == "debug" then
        local count = 0
        for _ in pairs(ns.running) do count = count + 1 end
        ns.Print(("On cooldown now: %d. Since login: %d casts, %d shown, %d only the global cooldown, %d times the values were hidden.")
            :format(count, ns.seen.casts, ns.seen.shown, ns.seen.gcd, ns.seen.hidden))
    else
        ns.Print("/cmate - the options")
        ns.Print("/cmate lock or unlock - keep the bar where it is, or drag it (or use Move in /cmate)")
        ns.Print("/cmate bars or icons - a timer bar for each cooldown, or a row of icons")
        ns.Print("/cmate test - sample cooldowns, to see the bar and place it")
        ns.Print("/cmate reset - the bar back to the middle of the screen")
        ns.Print("/cmate button - show or hide the minimap button")
        ns.Print("/cmate buffs - missing buffs above the bar (click to cast), on or off")
        ns.Print("/cmate debug - what CooldownMate can see, for a bug report")
        ns.Print("/cmate log - record a log of what it sees, on or off (/cmate log clear empties it)")
        -- The errors line is added by ErrorLog.lua, above the bug-report line.
    end
end

-- Entry in the minimap's addon list.
function CooldownMate_OnAddonCompartmentClick()
    ns.ToggleOptions()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "ADDON_LOADED" then
        if arg1 ~= addonName then return end
        -- A new install gets one line saying what it does; others know.
        local newInstall = CooldownMateDB == nil
        CooldownMateDB = CooldownMateDB or {}
        if CooldownMateDB.welcomed == nil then CooldownMateDB.welcomed = not newInstall end
        for key, value in pairs(defaults) do
            if CooldownMateDB[key] == nil then
                CooldownMateDB[key] = type(value) == "table" and {} or value
            end
        end
        -- 0.1.0-test1 and test2 remembered lengths by icon, not by spell.
        if not CooldownMateDB.bySpell then
            CooldownMateDB.learned, CooldownMateDB.bySpell = {}, true
        end
        -- 0.1.0: the test log is off unless asked for; a test build's is let go.
        if not CooldownMateDB.release then
            CooldownMateDB.release, CooldownMateDB.logging, CooldownMateDB.log = true, nil, nil
        end
        ns.db = CooldownMateDB
        if newInstall then ns.db.howToDue = true end    -- "How to use", once (HowTo.lua)
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        if not ns.db.welcomed then
            ns.db.welcomed = true
            ns.Print("Use an ability with a cooldown, and it shows on screen until it's ready again. Click the minimap button or type /cmate to move it or change how it looks.")
        end
        if ns.LogOn() then
            ns.Log(("LOGIN CooldownMate %s"):format(tostring(C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version"))))
            ns.Print("Recording a log for a bug report. /reload to save it; /cmate log turns it off.")
        end
        if ns.PlaceBar then ns.Try("PlaceBar", ns.PlaceBar) end
        if ns.RefreshBuffs then ns.Try("RefreshBuffs", ns.RefreshBuffs) end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        -- arg1 unit, arg2 cast GUID, arg3 spell ID
        if arg1 ~= "player" then return end
        if not Plain(arg3) then ns.Log("CAST with a hidden spell ID: can't tell which spell"); return end
        ns.seen.casts = ns.seen.casts + 1
        ns.Try("Check", ns.Check, arg3, "cast")
        -- The cooldown may start a moment after the cast is done.
        C_Timer.After(0.2, function() ns.Try("Check", ns.Check, arg3, "cast") end)
        if ns.Refresh then ns.Refresh() end
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        -- This fires many times a second in a fight, and the bar's own
        -- ticker redraws it ten times a second anyway: drawn here only when
        -- a cooldown ended or started over, so it goes at once.
        local ok, changed = ns.Try("CheckAll", ns.CheckAll, "update")
        if ok and changed and ns.Refresh then ns.Refresh() end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        ns.Log(event == "PLAYER_REGEN_DISABLED" and "FIGHT STARTS" or "FIGHT ENDS")
        if ns.Refresh then ns.Refresh() end
    end
end)
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "SPELL_UPDATE_COOLDOWN" }) do
    pcall(frame.RegisterEvent, frame, event)
end
if not pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_SUCCEEDED", "player") then
    pcall(frame.RegisterEvent, frame, "UNIT_SPELLCAST_SUCCEEDED")
end
