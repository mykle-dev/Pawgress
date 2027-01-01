-- Skill trees. Every second level gives a point, and skills only improve the
-- odds of the pet they belong to. Luck of 0.1 means 10% better odds.
local _, ns = ...

-- Points that must already be in the tree before each row opens.
local ROW_POINTS = { 0, 3, 8, 14, 21, 30 }

local ICONS = {
    streak = "Ability_Rogue_Sprint", group = "Spell_Holy_PrayerOfFortitude", solo = "Ability_Stealth",
    surfaced = "INV_Misc_Shell_01", departed = "INV_Misc_Key_04", spot = "INV_Misc_Spyglass_01",
    connect = "INV_Misc_PocketWatch_01", homework = "INV_Misc_Note_02", late = "INV_Misc_PocketWatch_02", underwater = "Spell_Shadow_DemonBreath",
    indoors = "INV_Misc_Lantern_01", resting = "INV_Misc_Rune_01", away = "Spell_Nature_ProtectionformNature",
    explore = "INV_Misc_Map_01", after = "Spell_Nature_Reincarnation", rested = "Spell_Nature_Sleep", alive = "Spell_Holy_Renew", cargo = "INV_Misc_Bag_08",
    wave = "Spell_Frost_SummonWaterElemental", level = "INV_Misc_Book_11", combo = "Spell_Nature_Lightning",
    boost = "Spell_ChargePositive", extend = "Spell_Nature_TimeStop", lucky = "INV_Misc_Coin_01",
    endless = "INV_Misc_Gem_Diamond_01", shiny = "INV_Misc_Gem_Topaz_01", crowd = "Ability_Hunter_BeastCall", ridden = "Ability_Mount_RidingHorse", travel = "INV_Boots_05",
    flyover = "INV_Feather_01", helpers = "INV_Misc_Book_07", notes = "INV_Misc_Note_01", quests = "INV_Misc_Book_09",
    zones = "INV_Misc_Spyglass_03", moving = "Ability_Druid_Dash",
    recipes = "INV_Scroll_03", firsttry = "INV_Hammer_20", supplies = "INV_Ore_Copper_01",
    kinds = "INV_Misc_Bone_01", feast = "INV_Misc_Food_15", stash = "INV_Misc_Food_06",
}

-- A skill: id, name, column (-1 to 1), row (1 to 6), ranks, bonus per rank, kind, details, parents.
-- One rank in any parent is enough to go on.
--
-- Kinds that give luck, per rank:
--   always                        level: for every 10 levels of the pet
--   streak: full = how much for the full bonus, gap = longest break in seconds
--   group, solo, underwater, indoors, resting, away (from cities and inns), moving
--   surfaced: `secs` seconds after a dive      departed: `secs` seconds after leaving a city or inn
--   spot: the first `limit` rolls in each area      connect: flights within `secs` seconds of the last
--   homework: for every catch and node since the last quest, up to `cap`
--   late: after `limit` rolls today
--   rested: standing still charges `rate` yards per second, up to `limit`
--   alive: full bonus after `full` seconds of play since the last death
--   cargo: for every quest, catch and node since the last flight, up to `cap`
--    wave: the last `len` of every `every` rolls
--   explore: `secs` seconds after entering an area that is new or long ago
--   after: `secs` seconds after another `pet` was active
--   notes: for every note; new areas give one, up to `cap`, and a quest uses them all
--   crowd: for every other pet active in the last `secs` seconds, up to `cap`
--   helpers: for every other pet active since the last quest, up to `cap`
--   ridden: for every `step` rolls made today, up to `cap` times
--   travel: full bonus after `full` yards on the ground since the last node or place
--   zones: for every zone visited today, up to `cap`
--   flyover: for every new area during a flight, up to `cap`
--   quests: full bonus with a full quest log
--   recipes: for every different item crafted today, up to `cap`
--   firsttry: for the first craft of an item each day
--   supplies: for every node since the last craft, up to `cap`
--   kinds: for every different kind of enemy looted today, up to `cap`
--   feast: for enemies that are looted together
--   stash: every looted enemy saves a crumb, up to `cap`. Resting turns them into as many luckier rolls
--   combo: for every other temporary skill that is active
--   endless: like always, without a last rank
-- Others:
--   lucky: every `every`th roll is luckier, by 1 + rank * bonus times
--   shiny: better odds to turn shiny
--   boost: makes the bonus of `target` bigger      extend: adds to `field` of `target`
local function tree(list)
    local skills, index = {}, {}
    for i, s in ipairs(list) do
        local skill = { id = s[1], name = s[2], column = s[3], row = s[4], ranks = s[5], per = s[6], kind = s[7] }
        for name, value in pairs(s[8] or {}) do skill[name] = value end
        skill.points = ROW_POINTS[skill.row]
        skill.icon = ICONS[skill.kind] and "Interface\\Icons\\" .. ICONS[skill.kind] -- "always" uses the pet's icon
        skills[i], index[skill.id] = skill, i
    end
    for i, s in ipairs(list) do
        skills[i].parents = {}
        for _, id in ipairs(s[9] or {}) do table.insert(skills[i].parents, index[id]) end
        if skills[i].target then skills[i].target = index[skills[i].target] end
    end
    return skills
end

ns.SKILLS = {
    -- The explorer: new places and long walks.
    boar = tree({
        { "hooves",  "Sturdy Hooves",   0, 1, 5, 0.03, "always" },
        { "march",   "Long March",     -1, 2, 5, 0.05, "streak",  { full = 60, gap = 2 }, { "hooves" } },
        { "nose",    "Curious Nose",    1, 2, 5, 0.05, "explore", { secs = 60 }, { "hooves" } },
        { "breath",  "Second Breath",  -1, 3, 3, 2,    "extend",  { target = "march", field = "gap" }, { "march" } },
        { "pack",    "Pack Mates",      0, 3, 3, 0.03, "crowd",   { secs = 600, cap = 3 }, { "march", "nose" } },
        { "trail",   "Fresh Trail",     1, 3, 3, 20,   "extend",  { target = "nose", field = "secs" }, { "nose" } },
        { "legs",    "Stretched Legs", -1, 4, 5, 0.05, "after",   { pet = "horse", secs = 300 }, { "breath" } },
        { "truffle", "Truffle Hunter",  1, 4, 3, 15,   "lucky",   { every = 100 }, { "trail" } },
        { "hide",    "Thick Hide",     -1, 5, 5, 0.01, "level",   nil, { "legs" } },
        { "wander",  "Happy Wanderer",  0, 5, 3, 0.04, "combo",   nil, { "eager", "legs", "truffle" } },
        { "feast",   "Truffle Feast",   1, 5, 3, -10,  "extend",  { target = "truffle", field = "every" }, { "truffle" } },
        { "road",    "Endless Road",    0, 6, nil, 0.02, "endless", nil, { "wander", "hide", "feast" } },
        -- Added in 0.9.5; at the end because learned skills are saved by position.
        { "eager",   "Eager Hooves",    0, 4, 3, 0.08, "rested",  { rate = 10, limit = 1000 }, { "breath", "pack", "trail" } },
        { "shiny",   "Golden Bristles", 0, 2, 5, 0.10, "shiny", nil, { "hooves" } }, -- 0.9.6, last to keep positions
    }),
    -- The diver: two roots, waves and depth.
    turtle = tree({
        { "feet",    "Webbed Feet",    -1, 1, 5, 0.03, "always" },
        { "depth",   "Deep Breath",     1, 1, 5, 0.05, "underwater" },
        { "swim",    "Long Swim",      -1, 2, 5, 0.05, "streak",  { full = 60, gap = 2 }, { "feet" } },
        { "pearls",  "Pearl Diver",     1, 2, 3, 0.20, "boost",   { target = "depth" }, { "depth" } },
        { "tide",    "Rising Tide",     0, 3, 5, 0.10, "wave",    { every = 500, len = 100 }, { "swim", "pearls" } },
        { "steady",  "Slow and Steady", -1, 4, 3, 3,   "extend",  { target = "swim", field = "gap" }, { "swim", "tide" } },
        { "dip",     "Fresh Air",       1, 4, 3, 0.10, "surfaced", { secs = 60 }, { "pearls", "tide" } },
        { "shell",   "Old Shell",      -1, 5, 5, 0.01, "level",   nil, { "steady" } },
        { "spring",  "Spring Tide",     0, 5, 3, 25,   "extend",  { target = "tide", field = "len" }, { "tide" } },
        { "soak",    "Long Soak",       1, 5, 3, 20,   "extend",  { target = "dip", field = "secs" }, { "dip" } },
        { "wave",    "The Big Wave",   -1, 6, 3, 8,    "lucky",   { every = 50 }, { "shell" } },
        { "ocean",   "Endless Ocean",   0, 6, nil, 0.02, "endless", nil, { "spring" } },
        { "quiet",   "Quiet Waters",    1, 6, 3, 0.06, "solo",    nil, { "soak" } },
        { "shiny",   "Polished Shell", 0, 2, 5, 0.10, "shiny", nil, { "feet", "depth" } }, -- 0.9.6, last to keep positions
    }),
    -- The runner: everything grows out of the gallop.
    horse = tree({
        { "hay",     "Good Hay",        0, 1, 5, 0.03, "always" },
        { "gallop",  "Gallop",          0, 2, 5, 0.05, "streak",  { full = 120, gap = 2 }, { "hay" } },
        { "quick",   "Quick Start",    -1, 3, 3, -20,  "extend",  { target = "gallop", field = "full" }, { "gallop" } },
        { "oats",    "Bag of Oats",     1, 3, 3, 0.20, "boost",   { target = "gallop" }, { "gallop" } },
        { "fresh",   "Out the Gates",  -1, 4, 5, 0.06, "departed", { secs = 300 }, { "quick" } },
        { "open",    "Open Road",       0, 4, 3, 0.08, "explore", { secs = 60 }, { "quick", "oats" } },
        { "saddle",  "Back in the Saddle", 1, 4, 5, 0.05, "after", { pet = "gryphon", secs = 600 }, { "oats" } },
        { "shoe",    "Golden Horseshoe", -1, 5, 3, 15, "lucky",   { every = 100 }, { "fresh" } },
        { "convoy",  "Long Haul",       0, 5, 3, 0.03, "ridden",  { step = 5000, cap = 3 }, { "open" } },
        { "steed",   "Trusted Steed",   1, 5, 5, 0.01, "level",   nil, { "saddle" } },
        { "herd",    "Wild Herd",      -1, 6, 3, 0.04, "combo",   nil, { "shoe", "convoy" } },
        { "horizon", "Endless Horizon", 1, 6, nil, 0.02, "endless", nil, { "steed", "convoy" } },
        { "shiny",   "Silver Mane", 1, 2, 5, 0.10, "shiny", nil, { "hay" } }, -- 0.9.6, last to keep positions
    }),
    -- The spirit: alone or in a pack, and quick after a fresh level.
    wolf = tree({
        { "spirit",  "Restless Spirit", 0, 1, 5, 0.03, "always" },
        { "path",    "Straight Back",  -1, 2, 5, 0.05, "streak",  { full = 30, gap = 2 }, { "spirit" } },
        { "lone",    "Lone Wolf",       0, 2, 5, 0.04, "solo",    nil, { "spirit" } },
        { "pack",    "Never Alone",     1, 2, 5, 0.04, "group",   nil, { "spirit" } },
        { "scent",   "Long Life",      -1, 3, 5, 0.08, "alive",   { full = 1800 }, { "path" } },
        { "matter",  "Unfinished Business", 1, 3, 3, 0.10, "quests", nil, { "lone", "pack" } },
        { "home",    "Call of Home",   -1, 4, 3, 0.20, "boost",   { target = "path" }, { "scent" } },
        { "linger",  "Lingering Soul",  1, 4, 3, 0.20, "boost",   { target = "matter" }, { "matter" } },
        { "old",     "Old Ghost",      -1, 5, 5, 0.01, "level",   nil, { "home" } },
        { "howl",    "Howl",            0, 5, 3, 8,    "lucky",   { every = 50 }, { "home", "linger" } },
        { "haunt",   "Haunted Places",  1, 5, 3, 0.08, "explore", { secs = 60 }, { "linger" } },
        { "echo",    "Echoing Howl",   -1, 6, 3, -5,   "extend",  { target = "howl", field = "every" }, { "howl", "old" } },
        { "eternal", "Eternal Hunt",    0, 6, nil, 0.02, "endless", nil, { "howl", "haunt" } },
        { "shiny",   "Spectral Glow", 0, 3, 5, 0.10, "shiny", nil, { "lone" } }, -- 0.9.6, last to keep positions
    }),
    -- The angler: harbor or wilderness, and patience above all.
    crab = tree({
        { "claws",   "Sharp Claws",     0, 1, 5, 0.03, "always" },
        { "patient", "Patient Angler",  0, 2, 5, 0.05, "streak",  { full = 10, gap = 120 }, { "claws" } },
        { "harbor",  "Harbor Life",    -1, 3, 5, 0.06, "resting", nil, { "patient" } },
        { "line",    "Long Line",       0, 3, 3, 60,   "extend",  { target = "patient", field = "gap" }, { "patient" } },
        { "wild",    "Wild Waters",     1, 3, 5, 0.04, "away",    nil, { "patient" } },
        { "early",   "New Spot",       -1, 4, 3, 0.10, "spot",    { limit = 10 }, { "harbor" } },
        { "school",  "School of Fish",  1, 4, 5, 0.10, "wave",    { every = 25, len = 5 }, { "wild" } },
        { "bait",    "Tasty Bait",     -1, 5, 3, 5,    "extend",  { target = "early", field = "limit" }, { "early" } },
        { "big",     "The Big One",     0, 5, 3, 1,    "lucky",   { every = 10 }, { "line" } },
        { "shoal",   "Bigger Shoals",   1, 5, 3, 1,    "extend",  { target = "school", field = "len" }, { "school" } },
        { "salt",    "Old Salt",       -1, 6, 5, 0.01, "level",   nil, { "bait" } },
        { "deep",    "Endless Deep",    0, 6, nil, 0.02, "endless", nil, { "big", "bait", "shoal" } },
        { "luck",    "Fisher's Fortune", 1, 6, 3, 0.04, "combo",  nil, { "shoal" } },
        { "shiny",   "Pearly Claws", -1, 2, 5, 0.10, "shiny", nil, { "claws" } }, -- 0.9.6, last to keep positions
    }),
    -- The prospector: caves on one side, long routes on the other.
    mole = tree({
        { "paws",    "Strong Paws",    -1, 1, 5, 0.03, "always" },
        { "lamp",    "Head Lamp",       1, 1, 5, 0.05, "indoors" },
        { "vein",    "Rich Vein",      -1, 2, 5, 0.05, "streak",  { full = 5, gap = 300 }, { "paws" } },
        { "deeper",  "Deeper Down",     1, 2, 3, 0.20, "boost",   { target = "lamp" }, { "lamp" } },
        { "scout",   "Prospector",      0, 3, 5, 0.05, "explore", { secs = 120 }, { "vein", "deeper" } },
        { "early",   "Fresh Dirt",     -1, 4, 3, 0.10, "spot",    { limit = 3 }, { "vein", "scout" } },
        { "map",     "Treasure Map",    0, 4, 3, 60,   "extend",  { target = "scout", field = "secs" }, { "scout" } },
        { "crew",    "Long Search",     1, 4, 3, 0.08, "travel",  { full = 1000 }, { "deeper", "scout" } },
        { "lode",    "Motherlode",     -1, 5, 3, 1,    "lucky",   { every = 10 }, { "early" } },
        { "route",   "Long Route",      0, 5, 3, 120,  "extend",  { target = "vein", field = "gap" }, { "map" } },
        { "digger",  "Old Digger",      1, 5, 5, 0.01, "level",   nil, { "crew" } },
        { "shaft",   "Second Shaft",   -1, 6, 3, -1,   "extend",  { target = "lode", field = "every" }, { "lode" } },
        { "tunnel",  "Endless Tunnel",  0, 6, nil, 0.02, "endless", nil, { "route", "digger" } },
        { "shiny",   "Gem Dust", 0, 2, 5, 0.10, "shiny", nil, { "paws", "lamp" } }, -- 0.9.6, last to keep positions
    }),
    -- The glider: thermals, and long days in the air.
    gryphon = tree({
        { "wings",   "Strong Wings",    0, 1, 5, 0.03, "always" },
        { "tail",    "Tailwind",       -1, 2, 5, 0.05, "streak",  { full = 120, gap = 2 }, { "wings" } },
        { "lift",    "Packed Saddlebags", 1, 2, 5, 0.012, "cargo", { cap = 5 }, { "wings" } },
        { "steep",   "Steep Climb",    -1, 3, 3, -25,  "extend",  { target = "tail", field = "full" }, { "tail" } },
        { "thermal", "Thermals",        0, 3, 5, 0.10, "wave",    { every = 2500, len = 500 }, { "tail", "lift" } },
        { "flyer",   "Frequent Flyer",  1, 3, 5, 0.05, "late",    { limit = 10000 }, { "lift" } },
        { "first",   "Connecting Flight", -1, 4, 3, 0.08, "connect", { secs = 300 }, { "steep" } },
        { "high",    "Higher Thermals", 0, 4, 3, 150,  "extend",  { target = "thermal", field = "len" }, { "thermal" } },
        { "form",    "New Horizons",   -1, 5, 3, 0.02, "flyover", { cap = 4 }, { "first" } },
        { "feather", "Lucky Feather",   0, 5, 3, 15,   "lucky",   { every = 100 }, { "high" } },
        { "lord",    "Lord of the Skies", 1, 5, 5, 0.01, "level", nil, { "flyer" } },
        { "crown",   "Sky Dancer",     -1, 6, 3, 0.04, "combo",   nil, { "form", "feather" } },
        { "sky",     "Endless Sky",     1, 6, nil, 0.02, "endless", nil, { "lord", "feather" } },
        { "shiny",   "Gilded Feathers", 0, 2, 5, 0.10, "shiny", nil, { "wings" } }, -- 0.9.6, last to keep positions
    }),
    -- The scholar: collect notes on the road, or quests in the log.
    owl = tree({
        { "eyes",    "Sharp Eyes",      0, 1, 5, 0.03, "always" },
        { "study",   "Study Session",  -1, 2, 5, 0.05, "streak",  { full = 5, gap = 600 }, { "eyes" } },
        { "field",   "Field Notes",     1, 2, 5, 0.01, "notes",   { cap = 5 }, { "eyes" } },
        { "memory",  "Good Memory",    -1, 3, 3, 300,  "extend",  { target = "study", field = "gap" }, { "study" } },
        { "library", "Full Bookshelf",  0, 3, 5, 0.05, "quests",  nil, { "study", "field" } },
        { "journal", "Thick Journal",   1, 3, 3, 1,    "extend",  { target = "field", field = "cap" }, { "field" } },
        { "lesson",  "Homework",       -1, 4, 3, 0.02, "homework", { cap = 5 }, { "memory", "library" } },
        { "group",   "Worldly Wisdom",  1, 4, 3, 0.02, "helpers", { cap = 4 }, { "journal", "library" } },
        { "extra",   "Extra Lessons",  -1, 5, 3, 1,    "extend",  { target = "lesson", field = "cap" }, { "lesson" } },
        { "reveal",  "Revelation",      0, 5, 3, 1,    "lucky",   { every = 8 }, { "lesson", "group" } },
        { "elder",   "Elder Owl",       1, 5, 5, 0.01, "level",   nil, { "group" } },
        { "mind",    "Brilliant Mind", -1, 6, 3, 0.04, "combo",   nil, { "extra", "reveal" } },
        { "wisdom",  "Endless Wisdom",  0, 6, nil, 0.02, "endless", nil, { "reveal", "elder" } },
        { "shiny",   "Starry Plumage", 0, 2, 5, 0.10, "shiny", nil, { "eyes" } }, -- 0.9.6, last to keep positions
    }),
    -- The traveler: far places, many zones and a taste for shiny things.
    raven = tree({
        { "plumage", "Black Plumage",   0, 1, 5, 0.03, "always" },
        { "wings",   "Restless Wings", -1, 2, 5, 0.05, "streak",  { full = 5, gap = 300 }, { "plumage" } },
        { "shiny",   "Moonlit Plumage", 0, 2, 5, 0.10, "shiny",   nil, { "plumage" } },
        { "world",   "World Traveler",  1, 2, 5, 0.012, "zones",  { cap = 4 }, { "plumage" } },
        { "path",    "No Rush",        -1, 3, 3, 120,  "extend",  { target = "wings", field = "gap" }, { "wings" } },
        { "far",     "Far and Wide",    0, 3, 5, 0.05, "travel",  { full = 800 }, { "wings", "world" } },
        { "atlas",   "Full Atlas",      1, 3, 2, 1,    "extend",  { target = "world", field = "cap" }, { "world" } },
        { "errand",  "Owl Post",       -1, 4, 3, 0.08, "after",   { pet = "owl", secs = 600 }, { "path" } },
        { "beeline", "As the Crow Flies", 0, 4, 3, 0.20, "boost", { target = "far" }, { "far" } },
        { "nest",    "Leaving the Nest", 1, 4, 3, 0.08, "departed", { secs = 300 }, { "atlas" } },
        { "trinket", "Shiny Trinket",  -1, 5, 3, 1,    "lucky",   { every = 10 }, { "errand", "beeline" } },
        { "clever",  "Clever Bird",     0, 5, 3, 0.04, "combo",   nil, { "beeline" } },
        { "wise",    "Old Raven",       1, 5, 5, 0.01, "level",   nil, { "nest", "beeline" } },
        { "hoard",   "Secret Hoard",   -1, 6, 3, -1,   "extend",  { target = "trinket", field = "every" }, { "trinket" } },
        { "journey", "Endless Journey", 0, 6, nil, 0.02, "endless", nil, { "trinket", "clever", "wise" } },
    }),
    -- The hopper: keep the rhythm, and hop everywhere.
    frog = tree({
        { "springs", "Springy Legs",   -1, 1, 5, 0.03, "always" },
        { "run",     "Running Start",   1, 1, 5, 0.05, "moving" },
        { "hop",     "Hop, Hop, Hop",  -1, 2, 5, 0.05, "streak",  { full = 10, gap = 3 }, { "springs" } },
        { "shiny",   "Glossy Skin",     0, 2, 5, 0.10, "shiny",   nil, { "springs", "run" } },
        { "pads",    "Lily Pads",       1, 2, 3, 0.08, "spot",    { limit = 20 }, { "run" } },
        { "landing", "Soft Landing",   -1, 3, 2, 2,    "extend",  { target = "hop", field = "gap" }, { "hop" } },
        { "chorus",  "Pond Chorus",  0, 3, 3, 0.15, "wave",    { every = 200, len = 40 }, { "hop", "pads" } },
        { "pond",    "Bigger Pond",     1, 3, 3, 10,   "extend",  { target = "pads", field = "limit" }, { "pads" } },
        { "wet",     "Wet Skin",       -1, 4, 3, 0.08, "after",   { pet = "turtle", secs = 600 }, { "landing" } },
        { "loud",    "Loud Chorus",     0, 4, 3, 10,   "extend",  { target = "chorus", field = "len" }, { "chorus" } },
        { "stride",  "Long Legs",       1, 4, 3, 0.20, "boost",   { target = "run" }, { "pond", "chorus" } },
        { "toad",    "Old Toad",       -1, 5, 5, 0.01, "level",   nil, { "wet" } },
        { "leap",    "Giant Leap",      0, 5, 3, 10,   "lucky",   { every = 100 }, { "loud" } },
        { "happy",   "Happy Hopper",    1, 5, 3, 0.04, "combo",   nil, { "stride" } },
        { "endless", "Endless Hop",     0, 6, nil, 0.02, "endless", nil, { "toad", "leap", "happy" } },
        { "flies",   "Fly Catcher",     1, 6, 3, -10,  "extend",  { target = "leap", field = "every" }, { "leap", "happy" } },
    }),
    -- The thief: picky, greedy and always saving something for later.
    rat = tree({
        { "whiskers", "Twitchy Whiskers", 0, 1, 5, 0.03, "always" },
        { "paws",    "Sticky Paws",    -1, 2, 5, 0.05, "streak",  { full = 10, gap = 60 }, { "whiskers" } },
        { "shiny",   "Silver Whiskers", 0, 2, 5, 0.10, "shiny",   nil, { "whiskers" } },
        { "picky",   "Picky Eater",     1, 2, 5, 0.01, "kinds",   { cap = 5 }, { "whiskers" } },
        { "quick",   "Fast Fingers",   -1, 3, 3, 30,   "extend",  { target = "paws", field = "gap" }, { "paws" } },
        { "feast",   "Big Feast",       0, 3, 5, 0.06, "feast",   nil, { "paws", "picky" } },
        { "taste",   "Fine Taste",      1, 3, 3, 1,    "extend",  { target = "picky", field = "cap" }, { "picky" } },
        { "stash",   "Cheese Stash",   -1, 4, 3, 0.07, "stash",   { cap = 20 }, { "quick", "feast" } },
        { "dark",    "Dark Corners",    1, 4, 3, 0.08, "indoors", nil, { "taste", "feast" } },
        { "larder",  "Bigger Larder",  -1, 5, 3, 5,    "extend",  { target = "stash", field = "cap" }, { "stash" } },
        { "jackpot", "Jackpot",         0, 5, 3, 8,    "lucky",   { every = 50 }, { "stash", "dark" } },
        { "old",     "Old Rat",         1, 5, 5, 0.01, "level",   nil, { "dark" } },
        { "dice",    "Loaded Dice",    -1, 6, 3, -5,   "extend",  { target = "jackpot", field = "every" }, { "jackpot", "larder" } },
        { "hunger",  "Endless Hunger",  0, 6, nil, 0.02, "endless", nil, { "larder", "jackpot", "old" } },
        { "king",    "Rat King",        1, 6, 3, 0.04, "combo",   nil, { "jackpot", "old" } },
    }),
    -- The smith: a hot forge, many recipes and fresh ore from the Mole.
    whelp = tree({
        { "scales",  "Tough Scales",    0, 1, 5, 0.03, "always" },
        { "forge",   "Hot Forge",      -1, 2, 5, 0.05, "streak",  { full = 10, gap = 120 }, { "scales" } },
        { "shiny",   "Ruby Scales",     0, 2, 5, 0.10, "shiny",   nil, { "scales" } },
        { "recipes", "Recipe Book",     1, 2, 5, 0.01, "recipes", { cap = 5 }, { "scales" } },
        { "coals",   "Glowing Coals",  -1, 3, 3, 60,   "extend",  { target = "forge", field = "gap" }, { "forge" } },
        { "fresh",   "Fresh Materials", 0, 3, 5, 0.03, "supplies", { cap = 5 }, { "forge", "recipes" } },
        { "pages",   "Thick Cookbook",  1, 3, 3, 1,    "extend",  { target = "recipes", field = "cap" }, { "recipes" } },
        { "first",   "First Try",      -1, 4, 3, 0.15, "firsttry", nil, { "coals", "fresh" } },
        { "bag",     "Ore Bag",         0, 4, 3, 1,    "extend",  { target = "fresh", field = "cap" }, { "fresh" } },
        { "hearth",  "Warm Hearth",     1, 4, 3, 0.08, "resting", nil, { "pages", "fresh" } },
        { "master",  "Masterpiece",    -1, 5, 3, 1,    "lucky",   { every = 10 }, { "first", "bag" } },
        { "spark",   "Bright Spark",    0, 5, 3, 0.04, "combo",   nil, { "bag" } },
        { "dragon",  "Growing Dragon",  1, 5, 5, 0.01, "level",   nil, { "hearth" } },
        { "pride",   "Smith's Pride",  -1, 6, 3, -1,   "extend",  { target = "master", field = "every" }, { "master" } },
        { "flame",   "Endless Flame",   0, 6, nil, 0.02, "endless", nil, { "master", "spark", "dragon" } },
    }),
}

---------------------------------------------------------------- conditions

-- Test mode: extra points on a copy of the skills. It is never saved, and
-- rolls keep using the real skills.
local TEST_POINTS = 99
local testSkills

function ns.StopTestMode() testSkills = nil end

function ns.ToggleTestMode()
    if testSkills then
        testSkills = nil
        return false
    end
    testSkills = {}
    for _, key in ipairs(ns.ORDER) do
        testSkills[key] = {}
        for index, rank in pairs(ns.db.pets[key].skills) do testSkills[key][index] = rank end
    end
    return true
end

function ns.IsTestMode()
    return testSkills ~= nil
end

-- The skills in use: index = rank.
function ns.SkillsOf(key)
    if testSkills and not ns.rolling then return testSkills[key] end
    return ns.db.pets[key].skills
end

local function rankOf(key, index)
    return ns.SkillsOf(key)[index] or 0
end

-- A detail of a skill (gap, limit...) with the upgrades that were learned.
local function stat(key, index, field)
    local value = ns.SKILLS[key][index][field]
    for i, skill in ipairs(ns.SKILLS[key]) do
        if skill.kind == "extend" and skill.target == index and skill.field == field then
            value = value + rankOf(key, i) * skill.per
        end
    end
    return value
end

-- Luck per rank, with boosts.
local function perRank(key, index)
    local factor = 1
    for i, skill in ipairs(ns.SKILLS[key]) do
        if skill.kind == "boost" and skill.target == index then factor = factor + rankOf(key, i) * skill.per end
    end
    return ns.SKILLS[key][index].per * factor
end

local streaks = {} -- also tells when a pet was last active
local streakSkill = {}
for key, skills in pairs(ns.SKILLS) do
    for i, skill in ipairs(skills) do
        if skill.kind == "streak" then streakSkill[key] = i end
    end
end

local helpers = {}  -- pets that were active since the last quest
local odometer = 0  -- yards on the ground
local startedAt = {} -- where it stood at the last node and the last new place
local newBelow = 0  -- new areas seen on this flight

local rested = 0    -- yards charged by standing still
local wasGhost, wasFlying, wasResting
local divedAt, surfacedAt, departedAt, landedAt
local groundTime    -- seconds between the last landing and this flight
local spots = {}    -- rolls made per pet and area

-- Movement adds seconds, everything else adds 1.
function ns.Streak(key, amount)
    local now, s = GetTime(), streaks[key]
    if not s or now - s.at > stat(key, streakSkill[key], "gap") then
        s = { value = 0 }
        streaks[key] = s
    end
    s.value, s.at = s.value + amount, now
    helpers[key] = true
end

function ns.Travel(yards)
    odometer = odometer + yards
end

local function traveled(key)
    return odometer - (startedAt[key] or 0)
end

-- Different things that a pet had to do with today, such as crafted items. True for a new one.
local function noteToday(pet, thing)
    local today = date("%Y-%m-%d")
    if not pet.seen or pet.seen.day ~= today then pet.seen = { day = today, things = {}, count = 0 } end
    if not thing or pet.seen.things[thing] then return false end
    pet.seen.things[thing] = true
    pet.seen.count = pet.seen.count + 1
    return true
end

local function seenToday(pet)
    return pet.seen and pet.seen.day == date("%Y-%m-%d") and pet.seen.count or 0
end

local firstTry, feasting = false, false -- only true during the roll itself

-- One craft for the Whelp. item is nil when the game hides it.
function ns.CraftRoll(item)
    local pet = ns.db.pets.whelp
    firstTry = noteToday(pet, item)
    ns.AddRolls("whelp", 1)
    firstTry = false
    pet.supplies = nil -- used up
end

-- One looted enemy for the Rat. together: others were looted with it.
function ns.LootRoll(kind, together)
    local pet = ns.db.pets.rat
    noteToday(pet, kind)
    feasting = together
    ns.AddRolls("rat", 1)
    feasting = false
    if pet.cheese then pet.cheese = pet.cheese > 1 and pet.cheese - 1 or nil end
    for index, skill in ipairs(ns.SKILLS.rat) do
        if skill.kind == "stash" and rankOf("rat", index) > 0 then
            pet.crumbs = math.min((pet.crumbs or 0) + 1, stat("rat", index, "cap"))
        end
    end
end

function ns.AddSupply()
    local pet = ns.db.pets.whelp
    pet.supplies = (pet.supplies or 0) + 1
end

-- Resting turns the Rat's crumbs into cheese.
local function makeCheese()
    local pet = ns.db.pets.rat
    if not pet.crumbs then return end
    pet.cheese, pet.crumbs = math.max(pet.cheese or 0, pet.crumbs), nil
end

-- Areas count as new again after half an hour.
local AREA_MEMORY = 1800
local area, exploredAt
local leftArea = {}

-- The Owl's notes, kept over a logout.
local function addNote()
    local pet = ns.db.pets.owl
    for index, skill in ipairs(ns.SKILLS.owl) do
        if skill.kind == "notes" and rankOf("owl", index) > 0 and (pet.notes or 0) < stat("owl", index, "cap") then
            pet.notes = (pet.notes or 0) + 1
            ns.ShowGuest("owl", 5) -- so that the counter is seen
        end
    end
end

function ns.Rest(seconds)
    for index, skill in ipairs(ns.SKILLS.boar) do
        if skill.kind == "rested" then
            rested = math.min(rested + seconds * skill.rate, stat("boar", index, "limit"))
        end
    end
end

function ns.UseRest(yards)
    rested = math.max(0, rested - yards)
end

-- Play time since the last death. It starts over once you live again.
function ns.TrackLife(key, seconds)
    local pet = ns.db.pets.wolf
    if key == "wolf" then
        wasGhost = true
        return
    end
    if wasGhost then pet.alive, wasGhost = 0, false end
    pet.alive = (pet.alive or 0) + seconds
end

function ns.CountActivity(key)
    local gryphon, owl = ns.db.pets.gryphon, ns.db.pets.owl
    gryphon.cargo = (gryphon.cargo or 0) + 1
    if key ~= "owl" then owl.homework = (owl.homework or 0) + 1 end
    ns.CountSpot(key)
end

function ns.CountSpot(key)
    if area then
        spots[key] = spots[key] or {}
        spots[key][area] = (spots[key][area] or 0) + 1
    end
end

local MIN_DIVE = 10

-- Notes the moments when you surface, leave a city or inn, land and take off.
local function trackMoments(flying)
    local now = GetTime()
    if ns.IsUnderwater() then
        divedAt = divedAt or now
    elseif divedAt then
        if now - divedAt >= MIN_DIVE then surfacedAt = now end
        divedAt = nil
    end
    local resting = ns.Read(IsResting)
    if wasResting and not resting then departedAt = now end
    if resting then makeCheese() end
    wasResting = resting
    if flying and not wasFlying then
        groundTime = landedAt and now - landedAt
    elseif wasFlying and not flying then
        landedAt = now
        ns.db.pets.gryphon.cargo = nil -- delivered
    end
    wasFlying = flying
end

-- What was collected for a quest or node is used up by it.
function ns.StartOver(key)
    if key == "owl" then
        ns.db.pets.owl.notes = nil
        ns.db.pets.owl.homework = nil
        helpers = {}
    elseif key == "mole" or key == "raven" then
        startedAt[key] = odometer
    end
end

-- Forever answers 0 when asked for the size of the quest log, which is 40.
local function questLogSize()
    local size = C_QuestLog and ns.Read(C_QuestLog.GetMaxNumQuestsCanAccept)
    return type(size) == "number" and size > 0 and size or 40
end

local function questsInLog()
    local get = C_QuestLog and C_QuestLog.GetNumQuestLogEntries or GetNumQuestLogEntries
    if not get then return 0 end
    local count = ns.Read(function() return (select(2, get())) end) -- the first number includes headers
    return type(count) == "number" and count or 0
end

function ns.TrackArea()
    local flying = ns.Read(UnitOnTaxi, "player")
    if not flying then newBelow = 0 end
    trackMoments(flying)
    local name = ns.Read(GetMinimapZoneText)
    if not name or name == "" or name == area then return end
    local now = GetTime()
    if area then
        leftArea[area] = now
        if not leftArea[name] or now - leftArea[name] > AREA_MEMORY then
            exploredAt = now
            for _, counts in pairs(spots) do counts[name] = nil end
            addNote()
            if flying then newBelow = newBelow + 1 end
        end
    end
    area = name
end

-- Rolls made today; starts over on a new day.
local function rollsToday(pet)
    local today = date("%Y-%m-%d")
    if pet.day ~= today then pet.day, pet.today = today, 0 end
    return pet.today
end

function ns.CountToday(pet)
    pet.today = rollsToday(pet) + 1
end

local function within(moment, seconds)
    return moment and GetTime() - moment <= seconds
end

-- Rolls already made in the current cycle of a wave or lucky skill, seen from
-- the roll that comes next (while rolling, that roll is already counted).
local function cycle(key, index)
    local total = ns.db.pets[key].total - (ns.rolling and 1 or 0)
    return total % stat(key, index, "every")
end

local function spotLeft(key, index)
    local made = area and spots[key] and spots[key][area] or 0
    return stat(key, index, "limit") - made
end

local function countPets(key, test)
    local count = 0
    for _, other in ipairs(ns.ORDER) do
        if other ~= key and test(other) then count = count + 1 end
    end
    return count
end

local TEMPORARY = {
    crowd = function(key, index)
        local secs = stat(key, index, "secs")
        local count = countPets(key, function(other) return streaks[other] and within(streaks[other].at, secs) end)
        return math.min(count, stat(key, index, "cap"))
    end,
    helpers = function(key, index)
        return math.min(countPets(key, function(other) return helpers[other] end), stat(key, index, "cap"))
    end,
    ridden = function(key, index)
        return math.min(math.floor(rollsToday(ns.db.pets[key]) / stat(key, index, "step")), stat(key, index, "cap"))
    end,
    travel = function(key, index) return math.min(1, traveled(key) / stat(key, index, "full")) end,
    zones = function(key, index)
        local visited = ns.db.pets[key].visited
        return math.min(visited and visited.zoneCount or 0, stat(key, index, "cap"))
    end,
    flyover = function(key, index) return math.min(newBelow, stat(key, index, "cap")) end,
    streak = function(key, index)
        local s = streaks[key]
        if not s or not within(s.at, stat(key, index, "gap")) then return 0 end
        return math.min(1, s.value / stat(key, index, "full"))
    end,
    group = function() return ns.Read(IsInGroup) end,
    solo = function() return not ns.Read(IsInGroup) end,
    underwater = function() return ns.IsUnderwater() end,
    indoors = function() return ns.Read(IsIndoors) end,
    resting = function() return ns.Read(IsResting) end,
    away = function() return not ns.Read(IsResting) end,
    moving = function() return (ns.Read(GetUnitSpeed, "player") or 0) > 0 end,
    surfaced = function(key, index) return within(surfacedAt, stat(key, index, "secs")) end,
    departed = function(key, index) return within(departedAt, stat(key, index, "secs")) end,
    spot = function(key, index) return spotLeft(key, index) > 0 end,
    connect = function(key, index)
        local secs = stat(key, index, "secs")
        if wasFlying then return groundTime and groundTime <= secs end
        return within(landedAt, secs)
    end,
    homework = function(key, index) return math.min(ns.db.pets[key].homework or 0, stat(key, index, "cap")) end,
    late = function(key, index) return rollsToday(ns.db.pets[key]) >= stat(key, index, "limit") end,
    rested = function() return rested > 0 end,
    alive = function(key, index) return math.min(1, (ns.db.pets[key].alive or 0) / stat(key, index, "full")) end,
    cargo = function(key, index) return math.min(ns.db.pets[key].cargo or 0, stat(key, index, "cap")) end,
    wave = function(key, index)
        return cycle(key, index) >= stat(key, index, "every") - stat(key, index, "len")
    end,
    notes = function(key, index) return math.min(ns.db.pets[key].notes or 0, stat(key, index, "cap")) end,
    quests = function() return math.min(1, questsInLog() / questLogSize()) end,
    recipes = function(key, index) return math.min(seenToday(ns.db.pets[key]), stat(key, index, "cap")) end,
    kinds = function(key, index) return math.min(seenToday(ns.db.pets[key]), stat(key, index, "cap")) end,
    supplies = function(key, index) return math.min(ns.db.pets[key].supplies or 0, stat(key, index, "cap")) end,
    firsttry = function() return firstTry end,
    feast = function() return feasting end,
    stash = function(key) return ns.db.pets[key].cheese ~= nil end,
    explore = function(key, index) return within(exploredAt, stat(key, index, "secs")) end,
    after = function(key, index)
        local other = streaks[ns.SKILLS[key][index].pet]
        return other and within(other.at, stat(key, index, "secs"))
    end,
}

-- How much of a temporary skill counts right now: 0 to 1, or a number of notes, pets... nil for other skills.
function ns.SkillActive(key, index)
    local check = TEMPORARY[ns.SKILLS[key][index].kind]
    if not check then return nil end
    local value = check(key, index)
    if type(value) == "number" then return value end
    return value and 1 or 0
end

-- After a skill reset a pet has less luck for as many rolls as its
-- level takes without luck (share 1). It costs about a quarter of a level.
ns.RELEARN_LUCK, ns.RELEARN_SHARE = -0.25, 1

-- The pet's luck at this moment, without lucky rolls.
function ns.Luck(key)
    local luck, active, combo = 0, 0, 0
    for index, skill in ipairs(ns.SKILLS[key]) do
        local rank = rankOf(key, index)
        if rank > 0 then
            if skill.kind == "always" or skill.kind == "endless" then
                luck = luck + rank * skill.per
            elseif skill.kind == "level" then
                luck = luck + rank * skill.per * math.floor(ns.db.pets[key].level / 10)
            elseif skill.kind == "combo" then
                combo = rank * skill.per
            elseif TEMPORARY[skill.kind] then
                local share = ns.SkillActive(key, index)
                if share > 0 then active = active + 1 end
                luck = luck + rank * perRank(key, index) * share
            end
        end
    end
    luck = luck + combo * active
    if ns.db.pets[key].relearn then luck = luck + ns.RELEARN_LUCK end
    if ns.FedLeft(key) then luck = luck + ns.TREAT_LUCK end
    if ns.HappyLeft(key) then luck = luck + ns.HAPPY_LUCK end
    return luck
end

local function clock(seconds)
    seconds = math.max(0, math.ceil(seconds))
    if seconds < 60 then return seconds .. "s" end
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function countText(key, i, count) return count .. "/" .. stat(key, i, "cap") end
local function percentText(_, _, share) return math.floor(share * 100) .. "%" end

-- Short text for a buff: time left, rolls left or how far it has built up.
local BUFF_TEXT = {
    streak = percentText,
    travel = percentText,
    crowd = countText,
    helpers = countText,
    ridden = countText,
    flyover = countText,
    notes = countText,
    zones = countText,
    recipes = countText,
    kinds = countText,
    supplies = countText,
    stash = function(key) return ns.db.pets[key].cheese end,
    quests = questsInLog,
    explore = function(key, i) return clock(stat(key, i, "secs") - (GetTime() - exploredAt)) end,
    after = function(key, i)
        return clock(stat(key, i, "secs") - (GetTime() - streaks[ns.SKILLS[key][i].pet].at))
    end,
    surfaced = function(key, i) return clock(stat(key, i, "secs") - (GetTime() - surfacedAt)) end,
    departed = function(key, i) return clock(stat(key, i, "secs") - (GetTime() - departedAt)) end,
    spot = spotLeft,
    connect = function(key, i) -- time left to take off
        return wasFlying and "" or clock(stat(key, i, "secs") - (GetTime() - landedAt))
    end,
    homework = countText,
    rested = function() return math.ceil(rested) end,
    alive = percentText,
    cargo = countText,
    wave = function(key, i) return stat(key, i, "every") - cycle(key, i) end,
}

-- Text for an active skill: "" when there is nothing to count.
function ns.ActiveText(key, index, share)
    local text = BUFF_TEXT[ns.SKILLS[key][index].kind]
    return text and tostring(text(key, index, share)) or ""
end

-- Learned skills to show at the companion: everything temporary that is active,
-- and countdowns to the next wave or lucky roll, or saved crumbs (active = false).
function ns.Buffs(key)
    local buffs = {}
    for index, skill in ipairs(ns.SKILLS[key]) do
        if rankOf(key, index) > 0 then
            local share = ns.SkillActive(key, index)
            if skill.kind == "lucky" then
                local left = stat(key, index, "every") - cycle(key, index)
                table.insert(buffs, { index = index, active = left == 1, text = left })
            elseif share and share > 0 then
                local text = BUFF_TEXT[skill.kind]
                table.insert(buffs, { index = index, active = true, text = text and text(key, index, share) or "" })
            elseif skill.kind == "wave" then
                local left = stat(key, index, "every") - stat(key, index, "len") - cycle(key, index)
                table.insert(buffs, { index = index, active = false, text = left })
            elseif skill.kind == "stash" and ns.db.pets[key].crumbs then
                table.insert(buffs, { index = index, active = false, text = ns.db.pets[key].crumbs })
            end
        end
    end
    return buffs
end

-- How many times as lucky the roll that was just counted is.
function ns.LuckyRoll(key)
    for index, skill in ipairs(ns.SKILLS[key]) do
        if skill.kind == "lucky" then
            local rank = rankOf(key, index)
            if rank > 0 and ns.db.pets[key].total % stat(key, index, "every") == 0 then return 1 + rank * skill.per end
        end
    end
    return 1
end

-- Chance that a roll turns the pet shiny.
function ns.ShinyChance(key)
    local bonus = 0
    for index, skill in ipairs(ns.SKILLS[key]) do
        if skill.kind == "shiny" then bonus = bonus + rankOf(key, index) * skill.per end
    end
    return (1 + bonus) / ns.PETS[key].shiny
end

---------------------------------------------------------------- points

function ns.SpentPoints(key)
    local spent = 0
    for index = 1, #ns.SKILLS[key] do spent = spent + rankOf(key, index) end
    return spent
end

function ns.FreePoints(key)
    return ns.PointsAt(ns.db.pets[key].level) + (testSkills and TEST_POINTS or 0) - ns.SpentPoints(key)
end

function ns.HasParent(key, index)
    local parents = ns.SKILLS[key][index].parents
    if #parents == 0 then return true end
    for _, parent in ipairs(parents) do
        if rankOf(key, parent) > 0 then return true end
    end
    return false
end

function ns.CanSpend(key, index)
    local skill = ns.SKILLS[key][index]
    return ns.FreePoints(key) > 0 and ns.SpentPoints(key) >= skill.points and ns.HasParent(key, index)
        and (not skill.ranks or rankOf(key, index) < skill.ranks)
end

function ns.SpendPoint(key, index)
    if not ns.CanSpend(key, index) then return false end
    ns.SkillsOf(key)[index] = rankOf(key, index) + 1
    return true
end

-- How many rolls a reset would cost right now, 0 when it is free.
function ns.ResetCost(key)
    if testSkills or not ns.db.pets[key].usedFreeReset then return 0 end
    return ns.RollShare(key, ns.RELEARN_SHARE)
end

function ns.ResetSkills(key)
    if ns.SpentPoints(key) == 0 then return end
    if testSkills then
        testSkills[key] = {}
        return
    end
    local pet, cost = ns.db.pets[key], ns.ResetCost(key)
    if cost > 0 then pet.relearn = math.max(pet.relearn or 0, cost) end
    pet.usedFreeReset = true
    pet.skills = {}
end

---------------------------------------------------------------- text

local function duration(seconds)
    if seconds < 120 then return seconds .. " seconds" end
    return ("%g minutes"):format(seconds / 60)
end

-- What a pet's rolls are called: "yards", "catches"...
local function unit(key)
    return ns.PETS[key].unit
end

local EXTEND_TEXT = {
    gap = function(name, by) return ("%s allows breaks that are %s longer."):format(name, duration(by)) end,
    full = function(name, by) return ("%s builds up %s faster."):format(name, duration(-by)) end,
    secs = function(name, by) return ("%s lasts %s longer."):format(name, duration(by)) end,
    limit = function(name, by, key) return ("%s lasts for %d more %s in each area."):format(name, by, unit(key)) end,
    cap = function(name, by) return ("%s can collect %d more."):format(name, by) end,
    len = function(name, by, key) return ("%s lasts %d %s longer."):format(name, by, by == 1 and "roll" or unit(key)) end,
    every = function(name, by, key) return ("%s comes %d %s sooner."):format(name, -by, by == -1 and "roll" or unit(key)) end,
}

local LUCK_TEXT = {
    always = function() return "at all times" end,
    endless = function() return "at all times. This skill has no last rank" end,
    level = function() return "for every 10 levels of this pet" end,
    group = function() return "while you are in a group" end,
    solo = function() return "while you are not in a group" end,
    underwater = function() return "while you are fully underwater" end,
    indoors = function() return "in caves and buildings" end,
    resting = function() return "in a city" end,
    away = function() return "outside of cities" end,
    moving = function() return "while you are moving" end,
    notes = function(key, i)
        return ("for every note. Entering an area you haven't been to in the last 30 minutes gives you one, up to %d. Your next quest uses them all"):format(stat(key, i, "cap"))
    end,
    quests = function() return ("- the more quests are in your log, the more luck. The full bonus needs %d"):format(questLogSize()) end,
    crowd = function(key, i)
        return ("for every other pet that was active in the last %s, up to %d"):format(duration(stat(key, i, "secs")), stat(key, i, "cap"))
    end,
    helpers = function(key, i) return ("for every other pet that was active since your last quest, up to %d"):format(stat(key, i, "cap")) end,
    ridden = function(key, i)
        return ("for every %d %s you ride today, up to %d times"):format(stat(key, i, "step"), unit(key), stat(key, i, "cap"))
    end,
    travel = function(key, i)
        return ("- the farther you travel on the ground between two %s, the more luck. The full bonus needs %d yards"):format(unit(key), stat(key, i, "full"))
    end,
    zones = function(key, i) return ("for every zone you visited today, up to %d"):format(stat(key, i, "cap")) end,
    flyover = function(key, i)
        return ("for every area you fly into that you haven't been to in the last 30 minutes, up to %d. Starts over with every flight"):format(stat(key, i, "cap"))
    end,
    recipes = function(key, i) return ("for every different item you crafted today, up to %d"):format(stat(key, i, "cap")) end,
    kinds = function(key, i) return ("for every different kind of enemy you looted today, up to %d"):format(stat(key, i, "cap")) end,
    firsttry = function() return "the first time you craft an item each day" end,
    supplies = function(key, i)
        return ("for every ore vein and herb you gathered since your last craft, up to %d. Your next craft uses them all"):format(stat(key, i, "cap"))
    end,
    feast = function() return "when you loot several enemies at once" end,
    stash = function(key, i)
        return ("from cheese. Every enemy you loot saves a crumb, up to %d. Resting in a city or inn turns them into cheese, and each piece makes one enemy luckier"):format(stat(key, i, "cap"))
    end,
    combo = function() return "for every other temporary skill that is active" end,
    surfaced = function(key, i)
        return ("for %s after a dive of at least %d seconds"):format(duration(stat(key, i, "secs")), MIN_DIVE)
    end,
    departed = function(key, i) return ("for %s after leaving a city or inn"):format(duration(stat(key, i, "secs"))) end,
    spot = function(key, i)
        return ("for your first %d %s in each area. An area counts as new again after 30 minutes away"):format(stat(key, i, "limit"), unit(key))
    end,
    connect = function(key, i)
        return ("during a flight that starts within %s of your last landing"):format(duration(stat(key, i, "secs")))
    end,
    homework = function(key, i)
        return ("for every fishing catch and gathered node since your last quest, up to %d. Your next quest uses them all"):format(stat(key, i, "cap"))
    end,
    late = function(key, i) return ("after your first %d %s each day"):format(stat(key, i, "limit"), unit(key)) end,
    rested = function(key, i)
        local skill = ns.SKILLS[key][i]
        return ("after a break. Every second you stand still on foot is enough for %d yards, up to %d"):format(skill.rate, stat(key, i, "limit"))
    end,
    alive = function(key, i) return ("- the longer you played without dying, the more luck. The full bonus needs %s"):format(duration(stat(key, i, "full"))) end,
    cargo = function(key, i)
        return ("for every quest, fishing catch and gathered node since your last flight, up to %d. Your next flight uses them all"):format(stat(key, i, "cap"))
    end,
    wave = function(key, i)
        return ("during the last %d of every %d %s"):format(stat(key, i, "len"), stat(key, i, "every"), unit(key))
    end,
    explore = function(key, i)
        return ("for %s after entering an area you haven't been to in the last 30 minutes"):format(duration(stat(key, i, "secs")))
    end,
    after = function(key, i)
        local skill = ns.SKILLS[key][i]
        return ("for %s after the %s was active"):format(duration(stat(key, i, "secs")), ns.PETS[skill.pet].name)
    end,
    streak = function(key, i)
        local full, gap = stat(key, i, "full"), stat(key, i, "gap")
        if ns.PETS[key].guess then -- movement
            return ("- builds up over %s without a break of more than %s"):format(duration(full), duration(gap))
        end
        return ("- builds up over %d %s, each within %s of the last"):format(full, unit(key), duration(gap))
    end,
}

function ns.SkillText(key, index, rank)
    local skill = ns.SKILLS[key][index]
    if skill.kind == "lucky" then
        return ("Every %dth roll is %d times as lucky."):format(stat(key, index, "every"), 1 + rank * skill.per)
    elseif skill.kind == "shiny" then
        local bonus = rank * skill.per
        return ("Every %s is %d%% more likely to turn this pet shiny."):format(
            ns.PETS[key].per, math.floor(bonus * 100 + 0.5))
    elseif skill.kind == "extend" then
        return EXTEND_TEXT[skill.field](ns.SKILLS[key][skill.target].name, rank * skill.per, key)
    elseif skill.kind == "boost" then
        return ("%s gives %d%% more luck."):format(ns.SKILLS[key][skill.target].name, math.floor(rank * skill.per * 100 + 0.5))
    end
    local bonus = ("%g%% luck "):format(math.floor(rank * perRank(key, index) * 1000 + 0.5) / 10)
    return ((skill.kind == "streak" or skill.kind == "quests" or skill.kind == "travel" or skill.kind == "alive") and "Up to +" or "+") .. bonus .. LUCK_TEXT[skill.kind](key, index) .. "."
end
