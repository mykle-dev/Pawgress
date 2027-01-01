-- Fishing, gathering, looting, crafting, quests and diving.
local _, ns = ...

local GATHER_WINDOW = 3   -- seconds between the gathering cast and its loot
local NODE_MEMORY = 120   -- seconds in which the same node can't count twice
local GATHER_SPELLS = { 2575, 2366 } -- Mining, Herbalism

local gatherNames = {}
local gatheredAt
local lootCounted = false
local nodes = {}

-- One roll for the pet, which also comes out for a moment.
local function activity(key)
    ns.AddRolls(key, 1)
    ns.Streak(key, 1)
    ns.StartOver(key)
    ns.CountActivity(key)
    ns.ShowGuest(key, 8)
end

local function spellName(id)
    local get = C_Spell and C_Spell.GetSpellName or GetSpellInfo
    local name = ns.Read(get, id)
    return type(name) == "string" and name or nil
end

local function onCast(unit, _, spellID)
    if issecretvalue and (issecretvalue(unit) or issecretvalue(spellID)) then return end
    if unit ~= "player" or not spellID then return end
    local name = spellName(spellID)
    if name and gatherNames[name] then gatheredAt = GetTime() end
end

local function onLoot()
    if lootCounted then return end -- LOOT_READY and LOOT_OPENED both fire
    if (ns.Read(GetNumLootItems) or 0) < 1 then return end
    local now = GetTime()
    if ns.Read(IsFishingLoot) then
        lootCounted = true
        activity("crab")
    elseif gatheredAt and now - gatheredAt <= GATHER_WINDOW then
        lootCounted = true
        gatheredAt = nil
        -- Closing and reopening a half-looted node must not count again.
        local guid = ns.Read(GetLootSourceInfo, 1)
        if guid then
            if nodes[guid] and now - nodes[guid] < NODE_MEMORY then return end
            nodes[guid] = now
        end
        activity("mole")
        ns.AddSupply()
    end
end

local function plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

-- The Rat: every enemy counts once, however often you open its loot or skin it.
local RAT_BREAK = 300 -- seconds before it comes out again
local LOOT_MEMORY = 500
local looted, lootOrder, ratAt = {}, {}, nil

local function onEnemyLoot()
    local slots = ns.Read(GetNumLootItems) or 0
    if slots < 1 or ns.Read(IsFishingLoot) then return end
    local new = {}
    for slot = 1, slots do
        local found = { pcall(GetLootSourceInfo, slot) } -- ok, enemy, amount, enemy, amount...
        for i = 2, found[1] and #found or 0, 2 do
            local guid = plain(found[i])
            if type(guid) == "string" and guid:match("^Creature%-") and not looted[guid] then
                looted[guid] = true
                table.insert(new, guid)
                table.insert(lootOrder, guid)
                if #lootOrder > LOOT_MEMORY then looted[table.remove(lootOrder, 1)] = nil end
            end
        end
    end
    for _, guid in ipairs(new) do
        ns.LootRoll(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"), #new > 1)
        ns.Streak("rat", 1)
    end
    local now = GetTime()
    if #new > 0 and (not ratAt or now - ratAt >= RAT_BREAK) then
        ratAt = now
        ns.ShowGuest("rat", 6)
    end
end

-- The Whelp: one roll per craft, even if it makes several items. Enchanting gear makes none.
local function onCraft(data)
    if type(data) ~= "table" or plain(data.isEnchant) then return end
    ns.CraftRoll(plain(data.itemID))
    ns.Streak("whelp", 1)
    ns.ShowGuest("whelp", 8)
end

-- The Raven: every place counts once a day, for all characters together. On a
-- flight it counts too, but the Gryphon stays out. Where a new player starts is
-- not a discovery: it is noted without a roll. The name may still change right after the login.
local SETTLE = 5 -- seconds
local settled

function ns.TrackPlace()
    local place = ns.Read(GetMinimapZoneText)
    if type(place) ~= "string" or place == "" then return end
    local pet, today = ns.db.pets.raven, date("%Y-%m-%d")
    local visited = pet.visited
    if not visited and pet.total == 0 then settled = GetTime() + SETTLE end
    if not visited or visited.day ~= today then
        visited = { day = today, places = {}, zones = {}, zoneCount = 0 }
        pet.visited = visited
    end
    if visited.places[place] then return end
    visited.places[place] = true
    local zone = ns.Read(GetRealZoneText)
    if type(zone) == "string" and zone ~= "" and not visited.zones[zone] then
        visited.zones[zone] = true
        visited.zoneCount = visited.zoneCount + 1
    end
    if settled and GetTime() < settled then return end
    settled = nil
    ns.AddRolls("raven", 1)
    ns.Streak("raven", 1)
    ns.StartOver("raven")
    ns.ShowGuest("raven", 8)
end

-- The Frog: a jump counts when the jump key was pressed and you left the ground
-- right after. Pressing it in the air or in water does nothing, and neither does a fall.
local JUMP_WINDOW = 0.5 -- seconds between the key and leaving the ground
local HOP_GAP = 3       -- longest break between jumps in a row
local keyKnown = false  -- without the key every start of a fall counts
local pressedAt, hoppedAt
local wasFalling = false
local hops = 0

local function onJumpKey()
    if wasFalling or ns.Read(IsSwimming) or ns.Read(IsSubmerged) then return end
    pressedAt = GetTime()
end

local function onJump()
    local now = GetTime()
    hops = hoppedAt and now - hoppedAt <= HOP_GAP and hops + 1 or 1
    hoppedAt = now
    ns.AddRolls("frog", 1)
    ns.Streak("frog", 1)
    ns.CountSpot("frog")
    if hops >= 3 then ns.ShowGuest("frog", 3) end -- a single jump doesn't bring it out
end

-- Called every frame: some jumps follow right after a landing.
function ns.TrackJumps()
    local falling = ns.Read(IsFalling) and true or false
    if falling and not wasFalling and not ns.Read(UnitOnTaxi, "player") then
        if not keyKnown or pressedAt and GetTime() - pressedAt <= JUMP_WINDOW then onJump() end
        pressedAt = nil
    end
    wasFalling = falling
end

-- The breath bar runs down only while your head is under water. IsSubmerged
-- can't be used for this: it is also true at the surface.
local losingBreath = false

local function onBreath(timer, scale)
    if issecretvalue and (issecretvalue(timer) or issecretvalue(scale)) then return end
    if timer == "BREATH" then losingBreath = type(scale) == "number" and scale < 0 end
end

function ns.IsUnderwater()
    return losingBreath and (ns.Read(IsSwimming) or ns.Read(IsSubmerged)) and true or false
end

function ns.InitActivities()
    keyKnown = JumpOrAscendStart and pcall(hooksecurefunc, "JumpOrAscendStart", onJumpKey) or false
    -- After a /reload under water the bar is already there.
    for i = 1, GetMirrorTimerInfo and 3 or 0 do
        local timer, _, _, scale = GetMirrorTimerInfo(i)
        onBreath(timer, scale)
    end
    for _, id in ipairs(GATHER_SPELLS) do
        local name = spellName(id)
        if name then gatherNames[name] = true end
    end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    frame:RegisterEvent("LOOT_READY")
    frame:RegisterEvent("LOOT_OPENED")
    frame:RegisterEvent("LOOT_CLOSED")
    frame:RegisterEvent("QUEST_TURNED_IN")
    pcall(frame.RegisterEvent, frame, "TRADE_SKILL_ITEM_CRAFTED_RESULT")
    frame:RegisterEvent("MIRROR_TIMER_START")
    frame:RegisterEvent("MIRROR_TIMER_STOP")
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            onCast(...)
        elseif event == "LOOT_CLOSED" then
            lootCounted = false
        elseif event == "TRADE_SKILL_ITEM_CRAFTED_RESULT" then
            onCraft(...)
        elseif event == "QUEST_TURNED_IN" then
            activity("owl")
        elseif event == "MIRROR_TIMER_START" then
            local timer, _, _, scale = ...
            onBreath(timer, scale)
        elseif event == "MIRROR_TIMER_STOP" then
            onBreath(..., nil)
        else
            onLoot()
            onEnemyLoot()
        end
    end)
end
