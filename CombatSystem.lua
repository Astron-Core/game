-- CombatSystem.lua
-- ระบบต่อสู้ Anime Style

local CombatSystem = {}
CombatSystem.__index = CombatSystem

local RunService = game:GetService("RunService")

local function createInstance()
    local self = setmetatable({}, CombatSystem)

    self.isRunning = false
    self.loopInterval = 1/60
    self.lastTime = 0
    self.attackFrame = 0
    self.comboCount = 0
    self.animationState = "idle"

    return self
end

function CombatSystem:StartLoop()
    self.isRunning = true
    self.lastTime = RunService:GetTime()
    print("⚔️ Combat loop started!")
end

function CombatSystem:StopLoop()
    self.isRunning = false
end

function CombatSystem:OnFrame(deltaTime)
    if not self.isRunning then return end

    local currentTime = RunService:GetTime()
    local elapsed = currentTime - self.lastTime

    while elapsed >= self.loopInterval and self.isRunning do
        local frameDelta = elapsed - (self.loopInterval * math.floor(elapsed / self.loopInterval))

        self:OnCombatFrame(frameDelta)

        self.lastTime = RunService:GetTime()
        elapsed = currentTime - self.lastTime
    end
end

function CombatSystem:OnCombatFrame(deltaTime)
    if self.animationState == "attacking" then
        self.attackFrame = self.attackFrame + 1
        if self.attackFrame >= 10 then
            self.animationState = "idle"
        end
        return
    end

    -- Periodic actions
    if math.random(0, 1) == 0 then
        -- Random enemy attack
        local damage = self:TakeEnemyDamage(deltaTime)
    end

    -- Update combo
    if self.comboCount > 0 then
        self.comboCount = math.max(0, self.comboCount - 1)
    end
end

function CombatSystem:TakeEnemyDamage(amount)
    -- Enemy attacks player (from MainController stats)
    local amount = math.floor(amount * 0.5) -- Simplified
    print("💢 Taken: " .. amount .. " damage!")
    return amount
end

function CombatSystem:AutoAttack()
    -- Auto attack enemy
    local damage = 10 -- Placeholder
    print("⚔️ Auto attack! Dealt " .. damage .. " damage")
end

function CombatSystem:UseSpecialSkill(skillName)
    print("🔥 Special skill: " .. skillName)
    return true
end

function CombatSystem:UseUltimate()
    print("💥 ULTIMATE! Massive damage!")
    return true
end

function CombatSystem:GetAnimationState()
    return self.animationState
end

return createInstance()
