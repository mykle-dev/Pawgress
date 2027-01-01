-- The companion reacts: it hops when you pet it, and celebrates new levels.
local _, ns = ...

local HEART = "Interface\\AddOns\\Pawgress\\Heart"
local STAR = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
local FACING = 0.6     -- how the pet normally stands
local HOP_HEIGHT = 0.15
local PATIENCE = 1     -- seconds to wait until the pet that leveled is out

-- secs: how long, hops, spins, and how many pictures rise.
local KINDS = {
    pet   = { secs = 0.9, hops = 2, spins = 0, picture = HEART, count = 3 },
    level = { secs = 1.6, hops = 3, spins = 1, picture = STAR,  count = 5 },
    rank  = { secs = 2.6, hops = 5, spins = 2, picture = STAR,  count = 12 },
}

local companion, shown, resetView
local driver, effect
local pictures = {}

local function stop()
    if not effect then return end
    effect = nil
    for _, p in ipairs(pictures) do p:Hide() end
    companion.model:SetFacing(FACING)
    resetView(companion.model)
    driver:Hide()
end

local function start()
    local kind = effect.kind
    effect.time = 0
    for i = 1, kind.count do
        local p = pictures[i] or driver:CreateTexture(nil, "OVERLAY")
        pictures[i] = p
        p:SetTexture(kind.picture)
        local size = 14 + math.random() * 10
        p:SetSize(size, size)
        p.x = (i - 0.5) / kind.count * 110 - 55 + math.random() * 12 - 6
        p.delay = math.random() * 0.35 -- share of the time
        p.rise = 45 + math.random() * 35
    end
end

local function step(_, dt)
    if not effect.time then
        effect.waited = (effect.waited or 0) + dt
        if shown() == effect.key then start() elseif effect.waited > PATIENCE then stop() end
        return
    end
    local kind = effect.kind
    effect.time = effect.time + dt
    local share = effect.time / kind.secs
    if share >= 1 or shown() ~= effect.key then return stop() end

    local m = companion.model
    local view = ns.ViewOf(effect.key)
    local hop = math.abs(math.sin(math.pi * kind.hops * share)) * HOP_HEIGHT * (1 - share * 0.5)
    if m.SetPosition then m:SetPosition(0, view[3], view[2] + hop) end
    m:SetFacing(FACING + 2 * math.pi * kind.spins * share)
    for i = 1, kind.count do
        local p = pictures[i]
        local own = (share - p.delay) / (1 - 0.35)
        p:SetShown(own > 0 and own < 1)
        if own > 0 and own < 1 then
            p:ClearAllPoints()
            p:SetPoint("CENTER", companion, "TOP", p.x, -90 + p.rise * own)
            p:SetAlpha(1 - own ^ 2)
        end
    end
end

-- key: only this pet reacts; the reaction waits a moment until it is out.
function ns.React(name, key)
    if not companion:IsVisible() then return end
    if name == "pet" and effect and effect.kind ~= KINDS.pet then return end -- don't cut a celebration short
    stop()
    effect = { kind = KINDS[name], key = key }
    driver:Show()
end

ns.HAPPY_LUCK = 0.05
ns.HAPPY_SECS = 60
ns.HAPPY_AGAIN = 600 -- seconds from one bonus to the next, so that nobody has to click all the time
ns.HAPPY_ICON = 6013777 -- a red heart from the game (delves-scenario-heart-icon)

-- Seconds since petting last gave luck. It is saved, so a /reload doesn't bring the bonus back.
local function sinceHappy(key)
    local at = ns.db.pets[key].happyAt
    local secs = at and time() - at
    return secs and secs >= 0 and secs or nil -- nil as well when the clock was set back
end

-- Seconds of luck that are left, nil without.
function ns.HappyLeft(key)
    local secs = sinceHappy(key)
    return secs and secs < ns.HAPPY_SECS and ns.HAPPY_SECS - secs or nil
end

-- Seconds until petting gives luck again, nil when it does now.
function ns.HappyAgain(key)
    local secs = sinceHappy(key)
    return secs and secs < ns.HAPPY_AGAIN and ns.HAPPY_AGAIN - secs or nil
end

local CLICKS, CLICK_SECS = 50, 60 -- for a secret milestone
local clicks, clickedPet = {}, nil

local function countClick(key)
    if clickedPet ~= key then clicks, clickedPet = {}, key end
    table.insert(clicks, GetTime())
    if #clicks > CLICKS then table.remove(clicks, 1) end
    if #clicks == CLICKS and clicks[CLICKS] - clicks[1] <= CLICK_SECS then ns.FoundSecret("space") end
end

function ns.PetCompanion(key)
    countClick(key)
    local pet = ns.db.pets[key]
    pet.petted = (pet.petted or 0) + 1
    if not ns.HappyAgain(key) then
        pet.happyAt = time()
        pet.happyTimes = (pet.happyTimes or 0) + 1 -- for the milestone, so that fast clicking doesn't help
    end
    ns.React("pet", key)
end

-- getShown: the pet that is out. view: puts a model back in its place.
function ns.InitReactions(frame, getShown, view)
    companion, shown, resetView = frame, getShown, view
    driver = CreateFrame("Frame", nil, frame)
    driver:SetAllPoints()
    driver:SetFrameLevel(frame.model:GetFrameLevel() + 4)
    driver:SetScript("OnUpdate", step)
    driver:SetScript("OnHide", stop)
    driver:Hide()
end
