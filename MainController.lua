-- MainController.lua
-- ควบคุมระบบหลักทั้งหมดของ AutoFrame Adventure

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

-- Import systems
local AutoFrameRunner = require(script.Parent.AutoFrameRunner)
local DungeonManager = require(script.Parent.DungeonManager)
local UnitSystem = require(script.Parent.UnitSystem)
local CombatSystem = require(script.Parent.CombatSystem)
local ItemSystem = require(script.Parent.ItemSystem)
local SaveLoadSystem = require(script.Parent.SaveLoadSystem)
local MenuSystem = require(script.Parent.MenuSystem)

-- Global state
local GameState = {
    isRunning = false,
    currentDungeon = nil,
    selectedDungeons = {},
    frameCount = 0,
    autoMode = false,
    player = nil,
    stats = {},
}

-- --- Functions ---

function OnPlayerAdded(player)
    if player == Players.LocalPlayer then
        print("🎮 Local player joined!")
        GameState.player = player

        -- Initialize stats
        GameState.stats = {
            health = 100,
            maxHealth = 100,
            attack = 10,
            defense = 0,
            level = 1,
            xp = 0,
            gold = 0,
            items = {},
        }

        -- Initialize dungeon manager
        DungeonManager:Initialize()

        -- Initialize menu
        MenuSystem:Initialize(player)

        -- Start main loop
        AutoFrameRunner:Start()
    end
end

function OnPlayerRemoved(player)
    if player == Players.LocalPlayer then
        print("👋 Local player left!")
        GameState.player = nil
        AutoFrameRunner:Stop()
    end
end

function StartGame(selectedDungeons)
    GameState.selectedDungeons = selectedDungeons or {}
    GameState.isRunning = true
    print("▶️ Game started!")

    -- Spawn player character (placeholder)
    local player = Players.LocalPlayer
    local character = player:WaitForChild("Character") or player
    UnitSystem:SetCharacter(character)

    -- Start combat loop
    CombatSystem:StartLoop()

    -- Start frame runner
    AutoFrameRunner:Start()
end

function StopGame()
    GameState.isRunning = false
    AutoFrameRunner:Stop()
    SaveLoadSystem:Save("AutoSave")
    print("⏹️ Game stopped and saved!")
end

function ToggleAutoMode()
    GameState.autoMode = not GameState.autoMode
    print(GameState.autoMode and "▶️ Auto mode ON" or "⏸️ Auto mode OFF")
end

-- Auto Frame Handler
AutoFrameRunner:SetOnFrame(function(deltaTime)
    if not GameState.isRunning then return end

    GameState.frameCount = GameState.frameCount + 1

    -- Run combat loop (60 FPS)
    CombatSystem:OnFrame(deltaTime)

    -- Update UI
    MenuSystem:UpdateUI(GameState.stats)

    -- Handle auto actions
    if GameState.autoMode then
        AutoFrameRunner:OnAutoFrame(deltaTime)
    end
end)

-- Export functions
return {
    StartGame = StartGame,
    StopGame = StopGame,
    ToggleAutoMode = ToggleAutoMode,
    GetState = function() return GameState end,
    SetState = function(tbl) GameState = tbl end,
}
