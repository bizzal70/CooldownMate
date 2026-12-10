local addonName, ns = ...

-- Missing buffs: glowing icons just above the cooldown bar for the
-- self-buffs this character should have up but doesn't, or that are about
-- to run out, and gathering tracking that is off. Click one (or press the
-- "Cast a missing buff" key, under Key Bindings > AddOns) to cast it.
-- Taken over from MacroKit 0.21.0, which hides its own row while this one
-- is on.
--
--   * Only buffs whose spell the character has learned are asked for.
--   * Each reminder lists every buff that counts (any armor, any aspect,
--     the single or the group version), so the one you chose is respected;
--     clicking casts the first one learned from its `cast` list.
--   * A buff with little time left shows too, with the time: under 2
--     minutes for long buffs, under 30 seconds for short ones.
--   * Nothing shows while dead, mounted or on a flight.
--   * In a fight the row stays as it was: the game lets addons change
--     click-to-cast buttons only out of combat, and hides buff details in
--     fights. A clicked icon still hides (a secure snippet), and the row
--     catches up when the fight ends.
--   * The row is its own frame placed above the bar, not anchored to it:
--     a click-to-cast button anchored to the bar would stop the bar
--     resizing in a fight.

local GAP = 6
local LONG_BUFF = 5 * 60
local WARN_LONG, WARN_SHORT = 120, 30

-- By class: `any`: buff names that count. `cast`: spells to cast, first
-- learned wins. `weapon`: a weapon enchant rather than a buff.
ns.BUFFS = {
    PRIEST = {
        { any = { "Power Word: Fortitude", "Prayer of Fortitude" }, cast = { "Power Word: Fortitude" } },
        { any = { "Inner Fire" }, cast = { "Inner Fire" } },
        { any = { "Divine Spirit", "Prayer of Spirit" }, cast = { "Divine Spirit" } },
    },
    MAGE = {
        { any = { "Arcane Intellect", "Arcane Brilliance" }, cast = { "Arcane Intellect" } },
        { any = { "Molten Armor", "Mage Armor", "Ice Armor", "Frost Armor" },
          cast = { "Molten Armor", "Ice Armor", "Mage Armor", "Frost Armor" } },
    },
    WARLOCK = {
        { any = { "Fel Armor", "Demon Armor", "Demon Skin" }, cast = { "Fel Armor", "Demon Armor", "Demon Skin" } },
    },
    DRUID = {
        { any = { "Mark of the Wild", "Gift of the Wild" }, cast = { "Mark of the Wild" } },
        { any = { "Thorns" }, cast = { "Thorns" } },
        { any = { "Omen of Clarity" }, cast = { "Omen of Clarity" } },
    },
    PALADIN = {
        -- Any blessing on you counts, the ones a group asks for (Light,
        -- Salvation) included: no nagging to swap it for Might (0.2.1).
        { any = { "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings", "Blessing of Sanctuary",
                  "Blessing of Light", "Blessing of Salvation",
                  "Greater Blessing of Might", "Greater Blessing of Wisdom", "Greater Blessing of Kings",
                  "Greater Blessing of Sanctuary", "Greater Blessing of Light", "Greater Blessing of Salvation" },
          cast = { "Blessing of Might", "Blessing of Wisdom" } },
        { any = { "Devotion Aura", "Retribution Aura", "Concentration Aura", "Sanctity Aura", "Crusader Aura",
                  "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" },
          cast = { "Devotion Aura", "Retribution Aura" } },
    },
    SHAMAN = {
        { any = { "Lightning Shield", "Water Shield" }, cast = { "Lightning Shield", "Water Shield" } },
        { weapon = true, cast = { "Windfury Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Rockbiter Weapon" } },
    },
    WARRIOR = {
        { any = { "Battle Shout", "Commanding Shout" }, cast = { "Battle Shout" } },
    },
    HUNTER = {
        { any = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack",
                  "Aspect of the Wild", "Aspect of the Viper", "Aspect of the Dragonhawk", "Aspect of the Beast" },
          cast = { "Aspect of the Hawk", "Aspect of the Monkey" } },
        { any = { "Trueshot Aura" }, cast = { "Trueshot Aura" } },
    },
}

-- Gathering tracking, any class: each one learned and switched off shows.
ns.TRACKING = { "Find Herbs", "Find Minerals", "Find Fish", "Find Treasure" }

-- Other game languages: the lists above are English names, so each has one
-- spell ID (any rank: every rank has the same name) and the game's own name
-- for that ID is used instead. IDs from Wowhead's WoW Forever spell pages
-- (wowhead.com/forever/spell=<id>), checked 2026-12-10. Names Forever
-- doesn't have (Blessing of Sanctuary, Salvation, Crusader Aura, Aspect of
-- the Dragonhawk...) have no ID and stay English: they never show anyway.
-- English clients keep the English names, so a wrong ID can't break them.
ns.SPELL_IDS = {
    ["Power Word: Fortitude"] = 1243, ["Prayer of Fortitude"] = 21562, ["Inner Fire"] = 588,
    ["Divine Spirit"] = 14752, ["Prayer of Spirit"] = 27681,
    ["Arcane Intellect"] = 1459, ["Arcane Brilliance"] = 23028, ["Molten Armor"] = 428741,
    ["Mage Armor"] = 6117, ["Ice Armor"] = 7302, ["Frost Armor"] = 168,
    ["Fel Armor"] = 403619, ["Demon Armor"] = 706, ["Demon Skin"] = 687,
    ["Mark of the Wild"] = 1126, ["Gift of the Wild"] = 21849, ["Thorns"] = 467, ["Omen of Clarity"] = 16864,
    ["Blessing of Might"] = 19740, ["Blessing of Wisdom"] = 19742, ["Blessing of Kings"] = 20217,
    ["Blessing of Light"] = 26650, ["Greater Blessing of Might"] = 25782, ["Greater Blessing of Wisdom"] = 25894,
    ["Greater Blessing of Kings"] = 25898,
    ["Devotion Aura"] = 465, ["Retribution Aura"] = 7294, ["Concentration Aura"] = 19746, ["Sanctity Aura"] = 20218,
    ["Shadow Resistance Aura"] = 19876, ["Frost Resistance Aura"] = 19888, ["Fire Resistance Aura"] = 19891,
    ["Lightning Shield"] = 324, ["Water Shield"] = 408510,
    ["Windfury Weapon"] = 8232, ["Flametongue Weapon"] = 8024, ["Frostbrand Weapon"] = 8033, ["Rockbiter Weapon"] = 8017,
    ["Battle Shout"] = 6673, ["Commanding Shout"] = 403215,
    ["Aspect of the Hawk"] = 13165, ["Aspect of the Monkey"] = 13163, ["Aspect of the Cheetah"] = 5118,
    ["Aspect of the Pack"] = 13159, ["Aspect of the Wild"] = 20043, ["Aspect of the Viper"] = 415423,
    ["Aspect of the Beast"] = 13161, ["Trueshot Aura"] = 19506,
    ["Find Herbs"] = 2383, ["Find Minerals"] = 2580, ["Find Fish"] = 43308, ["Find Treasure"] = 2481,
}

local function Usable(value)
    return value ~= nil and not (issecretvalue and issecretvalue(value))
end

-- Whether the game is in English: then the English names are used as they
-- are. Asked once.
local english
local function English()
    if english == nil then
        local ok, locale = pcall(GetLocale)
        english = not (ok and type(locale) == "string") or locale:sub(1, 2) == "en"
    end
    return english
end

-- The game's name for one of the English names above: the same name on an
-- English client, else the name of its spell ID (in the player's language),
-- else the English name. Looked up once (a name the game doesn't have
-- yet is asked again next time).
local localized = {}
function ns.GameName(name)
    if English() then return name end
    if localized[name] then return localized[name] end
    local id = ns.SPELL_IDS[name]
    if not id or not C_Spell then return name end
    local ok, found
    if C_Spell.GetSpellName then ok, found = pcall(C_Spell.GetSpellName, id) end
    if not (ok and type(found) == "string") and C_Spell.GetSpellInfo then
        local okInfo, info = pcall(C_Spell.GetSpellInfo, id)
        ok, found = okInfo, okInfo and type(info) == "table" and info.name or nil
    end
    if ok and type(found) == "string" and found ~= "" and Usable(found) then
        localized[name] = found
        return found
    end
    return name
end

-- The name the game gives a spell this character has learned, or nil.
function ns.LearnedSpell(name)
    if not (C_Spell and C_Spell.GetSpellInfo) then return nil end
    name = ns.GameName(name)
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    if not ok or type(info) ~= "table" or not Usable(info.spellID) then return nil end
    for _, ask in ipairs({ IsPlayerSpell or false, IsSpellKnown or false, IsSpellKnownOrOverridesKnown or false }) do
        if ask then
            local okAsk, known = pcall(ask, info.spellID)
            if okAsk and Usable(known) and known then return type(info.name) == "string" and info.name or name end
        end
    end
    return nil
end

local function FirstLearned(list)
    for _, spell in ipairs(list or {}) do
        local known = ns.LearnedSpell(spell)
        if known then return known end
    end
end

-- Whether the player has any of these buffs, and the seconds left (nil
-- when it never runs out). nil, "unknown" when the game won't say.
local function FindBuff(names)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName) then return nil, "unknown" end
    for _, name in ipairs(names) do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", ns.GameName(name), "HELPFUL")
        if not ok then return nil, "unknown" end
        if aura ~= nil then
            if type(aura) ~= "table" then return nil, "unknown" end
            local expires, duration = aura.expirationTime, aura.duration
            if not Usable(expires) or not Usable(duration) then return true end
            if expires == 0 or duration == 0 then return true end
            return true, expires - GetTime(), duration
        end
    end
    return false
end

local function FindWeaponEnchant()
    if type(GetWeaponEnchantInfo) ~= "function" then return nil, "unknown" end
    local ok, has, expiresMs = pcall(GetWeaponEnchantInfo)
    if not ok or not Usable(has) then return nil, "unknown" end
    if not has then return false end
    if Usable(expiresMs) and type(expiresMs) == "number" then return true, expiresMs / 1000, 30 * 60 end
    return true
end

-- Whether a tracking spell is on: from the minimap's tracking list, else
-- from its buff. nil when the game won't say.
local function TrackingOn(spell)
    spell = ns.GameName(spell)
    local map = C_Minimap
    if map and map.GetNumTrackingTypes and map.GetTrackingInfo then
        local okCount, count = pcall(map.GetNumTrackingTypes)
        if okCount and type(count) == "number" then
            for index = 1, count do
                local ok, first, _, third = pcall(map.GetTrackingInfo, index)
                if ok then
                    local name, active
                    if type(first) == "table" then name, active = first.name, first.active
                    else name, active = first, third end
                    if name == spell and Usable(active) then return active and true or false end
                end
            end
        end
    end
    local has, unknown = FindBuff({ spell })
    if unknown == "unknown" then return nil end
    return has
end

local function Quiet()
    local function Yes(fn, ...)
        if type(fn) ~= "function" then return false end
        local ok, value = pcall(fn, ...)
        return ok and Usable(value) and value and true or false
    end
    return Yes(UnitIsDeadOrGhost, "player") or Yes(IsMounted) or Yes(UnitOnTaxi, "player")
end

-- What to show now: a list of { spell =, left = seconds or nil, tracking = }.
function ns.MissingBuffs()
    if not ns.db or not ns.db.buffs or Quiet() then return {} end
    local okClass, _, class = pcall(UnitClass, "player")
    if not okClass then return {} end
    local wanted = {}
    for _, buff in ipairs(ns.BUFFS[class] or {}) do
        local spell = FirstLearned(buff.cast)
        if spell then
            local has, left, duration
            if buff.weapon then has, left, duration = FindWeaponEnchant()
            else has, left, duration = FindBuff(buff.any) end
            if has == false then
                wanted[#wanted + 1] = { spell = spell }
            elseif has == true and left and duration then
                local warn = duration > LONG_BUFF and WARN_LONG or WARN_SHORT
                if left < warn then wanted[#wanted + 1] = { spell = spell, left = math.max(0, left) } end
            end
        end
    end
    if ns.db.tracking then
        for _, spell in ipairs(ns.TRACKING) do
            local known = ns.LearnedSpell(spell)
            if known and TrackingOn(spell) == false then wanted[#wanted + 1] = { spell = known, tracking = true } end
        end
    end
    return wanted
end

-- For MacroKit: while this is true it hides its own missing-buffs row.
function CooldownMate_ShowsBuffs()
    return ns.db ~= nil and ns.db.buffs and true or false
end

---------------------------------------------------------------------------
-- The row
---------------------------------------------------------------------------

local row = CreateFrame("Frame", addonName .. "BuffRow", UIParent)
row:SetSize(1, 1)
row:SetFrameStrata("MEDIUM")
row:Hide()
ns.buffRow = row
local icons = {}

-- A clicked icon hides at once, in a fight too, through the game's secure
-- snippets (addon code may not hide it then). On the release, which comes
-- after the cast whichever of press or release casts.
local secureHeader
local HIDE_PRE = [[ if not down then return nil, "hide" end ]]
local HIDE_POST = [[ if message == "hide" then self:Hide() end ]]
local function HideOnClick(button)
    if not secureHeader then
        local ok, header = pcall(CreateFrame, "Frame", addonName .. "BuffSecure", UIParent, "SecureHandlerBaseTemplate")
        if not ok or not header or not header.WrapScript then return end
        secureHeader = header
    end
    pcall(secureHeader.WrapScript, secureHeader, button, "OnClick", HIDE_PRE, HIDE_POST)
end

local function TimeText(seconds)
    if seconds >= 60 then return ("%d:%02d"):format(seconds / 60, seconds % 60) end
    return ("%ds"):format(seconds)
end

local function CreateIcon(index)
    local button = CreateFrame("Button", addonName .. "Buff" .. index, row, "SecureActionButtonTemplate")
    -- Both: the game casts on the press or the release, as its "cast on
    -- key down" setting says, and ignores the other.
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type", "spell")
    button:SetAttribute("unit", "player")
    HideOnClick(button)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- A pulsing gold frame, so it catches the eye.
    button.glow = button:CreateTexture(nil, "BACKGROUND")
    button.glow:SetPoint("TOPLEFT", -3, 3)
    button.glow:SetPoint("BOTTOMRIGHT", 3, -3)
    button.glow:SetColorTexture(1, 0.82, 0.2, 0.6)
    pcall(function()
        local pulse = button.glow:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(0.25)
        fade:SetToAlpha(1)
        fade:SetDuration(0.8)
        pulse:Play()
    end)
    button.time = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    button.time:SetPoint("BOTTOM", 0, 2)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(self.spell or "?")
        local what = self.tracking and "Tracking is off: click to switch it on."
            or self.left and "Running out: click to cast it again on yourself."
            or "Missing: click to cast it on yourself."
        GameTooltip:AddLine(what, 1, 1, 1, true)
        GameTooltip:AddLine("A key for it: Key Bindings, AddOns, CooldownMate.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icons[index] = button
    return button
end
-- The first icon is there from the start, so its key binding always has
-- a button to click (with nothing missing it has no spell, and does nothing).
CreateIcon(1):Hide()

-- Just above the cooldown bar (or below it when the bar grows upwards),
-- worked out from where the bar is. Out of combat only.
local placedAt
local function Place(width, size)
    local bar = ns.bar
    local left, top, bottom = bar and bar:GetLeft(), bar and bar:GetTop(), bar and bar:GetBottom()
    local key
    if left and top and bottom then
        local barWidth = bar:GetWidth() or 0
        local x = left + barWidth / 2 - width / 2
        local up = ns.Grow and ns.Grow().key == "up"
        local y = up and (bottom - GAP - size) or (top + GAP)
        key = ("%d:%d:%d"):format(x, y, width)
        if key ~= placedAt then
            row:ClearAllPoints()
            row:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        end
    else
        key = "middle:" .. width
        if key ~= placedAt then
            row:ClearAllPoints()
            row:SetPoint("BOTTOM", UIParent, "CENTER", 0, -180 + 30)
        end
    end
    placedAt = key
end

function ns.RefreshBuffs()
    if not ns.db or InCombatLockdown() then return end
    local wanted = ns.MissingBuffs()
    local size = ns.Size and ns.Size().px or 40
    for index, want in ipairs(wanted) do
        local button = icons[index] or CreateIcon(index)
        -- The spell, picture, size and place are only set again when they
        -- change: this runs on every buff change, many times in a busy minute.
        if button.spell ~= want.spell then
            button:SetAttribute("spell", want.spell)
            local texture
            if C_Spell and C_Spell.GetSpellTexture then
                local ok, t = pcall(C_Spell.GetSpellTexture, want.spell)
                if ok then texture = t end
            end
            button.icon:SetTexture(texture or 134400)
        end
        button.spell, button.left, button.tracking = want.spell, want.left, want.tracking
        button.time:SetText(want.left and TimeText(want.left) or "")
        if button.atSize ~= size then
            button.atSize = size
            button:SetSize(size, size)
            button:ClearAllPoints()
            button:SetPoint("LEFT", row, "LEFT", (index - 1) * (size + GAP), 0)
        end
        button:Show()
    end
    for index = #wanted + 1, #icons do
        icons[index]:Hide()
        icons[index].spell = nil
        icons[index]:SetAttribute("spell", nil)
    end
    local width = math.max(1, #wanted) * (size + GAP) - GAP
    row:SetSize(width, size)
    Place(width, size)
    row:SetShown(#wanted > 0)
end

function ns.BuffIcons() return icons end

local watcher = CreateFrame("Frame")
local PLAYER_EVENTS = { UNIT_AURA = true, UNIT_INVENTORY_CHANGED = true,
    UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_FAILED_QUIET = true, UNIT_SPELLCAST_INTERRUPTED = true }
for _, event in ipairs({ "UNIT_AURA", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED",
        "PLAYER_MOUNT_DISPLAY_CHANGED", "UNIT_INVENTORY_CHANGED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
        "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED", "MINIMAP_UPDATE_TRACKING" }) do
    local ok = PLAYER_EVENTS[event] and watcher.RegisterUnitEvent
        and pcall(watcher.RegisterUnitEvent, watcher, event, "player")
    if not ok then pcall(watcher.RegisterEvent, watcher, event) end
end
-- At most once every quarter second: buffs change in bursts (a fight's
-- procs, a buff bot), and one look after the burst is enough. The first
-- change is looked at at once; the rest wait for one look together.
local THROTTLE = 0.25
local pending, lastRun = false, nil
local function Run()
    pending = false
    lastRun = GetTime()
    ns.Try("RefreshBuffs", ns.RefreshBuffs)
end
function ns.RefreshBuffsSoon()
    if pending then return end
    local wait = lastRun and (THROTTLE - (GetTime() - lastRun)) or 0
    if wait <= 0 or not (C_Timer and C_Timer.After) then return Run() end
    pending = true
    C_Timer.After(wait, Run)
end
watcher:SetScript("OnEvent", function(_, event, unit)
    if PLAYER_EVENTS[event] and unit ~= "player" then return end
    ns.RefreshBuffsSoon()
end)
-- Every few seconds too, for buffs running out, weapon enchants (no event
-- when they fade) and the bar being moved.
if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(2, function() ns.Try("RefreshBuffs", ns.RefreshBuffs) end)
end
