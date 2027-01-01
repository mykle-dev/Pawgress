-- The pets' diaries: their records and special moments, and the page that shows them.
local _, ns = ...

local MAX_MOMENTS = 100
local COLUMNS = 10   -- in the luck diagram
local ENOUGH = 5     -- level-ups before the diagram says how lucky you are

---------------------------------------------------------------- writing

local function today()
    return date("%Y-%m-%d")
end

local function diaryOf(key)
    local pet = ns.db.pets[key]
    pet.diary = pet.diary or { since = today(), moments = {} }
    return pet.diary
end

function ns.StartDiaries()
    local isNew = true
    for _, key in ipairs(ns.ORDER) do
        if ns.db.pets[key].diary then isNew = false end
        local diary = diaryOf(key)
        diary.dry = diary.dry or diary.unlucky -- until 0.21.0 there was no longest dry spell
    end
    -- Days of all pets together. They start over when the pets do.
    if isNew or not ns.db.diary then ns.db.diary = {} end
end

local function addMoment(diary, day, at, level, kind, count)
    local moments = diary.moments
    table.insert(moments, { day = day, at = at, level = level, kind = kind, count = count })
    if #moments > MAX_MOMENTS then table.remove(moments, 1) end
end

local function startDay(diary, day)
    if diary.day ~= day then diary.day, diary.dayLevels, diary.dayRolls = day, 0, 0 end
end

local function countLevel(diary, day)
    startDay(diary, day)
    diary.dayLevels = diary.dayLevels + 1
    if not diary.best or diary.dayLevels > diary.best.levels then
        diary.best = { day = day, levels = diary.dayLevels }
    end
end

function ns.DiaryRolls(key, rolls)
    local diary = diaryOf(key)
    startDay(diary, today())
    diary.dayRolls = (diary.dayRolls or 0) + rolls
end

-- before, share: how full the bar was before and after the last roll, 0 to 1.
local function addLevel(diary, shared, day, at, level, rolls, before, share)
    local entry = { level = level, rolls = rolls, share = share, day = day }
    if not diary.lucky or share < diary.lucky.share then diary.lucky = entry end
    if not diary.unlucky or share > diary.unlucky.share then diary.unlucky = entry end
    if not diary.dry or rolls > diary.dry.rolls then diary.dry = entry end
    countLevel(diary, day)
    countLevel(shared, day)

    -- The middle of the last roll is 50% on average, also when a single roll fills much of the bar.
    local middle = (before + share) / 2
    local luck = diary.luck or { levels = 0, sum = 0, columns = {} }
    -- A last roll that covers several columns is shared between them, or quick levels would skip columns.
    local width = math.max(share - before, 1e-9)
    for i = 1, COLUMNS do
        local covered = math.min(before + width, i / COLUMNS) - math.max(before, (i - 1) / COLUMNS)
        luck.columns[i] = (luck.columns[i] or 0) + math.max(0, covered) / width
    end
    luck.levels, luck.sum = luck.levels + 1, luck.sum + middle
    diary.luck = luck

    local isRank = false
    for _, rank in ipairs(ns.RANKS) do isRank = isRank or rank.level == level end
    if level == 2 or level == 10 or isRank or level > 100 and level % 50 == 0 then
        addMoment(diary, day, at, level, "level")
    end
end

-- Called after a level-up.
function ns.DiaryLevelUp(key, rolls, before, share)
    addLevel(diaryOf(key), ns.db.diary, today(), time(), ns.db.pets[key].level, rolls, before, share)
end

function ns.DiarySkin(key, name, count)
    addMoment(diaryOf(key), today(), time(), ns.db.pets[key].level, name, count)
end

function ns.DiaryTreat(key)
    local diary = diaryOf(key)
    diary.eaten = (diary.eaten or 0) + 1
end

---------------------------------------------------------------- test data

-- /paw testdiary: the diary of a made-up player. It is only shown, never saved.
local test

local TEST_DAYS = 45
local TEST_LUCK = 0.3 -- from skills
local PER_HOUR = { boar = 7560, turtle = 169, horse = 6048, wolf = 472, crab = 6, mole = 6, gryphon = 5400, owl = 5,
    raven = 12, frog = 100, rat = 40, whelp = 8 }

-- Rolls until the next level, and how full the bar is before and after the last of them.
local function luckyDraw(info, level)
    local chance = math.min(0.95, (1 + TEST_LUCK) / (info.base * info.growth ^ (level - 1)))
    local miss = math.log(1 - chance)
    local rolls = math.max(1, math.ceil(math.log(1 - math.random()) / miss))
    return { miss = miss, rolls = rolls, before = 1 - math.exp(miss * (rolls - 1)), share = 1 - math.exp(miss * rolls) }
end

local function makeTestData()
    local data, now = { pets = {}, shared = {} }, time()
    local first = date("%Y-%m-%d", now - (TEST_DAYS - 1) * 86400)
    for _, key in ipairs(ns.ORDER) do
        data.pets[key] = { level = 1, total = 0, rolls = 0, petted = math.random(0, 40), skins = {}, diary = { since = first, moments = {}, eaten = 0 } }
    end
    local function addSkin(key, day, at, name)
        local pet = data.pets[key]
        pet.skins[name] = (pet.skins[name] or 0) + 1
        addMoment(pet.diary, day, at, pet.level, name, pet.skins[name])
        data.hasSkin = true
    end

    for ago = TEST_DAYS - 1, 0, -1 do
        local at = now - ago * 86400
        local day = date("%Y-%m-%d", at)
        local hours = math.random() < 0.2 and 0 or 0.5 + math.random() * 3.5 -- some days off
        if ago == 0 then hours = 4 end -- but a long session today
        startDay(data.shared, day)
        for i, key in ipairs(ns.ORDER) do
            local info, pet = ns.PETS[key], data.pets[key]
            local rolls = math.floor(PER_HOUR[key] * hours * (0.3 + 1.4 * math.random()))
            startDay(pet.diary, day)
            pet.diary.dayRolls = rolls
            pet.total, pet.rolls = pet.total + rolls, pet.rolls + rolls
            pet.next = pet.next or luckyDraw(info, pet.level)
            while pet.rolls >= pet.next.rolls do
                local draw = pet.next
                pet.level, pet.rolls = pet.level + 1, pet.rolls - draw.rolls
                pet.next = luckyDraw(info, pet.level)
                addLevel(pet.diary, data.shared, day, at + i, pet.level, draw.rolls, draw.before, draw.share)
                if draw.before >= ns.CURSED_AT then addSkin(key, day, at + i, "cursed") end
            end
            if math.random() < 1 - math.exp(-rolls / info.shiny) then
                addSkin(key, day, at + i, math.random(ns.PRISMATIC) == 1 and "prismatic" or "shiny")
            end
        end
        for _ = 1, math.floor(hours * 1.1 + math.random()) do
            local eater = data.pets[ns.ORDER[math.random(#ns.ORDER)]].diary
            eater.eaten = eater.eaten + 1
        end
    end
    for _, pet in pairs(data.pets) do pet.miss = pet.rolls * pet.next.miss end
    if not data.hasSkin then addSkin("boar", date("%Y-%m-%d", now), now + 60, "shiny") end -- so there is one to look at
    return data
end

function ns.StopTestDiary() test = nil end

function ns.ToggleTestDiary()
    test = not test and makeTestData() or nil
    return test ~= nil
end

---------------------------------------------------------------- reading

local function petOf(key)
    return test and test.pets[key] or ns.db.pets[key]
end

local function readDiary(key)
    return test and test.pets[key].diary or diaryOf(key)
end

-- One pet's diary, or the diaries of all pets as one.
local function read(key)
    local keys = key == "all" and ns.ORDER or { key }
    local all = { rolls = 0, eaten = 0, petted = 0, moments = {}, luck = { levels = 0, ahead = 0, spread = 0, columns = {} } }
    for i = 1, COLUMNS do all.luck.columns[i] = 0 end
    local function better(name, field, sign)
        for _, k in ipairs(keys) do
            local entry, best = readDiary(k)[name], all[name]
            if entry and (not best or entry[field] * sign > best.entry[field] * sign) then
                all[name] = { key = k, entry = entry }
            end
        end
    end
    better("lucky", "share", -1)
    better("unlucky", "share", 1)
    better("dry", "rolls", 1)

    for petIndex, k in ipairs(keys) do
        local diary = readDiary(k)
        if not all.since or diary.since < all.since then all.since = diary.since end
        if diary.day == today() then all.rolls = all.rolls + (diary.dayRolls or 0) end
        all.eaten = all.eaten + (diary.eaten or 0)
        all.petted = all.petted + (petOf(k).petted or 0)
        for i, moment in ipairs(diary.moments) do
            table.insert(all.moments, { key = k, moment = moment, order = petIndex * 1000 + i })
        end
        if diary.luck then
            -- The level in progress counts too, with the average of what can still happen. Without it everybody would
            -- look lucky, because the levels that take long are the ones that are still missing.
            local luck, levels = all.luck, diary.luck.levels
            local left = 1 - ns.ShouldHave(petOf(k))
            luck.levels = luck.levels + levels
            luck.ahead = luck.ahead + levels / 2 - diary.luck.sum - (1 - left) / 2
            luck.spread = luck.spread + (levels + 1 - left ^ 2) / 12
            for i = 1, COLUMNS do all.luck.columns[i] = all.luck.columns[i] + diary.luck.columns[i] end
        end
    end
    table.sort(all.moments, function(a, b) -- newest first
        if a.moment.day ~= b.moment.day then return a.moment.day > b.moment.day end
        local atA, atB = a.moment.at or 0, b.moment.at or 0 -- not noted until 0.21.0
        if atA ~= atB then return atA > atB end
        return a.order > b.order
    end)

    local days = key == "all" and (test and test.shared or ns.db.diary) or readDiary(key)
    all.best = days.best
    all.levels = days.day == today() and days.dayLevels or 0
    return all
end

-- How many of 100 players would have had less luck with these level-ups. nil: too few to tell.
local function luckierThan(luck)
    if luck.levels < ENOUGH then return nil end
    local z = luck.ahead / math.sqrt(luck.spread)
    local share = 1 / (1 + math.exp(-1.5976 * z - 0.07056 * z ^ 3)) -- close to the normal distribution
    return math.max(1, math.min(99, math.floor(share * 100 + 0.5)))
end

---------------------------------------------------------------- page

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local GOLD, GREY = { 1, 0.8, 0.25 }, { 0.45, 0.45, 0.45 }
local ICON, LINE = 42, 16
local ROW_W = 920                       -- of the pet buttons
local BOTTOM = -230                     -- where the moments start
local LIST_W = 560
local CHART_X, CHART_Y = 640, -94       -- the diagram fills the right side
local CHART_W, CHART_H = 304, 270
local NOTHING = "|cff999999No level-up yet|r"

local ui, page
local current -- the pet whose diary is open, or "all"

local function dayText(day)
    local year, month, number = day:match("^(%d+)-(%d+)-(%d+)$")
    if not year then return day end
    return ("%s %d, %s"):format(MONTHS[tonumber(month)], tonumber(number), year)
end

local function count(number, word)
    return ("%s %s"):format(ui.comma(number), number == 1 and word or word .. "s")
end

local function petPrefix(key)
    return current == "all" and ns.NameOf(key) .. ": " or ""
end

local function levelText(record)
    if not record then return NOTHING end
    local entry = record.entry
    return ("%sLevel %d after %s  |cff999999(bar at %.1f%%, %s)|r"):format(petPrefix(record.key), entry.level,
        count(entry.rolls, "roll"), math.min(entry.share * 100, 99.9), dayText(entry.day))
end

local function momentText(key, moment)
    local what
    if moment.kind == "level" then
        what = moment.level == 2 and "First level-up" or ("Reached level %d"):format(moment.level)
        for _, rank in ipairs(ns.RANKS) do
            if rank.level == moment.level then what = ("Became |cffffd100%s|r at level %d"):format(rank.name, rank.level) end
        end
    else
        local verb = moment.kind == "cursed" and "Was cursed" or "Turned " .. moment.kind
        what = ("%s%s at level %d"):format(ui.mark(moment.kind), verb, moment.level)
        if (moment.count or 1) > 1 then what = what .. (" |cff999999(%d times now)|r"):format(moment.count) end
    end
    return ("|cff999999%s|r   %s%s"):format(dayText(moment.day), petPrefix(key), what)
end

-- 9.04 -> "9", 9.26 -> "9.3": quick level-ups are shared between columns.
local function rounded(number)
    return (("%.1f"):format(number):gsub("%.0$", ""))
end

local function columnTooltip(area)
    local luck, step = page.luck, 100 / COLUMNS
    local levels = rounded(luck.columns[area.index])
    GameTooltip:SetOwner(area, "ANCHOR_TOP")
    GameTooltip:AddLine(("Bar at %d-%d%%"):format((area.index - 1) * step, area.index * step), 1, 1, 1)
    GameTooltip:AddLine(("%s %s, average %s"):format(levels, levels == "1" and "level-up" or "level-ups",
        rounded(luck.levels / COLUMNS)), 1, 0.82, 0)
    GameTooltip:AddLine("This is how many of your level-ups came while the bar was that full. Early ones on the left are lucky, " ..
        "late ones on the right are unlucky.", 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine("With average luck, all columns grow up to the line. Your skills and treats don't count as luck here, " ..
        "because the bar already includes them.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function createChart(text)
    text("GameFontNormalLarge", CHART_X, CHART_Y):SetText("Your luck")
    page.verdict = text("GameFontHighlight", CHART_X, CHART_Y - 24)
    page.verdict:SetWidth(CHART_W)

    local chart = CreateFrame("Frame", nil, page)
    chart:SetSize(CHART_W, CHART_H)
    chart:SetPoint("TOPLEFT", CHART_X, CHART_Y - 62)
    local back = chart:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0, 0, 0, 0.35)

    chart.columns, chart.areas = {}, {}
    local width = CHART_W / COLUMNS
    for i = 1, COLUMNS do
        local column = chart:CreateTexture(nil, "ARTWORK")
        local late = (i - 1) / (COLUMNS - 1)
        column:SetColorTexture(math.min(1, 0.3 + 1.2 * late), math.min(0.85, 1.4 - 1.1 * late), 0.3, 0.9)
        column:SetPoint("BOTTOMLEFT", (i - 1) * width + 2, 0)
        column:SetWidth(width - 4)
        chart.columns[i] = column

        local area = CreateFrame("Frame", nil, chart) -- as high as the diagram, so that low columns are easy to hit
        area:SetSize(width, CHART_H)
        area:SetPoint("BOTTOMLEFT", (i - 1) * width, 0)
        area.index = i
        area:EnableMouse(true)
        area:SetScript("OnEnter", columnTooltip)
        area:SetScript("OnLeave", ui.hideTooltip)
        local light = area:CreateTexture(nil, "HIGHLIGHT")
        light:SetAllPoints()
        light:SetColorTexture(1, 1, 1, 0.12)
        chart.areas[i] = area
    end
    chart.average = chart:CreateTexture(nil, "OVERLAY")
    chart.average:SetColorTexture(1, 1, 1, 0.8)
    chart.average:SetSize(CHART_W, 1)
    page.chart = chart

    local function label(align, line, words)
        local t = text("GameFontDisableSmall", CHART_X, CHART_Y - 66 - CHART_H - line * 13)
        t:SetWidth(CHART_W)
        t:SetJustifyH(align)
        t:SetText(words)
    end
    label("LEFT", 0, "0%")
    label("CENTER", 0, "50%")
    label("RIGHT", 0, "100%")
    label("LEFT", 1, "lucky")
    label("CENTER", 1, "line: average")
    label("RIGHT", 1, "unlucky")
end

local function refreshChart(luck)
    local percent, chart = luckierThan(luck), page.chart
    page.luck = luck
    if percent then
        local color = percent >= 60 and "ff66e066" or percent <= 40 and "ffff6666" or "ffffd100"
        page.verdict:SetText(("Luckier than |c%s%d%%|r of players\n|cff999999after %s|r"):format(color, percent,
            count(luck.levels, "level-up")))
    else
        page.verdict:SetText(("|cff999999Needs %d level-ups to tell, %d so far.|r"):format(ENOUGH, luck.levels))
    end
    local average, highest = luck.levels / COLUMNS, 0
    for i = 1, COLUMNS do highest = math.max(highest, luck.columns[i]) end
    local scale = CHART_H * 0.92 / math.max(highest, 1)
    for i, column in ipairs(chart.columns) do
        column:SetShown(luck.columns[i] > 0)
        column:SetHeight(math.max(1, luck.columns[i] * scale))
    end
    chart.average:SetShown(luck.levels > 0)
    chart.average:ClearAllPoints()
    chart.average:SetPoint("BOTTOMLEFT", 0, average * scale)
end

function ns.CreateDiary(parent, blocks)
    ui = blocks
    page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page:Hide()

    page.pets = {}
    local keys = { "all" }
    for _, key in ipairs(ns.ORDER) do table.insert(keys, key) end
    for i, key in ipairs(keys) do
        local info = ns.PETS[key]
        local b = CreateFrame("Button", nil, page)
        b:SetSize(ICON, ICON)
        b:SetPoint("TOPLEFT", 24 + (i - 1) * (ROW_W - ICON) / (#keys - 1), -14)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexture(info and info.icon or "Interface\\AddOns\\Pawgress\\Paw")
        b.edge = CreateFrame("Frame", nil, b, "BackdropTemplate")
        b.edge:SetPoint("TOPLEFT", -5, 5)
        b.edge:SetPoint("BOTTOMRIGHT", 5, -5)
        ui.border(b.edge, nil, 14)
        b:SetScript("OnClick", function() ns.ShowDiary(key) end)
        b:SetScript("OnEnter", function()
            GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
            GameTooltip:AddLine(info and ns.FullName(key) or "All pets", 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", ui.hideTooltip)
        page.pets[key] = b
    end

    local function text(font, x, y)
        local t = page:CreateFontString(nil, "ARTWORK", font)
        t:SetPoint("TOPLEFT", x, y)
        t:SetJustifyH("LEFT")
        return t
    end
    page.name = text("GameFontNormalLarge", 24, -68)
    page.since = text("GameFontDisableSmall", CHART_X, -71)
    page.values = {}
    for i, label in ipairs({ "Today", "Luckiest level", "Unluckiest level", "Longest dry spell", "Best day",
        "Treats eaten", "Petted", "In total" }) do
        local y = -94 - (i - 1) * LINE
        text("GameFontNormal", 24, y):SetText(label)
        page.values[i] = text("GameFontHighlight", 160, y)
    end
    createChart(text)
    text("GameFontNormalLarge", 24, BOTTOM):SetText("Special moments")

    local scroll = CreateFrame("ScrollFrame", "PawgressDiaryScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 24, BOTTOM - 26)
    scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMLEFT", 24 + LIST_W, 10)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(LIST_W, 10)
    scroll:SetScrollChild(list)
    page.scroll, page.list = scroll, list
    page.moments = list:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    page.moments:SetPoint("TOPLEFT")
    page.moments:SetWidth(LIST_W)
    page.moments:SetJustifyH("LEFT")
    page.moments:SetSpacing(6)
    return page
end

function ns.RefreshDiary()
    if not current or not page:IsShown() then return end
    local info, diary = ns.PETS[current], read(current)
    for key, b in pairs(page.pets) do
        local color = key == current and GOLD or GREY
        b.edge:SetBackdropBorderColor(color[1], color[2], color[3], 1)
        b.icon:SetAlpha(key == current and 1 or 0.6)
    end

    local values, levels = page.values, 0
    for _, key in ipairs(ns.ORDER) do levels = levels + petOf(key).level end
    page.name:SetText(("%s  |cffffffff%s %d|r"):format(info and ns.NameOf(current) or "All pets", info and "Level" or "Total level",
        info and petOf(current).level or levels))
    page.since:SetText("Diary since " .. dayText(diary.since) .. (test and "  |cffff8040(test data)|r" or ""))
    values[1]:SetText(info and ("%s, %s %s"):format(count(diary.levels, "level"), ui.comma(diary.rolls), info.total)
        or count(diary.levels, "level"))
    values[2]:SetText(levelText(diary.lucky))
    values[3]:SetText(levelText(diary.unlucky))
    values[4]:SetText(diary.dry and ("%s%s to reach level %d  |cff999999(%s)|r"):format(petPrefix(diary.dry.key),
        count(diary.dry.entry.rolls, "roll"), diary.dry.entry.level, dayText(diary.dry.entry.day)) or NOTHING)
    values[5]:SetText(diary.best and ("%s  |cff999999(%s)|r"):format(count(diary.best.levels, "level"),
        dayText(diary.best.day)) or NOTHING)
    values[6]:SetText(ui.comma(diary.eaten))
    values[7]:SetText(count(diary.petted, "time"))
    values[8]:SetText(info and ("%s %s"):format(ui.comma(petOf(current).total), info.total)
        or count(levels - #ns.ORDER, "level") .. " gained")
    refreshChart(diary.luck)

    local lines = {}
    for i = 1, math.min(#diary.moments, MAX_MOMENTS) do
        lines[i] = momentText(diary.moments[i].key, diary.moments[i].moment)
    end
    page.moments:SetText(#lines > 0 and table.concat(lines, "\n")
        or "|cff999999Nothing yet. Ranks, skins, curses and other big moments will appear here.|r")
    page.list:SetHeight(page.moments:GetStringHeight() + 10)
end

function ns.ShowDiary(key)
    if key ~= current then page.scroll:SetVerticalScroll(0) end
    current = key
    page:Show()
    ns.RefreshDiary()
end
