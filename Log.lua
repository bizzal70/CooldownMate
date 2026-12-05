local addonName, ns = ...

-- A test log: every cooldown call the game makes on an action button, with
-- whether its values could be read, what the game's own cooldown info says
-- for that slot, and what the bar then shows. Kept in CooldownMateDB.log
-- (the last MAX lines), read from the saved data after a /reload.
-- /cdm log turns it on or off (on in test builds); /cdm log clear empties it.
-- Every look is wrapped in pcall, and a hidden ("secret") value is never
-- compared or added up, only described.

local MAX = 3000
local start = GetTime and GetTime() or 0

function ns.LogOn() return ns.db and ns.db.logging ~= false end

-- A value as text: "secret" when the game hides it from addons.
local function Show(value)
    if value == nil then return "nil" end
    if issecretvalue and issecretvalue(value) then return "secret" end
    if type(value) == "number" then return ("%.2f"):format(value) end
    if type(value) == "table" then return "table" end
    return tostring(value)
end
ns.ShowValue = Show

function ns.Log(text)
    if not ns.LogOn() then return end
    local log = ns.db.log
    if type(log) ~= "table" then log = {}; ns.db.log = log end
    local fight = InCombatLockdown and InCombatLockdown() and "F" or "-"
    log[#log + 1] = ("%8.2f %s %s"):format(GetTime() - start, fight, text)
    while #log > MAX do table.remove(log, 1) end
end

local function ButtonName(button)
    local ok, name = pcall(button.GetName, button)
    return ok and name or tostring(button)
end

-- What a duration object says about itself, by whichever methods it has.
local function DescribeDuration(object)
    if type(object) ~= "table" and type(object) ~= "userdata" then return Show(object) end
    local parts = {}
    for _, method in ipairs({ "GetStartTime", "GetTotalDuration", "GetRemainingDuration", "GetEndTime", "IsZero", "GetModRate" }) do
        local ok, fn = pcall(function() return object[method] end)
        if ok and type(fn) == "function" then
            local okCall, value = pcall(fn, object)
            parts[#parts + 1] = method:gsub("^Get", "") .. "=" .. (okCall and Show(value) or "err")
        end
    end
    return #parts > 0 and ("{" .. table.concat(parts, " ") .. "}") or "object"
end

-- The game's own cooldown info for an action slot.
local function SlotInfo(slot)
    if not slot then return "no slot" end
    local parts = {}
    if C_ActionBar and C_ActionBar.GetActionCooldown then
        local ok, info = pcall(C_ActionBar.GetActionCooldown, slot)
        if ok and type(info) == "table" then
            for _, key in ipairs({ "startTime", "duration", "isEnabled", "isOnGCD", "isActive", "modRate" }) do
                if info[key] ~= nil then parts[#parts + 1] = key .. "=" .. Show(info[key]) end
            end
        elseif ok then
            parts[#parts + 1] = "C_ActionBar=" .. Show(info)
        end
    end
    if GetActionCooldown then
        local ok, s, d, e = pcall(GetActionCooldown, slot)
        if ok then parts[#parts + 1] = ("old=%s/%s/%s"):format(Show(s), Show(d), Show(e)) end
    end
    return table.concat(parts, " ")
end
ns.SlotInfo = SlotInfo

-- A cooldown call on a button: which, with what, and the slot's own info.
function ns.LogCall(button, method, ...)
    if not ns.LogOn() then return end
    local args = { ... }
    local described = {}
    for index = 1, select("#", ...) do
        local value = args[index]
        described[#described + 1] = (method ~= "SetCooldown" and index == 1) and DescribeDuration(value) or Show(value)
    end
    ns.Log(("CALL %s %s(%s) slot %s | %s"):format(ButtonName(button), method, table.concat(described, ", "),
        Show(ns.SlotOf(button)), SlotInfo(ns.SlotOf(button))))
end

-- What the bar shows, logged only when it changes.
local lastShown
function ns.LogShown(list, count)
    if not ns.LogOn() then return end
    local parts = {}
    for index = 1, count do
        local entry = list[index]
        local name = tostring(entry.texture):match("([^\\/]+)$") or tostring(entry.texture)
        parts[#parts + 1] = name .. "(" .. (entry.left and ("%.0f"):format(entry.left) or "?") .. ")"
    end
    local running = 0
    for _ in pairs(ns.running) do running = running + 1 end
    local text = ("BAR %d shown of %d running: %s"):format(count, running, table.concat(parts, " "))
    if text ~= lastShown then
        lastShown = text
        ns.Log(text)
    end
end

function ns.LogCommand(rest)
    if rest == "clear" then
        ns.db.log = {}
        ns.Print("Log cleared.")
        return
    end
    ns.db.logging = not ns.LogOn()
    ns.Print(ns.LogOn() and "Recording the test log. /reload to save it." or "Test log off.")
end
