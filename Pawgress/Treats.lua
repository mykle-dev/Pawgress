-- Treats: every roll has a small chance to find one, and a fed pet has more luck for a while.
local _, ns = ...

ns.TREAT_LUCK = 1 -- +100%

-- The icon of the hunter spell Feed Pet.
local getIcon = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
local found, icon = pcall(getIcon, 6991)
ns.TREAT_ICON = found and icon or "Interface\\Icons\\Ability_Hunter_BeastTraining"

-- find: one roll in this many finds a treat, about one per hour of normal play.
-- lasts: rolls with more luck, about ten minutes of the pet's action.
local TREATS = {
    boar    = { find = 20000, lasts = 4000 },
    turtle  = { find = 12000, lasts = 3000 },
    horse   = { find = 30000, lasts = 6000 },
    wolf    = { find = 25000, lasts = 5000 },
    crab    = { find = 100,   lasts = 25 },
    mole    = { find = 50,    lasts = 10 },
    gryphon = { find = 80000, lasts = 15000 },
    owl     = { find = 20,    lasts = 3 },
    raven   = { find = 100,   lasts = 15 },
    frog    = { find = 3000,  lasts = 500 },
    rat     = { find = 400,   lasts = 30 },
    whelp   = { find = 60,    lasts = 15 },
}

local test -- treat test: treats that are never saved and don't change real rolls

function ns.ToggleTreatTest()
    test = not test and { treats = 10, fed = {} } or nil
    return test ~= nil
end

function ns.Treats()
    return test and test.treats or ns.db.treats
end

function ns.TreatLasts(key)
    return TREATS[key].lasts
end

-- One roll in this many finds a treat.
function ns.TreatOdds(key)
    return TREATS[key].find
end

-- Rolls with more luck that are left, nil when the pet hasn't been fed.
function ns.FedLeft(key)
    if test and not ns.rolling then return test.fed[key] end
    return ns.db.pets[key].fed
end

-- Another treat makes the luck last longer, not bigger.
function ns.Feed(key)
    if ns.Treats() < 1 then return false end
    local lasts = TREATS[key].lasts
    if test then
        test.treats = test.treats - 1
        test.fed[key] = (test.fed[key] or 0) + lasts
    else
        local pet = ns.db.pets[key]
        ns.db.treats = ns.db.treats - 1
        pet.fed = (pet.fed or 0) + lasts
        ns.DiaryTreat(key)
    end
    return true
end

local function countDown(left)
    return left and left > 1 and left - 1 or nil
end

-- Called for every roll, after its chance is known.
function ns.TreatRoll(key)
    local pet = ns.db.pets[key]
    pet.fed = countDown(pet.fed)
    if test then test.fed[key] = countDown(test.fed[key]) end
    if ns.Hit(1 / TREATS[key].find) then
        ns.db.treats = ns.db.treats + 1
        if ns.OnTreat then ns.OnTreat(key) end
    end
end
