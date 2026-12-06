-- DungeonSelector.lua
-- ระบบเลือกดันเจียนแบบสุ่ม

local DungeonSelector = {}
DungeonSelector.__index = DungeonSelector

local function createInstance()
    local self = setmetatable({}, DungeonSelector)

    self.selectedDungeons = {}
    self.autoSelect = false

    return self
end

function DungeonManager:SelectRandomDungeons(count)
    local allDungeons = self:GetAllDungeons()
    local selected = {}

    for _ = 1, math.min(count, #allDungeons) do
        local randomIndex = math.random(1, #allDungeons)
        table.insert(selected, allDungeons[randomIndex])
    end

    self.selectedDungeons = selected
    print("🎯 Selected dungeons: " .. table.concat(selected, ", "))
    return selected
end

function DungeonSelector:SelectDungeons(dungeonIds)
    self.selectedDungeons = dungeonIds or {}
    print("🎯 Selected dungeons: " .. table.concat(self.selectedDungeons, ", "))
end

function DungeonSelector:GetSelectedDungeons()
    return self.selectedDungeons
end

function DungeonSelector:HasDungeons()
    return #self.selectedDungeons > 0
end

function DungeonSelector:ClearSelection()
    self.selectedDungeons = {}
end

return setmetatable({}, {__call = function() return createInstance() end})
