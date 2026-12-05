local addonName, ns = ...

-- CooldownMate: every ability of yours that is on cooldown, in one bar you
-- can drag anywhere, each with the game's swirl and a countdown.
--
-- How it knows: in a fight the game may hide how long a cooldown is from
-- addons (a "secret" value: it can be passed on to the game's own widgets,
-- but not read or added up). So nothing here asks the game for cooldown
-- lengths. Instead each action button's own cooldown swirl is watched: when
-- the game starts one (SetCooldown, or the newer duration-object form), the
-- very same values are passed on to a swirl in CooldownMate's bar, which
-- the game then draws and counts down itself. A swirl that is done within
-- two seconds was only the global cooldown every spell shares; anything
-- longer shows. This is RangeShade's flash method, which works in fights.
--
-- The countdown number: worked out here when the values can be read (out
-- of a fight, and in fights if the game allows); otherwise from how long
-- that ability's cooldown was the last time it could be read; otherwise the
-- game's own countdown numbers on the swirl.

-- The standard action bars, twelve buttons each.
local BARS = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton",
    "MultiBar5Button", "MultiBar6Button", "MultiBar7Button",
}
local BUTTONS_PER_BAR = 12
-- A cooldown shorter than this is the global cooldown, shared by every spell.
ns.MIN_SECONDS = 2.0

local defaults = {
    locked = false,        -- dragging on (until locked in the options)
    size = "medium",       -- icon size, see ns.SIZES
    grow = "right",        -- which way the bar grows, see ns.GROWS
    onlyInFights = false,  -- show the bar only in a fight
    numbers = true,        -- the countdown number on each icon
    maxIcons = 10,
    minimapButton = true,
    minimapAngle = 3.6,
    learned = {},          -- icon -> how long its cooldown lasted, last time it could be read
}

ns.SIZES = {
    { key = "small", label = "Small", px = 32 },
    { key = "medium", label = "Medium", px = 40 },
    { key = "large", label = "Large", px = 52 },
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
-- The next one in a list after the current key (the options cycle through).
function ns.NextKey(list, key)
    for index, entry in ipairs(list) do
        if entry.key == key then return list[index % #list + 1].key end
    end
    return list[1].key
end

function ns.Print(msg)
    print("|cff7fd1d9CooldownMate|r: " .. tostring(msg))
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

local function SlotOf(button)
    local slot = rawget(button, "action")
    if slot == nil and button.GetAttribute then
        local ok, value = pcall(button.GetAttribute, button, "action")
        if ok then slot = value end
    end
    return Plain(slot) and type(slot) == "number" and slot or nil
end
ns.SlotOf = SlotOf

-- A button's cooldown swirl: by the usual names, or any Cooldown child.
function ns.CooldownOf(button)
    local name = button.GetName and button:GetName()
    local cooldown = rawget(button, "cooldown") or rawget(button, "Cooldown") or (name and _G[name .. "Cooldown"])
    if cooldown then return cooldown end
    if button.GetChildren then
        local ok, children = pcall(function() return { button:GetChildren() } end)
        for _, child in ipairs(ok and children or {}) do
            local okType, isCooldown = pcall(child.IsObjectType, child, "Cooldown")
            if okType and isCooldown then return child end
        end
    end
end

-- The picture on a button right now.
local function TextureOf(button)
    local icon = rawget(button, "icon") or rawget(button, "Icon")
    local name = button.GetName and button:GetName()
    icon = icon or (name and _G[name .. "Icon"])
    if icon and icon.GetTexture then
        local ok, texture = pcall(icon.GetTexture, icon)
        if ok and texture then return texture end
    end
    local slot = SlotOf(button)
    if slot and GetActionTexture then
        local ok, texture = pcall(GetActionTexture, slot)
        if ok then return texture end
    end
end

---------------------------------------------------------------------------
-- What is on cooldown
--
-- ns.running[key] = {
--   key,        the ability (its icon), so one ability on two buttons shows once
--   button, slot, texture,
--   method,     "SetCooldown" | "SetCooldownFromDurationObject" | "SetCooldownDuration"
--   args,       what the game passed (handed on to our swirl unchanged)
--   started,    GetTime() when it began, on our own clock
--   start, duration,  the game's values when they can be read, else nil
--   test,       a sample (/cdm test)
-- }
---------------------------------------------------------------------------
ns.running = {}
ns.seen = { plain = 0, hidden = 0, started = 0, done = 0 }
local keyOf = {}   -- button -> the key it last showed

local function Forget(button)
    local key = keyOf[button]
    keyOf[button] = nil
    if key and ns.running[key] and ns.running[key].button == button then
        local entry = ns.running[key]
        ns.running[key] = nil
        -- The same ability on another button still running: that one stays.
        for other, otherKey in pairs(keyOf) do
            if otherKey == key and other ~= button then
                ns.running[key] = entry
                entry.button = other
                break
            end
        end
    end
    if ns.Refresh then ns.Refresh() end
end
ns.Forget = Forget

-- A cooldown that ran out by our own clock: no button holds it any more,
-- so a later swirl ending on one button doesn't hand it to another.
function ns.Done(key)
    ns.running[key] = nil
    for button, otherKey in pairs(keyOf) do
        if otherKey == key then keyOf[button] = nil end
    end
end

local function Pack(...)
    return { n = select("#", ...), ... }
end

-- The game started (or updated) a button's cooldown swirl.
local function Started(button, method, ...)
    local args = Pack(...)
    local start, duration
    if method == "SetCooldown" and Plain(args[1]) and Plain(args[2]) then
        start, duration = args[1], args[2]
        -- Nothing on cooldown (the game sets 0 to clear it).
        if duration == 0 then ns.Log("  -> zero: forget"); Forget(button); return end
        -- Only the global cooldown: not shown, and an ability already
        -- showing from this button keeps showing.
        if duration < ns.MIN_SECONDS then ns.Log("  -> global cooldown: ignored"); return end
        ns.seen.plain = ns.seen.plain + 1
    else
        ns.seen.hidden = ns.seen.hidden + 1
    end
    local texture = TextureOf(button)
    local key = (Plain(texture) and texture) or button
    local entry = ns.running[key]
    if keyOf[button] and keyOf[button] ~= key then Forget(button) end
    keyOf[button] = key
    if entry and entry.button ~= button then
        -- The same ability on another button: one icon is enough.
        if entry.start and start and entry.start == start then return end
    end
    if not entry or (start and entry.start and start ~= entry.start) or (start and not entry.start) then
        entry = { key = key, started = GetTime() }
        ns.running[key] = entry
        ns.seen.started = ns.seen.started + 1
        ns.Log("  -> new entry " .. tostring(Plain(texture) and texture or "?") .. (start and "" or " (values hidden)"))
    end
    entry.button, entry.slot, entry.texture = button, SlotOf(button), texture
    entry.method, entry.args = method, args
    entry.start, entry.duration = start, duration
    -- Remembered for fights, when it may not be readable.
    if duration and Plain(texture) and ns.db then
        ns.db.learned[texture] = math.floor(duration * 10 + 0.5) / 10
    end
    if ns.Refresh then ns.Refresh() end
end

local watched = {}
-- Watches one action button's cooldown swirl (the game's own functions run
-- as usual: hooksecurefunc only follows them).
local function Watch(button)
    if watched[button] then return end
    local cooldown = ns.CooldownOf(button)
    if not cooldown then return end
    watched[button] = true
    ns.watched = (ns.watched or 0) + 1
    for _, method in ipairs({ "SetCooldown", "SetCooldownFromDurationObject", "SetCooldownDuration" }) do
        if type(cooldown[method]) == "function" then
            pcall(hooksecurefunc, cooldown, method, function(_, ...)
                ns.Try("LogCall", ns.LogCall, button, method, ...)
                ns.Try("Started", Started, button, method, ...)
            end)
        end
    end
    if type(cooldown.Clear) == "function" then
        pcall(hooksecurefunc, cooldown, "Clear", function()
            ns.Try("Log", ns.Log, "CLEAR " .. tostring(button:GetName()))
            ns.Try("Forget", Forget, button)
        end)
    end
    if cooldown.HookScript then
        cooldown:HookScript("OnCooldownDone", function()
            ns.seen.done = ns.seen.done + 1
            ns.Try("Log", ns.Log, "DONE " .. tostring(button:GetName()))
            ns.Try("Forget", Forget, button)
        end)
    end
end
ns.Watch = Watch

-- Finds action buttons: the standard bars by name, and any other button
-- that holds an action (the controller layout's round buttons, and other
-- bar addons' buttons). Safe to run again.
local function FindButtons()
    for _, bar in ipairs(BARS) do
        for index = 1, BUTTONS_PER_BAR do
            local button = _G[bar .. index]
            if button then Watch(button) end
        end
    end
    if EnumerateFrames then
        local frame = EnumerateFrames()
        while frame do
            if not watched[frame] then
                local ok, isButton = pcall(function()
                    return (frame:IsObjectType("CheckButton") or frame:IsObjectType("Button")) and SlotOf(frame) ~= nil
                end)
                if ok and isButton then Watch(frame) end
            end
            frame = EnumerateFrames(frame)
        end
    end
end
ns.FindButtons = FindButtons

-- How many seconds are left, and whether that is exact (read from the
-- game) or worked out from last time; nil when not known.
function ns.Remaining(entry, now)
    now = now or GetTime()
    if entry.start and entry.duration then
        return entry.start + entry.duration - now, true
    end
    local learned = ns.db and Plain(entry.texture) and ns.db.learned[entry.texture]
    if learned then return entry.started + learned - now, false end
end

-- Sample cooldowns, to see the bar and put it where you like.
local SAMPLES = {
    { "Interface\\Icons\\Spell_Holy_Heal", 8 },
    { "Interface\\Icons\\Spell_Fire_Fireball02", 15 },
    { "Interface\\Icons\\Ability_Warrior_Charge", 25 },
    { "Interface\\Icons\\Spell_Nature_Lightning", 90 },
}
function ns.Test()
    local now = GetTime()
    for index, sample in ipairs(SAMPLES) do
        local key = "sample" .. index
        ns.running[key] = {
            key = key, test = true, texture = sample[1], started = now,
            method = "SetCooldown", args = Pack(now, sample[2]), start = now, duration = sample[2],
        }
    end
    if ns.Refresh then ns.Refresh() end
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
SLASH_COOLDOWNMATE1 = "/cooldownmate"
SLASH_COOLDOWNMATE2 = "/cdm"
SlashCmdList.COOLDOWNMATE = function(msg)
    local command = (msg or ""):lower():match("^%s*(%S*)") or ""
    if command == "" then
        ns.ToggleOptions()
    elseif command == "lock" or command == "unlock" then
        ns.db.locked = command == "lock"
        ns.Print(ns.db.locked and "Locked in place." or "Unlocked: drag the bar to move it.")
        ns.Refresh(); ns.RefreshOptions()
    elseif command == "test" then
        ns.Test()
        ns.Print("Showing sample cooldowns for a few seconds.")
    elseif command == "reset" then
        ns.db.point = nil
        ns.PlaceBar()
        ns.Print("The bar is back in the middle of the screen.")
    elseif command == "button" then
        ns.db.minimapButton = not ns.db.minimapButton
        ns.UpdateMinimapButton()
        ns.Print("Minimap button " .. (ns.db.minimapButton and "shown." or "hidden. /cdm opens the options."))
        ns.RefreshOptions()
    elseif command == "find" then
        FindButtons()
        ns.Print(("Watching %d action buttons."):format(ns.watched or 0))
    elseif command == "errors" then
        ns.ErrorCommand((msg or ""):match("^%s*%S+%s*(.-)%s*$"))
    elseif command == "log" then
        ns.LogCommand((msg or ""):match("^%s*%S+%s*(.-)%s*$"))
    elseif command == "debug" then
        local count, readable, learnedOnly, unknown = 0, 0, 0, 0
        for _, entry in pairs(ns.running) do
            count = count + 1
            local left, exact = ns.Remaining(entry)
            if left and exact then readable = readable + 1 elseif left then learnedOnly = learnedOnly + 1 else unknown = unknown + 1 end
        end
        ns.Print(("Watching %d buttons. Now on cooldown: %d (%d read from the game, %d timed from last time, %d counted by the game's swirl). Since login: %d started, %d done; values readable %d times, hidden %d times.")
            :format(ns.watched or 0, count, readable, learnedOnly, unknown, ns.seen.started, ns.seen.done, ns.seen.plain, ns.seen.hidden))
    else
        ns.Print("/cdm - the options")
        ns.Print("/cdm lock or unlock - keep the bar where it is, or drag it")
        ns.Print("/cdm test - sample cooldowns, to see the bar and place it")
        ns.Print("/cdm reset - the bar back to the middle of the screen")
        ns.Print("/cdm button - show or hide the minimap button")
        ns.Print("/cdm debug - what CooldownMate can see, for a bug report")
        ns.Print("/cdm errors - any errors CooldownMate noted")
    end
end

-- Entry in the minimap's addon list.
function CooldownMate_OnAddonCompartmentClick()
    ns.ToggleOptions()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, loaded)
    if event == "ADDON_LOADED" then
        if loaded ~= addonName then return end
        CooldownMateDB = CooldownMateDB or {}
        for key, value in pairs(defaults) do
            if CooldownMateDB[key] == nil then
                CooldownMateDB[key] = type(value) == "table" and {} or value
            end
        end
        ns.db = CooldownMateDB
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        ns.Try("FindButtons", FindButtons)
        if ns.LogOn() then
            ns.Log(("LOGIN CooldownMate %s, watching %d buttons"):format(tostring(C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version")), ns.watched or 0))
            ns.Print("Recording a test log. /reload to save it; /cdm log turns it off.")
        end
        if ns.PlaceBar then ns.Try("PlaceBar", ns.PlaceBar) end
        -- Some layouts (the controller's) build their buttons a little later.
        C_Timer.After(2, function() ns.Try("FindButtons", FindButtons); ns.Log("FIND watching " .. (ns.watched or 0)) end)
        C_Timer.After(10, function() ns.Try("FindButtons", FindButtons); ns.Log("FIND watching " .. (ns.watched or 0)) end)
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        ns.Log(event == "PLAYER_REGEN_DISABLED" and "FIGHT STARTS" or "FIGHT ENDS")
        if ns.Refresh then ns.Refresh() end
    end
end)
pcall(frame.RegisterEvent, frame, "PLAYER_REGEN_DISABLED")
pcall(frame.RegisterEvent, frame, "PLAYER_REGEN_ENABLED")
