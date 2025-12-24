--[[
	QuadCannons - Wrecking Ball's primary weapon
	Automatic assault cannons with moderate spread
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local Signal = Utils.Signal

local QuadCannons = {}
QuadCannons.__index = QuadCannons

local WB_CONFIG = Constants.HEROES.WRECKING_BALL

function QuadCannons.new(hero: any): any
	local self = setmetatable({}, QuadCannons)

	self.hero = hero
	self.damage = WB_CONFIG.CANNON_DAMAGE
	self.fireRate = WB_CONFIG.CANNON_FIRE_RATE
	self.magazineSize = WB_CONFIG.CANNON_MAGAZINE_SIZE
	self.reloadTime = WB_CONFIG.CANNON_RELOAD_TIME
	self.range = WB_CONFIG.CANNON_RANGE
	self.spread = WB_CONFIG.CANNON_SPREAD

	self.isFiring = false
	self.lastFireTime = 0
	self.fireInterval = 1 / self.fireRate
	self.barrelIndex = 0 -- For alternating barrel fire effect

	-- Events
	self.OnFired = Signal.new()
	self.OnHit = Signal.new()
	self.OnReloadStart = Signal.new()
	self.OnReloadComplete = Signal.new()

	return self
end

function QuadCannons:CanFire(): boolean
	if not self.hero.isAlive then return false end
	if self.hero.isReloading then return false end

	-- Check if in roll mode (can't fire while rolling)
	local rollMode = self.hero:GetAbility("RollMode")
	if rollMode and rollMode:IsRolling() then
		return false
	end

	local ammo = self.hero:GetAmmo()
	if ammo <= 0 then return false end

	local currentTime = tick()
	if currentTime - self.lastFireTime < self.fireInterval then
		return false
	end

	return true
end

function QuadCannons:Fire(targetPosition: Vector3): {any}?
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
	self.barrelIndex = (self.barrelIndex + 1) % 4 -- Cycle through 4 barrels

	-- Calculate fire origin based on barrel
	local barrelOffsets = {
		Vector3.new(0.5, 1.5, 0),
		Vector3.new(-0.5, 1.5, 0),
		Vector3.new(0.5, 1, 0),
		Vector3.new(-0.5, 1, 0),
	}
	local barrelOffset = barrelOffsets[self.barrelIndex + 1]
	local origin = humanoidRootPart.Position + humanoidRootPart.CFrame:VectorToWorldSpace(barrelOffset)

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
		barrelIndex = self.barrelIndex,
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

function QuadCannons:StartFiring()
	self.isFiring = true
end

function QuadCannons:StopFiring()
	self.isFiring = false
end

function QuadCannons:Update(deltaTime: number)
	-- Continuous firing handled by input controller
end

function QuadCannons:Destroy()
	self.OnFired:Destroy()
	self.OnHit:Destroy()
	self.OnReloadStart:Destroy()
	self.OnReloadComplete:Destroy()
end

return QuadCannons
