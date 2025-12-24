--[[
	BaseHero - Abstract base class for all heroes
	Uses OOP pattern with attributes for state management
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Signal = Utils.Signal
local Constants = Utils.Constants

local BaseHero = {}
BaseHero.__index = BaseHero

export type HeroConfig = {
	name: string,
	maxHealth: number,
	armor: number?,
	moveSpeed: number,
	maxAmmo: number,
	reloadTime: number,
}

export type BaseHero = {
	player: Player,
	character: Model?,
	config: HeroConfig,
	abilities: { [string]: any },
	isAlive: boolean,

	-- Events
	OnDamaged: Signal.Signal<number, Player?>,
	OnDeath: Signal.Signal<Player?>,
	OnAbilityUsed: Signal.Signal<string>,
	OnReload: Signal.Signal<>,

	-- Methods
	Initialize: (self: BaseHero, character: Model) -> (),
	TakeDamage: (self: BaseHero, amount: number, attacker: Player?) -> (),
	Heal: (self: BaseHero, amount: number) -> (),
	Die: (self: BaseHero, killer: Player?) -> (),
	Reload: (self: BaseHero) -> (),
	UseAbility: (self: BaseHero, abilityName: string, ...any) -> boolean,
	GetHealth: (self: BaseHero) -> number,
	GetAmmo: (self: BaseHero) -> number,
	Destroy: (self: BaseHero) -> (),
}

function BaseHero.new(player: Player, config: HeroConfig): BaseHero
	local self = setmetatable({}, BaseHero)

	self.player = player
	self.character = nil
	self.config = config
	self.abilities = {}
	self.isAlive = false
	self.isReloading = false

	-- Create signals
	self.OnDamaged = Signal.new()
	self.OnDeath = Signal.new()
	self.OnAbilityUsed = Signal.new()
	self.OnReload = Signal.new()

	-- Connections for cleanup
	self._connections = {}

	return self
end

function BaseHero:Initialize(character: Model)
	self.character = character
	self.isAlive = true

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		warn("BaseHero: No humanoid found in character")
		return
	end

	-- Set up attributes using Attributes system
	character:SetAttribute(Constants.ATTRIBUTES.HEALTH, self.config.maxHealth)
	character:SetAttribute(Constants.ATTRIBUTES.MAX_HEALTH, self.config.maxHealth)
	character:SetAttribute(Constants.ATTRIBUTES.ARMOR, self.config.armor or 0)
	character:SetAttribute(Constants.ATTRIBUTES.AMMO, self.config.maxAmmo)
	character:SetAttribute(Constants.ATTRIBUTES.MAX_AMMO, self.config.maxAmmo)
	character:SetAttribute(Constants.ATTRIBUTES.HERO_NAME, self.config.name)

	-- Set movement speed
	humanoid.WalkSpeed = self.config.moveSpeed

	-- Connect humanoid death
	local deathConnection = humanoid.Died:Connect(function()
		self:Die(nil)
	end)
	table.insert(self._connections, deathConnection)

	-- Initialize abilities (override in subclass)
	self:InitializeAbilities()
end

function BaseHero:InitializeAbilities()
	-- Override in subclass to set up hero-specific abilities
end

function BaseHero:TakeDamage(amount: number, attacker: Player?)
	if not self.isAlive or not self.character then return end

	local currentArmor = self.character:GetAttribute(Constants.ATTRIBUTES.ARMOR) or 0
	local currentHealth = self.character:GetAttribute(Constants.ATTRIBUTES.HEALTH) or 0

	-- Apply damage to armor first
	local remainingDamage = amount
	if currentArmor > 0 then
		local armorDamage = math.min(currentArmor, remainingDamage)
		currentArmor -= armorDamage
		remainingDamage -= armorDamage
		self.character:SetAttribute(Constants.ATTRIBUTES.ARMOR, currentArmor)
	end

	-- Apply remaining damage to health
	if remainingDamage > 0 then
		currentHealth = math.max(0, currentHealth - remainingDamage)
		self.character:SetAttribute(Constants.ATTRIBUTES.HEALTH, currentHealth)
	end

	self.OnDamaged:Fire(amount, attacker)

	if currentHealth <= 0 then
		self:Die(attacker)
	end
end

function BaseHero:Heal(amount: number)
	if not self.isAlive or not self.character then return end

	local currentHealth = self.character:GetAttribute(Constants.ATTRIBUTES.HEALTH) or 0
	local maxHealth = self.character:GetAttribute(Constants.ATTRIBUTES.MAX_HEALTH) or self.config.maxHealth

	local newHealth = math.min(maxHealth, currentHealth + amount)
	self.character:SetAttribute(Constants.ATTRIBUTES.HEALTH, newHealth)
end

function BaseHero:Die(killer: Player?)
	if not self.isAlive then return end

	self.isAlive = false
	self.OnDeath:Fire(killer)

	-- Kill the humanoid if still alive
	if self.character then
		local humanoid = self.character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end
end

function BaseHero:Reload()
	if not self.character or self.isReloading then return end

	local currentAmmo = self.character:GetAttribute(Constants.ATTRIBUTES.AMMO) or 0
	local maxAmmo = self.character:GetAttribute(Constants.ATTRIBUTES.MAX_AMMO) or self.config.maxAmmo

	if currentAmmo >= maxAmmo then return end

	self.isReloading = true
	self.OnReload:Fire()

	task.delay(self.config.reloadTime, function()
		if self.character and self.isAlive then
			self.character:SetAttribute(Constants.ATTRIBUTES.AMMO, maxAmmo)
		end
		self.isReloading = false
	end)
end

function BaseHero:ConsumeAmmo(amount: number): boolean
	if not self.character then return false end

	local currentAmmo = self.character:GetAttribute(Constants.ATTRIBUTES.AMMO) or 0

	if currentAmmo < amount then
		return false
	end

	self.character:SetAttribute(Constants.ATTRIBUTES.AMMO, currentAmmo - amount)
	return true
end

function BaseHero:UseAbility(abilityName: string, ...: any): boolean
	local ability = self.abilities[abilityName]
	if not ability then
		warn("BaseHero: Ability not found: " .. abilityName)
		return false
	end

	if not ability:CanActivate() then
		return false
	end

	local success = ability:Activate(...)
	if success then
		self.OnAbilityUsed:Fire(abilityName)
	end

	return success
end

function BaseHero:GetHealth(): number
	if not self.character then return 0 end
	return self.character:GetAttribute(Constants.ATTRIBUTES.HEALTH) or 0
end

function BaseHero:GetAmmo(): number
	if not self.character then return 0 end
	return self.character:GetAttribute(Constants.ATTRIBUTES.AMMO) or 0
end

function BaseHero:GetAbility(name: string): any
	return self.abilities[name]
end

function BaseHero:Update(deltaTime: number)
	-- Update all abilities
	for _, ability in self.abilities do
		if ability.Update then
			ability:Update(deltaTime)
		end
	end
end

function BaseHero:Destroy()
	-- Clean up connections
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)

	-- Destroy abilities
	for _, ability in self.abilities do
		if ability.Destroy then
			ability:Destroy()
		end
	end
	table.clear(self.abilities)

	-- Destroy signals
	self.OnDamaged:Destroy()
	self.OnDeath:Destroy()
	self.OnAbilityUsed:Destroy()
	self.OnReload:Destroy()
end

return BaseHero
