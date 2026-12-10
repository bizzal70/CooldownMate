local addonName, ns = ...

-- The bar: one icon per ability on cooldown, each with the game's swirl
-- and a countdown number, soonest ready first. Unlocked, drag it (or any of
-- its icons) to move it; with nothing on cooldown it shows a strip saying
-- so. Locked, it lets clicks through and hides itself when empty.

local GAP = 4
local bar = CreateFrame("Frame", addonName .. "Bar", UIParent)
bar:SetFrameStrata("MEDIUM")
bar:SetMovable(true)
bar:SetClampedToScreen(true)
bar:RegisterForDrag("LeftButton")
bar:Hide()
ns.bar = bar

local function SavePoint()
    local point, _, relativePoint, x, y = bar:GetPoint()
    ns.db.point = { point, relativePoint, x, y }
end
local function DragStart()
    if not ns.db.locked then bar:StartMoving() end
end
local function DragStop()
    bar:StopMovingOrSizing()
    SavePoint()
end
bar:SetScript("OnDragStart", DragStart)
bar:SetScript("OnDragStop", DragStop)

-- Shown while unlocked with nothing on cooldown, so there is something to drag.
local placeholder = bar:CreateTexture(nil, "BACKGROUND")
placeholder:SetAllPoints()
placeholder:SetColorTexture(0.05, 0.05, 0.06, 0.6)
local hint = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hint:SetPoint("CENTER")
hint:SetText("CooldownMate: drag it, or Move in /cmate")

local DEFAULT_POINT = { "CENTER", "CENTER", 0, -180 }

function ns.PlaceBar()
    bar:ClearAllPoints()
    local saved = ns.db and ns.db.point
    if type(saved) == "table" and saved[1] then
        bar:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
    else
        bar:SetPoint(DEFAULT_POINT[1], UIParent, DEFAULT_POINT[2], DEFAULT_POINT[3], DEFAULT_POINT[4])
    end
    ns.Refresh()
end

-- The Move buttons in the options (a controller can't drag): 10 points a press.
ns.NUDGE = 10
ns.NUDGES = {
    { label = "Up", x = 0, y = ns.NUDGE },
    { label = "Down", x = 0, y = -ns.NUDGE },
    { label = "Left", x = -ns.NUDGE, y = 0 },
    { label = "Right", x = ns.NUDGE, y = 0 },
}
function ns.NudgeBar(dx, dy)
    if not ns.db then return end
    local saved = type(ns.db.point) == "table" and ns.db.point[1] and ns.db.point or DEFAULT_POINT
    ns.db.point = { saved[1], saved[2] or saved[1], (tonumber(saved[3]) or 0) + (dx or 0), (tonumber(saved[4]) or 0) + (dy or 0) }
    -- Hidden (locked with nothing on cooldown): sample cooldowns, so you
    -- can see where it goes.
    if not bar:IsShown() and not ns.Testing() then ns.Test() end
    ns.PlaceBar()
end

-- "12", "2.4" under three seconds, "2m" from a minute.
function ns.FormatSeconds(seconds)
    if seconds >= 60 then return ("%dm"):format(math.ceil(seconds / 60)) end
    if seconds < 3 then return ("%.1f"):format(math.max(seconds, 0)) end
    return tostring(math.ceil(seconds))
end

local icons = {}
local function Icon(index)
    local icon = icons[index]
    if icon then return icon end
    -- One row: the spell's picture with its swirl (the whole row in the
    -- icons look), and in the bars look a timer bar beside it.
    icon = CreateFrame("Button", nil, bar)
    icon.square = CreateFrame("Frame", nil, icon)
    icon.texture = icon.square:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon.cooldown = CreateFrame("Cooldown", nil, icon.square, "CooldownFrameTemplate")
    icon.cooldown:SetAllPoints()
    -- The number sits above the swirl.
    local cover = CreateFrame("Frame", nil, icon.square)
    cover:SetAllPoints()
    cover:SetFrameLevel((icon:GetFrameLevel() or 1) + 5)
    icon.text = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    icon.text:SetPoint("CENTER", 0, 0)
    -- The timer bar: fills from full to empty as the cooldown runs.
    icon.timer = CreateFrame("StatusBar", nil, icon)
    icon.timer:SetPoint("TOPLEFT", icon.square, "TOPRIGHT", 4, 0)
    icon.timer:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
    icon.timer:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    icon.timer:SetStatusBarColor(0.50, 0.82, 0.85)
    icon.timer:SetMinMaxValues(0, 1)
    local back = icon.timer:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0, 0, 0, 0.55)
    icon.label = icon.timer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    icon.label:SetPoint("LEFT", 6, 0)
    icon.label:SetJustifyH("LEFT")
    icon.time = icon.timer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    icon.time:SetPoint("RIGHT", -6, 0)
    icon.label:SetPoint("RIGHT", icon.time, "LEFT", -4, 0)
    icon.timer:Hide()
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", DragStart)
    icon:SetScript("OnDragStop", DragStop)
    icon:SetScript("OnEnter", function(self)
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.entry.spellID and GameTooltip.SetSpellByID then
            pcall(GameTooltip.SetSpellByID, GameTooltip, self.entry.spellID)
        else
            GameTooltip:AddLine(self.entry.test and "A sample cooldown" or "On cooldown")
        end
        if not ns.db.locked then GameTooltip:AddLine("Drag to move the bar", 0.7, 0.7, 0.7) end
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icons[index] = icon
    return icon
end

-- The game's values, handed to our swirl unchanged (they may be hidden from
-- addons in a fight; the swirl may still use them).
local function Mirror(icon, entry)
    if icon.args == entry.args then return end
    icon.args = entry.args
    local cooldown, args = icon.cooldown, entry.args
    local ok = args and type(cooldown[entry.method]) == "function"
        and pcall(cooldown[entry.method], cooldown, unpack(args, 1, args.n))
    if not ok then pcall(cooldown.Clear, cooldown) end
end

-- Which entries show: past the global cooldown, and not finished.
-- Soonest ready first; for equal times, the one that started first.
local function Sooner(a, b)
    local x, y = a.left or math.huge, b.left or math.huge
    if x ~= y then return x < y end
    return a.started < b.started
end

-- Reused ten times a second rather than made afresh.
local visible = {}
local function Visible(now)
    local list = visible
    for index = #list, 1, -1 do list[index] = nil end
    for key, entry in pairs(ns.running) do
        local left, exact = ns.Remaining(entry, now)
        -- Only real cooldowns are ever added (Core.lua's Check), so each
        -- shows until its time is up.
        if left and left <= 0 then
            ns.Done(key)
        else
            entry.left = left
            list[#list + 1] = entry
        end
    end
    table.sort(list, Sooner)
    return list
end

-- width, height: one row's size. Bars stack up or down (a sideways grow
-- reads as downwards for them).
local function Layout(count, width, height)
    local grow = ns.Grow().key
    if ns.Look().key == "bars" and (grow == "right" or grow == "left") then grow = "down" end
    for index = 1, count do
        local icon = icons[index]
        icon:ClearAllPoints()
        local size = (grow == "right" or grow == "left") and width or height
        local step = (index - 1) * (size + GAP)
        if grow == "right" then icon:SetPoint("LEFT", bar, "LEFT", step, 0)
        elseif grow == "left" then icon:SetPoint("RIGHT", bar, "RIGHT", -step, 0)
        elseif grow == "down" then icon:SetPoint("TOP", bar, "TOP", 0, -step)
        else icon:SetPoint("BOTTOM", bar, "BOTTOM", 0, step) end
    end
    local rows = math.max(count, 1)
    if grow == "right" or grow == "left" then bar:SetSize(rows * width + (rows - 1) * GAP, height)
    else bar:SetSize(width, rows * height + (rows - 1) * GAP) end
end

local lastShape   -- the sizes and count last laid out
-- Lay out again on the next refresh.
function ns.Relayout() lastShape = nil end

function ns.Refresh()
    if not ns.db then return end
    local now = GetTime()
    local list = Visible(now)
    local sizing = ns.Size()
    local bars = ns.Look().key == "bars"
    local size = bars and math.floor(sizing.px * 0.7 + 0.5) or sizing.px
    local width = bars and (size + 4 + sizing.barWidth) or size
    local count = math.min(#list, ns.db.maxIcons or 10)
    local unlocked = not ns.db.locked
    local anyTest = false
    -- Sizes and places only change with the settings or the number shown:
    -- set them only then, not ten times a second.
    local shape = table.concat({ count, width, size, tostring(unlocked), ns.Grow().key, ns.Look().key }, ":")
    local reshape = shape ~= lastShape
    lastShape = shape
    for index = 1, count do
        local entry, icon = list[index], Icon(index)
        if entry.test then anyTest = true end
        icon.entry = entry
        if reshape or icon.shape ~= shape then
            icon.shape = shape
            icon:SetSize(width, size)
            icon.square:ClearAllPoints()
            icon.square:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
            icon.square:SetSize(size, size)
            icon:EnableMouse(unlocked)
        end
        local texture = entry.texture or "Interface\\Icons\\INV_Misc_QuestionMark"
        if icon.shownTexture ~= texture then
            icon.shownTexture = texture
            icon.texture:SetTexture(texture)
        end
        Mirror(icon, entry)
        local left = entry.left
        if bars then
            local total = entry.duration or entry.length
            icon.timer:SetValue(left and total and total > 0 and math.max(0, math.min(1, left / total)) or 1)
            icon.label:SetText(entry.name or "")
            icon.time:SetText(left and ns.FormatSeconds(left) or "")
            icon.timer:Show()
            icon.text:Hide()
            pcall(icon.cooldown.SetHideCountdownNumbers, icon.cooldown, true)
        elseif ns.db.numbers and left then
            icon.timer:Hide()
            icon.text:SetText(ns.FormatSeconds(left))
            icon.text:Show()
            pcall(icon.cooldown.SetHideCountdownNumbers, icon.cooldown, true)
        else
            -- Not known here: the game's own numbers on the swirl, if it has them.
            icon.timer:Hide()
            icon.text:Hide()
            pcall(icon.cooldown.SetHideCountdownNumbers, icon.cooldown, not ns.db.numbers)
        end
        icon:Show()
    end
    ns.LogShown(list, count)
    for index = count + 1, #icons do
        icons[index]:Hide()
        icons[index].entry = nil
    end
    if unlocked and count == 0 then
        bar:SetSize(260, 24)
        placeholder:Show(); hint:Show()
    else
        placeholder:Hide(); hint:Hide()
        if reshape then Layout(count, width, size) end
    end
    bar:EnableMouse(unlocked)
    local wanted = count > 0 or unlocked
    if ns.db.onlyInFights and not ns.InFight() and not unlocked and not anyTest then wanted = false end
    bar:SetShown(wanted and true or false)
end

-- Counts down ten times a second, and lets a cooldown whose length was
-- hidden show once it has outlasted the global cooldown.
local ticker = CreateFrame("Frame")
local elapsedSince = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
    elapsedSince = elapsedSince + (elapsed or 0)
    if elapsedSince < 0.1 then return end
    elapsedSince = 0
    if next(ns.running) or bar:IsShown() then ns.Try("Refresh", ns.Refresh) end
end)
