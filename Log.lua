local addonName, ns = ...

-- A test log: every spell you cast, what the game says about its cooldown
-- then (readable or hidden, the global cooldown or not, its base cooldown),
-- what CooldownMate decided, and what the bar shows. Kept in CooldownMateDB.log
-- (the last MAX lines), read from the saved data after a /reload.
-- Off unless /cmate log turns it on (for a bug report); /cmate log clear empties it.
-- Every look is wrapped in pcall, and a hidden ("secret") value is never
-- compared or added up, only described.

local MAX = 3000
local start = GetTime and GetTime() or 0

function ns.LogOn() return ns.db and ns.db.logging == true end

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

-- What the bar shows, logged only when it changes.
local lastShown
function ns.LogShown(list, count)
    if not ns.LogOn() then return end
    local parts = {}
    for index = 1, count do
        local entry = list[index]
        local name = tostring(entry.name or entry.texture)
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
