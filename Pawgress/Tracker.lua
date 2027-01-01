-- Works out how you are moving and how far you went.
local _, ns = ...

local TICK = 0.1
local MAX_SPEED = 40 -- yards/s; anything faster is a teleport
local MAX_FLIGHT_SPEED = 100

-- Calls a game function. nil if it is missing or its answer is hidden from
-- addons ("secret" values, e.g. your speed in combat): those can't be used in math.
local function read(fn, ...)
    if not fn then return nil end
    local a, b, c, d = fn(...)
    if issecretvalue and (issecretvalue(a) or issecretvalue(b) or issecretvalue(c) or issecretvalue(d)) then
        return nil
    end
    return a, b, c, d
end
ns.Read = read

local swamAt

local function currentPet()
    if read(UnitOnTaxi, "player") then return "gryphon" end
    if read(UnitInVehicle, "player") then return nil end
    if read(UnitIsGhost, "player") then return "wolf" end
    if read(UnitIsDeadOrGhost, "player") then return nil end
    if read(IsSwimming) or read(IsSubmerged) then
        swamAt = GetTime()
        return "turtle"
    end
    if read(IsMounted) then return "horse" end
    -- Jumping out of the water: the game says you don't swim until you splash back in.
    if swamAt then
        local out = GetTime() - swamAt
        if out < 0.3 or (out < 3 and read(IsFalling)) then return "turtle" end
        swamAt = nil
    end
    return "boar"
end

local lastX, lastY, lastMap
local lastSpeed = {}

function ns.Track(dt)
    local key = currentPet()
    local speed = read(GetUnitSpeed, "player")
    local x, y, _, map = read(UnitPosition, "player") -- nil inside instances
    local oldX, oldY, oldMap = lastX, lastY, lastMap
    lastX, lastY, lastMap = x, y, map

    if key then ns.TrackLife(key, math.min(dt, 2)) end

    if key == "gryphon" then
        -- Your own speed may read as 0 on a flight, so only the position counts.
        ns.ShowGuest(key, 1)
        if dt > 2 then return nil, false end
        local yards = 0
        if not x then
            yards = ns.PETS[key].guess * dt
        elseif oldX and map == oldMap then
            yards = math.sqrt((x - oldX) ^ 2 + (y - oldY) ^ 2)
            if yards > MAX_FLIGHT_SPEED * dt + 3 then yards = 0 end
        end
        ns.Streak(key, dt)
        ns.AddRolls(key, yards)
        return nil, false
    end

    local moving
    if speed then moving = speed > 0 else moving = read(IsPlayerMoving) and true or false end
    if key == "boar" and not moving then ns.Rest(math.min(dt, 2)) end
    if not key or not moving or dt > 2 then return key, false end
    if speed then lastSpeed[key] = speed end

    local yards
    if x and oldX and map == oldMap then
        -- Real distance, so running into a wall earns nothing.
        yards = math.sqrt((x - oldX) ^ 2 + (y - oldY) ^ 2)
        if yards > MAX_SPEED * dt + 3 then return key, true end
        if speed then yards = math.min(yards, speed * dt * 1.5) end -- ignore a ship's own movement
    elseif not x then
        yards = (speed or lastSpeed[key] or ns.PETS[key].guess) * dt
    else
        return key, true -- first position after a loading screen
    end
    ns.Streak(key, dt)
    ns.Travel(yards)
    ns.AddRolls(key, yards)
    if key == "boar" then ns.UseRest(yards) end
    return key, true
end

local elapsed = 0
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    ns.LoadDB()
    ns.InitUI()
    ns.InitActivities()
    frame:SetScript("OnUpdate", function(_, dt)
        ns.TrackJumps()
        elapsed = elapsed + dt
        if elapsed < TICK then return end
        local step = elapsed
        elapsed = 0
        ns.TrackArea()
        ns.TrackPlace()
        local key, moving = ns.Track(step)
        ns.UpdateUI(key, moving, step)
    end)
end)
