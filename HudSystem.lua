-- HudSystem.lua
-- ระบบแสดงข้อมูลในหน้าจอ (HUD)

local HudSystem = {}
HudSystem.__index = HudSystem

local function createInstance()
    local self = setmetatable({}, HudSystem)
    self.statsText = nil
    self.comboText = nil
    self.levelText = nil

    return self
end

function HudSystem:Initialize(player)
    if not player then return end

    -- Create HUD Panel
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "Hud"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndex = 101
    screenGui.Parent = player:WaitForChild("PlayerGui")

    -- Stats Frame (top left)
    local statsFrame = Instance.new("Frame")
    statsFrame.Size = UDim2.new(0, 280, 0, 60)
    statsFrame.Position = UDim2.new(0, 20, 0, 20)
    statsFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
    statsFrame.BorderSizePixel = 0
    statsFrame.Parent = screenGui

    local statsTitle = Instance.new("TextLabel")
    statsTitle.Size = UDim2.new(1, 0, 0, 25)
    statsTitle.BackgroundTransparency = 1
    statsTitle.Text = "📊 Stats"
    statsTitle.TextSize = 16
    statsTitle.TextColor3 = Color3.fromRGB(200, 200, 255)
    statsTitle.Font = "GothamBold"
    statsTitle.Parent = statsFrame

    -- Player Name/Level
    local playerInfo = Instance.new("TextLabel")
    playerInfo.Size = UDim2.new(1, 0, 0, 25)
    playerInfo.BackgroundTransparency = 1
    playerInfo.Text = "Player Lvl 1"
    playerInfo.TextSize = 18
    playerInfo.TextColor3 = Color3.fromRGB(255, 255, 0)
    playerInfo.Font = "GothamBold"
    playerInfo.Parent = statsFrame

    -- Health Bar
    local healthLabel = Instance.new("TextLabel")
    healthLabel.Size = UDim2.new(1, 0, 0, 20)
    healthLabel.BackgroundTransparency = 1
    healthLabel.Text = "❤️ 100 / 100"
    healthLabel.TextSize = 12
    healthLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
    healthLabel.Font = "Gotham"
    healthLabel.Parent = statsFrame

    -- Attack Bar
    local attackLabel = Instance.new("TextLabel")
    attackLabel.Size = UDim2.new(1, 0, 0, 20)
    attackLabel.BackgroundTransparency = 1
    attackLabel.Text = "⚔️ ATK: 10"
    attackLabel.TextSize = 12
    attackLabel.TextColor3 = Color3.fromRGB(255, 150, 0)
    attackLabel.Font = "Gotham"
    attackLabel.Parent = statsFrame

    -- Combo Display
    local comboFrame = Instance.new("Frame")
    comboFrame.Size = UDim2.new(0, 120, 0, 30)
    comboFrame.Position = UDim2.new(0, 20, 0, 100)
    comboFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
    comboFrame.BorderSizePixel = 0
    comboFrame.Parent = screenGui

    local comboText = Instance.new("TextLabel")
    comboText.Size = UDim2.new(1, 0, 0, 30)
    comboText.BackgroundTransparency = 1
    comboText.Text = "🔥 COMBO: 0"
    comboText.TextSize = 18
    comboText.TextColor3 = Color3.fromRGB(255, 100, 0)
    comboText.Font = "GothamBold"
    comboText.Parent = comboFrame

    self.statsFrame = statsFrame
    self.comboFrame = comboFrame
    self.comboText = comboText

    return self
end

function HudSystem:UpdateStats(stats)
    if not self.statsFrame then return end

    local player = stats.player
    if not player then return end

    -- Update player info
    local playerInfo = self.statsFrame:FindFirstChild("PlayerInfo")
    if playerInfo then
        local unit = player:GetCurrentDungeon()
        local level = unit and unit.level or 1
        local playerName = player.DisplayName
        if player.Name ~= playerName then
            playerName = player.Name .. " (" .. playerName .. ")"
        end
        playerInfo.Text = "👤 " .. playerName .. " Lvl " .. level
    end

    -- Update health bar
    local unit = player:GetCurrentDungeon()
    local health = unit and unit.health or 100
    local maxHealth = unit and unit.maxHealth or 100
    local healthPercent = (health / maxHealth) * 100

    local healthLabel = self.statsFrame:FindFirstChild("HealthLabel")
    if healthLabel then
        healthLabel.Text = "❤️ " .. string.format("%.0f", health) .. " / " .. string.format("%.0f", maxHealth)
        -- Color based on health
        if healthPercent < 30 then
            healthLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
        elseif healthPercent < 60 then
            healthLabel.TextColor3 = Color3.fromRGB(255, 150, 0)
        else
            healthLabel.TextColor3 = Color3.fromRGB(50, 255, 50)
        end
    end

    -- Update attack
    local attack = unit and unit.attack or 10
    local attackLabel = self.statsFrame:FindFirstChild("AttackLabel")
    if attackLabel then
        attackLabel.Text = "⚔️ ATK: " .. attack
    end

    -- Update combo
    local comboText = self.comboFrame:FindFirstChild("ComboText")
    if comboText then
        local comboCount = player:GetCurrentDungeon() and player:GetCurrentDungeon().combo or 0
        comboText.Text = "🔥 COMBO: " .. comboCount
        if comboCount > 0 then
            comboText.TextColor3 = Color3.fromRGB(255, 100, 0)
        else
            comboText.TextColor3 = Color3.fromRGB(200, 200, 200)
        end
    end

    -- Update frame count
    local frameText = self.statsFrame:FindFirstChild("FrameText")
    if frameText then
        frameText.Text = "📍 Frame: " .. (stats.frameCount or 0)
    end
end

function HudSystem:UpdateCombo(comboCount)
    if self.comboText then
        self.comboCount = comboCount
        self.comboText.Text = "🔥 COMBO: " .. comboCount
    end
end

function HudSystem:Destroy()
    if self.statsFrame then
        self.statsFrame:Destroy()
    end
    if self.comboFrame then
        self.comboFrame:Destroy()
    end
end

return createInstance()
