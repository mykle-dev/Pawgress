-- The options page and the minimap button.
local _, ns = ...

local PAW = "Interface\\AddOns\\Pawgress\\Paw"

---------------------------------------------------------------- options page

local CHECKS = {
    { "shown", "Show the companion", "Pets keep leveling while it is hidden." },
    { "hideInCombat", "Hide the companion in combat", "It comes back when the fight is over." },
    { "locked", "Lock the companion in place", "Keeps you from dragging it by accident. Clicking still works." },
    { "sound", "Play sounds", "With pop-ups, and when you learn a skill or feed a pet." },
    { "celebrate", "Celebrate new levels", "The companion hops and spins when it gains a level." },
    { "minimap", "Show the minimap button", "Without it, right-click the companion or type /paw to open this window." },
}
local ROW = 46

local page

function ns.CreateOptions(parent)
    page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page:Hide()

    local function text(font, x, y, words)
        local t = page:CreateFontString(nil, "ARTWORK", font)
        t:SetPoint("TOPLEFT", x, y)
        t:SetText(words)
        return t
    end
    local function button(x, y, width, words, onClick)
        local b = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        b:SetSize(width, 24)
        b:SetPoint("TOPLEFT", x, y)
        b:SetText(words)
        b:SetScript("OnClick", onClick)
        return b
    end

    page.checks = {}
    for i, option in ipairs(CHECKS) do
        local name, y = option[1], -20 - (i - 1) * ROW
        local check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        check:SetSize(28, 28)
        check:SetPoint("TOPLEFT", 24, y)
        check:SetHitRectInsets(0, -300, 0, 0) -- the label is clickable too
        check:SetScript("OnClick", function() ns.SetOption(name, not ns.db[name]) end)
        page.checks[name] = check
        text("GameFontNormal", 60, y - 2, option[2])
        text("GameFontDisableSmall", 60, y - 19, option[3])
    end

    local y = -20 - #CHECKS * ROW - 8
    page.size = text("GameFontNormal", 60, y, "")
    page.smaller = button(60, y - 20, 90, "Smaller", function() ns.SetScale(ns.db.scale - 0.1) end)
    page.larger = button(156, y - 20, 90, "Larger", function() ns.SetScale(ns.db.scale + 0.1) end)
    page.reset = button(60, y - 62, 186, "Reset position and size", ns.ResetCompanion)

    text("GameFontNormal", 540, -22, "Announcements")
    text("GameFontDisableSmall", 754, -24, "Pop-up")
    text("GameFontDisableSmall", 850, -24, "Chat")
    for i, news in ipairs(ns.NEWS) do
        local y = -40 - (i - 1) * 28
        text("GameFontHighlight", 540, y - 8, news.name)
        for x, kind in pairs({ [758] = "pop", [848] = "chat" }) do
            local name = kind .. news.id
            local check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
            check:SetSize(28, 28)
            check:SetPoint("TOPLEFT", x, y)
            check:SetScript("OnClick", function() ns.SetOption(name, not ns.db[name]) end)
            page.checks[name] = check
        end
    end

    -- The arrows go through the sounds and play each one.
    local function pickSound(step)
        local _, place = ns.NewsSound()
        ns.SetOption("newsSound", ns.SOUNDS[(place - 1 + step) % #ns.SOUNDS + 1].id)
        ns.PlayNews()
    end
    text("GameFontNormal", 540, -196, "Announcement sound")
    page.soundNote = text("GameFontDisableSmall", 700, -198, "Sounds are turned off.")
    page.soundBack = button(540, -214, 28, "<", function() pickSound(-1) end)
    page.soundName = text("GameFontHighlight", 572, -220, "")
    page.soundName:SetWidth(140)
    page.soundNext = button(716, -214, 28, ">", function() pickSound(1) end)
    page.soundPlay = button(754, -214, 80, "Listen", function() ns.PlayNews() end)

    page.example = button(540, -246, 180, "Show a test pop-up", function()
        page.exampleNote:SetText("Example: " .. ns.ShowExample() .. ". Nothing changes.")
    end)
    page.exampleNote = text("GameFontDisableSmall", 730, -252, "Each click shows another one.")

    text("GameFontNormal", 540, -294, "Start over")
    text("GameFontDisableSmall", 540, -311, "Clears levels, skills, skins, treats, diaries and milestones.\nNames and settings stay. This can't be undone."):SetJustifyH("LEFT")
    page.wipe = button(540, -344, 210, "", function()
        if page.wipeAsked then ns.ResetEverything() end
        page.wipeAsked = not page.wipeAsked
        ns.RefreshOptions()
    end)

    page:SetScript("OnShow", ns.RefreshOptions)
    page:SetScript("OnHide", function()
        page.wipeAsked = false
        page.exampleNote:SetText("Each click shows another one.")
    end)
    return page
end

function ns.RefreshOptions()
    for name, check in pairs(page.checks) do check:SetChecked(ns.db[name] and true or false) end
    page.soundName:SetText(ns.NewsSound().name)
    page.soundNote:SetShown(not ns.db.sound)
    page.wipe:SetText(page.wipeAsked and "Click again to delete it all" or "Reset all progress")
    page.size:SetText(("Companion size: |cffffffff%d%%|r"):format(math.floor(ns.db.scale * 100 + 0.5)))
end

---------------------------------------------------------------- minimap button

local mini

local function placeButton()
    local angle = math.rad(ns.db.minimapAngle)
    local x, y = math.cos(angle), math.sin(angle)
    local w, h = Minimap:GetWidth() / 2 + 5, Minimap:GetHeight() / 2 + 5
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then -- set by addons that change the minimap
        x = math.max(-w, math.min(w, x * (math.sqrt(2) * w - 10)))
        y = math.max(-h, math.min(h, y * (math.sqrt(2) * h - 10)))
    else
        x, y = x * w, y * h
    end
    mini:ClearAllPoints()
    mini:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function followCursor()
    local centerX, centerY = Minimap:GetCenter()
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    ns.db.minimapAngle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX)) % 360
    placeButton()
end

function ns.CreateMinimapButton()
    mini = CreateFrame("Button", "PawgressMinimapButton", Minimap)
    mini:SetSize(31, 31)
    mini:SetFrameStrata("MEDIUM")
    mini:SetFrameLevel(8)
    mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mini:RegisterForDrag("LeftButton")
    mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local back = mini:CreateTexture(nil, "BACKGROUND")
    back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    back:SetSize(20, 20)
    back:SetPoint("TOPLEFT", 7, -5)
    local icon = mini:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(PAW)
    icon:SetTexCoord(0.1, 0.9, 0.08, 0.88)
    icon:SetSize(17, 17)
    icon:SetPoint("TOPLEFT", 7, -6)
    local ring = mini:CreateTexture(nil, "OVERLAY")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetSize(53, 53)
    ring:SetPoint("TOPLEFT")

    mini:SetScript("OnClick", function(_, button)
        if button == "RightButton" then ns.OpenOptions() else ns.ToggleWindow() end
    end)
    mini:SetScript("OnDragStart", function()
        GameTooltip:Hide()
        mini:SetScript("OnUpdate", followCursor)
    end)
    mini:SetScript("OnDragStop", function() mini:SetScript("OnUpdate", nil) end)
    mini:SetScript("OnEnter", function()
        GameTooltip:SetOwner(mini, "ANCHOR_LEFT")
        GameTooltip:AddLine("Pawgress", 1, 0.82, 0)
        GameTooltip:AddLine("Click to see your pets.", 1, 1, 1)
        GameTooltip:AddLine("Right-click for options.", 1, 1, 1)
        GameTooltip:AddLine("Drag to move this button.", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
    placeButton()
    ns.UpdateMinimapButton()
end

function ns.UpdateMinimapButton()
    mini:SetShown(ns.db.minimap)
end
