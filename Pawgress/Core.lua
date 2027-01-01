-- Pets, odds, rolls and saved data. No UI in here.
local _, ns = ...

-- Balance: average rolls for the next level = base * growth ^ (level - 1), without luck.
-- A typical player gets most pets to about level 80 to 100 in 100 hours. Doing nothing but
-- one action takes at least 10 hours to level 100.
-- Bases aim at a first level after about a minute of travel, or a short session
-- of the rarer things. Ghosts and swimmers travel less, so they need fewer yards.
-- Movement pets roll once per yard, the others once per catch, node or quest.
--
-- npcs: creatures whose model is used (first one the client knows wins).
-- color: accent in the UI.
-- display: a creature display ID, used instead of npcs when set.
-- view: { zoom, up, right }. Zoom above 1 makes the pet smaller in its frame.
-- anim: model animation while moving.  guess: yards/s when the game hides your speed.
-- base: average rolls for the first level, growth: how much harder each level is,
-- shiny: every roll also has a chance of 1 in this many to turn the pet shiny.
ns.PETS = {
    boar    = { name = "Boar", unit = "yards", color = { 0.80, 0.52, 0.30 },       per = "yard on foot",       total = "yards on foot",
                base = 850, growth = 1.05, shiny = 2000000, icon = "Interface\\Icons\\Ability_Hunter_Pet_Boar",
                npcs = { 113 },              anim = 5,  view = { 1.2, 0, 0 },  guess = 7 },
    turtle  = { name = "Turtle", unit = "yards", color = { 0.25, 0.70, 0.62 },     per = "yard swum",          total = "yards swum",
                base = 55, growth = 1.07, shiny = 40000, icon = "Interface\\Icons\\Ability_Hunter_Pet_Turtle",
                npcs = { 14123 },            anim = 42, guess = 4.7 },
    horse   = { name = "Horse", unit = "yards", color = { 0.85, 0.68, 0.35 },      per = "yard mounted",       total = "yards mounted",
                base = 800, growth = 1.05, shiny = 1500000, icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
                npcs = { 4269, 284 },        anim = 5,  guess = 11.2 },
    wolf    = { name = "Ghost Wolf", unit = "yards", color = { 0.50, 0.65, 0.95 }, per = "yard as a ghost",    total = "yards as a ghost",
                base = 105, growth = 1.07, shiny = 120000, icon = 136095,
                display = 4613,              anim = 5,  view = { 1.1, 0.15, 0 },  guess = 8.75 },
    crab    = { name = "Crab", unit = "catches", color = { 0.30, 0.60, 0.90 },       per = "fishing catch", total = "catches",
                base = 2, growth = 1.05, shiny = 1500, icon = "Interface\\Icons\\Ability_Hunter_Pet_Crab",
                npcs = { 1216, 831, 830 },   anim = 5, view = { 0.7, 0.1, 0 } },
    mole    = { name = "Mole", unit = "nodes", color = { 0.65, 0.55, 0.48 },       per = "ore/herb node",   total = "nodes gathered",
                base = 1.6, growth = 1.04, shiny = 1500, icon = "Interface\\Icons\\Trade_Mining",
                npcs = { 2620, 14421 },      anim = 5, view = { 0.88, 0, 0 } },
    gryphon = { name = "Gryphon", unit = "yards", color = { 0.72, 0.60, 0.95 },    per = "yard flown",         total = "yards flown",
                base = 800, growth = 1.06, shiny = 1250000, icon = "Interface\\Icons\\Ability_Mount_Gryphon_01",
                npcs = { 2347 },             anim = 234, view = { 0.82, -0.2, 0 }, guess = 30 },
    owl     = { name = "Owl", unit = "quests", color = { 0.45, 0.75, 0.40 },        per = "quest completed",    total = "quests completed",
                base = 1.3, growth = 1.04, shiny = 1250, icon = "Interface\\Icons\\Ability_Hunter_Pet_Owl",
                npcs = { 7455, 7097, 1995 }, anim = 5, view = { 1.45, 0.4, -0.15 } },
    raven   = { name = "Raven", unit = "places", color = { 0.45, 0.50, 0.75 },      per = "new place today",    total = "places visited",
                base = 3, growth = 1.04, shiny = 3000, icon = "Interface\\Icons\\INV_PetRaven2_Black",
                display = 140365,            anim = 5 }, -- the Curious Crow of Mount Hyjal
    frog    = { name = "Frog", unit = "jumps", color = { 0.45, 0.80, 0.25 },        per = "jump",               total = "jumps",
                base = 20, growth = 1.06, shiny = 30000, icon = "Interface\\Icons\\INV_Frog2_Green",
                display = 6297,              anim = 5 },
    rat     = { name = "Rat", unit = "enemies", color = { 0.62, 0.56, 0.50 },       per = "enemy looted",       total = "enemies looted",
                base = 5, growth = 1.05, shiny = 10000, icon = "Interface\\Icons\\INV_RatMount",
                display = 1141,              anim = 5, view = { 0.6, 0.1, 0 } },
    whelp   = { name = "Whelp", unit = "crafts", color = { 0.90, 0.35, 0.20 },      per = "craft",              total = "crafts",
                base = 2, growth = 1.04, shiny = 2000, icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
                display = 6290,              anim = 5, view = { 0.72, 0.05, 0 } }, -- the Crimson Whelpling
}
ns.ORDER = { "boar", "rat", "turtle", "frog", "owl", "raven", "gryphon", "horse", "wolf", "crab", "mole", "whelp" }

-- A name you gave the pet, or what it is.
function ns.NameOf(key)
    return ns.db.pets[key].nick or ns.PETS[key].name
end

-- With what it is in brackets: "Speedy (Turtle)".
function ns.FullName(key)
    local nick, name = ns.db.pets[key].nick, ns.PETS[key].name
    return nick and ("%s (%s)"):format(nick, name) or name
end

ns.NAME_LETTERS = 12

-- Gives a pet a name; an empty one takes it away.
function ns.SetName(key, text)
    text = (text or ""):gsub("[|%c]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
    local letters = {}
    for letter in text:gmatch("[\1-\127\194-\244][\128-\191]*") do -- whole letters, also ä or é
        if #letters < ns.NAME_LETTERS then table.insert(letters, letter) end
    end
    local nick = table.concat(letters):match("^(.-)%s*$")
    ns.db.pets[key].nick = nick ~= "" and nick or nil
end

-- Average rolls for a level, without luck.
local function rollsFor(key, level)
    local info = ns.PETS[key]
    return info.base * info.growth ^ (level - 1)
end

-- Skill points: one every second level, so that a tree is full at about level 100.
function ns.PointsAt(level)
    return math.floor(level / 2)
end

local function baseChance(key, level)
    return 1 / rollsFor(key, level)
end

-- The rolls that the next level takes on average without luck, times share.
function ns.RollShare(key, share)
    return math.ceil(share * rollsFor(key, ns.db.pets[key].level) - 0.001) -- 0.001: rounding errors
end

-- The real chance of a roll, luck from skills included (see Skills.lua).
function ns.Chance(key, level, times)
    return math.min(0.95, baseChance(key, level) * (1 + ns.Luck(key)) * (times or 1))
end

-- How likely it was to have leveled by now (0 to 1). pet.miss adds up the odds
-- each roll really had, so it stays right when luck changes during a level.
function ns.ShouldHave(pet)
    return 1 - math.exp(pet.miss)
end

-- True with the given chance. Two draws, because a single random number may be
-- too coarse for odds like 1 in 2,000,000.
local function hit(chance)
    local half = math.sqrt(chance)
    return math.random() < half and math.random() < half
end
ns.Hit = hit
ns.EXTREME_LUCK = 1000000000 -- one in this many yards

-- Frames that pets earn with their level.
ns.RANKS = {
    { level = 25, name = "Bronze",  color = { 0.80, 0.50, 0.20 } },
    { level = 50, name = "Silver",  color = { 0.80, 0.85, 0.90 } },
    { level = 75, name = "Gold",    color = { 1.00, 0.80, 0.10 } },
    { level = 100, name = "Diamond", color = { 0.40, 0.90, 1.00 } },
}
ns.SKINS = { "shiny", "prismatic", "cursed" }
ns.PRISMATIC = 20    -- one in this many shiny hits is prismatic instead
ns.CURSED_AT = 0.995 -- leveling with the bar this full leaves a curse

local preview -- shows every pet with this rank or look; never saved

-- Turns a preview on, or off when it is already on. nil for an unknown name.
function ns.TogglePreview(name)
    local known = name == "shiny" or name == "prismatic" or name == "cursed"
    for _, rank in ipairs(ns.RANKS) do known = known or rank.name:lower() == name end
    if not known then return nil end
    preview = preview ~= name and name or nil
    return preview ~= nil
end

function ns.StopPreview()
    preview = nil
end

local lent -- test mode for skins: every pet has all of them; never saved

function ns.ToggleSkinTest()
    lent = not lent and {} or nil
    return lent ~= nil
end

-- What a pet has earned (name = how often) and what it wears.
function ns.SkinsOf(key)
    local pet = ns.db.pets[key]
    if lent then return { shiny = 2, prismatic = 1, cursed = 1 }, lent[key] or pet.skin end
    return pet.skins, pet.skin
end

-- The skin a pet wears: "shiny", "prismatic", "cursed" or nil.
function ns.Look(key)
    if preview == "prismatic" or preview == "shiny" or preview == "cursed" then return preview end
    local skins, worn = ns.SkinsOf(key)
    return skins[worn] and worn or nil
end

-- Counts how often the pet earned a skin, and puts it on the first time.
function ns.AddSkin(key, name)
    local pet = ns.db.pets[key]
    pet.skins[name] = (pet.skins[name] or 0) + 1
    if pet.skins[name] == 1 then pet.skin = name end
    ns.DiarySkin(key, name, pet.skins[name])
    return pet.skins[name]
end

-- "normal" or a skin the pet has earned.
function ns.WearSkin(key, name)
    if name ~= "normal" and not ns.SkinsOf(key)[name] then return false end
    if lent then lent[key] = name else ns.db.pets[key].skin = name end
    return true
end

function ns.Rank(key)
    local best
    for _, rank in ipairs(ns.RANKS) do
        if rank.name:lower() == preview then return rank end
        if ns.db.pets[key].level >= rank.level then best = rank end
    end
    return best
end

-- The rank after the current one, nil once a pet has them all.
function ns.NextRank(key)
    local now = ns.Rank(key)
    local level = math.max(ns.db.pets[key].level, now and now.level or 0)
    for _, rank in ipairs(ns.RANKS) do
        if rank.level > level then return rank end
    end
end

-- For saves from before the last change of a pet's base or growth.
-- Everything a pet has done counts for its new level, and no pet loses a level.
local function convert(key, pet)
    local level, left = 1, pet.total
    while left >= rollsFor(key, level) do
        left = left - rollsFor(key, level)
        level = level + 1
    end
    local spent = 0
    for _, rank in pairs(pet.skills) do spent = spent + rank end
    if spent > ns.PointsAt(math.max(level, pet.level)) then pet.skills = {} end -- all points are free again
    if level >= pet.level then pet.level, pet.rolls = level, math.floor(left + 0.001) end
    pet.miss = pet.rolls * math.log(1 - baseChance(key, pet.level))
end

-- All pets start over, and the milestones with them. Settings and the pets' names stay.
function ns.ResetProgress()
    local db, names = ns.db, {}
    for key, pet in pairs(db.pets) do names[key] = pet.nick end
    preview, lent = nil, nil
    ns.StopTestMode()
    ns.StopTestDiary()
    ns.StopTestMilestones()
    db.pets, db.treats, db.diary = {}, 0, nil
    db.milestones, db.title, db.back, db.extremeLuck = {}, nil, nil, nil
    db.secrets = nil
    for key, nick in pairs(names) do db.pets[key] = { nick = nick } end
    ns.LoadDB()
end

-- What can be announced. Saved as "pop" and "chat" with the id, such as popTreat.
ns.NEWS = {
    { id = "Level", name = "New levels" },
    { id = "Rank",  name = "New ranks" },
    { id = "Skin",  name = "Skins and curses" },
    { id = "Treat", name = "Treats found" },
    { id = "Goal",  name = "Milestones" },
}

-- Sounds for announcements; the id is saved. rare: for skins and milestones, if they sound different.
ns.SOUNDS = {
    { id = "standard", name = "Standard",       sound = 888, rare = 31578 }, -- level-up, epic loot
    { id = "quest",    name = "Quest complete", sound = 878 },
    { id = "epic",     name = "Epic loot",      sound = 31578 },
    { id = "ping",     name = "Map ping",       sound = 3175 },
    { id = "gems",     name = "Gems",           sound = 1204 },
    { id = "friend",   name = "Friend online",  sound = 3332 },
    { id = "peon",     name = "Peon",           sound = 6199 },
    { id = "murloc",   name = "Murloc",         sound = 416 },
}

-- The picked sound and its place in the list.
function ns.NewsSound()
    for i, entry in ipairs(ns.SOUNDS) do
        if entry.id == ns.db.newsSound then return entry, i end
    end
    return ns.SOUNDS[1], 1
end

function ns.PlayNews(rare)
    local entry = ns.NewsSound()
    pcall(PlaySound, rare and entry.rare or entry.sound)
end

function ns.LoadDB()
    PawgressDB = type(PawgressDB) == "table" and PawgressDB or {}
    local db = PawgressDB
    db.pets = db.pets or {}
    if not db.fromLevelOne then -- until 0.3.0 pets started at level 0
        db.fromLevelOne = true
        for _, pet in pairs(db.pets) do pet.level = (pet.level or 0) + 1 end
    end
    if not db.gryphonYards then -- until 0.3.0 the gryphon rolled once per flight
        db.gryphonYards = true
        local pet = db.pets.gryphon
        if pet then
            -- Same luck so far, expressed in yards.
            local oldChance = 1 / (3 * 1.12 ^ (pet.level - 1))
            pet.rolls = math.floor((pet.rolls or 0) * oldChance / baseChance("gryphon", pet.level))
            pet.total = pet.rolls
        end
    end
    if db.pets.otter then -- until 0.4.1 the fishing pet was an otter
        db.pets.crab = db.pets.crab or db.pets.otter
        db.pets.otter = nil
    end
    -- Skills were replaced: points are free again. 0.10.0 left only the Boar's tree alone.
    if db.skillTrees ~= 6 then
        for key, pet in pairs(db.pets) do
            if key ~= "boar" or db.skillTrees ~= 5 then pet.skills = {} end
        end
        db.skillTrees = 6
    end
    local curve = tonumber(db.curve) or 0
    for _, key in ipairs(ns.ORDER) do
        local pet = db.pets[key] or {}
        pet.level = pet.level or 1
        pet.rolls = pet.rolls or 0              -- rolls on the current level
        pet.total = pet.total or pet.yards or 0 -- lifetime rolls ("yards" in 0.1.0)
        pet.yards = nil
        pet.skills = pet.skills or {}           -- skill index = rank
        -- Rolls from before 0.6.0 were made without luck.
        pet.miss = pet.miss or pet.rolls * math.log(1 - baseChance(key, pet.level))
        if not pet.skins then -- until 0.12.0 a pet had each look at most once
            pet.skins = { shiny = pet.shiny and 1, prismatic = pet.prismatic and 1, cursed = pet.cursed and 1 }
            pet.skin = pet.prismatic and "prismatic" or pet.shiny and "shiny" or pet.cursed and "cursed" or "normal"
            pet.shiny, pet.prismatic, pet.cursed = nil, nil, nil
        end
        -- 4: all pets changed (0.20.0), 5: only these two (0.28.0)
        if curve < 4 or curve < 5 and (key == "mole" or key == "owl") then convert(key, pet) end
        db.pets[key] = pet
    end
    db.curve = 5
    db.views = db.views or {}   -- framing picked with /paw view
    db.models = db.models or {} -- creature IDs picked with /paw model
    db.treats = db.treats or 0
    db.last = ns.PETS[db.last] and db.last or "boar"
    db.scale = db.scale or 1
    if db.shown == nil then db.shown = true end
    if db.sound == nil then db.sound = true end
    if db.celebrate == nil then db.celebrate = true end
    if not db.allNews then -- 0.31.0 had the pop-up for new levels off by default
        db.allNews = true
        db.popLevel = true
    end
    for _, news in ipairs(ns.NEWS) do
        local pop, chat = "pop" .. news.id, "chat" .. news.id
        if db[pop] == nil then db[pop] = true end
        if db[chat] == nil then db[chat] = true end
    end
    if db.minimap == nil then db.minimap = true end
    db.minimapAngle = db.minimapAngle or 215 -- degrees around the minimap
    ns.db = db
    ns.StartDiaries()
end

local partial = {}

-- Makes one roll per whole unit; fractions of a yard are kept for later.
function ns.AddRolls(key, amount)
    local pet = ns.db.pets[key]
    local sum = (partial[key] or 0) + amount
    local whole = math.floor(sum)
    partial[key] = sum - whole
    if whole > 0 then ns.DiaryRolls(key, whole) end
    for _ = 1, whole do
        pet.total = pet.total + 1
        pet.rolls = pet.rolls + 1
        ns.rolling = true -- real skills only, also in test mode
        local chance = ns.Chance(key, pet.level, ns.LuckyRoll(key))
        local shinyChance = ns.ShinyChance(key)
        ns.rolling = false
        ns.CountToday(pet)
        if pet.relearn then
            pet.relearn = pet.relearn > 1 and pet.relearn - 1 or nil
            if not pet.relearn and ns.OnRelearned then ns.OnRelearned(key) end
        end
        local before = ns.ShouldHave(pet)
        pet.miss = pet.miss + math.log(1 - chance)
        if hit(chance) then
            local rolls, share = pet.rolls, ns.ShouldHave(pet)
            pet.level = pet.level + 1
            pet.rolls = 0
            pet.miss = 0
            ns.DiaryLevelUp(key, rolls, before, share)
            ns.NoteLevel(key)
            local cursed = before >= ns.CURSED_AT and ns.AddSkin(key, "cursed")
            if ns.OnLevelUp then ns.OnLevelUp(key, pet.level, rolls, cursed) end
        end
        pet.shinyMiss = (pet.shinyMiss or 0) + math.log(1 - shinyChance)
        if hit(shinyChance) then
            pet.shinyMiss = 0
            local name = math.random(ns.PRISMATIC) == 1 and "prismatic" or "shiny"
            local count = ns.AddSkin(key, name)
            if ns.OnShiny then ns.OnShiny(key, name, count) end
        end
        ns.TreatRoll(key)
        -- A roll of its own for every yard, only for a milestone. Luck doesn't change it.
        -- Two hits in a row, because the odds are too small even for one.
        local each = math.sqrt(1 / ns.EXTREME_LUCK)
        if not ns.db.extremeLuck and ns.PETS[key].unit == "yards" and hit(each) and hit(each) then ns.db.extremeLuck = true end
    end
end
