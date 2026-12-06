-- AnimeAdventure.lua
-- AutoFrame Adventure: single-file build for executors (Delta etc.)
-- Merges DungeonManager / CombatSystem / UnitSystem / ItemSystem / RewardManager /
-- SaveLoadSystem / MenuSystem / HudSystem / DungeonSelector / MainGame into one LocalScript.
--
-- Usage in Delta:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/USER/REPO/main/AnimeAdventure.lua"))()
--
-- Note: this is a self-contained idle/auto-battle simulation with its own UI.
-- It does not interact with any real game's remotes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local GUI_NAME = "AnimeAdventureUI"
local SAVE_FILE = "AnimeAdventure_save.json"
local STEP = 1 / 60              -- fixed 60 FPS combat step
local WAVES_PER_DUNGEON = 3
local UI_REFRESH = 0.1           -- seconds between UI refreshes

-- Re-running the script replaces the previous instance
local env = (getgenv and getgenv()) or _G
if env.AnimeAdventure and env.AnimeAdventure.Cleanup then
    pcall(env.AnimeAdventure.Cleanup)
end

---------------------------------------------------------------------------
-- Data (from DungeonManager.lua)
---------------------------------------------------------------------------
local DUNGEONS = {
    { id = 1, name = "Forest",   difficulty = "Easy",        levelRange = {1, 10},  enemies = {"Goblin", "Slime"},                mult = 1.0, interval = 0.5  },
    { id = 2, name = "Cave",     difficulty = "Easy-Medium", levelRange = {5, 20},  enemies = {"Dark Bat", "Rock Crab"},          mult = 1.2, interval = 0.4  },
    { id = 3, name = "Mountain", difficulty = "Medium",      levelRange = {10, 30}, enemies = {"Ice Golem", "Mountain Troll"},    mult = 1.5, interval = 0.35 },
    { id = 4, name = "Deep Sea", difficulty = "Medium-Hard", levelRange = {15, 35}, enemies = {"Kraken", "Coral Guardian"},       mult = 1.8, interval = 0.3  },
    { id = 5, name = "Storm",    difficulty = "Hard",        levelRange = {20, 40}, enemies = {"Lightning Drake", "Storm Giant"}, mult = 2.0, interval = 0.25 },
    { id = 6, name = "Last Realm", difficulty = "Expert",    levelRange = {30, 50}, enemies = {"Demon Lord", "Ancient Guardian"}, mult = 2.5, interval = 0.2  },
}

local RANDOM_ITEMS = {"Iron Sword", "Magic Ring", "Health Gem", "Power Shard", "Lucky Coin"}

---------------------------------------------------------------------------
-- Save / Load (SaveLoadSystem): uses executor file API when available
---------------------------------------------------------------------------
local canFile = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function defaultData()
    return {
        level = 1, xp = 0, maxHp = 100, atk = 25, def = 0,
        gold = 0, inventory = {}, wins = 0, fails = 0,
    }
end

local data = defaultData()

local function loadData()
    if not canFile then return end
    local ok, saved = pcall(function()
        if isfile(SAVE_FILE) then
            return HttpService:JSONDecode(readfile(SAVE_FILE))
        end
    end)
    if ok and type(saved) == "table" then
        for k, v in pairs(saved) do
            if data[k] ~= nil and type(data[k]) == type(v) then
                data[k] = v
            end
        end
    end
end

local function saveData()
    if not canFile then return end
    pcall(function()
        writefile(SAVE_FILE, HttpService:JSONEncode(data))
    end)
end

loadData()

---------------------------------------------------------------------------
-- Runtime state
---------------------------------------------------------------------------
local run = {
    farming = false,
    auto = true,          -- auto skills
    random = true,        -- random or sequential dungeon order
    selected = { [1] = true },
    goal = 100,
    cycles = 0,
    seqIndex = 0,

    dungeon = nil,
    wave = 0,
    enemyName = "-",
    enemyHp = 0,
    enemyMaxHp = 0,

    hp = data.maxHp,
    combo = 0,
    comboTimer = 0,
    attackTimer = 0,
    acc = 0,

    -- order matters: first ready damage skill is used per attack
    skills = {
        { name = "Heal",     cd = 8,  left = 0, heal = 0.3 },
        { name = "Ultimate", cd = 12, left = 0, mult = 8 },
        { name = "Special",  cd = 5,  left = 0, mult = 3 },
    },
}

local logLines = {}
local onLog -- set by UI

local function log(msg)
    table.insert(logLines, 1, os.date("%H:%M:%S ") .. msg)
    if #logLines > 14 then table.remove(logLines) end
    if onLog then onLog() end
end

---------------------------------------------------------------------------
-- Unit / items
---------------------------------------------------------------------------
local function xpNeeded()
    return data.level * 100
end

local function addItem(id, qty)
    if qty <= 0 then return end
    data.inventory[id] = (data.inventory[id] or 0) + qty
end

local function gainXp(amount)
    data.xp = data.xp + amount
    while data.xp >= xpNeeded() do
        data.xp = data.xp - xpNeeded()
        data.level = data.level + 1
        data.maxHp = math.floor(data.maxHp * 1.1)
        data.atk = math.floor(data.atk * 1.1 + 1)
        data.def = data.def + 1
        run.hp = data.maxHp
        log("LEVEL UP! Lv " .. data.level)
    end
end

local function useXpPotion()
    local n = data.inventory["XP_Potion"] or 0
    if n <= 0 then
        log("No XP_Potion")
        return
    end
    data.inventory["XP_Potion"] = n - 1
    gainXp(100)
    log("Used XP_Potion (+100 XP)")
    saveData()
end

---------------------------------------------------------------------------
-- Dungeon / combat loop
---------------------------------------------------------------------------
local stopFarming -- forward

local function selectedList()
    local list = {}
    for i = 1, #DUNGEONS do
        if run.selected[i] then table.insert(list, i) end
    end
    return list
end

local function pickDungeon()
    local list = selectedList()
    if #list == 0 then return nil end
    if run.random then
        return DUNGEONS[list[math.random(1, #list)]]
    end
    run.seqIndex = run.seqIndex % #list + 1
    return DUNGEONS[list[run.seqIndex]]
end

local function spawnEnemy()
    local d = run.dungeon
    run.enemyMaxHp = d.levelRange[2] * 100 * d.mult
    run.enemyHp = run.enemyMaxHp
    run.enemyName = d.enemies[math.random(1, #d.enemies)]
end

local function startCycle()
    run.dungeon = pickDungeon()
    if not run.dungeon then
        log("Select at least 1 dungeon")
        stopFarming()
        return
    end
    run.wave = 1
    run.attackTimer = 0
    run.hp = data.maxHp
    spawnEnemy()
    log("Enter D" .. run.dungeon.id .. " " .. run.dungeon.name)
end

local function finishCycle(win)
    local d = run.dungeon
    run.cycles = run.cycles + 1

    if win then
        -- RewardManager:GenerateRewards
        data.wins = data.wins + 1
        local gold = math.floor(d.levelRange[2] * 5 * d.mult)
        local pots = math.floor(d.levelRange[2] / 10)
        data.gold = data.gold + gold
        addItem("XP_Potion", pots)
        local extra = ""
        if math.random() > 0.5 then
            local item = RANDOM_ITEMS[math.random(1, #RANDOM_ITEMS)]
            addItem(item, 1)
            extra = ", +" .. item
        end
        log(string.format("Clear D%d: +%d Gold, +%d XP_Potion%s", d.id, gold, pots, extra))
    else
        data.fails = data.fails + 1
        log("Defeated in D" .. d.id)
    end

    saveData()

    if run.cycles >= run.goal then
        log("Goal reached: " .. run.cycles .. "/" .. run.goal)
        stopFarming()
    else
        startCycle()
    end
end

local function enemyKilled()
    -- DungeonManager:EnemyDefeated, now actually granted
    local d = run.dungeon
    local xp = math.floor(run.enemyMaxHp * 0.1 * d.mult)
    local gold = math.floor(run.enemyMaxHp * 0.05 * d.mult)
    data.gold = data.gold + gold
    gainXp(xp)

    if run.wave >= WAVES_PER_DUNGEON then
        finishCycle(true)
    else
        run.wave = run.wave + 1
        spawnEnemy()
    end
end

local function combatStep(dt)
    for _, s in ipairs(run.skills) do
        if s.left > 0 then s.left = math.max(0, s.left - dt) end
    end
    if run.comboTimer > 0 then
        run.comboTimer = run.comboTimer - dt
        if run.comboTimer <= 0 then run.combo = 0 end
    end

    if not run.farming or not run.dungeon then return end

    local d = run.dungeon
    run.attackTimer = run.attackTimer + dt
    if run.attackTimer < d.interval then return end
    run.attackTimer = run.attackTimer - d.interval

    -- player attack
    local dmg = data.atk * (1 + math.min(run.combo, 50) * 0.02)
    if run.auto then
        for _, s in ipairs(run.skills) do
            if s.left <= 0 then
                if s.heal then
                    if run.hp < data.maxHp * 0.5 then
                        run.hp = math.min(data.maxHp, run.hp + data.maxHp * s.heal)
                        s.left = s.cd
                    end
                else
                    dmg = dmg * s.mult
                    s.left = s.cd
                    break
                end
            end
        end
    end

    run.combo = run.combo + 1
    run.comboTimer = 2
    run.enemyHp = run.enemyHp - dmg
    if run.enemyHp <= 0 then
        enemyKilled()
        return
    end

    -- enemy attack
    local enemyDmg = math.max(1, d.levelRange[1] * 1.5 * d.mult - data.def)
    run.hp = run.hp - enemyDmg
    if run.hp <= 0 then
        run.combo = 0
        finishCycle(false)
    end
end

local function startFarming()
    if #selectedList() == 0 then
        log("Select at least 1 dungeon")
        return
    end
    run.cycles = 0
    run.farming = true
    log("Farming started, goal " .. run.goal)
    startCycle()
end

stopFarming = function()
    if run.farming then log("Farming stopped") end
    run.farming = false
    run.dungeon = nil
    run.enemyName = "-"
    run.hp = data.maxHp
    saveData()
end

---------------------------------------------------------------------------
-- UI (MenuSystem + HudSystem + DungeonSelector)
---------------------------------------------------------------------------
local connections = {}
local screen

local C = {
    bg     = Color3.fromRGB(20, 20, 40),
    panel  = Color3.fromRGB(30, 30, 60),
    btn    = Color3.fromRGB(60, 60, 100),
    on     = Color3.fromRGB(0, 150, 120),
    off    = Color3.fromRGB(60, 60, 100),
    danger = Color3.fromRGB(170, 50, 50),
    accent = Color3.fromRGB(0, 255, 255),
    text   = Color3.fromRGB(255, 255, 255),
    dim    = Color3.fromRGB(170, 170, 210),
}

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    make("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o)
end

local function button(parent, text, pos, size, color)
    local b = make("TextButton", {
        Position = pos, Size = size,
        BackgroundColor3 = color or C.btn, BorderSizePixel = 0,
        Text = text, TextColor3 = C.text, TextSize = 13,
        Font = Enum.Font.GothamBold, AutoButtonColor = true,
    }, parent)
    corner(b)
    return b
end

local function label(parent, text, pos, size, textSize, color)
    return make("TextLabel", {
        Position = pos, Size = size, BackgroundTransparency = 1,
        Text = text, TextColor3 = color or C.text, TextSize = textSize or 12,
        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
    }, parent)
end

local function bar(parent, y, color)
    local bg = make("Frame", {
        Position = UDim2.new(0, 8, 0, y), Size = UDim2.new(1, -16, 0, 14),
        BackgroundColor3 = Color3.fromRGB(45, 45, 70), BorderSizePixel = 0,
    }, parent)
    corner(bg, 4)
    local fill = make("Frame", {
        Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = color, BorderSizePixel = 0,
    }, bg)
    corner(fill, 4)
    local txt = make("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
        TextColor3 = C.text, TextSize = 11, Font = Enum.Font.GothamBold,
    }, bg)
    return fill, txt
end

local function getGuiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then
        local test = Instance.new("ScreenGui")
        local canUse = pcall(function() test.Parent = core end)
        test:Destroy()
        if canUse then return core end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(handle, target)
    local dragging, startInput, startPos = false, nil, nil
    table.insert(connections, handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startInput = input.Position
            startPos = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    table.insert(connections, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - startInput
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

local parentGui = getGuiParent()
local old = parentGui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

screen = make("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100,
}, parentGui)

local W, H = 380, 350
local main = make("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0, W, 0, H), BackgroundColor3 = C.bg, BorderSizePixel = 0,
    ClipsDescendants = true,
}, screen)
corner(main, 10)

-- title bar
local titleBar = make("Frame", {
    Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.panel, BorderSizePixel = 0,
}, main)
corner(titleBar, 10)
make("TextLabel", {
    Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -90, 1, 0),
    BackgroundTransparency = 1, Text = "AutoFrame Adventure  |  DELTA EDITION",
    TextColor3 = C.accent, TextSize = 14, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)
local minBtn = button(titleBar, "-", UDim2.new(1, -66, 0, 4), UDim2.new(0, 28, 0, 24))
local closeBtn = button(titleBar, "X", UDim2.new(1, -34, 0, 4), UDim2.new(0, 28, 0, 24), C.danger)
makeDraggable(titleBar, main)

local body = make("Frame", {
    Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 1, -32),
    BackgroundTransparency = 1,
}, main)

-- HUD panel
local hud = make("Frame", {
    Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 0, 84),
    BackgroundColor3 = C.panel, BorderSizePixel = 0,
}, body)
corner(hud, 8)
local hudTop = label(hud, "", UDim2.new(0, 8, 0, 4), UDim2.new(1, -16, 0, 16), 12, C.text)
local enemyFill, enemyText = bar(hud, 22, Color3.fromRGB(200, 60, 60))
local hpFill, hpText = bar(hud, 40, Color3.fromRGB(60, 190, 90))
local xpFill, xpText = bar(hud, 58, Color3.fromRGB(80, 120, 230))

-- tabs
local tabRow = make("Frame", {
    Position = UDim2.new(0, 6, 0, 96), Size = UDim2.new(1, -12, 0, 26),
    BackgroundTransparency = 1,
}, body)
local content = make("Frame", {
    Position = UDim2.new(0, 6, 0, 126), Size = UDim2.new(1, -12, 1, -132),
    BackgroundColor3 = C.panel, BorderSizePixel = 0,
}, body)
corner(content, 8)

local pages, tabButtons = {}, {}
local function showPage(name)
    for n, p in pairs(pages) do p.Visible = (n == name) end
    for n, b in pairs(tabButtons) do b.BackgroundColor3 = (n == name) and C.on or C.off end
end

local tabNames = {"Farm", "Stats", "Log"}
for i, n in ipairs(tabNames) do
    local w = 1 / #tabNames
    local b = button(tabRow, n, UDim2.new(w * (i - 1), 2, 0, 0), UDim2.new(w, -4, 1, 0))
    tabButtons[n] = b
    pages[n] = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, content)
    table.insert(connections, b.Activated:Connect(function() showPage(n) end))
end

-- Farm page
local farm = pages.Farm
local dungeonButtons = {}
for i, d in ipairs(DUNGEONS) do
    local col = (i - 1) % 3
    local row = math.floor((i - 1) / 3)
    local b = button(farm, "D" .. d.id .. " " .. d.name,
        UDim2.new(col / 3, 6, 0, 6 + row * 34), UDim2.new(1 / 3, -12, 0, 30))
    b.TextSize = 12
    dungeonButtons[i] = b
    table.insert(connections, b.Activated:Connect(function()
        run.selected[i] = not run.selected[i] or nil
    end))
end

label(farm, "Goal", UDim2.new(0, 8, 0, 82), UDim2.new(0, 40, 0, 26), 12, C.dim).TextYAlignment = Enum.TextYAlignment.Center
local goalBox = make("TextBox", {
    Position = UDim2.new(0, 44, 0, 82), Size = UDim2.new(1 / 3, -48, 0, 26),
    BackgroundColor3 = C.bg, BorderSizePixel = 0, Text = tostring(run.goal),
    TextColor3 = C.text, TextSize = 13, Font = Enum.Font.GothamBold,
    ClearTextOnFocus = false,
}, farm)
corner(goalBox)
table.insert(connections, goalBox.FocusLost:Connect(function()
    local n = tonumber(goalBox.Text)
    if n and n >= 1 then run.goal = math.floor(n) end
    goalBox.Text = tostring(run.goal)
end))

local modeBtn = button(farm, "", UDim2.new(1 / 3, 6, 0, 82), UDim2.new(1 / 3, -12, 0, 26))
local autoBtn = button(farm, "", UDim2.new(2 / 3, 6, 0, 82), UDim2.new(1 / 3, -12, 0, 26))
table.insert(connections, modeBtn.Activated:Connect(function() run.random = not run.random end))
table.insert(connections, autoBtn.Activated:Connect(function() run.auto = not run.auto end))

local startBtn = button(farm, "", UDim2.new(0, 6, 0, 116), UDim2.new(1, -12, 0, 36))
startBtn.TextSize = 15
table.insert(connections, startBtn.Activated:Connect(function()
    if run.farming then stopFarming() else startFarming() end
end))

label(farm, canFile and ("Save: " .. SAVE_FILE) or "Save: memory only (executor has no writefile)",
    UDim2.new(0, 8, 0, 158), UDim2.new(1, -16, 0, 30), 11, C.dim)

-- Stats page
local stats = pages.Stats
local statsText = label(stats, "", UDim2.new(0, 8, 0, 6), UDim2.new(1, -16, 1, -44), 12)
local potionBtn = button(stats, "Use XP_Potion", UDim2.new(0, 6, 1, -34), UDim2.new(0.5, -9, 0, 28))
local saveBtn = button(stats, "Save now", UDim2.new(0.5, 3, 1, -34), UDim2.new(0.5, -9, 0, 28))
table.insert(connections, potionBtn.Activated:Connect(useXpPotion))
table.insert(connections, saveBtn.Activated:Connect(function()
    saveData()
    log(canFile and "Saved" or "Saved (memory only)")
end))

-- Log page
local logText = label(pages.Log, "", UDim2.new(0, 8, 0, 6), UDim2.new(1, -16, 1, -12), 11)
onLog = function()
    logText.Text = table.concat(logLines, "\n")
end

-- minimize / close
local minimized = false
table.insert(connections, minBtn.Activated:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    main.Size = minimized and UDim2.new(0, W, 0, 32) or UDim2.new(0, W, 0, H)
    minBtn.Text = minimized and "+" or "-"
end))

local function cleanup()
    run.farming = false
    saveData()
    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    connections = {}
    if screen then screen:Destroy() end
    screen = nil
end
table.insert(connections, closeBtn.Activated:Connect(cleanup))

---------------------------------------------------------------------------
-- UI refresh
---------------------------------------------------------------------------
local function fmt(n)
    return tostring(math.floor(n + 0.5))
end

local function setBar(fill, txt, value, max, text)
    local r = (max > 0) and math.clamp(value / max, 0, 1) or 0
    fill.Size = UDim2.new(r, 0, 1, 0)
    txt.Text = text
end

local function refreshUI()
    if not screen then return end
    local d = run.dungeon
    if d then
        hudTop.Text = string.format("D%d %s  Wave %d/%d  Combo %d  |  %d/%d",
            d.id, d.name, run.wave, WAVES_PER_DUNGEON, run.combo, run.cycles, run.goal)
        setBar(enemyFill, enemyText, run.enemyHp, run.enemyMaxHp,
            run.enemyName .. "  " .. fmt(math.max(0, run.enemyHp)) .. "/" .. fmt(run.enemyMaxHp))
    else
        hudTop.Text = string.format("Idle  |  Lv %d  Gold %d  |  Wins %d  Fails %d",
            data.level, data.gold, data.wins, data.fails)
        setBar(enemyFill, enemyText, 0, 1, "No enemy")
    end
    setBar(hpFill, hpText, run.hp, data.maxHp,
        "HP " .. fmt(math.max(0, run.hp)) .. "/" .. fmt(data.maxHp))
    setBar(xpFill, xpText, data.xp, xpNeeded(),
        "Lv " .. data.level .. "  XP " .. fmt(data.xp) .. "/" .. fmt(xpNeeded()))

    for i, b in ipairs(dungeonButtons) do
        b.BackgroundColor3 = run.selected[i] and C.on or C.off
    end
    modeBtn.Text = run.random and "Order: Random" or "Order: Sequence"
    autoBtn.Text = run.auto and "Auto Skill: ON" or "Auto Skill: OFF"
    autoBtn.BackgroundColor3 = run.auto and C.on or C.off
    startBtn.Text = run.farming and "STOP FARMING" or "START FARMING"
    startBtn.BackgroundColor3 = run.farming and C.danger or C.on

    if pages.Stats.Visible then
        local inv = {}
        for id, q in pairs(data.inventory) do
            if q > 0 then table.insert(inv, "  " .. id .. " x" .. q) end
        end
        table.sort(inv)
        local skillLines = {}
        for _, s in ipairs(run.skills) do
            table.insert(skillLines, string.format("%s %s", s.name,
                s.left > 0 and string.format("(%.1fs)", s.left) or "(ready)"))
        end
        statsText.Text = string.format(
            "Level %d   ATK %d   DEF %d   Max HP %d\nGold %d   Wins %d   Fails %d\nSkills: %s\n\nInventory:\n%s",
            data.level, data.atk, data.def, data.maxHp, data.gold, data.wins, data.fails,
            table.concat(skillLines, ", "),
            (#inv > 0) and table.concat(inv, "\n") or "  (empty)")
    end
end

---------------------------------------------------------------------------
-- Main loop (AutoFrameRunner): fixed-step 60 FPS driven by Heartbeat
---------------------------------------------------------------------------
local uiTimer = 0
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
    run.acc = run.acc + math.min(dt, 0.25)
    while run.acc >= STEP do
        run.acc = run.acc - STEP
        combatStep(STEP)
    end
    uiTimer = uiTimer + dt
    if uiTimer >= UI_REFRESH then
        uiTimer = 0
        refreshUI()
    end
end))

env.AnimeAdventure = { Cleanup = cleanup, Data = data, Run = run }

showPage("Farm")
log("Loaded. Lv " .. data.level .. (canFile and " (save file found/created)" or " (memory save)"))
refreshUI()
