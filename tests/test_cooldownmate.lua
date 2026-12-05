-- CooldownMate end to end against the fake API: action buttons' swirls are
-- followed, the bar shows what is on cooldown with a countdown, and the
-- options, minimap button and commands work.
local function check(cond, what) if not cond then error("CHECK FAILED: " .. what, 2) end; io.write("pass  ", what, "\n") end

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

-- Three action buttons, each with a swirl and an icon picture.
local function Button(index, texture)
    local button = CreateFrame("CheckButton", "ActionButton" .. index)
    rawset(button, "action", index)
    local cooldown = baseCreate("Cooldown", "ActionButton" .. index .. "Cooldown")
    rawset(button, "cooldown", cooldown)
    local icon = baseCreate("Texture")
    rawset(icon, "GetTexture", function() return button.__texture end)
    rawset(button, "icon", icon)
    button.__texture = texture
    return button, cooldown
end
local b1, cd1 = Button(1, "icon-judgement")
local b2, cd2 = Button(2, "icon-strike")
local b3, cd3 = Button(3, "icon-hammer")
local b4, cd4 = Button(4, "icon-judgement")   -- the same ability on a second bar

local ns = LoadAddon(ADDON_DIR, "CooldownMate")
Fire("ADDON_LOADED", "CooldownMate")
Fire("PLAYER_LOGIN")
check(ns.watched == 4, "the action buttons are found: " .. tostring(ns.watched))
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

-- 1. Unlocked at first, nothing on cooldown: a strip to drag.
check(bar.__shown and not ns.db.locked, "unlocked and empty, the bar shows a strip to drag")

-- 2. A 10 second cooldown on button 1.
cd1:SetCooldown(NOW, 10)
local icons = Shown()
check(#icons == 1 and icons[1].entry.texture == "icon-judgement", "an ability on cooldown gets an icon")
check(icons[1].text.__text == "10", "with its countdown: " .. tostring(icons[1].text.__text))
check(icons[1].cooldown.__cd and icons[1].cooldown.__cd[2] == 10, "and the game's swirl values passed on unchanged")
Tick(4)
check(Shown()[1].text.__text == "6", "the number counts down: " .. tostring(Shown()[1].text.__text))
Tick(4.5)
check(Shown()[1].text.__text == "1.5", "a decimal under three seconds: " .. tostring(Shown()[1].text.__text))

-- 3. The global cooldown on another button: not shown.
cd2:SetCooldown(NOW, 1.5)
check(#Shown() == 1, "the global cooldown is not shown")

-- 4. The same ability on a second button: one icon.
cd4:SetCooldown(NOW - 8.5, 10)
check(#Shown() == 1, "one ability on two buttons shows once")

-- 5. Done: gone.
Tick(2)
check(#Shown() == 0, "a finished cooldown goes")
check(ns.db.learned["icon-judgement"] == 10, "its length is remembered for fights")

-- 6. In a fight the values are hidden: shown once past the global cooldown,
-- timed from what was learned before.
issecretvalue = function(v) return type(v) == "number" end
IN_COMBAT = true
cd1:SetCooldown(NOW, 10)
check(#Shown() == 0, "hidden values: nothing until it outlasts the global cooldown")
Tick(2.5)
icons = Shown()
check(#icons == 1 and icons[1].text.__text == "8", "then shown, timed from last time: " .. tostring(icons[1] and icons[1].text.__text))
cd3:SetCooldown(NOW, 30)
Tick(3)
icons = Shown()
check(#icons == 2 and not icons[2].text.__shown and icons[2].cooldown.__hideNumbers == false,
    "never seen before: the game's own numbers on the swirl")
-- The game says the swirl is done.
cd1.__scripts.OnCooldownDone(cd1)
cd3:Clear()
check(#Shown() == 0, "the swirl ending (or being cleared) takes it away")
issecretvalue = function() return false end
IN_COMBAT = false

-- 7. Sorted: soonest ready first.
cd2:SetCooldown(NOW, 30)
cd3:SetCooldown(NOW, 8)
icons = Shown()
check(#icons == 2 and icons[1].entry.texture == "icon-hammer", "soonest ready first")
check(icons[1].__point[1] == "LEFT" and icons[2].__point[4] == ns.Size().px + 4, "laid out to the right")
cd2:Clear(); cd3:Clear()

-- 8. Locked and empty: hidden, and clicks go through.
SlashCmdList.COOLDOWNMATE("lock")
check(ns.db.locked and not bar.__shown, "locked with nothing on cooldown, the bar hides")
cd3:SetCooldown(NOW, 8)
check(bar.__shown, "and shows again when something is on cooldown")
cd3:Clear()

-- 9. Only in fights.
ns.db.onlyInFights = true
cd3:SetCooldown(NOW, 8)
check(not bar.__shown, "only in fights: hidden out of a fight")
IN_COMBAT = true
ns.Refresh()
check(bar.__shown, "shown in one")
IN_COMBAT = false
ns.db.onlyInFights = false
cd3:Clear()

-- 10. Samples and moving.
SlashCmdList.COOLDOWNMATE("test")
check(#Shown() == 4, "/cdm test shows four sample cooldowns")
Tick(91)
check(#Shown() == 0, "and they run out")
SlashCmdList.COOLDOWNMATE("unlock")
bar.__scripts.OnDragStop(bar)
check(type(ns.db.point) == "table" and ns.db.point[1] == "CENTER", "dragging saves where the bar is")
SlashCmdList.COOLDOWNMATE("reset")
check(ns.db.point == nil and bar.__point[4] == 0 and bar.__point[5] == -180, "/cdm reset puts it back")

-- 11. Numbers.
check(ns.FormatSeconds(125) == "3m" and ns.FormatSeconds(59.2) == "60" and ns.FormatSeconds(2.04) == "2.0",
    "numbers read as minutes, seconds, and tenths at the end")

-- 12. The options window.
SlashCmdList.COOLDOWNMATE("")
local window = CooldownMateOptions
check(window and window.__shown, "/cdm opens the options")
local rows = {}
for _, f in ipairs(Frames()) do if rawget(f, "label") and f.__scripts.OnClick then rows[f.label.__text] = f end end
rows["Lock in place (clicks go through it)"].__scripts.OnClick()
check(ns.db.locked, "the lock box locks it")
rows["Icon size: Medium"].__scripts.OnClick()
check(ns.db.size == "large", "the size button goes to the next size")
rows["Grows: to the right"].__scripts.OnClick()
check(ns.db.grow == "left", "the grow button goes to the next direction")
rows["Show the minimap button"].__scripts.OnClick()
check(not ns.db.minimapButton and not CooldownMateMinimapButton.__shown, "the minimap button can be hidden")

-- 13. The test log recorded the calls and the bar.
local calls, bars, hidden = 0, 0, 0
for _, line in ipairs(CooldownMateDB.log or {}) do
    if line:find(" CALL ActionButton1 SetCooldown(", 1, true) then calls = calls + 1 end
    if line:find(" BAR ", 1, true) then bars = bars + 1 end
    if line:find("secret", 1, true) then hidden = hidden + 1 end
end
check(calls > 0 and bars > 0 and hidden > 0, ("the test log has the calls (%d), the bar (%d) and hidden values (%d)"):format(calls, bars, hidden))
SlashCmdList.COOLDOWNMATE("log")
check(not ns.LogOn(), "/cdm log turns it off")
-- 13. Nothing went wrong along the way.
check(#(CooldownMateDB.errorLog or {}) == 0, "no errors were noted")
