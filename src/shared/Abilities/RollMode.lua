--[[
	RollMode - Wrecking Ball's transformation ability
	Transforms into a high-speed rolling ball with physics-based movement
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local BaseAbility = require(script.Parent.BaseAbility)

local RollMode = {}
RollMode.__index = RollMode
setmetatable(RollMode, BaseAbility)

local WB_CONFIG = Constants.HEROES.WRECKING_BALL

function RollMode.new(hero: any): any
	local config = {
		name = "RollMode",
		cooldown = 0, -- Toggle ability, no cooldown
	}

	local self = setmetatable(BaseAbility.new(hero, config), RollMode)

	self.isRolling = false
	self.rollSpeed = WB_CONFIG.ROLL_SPEED
	self.acceleration = WB_CONFIG.ROLL_ACCELERATION
	self.maxVelocity = WB_CONFIG.ROLL_MAX_VELOCITY
	self.transformTime = WB_CONFIG.ROLL_TRANSFORM_TIME
	self.currentVelocity = Vector3.zero
	self.isTransforming = false

	return self
end

function RollMode:CanActivate(): boolean
	if not self.hero.isAlive then return false end
	if self.isTransforming then return false end
	return true
end

function RollMode:OnActivate()
	self:Toggle()
end

function RollMode:Toggle()
	if self.isTransforming then return end

	self.isTransforming = true

	if self.isRolling then
		self:ExitRollMode()
	else
		self:EnterRollMode()
	end

	task.delay(self.transformTime, function()
		self.isTransforming = false
	end)
end

function RollMode:EnterRollMode()
	self.isRolling = true
	self.isActive = true

	local character = self.hero.character
	if not character then return end

	-- Set attribute for network sync
	character:SetAttribute(Constants.ATTRIBUTES.IS_ROLLING, true)

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- Increase speed in roll mode
		humanoid.WalkSpeed = self.rollSpeed
	end

	-- Physics ball setup would be handled by client for visuals
	-- Server validates the state change
end

function RollMode:ExitRollMode()
	self.isRolling = false
	self.isActive = false
	self.currentVelocity = Vector3.zero

	local character = self.hero.character
	if not character then return end

	-- Set attribute for network sync
	character:SetAttribute(Constants.ATTRIBUTES.IS_ROLLING, false)

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- Return to normal speed
		humanoid.WalkSpeed = WB_CONFIG.MOVE_SPEED
	end
end

function RollMode:ApplyForce(direction: Vector3, force: number)
	if not self.isRolling then return end

	-- Add force to current velocity
	local addedVelocity = direction.Unit * force
	self.currentVelocity += addedVelocity

	-- Clamp to max velocity
	if self.currentVelocity.Magnitude > self.maxVelocity then
		self.currentVelocity = self.currentVelocity.Unit * self.maxVelocity
	end
end

function RollMode:OnUpdate(deltaTime: number)
	if not self.isRolling then return end

	local character = self.hero.character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	-- Apply friction/deceleration when not actively moving
	if self.currentVelocity.Magnitude > 0.1 then
		local friction = 0.98
		self.currentVelocity *= friction
	else
		self.currentVelocity = Vector3.zero
	end
end

function RollMode:GetVelocity(): Vector3
	return self.currentVelocity
end

function RollMode:IsRolling(): boolean
	return self.isRolling
end

function RollMode:Destroy()
	if self.isRolling then
		self:ExitRollMode()
	end
	BaseAbility.Destroy(self)
end

return RollMode
