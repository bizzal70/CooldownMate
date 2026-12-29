local addonName, ns = ...

-- Closes the game's Settings window the way the player's own click would,
-- then does `after`. It presses the Settings window's own Close button as a
-- secure click, so the close is the player's own, as if they had pressed it.
-- Closing it from addon code (HideUIPanel) can leave the controller stuck.
local function CloseSettingsThen(button, after)
    button:RegisterForClicks("AnyUp", "AnyDown")
    local function Arm()
        if InCombatLockdown and InCombatLockdown() then return end
        local close = SettingsPanel and SettingsPanel.CloseButton
        button:SetAttribute("type", close and "click" or nil)
        button:SetAttribute("clickbutton", close)
    end
    Arm()
    button:HookScript("OnShow", Arm)
    local last = -1
    button:SetScript("PostClick", function(...)
        local now = GetTime and GetTime() or 0
        if now - last < 0.3 then return end
        last = now
        after(...)
    end)
end

-- A small options window, drawn from plain colours so it needs no texture
-- files. Most of it can also be set with /cmate.

local ACCENT_R, ACCENT_G, ACCENT_B = 0.50, 0.82, 0.85

local window
local controls = {}
local moveButtons = {}   -- Up, Down, Left, Right under "Move:"

local function Fill(frame, r, g, b, a)
    local texture = frame:CreateTexture(nil, "BACKGROUND")
    texture:SetAllPoints()
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local function Outline(frame, alpha)
    local function Edge(point1, point2, isVertical)
        local edge = frame:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, alpha)
        edge:SetPoint(point1)
        edge:SetPoint(point2)
        if isVertical then edge:SetWidth(1) else edge:SetHeight(1) end
    end
    Edge("TOPLEFT", "TOPRIGHT", false)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", false)
    Edge("TOPLEFT", "BOTTOMLEFT", true)
    Edge("TOPRIGHT", "BOTTOMRIGHT", true)
end

-- A row that reads its text and tick from the saved settings each time it
-- is refreshed, and changes them when clicked.
local function CreateRow(parent, y, isCheckbox, getText, isTicked, onClick)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(300, 24)
    row:SetPoint("TOPLEFT", 14, y)
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.07)

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local tick
    if isCheckbox then
        local box = CreateFrame("Frame", nil, row)
        box:SetSize(14, 14)
        box:SetPoint("LEFT", 2, 0)
        Fill(box, 0, 0, 0, 0.5)
        Outline(box, 0.7)
        tick = box:CreateTexture(nil, "ARTWORK")
        tick:SetPoint("TOPLEFT", 3, -3)
        tick:SetPoint("BOTTOMRIGHT", -3, 3)
        tick:SetColorTexture(ACCENT_R, ACCENT_G, ACCENT_B, 1)
        label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    else
        Fill(row, 1, 1, 1, 0.06)
        Outline(row, 0.35)
        label:SetPoint("CENTER")
    end

    row.label, row.isCheckbox = label, isCheckbox
    function row.Refresh()
        label:SetText(getText())
        if tick then
            tick:SetShown(isTicked() and true or false)
        end
    end
    row:SetScript("OnClick", function()
        onClick()
        ns.Refresh()
        ns.RefreshOptions()
    end)
    controls[#controls + 1] = row
    return row
end

local function CreateWindow()
    window = CreateFrame("Frame", addonName .. "Options", UIParent)
    window:SetSize(328, 412)
    -- Where you last put it, or the middle.
    local saved = ns.db.optionsPoint
    if type(saved) == "table" and saved[1] then
        window:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
    else
        window:SetPoint("CENTER")
    end
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        ns.db.optionsPoint = { point, relativePoint, x, y }
    end)
    window:Hide()
    Fill(window, 0.05, 0.05, 0.06, 0.97)
    Outline(window, 0.55)
    -- Lets Escape close the window.
    tinsert(UISpecialFrames, addonName .. "Options")

    ns.CloseWithPadB(_G[addonName .. "Options"], addonName .. "Options")
    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    window.title = title
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("CooldownMate")

    local close = CreateFrame("Button", nil, window)
    close:SetSize(30, 30)
    close:SetPoint("TOPRIGHT", -2, -2)
    local closeHover = close:CreateTexture(nil, "HIGHLIGHT")
    closeHover:SetAllPoints()
    closeHover:SetColorTexture(0.9, 0.2, 0.2, 0.45)
    local closeLabel = close:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    closeLabel:SetPoint("CENTER")
    closeLabel:SetText("x")
    close:SetScript("OnClick", function() window:Hide() end)
    window.how = ns.HowToButton(window, "How to use", 92, 24)
    window.how:SetPoint("RIGHT", close, "LEFT", -4, 0)
    window.how:SetScript("OnClick", function() ns.ShowHowTo(window) end)

    CreateRow(window, -46, true,
        function() return "Lock in place (clicks go through it)" end,
        function() return ns.db.locked end,
        function() ns.db.locked = not ns.db.locked end)
    CreateRow(window, -74, true,
        function() return "Show only in fights" end,
        function() return ns.db.onlyInFights end,
        function() ns.db.onlyInFights = not ns.db.onlyInFights end)
    CreateRow(window, -102, true,
        function() return "Countdown numbers" end,
        function() return ns.db.numbers end,
        function() ns.db.numbers = not ns.db.numbers end)
    CreateRow(window, -130, true,
        function() return "Show the minimap button" end,
        function() return ns.db.minimapButton end,
        function()
            ns.db.minimapButton = not ns.db.minimapButton
            ns.UpdateMinimapButton()
        end)
    CreateRow(window, -158, true,
        function() return "Show missing buffs (click to cast)" end,
        function() return ns.db.buffs end,
        function() ns.db.buffs = not ns.db.buffs; ns.Try("RefreshBuffs", ns.RefreshBuffs) end)
    CreateRow(window, -186, true,
        function() return "Include gathering tracking" end,
        function() return ns.db.tracking end,
        function() ns.db.tracking = not ns.db.tracking; ns.Try("RefreshBuffs", ns.RefreshBuffs) end)
    -- Cycle through the choices.
    CreateRow(window, -222, false,
        function() return "Look: " .. ns.Look().label:lower() end,
        nil,
        function() ns.db.look = ns.NextKey(ns.LOOKS, ns.Look().key) end)
    CreateRow(window, -252, false,
        function() return "Size: " .. ns.Size().label end,
        nil,
        function() ns.db.size = ns.NextKey(ns.SIZES, ns.Size().key) end)
    CreateRow(window, -282, false,
        function() return "Grows: " .. ns.Grow().label:lower() end,
        nil,
        function() ns.db.grow = ns.NextKey(ns.GROWS, ns.Grow().key) end)
    CreateRow(window, -312, false,
        function() return ns.Testing() and "Hide sample cooldowns" or "Show sample cooldowns" end,
        nil,
        function() ns.Test() end)
    -- Moving the bar without a mouse: the D-pad reaches these.
    local move = CreateFrame("Frame", nil, window)
    move:SetSize(300, 24)
    move:SetPoint("TOPLEFT", 14, -342)
    local moveLabel = move:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    moveLabel:SetPoint("LEFT", 2, 0)
    moveLabel:SetText("Move:")
    local previous
    for _, way in ipairs(ns.NUDGES) do
        local button = CreateFrame("Button", nil, move)
        button:SetSize(54, 24)
        if previous then button:SetPoint("LEFT", previous, "RIGHT", 4, 0) else button:SetPoint("LEFT", 52, 0) end
        Fill(button, 1, 1, 1, 0.06)
        Outline(button, 0.35)
        local hover = button:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.07)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("CENTER")
        text:SetText(way.label)
        button:SetScript("OnClick", function()
            ns.NudgeBar(way.x, way.y)
            ns.RefreshOptions()
        end)
        button:SetScript("OnEnter", function(self)
            if not ns.PadHints.Own(self, "ANCHOR_TOP") then return end
            GameTooltip:AddLine("Move the bar " .. way.label:lower() .. " a little")
            GameTooltip:AddLine("10 points each press. Sample cooldowns show while it would be hidden, so you can see where it goes.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        moveButtons[#moveButtons + 1] = button
        previous = button
    end
    CreateRow(window, -372, false,
        function() return "Put the bar back in the middle" end,
        nil,
        function()
            ns.db.point = nil
            ns.PlaceBar()
        end)
end

-- As wide as the longest line needs (a bigger text size, or a handheld's
-- scaling, makes the text wider than the window was made for).
local ROW_WIDTH, WINDOW_WIDTH = 300, 328
function ns.FitOptions()
    if not window then return end
    local widest = ROW_WIDTH
    for _, control in ipairs(controls) do
        local width = tonumber((control.label:GetStringWidth())) or 0
        -- A tick box and its gap come before a checkbox's text; a button's text is centred.
        local needed = control.isCheckbox and (2 + 14 + 8 + width + 10) or (width + 24)
        if needed > widest then widest = math.ceil(needed) end
    end
    for _, control in ipairs(controls) do control:SetWidth(widest) end
    -- Wide enough for the title beside How to use as well.
    local titleWidth = tonumber((window.title:GetStringWidth())) or 0
    window:SetWidth(math.ceil(math.max(WINDOW_WIDTH, widest + 28, titleWidth + (tonumber((window.how:GetWidth())) or 92) + 66)))
    return widest
end

function ns.RefreshOptions()
    for _, control in ipairs(controls) do
        control.Refresh()
    end
    ns.FitOptions()
end

function ns.OptionsShown()
    return window ~= nil and window:IsShown() and true or false
end

-- The steps "How to use" shows (HowTo.lua): only what is switched on.
ns.HOWTO = {
    title = "How to use CooldownMate",
    back = "To see this again: How to use, at the top of CooldownMate's options.",
    steps = function()
        local steps = {}
        local function Step(icon, head, text)
            steps[#steps + 1] = { icon = "Interface\\Icons\\" .. icon, head = head, text = text }
        end
        Step("INV_Misc_PocketWatch_01", "Fight as you always do",
            "Use an ability with a cooldown, and it shows on screen until it's ready again. This works in macros too.")
        Step("INV_Misc_Map_01", "Put it where you like", ns.PadHints.PadUI()
            and "In CooldownMate's options, press Up, Down, Left or Right next to Move."
            or ns.db.locked and "In CooldownMate's options, untick Lock in place. Then drag it."
            or "Drag it. Then tick Lock in place in CooldownMate's options.")
        Step("INV_Misc_Gear_01", "Change how it looks",
            "In the options, choose icons or bars, and the size. Press Show sample cooldowns to see it right away.")
        if ns.db.buffs then
            Step("Spell_Holy_PowerWordShield", "Something glows above it?",
                "That's a buff you're missing, or one that's running out."
                .. (ns.PadHints.PadUI() and " Cast it, and the icon goes away. In a fight, that waits until the fight ends." or " Click it to cast it."))
        end
        return steps
    end,
}

function ns.ToggleOptions()
    if not window then CreateWindow() end
    if window:IsShown() then
        window:Hide()
    elseif not ns.HowToFirst(window) then
        ns.RefreshOptions()
        window:Show()
        -- Again once the text has been drawn and measured.
        if C_Timer and C_Timer.After then C_Timer.After(0, function() ns.Try("FitOptions", ns.FitOptions) end) end
    end
end

-- Listed in the game's own Options > AddOns, with a button that opens this
-- window: that's where many players look first.
local function RegisterSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("CooldownMate")
    local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    text:SetWidth(520)
    text:SetJustifyH("LEFT")
    text:SetText("Shows your abilities on cooldown in one bar you can drag anywhere, each with its swirl and a countdown.")
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate,SecureActionButtonTemplate")
    open:SetSize(220, 26)
    -- A secure button can't be anchored to a line of text (the game refuses
    -- and the page is never listed): to the page, just below the text.
    open:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -58 - math.max(15, text.GetStringHeight and tonumber((text:GetStringHeight())) or 30))
    open:SetText("Open CooldownMate's options")
    -- The game's Settings closes first, so the window isn't left behind it.
    CloseSettingsThen(open, function()
        ns.ToggleOptions()
    end)
    local category = Settings.RegisterCanvasLayoutCategory(panel, "CooldownMate")
    Settings.RegisterAddOnCategory(category)
end
ns.Try("RegisterSettings", RegisterSettings)
