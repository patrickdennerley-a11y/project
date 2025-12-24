--[[
	WreckingBall - Tank hero with high mobility
	Abilities: Roll Mode, Grappling Hook, Quad Cannons
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local BaseHero = require(script.Parent.BaseHero)
local RollMode = require(ReplicatedStorage.Shared.Abilities.RollMode)
local GrapplingHook = require(ReplicatedStorage.Shared.Abilities.GrapplingHook)
local QuadCannons = require(ReplicatedStorage.Shared.Abilities.QuadCannons)

local WreckingBall = {}
WreckingBall.__index = WreckingBall
setmetatable(WreckingBall, BaseHero)

local WB_CONFIG = Constants.HEROES.WRECKING_BALL

function WreckingBall.new(player: Player): any
	local config = {
		name = WB_CONFIG.NAME,
		maxHealth = WB_CONFIG.MAX_HEALTH,
		armor = WB_CONFIG.ARMOR,
		moveSpeed = WB_CONFIG.MOVE_SPEED,
		maxAmmo = WB_CONFIG.CANNON_MAGAZINE_SIZE,
		reloadTime = WB_CONFIG.CANNON_RELOAD_TIME,
	}

	local self = setmetatable(BaseHero.new(player, config), WreckingBall)
	return self
end

function WreckingBall:InitializeAbilities()
	-- Create abilities
	self.abilities.RollMode = RollMode.new(self)
	self.abilities.GrapplingHook = GrapplingHook.new(self)
	self.abilities.QuadCannons = QuadCannons.new(self)

	-- Set up ability connections
	self.abilities.RollMode.OnActivated:Connect(function()
		-- Trigger roll mode visual effects (handled by client)
	end)

	self.abilities.RollMode.OnDeactivated:Connect(function()
		-- Exit roll mode visuals
	end)

	self.abilities.GrapplingHook.OnGrappleAttach:Connect(function(point)
		-- Create rope visual (handled by client)
	end)

	self.abilities.GrapplingHook.OnGrappleDetach:Connect(function()
		-- Remove rope visual
	end)

	self.abilities.QuadCannons.OnFired:Connect(function(hitData)
		-- Trigger muzzle flash and tracer effects (handled by client)
	end)

	-- Initialize rolling attribute
	if self.character then
		self.character:SetAttribute(Constants.ATTRIBUTES.IS_ROLLING, false)
	end
end

function WreckingBall:ToggleRollMode(): boolean
	return self:UseAbility("RollMode")
end

function WreckingBall:Grapple(targetPosition: Vector3): boolean
	return self:UseAbility("GrapplingHook", targetPosition)
end

function WreckingBall:DetachGrapple()
	local grapple = self.abilities.GrapplingHook
	if grapple and grapple:IsGrappling() then
		grapple:Detach()
	end
end

function WreckingBall:FireCannons(targetPosition: Vector3): any
	local cannons = self.abilities.QuadCannons
	if cannons then
		return cannons:Fire(targetPosition)
	end
	return nil
end

function WreckingBall:StartFiring()
	local cannons = self.abilities.QuadCannons
	if cannons then
		cannons:StartFiring()
	end
end

function WreckingBall:StopFiring()
	local cannons = self.abilities.QuadCannons
	if cannons then
		cannons:StopFiring()
	end
end

function WreckingBall:IsFiring(): boolean
	local cannons = self.abilities.QuadCannons
	return cannons and cannons.isFiring or false
end

function WreckingBall:IsRolling(): boolean
	local rollMode = self.abilities.RollMode
	return rollMode and rollMode:IsRolling() or false
end

function WreckingBall:IsGrappling(): boolean
	local grapple = self.abilities.GrapplingHook
	return grapple and grapple:IsGrappling() or false
end

function WreckingBall:GetGrapplePoint(): Vector3?
	local grapple = self.abilities.GrapplingHook
	if grapple then
		return grapple:GetGrapplePoint()
	end
	return nil
end

function WreckingBall:ApplyRollForce(direction: Vector3, force: number)
	local rollMode = self.abilities.RollMode
	if rollMode and rollMode:IsRolling() then
		rollMode:ApplyForce(direction, force)
	end
end

return WreckingBall
