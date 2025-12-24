--[[
	CameraController - Handles camera effects for abilities
	Manages FOV changes, screen shake, and special camera modes
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = require(ReplicatedStorage.Shared)
local Utils = Shared.Utils
local Signal = Utils.Signal

local CameraController = {}
CameraController.__index = CameraController

local LocalPlayer = Players.LocalPlayer

function CameraController.new(): any
	local self = setmetatable({}, CameraController)

	self.camera = workspace.CurrentCamera
	self.baseFOV = 70
	self.currentFOV = 70
	self.targetFOV = 70

	self.shakeIntensity = 0
	self.shakeDuration = 0
	self.shakeTimer = 0
	self.shakeOffset = Vector3.zero

	self.isEnabled = true
	self.hero = nil

	-- Effect states
	self.effects = {
		blink = { active = false, progress = 0 },
		recall = { active = false, progress = 0 },
		roll = { active = false, progress = 0 },
		grapple = { active = false, progress = 0 },
	}

	-- Connections
	self._connections = {}

	return self
end

function CameraController:Start()
	local updateConnection = RunService.RenderStepped:Connect(function(deltaTime)
		self:Update(deltaTime)
	end)
	table.insert(self._connections, updateConnection)
end

function CameraController:SetHero(hero: any)
	self.hero = hero

	if not hero then return end

	-- Connect to ability events
	local heroName = hero.config.name

	if heroName == "Tracer" then
		self:SetupTracerEffects(hero)
	elseif heroName == "WreckingBall" then
		self:SetupWreckingBallEffects(hero)
	end
end

function CameraController:SetupTracerEffects(hero: any)
	local blink = hero:GetAbility("Blink")
	if blink then
		local conn = blink.OnActivated:Connect(function()
			self:PlayBlinkEffect()
		end)
		table.insert(self._connections, conn)
	end

	local recall = hero:GetAbility("Recall")
	if recall then
		local conn = recall.OnActivated:Connect(function()
			self:PlayRecallEffect()
		end)
		table.insert(self._connections, conn)
	end

	local pistols = hero:GetAbility("PulsePistols")
	if pistols then
		local conn = pistols.OnFired:Connect(function()
			self:AddShake(0.02, 0.05)
		end)
		table.insert(self._connections, conn)
	end
end

function CameraController:SetupWreckingBallEffects(hero: any)
	local rollMode = hero:GetAbility("RollMode")
	if rollMode then
		local activateConn = rollMode.OnActivated:Connect(function()
			self:PlayRollModeEnterEffect()
		end)
		table.insert(self._connections, activateConn)

		local deactivateConn = rollMode.OnDeactivated:Connect(function()
			self:PlayRollModeExitEffect()
		end)
		table.insert(self._connections, deactivateConn)
	end

	local grapple = hero:GetAbility("GrapplingHook")
	if grapple then
		local attachConn = grapple.OnGrappleAttach:Connect(function()
			self:PlayGrappleEffect()
		end)
		table.insert(self._connections, attachConn)

		local swingConn = grapple.OnSwing:Connect(function()
			self:AddShake(0.01, 0.02)
		end)
		table.insert(self._connections, swingConn)
	end

	local cannons = hero:GetAbility("QuadCannons")
	if cannons then
		local conn = cannons.OnFired:Connect(function()
			self:AddShake(0.03, 0.05)
		end)
		table.insert(self._connections, conn)
	end
end

function CameraController:PlayBlinkEffect()
	self.effects.blink.active = true
	self.effects.blink.progress = 0

	-- Quick FOV pulse
	self:TweenFOV(85, 0.05)
	task.delay(0.05, function()
		self:TweenFOV(self.baseFOV, 0.1)
	end)
end

function CameraController:PlayRecallEffect()
	self.effects.recall.active = true
	self.effects.recall.progress = 0

	-- Slight FOV decrease during recall
	self:TweenFOV(60, 0.2)
	task.delay(0.5, function()
		self:TweenFOV(self.baseFOV, 0.2)
		self.effects.recall.active = false
	end)
end

function CameraController:PlayRollModeEnterEffect()
	self.effects.roll.active = true
	self.effects.roll.progress = 0

	-- Wider FOV in roll mode
	self:TweenFOV(90, 0.3)
end

function CameraController:PlayRollModeExitEffect()
	self.effects.roll.active = false

	-- Return to normal FOV
	self:TweenFOV(self.baseFOV, 0.3)
end

function CameraController:PlayGrappleEffect()
	self.effects.grapple.active = true
	self.effects.grapple.progress = 0

	-- Slight FOV increase for speed feel
	self:TweenFOV(95, 0.2)

	task.delay(0.5, function()
		if not self.effects.grapple.active then
			self:TweenFOV(self.baseFOV, 0.3)
		end
	end)
end

function CameraController:TweenFOV(targetFOV: number, duration: number)
	self.targetFOV = targetFOV

	local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(self.camera, tweenInfo, { FieldOfView = targetFOV })
	tween:Play()
end

function CameraController:AddShake(intensity: number, duration: number)
	self.shakeIntensity = math.max(self.shakeIntensity, intensity)
	self.shakeDuration = math.max(self.shakeDuration, duration)
	self.shakeTimer = 0
end

function CameraController:UpdateShake(deltaTime: number)
	if self.shakeDuration <= 0 then
		self.shakeOffset = Vector3.zero
		return
	end

	self.shakeTimer += deltaTime

	if self.shakeTimer >= self.shakeDuration then
		self.shakeIntensity = 0
		self.shakeDuration = 0
		self.shakeTimer = 0
		self.shakeOffset = Vector3.zero
		return
	end

	-- Calculate shake decay
	local decay = 1 - (self.shakeTimer / self.shakeDuration)
	local currentIntensity = self.shakeIntensity * decay

	-- Random shake offset
	self.shakeOffset = Vector3.new(
		(math.random() - 0.5) * 2 * currentIntensity,
		(math.random() - 0.5) * 2 * currentIntensity,
		0
	)
end

function CameraController:ApplyShake()
	if self.shakeOffset.Magnitude < 0.001 then return end

	local camera = self.camera
	if not camera then return end

	-- Apply shake as rotation offset
	local shakeRotation = CFrame.Angles(
		math.rad(self.shakeOffset.Y * 5),
		math.rad(self.shakeOffset.X * 5),
		0
	)

	camera.CFrame = camera.CFrame * shakeRotation
end

function CameraController:Update(deltaTime: number)
	if not self.isEnabled then return end

	self.camera = workspace.CurrentCamera

	-- Update shake
	self:UpdateShake(deltaTime)
	self:ApplyShake()

	-- Update roll mode camera tilt based on velocity
	if self.hero and self.effects.roll.active then
		self:UpdateRollModeTilt(deltaTime)
	end
end

function CameraController:UpdateRollModeTilt(deltaTime: number)
	-- Add camera tilt based on movement direction for immersion
	local character = LocalPlayer.Character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	local velocity = humanoidRootPart.AssemblyLinearVelocity
	local horizontalVelocity = Vector3.new(velocity.X, 0, velocity.Z)

	if horizontalVelocity.Magnitude > 1 then
		local rightVector = self.camera.CFrame.RightVector
		local dotProduct = horizontalVelocity.Unit:Dot(rightVector)

		-- Slight tilt in the direction of movement
		local tiltAngle = dotProduct * 5 -- 5 degrees max tilt
		-- Tilt would be applied through camera manipulation
	end
end

function CameraController:SetEnabled(enabled: boolean)
	self.isEnabled = enabled
end

function CameraController:ResetFOV()
	self:TweenFOV(self.baseFOV, 0.2)
end

function CameraController:Stop()
	self:ResetFOV()
	self.shakeIntensity = 0
	self.shakeDuration = 0

	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

function CameraController:Destroy()
	self:Stop()
end

return CameraController
