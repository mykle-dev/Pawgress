-- The companion, the pet overview, level-up toasts and slash commands.
local _, ns = ...

local WHITE = "Interface\\Buttons\\WHITE8X8"
local LOOKS = {
    shiny =     { title = "Shiny",     how = "A tiny chance with every roll.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", color = { 1, 0.8, 0.25 } },
    prismatic = { title = "Prismatic", how = "One in " .. ns.PRISMATIC .. " times when a pet would turn shiny.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_3", color = { 1, 0.6, 1 } },
    cursed =    { title = "Cursed",    how = "Reach a level when the bar is at 99.5% or more.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", color = { 0.6, 0.2, 1 } },
}
local GOLD = { 1, 0.8, 0.25 }
local EDGE = { 0.6, 0.6, 0.6 } -- the usual grey of Blizzard's borders

local ANIM_STAND, ANIM_RUN, ANIM_SLEEP = 0, 5, 100
local SLEEP_AFTER = 45 -- seconds standing still

local companion, window, toast
local shownPet
local traveler         -- the movement pet to return to
local guest, guestLeft -- a pet that is only out for a moment
local STILL_FOR = 900 -- seconds without moving, for a secret milestone. The game logs you out after 30 minutes.
local still = 0
local idle, sinceText, sinceModel = 0, 0, 0

---------------------------------------------------------------- text

local function say(text)
    print("|cff66cc66Pawgress:|r " .. text)
end

local function comma(n)
    local s = tostring(math.floor(n))
    local count
    repeat s, count = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until count == 0
    return s
end

local function rollText(pet)
    return comma(pet.rolls) .. (pet.rolls == 1 and " roll" or " rolls")
end

local function luckText(luck)
    return ("%+d%%"):format(math.floor(luck * 100 + 0.5))
end

-- Green when it helps, red when it hurts.
local function luckColored(luck, words)
    local color = luck > 0 and "|cff66e066" or luck < 0 and "|cffff5050" or "|cff808080"
    return color .. luckText(luck) .. (words or "") .. "|r"
end

-- nil when there is nothing to spend.
local function pointsText(points)
    if points < 1 then return nil end
    return ("|cffffd100%d skill point%s|r"):format(points, points == 1 and "" or "s")
end

local function oddsText(key, pet)
    local odds = 1 / ns.Chance(key, pet.level)
    return "1 in " .. (odds < 100 and (("%.1f"):format(odds):gsub("%.0$", "")) or comma(odds + 0.5))
end

-- The icon in front of a pet's name.
local function mark(look)
    return look and "|T" .. LOOKS[look].icon .. ":0|t " or ""
end

-- Prismatic glows run through all colors in about six seconds. look: instead of the one the pet wears.
function ns.UpdateGlow(glow, key, look)
    look = look or ns.Look(key)
    glow:SetShown(look ~= nil)
    if look == "prismatic" then
        local t = GetTime()
        glow:SetVertexColor(0.6 + 0.4 * math.sin(t), 0.6 + 0.4 * math.sin(t + 2.1), 0.6 + 0.4 * math.sin(t + 4.2))
    elseif look then
        local color = LOOKS[look].color
        glow:SetVertexColor(color[1], color[2], color[3])
    end
end

-- Red, green and blue of a rank. Diamond shimmers.
local function rankColor(rank)
    local r, g, b = rank.color[1], rank.color[2], rank.color[3]
    if rank.name ~= "Diamond" then return r, g, b end
    local white = 0.35 + 0.35 * math.sin(GetTime() * 2)
    return r + (1 - r) * white, g + (1 - g) * white, b + (1 - b) * white
end

-- A soft wash of the rank's color behind a pet's details.
local function createWash(frame, top, bottom)
    local wash = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    wash:SetTexture(WHITE)
    wash:SetPoint("TOPLEFT", 4, top)
    wash:SetPoint("BOTTOMRIGHT", -4, bottom)
    return wash
end

local function updateWash(wash, rank)
    wash:SetShown(rank ~= nil)
    if rank then
        local r, g, b = rankColor(rank)
        wash:SetVertexColor(r, g, b, 0.28)
    end
end

---------------------------------------------------------------- building blocks

-- Blizzard's rounded border, as on tooltips.
local function border(frame, background, size)
    frame:SetBackdrop({
        bgFile = background, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 128, edgeSize = size,
        insets = { left = size / 4, right = size / 4, top = size / 4, bottom = size / 4 },
    })
    frame:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
end

-- Fades from the pet's color at the bottom to nothing at the top.
local function tint(texture, color, alpha)
    texture:SetGradient("VERTICAL", CreateColor(color[1], color[2], color[3], alpha),
        CreateColor(color[1], color[2], color[3], 0))
end

local function createBar(parent, width, height)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetSize(width, height)
    b:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    b:SetMinMaxValues(0, 1)
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0, 0, 0, 0.7)
    back:SetAllPoints()
    local edge = CreateFrame("Frame", nil, b, "BackdropTemplate")
    edge:SetPoint("TOPLEFT", -3, 3)
    edge:SetPoint("BOTTOMRIGHT", 3, -3)
    border(edge, nil, 10)
    b.text = edge:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.text:SetPoint("CENTER")
    return b
end

local function updateBar(b, key, pet)
    local value = ns.ShouldHave(pet)
    local color = ns.PETS[key].color
    b:SetStatusBarColor(color[1], color[2], color[3])
    b:SetValue(value)
    -- Never show 100%: it is never certain.
    b.text:SetText(("%.1f%%"):format(math.min(value * 100, 99.9)))
end

local function createGlow(parent, size)
    local glow = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
    glow:SetTexture("Interface\\Cooldown\\star4")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    glow:SetSize(size, size)
    glow:Hide()
    return glow
end

---------------------------------------------------------------- 3D pets

local function creatureKnown(npc)
    local get = C_TooltipInfo and C_TooltipInfo.GetHyperlink
    if not get then return true end
    -- Asking also makes the client request an unknown creature from the server.
    local ok, data = pcall(get, ("unit:Creature-0-0-0-0-%d-0000000000"):format(npc))
    local text = ok and data and data.lines and data.lines[1] and data.lines[1].leftText
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return false end
    return text ~= "" and text ~= UNKNOWNOBJECT and text ~= RETRIEVING_DATA
end

local function setAnim(model, anim)
    if model.anim == anim then return end
    model.anim = anim
    if anim > 200 and model.HasAnimation and not model:HasAnimation(anim) then anim = ANIM_RUN end -- can't fly: run
    pcall(model.SetAnimation, model, anim)
end

function ns.ViewOf(key)
    return ns.db.views[key] or ns.PETS[key].view or { 1, 0, 0 }
end

-- Zooms and moves the pet so that it fits its frame.
local function applyView(m)
    local view = ns.ViewOf(m.key)
    if m.SetCamDistanceScale then m:SetCamDistanceScale(view[1] * (m.far or 1)) end
    if m.SetPosition then m:SetPosition(0, view[3], view[2]) end
end

-- A model with an icon under it that stays until the model has loaded.
local function createModel(parent, iconSize)
    local m = CreateFrame("PlayerModel", nil, parent)
    m:EnableMouse(false)
    if m.SetKeepModelOnHide then m:SetKeepModelOnHide(true) end
    m.icon = parent:CreateTexture(nil, "ARTWORK")
    m.icon:SetSize(iconSize, iconSize)
    m.icon:SetPoint("CENTER", m)
    m:SetScript("OnModelLoaded", function()
        if not m.key or m.loaded ~= m.key then return end
        m.icon:Hide()
        m:SetFacing(0.6)
        applyView(m)
        local anim = m.anim or ANIM_STAND
        m.anim = nil
        setAnim(m, anim)
    end)
    return m
end

-- Does nothing once the model is set; call again later if the creature was unknown.
local function loadModel(m)
    if m.loaded == m.key then return end
    local info, picked = ns.PETS[m.key], ns.db.models[m.key]
    if info.display and not picked then
        m.loaded = m.key
        pcall(m.SetDisplayInfo, m, info.display)
        return
    end
    for _, npc in ipairs(picked and { picked } or info.npcs) do
        if creatureKnown(npc) then
            m.loaded = m.key
            pcall(m.SetCreature, m, npc)
            return
        end
    end
end

local function setModelPet(m, key)
    m.key, m.loaded, m.anim = key, nil, nil
    m:ClearModel()
    m.icon:SetTexture(ns.PETS[key].icon)
    m.icon:Show()
    loadModel(m)
end

---------------------------------------------------------------- tooltip

-- How likely it was to be shiny by now. Small values get more decimals.
local function shinyText(pet)
    local percent = (1 - math.exp(pet.shinyMiss or 0)) * 100
    if percent <= 0 then return "0%" end
    if percent < 0.01 then return "under 0.01%" end
    return (percent < 1 and "%.2f%%" or "%.1f%%"):format(math.min(percent, 99.9))
end

local function tooltip(owner, key, hint)
    local info, pet = ns.PETS[key], ns.db.pets[key]
    local chance = math.min(ns.ShouldHave(pet) * 100, 99.9)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(("%s - Level %d"):format(ns.FullName(key), pet.level), 1, 0.82, 0)
    local rank, look, nextRank = ns.Rank(key), ns.Look(key), ns.NextRank(key)
    if rank then GameTooltip:AddLine(rank.name .. " rank", rankColor(rank)) end
    if look then
        local c = LOOKS[look].color
        GameTooltip:AddLine(LOOKS[look].title .. "!", c[1], c[2], c[3])
    end
    local earned = {}
    for _, name in ipairs(ns.SKINS) do
        local count = pet.skins[name]
        if count then table.insert(earned, LOOKS[name].title .. (count > 1 and " x" .. count or "")) end
    end
    if #earned > 0 then GameTooltip:AddLine("Skins: " .. table.concat(earned, ", "), 0.7, 0.7, 0.7) end
    GameTooltip:AddLine(("One roll for every %s."):format(info.per), 1, 1, 1)
    GameTooltip:AddDoubleLine("Chance per roll", oddsText(key, pet), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddDoubleLine("Rolls on this level", comma(pet.rolls), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddDoubleLine("Should have leveled by now", ("%.1f%%"):format(chance), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddDoubleLine("Total " .. info.total, comma(pet.total), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddDoubleLine("Shiny chance per roll", "1 in " .. comma(1 / ns.ShinyChance(key) + 0.5), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddDoubleLine("Should be shiny by now", shinyText(pet), 0.7, 0.7, 0.7, 1, 1, 1)
    if nextRank then
        GameTooltip:AddDoubleLine("Next rank", ("%s at level %d"):format(nextRank.name, nextRank.level), 0.7, 0.7, 0.7, rankColor(nextRank))
    end
    GameTooltip:AddDoubleLine("Luck right now", luckColored(ns.Luck(key)), 0.7, 0.7, 0.7, 1, 1, 1)
    local fed = ns.FedLeft(key)
    if fed then
        GameTooltip:AddLine(("Fed: +%d%% luck for %s more %s."):format(ns.TREAT_LUCK * 100, comma(fed), info.unit), 0.4, 0.9, 0.4)
    end
    local happy = ns.HappyLeft(key)
    if happy then
        GameTooltip:AddLine(("Happy: +%d%% luck for %d more seconds."):format(ns.HAPPY_LUCK * 100, happy), 0.4, 0.9, 0.4)
    elseif ns.HappyAgain(key) then
        GameTooltip:AddLine(("Petting gives luck again in %d min."):format(math.ceil(ns.HappyAgain(key) / 60)), 0.6, 0.6, 0.6)
    end
    if pet.relearn then
        GameTooltip:AddLine(("Relearning its skills: %d%% luck for %s more %s."):format(ns.RELEARN_LUCK * 100, comma(pet.relearn), info.unit), 1, 0.3, 0.3)
    end
    local points = pointsText(ns.FreePoints(key))
    if points then GameTooltip:AddLine(points .. " to spend") end
    if pet.petted then GameTooltip:AddDoubleLine("Petted", pet.petted == 1 and "once" or comma(pet.petted) .. " times", 0.7, 0.7, 0.7, 1, 1, 1) end
    if hint then GameTooltip:AddLine(hint, 0.5, 0.5, 0.5) end
    GameTooltip:Show()
end

local function hideTooltip()
    GameTooltip:Hide()
end

---------------------------------------------------------------- treat button

-- On the companion and on the picture above a skill tree: shows the treats and feeds one to the pet.
local function treatButtonTooltip(b)
    local key = b.petOf()
    local info, left = ns.PETS[key], ns.FedLeft(key)
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:AddLine(("Treats: %d"):format(ns.Treats()), 1, 1, 1)
    GameTooltip:AddLine(("Feeding one gives %s +%d%% luck for %s %s."):format(ns.NameOf(key), ns.TREAT_LUCK * 100,
        comma(ns.TreatLasts(key)), info.unit), 1, 0.82, 0, true)
    if left then
        GameTooltip:AddLine(("Fed: %s %s left. Another treat makes it last longer."):format(comma(left), info.unit),
            0.4, 0.9, 0.4, true)
    end
    if ns.Treats() > 0 then
        GameTooltip:AddLine("Click to feed.", 0.4, 0.9, 0.4)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Chance to find one", 1, 1, 1)
    for _, k in ipairs(ns.ORDER) do
        GameTooltip:AddDoubleLine(ns.PETS[k].name, ("1 in %s %s"):format(comma(ns.TreatOdds(k)), ns.PETS[k].unit),
            0.7, 0.7, 0.7, 1, 1, 1)
    end
    GameTooltip:Show()
end

local function createTreatButton(parent, size, model, petOf)
    local b = CreateFrame("Button", nil, parent)
    b:SetFrameLevel(model:GetFrameLevel() + 6)
    b:SetSize(size, size)
    b.petOf = petOf
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexture(ns.TREAT_ICON)
    b.edge = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.edge:SetPoint("TOPLEFT", -4, 4)
    b.edge:SetPoint("BOTTOMRIGHT", 4, -4)
    border(b.edge, nil, 12)
    b.count = b.edge:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.count:SetPoint("BOTTOMRIGHT", -2, 3)
    b:SetScript("OnEnter", treatButtonTooltip)
    b:SetScript("OnLeave", hideTooltip)
    b:SetScript("OnClick", function()
        if ns.FeedPet(petOf()) then treatButtonTooltip(b) end
    end)
    return b
end

local function refreshTreatButton(b)
    local treats = ns.Treats()
    b.icon:SetDesaturated(treats < 1)
    b.icon:SetAlpha(treats < 1 and 0.35 or 1)
    b.count:SetText(treats)
    if ns.FedLeft(b.petOf()) then
        b.edge:SetBackdropBorderColor(0.4, 0.9, 0.4, 1)
    elseif treats > 0 then
        b.edge:SetBackdropBorderColor(1, 0.8, 0.25, 1)
    else
        b.edge:SetBackdropBorderColor(0.45, 0.45, 0.45, 1)
    end
end

---------------------------------------------------------------- companion

local BUFF_SIZE, BUFFS_PER_ROW = 24, 5

local fakeDebuff -- /paw test debuff: only shows the icon

local function rollsToRelearn()
    return fakeDebuff or ns.db.pets[shownPet].relearn
end

-- The debuff after a skill reset.
local function relearnTooltip(icon)
    local info = ns.PETS[shownPet]
    GameTooltip:SetOwner(icon, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine("Relearning", 1, 0.3, 0.3)
    GameTooltip:AddLine(("%s has %d%% less luck after its skill reset."):format(ns.NameOf(shownPet), ns.RELEARN_LUCK * -100), 1, 0.82, 0, true)
    GameTooltip:AddLine(("%s %s left."):format(comma(rollsToRelearn() or 0), info.unit), 1, 1, 1)
    GameTooltip:Show()
end

local function treatTooltip(icon)
    local info = ns.PETS[shownPet]
    GameTooltip:SetOwner(icon, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine("Treat", 1, 1, 1)
    GameTooltip:AddLine(("%s has +%d%% luck."):format(ns.NameOf(shownPet), ns.TREAT_LUCK * 100), 1, 0.82, 0, true)
    GameTooltip:AddLine(("%s %s left."):format(comma(ns.FedLeft(shownPet) or 0), info.unit), 1, 1, 1)
    GameTooltip:Show()
end

local function happyTooltip(icon)
    GameTooltip:SetOwner(icon, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine("Happy", 1, 1, 1)
    GameTooltip:AddLine(("You petted %s: +%d%% luck for a moment."):format(ns.NameOf(shownPet), ns.HAPPY_LUCK * 100), 1, 0.82, 0, true)
    GameTooltip:Show()
end

local function buffTooltip(icon)
    if icon.happy then return happyTooltip(icon) end
    if icon.debuff then return relearnTooltip(icon) end
    if icon.treat then return treatTooltip(icon) end
    local skill = ns.SKILLS[shownPet][icon.index]
    GameTooltip:SetOwner(icon, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(skill.name, 1, 1, 1)
    GameTooltip:AddLine(ns.SkillText(shownPet, icon.index, ns.SkillsOf(shownPet)[icon.index] or 1), 1, 0.82, 0, true)
    if icon.active then
        GameTooltip:AddLine("Active now.", 0.4, 0.9, 0.4)
    else
        GameTooltip:AddLine(("Starts in %s %s."):format(icon.left, ns.PETS[shownPet].unit), 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

local function createBuff(i)
    local b = CreateFrame("Frame", nil, companion)
    b:SetSize(BUFF_SIZE, BUFF_SIZE)
    local column, row = (i - 1) % BUFFS_PER_ROW, math.floor((i - 1) / BUFFS_PER_ROW)
    b:SetPoint("TOPLEFT", companion, "BOTTOMLEFT", 5 + column * (BUFF_SIZE + 5), -4 - row * (BUFF_SIZE + 16))
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("TOP", b, "BOTTOM", 0, -1)
    b.red = b:CreateTexture(nil, "OVERLAY") -- the red frame of a debuff
    b.red:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
    b.red:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
    b.red:SetVertexColor(0.9, 0.1, 0.1)
    b.red:SetPoint("TOPLEFT", -2, 2)
    b.red:SetPoint("BOTTOMRIGHT", 2, -2)
    b:EnableMouse(true)
    b:SetScript("OnEnter", buffTooltip)
    b:SetScript("OnLeave", hideTooltip)
    return b
end

local function short(count)
    return count >= 10000 and math.ceil(count / 1000) .. "k" or count
end

-- Bright icons are active, grey ones count down to their next start.
local function refreshBuffs()
    local buffs, relearn, fed = ns.Buffs(shownPet), rollsToRelearn(), ns.FedLeft(shownPet)
    local happy = ns.HappyLeft(shownPet)
    if happy then table.insert(buffs, 1, { happy = true, active = true, text = happy .. "s" }) end
    if fed then table.insert(buffs, 1, { treat = true, active = true, text = short(fed) }) end
    if relearn then table.insert(buffs, 1, { debuff = true, active = true, text = short(relearn) }) end -- always first
    for i, buff in ipairs(buffs) do
        local b = companion.buffs[i] or createBuff(i)
        companion.buffs[i] = b
        b.index, b.active, b.left = buff.index, buff.active, buff.text
        b.debuff, b.treat, b.happy = buff.debuff, buff.treat, buff.happy
        b.icon:SetTexture(buff.debuff and "Interface\\Icons\\INV_Misc_Book_09"
            or buff.treat and ns.TREAT_ICON or buff.happy and ns.HAPPY_ICON or ns.SKILLS[shownPet][buff.index].icon)
        b.red:SetShown(buff.debuff == true)
        b.icon:SetDesaturated(not buff.active)
        b.icon:SetAlpha(buff.active and 1 or 0.55)
        b.text:SetText(type(buff.text) == "number" and comma(buff.text) or buff.text)
        local shade = buff.active and 1 or 0.6
        b.text:SetTextColor(shade, buff.debuff and 0.3 or shade, buff.debuff and 0.3 or shade)
        b:Show()
    end
    for i = #buffs + 1, #companion.buffs do companion.buffs[i]:Hide() end
end

local function refreshCompanion()
    local pet = ns.db.pets[shownPet]
    companion.name:SetText(mark(ns.Look(shownPet)) .. ns.NameOf(shownPet))
    companion.level:SetText("Lv " .. pet.level)
    companion.rolls:SetText(rollText(pet))
    local luck = ns.Luck(shownPet)
    companion.luck:SetText(luckColored(luck, " luck"))
    companion.points:SetText(pointsText(ns.FreePoints(shownPet)) or "")
    ns.UpdateGlow(companion.glow, shownPet)
    local rank = ns.Rank(shownPet)
    updateWash(companion.wash, rank)
    if rank then
        companion.plate:SetBackdropBorderColor(rankColor(rank))
        companion.level:SetTextColor(rankColor(rank))
    else
        companion.plate:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
        companion.level:SetTextColor(1, 1, 1)
    end
    updateBar(companion.bar, shownPet, pet)
    refreshTreatButton(companion.treat)
    refreshBuffs()
end

local function showPet(key)
    companion.refresh = refreshCompanion
    if shownPet == key then return end
    ns.NoteOut(shownPet, key)
    shownPet = key
    setModelPet(companion.model, key)
    refreshCompanion()
end

local function place()
    local p = ns.db.point
    companion:ClearAllPoints()
    if p then
        companion:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        companion:SetPoint("CENTER", UIParent, "CENTER", 300, -120)
    end
    companion:SetScale(ns.db.scale)
end

local inCombat = false

local function updateShown()
    companion:SetShown(ns.db.shown and not (ns.db.hideInCombat and inCombat))
end

-- For the options page and the slash commands.
function ns.SetOption(name, value)
    ns.db[name] = value
    updateShown()
    ns.UpdateMinimapButton()
    ns.RefreshOptions()
end

-- Changes the size around the spot where the companion stands.
function ns.SetScale(scale)
    local db = ns.db
    scale = math.max(0.5, math.min(3, math.floor(scale * 100 + 0.5) / 100))
    local p, ratio = db.point or { "CENTER", "CENTER", 300, -120 }, db.scale / scale
    db.point = { p[1], p[2], p[3] * ratio, p[4] * ratio }
    db.scale = scale
    place()
    ns.RefreshOptions()
end

function ns.ResetCompanion()
    ns.db.point, ns.db.scale = nil, 1
    place()
    ns.RefreshOptions()
end

local function createCompanion()
    local f = CreateFrame("Frame", "PawgressCompanion", UIParent)
    companion = f
    f:SetSize(150, 180)
    f.buffs = {}
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnMouseDown", function() f.dragged = false end)
    f:SetScript("OnDragStart", function()
        f.dragged = true
        if not ns.db.locked then f:StartMoving() end
    end)
    f:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local point, _, relative, x, y = f:GetPoint()
        ns.db.point = { point, relative, x, y }
    end)
    f:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            ns.ToggleWindow()
        elseif button == "LeftButton" and not f.dragged then
            if f.model.anim == ANIM_SLEEP then -- it wakes up
                ns.FoundSecret("sleep")
                idle = 0
                setAnim(f.model, ANIM_STAND)
            end
            ns.PetCompanion(shownPet)
            f.refresh() -- shows the luck at once
            f.showTooltip() -- with the new count
        end
    end)
    function f.showTooltip() tooltip(f, shownPet, "Click to pet it, drag to move. Right-click for all pets.") end
    f:SetScript("OnEnter", f.showTooltip)
    f:SetScript("OnLeave", hideTooltip)

    f.glow = createGlow(f, 190)
    f.glow:SetPoint("CENTER", f, "TOP", 0, -62)
    f.model = createModel(f, 56)
    f.model:SetPoint("TOPLEFT")
    f.model:SetPoint("TOPRIGHT")
    f.model:SetHeight(124)
    ns.InitReactions(f, function() return shownPet end, applyView)
    f.treat = createTreatButton(f, 24, f.model, function() return shownPet end)
    f.treat:SetPoint("TOPRIGHT", -4, -4)

    -- The name plate under the pet.
    local plate = CreateFrame("Frame", nil, f, "BackdropTemplate")
    plate:SetPoint("BOTTOMLEFT")
    plate:SetPoint("BOTTOMRIGHT")
    plate:SetHeight(58)
    border(plate, "Interface\\Tooltips\\UI-Tooltip-Background", 14)
    plate:SetBackdropColor(0.05, 0.05, 0.1, 0.85)
    f.plate = plate
    f.wash = createWash(plate, -4, 4)

    f.name = plate:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.name:SetPoint("TOPLEFT", 9, -8)
    f.level = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.level:SetPoint("TOPRIGHT", -9, -8)
    f.bar = createBar(plate, 128, 11)
    f.bar:SetPoint("TOP", 0, -25)
    f.rolls = plate:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.rolls:SetPoint("BOTTOMLEFT", 9, 8)
    f.luck = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.luck:SetPoint("BOTTOMRIGHT", -9, 8)
    f.points = plate:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.points:SetPoint("BOTTOM", f, "TOP", 0, 2)

    place()

    inCombat = InCombatLockdown() and true or false
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_DISABLED") -- combat starts
    events:RegisterEvent("PLAYER_REGEN_ENABLED")  -- combat ends
    events:SetScript("OnEvent", function(_, event)
        inCombat = event == "PLAYER_REGEN_DISABLED"
        updateShown()
    end)
    updateShown()
end

---------------------------------------------------------------- pet window

local CARD_W, CARD_H, GAP, COLUMNS = 152, 214, 8, 6
local FOOTER = 22

local function refreshWindow()
    local levels, skins = 0, 0
    for _, key in ipairs(ns.ORDER) do
        local card, pet = window.cards[key], ns.db.pets[key]
        local luck = ns.Luck(key)
        levels = levels + pet.level
        for _, name in ipairs(ns.SKINS) do
            if pet.skins[name] then skins = skins + 1 end
        end
        card.name:SetText(ns.NameOf(key))
        card.level:SetText("Level " .. pet.level)
        card.rolls:SetText(rollText(pet))
        card.odds:SetText(oddsText(key, pet))
        local points = ns.FreePoints(key)
        card.badge:SetShown(points > 0)
        card.badge.text:SetText(points)
        card.active:SetShown(key == shownPet)
        local left = pet.relearn and (" luck (%s left)"):format(comma(pet.relearn)) or " luck"
        card.luck:SetText((luck ~= 0 or pet.relearn) and luckColored(luck, left) or pointsText(points) or "Click for skills")
        local rank, look = ns.Rank(key), ns.Look(key)
        card.star:SetShown(look ~= nil)
        if look then card.star:SetTexture(LOOKS[look].icon) end
        ns.UpdateGlow(card.glow, key)
        updateWash(card.wash, rank)
        updateBar(card.bar, key, pet)
        if rank then
            card:SetBackdropBorderColor(rankColor(rank))
            card.level:SetTextColor(rankColor(rank))
        else
            card:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
            card.level:SetTextColor(1, 1, 1)
        end
    end
    local reached, goals = ns.MilestoneCount()
    local stats, treats = window.stats, ns.Treats()
    stats.level.value:SetText(comma(levels))
    stats.skins.value:SetText(("%d / %d"):format(skins, #ns.ORDER * #ns.SKINS))
    stats.goals.value:SetText(("%d / %d"):format(reached, goals))
    stats.treats.value:SetText(treats)
    stats.treats.icon:SetDesaturated(treats == 0)
    window.testMode:SetShown(ns.IsTestMode())
end

local function loadCards()
    for _, key in ipairs(ns.ORDER) do
        local m = window.cards[key].model
        if m.key ~= key then setModelPet(m, key) else loadModel(m) end
    end
end

local function createCard(w, key)
    local info = ns.PETS[key]
    local card = CreateFrame("Frame", nil, w.grid, "BackdropTemplate")
    card:SetSize(CARD_W, CARD_H)
    border(card, "Interface\\FrameGeneral\\UI-Background-Marble", 14)

    card.wash = createWash(card, -112, 4)

    -- The stage: the pet on a backdrop in its own color.
    local stage = CreateFrame("Frame", nil, card)
    stage:SetPoint("TOPLEFT", 4, -4)
    stage:SetPoint("TOPRIGHT", -4, -4)
    stage:SetHeight(108)
    local color = stage:CreateTexture(nil, "BACKGROUND", nil, 1)
    color:SetTexture(WHITE)
    color:SetAllPoints()
    tint(color, info.color, 0.4)
    card.glow = createGlow(stage, 140)
    card.glow:SetPoint("CENTER")
    card.model = createModel(stage, 52)
    card.model:SetPoint("TOPLEFT", 0, -4)
    card.model:SetPoint("BOTTOMRIGHT")

    -- Text sits on its own layer above the model.
    local top = CreateFrame("Frame", nil, card)
    top:SetAllPoints()
    top:SetFrameLevel(card.model:GetFrameLevel() + 5)
    local hover = top:CreateTexture(nil, "OVERLAY")
    hover:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    hover:SetBlendMode("ADD")
    hover:SetPoint("TOPLEFT", 5, -114)
    hover:SetPoint("BOTTOMRIGHT", -5, 5)
    hover:SetAlpha(0.35)
    hover:Hide()
    card.star = top:CreateTexture(nil, "OVERLAY")
    card.star:SetSize(18, 18)
    card.star:SetPoint("TOPRIGHT", -9, -9)

    card.active = top:CreateFontString(nil, "OVERLAY", "GameFontGreenSmall")
    card.active:SetPoint("TOPLEFT", 10, -11)
    card.active:SetText("Active")

    -- Unspent skill points, in the lower right corner of the picture.
    card.badge = CreateFrame("Frame", nil, top, "BackdropTemplate")
    card.badge:SetSize(24, 24)
    card.badge:SetPoint("BOTTOMRIGHT", stage, -5, 5)
    border(card.badge, "Interface\\Tooltips\\UI-Tooltip-Background", 12)
    card.badge:SetBackdropColor(0.35, 0.2, 0, 1)
    card.badge:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
    local shine = card.badge:CreateTexture(nil, "OVERLAY")
    shine:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    shine:SetBlendMode("ADD")
    shine:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    shine:SetSize(44, 44)
    shine:SetPoint("CENTER")
    card.badge.text = card.badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    card.badge.text:SetPoint("CENTER")

    card.name = top:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    card.name:SetPoint("TOPLEFT", 10, -118)
    card.level = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.level:SetPoint("TOPRIGHT", -10, -119)
    card.action = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.action:SetPoint("TOPLEFT", 10, -135)
    card.action:SetText("1 roll per " .. info.per)
    card.bar = createBar(top, CARD_W - 24, 12)
    card.bar:SetPoint("TOP", 0, -154)
    card.rolls = top:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.rolls:SetPoint("BOTTOMLEFT", 10, 26)
    card.odds = top:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.odds:SetPoint("BOTTOMRIGHT", -10, 26)
    card.luck = top:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.luck:SetPoint("BOTTOMLEFT", 10, 10)

    card:EnableMouse(true)
    card:RegisterForDrag("LeftButton")
    card:SetScript("OnMouseDown", function() card.dragged = false end)
    card:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" and not card.dragged then
            hideTooltip()
            ns.OpenTree(key)
        end
    end)
    card:SetScript("OnDragStart", function()
        card.dragged = true
        w:StartMoving()
    end)
    card:SetScript("OnDragStop", function() w:StopMovingOrSizing() end)
    card:SetScript("OnEnter", function()
        hover:Show()
        setAnim(card.model, info.anim) -- the pet runs while you point at it
        tooltip(card, key, "Click for the skill tree.")
    end)
    card:SetScript("OnLeave", function()
        hover:Hide()
        setAnim(card.model, ANIM_STAND)
        hideTooltip()
    end)
    return card
end

-- 1: the pets, 2: diary, 3: how it works, 4: options.
local function selectTab(id)
    PanelTemplates_SetTab(window, id)
    window.milestones:SetShown(id == 3)
    window.info:SetShown(id == 4)
    window.options:SetShown(id == 5)
    if id == 2 then ns.ShowDiary(shownPet) else window.diary:Hide() end
    if id == 1 then
        ns.CloseTree() -- back to all pets
    else
        window.tree:Hide()
        window.grid:Hide()
    end
end

-- A number in the line above the pages: icon, label and value. Without a label, the icon says it all.
local function createStat(w, width, icon, label, help, onClick)
    local b = CreateFrame("Button", nil, w)
    b:SetSize(width, 26)
    local light = b:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 0.82, 0, 0.12)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(22, 22)
    b.icon:SetPoint("LEFT", 4, 0)
    b.icon:SetTexture(icon)
    b.value = b:CreateFontString(nil, "ARTWORK", label and "GameFontHighlight" or "GameFontHighlightLarge")
    if label then
        local name = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        name:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
        name:SetText(label)
        b.value:SetPoint("LEFT", name, "RIGHT", 7, 0)
    else
        b.value:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)
    end
    b:SetScript("OnEnter", function()
        GameTooltip:SetOwner(b, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:AddLine(label or "Treats", 1, 1, 1)
        GameTooltip:AddLine(help, 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", hideTooltip)
    b:SetScript("OnClick", onClick)
    b:RegisterForDrag("LeftButton") -- the window can still be dragged here
    b:SetScript("OnDragStart", function() w:StartMoving() end)
    b:SetScript("OnDragStop", function() w:StopMovingOrSizing() end)
    return b
end

function ns.OpenTab(id)
    window:Show()
    selectTab(id)
end

local function createWindow()
    local w = CreateFrame("Frame", "PawgressWindow", UIParent, "ButtonFrameTemplate")
    window = w
    local rows = math.ceil(#ns.ORDER / COLUMNS)
    -- The template puts its inset 4 from the left, 6 from the right, 60 from the top and 4 from the bottom.
    w:SetSize(COLUMNS * (CARD_W + GAP) + GAP + 10, rows * (CARD_H + GAP) + GAP + FOOTER + 64)
    w:SetPoint("CENTER")
    w:SetFrameStrata("HIGH")
    w:SetToplevel(true)
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:EnableMouse(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)
    tinsert(UISpecialFrames, "PawgressWindow") -- Escape closes it
    ButtonFrameTemplate_HideButtonBar(w)
    w:SetTitle("Pawgress")
    if w.SetPortraitToAsset then w:SetPortraitToAsset("Interface\\AddOns\\Pawgress\\Paw") end
    w.stats = {
        level = createStat(w, 150, "Interface\\AddOns\\Pawgress\\Paw", "Total level", "The levels of all your pets together."),
        skins = createStat(w, 130, LOOKS.shiny.icon, "Skins", "Shiny, prismatic and cursed: every pet can earn all three."),
        goals = createStat(w, 165, "Interface\\Icons\\INV_BannerPVP_02", "Milestones", "Click to see them all. Secret ones count too.",
            function() ns.OpenMilestones() end),
        treats = createStat(w, 62, ns.TREAT_ICON, nil, "Found now and then while your pets level. Feed one with the treat button on the companion or in a pet's skill tree."),
    }
    w.stats.level:SetPoint("TOPLEFT", 80, -29)
    w.stats.skins:SetPoint("LEFT", w.stats.level, "RIGHT", 16, 0)
    w.stats.goals:SetPoint("LEFT", w.stats.skins, "RIGHT", 16, 0)
    w.stats.treats:SetPoint("TOPRIGHT", -14, -29)
    w.testMode = w:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    w.testMode:SetPoint("RIGHT", w.stats.treats, "LEFT", -20, 0)
    w.testMode:SetText("|cffff6060Test mode|r")

    w.grid = CreateFrame("Frame", nil, w.Inset)
    w.grid:SetAllPoints()
    local note = w.grid:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("BOTTOM", 0, 8)
    note:SetText("The bar shows how likely it was to have leveled by now, luck included.")
    w.cards = {}
    for i, key in ipairs(ns.ORDER) do
        local card = createCard(w, key)
        local column, row = (i - 1) % COLUMNS, math.floor((i - 1) / COLUMNS)
        card:SetPoint("TOPLEFT", GAP + column * (CARD_W + GAP), -GAP - row * (CARD_H + GAP))
        w.cards[key] = card
    end

    w.tree = ns.CreateTree(w.Inset, {
        grid = w.grid, refresh = refreshWindow, border = border, tint = tint, comma = comma,
        rankColor = rankColor, shinyText = shinyText, createWash = createWash, updateWash = updateWash, looks = LOOKS, createGlow = createGlow, createBar = createBar, updateBar = updateBar, createModel = createModel,
        setModelPet = setModelPet, oddsText = oddsText, luckColored = luckColored, pointsText = pointsText,
        hideTooltip = hideTooltip, createTreatButton = createTreatButton, refreshTreatButton = refreshTreatButton,
    })
    w.info = ns.CreateInfo(w.Inset, comma)
    w.options = ns.CreateOptions(w.Inset)
    w.diary = ns.CreateDiary(w.Inset, { comma = comma, border = border, mark = mark, hideTooltip = hideTooltip })

    w.milestones = ns.CreateMilestones(w.Inset, { comma = comma, hideTooltip = hideTooltip, setTitle = function(text) w:SetTitle(text) end })
    ns.ShowRewards()

    w.Tabs = {}
    for id, label in ipairs({ "Pets", "Diary", "Milestones", "How it works", "Options" }) do
        local tab = CreateFrame("Button", "PawgressWindowTab" .. id, w, "PanelTabButtonTemplate")
        tab:SetID(id)
        tab:SetText(label)
        if id == 1 then
            tab:SetPoint("TOPLEFT", w, "BOTTOMLEFT", 11, 2)
        else
            tab:SetPoint("LEFT", w.Tabs[id - 1], "RIGHT", 3, 0)
        end
        tab:SetScript("OnClick", function() selectTab(id) end)
        w.Tabs[id] = tab
    end
    PanelTemplates_SetNumTabs(w, #w.Tabs)

    w:Hide()
    w:SetScript("OnShow", function()
        loadCards()
        selectTab(1) -- always open with all pets
    end)
end

function ns.ToggleWindow()
    window:SetShown(not window:IsShown())
end

function ns.OpenMilestones()
    window:Show()
    selectTab(3)
end

function ns.OpenOptions()
    window:Show()
    selectTab(5)
end

---------------------------------------------------------------- toast

local TOAST_W, TOAST_H, STAGE_W = 360, 98, 98
local TOAST_Y, TOAST_DROP, TOAST_IN = -160, 30, 0.25 -- it slides down into place

-- Pop-ups that wait for the one on screen. Each is shorter while others wait.
local waiting, MOST_WAITING = {}, 10
local TOAST_SECS, RARE_SECS = 5, 9
local TOAST_SHORT, RARE_SHORT = 3, 5
local showToast

local function placeToast(share)
    toast:ClearAllPoints()
    toast:SetPoint("TOP", 0, TOAST_Y + TOAST_DROP * (1 - share))
end

local function createToast()
    local t = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    toast = t
    t:SetSize(TOAST_W, TOAST_H)
    t:SetFrameStrata("DIALOG") -- above the window
    border(t, "Interface\\FrameGeneral\\UI-Background-Marble", 16)

    -- Left: the pet, or the picture of a milestone, on a backdrop in its color.
    local stage = CreateFrame("Frame", nil, t)
    stage:SetPoint("TOPLEFT", 4, -4)
    stage:SetPoint("BOTTOMLEFT", 4, 4)
    stage:SetWidth(STAGE_W)
    t.tint = stage:CreateTexture(nil, "BACKGROUND", nil, 1)
    t.tint:SetTexture(WHITE)
    t.tint:SetAllPoints()
    t.glow = createGlow(stage, 120)
    t.glow:SetPoint("CENTER")
    t.model = createModel(stage, 48)
    t.model.far = 1.3 -- the pet runs in a small square: keep its nose and tail inside
    t.model:SetAllPoints()
    t.picture = stage:CreateTexture(nil, "ARTWORK")
    t.picture:SetSize(52, 52)
    t.picture:SetPoint("CENTER")
    local top = CreateFrame("Frame", nil, t) -- above the model
    top:SetAllPoints()
    top:SetFrameLevel(t.model:GetFrameLevel() + 5)
    t.badge = top:CreateTexture(nil, "OVERLAY")
    t.badge:SetSize(26, 26)
    t.badge:SetPoint("BOTTOMRIGHT", stage, -4, 6)

    local words = TOAST_W - STAGE_W - 28
    local function text(font)
        local s = top:CreateFontString(nil, "OVERLAY", font)
        s:SetWidth(words)
        s:SetJustifyH("LEFT")
        return s
    end
    t.head = text("GameFontNormalSmall")
    t.head:SetPoint("TOPLEFT", STAGE_W + 16, -14)
    t.title = text("GameFontNormal")
    t.title:SetPoint("TOPLEFT", t.head, "BOTTOMLEFT", 0, -5)
    t.title:SetTextColor(1, 1, 1)
    t.text = text("GameFontHighlightSmall")
    t.text:SetPoint("TOPLEFT", t.title, "BOTTOMLEFT", 0, -5)
    t.text:SetSpacing(2)
    t.text:SetTextColor(0.8, 0.8, 0.8)

    -- A short flash when it appears.
    t.flash = top:CreateTexture(nil, "OVERLAY")
    t.flash:SetTexture(WHITE)
    t.flash:SetBlendMode("ADD")
    t.flash:SetPoint("TOPLEFT", 4, -4)
    t.flash:SetPoint("BOTTOMRIGHT", -4, 4)

    t:SetScript("OnUpdate", function(_, dt)
        t.left, t.age = t.left - dt, t.age + dt
        if t.left <= 0 then
            t:Hide()
            local nextOne = table.remove(waiting, 1)
            if nextOne then showToast(nextOne[1], nextOne[2], nextOne[3], nextOne[4], nextOne[5]) end
            return
        end
        local share = math.min(1, t.age / TOAST_IN)
        t:SetAlpha(math.min(share, t.left, 1))
        if not t.placed then
            placeToast(1 - (1 - share) ^ 2)
            t.placed = share == 1
        end
        t.flash:SetAlpha(math.max(0, 0.35 * (1 - t.age / 0.7)))
        if t.look then ns.UpdateGlow(t.glow, nil, t.look) end -- prismatic changes color
    end)
    t:Hide()
end

-- key: a pet, or the picture to show. rare: bigger and longer.
-- style: head (what happened), color, and maybe look (a skin), glow, badge (a small icon) or back (two colors).
showToast = function(key, title, text, rare, style)
    local isPet = ns.PETS[key] ~= nil
    local color = style.color or ns.PETS[key].color
    toast:SetBackdropBorderColor(color[1], color[2], color[3], 1)
    toast.head:SetText(style.head)
    toast.head:SetTextColor(color[1], color[2], color[3])
    toast.title:SetText(title)
    toast.text:SetText(text)
    if style.back then
        local up, down = style.back[1], style.back[2]
        toast.tint:SetGradient("VERTICAL", CreateColor(down[1], down[2], down[3], 1), CreateColor(up[1], up[2], up[3], 1))
    else
        tint(toast.tint, isPet and ns.PETS[key].color or color, 0.5)
    end
    toast.look = style.look
    toast.glow:SetShown(style.glow or style.look ~= nil)
    toast.glow:SetVertexColor(color[1], color[2], color[3])
    toast.badge:SetShown(style.badge ~= nil)
    toast.badge:SetTexture(style.badge)
    toast.picture:SetShown(not isPet)
    toast:SetScale(rare and 1.25 or 1)
    toast.rare = rare
    toast.left = #waiting > 0 and (rare and RARE_SHORT or TOAST_SHORT) or rare and RARE_SECS or TOAST_SECS
    toast.age, toast.placed = 0, false
    toast:SetAlpha(0)
    placeToast(0)
    toast:Show()
    toast.model:SetShown(isPet)
    if isPet then
        if toast.model.key ~= key then setModelPet(toast.model, key) else loadModel(toast.model) end
        setAnim(toast.model, ns.PETS[key].anim)
    else
        toast.model.icon:Hide()
        toast.model.key = nil
        toast.picture:SetTexture(key)
    end
    if ns.db.sound then ns.PlayNews(rare) end
end

-- Shows it now, or after the ones before it.
local function queueToast(...)
    if not toast:IsShown() then
        showToast(...)
    elseif #waiting < MOST_WAITING then
        table.insert(waiting, { ... })
        -- The one on screen makes room sooner, but still fades out.
        toast.left = math.min(toast.left, math.max(1, (toast.rare and RARE_SHORT or TOAST_SHORT) - toast.age))
    end
end

-- Says it in chat and shows a pop-up, as far as the options want that for one of these kinds of news.
-- preview: true shows everything, "pop" only the pop-up.
local function announce(kinds, preview, line, ...)
    local pop, chat = preview, preview == true
    for _, kind in ipairs(kinds) do
        if not preview then pop, chat = pop or ns.db["pop" .. kind], chat or ns.db["chat" .. kind] end
    end
    if chat then say(line) end
    if pop and preview then showToast(...) elseif pop then queueToast(...) end -- a test is shown at once
end

-- preview: for /paw test, shows everything whatever the options say.
local function levelUp(key, level, rolls, cursed, preview)
    local name, isRank = ns.NameOf(key), false
    local points = pointsText(ns.FreePoints(key))
    local perk = points and "\n" .. points .. " to spend" or ""
    local title, extra = ("%s reached level %d!"):format(name, level), ""
    local style = { head = "New level" }
    for _, rank in ipairs(ns.RANKS) do
        if rank.level == level then
            isRank = true
            title = ("%s is now %s!"):format(name, rank.name)
            style = { head = "New rank", color = rank.color, glow = true }
            extra = (" It is now |cffffd100%s|r!"):format(rank.name)
        end
    end
    if cursed then
        title = mark("cursed") .. name .. " is cursed!"
        style = { head = "Cursed", color = LOOKS.cursed.color, look = "cursed" }
        extra = extra .. " So much bad luck left it " .. mark("cursed") .. "cursed" .. (cursed > 1 and " again." or ".")
    end
    local line = ("%s reached level |cffffd100%d|r after %s %s.%s"):format(ns.FullName(key), level, comma(rolls), rolls == 1 and "roll" or "rolls", extra)
    if ns.db.celebrate then ns.React(isRank and "rank" or "level", key) end
    local kinds = { isRank and "Rank" or "Level" }
    if cursed then table.insert(kinds, "Skin") end
    announce(kinds, preview, line, key, title, ("Level %d took %s rolls."):format(level, comma(rolls)) .. perk, cursed, style)
end

local function turnedShiny(key, look, count, preview)
    local info, pet = ns.PETS[key], ns.db.pets[key]
    local title = ("%s%s turned %s%s!"):format(mark(look), ns.NameOf(key), look, count > 1 and " again" or "")
    local text = count > 1 and ("That makes %d times."):format(count)
        or ("It took %s %s."):format(comma(pet.total), info.total)
    if ns.db.celebrate then ns.React("rank", key) end
    announce({ "Skin" }, preview, title .. " " .. text, key, title, text, true,
        { head = "New skin", color = LOOKS[look].color, look = look })
end

ns.OnShiny = function(key, look, count)
    turnedShiny(key, look, count)
    refreshCompanion()
    refreshWindow()
end

ns.OnLevelUp = function(key, level, rolls, cursed) levelUp(key, level, rolls, cursed) end

-- Feeds one treat and updates everything that shows it.
function ns.FeedPet(key)
    if not ns.Feed(key) then return false end
    if ns.db.sound then pcall(PlaySound, 856) end
    refreshCompanion()
    refreshWindow()
    ns.RefreshTree()
    ns.RefreshDiary()
    return true
end

function ns.ResetEverything()
    waiting = {}
    ns.ResetProgress()
    ns.ShowRewards()
    ns.RefreshMilestones()
    refreshCompanion()
    refreshWindow()
    ns.RefreshTree()
    ns.RefreshDiary()
    say("all progress is gone, every pet starts again at level 1.")
end

local function foundTreat(key, preview)
    local title = ns.NameOf(key) .. " found a treat!"
    refreshCompanion()
    announce({ "Treat" }, preview, title .. " Click the treat on your companion to feed it, or pick another pet in |cffffd100/paw|r.",
        key, title, "Feed it to a pet for extra luck.", false, { head = "Treat", badge = ns.TREAT_ICON })
end

ns.OnTreat = function(key) foundTreat(key) end

local function reached(m, preview)
    announce({ "Goal" }, preview, ("milestone reached: |cffffd100%s|r. %s - pick it in |cffffd100/paw milestones|r."):format(m.name, ns.RewardText(m)),
        ns.MilestoneIcon(m), m.name .. "!", m.text .. "\n" .. ns.RewardText(m), true, { head = "Milestone reached", color = GOLD, glow = not m.back, back = m.back })
end

ns.OnMilestone = function(m) reached(m) end

ns.OnOldMilestones = function(count)
    say(("your pets have already reached %d milestone%s. See |cffffd100/paw milestones|r."):format(count, count == 1 and "" or "s"))
end

ns.OnRelearned = function(key)
    say(ns.NameOf(key) .. " has relearned its skills. Its luck is back to normal.")
end

-- The options page shows one example after the other. Nothing changes. Gives the name of the example.
local example = 0

function ns.ShowExample()
    local pet, rank = ns.db.pets[shownPet], ns.RANKS[1]
    local examples = {
        { "new level", function() levelUp(shownPet, pet.level + 1, pet.rolls, nil, "pop") end },
        { "new rank", function() levelUp(shownPet, rank.level, pet.rolls, nil, "pop") end },
        { "new skin", function() turnedShiny(shownPet, "shiny", 1, "pop") end },
        { "treat found", function() foundTreat(shownPet, "pop") end },
        { "milestone", function() reached(ns.MILESTONES[1], "pop") end },
    }
    example = example % #examples + 1
    examples[example][2]()
    return examples[example][1]
end

---------------------------------------------------------------- updates

-- Brings a pet out for some seconds, then the movement pet returns.
function ns.ShowGuest(key, seconds)
    guest, guestLeft = key, seconds
    idle = 0
end

function ns.UpdateUI(key, moving, dt)
    if moving then
        traveler = key
        ns.db.last = key
    end
    if guest then
        guestLeft = guestLeft - dt
        if guestLeft <= 0 then guest = nil end
    end
    showPet(guest or traveler)

    still = (moving or guest == "gryphon") and 0 or still + dt
    if still >= STILL_FOR then ns.FoundSecret("idle") end
    if moving or guest == "gryphon" then
        idle = 0
        setAnim(companion.model, ns.PETS[shownPet].anim)
    else
        idle = idle + dt
        setAnim(companion.model, idle > SLEEP_AFTER and ANIM_SLEEP or ANIM_STAND)
    end

    if companion.glow:IsShown() then
        ns.UpdateGlow(companion.glow, shownPet)
        companion.glow:SetAlpha(0.6 + 0.25 * math.sin(GetTime() * 2))
    end

    sinceModel = sinceModel + dt
    if sinceModel >= 1 then
        sinceModel = 0
        ns.CheckMilestones()
        loadModel(companion.model)
        if toast:IsShown() and toast.model.key then loadModel(toast.model) end
        if window:IsShown() then
            loadCards()
            if window.tree:IsShown() then loadModel(window.tree.model) end
        end
    end
    sinceText = sinceText + dt
    if sinceText >= 0.2 then
        sinceText = 0
        refreshCompanion()
        if window:IsShown() then
            refreshWindow()
            ns.RefreshTree()
            ns.RefreshDiary()
            ns.RefreshMilestones()
        end
    end
end

---------------------------------------------------------------- commands

-- Calls the function for every model that shows this pet.
local function eachModel(key, func)
    for _, m in ipairs({ companion.model, window.cards[key].model, window.tree.model }) do
        if m.key == key then func(m, key) end
    end
end

local resetAsked -- when /paw testreset was typed the first time
local RESET_SECONDS = 30

local function command(message)
    local cmd, arg = (message or ""):lower():match("^(%S*)%s*(.-)%s*$")
    local db = ns.db
    if cmd == "" then
        ns.ToggleWindow()
    elseif cmd == "info" then
        window:Show()
        selectTab(4)
    elseif cmd == "welcome" then
        ns.ShowWelcome()
    elseif cmd == "milestones" then
        window:Show()
        selectTab(3)
    elseif cmd == "diary" then
        window:Show()
        selectTab(2)
    elseif cmd == "options" then
        ns.OpenOptions()
    elseif cmd == "companion" then
        ns.SetOption("shown", not db.shown)
        say("companion " .. (db.shown and "shown." or "hidden. Pets still level."))
    elseif cmd == "lock" then
        ns.SetOption("locked", not db.locked)
        say("companion " .. (db.locked and "locked." or "unlocked."))
    elseif cmd == "sound" then
        ns.SetOption("sound", not db.sound)
        say("sound " .. (db.sound and "on." or "off."))
    elseif cmd == "minimap" then
        ns.SetOption("minimap", not db.minimap)
        say("minimap button " .. (db.minimap and "shown." or "hidden."))
    elseif cmd == "scale" and tonumber(arg) then
        ns.SetScale(tonumber(arg))
        say("companion size set to " .. db.scale .. ".")
    elseif cmd == "reset" then
        ns.ResetCompanion()
        say("companion position and size reset.")
    elseif cmd == "model" then
        local key, npc = arg:match("^(%a+)%s*(%d*)$")
        if not ns.PETS[key] then
            say("/paw model <pet> <creature ID>, without an ID for the default. Pets: " .. table.concat(ns.ORDER, ", "))
            return
        end
        db.models[key] = tonumber(npc)
        eachModel(key, setModelPet)
        ns.ShowGuest(key, 15)
        say(ns.PETS[key].name .. (db.models[key] and " now uses creature " .. npc .. "." or " uses its default model."))
    elseif cmd == "view" then
        local key, zoom, up, right = arg:match("^(%a+)%s*([%d.]*)%s*([%d.-]*)%s*([%d.-]*)$")
        if not ns.PETS[key] then
            say("/paw view <pet> <zoom> <up> <right>, for example: /paw view owl 1.5 0.4 0. Without numbers for the default.")
            return
        end
        zoom = tonumber(zoom)
        db.views[key] = zoom and { math.max(0.3, math.min(5, zoom)), tonumber(up) or 0, tonumber(right) or 0 } or nil
        eachModel(key, applyView)
        local view = db.views[key] or ns.PETS[key].view or { 1, 0, 0 }
        say(("%s view: zoom %s, up %s, right %s."):format(ns.PETS[key].name, view[1], view[2], view[3]))
    elseif cmd == "testpoints" then
        if ns.ToggleTestMode() then
            say("test mode on: 99 extra skill points for every pet. Your real skills are safe, and rolls still use them.")
        else
            say("test mode off: your real skills are back.")
        end
        refreshCompanion()
        refreshWindow()
        ns.RefreshTree()
    elseif cmd == "look" or cmd == "testshiny" then
        local name = cmd == "testshiny" and "shiny" or arg
        if name == "" then ns.StopPreview() end
        local on = ns.TogglePreview(name)
        if on then
            say("preview on: all pets look " .. name .. ". Nothing is saved, type it again to turn it off.")
        elseif on == false or name == "" then
            say("preview off. To see one: /paw look shiny, prismatic, cursed, bronze, silver, gold or diamond.")
        else
            say("/paw look shiny | prismatic | cursed | bronze | silver | gold | diamond")
        end
        refreshCompanion()
        refreshWindow()
        ns.RefreshTree()
    elseif cmd == "feed" then
        local info = ns.PETS[shownPet]
        if ns.FeedPet(shownPet) then
            say(("%s eats a treat: +%d%% luck for %s %s. Treats left: %d."):format(ns.NameOf(shownPet), ns.TREAT_LUCK * 100,
                comma(ns.FedLeft(shownPet)), info.unit, ns.Treats()))
        else
            say("you have no treats. Every roll of any pet has a small chance to find one.")
        end
    elseif cmd == "testreset" then
        if resetAsked and GetTime() - resetAsked <= RESET_SECONDS then
            resetAsked = nil
            ns.ResetEverything()
        else
            resetAsked = GetTime()
            say(("this deletes ALL progress of every pet and can't be undone. To do it, type |cffffd100/paw testreset|r again within %d seconds."):format(RESET_SECONDS))
        end
    elseif cmd == "testmilestones" then
        if ns.ToggleTestMilestones() then
            say("test on: you can try every title and background. Nothing is saved, type it again for your own.")
        else
            say("test off: your own title and background are back.")
        end
        ns.ShowRewards()
        window:Show()
        selectTab(3)
        ns.RefreshMilestones()
    elseif cmd == "testdiary" then
        if ns.ToggleTestDiary() then
            say("test data on: the diary shows a made-up player. Nothing is saved, type it again to see your own diary.")
        else
            say("test data off: the diary is yours again.")
        end
        window:Show()
        selectTab(2)
        ns.ShowDiary("all")
    elseif cmd == "name" then
        local had = ns.db.pets[shownPet].nick
        ns.SetName(shownPet, (message or ""):match("^%s*%S+%s+(.*)$")) -- not in lower case
        if ns.db.pets[shownPet].nick then
            say(("your %s is now called %s."):format(ns.PETS[shownPet].name, ns.NameOf(shownPet)))
        elseif had then
            say(("%s is just your %s again."):format(had, ns.PETS[shownPet].name))
        else
            say(("to name the pet that is out: /paw name Fluffy (up to %d letters)."):format(ns.NAME_LETTERS))
        end
        refreshCompanion()
        refreshWindow()
        ns.RefreshTree()
    elseif cmd == "testtreats" then
        if ns.ToggleTreatTest() then
            say("treat test on: you have 10 treats to feed. Nothing is saved, and real rolls don't get the luck.")
        else
            say("treat test off: your real treats are back.")
        end
        refreshCompanion()
        refreshWindow()
        ns.RefreshTree()
    elseif cmd == "testskins" then
        if ns.ToggleSkinTest() then
            say("skin test on: every pet has all skins. Click a pet in /paw to switch them. Nothing is saved.")
        else
            say("skin test off: your real skins are back.")
        end
        refreshCompanion()
        refreshWindow()
        ns.RefreshTree()
    elseif cmd == "test" then
        local pet = db.pets[shownPet]
        if arg == "debuff" then
            fakeDebuff = not fakeDebuff and 625 or nil
            refreshCompanion()
            say(fakeDebuff and "debuff preview on. Your luck is unchanged, type it again to turn it off." or "debuff preview off.")
            return
        end
        if arg == "treat" then
            foundTreat(shownPet, true)
        elseif arg == "milestone" then
            reached(ns.MILESTONES[1], true)
        elseif arg == "shiny" or arg == "prismatic" then
            turnedShiny(shownPet, arg, 1, true)
        else
            levelUp(shownPet, tonumber(arg) or pet.level + 1, pet.rolls, arg == "cursed" and 1, true)
        end
        say("that was only a preview, nothing changed.")
    else
        -- For testing, left out on purpose: test, look, testskins, testpoints, testtreats, testdiary, testmilestones, testreset, model, view.
        say("/paw - all pets, /paw diary - diary, /paw milestones - milestones, /paw info - how it works, /paw options - options")
        say("/paw name <name> | feed | companion | lock | sound | scale 0.5-3 | reset | minimap")
    end
end

function ns.InitUI()
    createCompanion()
    createWindow()
    createToast()
    ns.CreateMinimapButton()
    traveler = ns.db.last
    showPet(traveler)
    if not ns.db.welcomed then
        ns.db.welcomed = true
        ns.ShowWelcome()
        say("your pets level up from what you do. Click the paw at the minimap to see them, or type |cffffd100/paw info|r to see how it works.")
    end
    SLASH_PAWGRESS1 = "/paw"
    SLASH_PAWGRESS2 = "/pawgress"
    SlashCmdList.PAWGRESS = command
end
