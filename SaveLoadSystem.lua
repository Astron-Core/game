-- SaveLoadSystem.lua
-- ระบบบันทึกและโหลดความก้าวหน้า

local SaveLoadSystem = {}
SaveLoadSystem.__index = SaveLoadSystem

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function createInstance()
    local self = setmetatable({}, SaveLoadSystem)
    self.saves = {}
    return self
end

function SaveLoadSystem:Save(slot, data)
    self.saves[slot] = data
    print("💾 Saved to slot: " .. slot)
end

function SaveLoadSystem:Load(slot)
    if self.saves[slot] then
        return self.saves[slot]
    end
    print("❌ No save found in slot: " .. slot)
    return nil
end

function SaveLoadSystem:Delete(slot)
    self.saves[slot] = nil
    print("🗑️ Deleted save: " .. slot)
end

function SaveLoadSystem:GetAllSaves()
    return self.saves
end

function SaveLoadSystem:CreateDefaultSave()
    return {
        stats = {
            health = 100,
            maxHealth = 100,
            attack = 10,
            level = 1,
            xp = 0,
            gold = 0,
            inventory = {},
        },
        progress = {
            dungeonsCompleted = 0,
            totalFrames = 0,
        },
    }
end

return createInstance()
