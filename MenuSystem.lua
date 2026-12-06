-- MenuSystem.lua
-- ระบบเมนูสวยงามแบบ ScreenGui

local MenuSystem = {}
MenuSystem.__index = MenuSystem

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local function createInstance()
    local self = setmetatable({}, MenuSystem)
    self.player = nil
    self.gui = nil

    return self
end

function MenuSystem:Initialize(player)
    self.player = player

    -- Create ScreenGui
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MainMenu"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndex = 100
    screenGui.Parent = player:WaitForChild("PlayerGui")

    self.gui = screenGui

    -- Main Frame
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 600, 0, 500)
    mainFrame.Position = UDim2.new(0.5, -300, 0.5, -250)
    mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = screenGui

    -- Title
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 80)
    title.BackgroundColor3 = Color3.fromRGB(30, 30, 60)
    title.Text = "🎮 AUTOFAME ADVENTURE"
    title.TextSize = 32
    title.TextColor3 = Color3.fromRGB(0, 255, 255)
    title.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
    title.TextStrokeTransparency = 0.3
    title.Font = "GothamBold"
    title.Parent = mainFrame

    -- Subtitle
    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, 0, 0, 40)
    subtitle.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
    subtitle.Text = "DELTA EDITION"
    subtitle.TextSize = 18
    subtitle.TextColor3 = Color3.fromRGB(150, 150, 255)
    subtitle.Font = "Gotham"
    subtitle.Parent = mainFrame

    -- Buttons Container
    local buttonsFrame = Instance.new("Frame")
    buttonsFrame.Size = UDim2.new(1, 0, 0, 350)
    buttonsFrame.Position = UDim2.new(0, 0, 1, -350)
    buttonsFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 50)
    buttonsFrame.BorderSizePixel = 0
    buttonsFrame.Parent = mainFrame

    -- Create buttons dynamically based on state
    self:CreateButtons(mainFrame)

    -- Close button
    local closeButton = Instance.new("TextButton")
    closeButton.Size = UDim2.new(0, 80, 0, 40)
    closeButton.Position = UDim2.new(1, -90, 0.5, 0)
    closeButton.BackgroundColor3 = Color3.fromRGB(50, 20, 20)
    closeButton.Text = "✕"
    closeButton.TextSize = 20
    closeButton.TextColor3 = Color3.fromRGB(255, 100, 100)
    closeButton.Font = "GothamBold"
    closeButton.Parent = mainFrame
    closeButton.MouseButton1Click:Connect(function()
        screenGui:Destroy()
    end)

    -- Background decoration
    local bgDecoration = Instance.new("Frame")
    bgDecoration.Size = UDim2.new(0, 100, 0, 100)
    bgDecoration.BackgroundTransparency = 1
    bgDecoration.AnchorPoint = Vector2.new(0.5, 0)
    bgDecoration.Position = UDim2.new(0.5, -50, 0, -50)
    bgDecoration.ZIndex = -1
    bgDecoration.Parent = mainFrame

    -- Create particle effect (placeholder)
    local particle = Instance.new("ParticleEmitter")
    particle.Size = 4
    particle.Color = ColorSequence.new({Color3.fromRGB(0, 200, 255)})
    particle.Speed = NumberRange.new(10, 20)
    particle.Rate = 30
    particle.Parent = bgDecoration

    return self
end

function MenuSystem:CreateButtons(parent)
    local buttonY = 50

    -- Home Button
    local homeBtn = self:CreateButton(parent, "🏠 Home", buttonY, function()
        print("Home clicked")
        -- Show home menu
    end)
    buttonY = buttonY + 70

    -- Map/Dungeon Button
    local mapBtn = self:CreateButton(parent, "🗺️ Map", buttonY, function()
        print("Map clicked")
        -- Show dungeon selector
    end)
    buttonY = buttonY + 70

    -- Combat Button
    local combatBtn = self:CreateButton(parent, "⚔️ Combat", buttonY, function()
        print("Combat clicked")
    end)
    buttonY = buttonY + 70

    -- Inventory Button
    local inventoryBtn = self:CreateButton(parent, "🎒 Inventory", buttonY, function()
        print("Inventory clicked")
    end)
    buttonY = buttonY + 70

    -- Quests Button
    local questsBtn = self:CreateButton(parent, "📜 Quests", buttonY, function()
        print("Quests clicked")
    end)
    buttonY = buttonY + 70

    -- Settings Button
    local settingsBtn = self:CreateButton(parent, "⚙️ Settings", buttonY, function()
        print("Settings clicked")
    end)
    buttonY = buttonY + 70

    -- Save/Load Button
    local saveLoadBtn = self:CreateButton(parent, "💾 Save/Load", buttonY, function()
        print("Save/Load clicked")
    end)
end

function MenuSystem:CreateButton(parent, text, y, onClick)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 200, 0, 50)
    button.Position = UDim2.new(0.5, -100, 0, y)
    button.BackgroundColor3 = Color3.fromRGB(60, 60, 100)
    button.Text = text
    button.TextSize = 18
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = "GothamBold"
    button.TextButtonAlwaysOnTop = true
    button.Parent = parent

    -- Hover effect
    local hovered = false
    button.MouseEnter:Connect(function()
        hovered = true
        button.BackgroundColor3 = Color3.fromRGB(80, 80, 130)
    end)
    button.MouseLeave:Connect(function()
        hovered = false
        button.BackgroundColor3 = Color3.fromRGB(60, 60, 100)
    end)
    button.MouseButton1Click:Connect(onClick)

    return button
end

function MenuSystem:UpdateUI(stats)
    if not self.gui then return end

    -- Update player stats display (if exists)
    -- This would be done in a HUD panel
end

function MenuSystem:Destroy()
    if self.gui then
        self.gui:Destroy()
    end
end

return createInstance()
