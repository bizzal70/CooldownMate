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
hint:SetText("CooldownMate: drag to move, lock it with /cdm")

function ns.PlaceBar()
    bar:ClearAllPoints()
    local saved = ns.db and ns.db.point
    if type(saved) == "table" and saved[1] then
        bar:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
    else
        bar:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
    end
    ns.Refresh()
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
    icon = CreateFrame("Button", nil, bar)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    icon.cooldown:SetAllPoints()
    -- The number sits above the swirl.
    local cover = CreateFrame("Frame", nil, icon)
    cover:SetAllPoints()
    cover:SetFrameLevel((icon:GetFrameLevel() or 1) + 5)
    icon.text = cover:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    icon.text:SetPoint("CENTER", 0, 0)
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", DragStart)
    icon:SetScript("OnDragStop", DragStop)
    icon:SetScript("OnEnter", function(self)
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.entry.slot and GameTooltip.SetAction then
            pcall(GameTooltip.SetAction, GameTooltip, self.entry.slot)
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
local function Visible(now)
    local list = {}
    for key, entry in pairs(ns.running) do
        local left, exact = ns.Remaining(entry, now)
        if left and left <= 0 and (exact or entry.test) then
            ns.Done(key)   -- done (its button may not have said so)
        elseif left and left <= 0 then
            -- Timed from last time and over, but the game's swirl still
            -- runs (a longer cooldown this time): its own numbers take over.
            entry.left = nil
            list[#list + 1] = entry
        elseif entry.test or (entry.duration and entry.duration >= ns.MIN_SECONDS) or now - entry.started >= ns.MIN_SECONDS then
            entry.left = left
            list[#list + 1] = entry
        end
    end
    table.sort(list, function(a, b)
        local x, y = a.left or math.huge, b.left or math.huge
        if x ~= y then return x < y end
        return a.started < b.started
    end)
    return list
end

local function Layout(count, size)
    local grow = ns.Grow().key
    for index = 1, count do
        local icon = icons[index]
        icon:ClearAllPoints()
        local step = (index - 1) * (size + GAP)
        if grow == "right" then icon:SetPoint("LEFT", bar, "LEFT", step, 0)
        elseif grow == "left" then icon:SetPoint("RIGHT", bar, "RIGHT", -step, 0)
        elseif grow == "down" then icon:SetPoint("TOP", bar, "TOP", 0, -step)
        else icon:SetPoint("BOTTOM", bar, "BOTTOM", 0, step) end
    end
    local across = math.max(count, 1) * size + (math.max(count, 1) - 1) * GAP
    if grow == "right" or grow == "left" then bar:SetSize(math.max(across, size), size)
    else bar:SetSize(size, math.max(across, size)) end
end

function ns.Refresh()
    if not ns.db then return end
    local now = GetTime()
    local list = Visible(now)
    local size = ns.Size().px
    local count = math.min(#list, ns.db.maxIcons or 10)
    local unlocked = not ns.db.locked
    local anyTest = false
    for index = 1, count do
        local entry, icon = list[index], Icon(index)
        if entry.test then anyTest = true end
        icon.entry = entry
        icon:SetSize(size, size)
        icon:EnableMouse(unlocked)
        icon.texture:SetTexture(entry.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
        Mirror(icon, entry)
        local left = entry.left
        if ns.db.numbers and left then
            icon.text:SetText(ns.FormatSeconds(left))
            icon.text:Show()
            pcall(icon.cooldown.SetHideCountdownNumbers, icon.cooldown, true)
        else
            -- Not known here: the game's own numbers on the swirl, if it has them.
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
        Layout(count, size)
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
