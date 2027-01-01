-- The "How it works" page.
local _, ns = ...

local WIDTH = 910

local SECTIONS = {
    { "What is Pawgress?",
      "Little companions that level up from what you do anyway: walking, swimming, riding, flying, fishing, " ..
      "gathering, looting, crafting, questing, exploring and jumping. They are just for fun and don't make your character stronger." },
    { "How do pets level up?",
      "Every pet has its own action. Each time you do it, the game rolls the dice once, and with some luck the pet " ..
      "gains a level. Every level makes the next one harder. There is no limit and no bad luck protection." },
    "pets",
    { "What does the bar show?",
      "How likely it was to have leveled by now. At 50% you are right on track. At 90% you are unlucky: nine out of " ..
      "ten players would already have the level. It never reaches 100%, because luck owes you nothing." },
    { "What is luck?",
      "Luck makes every roll better. With +20% luck, a chance of 1 in 600 becomes 1 in 500, so the next level comes " ..
      "about 17% sooner on average. It never guarantees anything, and the odds you see already include it.\n\n" ..
      "Luck comes from talents, treats and petting, and all of it is added up: +10% and +20% make +30%. The companion shows the luck " ..
      "your pet has right now. It changes as talents start and stop.\n\n" ..
      "Some talents make every 50th or 100th roll, for example, many times as lucky. That one roll has a far " ..
      "better chance, but still no guarantee." },
    { "Talents",
      "Every second level gives a skill point, so a tree is full at about level 100. Click a pet to open its skill tree. Talents only help the pet they " ..
      "belong to. The first reset of every pet is free. After that, a reset costs " ..
      ("%d%% luck for as many rolls as its level takes without luck. " ..
      "A red icon under the companion counts them down.\n\n"):format(ns.RELEARN_LUCK * -100) ..
      "To learn a talent you need a point in one that is connected to it from above. Lower rows also need more " ..
      "points in the whole tree. One talent at the bottom of every tree has no limit, so points are never wasted.\n\n" ..
      "Some talents always work. Others need something from you, such as diving, exploring or not stopping. Those " ..
      "show up as icons under the companion: bright ones are active, grey ones count down to their next start. " ..
      "Point at an icon to see what it does." },
    { "Treats",
      "Every roll of any pet also has a small chance to find a treat, a bit more than one per hour of normal play. Click the " ..
      ("treat on the companion or on a pet's picture to feed it: +%d%% luck for its next yards, catches, quests and so on. It only counts "):format(ns.TREAT_LUCK * 100) ..
      "down while you do what the pet levels up from. More treats make it last longer, but don't add more luck." },
    { "Ranks",
      "Pets earn a new frame with their level: bronze at level 25, silver at 50, gold at 75 and a shimmering diamond " ..
      "frame at 100. Levels go on after that. Ranks are only for looks." },
    { "Shiny pets",
      "Every roll also has a tiny extra chance to turn the pet shiny, whether it levels up or not. The table above " ..
      "shows the odds. They are the same at every level, and luck doesn't change them. Every tree has a talent that " ..
      "improves them by up to 50%. A pet can turn shiny as often as you like.\n\n" ..
      ("One in %d times it turns prismatic instead, and its glow runs through all colors. Point at a pet to see how "):format(ns.PRISMATIC) ..
      "likely it was to happen by now." },
    { "Cursed pets",
      "If a level takes so long that the bar reaches 99.5%, the pet comes out of it cursed, with a purple glow and a " ..
      "skull. It is a trophy for bad luck and doesn't change any odds." },
    { "Choosing a skin",
      "Click a pet and use the buttons on its picture to switch between the skins it has earned. A new skin is put on " ..
      "right away. Skins are only for looks and don't make pets luckier." },
    { "Good to know",
      "Running into a wall, standing on a ship or being teleported doesn't count. In dungeons the game hides your " ..
      "position, so distance is worked out from your speed. All your characters share the same pets.\n\n" ..
      "The Raven counts every place whose name shows at the minimap, once a day. Places you fly over count too. The Frog counts " ..
      "real jumps: pressing the key in the air or in water does nothing, and neither does falling.\n\n" ..
      "The Rat counts every enemy you loot once, and only comes out now and then. The Whelp counts every craft once, even " ..
      "if it makes several items. Enchanting gear doesn't count." },
    { "The diary",
      "Every pet keeps its own diary: its luckiest and unluckiest level, its best day and its special moments, such as " ..
      "new ranks, skins and curses. The luckiest level is the one where the bar was the lowest. The diagram compares your " ..
      "luck with the average player, and the paw shows all pets together." },
    { "Milestones",
      "Goals for all pets together, such as getting every pet to Bronze or visiting 500 places. Each one unlocks a title or a " ..
      "background for this window. They are only for looks and don't make pets luckier. Some are secret until you find them." },
    { "Controls",
      "Click the paw at the minimap or right-click the companion to open this window. Drag either of them to move it. " ..
      "Click the companion to pet it: " ..
      ("+%d%% luck for %d seconds, at most once every %d minutes for each pet. To name a pet, open its skill tree and click its name."):format(ns.HAPPY_LUCK * 100, ns.HAPPY_SECS, ns.HAPPY_AGAIN / 60) .. "\n\n" ..
      "|cffffd100/paw|r  open this window\n" ..
      "|cffffd100/paw info|r  open this page\n" ..
      "|cffffd100/paw welcome|r  show the welcome window again\n" ..
      "|cffffd100/paw diary|r  open the diary\n" ..
      "|cffffd100/paw feed|r  feed a treat to the pet that is out\n" ..
      "|cffffd100/paw name Fluffy|r  name the pet that is out, without a name to undo it\n" ..
      "|cffffd100/paw milestones|r  open the milestones\n" ..
      "|cffffd100/paw options|r  open the options\n" ..
      "|cffffd100/paw companion|r  show or hide the companion\n" ..
      "|cffffd100/paw lock|r  lock or unlock its position\n" ..
      "|cffffd100/paw scale 1.5|r  change its size (0.5 to 3)\n" ..
      "|cffffd100/paw reset|r  reset its position and size\n" ..
      "|cffffd100/paw sound|r  turn sounds on or off" },
}

-- The welcome window, shown once to new players.
local WELCOME = {
    { "Interface\\Icons\\Ability_Hunter_Pet_Boar", "They level up from what you do",
      "Twelve pets each watch one thing, such as walking, looting, fishing or jumping. Every time, there is a small chance for a level." },
    { "Interface\\AddOns\\Pawgress\\Heart", "One of them keeps you company",
      "Click it to pet it and drag it where you like. The others drop by when it's their turn." },
    { "Interface\\Icons\\INV_Misc_Book_09", "Teach them skills",
      "Every second level gives a skill point. Click a pet in the overview to open its skill tree." },
    { "Interface\\AddOns\\Pawgress\\Paw", "Find them any time",
      "Click the paw at the minimap, right-click your companion or type |cffffd100/paw|r." },
}
local WELCOME_W, WELCOME_ROW = 440, 64
local welcome

local function createWelcome()
    local w = CreateFrame("Frame", "PawgressWelcome", UIParent, "ButtonFrameTemplate")
    welcome = w
    w:Hide()
    w:SetSize(WELCOME_W, 64 + 14 + WELCOME_ROW * #WELCOME + 42)
    w:SetPoint("CENTER", 0, 60)
    w:SetFrameStrata("HIGH")
    w:SetToplevel(true)
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:EnableMouse(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)
    tinsert(UISpecialFrames, "PawgressWelcome") -- Escape closes it
    ButtonFrameTemplate_HideButtonBar(w)
    w:SetTitle("Welcome to Pawgress")
    if w.SetPortraitToAsset then w:SetPortraitToAsset("Interface\\AddOns\\Pawgress\\Paw") end

    local body = CreateFrame("Frame", nil, w) -- above the template's own pictures
    body:SetAllPoints()
    body:SetFrameLevel(w:GetFrameLevel() + 5)
    local function text(font, x, y, width, words)
        local t = body:CreateFontString(nil, "ARTWORK", font)
        t:SetPoint("TOPLEFT", x, y)
        t:SetWidth(width)
        t:SetJustifyH("LEFT")
        t:SetSpacing(2)
        t:SetText(words)
    end
    text("GameFontNormal", 72, -37, WELCOME_W - 90, "Little pets for everything you do. Just play, they do the rest.")
    for i, row in ipairs(WELCOME) do
        local y = -78 - (i - 1) * WELCOME_ROW
        local icon = body:CreateTexture(nil, "ARTWORK")
        icon:SetSize(40, 40)
        icon:SetPoint("TOPLEFT", 20, y)
        icon:SetTexture(row[1])
        text("GameFontNormal", 74, y, WELCOME_W - 98, row[2])
        text("GameFontHighlightSmall", 74, y - 17, WELCOME_W - 98, row[3])
    end

    local function button(x, words, tab)
        local b = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
        b:SetSize(150, 26)
        b:SetPoint("BOTTOM", x, 14)
        b:SetText(words)
        b:SetScript("OnClick", function()
            w:Hide()
            ns.OpenTab(tab)
        end)
        return b
    end
    w.pets = button(-82, "Show my pets", 1)
    w.more = button(82, "How it works", 4)
end

function ns.ShowWelcome()
    if not welcome then createWelcome() end
    welcome:Show()
end

function ns.CreateInfo(parent, comma)
    local scroll = CreateFrame("ScrollFrame", "PawgressInfoScroll", parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -10)
    scroll:SetPoint("BOTTOMRIGHT", -30, 8)
    local page = CreateFrame("Frame", nil, scroll)
    page:SetSize(WIDTH, 10)
    scroll:SetScrollChild(page)

    local texts = {}
    local function text(font, words, gap)
        local t = page:CreateFontString(nil, "ARTWORK", font)
        t:SetWidth(WIDTH)
        t:SetJustifyH("LEFT")
        t:SetSpacing(3)
        t:SetText(words)
        table.insert(texts, { region = t, gap = gap })
    end

    local function petTable()
        local list = CreateFrame("Frame", nil, page)
        list:SetSize(WIDTH, 26 * #ns.ORDER + 20)
        local function cell(font, x, rowY, words)
            local c = list:CreateFontString(nil, "ARTWORK", font)
            c:SetPoint("TOPLEFT", x, rowY)
            c:SetText(words)
        end
        cell("GameFontDisableSmall", 30, 0, "Pet")
        cell("GameFontDisableSmall", 170, 0, "Levels up from")
        cell("GameFontDisableSmall", 400, 0, "First level")
        cell("GameFontDisableSmall", 540, 0, "Every level after")
        cell("GameFontDisableSmall", 720, 0, "Shiny")
        for i, key in ipairs(ns.ORDER) do
            local info, rowY = ns.PETS[key], -20 - (i - 1) * 26
            local icon = list:CreateTexture(nil, "ARTWORK")
            icon:SetSize(22, 22)
            icon:SetPoint("TOPLEFT", 0, rowY + 4)
            icon:SetTexture(info.icon)
            cell("GameFontNormal", 30, rowY, info.name)
            cell("GameFontHighlight", 170, rowY, "1 roll per " .. info.per)
            cell("GameFontHighlight", 400, rowY, "1 in " .. (info.base < 100 and info.base or comma(info.base)))
            cell("GameFontHighlight", 540, rowY, ("%d%% harder"):format(math.floor((info.growth - 1) * 100 + 0.5)))
            cell("GameFontHighlight", 720, rowY, "1 in " .. comma(info.shiny))
        end
        table.insert(texts, { region = list, gap = 12, height = 26 * #ns.ORDER + 20 })
    end

    for _, section in ipairs(SECTIONS) do
        if section == "pets" then
            petTable()
        else
            text("GameFontNormalLarge", section[1], 16)
            text("GameFontHighlight", section[2], 6)
        end
    end

    -- Text heights are only known once the page is on screen.
    scroll:HookScript("OnShow", function()
        local y = 0
        for i, entry in ipairs(texts) do
            y = y + (i > 1 and entry.gap or 0)
            entry.region:ClearAllPoints()
            entry.region:SetPoint("TOPLEFT", 0, -y)
            y = y + (entry.height or entry.region:GetStringHeight())
        end
        page:SetHeight(y + 10)
    end)
    scroll:Hide()
    return scroll
end
