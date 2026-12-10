-- Missing buffs on a German game client: the English names in the lists are
-- swapped for the game's own names of their spell IDs, so learned spells,
-- buffs on you and tracking are all found in German.
local function check(cond, what) if not cond then error("CHECK FAILED: " .. what, 2) end; io.write("pass  ", what, "\n") end

GetLocale = function() return "deDE" end
local GERMAN = { [19740] = "Segen der Macht", [19742] = "Segen der Weisheit", [465] = "Aura der Hingabe",
    [7294] = "Aura der Vergeltung", [2580] = "Mineraliensuche" }
local KNOWN = { ["Segen der Macht"] = 19740, ["Aura der Hingabe"] = 465, ["Mineraliensuche"] = 2580 }
local AURAS = {}
local tracking = false
local ns = LoadAddon(ADDON_DIR, "CooldownMate")
-- Only German names work, as in a German game: an English name finds nothing.
C_Spell.GetSpellName = function(id) return GERMAN[id] end
C_Spell.GetSpellInfo = function(name) local id = KNOWN[name]; return id and { spellID = id, name = name } or nil end
C_Spell.GetSpellTexture = function() return 135906 end
IsPlayerSpell = function(id) return id ~= nil end
UnitClass = function() return "Paladin", "PALADIN", 2 end
C_UnitAuras = { GetAuraDataBySpellName = function(_, name) return AURAS[name] end }
C_Minimap = { GetNumTrackingTypes = function() return 1 end,
    GetTrackingInfo = function() return { name = "Mineraliensuche", active = tracking } end }
Fire("ADDON_LOADED", "CooldownMate")
Fire("PLAYER_LOGIN")

check(ns.GameName("Blessing of Might") == "Segen der Macht", "an English name becomes the game's German name")
check(ns.GameName("Aspect of the Dragonhawk") == "Aspect of the Dragonhawk", "a name with no ID stays English")
-- Every name in the lists has an ID, except the ones Forever doesn't have
-- (Wowhead's Forever pages have no such spell).
local NOT_IN_FOREVER = { ["Blessing of Sanctuary"] = true, ["Blessing of Salvation"] = true,
    ["Greater Blessing of Sanctuary"] = true, ["Greater Blessing of Light"] = true,
    ["Greater Blessing of Salvation"] = true, ["Crusader Aura"] = true, ["Aspect of the Dragonhawk"] = true }
local missing = {}
local function Look(list) for _, name in ipairs(list or {}) do
    if not ns.SPELL_IDS[name] and not NOT_IN_FOREVER[name] then missing[#missing + 1] = name end
end end
for _, buffs in pairs(ns.BUFFS) do for _, buff in ipairs(buffs) do Look(buff.any); Look(buff.cast) end end
Look(ns.TRACKING)
check(#missing == 0, "every Forever spell in the lists has an ID: missing " .. table.concat(missing, ", "))
check(ns.db.buffs and ns.db.tracking, "missing buffs and tracking are on")
ns.RefreshBuffs()
local spells = {}
for _, b in ipairs(ns.BuffIcons()) do if b.__shown then spells[#spells + 1] = b.spell end end
check(table.concat(spells, ",") == "Segen der Macht,Aura der Hingabe,Mineraliensuche",
    "a German paladin sees the missing blessing, aura and tracking, in German: " .. table.concat(spells, ","))
check(ns.BuffIcons()[1]:GetAttribute("spell") == "Segen der Macht", "the icon casts the German name")
AURAS["Segen der Weisheit"] = { expirationTime = 0, duration = 0 }
AURAS["Aura der Vergeltung"] = { expirationTime = 0, duration = 0 }
tracking = true
ns.RefreshBuffs()
check(not CooldownMateBuffRow.__shown, "German buffs on you and tracking on: nothing missing")
