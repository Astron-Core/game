-- PlayerSystem.lua
-- จัดการตัวละครและหน่วยในดันเจียน

local Players = game:GetService("Players")

local PlayerSystem = {}
PlayerSystem.__index = PlayerSystem

local function createInstance()
    local self = setmetatable({}, PlayerSystem)

    self.player = nil
    self.character = nil
    self.units = {}
    self.autoSelect = false
    self.currentDungeon = nil

    return self
end

function PlayerSystem:Initialize(player)
    if not player then return end

    self.player = player

    -- Auto select unit when game starts
    if self.autoSelect then
        self:AutoSelectUnit()
    end
end

function PlayerSystem:AutoSelectUnit()
    if not self.player then return end

    local character = self.player:WaitForChild("Character") or self.player

    -- Create a unit from the character
    local unit = {
        character = character,
        name = character.Name,
        health = 100,
        maxHealth = 100,
        attack = 10,
        defense = 5,
        speed = 1,
        level = 1,
        xp = 0,
        skills = {},
        inventory = {},
        status = "active"
    }

    -- Set character attributes from unit
    self:SetCharacterAttributes(character, unit)

    self.character = character
    self.units[1] = unit

    print("🤖 Auto-selected unit: " .. character.Name)
end

function PlayerSystem:SetCharacterAttributes(character, unit)
    if not character or not unit then return end

    -- Set character attributes based on unit stats
    character.Parent.CharacterAttributes = Instance.new("IntValue")
    character.Parent.CharacterAttributes.Name = "CharacterAttributes"
    character.Parent.CharacterAttributes.Value = unit.attack

    character.Parent.MaxHealth = Instance.new("IntValue")
    character.Parent.MaxHealth.Name = "MaxHealth"
    character.Parent.MaxHealth.Value = unit.maxHealth

    character.Parent.Health = Instance.new("IntValue")
    character.Parent.Health.Name = "Health"
    character.Parent.Health.Value = unit.health

    character.Parent.Speed = Instance.new("NumberValue")
    character.Parent.Speed.Name = "Speed"
    character.Parent.Speed.Value = unit.speed

    print("✓ Character attributes set: ATK=" .. unit.attack .. ", HP=" .. unit.health)
end

function PlayerSystem:SelectUnit(index)
    if not self.player then return end

    if index < 1 or index > #self.units then
        print("❌ Invalid unit index")
        return
    end

    local unit = self.units[index]
    if unit and unit.status == "active" then
        self.character = unit.character
        self:ActivateUnit(unit)
        print("🎯 Selected unit: " .. unit.name)
    end
end

function PlayerSystem:ActivateUnit(unit)
    if not unit then return end

    -- Activate character (bring to front)
    if unit.character and unit.character.Parent then
        unit.character:BreakJoints() -- Reset character
        unit.character:SetPrimaryPartCFrame(CFrame.new(0, -10, 0)) -- Reset position
    end

    self.currentDungeon = unit.character and unit.character.Name or nil
    print("✅ Unit activated: " .. (unit.character and unit.character.Name or "none"))
end

function PlayerSystem:UseSkill(skillName, target)
    if not self.currentDungeon then return end

    local unit = self.units[1]
    if not unit or not unit.skills[skillName] then
        print("❌ Unit doesn't have skill: " .. skillName)
        return
    end

    -- Apply skill effect
    local effect = unit.skills[skillName].effect
    local power = unit.skills[skillName].power

    if skillName == "AttackBoost" then
        -- Increase attack temporarily
        unit.attack = unit.attack + power
        print("🔥 Attack Boost! ATK: " .. unit.attack)
    elseif skillName == "Heal" then
        -- Heal the unit
        local healAmount = math.min(unit.maxHealth * 0.3, power)
        unit.health = math.min(unit.maxHealth, unit.health + healAmount)
        print("💚 Healed for " .. math.floor(healAmount))
    elseif skillName == "FireBall" then
        -- Deal damage to target
        local damage = power * 10
        if target then
            -- Simplified - in real combat would target enemy
            print("🔥 Fireball hits target for " .. math.floor(damage) .. " damage!")
        end
    end

    -- Reset attack if it was boosted
    unit.attack = unit.attack - power

    return true
end

function PlayerSystem:TakeDamage(amount)
    if not self.currentDungeon then return end

    local unit = self.units[1]
    if not unit then return end

    -- Defense reduction
    local actualDamage = amount - (unit.defense * 2)
    actualDamage = math.max(0, actualDamage)

    unit.health = unit.health - actualDamage

    if unit.health <= 0 then
        unit.health = 0
        unit.status = "dead"
        print("💀 Unit defeated! Health: " .. unit.health)

        -- Respawn after a short delay
        game:GetService("Debris"):AddItem(unit.character, 5)
    else
        print("💔 Took " .. math.floor(actualDamage) .. " damage. Health: " .. unit.health)
    end
end

function PlayerSystem:Heal(amount)
    if not self.currentDungeon then return end

    local unit = self.units[1]
    if not unit then return end

    local healAmount = math.min(unit.maxHealth * 0.3, amount)
    unit.health = math.min(unit.maxHealth, unit.health + healAmount)
    print("💚 Healed for " .. math.floor(healAmount) .. " (Health: " .. unit.health .. ")")
end

function PlayerSystem:LevelUp()
    if not self.currentDungeon then return end

    local unit = self.units[1]
    if not unit then return end

    unit.level = unit.level + 1
    unit.xp = 0

    -- Scale stats
    unit.maxHealth = math.floor(unit.maxHealth * 1.2)
    unit.health = unit.health * 1.2
    unit.attack = math.floor(unit.attack * 1.15)
    unit.defense = math.floor(unit.defense * 1.1)
    unit.speed = unit.speed * 1.1

    -- Remove character and recreate
    if unit.character and unit.character.Parent then
        unit.character:Destroy()
    end

    self:AutoSelectUnit() -- Re-select unit with new stats

    print("🎉 Level up! Lvl " .. (unit.level - 1) .. " → " .. unit.level)
    print("   ATK: " .. math.floor(unit.attack) .. ", HP: " .. math.floor(unit.maxHealth))
end

function PlayerSystem:HasActiveUnit()
    return self.currentDungeon ~= nil
end

function PlayerSystem:GetCurrentDungeon()
    return self.currentDungeon
end

function PlayerSystem:SetAutoSelect(enabled)
    self.autoSelect = enabled
end

function PlayerSystem:ResetUnit()
    if not self.currentDungeon then return end

    local unit = self.units[1]
    if not unit then return end

    -- Reset stats to base values
    unit.health = 100
    unit.maxHealth = 100
    unit.attack = 10
    unit.defense = 5
    unit.speed = 1
    unit.level = 1
    unit.xp = 0
    unit.status = "active"

    print("♻️ Unit reset")
end

function PlayerSystem:Destroy()
    if self.character then
        self.character:Destroy()
    end
    if self.player then
        self.player = nil
    end
end

return createInstance()
