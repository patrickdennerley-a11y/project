--[[
	PulsePistols - Tracer's primary weapon
	Rapid-fire, short-range automatic pistols with spread
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local Signal = Utils.Signal

local PulsePistols = {}
PulsePistols.__index = PulsePistols

local TRACER_CONFIG = Constants.HEROES.TRACER

function PulsePistols.new(hero: any): any
	local self = setmetatable({}, PulsePistols)

	self.hero = hero
	self.damage = TRACER_CONFIG.PISTOL_DAMAGE
	self.fireRate = TRACER_CONFIG.PISTOL_FIRE_RATE
	self.magazineSize = TRACER_CONFIG.PISTOL_MAGAZINE_SIZE
	self.reloadTime = TRACER_CONFIG.PISTOL_RELOAD_TIME
	self.range = TRACER_CONFIG.PISTOL_RANGE
	self.spread = TRACER_CONFIG.PISTOL_SPREAD

	self.isFiring = false
	self.lastFireTime = 0
	self.fireInterval = 1 / self.fireRate

	-- Events
	self.OnFired = Signal.new()
	self.OnHit = Signal.new()
	self.OnReloadStart = Signal.new()
	self.OnReloadComplete = Signal.new()

	return self
end

function PulsePistols:CanFire(): boolean
	if not self.hero.isAlive then return false end
	if self.hero.isReloading then return false end

	local ammo = self.hero:GetAmmo()
	if ammo <= 0 then return false end

	local currentTime = tick()
	if currentTime - self.lastFireTime < self.fireInterval then
		return false
	end

	return true
end

function PulsePistols:Fire(targetPosition: Vector3): {any}?
	if not self:CanFire() then return nil end

	local character = self.hero.character
	if not character then return nil end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return nil end

	-- Consume ammo
	if not self.hero:ConsumeAmmo(1) then
		return nil
	end

	self.lastFireTime = tick()

	-- Calculate fire direction with spread
	local origin = humanoidRootPart.Position + Vector3.new(0, 1.5, 0)
	local baseDirection = (targetPosition - origin).Unit

	-- Apply random spread
	local spreadRadians = math.rad(self.spread)
	local randomSpread = CFrame.Angles(
		(math.random() - 0.5) * spreadRadians,
		(math.random() - 0.5) * spreadRadians,
		0
	)
	local fireDirection = (CFrame.new(Vector3.zero, baseDirection) * randomSpread).LookVector

	-- Perform raycast for hit detection
	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local rayResult = workspace:Raycast(origin, fireDirection * self.range, raycastParams)

	local hitData = {
		origin = origin,
		direction = fireDirection,
		hit = nil,
		hitPosition = origin + fireDirection * self.range,
		hitNormal = Vector3.yAxis,
		damage = self.damage,
	}

	if rayResult then
		hitData.hit = rayResult.Instance
		hitData.hitPosition = rayResult.Position
		hitData.hitNormal = rayResult.Normal

		-- Check if we hit a character
		local hitCharacter = rayResult.Instance:FindFirstAncestorOfClass("Model")
		if hitCharacter then
			local humanoid = hitCharacter:FindFirstChildOfClass("Humanoid")
			if humanoid then
				hitData.hitCharacter = hitCharacter
				hitData.hitHumanoid = humanoid
				self.OnHit:Fire(hitData)
			end
		end
	end

	self.OnFired:Fire(hitData)

	-- Auto-reload if magazine is empty
	local remainingAmmo = self.hero:GetAmmo()
	if remainingAmmo <= 0 then
		self.hero:Reload()
	end

	return hitData
end

function PulsePistols:StartFiring()
	self.isFiring = true
end

function PulsePistols:StopFiring()
	self.isFiring = false
end

function PulsePistols:Update(deltaTime: number)
	-- Continuous firing handled by input controller
end

function PulsePistols:Destroy()
	self.OnFired:Destroy()
	self.OnHit:Destroy()
	self.OnReloadStart:Destroy()
	self.OnReloadComplete:Destroy()
end

return PulsePistols
