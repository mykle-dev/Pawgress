-- Milestones: goals for all pets together. They unlock titles and backgrounds, never luck.
local _, ns = ...

local PAW = "Interface\\AddOns\\Pawgress\\Paw"

---------------------------------------------------------------- goals

-- How many pets have reached this level.
local function petsAt(level)
    return function()
        local count = 0
        for _, key in ipairs(ns.ORDER) do
            if ns.db.pets[key].level >= level then count = count + 1 end
        end
        return count
    end
end

-- The sum or the highest of something, over all pets.
local function sum(value)
    return function()
        local all = 0
        for _, key in ipairs(ns.ORDER) do all = all + value(ns.db.pets[key]) end
        return all
    end
end

local function highest(value)
    return function()
        local best = 0
        for _, key in ipairs(ns.ORDER) do best = math.max(best, value(ns.db.pets[key])) end
        return best
    end
end

local function total(key)
    return function() return ns.db.pets[key].total end
end

local function level(pet) return pet.level end
local function happyTimes(pet) return pet.happyTimes or 0 end
local function eaten(pet) return pet.diary and pet.diary.eaten or 0 end
local function skins(pet)
    local count = 0
    for _, name in ipairs(ns.SKINS) do
        if pet.skins[name] then count = count + 1 end
    end
    return count
end
local function hasSkin(pet) return skins(pet) > 0 and 1 or 0 end

local function named(pet) return pet.nick and 1 or 0 end
-- The diary keeps the level-up with the lowest bar.
local function luckyLevel(pet)
    local lucky = pet.diary and pet.diary.lucky
    return lucky and lucky.share < 0.01 and 1 or 0
end

-- Something you did that can't be seen afterwards.
function ns.FoundSecret(id)
    ns.db.secrets = ns.db.secrets or {}
    ns.db.secrets[id] = true
end

local leveled, leveledAt -- the last pet that gained a level

-- Two different pets within ten seconds.
function ns.NoteLevel(key)
    local now = GetTime()
    if leveled and leveled ~= key and now - leveledAt <= 10 then ns.FoundSecret("photo") end
    leveled, leveledAt = key, now
end

local seenOut = {} -- when each pet was last out

-- Five different pets within five minutes.
function ns.NoteOut(before, key)
    local now, count = GetTime(), 0
    if before then seenOut[before] = now end
    seenOut[key] = now
    for _, at in pairs(seenOut) do
        if now - at <= 300 then count = count + 1 end
    end
    if count >= 5 then ns.FoundSecret("full") end
end

local function found(id)
    return function() return ns.db.secrets and ns.db.secrets[id] and 1 or 0 end
end

-- How many pets have a name that the function accepts, in lower case.
local function namesLike(accept)
    return function()
        local count = 0
        for _, key in ipairs(ns.ORDER) do
            local nick = ns.db.pets[key].nick
            if nick and accept(nick:lower(), key) then count = count + 1 end
        end
        return math.min(count, 1)
    end
end

local function isMyName(nick)
    local me = ns.Read(UnitName, "player")
    return me ~= nil and me:lower() == nick
end

local function isTaken(nick, key)
    for _, other in ipairs(ns.ORDER) do
        local name = ns.db.pets[other].nick
        if other ~= key and name and name:lower() == nick then return true end
    end
    return false
end

-- title or back: the reward. back is two colors, top and bottom. section: starts a new part of the page.
-- The ids are saved: don't change them, even where the number in them is no longer the goal. secret: shown as ??? until it is reached; they come last.
local PETS = #ns.ORDER
ns.MILESTONES = {
    { section = "All pets",
      id = "start",    name = "Good Start",       goal = PETS, now = petsAt(10),  text = "Get every pet to level 10.", icon = PAW, title = "Pet Friend" },
    { id = "bronze",   name = "Bronze Team",      goal = PETS, now = petsAt(25),  text = "Get every pet to Bronze.", icon = PAW,
      look = "Bronze Hall", back = { { 0.45, 0.24, 0.08 }, { 0.12, 0.06, 0.02 } } },
    { id = "silver",   name = "Silver Team",      goal = PETS, now = petsAt(50),  text = "Get every pet to Silver.", icon = PAW, title = "Beast Keeper" },
    { id = "gold",     name = "Golden Team",      goal = PETS, now = petsAt(75),  text = "Get every pet to Gold.", icon = PAW,
      look = "Golden Hall", back = { { 0.55, 0.40, 0.05 }, { 0.16, 0.10, 0.01 } } },
    { id = "diamond",  name = "Diamond Team",     goal = PETS, now = petsAt(100), text = "Get every pet to Diamond.", icon = PAW, title = "Living Legend" },
    { id = "hundred",  name = "Triple Digits",    goal = 100,  now = highest(level), text = "Get one pet to level 100.", icon = PAW,
      look = "Diamond Hall", back = { { 0.15, 0.45, 0.60 }, { 0.03, 0.10, 0.18 } } },
    { section = "Total level",
      id = "levels100", name = "First Steps", goal = 120, now = sum(level), text = "Reach a total level of 120.", icon = PAW, title = "Pet Owner" },
    { id = "levels250", name = "Growing Up", goal = 300, now = sum(level), text = "Reach a total level of 300.", icon = PAW,
      look = "Meadow", back = { { 0.35, 0.42, 0.10 }, { 0.10, 0.16, 0.04 } } },
    { id = "levels",   name = "Six Hundred",      goal = 600,  now = sum(level), text = "Reach a total level of 600.", icon = PAW, title = "Trainer" },
    { id = "levels750", name = "Well Trained", goal = 900, now = sum(level), text = "Reach a total level of 900.", icon = PAW,
      look = "Sunset", back = { { 0.60, 0.25, 0.20 }, { 0.18, 0.06, 0.22 } } },
    { id = "levels1000", name = "Twelve Hundred", goal = 1200, now = sum(level), text = "Reach a total level of 1,200.", icon = PAW, title = "Grandmaster" },
    { id = "levels1250", name = "Beyond the Stars", goal = 1500, now = sum(level), text = "Reach a total level of 1,500.", icon = PAW,
      look = "Starry Night", back = { { 0.04, 0.05, 0.18 }, { 0.20, 0.10, 0.35 } } },
    { section = "Skins",
      id = "firstskin", name = "Something Special", goal = 1, now = highest(skins), text = "Get your first skin on any pet.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", title = "Lucky Paw" },
    { id = "skins",    name = "Full Wardrobe",    goal = 3,    now = highest(skins), text = "Get all three skins on one pet.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_3",
      look = "Prism", back = { { 0.50, 0.15, 0.50 }, { 0.08, 0.12, 0.35 } } },
    { id = "collector", name = "Everyone Dressed", goal = PETS, now = sum(hasSkin), text = "Get a skin on every pet.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", title = "Collector" },
    { section = "What pets do",
      id = "walk",     name = "Long Way",         goal = 500000, now = total("boar"), text = "Walk 500,000 yards.", icon = "boar", title = "Wanderer" },
    { id = "walk2", name = "To the Horizon", goal = 2000000, now = total("boar"), text = "Walk 2,000,000 yards.", icon = "boar",
      look = "Open Road", back = { { 0.48, 0.34, 0.18 }, { 0.16, 0.18, 0.08 } } },
    { id = "loot",     name = "Finders Keepers",  goal = 2500, now = total("rat"), text = "Loot 2,500 enemies.", icon = "rat",
      look = "Cheese Cellar", back = { { 0.52, 0.40, 0.14 }, { 0.14, 0.09, 0.05 } } },
    { id = "loot2", name = "Nothing Left Behind", goal = 10000, now = total("rat"), text = "Loot 10,000 enemies.", icon = "rat", title = "Treasure Hunter" },
    { id = "swim",     name = "Like a Fish",      goal = 10000, now = total("turtle"), text = "Swim 10,000 yards.", icon = "turtle",
      look = "Coral Reef", back = { { 0.05, 0.42, 0.42 }, { 0.40, 0.16, 0.16 } } },
    { id = "swim2", name = "Born to Swim", goal = 50000, now = total("turtle"), text = "Swim 50,000 yards.", icon = "turtle", title = "Deep Diver" },
    { id = "jumps",    name = "Can't Stand Still", goal = 10000, now = total("frog"), text = "Jump 10,000 times.", icon = "frog",
      look = "Lily Pond", back = { { 0.10, 0.35, 0.20 }, { 0.02, 0.14, 0.14 } } },
    { id = "jumps2", name = "Spring-Loaded", goal = 30000, now = total("frog"), text = "Jump 30,000 times.", icon = "frog", title = "High Jumper" },
    { id = "quests",   name = "At Your Service",  goal = 250,  now = total("owl"), text = "Turn in 250 quests.", icon = "owl", title = "Hero for Hire" },
    { id = "quests2", name = "Everyone Knows You", goal = 1000, now = total("owl"), text = "Turn in 1,000 quests.", icon = "owl",
      look = "Old Library", back = { { 0.34, 0.20, 0.12 }, { 0.10, 0.14, 0.10 } } },
    { id = "places",   name = "Been There",       goal = 500,  now = total("raven"), text = "Visit 500 places. Each counts once a day.", icon = "raven", title = "Explorer" },
    { id = "places2", name = "Seen It All", goal = 2500, now = total("raven"), text = "Visit 2,500 places. Each counts once a day.", icon = "raven",
      look = "Ancient Map", back = { { 0.50, 0.42, 0.26 }, { 0.20, 0.12, 0.08 } } },
    { id = "fly",      name = "Frequent Flyer",   goal = 500000, now = total("gryphon"), text = "Fly 500,000 yards.", icon = "gryphon",
      look = "Open Sky", back = { { 0.15, 0.35, 0.65 }, { 0.35, 0.45, 0.55 } } },
    { id = "fly2", name = "Head in the Clouds", goal = 2000000, now = total("gryphon"), text = "Fly 2,000,000 yards.", icon = "gryphon", title = "Sky Captain" },
    { id = "ride",     name = "In the Saddle",    goal = 500000, now = total("horse"), text = "Ride 500,000 yards.", icon = "horse", title = "Cavalier" },
    { id = "ride2", name = "Wind in the Mane", goal = 2000000, now = total("horse"), text = "Ride 2,000,000 yards.", icon = "horse",
      look = "Golden Plains", back = { { 0.60, 0.46, 0.16 }, { 0.20, 0.24, 0.08 } } },
    { id = "ghost",    name = "Not Again",        goal = 25000, now = total("wolf"), text = "Travel 25,000 yards as a ghost.", icon = "wolf",
      look = "Spirit Realm", back = { { 0.35, 0.42, 0.50 }, { 0.08, 0.10, 0.16 } } },
    { id = "ghost2", name = "Used to It", goal = 100000, now = total("wolf"), text = "Travel 100,000 yards as a ghost.", icon = "wolf", title = "Restless Soul" },
    { id = "fish",     name = "Gone Fishing",     goal = 500,  now = total("crab"), text = "Make 500 catches.", icon = "crab",
      look = "Deep Sea", back = { { 0.03, 0.25, 0.40 }, { 0.01, 0.04, 0.12 } } },
    { id = "fish2", name = "Hooked", goal = 2000, now = total("crab"), text = "Make 2,000 catches.", icon = "crab", title = "Master Angler" },
    { id = "nodes",    name = "Dirty Paws",       goal = 500,  now = total("mole"), text = "Gather from 500 ore veins and herbs.", icon = "mole", title = "Prospector" },
    { id = "nodes2", name = "Down to Bedrock", goal = 2000, now = total("mole"), text = "Gather from 2,000 ore veins and herbs.", icon = "mole",
      look = "Crystal Cave", back = { { 0.30, 0.16, 0.48 }, { 0.04, 0.16, 0.24 } } },
    { id = "crafts",   name = "Hot Iron",         goal = 500,  now = total("whelp"), text = "Craft 500 times.", icon = "whelp", title = "Master Crafter" },
    { id = "crafts2", name = "Forged in Fire", goal = 2000, now = total("whelp"), text = "Craft 2,000 times.", icon = "whelp",
      look = "Dragon's Forge", back = { { 0.58, 0.18, 0.04 }, { 0.10, 0.03, 0.02 } } },
    { section = "Care and luck",
      id = "treats",   name = "Good Food",        goal = 50,   now = sum(eaten), text = "Feed 50 treats.", icon = "treat",
      look = "Campfire", back = { { 0.50, 0.16, 0.05 }, { 0.10, 0.04, 0.04 } } },
    { id = "petted",   name = "Gentle Hands",     goal = 100,  now = sum(happyTimes), text = "Make pets happy 100 times.", icon = ns.HAPPY_ICON, title = "Animal Whisperer" },
    { id = "names",    name = "Hello, My Name Is", goal = PETS, now = sum(named), text = "Give every pet a name.", icon = "Interface\\Icons\\INV_Misc_Note_01", title = "Name Giver" },
    { id = "extreme",  name = "Extremely Lucky",  goal = 1,    now = function() return ns.db.extremeLuck and 1 or 0 end, text = "Hit a 1 in 1,000,000,000 chance.",
      icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4", title = "One in a Billion" },
    { section = "Secrets",
      id = "lucky",    name = "Beginner's Luck",  goal = 1,    now = highest(luckyLevel), text = "Level up with the bar under 1%.", icon = "Interface\\Icons\\INV_Misc_Coin_01",
      look = "Lucky Clover", back = { { 0.42, 0.48, 0.06 }, { 0.04, 0.26, 0.10 } }, secret = true },
    { id = "mini",     name = "Mini-Me",          goal = 1, now = namesLike(isMyName), text = "Name a pet after yourself.", icon = ns.HAPPY_ICON, title = "Self-Absorbed", secret = true },
    { id = "twins",    name = "Identity Crisis",  goal = 1, now = namesLike(isTaken), text = "Give two pets the same name.", icon = "Interface\\Icons\\INV_Misc_Note_01", title = "Seeing Double", secret = true },
    { id = "sleep",    name = "Let Me Sleep",     goal = 1, now = found("sleep"), text = "Pet a companion that is asleep.", icon = PAW, title = "Alarm Clock", secret = true },
    { id = "space",    name = "Personal Space",   goal = 1, now = found("space"), text = "Pet one pet 50 times in a minute.", icon = ns.HAPPY_ICON, title = "Clingy", secret = true },
    { id = "idle",     name = "Professional Idler", goal = 1, now = found("idle"), text = "Stand still for 15 minutes.", icon = PAW, title = "Couch Potato", secret = true },
    { id = "photo",    name = "Photo Finish",     goal = 1, now = found("photo"), text = "Level two pets within 10 seconds.", icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", title = "Double Trouble", secret = true },
    { id = "full",     name = "Full House",       goal = 1, now = found("full"), text = "See five pets within 5 minutes.", icon = PAW, title = "Zookeeper", secret = true },
}

local byId, OPEN = {}, 0 -- OPEN: how many are no secret
for _, m in ipairs(ns.MILESTONES) do
    byId[m.id] = m
    if not m.secret then OPEN = OPEN + 1 end
end
local SECRETS = #ns.MILESTONES - OPEN

-- How many are reached and how many there are, with the secrets.
function ns.MilestoneCount()
    local count = 0
    for _, m in ipairs(ns.MILESTONES) do
        if ns.db.milestones and ns.db.milestones[m.id] then count = count + 1 end
    end
    return count, #ns.MILESTONES
end

function ns.MilestoneIcon(m)
    return ns.PETS[m.icon] and ns.PETS[m.icon].icon or m.icon == "treat" and ns.TREAT_ICON or m.icon
end

function ns.RewardText(m)
    return m.title and "Title: " .. m.title or "Background: " .. m.look
end

local test -- /paw testmilestones: all rewards can be tried; holds what is worn, never saved

function ns.ToggleTestMilestones()
    test = not test and { title = ns.db.title, back = ns.db.back } or nil
    return test ~= nil
end

function ns.StopTestMilestones() test = nil end

local function isReached(m)
    return test ~= nil or ns.db.milestones ~= nil and ns.db.milestones[m.id] ~= nil
end

-- slot: "title" or "back". Gives the id of the milestone.
local function worn(slot)
    return (test or ns.db)[slot]
end

-- Notes milestones that were just reached. They stay reached.
function ns.CheckMilestones()
    -- The pets may have done a lot before an update brought new milestones.
    local first = ns.db.goalsSeen ~= #ns.MILESTONES
    ns.db.goalsSeen = #ns.MILESTONES
    ns.db.milestones = ns.db.milestones or {}
    local new = 0
    for _, m in ipairs(ns.MILESTONES) do
        if not ns.db.milestones[m.id] and m.now() >= m.goal then
            ns.db.milestones[m.id] = date("%Y-%m-%d")
            new = new + 1
            if not first then ns.OnMilestone(m) end
        end
    end
    if first and new > 0 then ns.OnOldMilestones(new) end
    if new > 0 then ns.RefreshMilestones() end
end

-- Wears the reward of a reached milestone, or takes it off when it is worn.
function ns.ToggleReward(id)
    local m = byId[id]
    if not m or not isReached(m) then return false end
    local slot = m.title and "title" or "back"
    local wears = test or ns.db
    wears[slot] = wears[slot] ~= id and id or nil
    return true
end

---------------------------------------------------------------- page

local ROW, WIDTH = 42, 458
local HEADER, GAP = 28, 8 -- a section's heading, and the space above it
local HIDDEN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local GOLD, GREY = { 1, 0.8, 0.25 }, { 0.45, 0.45, 0.45 }

local ui, page, list, back

local function rowTooltip(row)
    local m = row.milestone
    local day = ns.db.milestones and ns.db.milestones[m.id]
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if m.secret and not isReached(m) then
        GameTooltip:AddLine("???", 1, 1, 1)
        GameTooltip:AddLine("A secret. You will find it by playing with your pets.", 1, 0.82, 0, true)
        GameTooltip:Show()
        return
    end
    GameTooltip:AddLine(m.name, 1, 1, 1)
    GameTooltip:AddLine(m.text, 1, 0.82, 0, true)
    if m.id == "names" then GameTooltip:AddLine("Open a pet's skill tree and click its name.", 1, 1, 1, true) end
    if m.id == "extreme" then
        GameTooltip:AddLine("Every yard is a try, whether you walk, swim, ride, fly or run as a ghost. Luck doesn't change the chance.", 1, 1, 1, true)
    end
    if m.id == "petted" then
        GameTooltip:AddLine(("Pet them to make them happy. It counts when petting gives luck: once every %d minutes for each pet."):format(ns.HAPPY_AGAIN / 60), 1, 1, 1, true)
    end
    GameTooltip:AddLine(ns.RewardText(m), 0.7, 0.7, 0.7)
    if day then GameTooltip:AddLine("Reached on " .. day .. ".", 0.4, 0.9, 0.4) end
    if isReached(m) then
        GameTooltip:AddLine(worn(m.title and "title" or "back") == m.id and "Click to take it off." or "Click to use it.", 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
end

local function createRow(m, column, top)
    local row = CreateFrame("Button", nil, list)
    row.milestone = m
    row:SetSize(WIDTH, ROW - 4)
    row:SetPoint("TOPLEFT", column * (WIDTH + 10), -top)
    local dark = row:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints()
    dark:SetColorTexture(0, 0, 0, 0.45)
    row.fill = row:CreateTexture(nil, "BORDER") -- how far you are
    row.fill:SetPoint("TOPLEFT")
    row.fill:SetPoint("BOTTOMLEFT")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(30, 30)
    row.icon:SetPoint("LEFT", 5, 0)
    local function text(font, point, x, y)
        local t = row:CreateFontString(nil, "ARTWORK", font)
        t:SetPoint(point, x, y)
        return t
    end
    row.name = text("GameFontNormal", "TOPLEFT", 42, -5)
    row.text = text("GameFontHighlightSmall", "TOPLEFT", 42, -22)
    row.progress = text("GameFontHighlightSmall", "TOPRIGHT", -8, -6)
    row.reward = text("GameFontDisableSmall", "TOPRIGHT", -8, -22)
    row:SetScript("OnClick", function()
        if not ns.ToggleReward(m.id) then return end
        if ns.db.sound then pcall(PlaySound, 856) end
        ns.ShowRewards()
        ns.RefreshMilestones()
        rowTooltip(row)
    end)
    row:SetScript("OnEnter", rowTooltip)
    row:SetScript("OnLeave", ui.hideTooltip)
    return row
end

function ns.CreateMilestones(parent, blocks)
    ui = blocks
    back = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
    back:SetTexture("Interface\\Buttons\\WHITE8X8")
    back:SetPoint("TOPLEFT", 3, -3)
    back:SetPoint("BOTTOMRIGHT", -3, 3)
    back:Hide()

    page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page:Hide()
    page.count = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    page.count:SetPoint("TOPLEFT", 14, -14)
    local hint = page:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("TOPRIGHT", -14, -17)
    hint:SetText("Click a reached milestone to use its title or background. They are only for looks.")
    local scroll = CreateFrame("ScrollFrame", "PawgressMilestoneScroll", page, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -40)
    scroll:SetPoint("BOTTOMRIGHT", -30, 8)
    list = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(list)
    page.rows = {}
    local top, column = 0, 0
    for i, m in ipairs(ns.MILESTONES) do
        if m.section then
            if column == 1 then top, column = top + ROW, 0 end -- the last row was only half full
            if i > 1 then top = top + GAP end
            local heading = list:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
            heading:SetPoint("TOPLEFT", 2, -top - 4)
            heading:SetText(m.section)
            if m.secret then page.secrets = heading end
            top = top + HEADER
        end
        page.rows[i] = createRow(m, column, top)
        if column == 1 then top = top + ROW end
        column = 1 - column
    end
    list:SetSize(WIDTH * 2 + 10, top + column * ROW)
    page:SetScript("OnShow", ns.RefreshMilestones)
    return page
end

function ns.RefreshMilestones()
    if not page:IsShown() then return end
    local count, secrets = 0, 0
    for _, row in ipairs(page.rows) do
        local m = row.milestone
        local done = isReached(m)
        local used = done and worn(m.title and "title" or "back") == m.id
        local share = done and 1 or math.min(1, m.now() / m.goal)
        local color = done and GOLD or GREY
        if done and m.secret then secrets = secrets + 1 elseif done then count = count + 1 end
        local hidden = m.secret and not done
        row.icon:SetTexture(hidden and HIDDEN_ICON or ns.MilestoneIcon(m))
        row.name:SetText(hidden and "???" or m.name)
        row.text:SetText(hidden and "A secret." or m.text)
        row.fill:SetShown(share > 0)
        row.fill:SetWidth(math.max(1, WIDTH * share))
        row.fill:SetColorTexture(color[1], color[2], color[3], done and 0.22 or 0.25)
        row.icon:SetDesaturated(not done)
        row.progress:SetText(done and (used and "|cff66e666In use|r" or "|cffffd100Reached|r")
            or hidden and "" or ("%s / %s"):format(ui.comma(m.now()), ui.comma(m.goal)))
        row.reward:SetText(hidden and "" or ns.RewardText(m))
    end
    page.count:SetText(("Milestones  |cffffffff%d / %d|r"):format(count, OPEN) .. (test and "  |cffff8040(test)|r" or ""))
    page.secrets:SetText(("Secrets  |cffffffff%d / %d|r"):format(secrets, SECRETS))
end

-- The title beside the addon's name and the background of the window.
function ns.ShowRewards()
    local title, look = byId[worn("title")], byId[worn("back")]
    ui.setTitle(title and title.title and "Pawgress - " .. title.title or "Pawgress")
    local colors = look and look.back
    back:SetShown(colors ~= nil)
    if colors then
        local top, bottom = colors[1], colors[2]
        back:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], 0.8), CreateColor(top[1], top[2], top[3], 0.8))
    end
end
