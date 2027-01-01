-- The skill tree screen inside the pet overview.
local _, ns = ...

local GOLD, LINE, GREEN = { 1, 0.8, 0.25 }, { 0.45, 0.45, 0.45 }, { 0.3, 1, 0.3 }
local AREA_X, AREA_W = 256, 704
local NODE, COLUMN, ROW = 34, 215, 76

local ui, tree
local current -- the pet whose tree is open

local function button(parent, text, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(186, 24)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function nodeTooltip(node)
    local index = node.index
    local skill = ns.SKILLS[current][index]
    local rank = ns.SkillsOf(current)[index] or 0
    GameTooltip:SetOwner(node, "ANCHOR_RIGHT")
    GameTooltip:AddLine(skill.name, 1, 1, 1)
    GameTooltip:AddLine(skill.ranks and ("Rank %d of %d"):format(rank, skill.ranks) or "Rank " .. rank, 0.6, 0.6, 0.6)
    GameTooltip:AddLine(ns.SkillText(current, index, math.max(rank, 1)), 1, 0.82, 0, true)
    if rank > 0 and rank < (skill.ranks or math.huge) then
        GameTooltip:AddLine("Next rank: " .. ns.SkillText(current, index, rank + 1), 0.6, 0.6, 0.6, true)
    end
    local active = rank > 0 and ns.SkillActive(current, index)
    if active then
        if active > 0 then
            local detail = ns.ActiveText(current, index, active)
            GameTooltip:AddLine("Active now" .. (detail ~= "" and ": " .. detail or "."), GREEN[1], GREEN[2], GREEN[3])
        else
            GameTooltip:AddLine("Not active right now.", 0.6, 0.6, 0.6)
        end
    end
    local missing = skill.points - ns.SpentPoints(current)
    if missing > 0 then
        GameTooltip:AddLine(("Opens after %d more points in this tree."):format(missing), 1, 0.3, 0.3)
    elseif not ns.HasParent(current, index) then
        GameTooltip:AddLine("Learn a skill that leads here first.", 1, 0.3, 0.3)
    elseif ns.CanSpend(current, index) then
        GameTooltip:AddLine("Click to learn.", GREEN[1], GREEN[2], GREEN[3])
    end
    GameTooltip:Show()
end

local SKIN_BUTTON = 26

local function skinTooltip(b)
    local skins, worn = ns.SkinsOf(current)
    local look, count = ui.looks[b.skin], skins[b.skin]
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:AddLine(look and look.title or "Normal", 1, 1, 1)
    if look then
        GameTooltip:AddLine(look.how, 1, 0.82, 0, true)
        GameTooltip:AddLine(count and ("Earned %d %s."):format(count, count == 1 and "time" or "times") or "Not earned yet.", 0.6, 0.6, 0.6)
    end
    if (count or not look) and worn ~= b.skin then
        GameTooltip:AddLine("Click to wear it.", GREEN[1], GREEN[2], GREEN[3])
    end
    GameTooltip:Show()
end

-- One button per skin, along the bottom of the pet's picture.
local function createSkinButtons(stage)
    local bar = CreateFrame("Frame", nil, stage)
    bar:SetAllPoints()
    bar:SetFrameLevel(tree.model:GetFrameLevel() + 5)
    tree.skins = {}
    for i, name in ipairs({ "normal", ns.SKINS[1], ns.SKINS[2], ns.SKINS[3] }) do
        local b = CreateFrame("Button", nil, bar)
        b.skin = name
        b:SetSize(SKIN_BUTTON, SKIN_BUTTON)
        b:SetPoint("BOTTOMLEFT", 38 + (i - 1) * (SKIN_BUTTON + 10), 8)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        if ui.looks[name] then b.icon:SetTexture(ui.looks[name].icon) end
        b.edge = CreateFrame("Frame", nil, b, "BackdropTemplate")
        b.edge:SetPoint("TOPLEFT", -4, 4)
        b.edge:SetPoint("BOTTOMRIGHT", 4, -4)
        ui.border(b.edge, nil, 12)
        b.count = b.edge:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        b.count:SetPoint("BOTTOMRIGHT", -2, 3)
        b:SetScript("OnEnter", skinTooltip)
        b:SetScript("OnLeave", ui.hideTooltip)
        b:SetScript("OnClick", function()
            if not ns.WearSkin(current, b.skin) then return end
            if ns.db.sound then pcall(PlaySound, 856) end
            ns.RefreshTree()
            skinTooltip(b)
        end)
        tree.skins[i] = b
    end
end

local function refreshSkinButtons()
    local skins, worn = ns.SkinsOf(current)
    for _, b in ipairs(tree.skins) do
        local count = skins[b.skin]
        local owned = count or b.skin == "normal"
        if b.skin == "normal" then b.icon:SetTexture(ns.PETS[current].icon) end
        b.icon:SetDesaturated(not owned)
        b.icon:SetAlpha(owned and 1 or 0.35)
        b.count:SetText(count and count > 1 and count or "")
        local color = worn == b.skin and GOLD or LINE
        b.edge:SetBackdropBorderColor(color[1], color[2], color[3], 1)
    end
end

-- A click on the name turns it into a text field.
local function createRename(side)
    local field = CreateFrame("EditBox", nil, side, "InputBoxTemplate")
    field:SetSize(120, 20)
    field:SetPoint("TOPLEFT", 18, -200)
    field:SetAutoFocus(false)
    field:SetMaxLetters(ns.NAME_LETTERS)
    field:Hide()
    local function close()
        field:Hide()
        tree.name:Show()
    end
    field:SetScript("OnEnterPressed", function()
        ns.SetName(current, field:GetText())
        close()
        ui.refresh()
        ns.RefreshTree()
    end)
    field:SetScript("OnEscapePressed", close)
    field:SetScript("OnEditFocusLost", close)

    local b = CreateFrame("Button", nil, side)
    b:SetPoint("TOPLEFT", 10, -198)
    b:SetSize(120, 24)
    b:SetScript("OnClick", function()
        ui.hideTooltip()
        tree.name:Hide()
        field:SetText(ns.db.pets[current].nick or "")
        field:Show()
        field:SetFocus()
    end)
    b:SetScript("OnEnter", function()
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.FullName(current), 1, 1, 1)
        GameTooltip:AddLine("Click to give it a name. Enter saves it, an empty name takes it away.", 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", ui.hideTooltip)
    tree.rename, tree.nameField, tree.closeRename = b, field, close
    tree:SetScript("OnHide", close)
end

local function createNode(index)
    local node = CreateFrame("Button", nil, tree)
    node.index = index
    node:SetSize(NODE, NODE)
    node.icon = node:CreateTexture(nil, "ARTWORK")
    node.icon:SetAllPoints()
    -- The frame of an action button, colored by the skill's state.
    node.edge = CreateFrame("Frame", nil, node, "BackdropTemplate")
    node.edge:SetPoint("TOPLEFT", -5, 5)
    node.edge:SetPoint("BOTTOMRIGHT", 5, -5)
    ui.border(node.edge, nil, 14)
    local hover = node:CreateTexture(nil, "HIGHLIGHT")
    hover:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hover:SetBlendMode("ADD")
    hover:SetAllPoints()
    node.name = node:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    node.name:SetPoint("TOP", node, "BOTTOM", 0, -7)
    node.rank = node.edge:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    node.rank:SetPoint("BOTTOMRIGHT", 3, 1)
    node:SetScript("OnEnter", nodeTooltip)
    node:SetScript("OnLeave", ui.hideTooltip)
    node:SetScript("OnClick", function()
        if ns.SpendPoint(current, index) then
            if ns.db.sound then pcall(PlaySound, 856) end -- checkbox click
            ns.RefreshTree()
            nodeTooltip(node)
        end
    end)
    return node
end

function ns.CreateTree(parent, blocks)
    ui = blocks
    tree = CreateFrame("Frame", nil, parent)
    tree:SetAllPoints()
    tree:Hide()

    -- Left: the pet itself.
    local side = CreateFrame("Frame", nil, tree, "BackdropTemplate")
    side:SetPoint("TOPLEFT", 8, -8)
    side:SetPoint("BOTTOMLEFT", 8, 8)
    side:SetWidth(240)
    ui.border(side, "Interface\\FrameGeneral\\UI-Background-Marble", 14)
    tree.side = side
    tree.wash = ui.createWash(side, -194, 4)
    local stage = CreateFrame("Frame", nil, side)
    stage:SetPoint("TOPLEFT", 4, -4)
    stage:SetPoint("TOPRIGHT", -4, -4)
    stage:SetHeight(190)
    tree.tint = stage:CreateTexture(nil, "BACKGROUND", nil, 1)
    tree.tint:SetTexture("Interface\\Buttons\\WHITE8X8")
    tree.tint:SetAllPoints()
    tree.glow = ui.createGlow(stage, 220)
    tree.glow:SetPoint("CENTER")
    tree.model = ui.createModel(stage, 72)
    tree.model:SetPoint("TOPLEFT", 0, -10)
    tree.model:SetPoint("BOTTOMRIGHT")

    createSkinButtons(stage)
    tree.treat = ui.createTreatButton(stage, 30, tree.model, function() return current end)
    tree.treat:SetPoint("TOPRIGHT", -10, -10)

    tree.name = side:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    tree.name:SetPoint("TOPLEFT", 12, -202)
    createRename(side)
    tree.level = side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tree.level:SetPoint("TOPRIGHT", -12, -205)
    tree.bar = ui.createBar(side, 210, 14)
    tree.bar:SetPoint("TOP", 0, -228)
    tree.stats = side:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tree.stats:SetPoint("TOPLEFT", 12, -254)
    tree.stats:SetJustifyH("LEFT")
    tree.stats:SetSpacing(3)
    tree.points = side:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tree.points:SetPoint("BOTTOM", 0, 71)

    -- A reset that costs something needs a second click.
    tree.reset = button(side, "", function()
        if ns.ResetCost(current) > 0 and not tree.resetAsked then
            tree.resetAsked = true
        else
            tree.resetAsked = false
            ns.ResetSkills(current)
        end
        ns.RefreshTree()
    end)
    tree.reset:SetPoint("BOTTOM", 0, 42)
    tree.reset:SetScript("OnEnter", function()
        local cost, unit = ns.ResetCost(current), ns.PETS[current].unit
        GameTooltip:SetOwner(tree.reset, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Reset skills", 1, 1, 1)
        GameTooltip:AddLine("Gives back all points of this pet.", 1, 0.82, 0, true)
        if cost > 0 then
            GameTooltip:AddLine(("Costs %d%% luck for the next %s %s."):format(ns.RELEARN_LUCK * -100, ui.comma(cost), unit), 1, 0.3, 0.3, true)
        elseif not ns.IsTestMode() then
            GameTooltip:AddLine(("The first reset is free. Later ones cost %d%% luck for a while."):format(ns.RELEARN_LUCK * -100), 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    tree.reset:SetScript("OnLeave", function()
        tree.resetAsked = false
        ns.RefreshTree()
        ui.hideTooltip()
    end)
    button(side, "Back to all pets", function() ns.CloseTree() end):SetPoint("BOTTOM", 0, 12)

    tree.nodes, tree.lines = {}, {} -- made when a pet needs them, then reused
    return tree
end

-- Puts the pet's skills and the lines between them in place.
local function layout()
    local skills = ns.SKILLS[current]
    for index, skill in ipairs(skills) do
        local node = tree.nodes[index] or createNode(index)
        tree.nodes[index] = node
        node:ClearAllPoints()
        node:SetPoint("TOP", tree, "TOPLEFT", AREA_X + AREA_W / 2 + skill.column * COLUMN, -18 - (skill.row - 1) * ROW)
        node:Show()
    end
    for index = #skills + 1, #tree.nodes do tree.nodes[index]:Hide() end

    local count = 0
    for index, skill in ipairs(skills) do
        for _, parent in ipairs(skill.parents) do
            count = count + 1
            local line = tree.lines[count] or tree:CreateLine(nil, "BACKGROUND")
            tree.lines[count] = line
            line:SetThickness(3)
            line:SetStartPoint("CENTER", tree.nodes[parent])
            line:SetEndPoint("CENTER", tree.nodes[index])
            line.from, line.to = parent, index
            line:Show()
        end
    end
    for i = count + 1, #tree.lines do tree.lines[i]:Hide() end
end

function ns.RefreshTree()
    if not current or not tree:IsShown() then return end
    local info, pet = ns.PETS[current], ns.db.pets[current]
    local free, spent = ns.FreePoints(current), ns.SpentPoints(current)
    tree.name:SetText(ns.NameOf(current))
    tree.level:SetText("Level " .. pet.level)
    ns.UpdateGlow(tree.glow, current)
    local r, g, b = 0.6, 0.6, 0.6
    local rankNow = ns.Rank(current)
    if rankNow then r, g, b = ui.rankColor(rankNow) end
    tree.side:SetBackdropBorderColor(r, g, b, 1)
    ui.updateWash(tree.wash, rankNow)
    refreshSkinButtons()
    ui.refreshTreatButton(tree.treat)
    local shiny = ("|cff999999Shiny chance per roll|r  1 in %s\n|cff999999Should be shiny by now|r  %s"):format(
        ui.comma(1 / ns.ShinyChance(current) + 0.5), ui.shinyText(pet))
    local nextRank = ns.NextRank(current)
    if nextRank then
        shiny = shiny .. ("\n|cff999999Next rank|r  %s at level %d"):format(nextRank.name, nextRank.level)
    end
    ui.updateBar(tree.bar, current, pet)
    local first = "|cffffd1001 roll per " .. info.per .. "|r"
    if pet.relearn then first = ("|cffff5050Relearning: %s %s left|r"):format(ui.comma(pet.relearn), info.unit) end
    tree.reset:SetEnabled(spent > 0)
    tree.reset:SetText(tree.resetAsked and "Click again to reset"
        or ns.ResetCost(current) > 0 and ("Reset skills (%d%% luck)"):format(ns.RELEARN_LUCK * 100) or "Reset skills (free)")
    tree.stats:SetText((first .. "\n|cff999999Rolls|r  %s\n|cff999999Chance per roll|r  %s\n|cff999999Luck right now|r  %s\n|cff999999Total %s|r  %s"):format(
        ui.comma(pet.rolls), ui.oddsText(current, pet), ui.luckColored(ns.Luck(current)), info.total, ui.comma(pet.total)) .. "\n" .. shiny)
    tree.points:SetText(ui.pointsText(free) or ("|cff999999Next point at level %d|r"):format(pet.level - pet.level % 2 + 2))

    local skills = ns.SkillsOf(current)
    for index, skill in ipairs(ns.SKILLS[current]) do
        local node, rank = tree.nodes[index], skills[index] or 0
        local open = spent >= skill.points and ns.HasParent(current, index)
        node.icon:SetTexture(skill.icon or info.icon)
        node.icon:SetDesaturated(not open)
        node.icon:SetAlpha(open and 1 or 0.45)
        node.name:SetText(skill.name)
        node.rank:SetText(skill.ranks and rank .. "/" .. skill.ranks or rank)
        local color = rank == skill.ranks and GOLD or ns.CanSpend(current, index) and GREEN or rank > 0 and info.color or LINE
        node.edge:SetBackdropBorderColor(color[1], color[2], color[3], 1)
    end
    for _, line in ipairs(tree.lines) do
        if line:IsShown() then
            local learned = (skills[line.from] or 0) > 0 and (skills[line.to] or 0) > 0
            local color = learned and info.color or LINE
            line:SetColorTexture(color[1], color[2], color[3], 1)
        end
    end
end

function ns.OpenTree(key)
    current = key
    tree.closeRename() -- a half-typed name was meant for the other pet
    ui.grid:Hide()
    tree:Show()
    ui.tint(tree.tint, ns.PETS[key].color, 0.45)
    ui.setModelPet(tree.model, key)
    layout()
    ns.RefreshTree()
end

function ns.CloseTree()
    tree:Hide()
    ui.grid:Show()
    ui.refresh()
end
