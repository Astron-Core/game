-- ItemSystem.lua
-- ระบบไอเทมและของรางวัล

local ItemSystem = {}
ItemSystem.__index = ItemSystem

local function createInstance()
    local self = setmetatable({}, ItemSystem)

    self.inventory = {}
    self.rewards = {}

    return self
end

function ItemSystem:AddItem(itemId, quantity)
    local existing = self.inventory[itemId] or 0
    self.inventory[itemId] = existing + quantity
    print("📦 Added item: " .. itemId .. " x" .. quantity)
end

function ItemSystem:HasItem(itemId, quantity)
    return (self.inventory[itemId] or 0) >= quantity
end

function ItemSystem:UseItem(itemId)
    if self.inventory[itemId] > 0 then
        self.inventory[itemId] = self.inventory[itemId] - 1
        print("✨ Used item: " .. itemId)
        return true
    end
    return false
end

function ItemSystem:ClearInventory()
    self.inventory = {}
end

function ItemSystem:CollectRewards(rewardItems)
    for _, reward in ipairs(rewardItems) do
        self:AddItem(reward.id, reward.quantity)
    end

    print("🎁 Rewards collected!")
end

function ItemSystem:GetInventory()
    return self.inventory
end

function ItemSystem:GetRewards()
    return self.rewards
end

return createInstance()
