-- MainGame.lua
-- Central orchestration layer - connects all systems together

local Players = game:GetService("Players")

-- Import all systems
local AutoFrameRunner = require(script.Parent.AutoFrameRunner)
local DungeonManager = require(script.Parent.DungeonManager)
local DungeonSelector = require(script.Parent.DungeonSelector)
local UnitSystem = require(script.Parent.UnitSystem)
local CombatSystem = require(script.Parent.CombatSystem)
local ItemSystem = require(script.Parent.ItemSystem)
local SaveLoadSystem = require(script.Parent.SaveLoadSystem)
local MenuSystem = require(script.Parent.MenuSystem)
local RewardManager = require(script.Parent.RewardManager)
local HudSystem = require(script.Parent.HudSystem)

-- Global state
local GameState = {
    isRunning = false,
    player = nil,
    hud = nil,
    menu = nil,
    autoFrameRunner = nil,
    dungeonSelector = nil,
    rewardManager = nil,
    unitSystem = nil,
    frameCount = 0,
    comboCount = 0,
    isAuto = false,
    selectedDungeons = {},
    currentDungeonIndex = 1,
    isFarming = false,
    farmingCount = 0,
    farmingGoal = 0,
    farmingSelected = false,
}

-- --- Farming Loop Functions ---

function GameState:SetFarmingMode(dungeonIndices, goalCount)
    if #dungeonIndices == 0 then
        print("❌ No dungeons selected for farming")
        return
    end

    GameState.selectedDungeons = dungeonIndices
    GameState.farmingGoal = goalCount
    GameState.farmingSelected = true
    GameState.currentDungeonIndex = 1
    GameState.farmingCount = 0

    print("🌾 Farming mode activated! Dungeons: " .. table.concat(dungeonIndices, ", "))
end

function GameState:GetCurrentDungeonIndex()
    return GameState.currentDungeonIndex
end

function GameState:GetNextDungeonIndex()
    local indices = GameState.selectedDungeons
    if #indices == 0 then return 1 end

    local nextIndex = GameState.currentDungeonIndex
    if nextIndex > #indices then
        nextIndex = 1
    end

    GameState.currentDungeonIndex = nextIndex
    return nextIndex
end

function GameState:CompleteFarmingCycle(dungeonIndex)
    GameState.farmingCount = GameState.farmingCount + 1
    print("📊 Farming cycle completed. Cycle: " .. GameState.farmingCount .. "/" .. GameState.farmingGoal)

    if GameState.farmingCount >= GameState.farmingGoal then
        print("✅ Farming goal reached! Total cycles: " .. GameState.farmingCount)
        GameState.isFarming = false
    end
end

-- --- Dungeon Selector UI Functions ---

function GameState:OpenDungeonSelectorUI()
    if not GameState.menu then return end

    -- Create dungeon selection UI
    local selectorScreenGui = Instance.new("ScreenGui")
    selectorScreenGui.Name = "DungeonSelectorUI"
    selectorScreenGui.ResetOnSpawn = false
    selectorScreenGui.ZIndex = 102
    selectorScreenGui.Parent = GameState.player:WaitForChild("PlayerGui")

    local selectorTitle = Instance.new("TextLabel")
    selectorTitle.Size = UDim2.new(0, 300, 0, 40)
    selectorTitle.Position = UDim2.new(0, 50, 0, 20)
    selectorTitle.BackgroundTransparency = 1
    selectorTitle.Text = "🏰 Dungeon Selector"
    selectorTitle.TextSize = 20
    selectorTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    selectorTitle.Font = "GothamBold"
    selectorTitle.Parent = selectorScreenGui

    local selectorClose = Instance.new("TextButton")
    selectorClose.Size = UDim2.new(0, 30, 0, 30)
    selectorClose.Position = UDim2.new(1, -20, 0, 10)
    selectorClose.BackgroundTransparency = 1
    selectorClose.Text = "✕"
    selectorClose.TextSize = 16
    selectorClose.TextColor3 = Color3.fromRGB(200, 200, 200)
    selectorClose.Font = "Gotham"
    selectorClose.Parent = selectorScreenGui

    selectorClose.MouseButton1Click:Connect(function()
        selectorScreenGui:Destroy()
    end)

    local selectorContent = Instance.new("Frame")
    selectorContent.Size = UDim2.new(0, 400, 0, 350)
    selectorContent.Position = UDim2.new(0, 50, 0, 60)
    selectorContent.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
    selectorContent.BorderSizePixel = 0
    selectorContent.Parent = selectorScreenGui

    local selectorDesc = Instance.new("TextLabel")
    selectorDesc.Size = UDim2.new(0, 400, 0, 30)
    selectorDesc.BackgroundTransparency = 1
    selectorDesc.Text = "Select dungeons to farm:"
    selectorDesc.TextSize = 14
    selectorDesc.TextColor3 = Color3.fromRGB(200, 200, 255)
    selectorDesc.Font = "Gotham"
    selectorDesc.Parent = selectorContent

    local selectorList = Instance.new("Frame")
    selectorList.Size = UDim2.new(0, 400, 0, 280)
    selectorList.Position = UDim2.new(0, 0, 0, 40)
    selectorList.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
    selectorList.BorderSizePixel = 0
    selectorList.Parent = selectorContent

    local selectedCountLabel = Instance.new("TextLabel")
    selectedCountLabel.Size = UDim2.new(0, 400, 0, 30)
    selectedCountLabel.Position = UDim2.new(0, 0, 0, 300)
    selectedCountLabel.BackgroundTransparency = 1
    selectedCountLabel.Text = "Selected: " .. #GameState.selectedDungeons .. "/6"
    selectedCountLabel.TextSize = 12
    selectedCountLabel.TextColor3 = Color3.fromRGB(255, 150, 0)
    selectedCountLabel.Font = "Gotham"
    selectedCountLabel.Parent = selectorContent

    -- Create dungeon buttons
    for i = 1, 6 do
        local button = Instance.new("TextButton")
        button.Size = UDim2.new(0, 400, 0, 40)
        button.Position = UDim2.new(0, 0, 0, 20 + (i - 1) * 42)
        button.BackgroundColor3 = Color3.fromRGB(50, 50, 80)
        button.Text = string.format("Dungeon %d", i)
        button.TextSize = 14
        button.TextColor3 = Color3.fromRGB(255, 255, 255)
        button.Font = "GothamBold"
        button.Parent = selectorList

        -- Add hover effect
        local buttonBg = button.BackgroundColor3
        local buttonText = button.TextColor3

        button.MouseEnter:Connect(function()
            button.BackgroundColor3 = Color3.fromRGB(80, 80, 120)
            button.TextColor3 = Color3.fromRGB(255, 255, 200)
        end)

        button.MouseLeave:Connect(function()
            button.BackgroundColor3 = buttonBg
            button.TextColor3 = buttonText
        end)

        button.MouseButton1Click:Connect(function()
            if GameState.selectedDungeons[i] then
                table.remove(GameState.selectedDungeons, i)
            else
                table.insert(GameState.selectedDungeons, i)
            end
            selectedCountLabel.Text = "Selected: " .. #GameState.selectedDungeons .. "/6"
        end)
    end

    local selectorInfo = Instance.new("TextLabel")
    selectorInfo.Size = UDim2.new(0, 400, 0, 40)
    selectorInfo.Position = UDim2.new(0, 0, 0, 340)
    selectorInfo.BackgroundTransparency = 1
    selectorInfo.Text = "Note: Multiple selections will randomize dungeon order"
    selectorInfo.TextSize = 12
    selectorInfo.TextColor3 = Color3.fromRGB(150, 150, 200)
    selectorInfo.Font = "Gotham"
    selectorInfo.Parent = selectorContent

    GameState.dungeonSelectorUI = selectorScreenGui
end

function GameState:CloseDungeonSelectorUI()
    if GameState.dungeonSelectorUI then
        GameState.dungeonSelectorUI:Destroy()
        GameState.dungeonSelectorUI = nil
    end
end

-- --- Game Flow Functions ---

function GameState:StartFarmingLoop()
    if #GameState.selectedDungeons == 0 then
        print("❌ No dungeons selected. Please select dungeons first.")
        return
    end

    GameState.isFarming = true
    print("🔄 Starting farming loop...")

    -- Wait for combat loop to be ready, then start farming
    AutoFrameRunner:OnFrame(function(deltaTime)
        if GameState.isFarming and GameState.isRunning then
            self:ProcessFarmingCycle(deltaTime)
        end
    end)
end

function GameState:ProcessFarmingCycle(deltaTime)
    if not GameState.isFarming then return end

    local cycleStart = os.time()

    -- Get current dungeon index
    local dungeonIndex = GameState:GetCurrentDungeonIndex()
    print("🌍 Starting farming cycle #" .. GameState.farmingCount .. " - Dungeon " .. dungeonIndex)

    -- Process combat for this dungeon
    local success = CombatSystem:ProcessDungeon(dungeonIndex, deltaTime)

    if success then
        -- Dungeon completed successfully
        print("✅ Dungeon " .. dungeonIndex .. " completed successfully!")

        -- Mark rewards as collected
        GameState.rewardManager:MarkCollected(dungeonIndex)

        -- Process reward claim
        local rewards = GameState.rewardManager:ClaimRewards(dungeonIndex)
        if rewards then
            print("🎁 Reward: " .. #rewards .. " items received")
        end

        GameState:CompleteFarmingCycle(dungeonIndex)

        -- Show progress
        print("📊 Progress: Cycle " .. GameState.farmingCount .. "/" .. GameState.farmingGoal)
    else
        -- Dungeon failed
        print("⚠️ Dungeon " .. dungeonIndex .. " failed. Retrying...")
        -- Optionally skip this cycle
    end

    -- Small delay between cycles
    local cycleDuration = os.time() - cycleStart
    local delay = math.max(0, 2 - cycleDuration)
    if delay > 0 then
        -- In real implementation, would use RunService:Pump() or wait
        -- For now, just note it
    end
end

function GameState:StopFarmingLoop()
    GameState.isFarming = false
    print("⏹️ Farming loop stopped")
end

function GameState:GetSelectedDungeons()
    return GameState.selectedDungeons
end

-- --- Init functions ---

function GameState:Initialize()
    -- Initialize dungeon manager
    DungeonManager:Initialize()

    -- Initialize unit system
    local player = GameState.player
    if player then
        local character = player:WaitForChild("Character") or player
        UnitSystem:SetCharacter(character)
    end

    -- Select random dungeons by default
    GameState.dungeonSelector:SelectRandomDungeons(3)
end

-- --- Main ---

function OnPlayerAdded(player)
    if player == Players.LocalPlayer then
        print("🎮 Local player joined!")
        GameState.player = player

        -- Initialize systems
        GameState.autoFrameRunner = AutoFrameRunner()
        GameState.dungeonSelector = DungeonSelector()
        GameState.rewardManager = RewardManager()
        GameState.hud = HudSystem()
        GameState.menu = MenuSystem()
        GameState.unitSystem = UnitSystem()

        -- Initialize dungeon manager
        GameState:Initialize()

        -- Start HUD
        GameState.hud:Initialize(player)

        -- Start combat loop
        CombatSystem:StartLoop()

        -- Start main loop
        AutoFrameRunner:Start()

        -- Update HUD
        GameState.hud:UpdateStats(GameState)
    end
end

function OnPlayerAdded(player)
    if player == Players.LocalPlayer then
        print("🎮 Local player joined!")
        GameState.player = player

        -- Initialize systems
        GameState.autoFrameRunner = AutoFrameRunner()
        GameState.dungeonSelector = DungeonSelector()
        GameState.rewardManager = RewardManager()
        GameState.hud = HudSystem()
        GameState.menu = MenuSystem()
        GameState.unitSystem = UnitSystem()

        -- Initialize dungeon manager
        GameState:Initialize()

        -- Start HUD
        GameState.hud:Initialize(player)

        -- Start combat loop
        CombatSystem:StartLoop()

        -- Start main loop
        AutoFrameRunner:Start()

        -- Update HUD
        GameState.hud:UpdateStats(GameState)
    end
end

function OnPlayerRemoved(player)
    if player == Players.LocalPlayer then
        print("👋 Local player left!")
        AutoFrameRunner:Stop()
        GameState.player = nil
    end
end

function StartGame()
    GameState.isRunning = true
    print("▶️ Game started!")

    local player = Players.LocalPlayer
    local character = player:WaitForChild("Character") or player
    UnitSystem:SetCharacter(character)

    -- Start frame runner
    AutoFrameRunner:Start()
end

function StopGame()
    GameState.isRunning = false
    AutoFrameRunner:Stop()
    SaveLoadSystem:Save("AutoSave", GameState)
    print("⏹️ Game stopped and saved!")
end

function ToggleAutoMode()
    GameState.isAuto = not GameState.isAuto
    print(GameState.isAuto and "▶️ Auto mode ON" or "⏸️ Auto mode OFF")
end

function OnFrame(deltaTime)
    if not GameState.isRunning then return end

    GameState.frameCount = GameState.frameCount + 1

    -- Run combat loop
    CombatSystem:OnFrame(deltaTime)

    -- Update HUD
    GameState.hud:UpdateStats(GameState)

    -- Handle farming
    if GameState.isFarming then
        -- Check if farming goal is reached
        if GameState.farmingCount >= GameState.farmingGoal then
            print("✅ Farming goal reached!")
            GameState.isFarming = false
        end
    end

    -- Auto actions
    if GameState.isAuto then
        AutoFrameRunner:OnAutoFrame(deltaTime)
    end

    -- Periodic reward check
    if math.random(0, 1) == 0 and GameState.rewardManager:CanCollect() then
        local dungeonIndex = DungeonManager:GetCurrentDungeon()
        if dungeonIndex then
            local rewards = GameState.rewardManager:ClaimRewards(dungeonIndex)
            if rewards then
                -- Notify player
                print("🎁 Rewards collected!")
            end
        end
    end

    -- --- Auto Unit Selection & Skill Usage ---
    if GameState.isAuto and GameState.player and GameState.units[1] then
        -- Auto-select unit if no active unit
        if not GameState.player:HasActiveUnit() then
            local unit = GameState.units[1]
            if unit and unit.status == "active" then
                GameState.player:SelectUnit(1)
                GameState.player:ActivateUnit(unit)
            end
        end

        -- Use skills automatically based on frame
        local unit = GameState.player:GetCurrentDungeon()
        if unit and GameState.player.units[1] then
            -- Use skills with cooldown check
            if math.random(0, 9) == 0 and GameState.player.units[1].skills["AttackBoost"] then
                GameState.player:UseSkill("AttackBoost", nil)
            elseif math.random(0, 19) == 0 and GameState.player.units[1].skills["Heal"] then
                GameState.player:UseSkill("Heal", nil)
            elseif math.random(0, 5) == 0 and GameState.player.units[1].skills["FireBall"] then
                GameState.player:UseSkill("FireBall", nil)
            end
        end
    end

    -- --- Achievements & Daily Bonuses ---
    -- Track achievements
    if math.random(0, 99) == 0 then
        local achievement = GameState:CheckAchievement("First Dungeon")
        if achievement then
            print("🏆 Achievement unlocked: " .. achievement.name)
        end
    end

    -- Daily bonus (simulate once per 86400 frames = ~24 hours)
    if GameState.dailyBonusFrame < 86400 then
        GameState.dailyBonusFrame = GameState.dailyBonusFrame + 1
        if GameState.dailyBonusFrame == 86400 then
            local bonus = GameState.rewardManager:GenerateDailyBonus()
            print("☀️ Daily Bonus: + " .. bonus .. " XP")
            GameState.dailyBonusFrame = 0
        end
    end
end

function AutoFrameRunner:SetOnFrame(callback)
    GameState.autoFrameRunner:SetOnFrame(callback)
end

function AutoFrameRunner:OnAutoFrame(deltaTime)
    if not GameState.isAuto then return end

    -- Auto attack
    CombatSystem:AutoAttack()

    -- Update combo
    GameState.comboCount = GameState.comboCount + 1
    if GameState.comboCount > 99 then
        GameState.comboCount = 0
    end
    GameState.hud:UpdateCombo(GameState.comboCount)
end

-- Export functions
return {
    StartGame = StartGame,
    StopGame = StopGame,
    ToggleAutoMode = ToggleAutoMode,
    OnFrame = OnFrame,
    GetState = function() return GameState end,
    SetState = function(tbl) GameState = tbl end,
    SetFarmingMode = GameState.SetFarmingMode,
    GetCurrentDungeonIndex = GameState.GetCurrentDungeonIndex,
    GetNextDungeonIndex = GameState.GetNextDungeonIndex,
    CompleteFarmingCycle = GameState.CompleteFarmingCycle,
    StartFarmingLoop = GameState.StartFarmingLoop,
    StopFarmingLoop = GameState.StopFarmingLoop,
    GetSelectedDungeons = GameState.GetSelectedDungeons,
    OpenDungeonSelectorUI = GameState.OpenDungeonSelectorUI,
    CloseDungeonSelectorUI = GameState.CloseDungeonSelectorUI,
    Initialize = GameState.Initialize,
}
