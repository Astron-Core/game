-- UnitSystem.lua
-- จัดการ Unit และการอัพเดทความสามารถ

local UnitSystem = {}
UnitSystem.__index = UnitSystem

local function createInstance()
    local self = setmetatable({}, UnitSystem)

    self.character = nil
    self.unitStats = {
        level = 1,
        maxLevel = 50,
        health = 100,
        maxHealth = 100,
        attack = 10,
        defense = 0,
        speed = 1,
        xp = 0,
        gold = 0,
        skills = {
            {name = "Basic Attack", cooldown = 0, available = true},
            {name = "Special Skill", cooldown = 60, available = false},
            {name = "Ultimate", cooldown = 120, available = false},
        },
        inventory = {},
    }

    return self
end

function UnitSystem:SetCharacter(character)
    self.character = character
end

function UnitSystem:GetCharacter()
    return self.character
end

function UnitSystem:UpdateLevel(xpGain)
    local unit = self.unitStats
    unit.xp = unit.xp + xpGain

    if unit.xp >= unit.maxLevel * 100 then
        -- Level up!
        unit.level = unit.level + 1
        unit.xp = unit.xp - unit.maxLevel * 100
        unit.maxLevel = unit.maxLevel * 1.2
        unit.maxHealth = math.min(unit.maxHealth * 1.1, 500)
        unit.attack = unit.attack * 1.1

        print("🎉 Level up! Level " .. unit.level .. "/" .. unit.maxLevel)

        -- Grant special skill
        if unit.level % 5 == 0 then
            table.insert(unit.skills, {
                name = "New Skill " .. (unit.level - 1),
                cooldown = 60,
                available = false
            })
        end
    end
end

function UnitSystem:AddHealth(amount)
    local unit = self.unitStats
    unit.health = math.min(unit.health + amount, unit.maxHealth)
    print("❤️ Health: " .. string.format("%.0f", unit.health) .. "/" .. string.format("%.0f", unit.maxHealth))
end

function UnitSystem:TakeDamage(amount)
    local unit = self.unitStats
    unit.health = unit.health - amount
    if unit.health <= 0 then
        print("💀 Unit defeated!")
        return false
    end
    return true
end

function UnitSystem:GetSkillByName(name)
    for _, skill in ipairs(self.unitStats.skills) do
        if skill.name == name then
            return skill
        end
    end
    return nil
end

function UnitSystem:UseSkill(skillName)
    local skill = self:GetSkillByName(skillName)
    if not skill or not skill.available then
        return false
    end

    -- Apply skill effects
    print("⚡ Used skill: " .. skill.name)

    -- Set cooldown
    skill.available = false
    skill.cooldown = 60 -- Reset after 60 frames

    return true
end

function UnitSystem:UpdateCooldowns()
    local unit = self.unitStats
    for _, skill in ipairs(unit.skills) do
        if skill.cooldown > 0 then
            skill.cooldown = skill.cooldown - 1
        elseif skill.cooldown == 0 and not skill.available then
            skill.available = true
        end
    end
end

function UnitSystem:GetStats()
    return self.unitStats
end

return createInstance()
