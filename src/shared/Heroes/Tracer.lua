--[[
	Tracer - Fast, agile damage hero
	Abilities: Blink (teleport), Recall (time travel), Pulse Pistols
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local BaseHero = require(script.Parent.BaseHero)
local Blink = require(ReplicatedStorage.Shared.Abilities.Blink)
local Recall = require(ReplicatedStorage.Shared.Abilities.Recall)
local PulsePistols = require(ReplicatedStorage.Shared.Abilities.PulsePistols)

local Tracer = {}
Tracer.__index = Tracer
setmetatable(Tracer, BaseHero)

local TRACER_CONFIG = Constants.HEROES.TRACER

function Tracer.new(player: Player): any
	local config = {
		name = TRACER_CONFIG.NAME,
		maxHealth = TRACER_CONFIG.MAX_HEALTH,
		armor = 0,
		moveSpeed = TRACER_CONFIG.MOVE_SPEED,
		maxAmmo = TRACER_CONFIG.PISTOL_MAGAZINE_SIZE,
		reloadTime = TRACER_CONFIG.PISTOL_RELOAD_TIME,
	}

	local self = setmetatable(BaseHero.new(player, config), Tracer)
	return self
end

function Tracer:InitializeAbilities()
	-- Create abilities
	self.abilities.Blink = Blink.new(self)
	self.abilities.Recall = Recall.new(self)
	self.abilities.PulsePistols = PulsePistols.new(self)

	-- Set up ability connections
	self.abilities.Blink.OnActivated:Connect(function()
		-- Trigger blink visual effects (handled by client)
	end)

	self.abilities.Recall.OnActivated:Connect(function()
		-- Trigger recall visual effects (handled by client)
	end)

	self.abilities.PulsePistols.OnFired:Connect(function(hitData)
		-- Trigger muzzle flash and tracer effects (handled by client)
	end)

	-- Initialize blink charges attribute
	if self.character then
		self.character:SetAttribute(Constants.ATTRIBUTES.BLINK_CHARGES, TRACER_CONFIG.BLINK_CHARGES)
	end
end

function Tracer:Blink(direction: Vector3?): boolean
	return self:UseAbility("Blink", direction)
end

function Tracer:Recall(): boolean
	return self:UseAbility("Recall")
end

function Tracer:FirePistols(targetPosition: Vector3): any
	local pistols = self.abilities.PulsePistols
	if pistols then
		return pistols:Fire(targetPosition)
	end
	return nil
end

function Tracer:StartFiring()
	local pistols = self.abilities.PulsePistols
	if pistols then
		pistols:StartFiring()
	end
end

function Tracer:StopFiring()
	local pistols = self.abilities.PulsePistols
	if pistols then
		pistols:StopFiring()
	end
end

function Tracer:IsFiring(): boolean
	local pistols = self.abilities.PulsePistols
	return pistols and pistols.isFiring or false
end

function Tracer:GetBlinkCharges(): number
	local blink = self.abilities.Blink
	if blink then
		return blink:GetCharges()
	end
	return 0
end

function Tracer:GetRecallCooldown(): number
	local recall = self.abilities.Recall
	if recall then
		return recall.cooldownRemaining
	end
	return 0
end

return Tracer
