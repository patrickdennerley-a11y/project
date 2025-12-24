--[[
	Blink - Tracer's teleport ability
	Teleports a short distance in the direction of movement
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local BaseAbility = require(script.Parent.BaseAbility)

local Blink = {}
Blink.__index = Blink
setmetatable(Blink, BaseAbility)

local TRACER_CONFIG = Constants.HEROES.TRACER

function Blink.new(hero: any): any
	local config = {
		name = "Blink",
		cooldown = TRACER_CONFIG.BLINK_COOLDOWN,
		maxCharges = TRACER_CONFIG.BLINK_CHARGES,
		chargeRechargeTime = TRACER_CONFIG.BLINK_RECHARGE_TIME,
	}

	local self = setmetatable(BaseAbility.new(hero, config), Blink)
	self.blinkDistance = TRACER_CONFIG.BLINK_DISTANCE

	return self
end

function Blink:OnActivate(direction: Vector3?)
	local character = self.hero.character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	-- Determine blink direction
	local blinkDirection: Vector3

	if direction and direction.Magnitude > 0 then
		-- Use provided direction (from input)
		blinkDirection = direction.Unit
	else
		-- Default to facing direction
		blinkDirection = humanoidRootPart.CFrame.LookVector
	end

	-- Calculate target position
	local startPosition = humanoidRootPart.Position
	local targetPosition = startPosition + (blinkDirection * self.blinkDistance)

	-- Perform raycast to check for obstacles
	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local rayResult = workspace:Raycast(startPosition, blinkDirection * self.blinkDistance, raycastParams)

	if rayResult then
		-- Stop short of the obstacle
		targetPosition = rayResult.Position - (blinkDirection * 2)
	end

	-- Ensure we don't blink into the ground
	local groundCheck = workspace:Raycast(targetPosition + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), raycastParams)

	if groundCheck then
		targetPosition = groundCheck.Position + Vector3.new(0, 3, 0)
	end

	-- Perform the blink (teleport)
	humanoidRootPart.CFrame = CFrame.new(targetPosition) * CFrame.Angles(0, math.atan2(-blinkDirection.X, -blinkDirection.Z), 0)

	-- Update blink charges attribute for UI
	if character then
		character:SetAttribute(Constants.ATTRIBUTES.BLINK_CHARGES, self.charges)
	end
end

function Blink:OnUpdate(deltaTime: number)
	-- Update the attribute for UI display
	local character = self.hero.character
	if character then
		character:SetAttribute(Constants.ATTRIBUTES.BLINK_CHARGES, self.charges)
	end
end

return Blink
