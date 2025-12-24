--[[
	GrapplingHook - Wrecking Ball's mobility ability
	Launches a grappling hook to swing and gain momentum
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local Signal = Utils.Signal
local BaseAbility = require(script.Parent.BaseAbility)

local GrapplingHook = {}
GrapplingHook.__index = GrapplingHook
setmetatable(GrapplingHook, BaseAbility)

local WB_CONFIG = Constants.HEROES.WRECKING_BALL

function GrapplingHook.new(hero: any): any
	local config = {
		name = "GrapplingHook",
		cooldown = WB_CONFIG.GRAPPLE_COOLDOWN,
		duration = WB_CONFIG.GRAPPLE_MAX_DURATION,
	}

	local self = setmetatable(BaseAbility.new(hero, config), GrapplingHook)

	self.range = WB_CONFIG.GRAPPLE_RANGE
	self.speed = WB_CONFIG.GRAPPLE_SPEED
	self.swingForce = WB_CONFIG.GRAPPLE_SWING_FORCE
	self.maxDuration = WB_CONFIG.GRAPPLE_MAX_DURATION

	self.isGrappling = false
	self.grapplePoint = nil
	self.ropeLength = 0
	self.grappleStartTime = 0

	-- Events
	self.OnGrappleAttach = Signal.new()
	self.OnGrappleDetach = Signal.new()
	self.OnSwing = Signal.new()

	return self
end

function GrapplingHook:CanActivate(): boolean
	if not self.hero.isAlive then return false end

	-- Can detach if already grappling
	if self.isGrappling then
		return true
	end

	-- Check cooldown for new grapple
	return self.cooldownRemaining <= 0
end

function GrapplingHook:OnActivate(targetPosition: Vector3?)
	if self.isGrappling then
		self:Detach()
		return
	end

	if not targetPosition then
		return
	end

	local character = self.hero.character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	local origin = humanoidRootPart.Position

	-- Calculate direction to target
	local direction = (targetPosition - origin).Unit

	-- Raycast to find grapple point
	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local rayResult = workspace:Raycast(origin, direction * self.range, raycastParams)

	if rayResult then
		self:Attach(rayResult.Position)
	end
end

function GrapplingHook:Attach(point: Vector3)
	local character = self.hero.character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	self.isGrappling = true
	self.isActive = true
	self.grapplePoint = point
	self.ropeLength = (point - humanoidRootPart.Position).Magnitude
	self.grappleStartTime = tick()

	self.OnGrappleAttach:Fire(point)

	-- Auto-detach after max duration
	task.delay(self.maxDuration, function()
		if self.isGrappling then
			self:Detach()
		end
	end)
end

function GrapplingHook:Detach()
	if not self.isGrappling then return end

	self.isGrappling = false
	self.isActive = false

	local detachPoint = self.grapplePoint
	self.grapplePoint = nil
	self.ropeLength = 0

	-- Start cooldown after detaching
	self.cooldownRemaining = self.config.cooldown

	self.OnGrappleDetach:Fire(detachPoint)
end

function GrapplingHook:OnUpdate(deltaTime: number)
	if not self.isGrappling then return end

	local character = self.hero.character
	if not character then
		self:Detach()
		return
	end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		self:Detach()
		return
	end

	-- Check if still within rope length (allow some slack)
	local currentDistance = (self.grapplePoint - humanoidRootPart.Position).Magnitude
	local maxRopeLength = self.ropeLength * 1.5 -- Allow 50% stretch before breaking

	if currentDistance > maxRopeLength then
		self:Detach()
		return
	end

	-- Apply swing physics
	self:ApplySwingForce(humanoidRootPart, deltaTime)
end

function GrapplingHook:ApplySwingForce(rootPart: BasePart, deltaTime: number)
	if not self.grapplePoint then return end

	local position = rootPart.Position
	local toGrapple = self.grapplePoint - position
	local distance = toGrapple.Magnitude

	-- Apply tension force if beyond rope length
	if distance > self.ropeLength then
		local tensionDirection = toGrapple.Unit
		local tensionMagnitude = (distance - self.ropeLength) * self.swingForce

		-- Apply force towards grapple point
		local tensionForce = tensionDirection * tensionMagnitude

		-- Get the RollMode ability to apply force
		local rollMode = self.hero:GetAbility("RollMode")
		if rollMode and rollMode:IsRolling() then
			rollMode:ApplyForce(tensionDirection, tensionMagnitude * deltaTime)
		end

		self.OnSwing:Fire(tensionForce)
	end
end

function GrapplingHook:GetGrapplePoint(): Vector3?
	return self.grapplePoint
end

function GrapplingHook:IsGrappling(): boolean
	return self.isGrappling
end

function GrapplingHook:GetRopeLength(): number
	return self.ropeLength
end

function GrapplingHook:Destroy()
	if self.isGrappling then
		self:Detach()
	end

	self.OnGrappleAttach:Destroy()
	self.OnGrappleDetach:Destroy()
	self.OnSwing:Destroy()

	BaseAbility.Destroy(self)
end

return GrapplingHook
