  -- ServerScriptService/AutoFrameRunner.lua
  local Players = game:GetService("Players")
  local LocalPlayer = Players.LocalPlayer
  local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()

  -- Load all modules
  local MainGame = require(script.Parent.MainGame)
  local DungeonManager = require(script.Parent.DungeonManager)
  local DungeonSelector = require(script.Parent.DungeonManager)
  local CombatSystem = require(script.Parent.CombatSystem)
  local RewardManager = require(script.Parent.RewardManager)
  local HudSystem = require(script.Parent.HudSystem)
  local SaveLoadSystem = require(script.Parent.SaveLoadSystem)
  local UnitSystem = require(script.Parent.UnitSystem)
  local PlayerSystem = require(script.Parent.PlayerSystem)

  -- Create factory instance
  local gameState = MainGame(LocalPlayer)

  -- Start farming
  gameState:SetFarmingMode({1, 2, 3}, 100)
  gameState:StartGame()
  gameState:ToggleAutoMode()
  gameState:SetAutoUnit(character)

  -- Keep alive
  RunService.Heartbeat:Connect(function() end)
