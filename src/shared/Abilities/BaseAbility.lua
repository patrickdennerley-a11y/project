--[[
	BaseAbility - Abstract base class for all abilities
	Handles cooldowns, charges, and activation logic
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Signal = Utils.Signal

local BaseAbility = {}
BaseAbility.__index = BaseAbility

export type AbilityConfig = {
	name: string,
	cooldown: number,
	maxCharges: number?,
	chargeRechargeTime: number?,
	duration: number?,
}

export type BaseAbility = {
	hero: any,
	config: AbilityConfig,
	isActive: boolean,
	cooldownRemaining: number,
	charges: number,
	chargeRechargeTimer: number,

	OnActivated: Signal.Signal<>,
	OnDeactivated: Signal.Signal<>,
	OnCooldownComplete: Signal.Signal<>,

	CanActivate: (self: BaseAbility) -> boolean,
	Activate: (self: BaseAbility, ...any) -> boolean,
	Deactivate: (self: BaseAbility) -> (),
	Update: (self: BaseAbility, deltaTime: number) -> (),
	Destroy: (self: BaseAbility) -> (),
}

function BaseAbility.new(hero: any, config: AbilityConfig): BaseAbility
	local self = setmetatable({}, BaseAbility)

	self.hero = hero
	self.config = config
	self.isActive = false
	self.cooldownRemaining = 0
	self.charges = config.maxCharges or 1
	self.maxCharges = config.maxCharges or 1
	self.chargeRechargeTimer = 0

	self.OnActivated = Signal.new()
	self.OnDeactivated = Signal.new()
	self.OnCooldownComplete = Signal.new()

	return self
end

function BaseAbility:CanActivate(): boolean
	if not self.hero.isAlive then
		return false
	end

	-- Check if using charge system
	if self.maxCharges > 1 then
		return self.charges > 0
	end

	-- Check cooldown
	return self.cooldownRemaining <= 0 and not self.isActive
end

function BaseAbility:Activate(...: any): boolean
	if not self:CanActivate() then
		return false
	end

	-- Consume a charge if using charge system
	if self.maxCharges > 1 then
		self.charges -= 1
		-- Start recharge timer if not already recharging
		if self.chargeRechargeTimer <= 0 then
			self.chargeRechargeTimer = self.config.chargeRechargeTime or self.config.cooldown
		end
	else
		self.cooldownRemaining = self.config.cooldown
	end

	self.isActive = true
	self.OnActivated:Fire()

	-- Override in subclass to implement ability logic
	self:OnActivate(...)

	-- Auto-deactivate if ability has a duration
	if self.config.duration then
		task.delay(self.config.duration, function()
			if self.isActive then
				self:Deactivate()
			end
		end)
	else
		-- Instant abilities deactivate immediately
		self.isActive = false
	end

	return true
end

function BaseAbility:OnActivate(...: any)
	-- Override in subclass
end

function BaseAbility:Deactivate()
	if not self.isActive then return end

	self.isActive = false
	self.OnDeactivated:Fire()

	-- Override in subclass
	self:OnDeactivate()
end

function BaseAbility:OnDeactivate()
	-- Override in subclass
end

function BaseAbility:Update(deltaTime: number)
	-- Update cooldown
	if self.cooldownRemaining > 0 then
		self.cooldownRemaining = math.max(0, self.cooldownRemaining - deltaTime)
		if self.cooldownRemaining <= 0 then
			self.OnCooldownComplete:Fire()
		end
	end

	-- Update charge recharge
	if self.maxCharges > 1 and self.charges < self.maxCharges then
		self.chargeRechargeTimer -= deltaTime
		if self.chargeRechargeTimer <= 0 then
			self.charges += 1
			if self.charges < self.maxCharges then
				self.chargeRechargeTimer = self.config.chargeRechargeTime or self.config.cooldown
			else
				self.chargeRechargeTimer = 0
			end
		end
	end

	-- Override in subclass for custom update logic
	self:OnUpdate(deltaTime)
end

function BaseAbility:OnUpdate(deltaTime: number)
	-- Override in subclass
end

function BaseAbility:GetCooldownPercent(): number
	if self.config.cooldown <= 0 then return 1 end
	return 1 - (self.cooldownRemaining / self.config.cooldown)
end

function BaseAbility:GetCharges(): number
	return self.charges
end

function BaseAbility:Destroy()
	self.OnActivated:Destroy()
	self.OnDeactivated:Destroy()
	self.OnCooldownComplete:Destroy()
end

return BaseAbility
