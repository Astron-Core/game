-- DungeonManager.lua
-- จัดการดันเจียนทั้งหมด 6 ดันเจียน

local DungeonManager = {}
DungeonManager.__index = DungeonManager

-- Dungeon Data
local dungeons = {
    {
        id = 1,
        name = "ดungeon_1 - ป่าต้นทาง",
        difficulty = "Easy",
        levelRange = {1, 10},
        enemyTypes = {"Goblin", "Slime"},
        rewardMultiplier = 1.0,
        frameInterval = 0.5, -- ความเร็วของดันเจียน
    },
    {
        id = 2,
        name = "dungeon_2 - ถ้ำมืด",
        difficulty = "Easy-Medium",
        levelRange = {5, 20},
        enemyTypes = {"Dark Bat", "Rock Crab"},
        rewardMultiplier = 1.2,
        frameInterval = 0.4,
    },
    {
        id = 3,
        name = "dungeon_3 - ภูเขาสูง",
        difficulty = "Medium",
        levelRange = {10, 30},
        enemyTypes = {"Ice Golem", "Mountain Troll"},
        rewardMultiplier = 1.5,
        frameInterval = 0.35,
    },
    {
        id = 4,
        name = "dungeon_4 - ทะเลลึก",
        difficulty = "Medium-Hard",
        levelRange = {15, 35},
        enemyTypes = {"Kraken", "Coral Guardian"},
        rewardMultiplier = 1.8,
        frameInterval = 0.3,
    },
    {
        id = 5,
        name = "dungeon_5 - ฟ้าผ่า",
        difficulty = "Hard",
        levelRange = {20, 40},
        enemyTypes = {"Lightning Drake", "Storm Giant"},
        rewardMultiplier = 2.0,
        frameInterval = 0.25,
    },
    {
        id = 6,
        name = "dungeon_6 - อาณาจักรสุดท้าย",
        difficulty = "Expert",
        levelRange = {30, 50},
        enemyTypes = {"Demon Lord", "Ancient Guardian"},
        rewardMultiplier = 2.5,
        frameInterval = 0.2,
    },
}

function DungeonManager:Initialize()
    self.currentDungeon = nil
    self.enemyHealth = 0
    self.enemyMaxHealth = 0
    self.combatPhase = nil
    self.wave = 1
    self.framesSinceLastEnemy = 0
end

function DungeonManager:GetDungeonById(id)
    for _, d in ipairs(dungeons) do
        if d.id == id then
            return d
        end
    end
    return nil
end

function DungeonManager:GetAllDungeons()
    return dungeons
end

function DungeonManager:SelectDungeons(dungeonIds)
    local selected = {}
    for _, id in ipairs(dungeonIds) do
        local dungeon = self:GetDungeonById(id)
        if dungeon then
            table.insert(selected, dungeon)
        end
    end

    -- If multiple dungeons, randomize
    if #selected > 1 then
        self:RandomizeDungeon(selected)
    else
        self.currentDungeon = selected[1]
    end

    return self.currentDungeon
end

function DungeonManager:RandomizeDungeon(dungeons)
    local count = #dungeons
    local randomIndex = math.random(1, count)
    self.currentDungeon = dungeons[randomIndex]
    print("🎲 Randomized to: " .. self.currentDungeon.name)
end

function DungeonManager:GetCurrentDungeon()
    return self.currentDungeon
end

function DungeonManager:StartEnemyHealth()
    local dungeon = self.currentDungeon
    if not dungeon then return end

    local maxHealth = dungeon.levelRange[2] * 100 * dungeon.rewardMultiplier
    self.enemyMaxHealth = maxHealth
    self.enemyHealth = maxHealth

    print("👾 Enemy spawned! HP: " .. maxHealth)
end

function DungeonManager:DamageEnemy(amount)
    if not self.currentDungeon then return false end

    local newHealth = self.enemyHealth - amount

    if newHealth <= 0 then
        -- Enemy defeated!
        self:EnemyDefeated()
        return true
    end

    self.enemyHealth = newHealth
    print("💥 Enemy HP: " .. string.format("%.0f", newHealth) .. "/" .. string.format("%.0f", self.enemyMaxHealth))
    return false
end

function DungeonManager:EnemyDefeated()
    print("✅ Enemy defeated!")

    -- Calculate rewards
    local dungeon = self.currentDungeon
    local rewardMultiplier = dungeon.rewardMultiplier

    -- Player gains XP and Gold
    local xpGain = math.floor(self.enemyMaxHealth * 0.1 * rewardMultiplier)
    local goldGain = math.floor(self.enemyMaxHealth * 0.05 * rewardMultiplier)

    print("📦 Reward: +" .. xpGain .. " XP, +" .. goldGain .. " Gold")

    -- Next wave
    self.wave = self.wave + 1
    self:StartEnemyHealth()
end

function DungeonManager:IsOver()
    return not self.currentDungeon
end

return setmetatable({}, {__call = function() return createInstance() end})
