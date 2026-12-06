-- AutoFrameRunner.lua
-- ควบคุมระบบ Auto Frame Runner (60 FPS)

local RunService = game:GetService("RunService")
local MainController = require(script.Parent.Parent.MainController)

local AutoFrameRunner = {}
AutoFrameRunner.__index = AutoFrameRunner

local function createInstance()
    local self = setmetatable({}, AutoFrameRunner)

    self.isRunning = false
    self.isAuto = false
    self.frameInterval = 1/60 -- 60 FPS
    self.lastFrameTime = 0
    self.onFrameCallback = nil

    return self
end

function AutoFrameRunner:Start()
    if self.isRunning then return end

    self.isRunning = true
    self.lastFrameTime = RunService:GetTime()

    print("⚡ AutoFrame Runner started (60 FPS)")
end

function AutoFrameRunner:Stop()
    if not self.isRunning then return end

    self.isRunning = false
    print("⏹️ AutoFrame Runner stopped")
end

function AutoFrameRunner:SetOnFrame(callback)
    self.onFrameCallback = callback
end

function AutoFrameRunner:SetAuto(isAuto)
    self.isAuto = isAuto
end

function AutoFrameRunner:OnFrame(deltaTime)
    if not self.isRunning then return end

    -- Maintain 60 FPS using fixed timestep
    local currentTime = RunService:GetTime()
    local elapsed = currentTime - self.lastFrameTime

    while elapsed >= self.frameInterval and self.isRunning do
        -- Calculate delta time for this frame
        local frameDelta = elapsed - (self.frameInterval * math.floor(elapsed / self.frameInterval))

        -- Run callback with delta time
        if self.onFrameCallback then
            self.onFrameCallback(frameDelta)
        end

        -- Update last frame time
        self.lastFrameTime = RunService:GetTime()
        elapsed = currentTime - self.lastFrameTime
    end
end

function AutoFrameRunner:OnAutoFrame(deltaTime)
    if not self.isAuto then return end

    -- Example auto actions (can be customized)
    -- This is where auto-combat, auto-collection happens
    -- CombatSystem:AutoAttack()
    -- ItemSystem:AutoCollect()
end

return createInstance()
