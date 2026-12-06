-- RewardManager.lua
-- จัดการของรางวัลและระบบเก็บของ

local RewardManager = {}
RewardManager.__index = RewardManager

local function createInstance()
    local self = setmetatable({}, RewardManager)

    self.collected = false
    self.lastDungeon = nil
    self.rewardItems = {}

    return self
end

function RewardManager:CanCollect()
    return self.collected and self.lastDungeon ~= nil
end

function RewardManager:ClaimRewards(dungeon)
    if not self:CanCollect() then
        print("❌ No rewards available")
        return false
    end

    -- Generate rewards based on dungeon
    local rewards = self:GenerateRewards(dungeon)

    -- Add to inventory
    for _, reward in ipairs(rewards) do
        ItemSystem:AddItem(reward.id, reward.quantity)
    end

    print("🎁 Rewards claimed!")

    self.collected = false
    self.lastDungeon = nil
    return rewards
end

function RewardManager:GenerateRewards(dungeon)
    if not dungeon then return end

    local dungeon = DungeonManager:GetDungeonById(dungeon)
    if not dungeon then return end

    local rewards = {
        {id = "Gold", quantity = math.floor(dungeon.levelRange[2] * 5 * dungeon.rewardMultiplier)},
        {id = "XP_Potion", quantity = math.floor(dungeon.levelRange[2] / 10)},
    }

    -- Add random item
    if math.random() > 0.5 then
        table.insert(rewards, {id = "Random Item", quantity = 1})
    end

    return rewards
end

function RewardManager:MarkCollected(dungeon)
    self.collected = true
    self.lastDungeon = dungeon
    print("✅ Marked rewards as collected")
end

return createInstance()
