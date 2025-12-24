--[[
	CombatService - Handles combat validation and damage processing
	Validates hit detection on the server to prevent cheating
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = require(ReplicatedStorage.Shared)
local Utils = Shared.Utils
local Signal = Utils.Signal
local Constants = Utils.Constants

local CombatService = {}
CombatService.__index = CombatService

function CombatService.new(): any
	local self = setmetatable({}, CombatService)

	self.heroService = nil -- Set via dependency injection
	self.remotes = {}

	-- Events
	self.OnPlayerDamaged = Signal.new()
	self.OnPlayerKilled = Signal.new()

	return self
end

function CombatService:Initialize(heroService: any)
	self.heroService = heroService
	self:CreateRemotes()
	self:SetupEventHandlers()
end

function CombatService:CreateRemotes()
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Combat")

	-- Fire weapon remote
	local fireWeapon = Instance.new("RemoteEvent")
	fireWeapon.Name = Constants.REMOTES.FIRE_WEAPON
	fireWeapon.Parent = remotesFolder
	self.remotes.FireWeapon = fireWeapon

	-- Damage dealt remote (server to client notification)
	local damageDealt = Instance.new("RemoteEvent")
	damageDealt.Name = Constants.REMOTES.DAMAGE_DEALT
	damageDealt.Parent = remotesFolder
	self.remotes.DamageDealt = damageDealt

	-- Player died remote
	local playerDied = Instance.new("RemoteEvent")
	playerDied.Name = Constants.REMOTES.PLAYER_DIED
	playerDied.Parent = remotesFolder
	self.remotes.PlayerDied = playerDied
end

function CombatService:SetupEventHandlers()
	self.remotes.FireWeapon.OnServerEvent:Connect(function(player, targetPosition)
		self:HandleFireWeapon(player, targetPosition)
	end)
end

function CombatService:HandleFireWeapon(player: Player, targetPosition: Vector3)
	local hero = self.heroService:GetHero(player)
	if not hero or not hero.isAlive then return end

	local character = player.Character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	-- Validate the shot on the server
	local heroName = hero.config.name
	local weaponConfig

	if heroName == "Tracer" then
		weaponConfig = Constants.HEROES.TRACER
	elseif heroName == "WreckingBall" then
		weaponConfig = Constants.HEROES.WRECKING_BALL
	else
		return
	end

	-- Check ammo
	local currentAmmo = character:GetAttribute(Constants.ATTRIBUTES.AMMO) or 0
	if currentAmmo <= 0 then return end

	-- Server-side hit detection
	local origin = humanoidRootPart.Position + Vector3.new(0, 1.5, 0)
	local direction = (targetPosition - origin).Unit

	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {character}
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local range = heroName == "Tracer" and weaponConfig.PISTOL_RANGE or weaponConfig.CANNON_RANGE
	local damage = heroName == "Tracer" and weaponConfig.PISTOL_DAMAGE or weaponConfig.CANNON_DAMAGE

	local rayResult = workspace:Raycast(origin, direction * range, raycastParams)

	if rayResult then
		local hitCharacter = rayResult.Instance:FindFirstAncestorOfClass("Model")
		if hitCharacter then
			local targetPlayer = Players:GetPlayerFromCharacter(hitCharacter)
			if targetPlayer and targetPlayer ~= player then
				self:ApplyDamage(targetPlayer, damage, player)
			end
		end
	end

	-- Consume ammo on server
	character:SetAttribute(Constants.ATTRIBUTES.AMMO, currentAmmo - 1)
end

function CombatService:ApplyDamage(targetPlayer: Player, damage: number, attackerPlayer: Player?)
	local targetHero = self.heroService:GetHero(targetPlayer)
	if not targetHero or not targetHero.isAlive then return end

	targetHero:TakeDamage(damage, attackerPlayer)

	-- Notify clients
	self.remotes.DamageDealt:FireClient(targetPlayer, damage, attackerPlayer)
	if attackerPlayer then
		self.remotes.DamageDealt:FireClient(attackerPlayer, damage, targetPlayer)
	end

	self.OnPlayerDamaged:Fire(targetPlayer, damage, attackerPlayer)

	-- Check for kill
	if targetHero:GetHealth() <= 0 then
		self:HandlePlayerKill(targetPlayer, attackerPlayer)
	end
end

function CombatService:HandlePlayerKill(victimPlayer: Player, killerPlayer: Player?)
	self.remotes.PlayerDied:FireAllClients(victimPlayer, killerPlayer)
	self.OnPlayerKilled:Fire(victimPlayer, killerPlayer)

	-- Respawn after delay
	task.delay(Constants.GAME.RESPAWN_TIME, function()
		self.heroService:RespawnPlayer(victimPlayer)
	end)
end

function CombatService:ValidateHit(attacker: Player, victim: Player, hitPosition: Vector3): boolean
	-- Server-side hit validation
	local attackerCharacter = attacker.Character
	local victimCharacter = victim.Character

	if not attackerCharacter or not victimCharacter then
		return false
	end

	local attackerRoot = attackerCharacter:FindFirstChild("HumanoidRootPart")
	local victimRoot = victimCharacter:FindFirstChild("HumanoidRootPart")

	if not attackerRoot or not victimRoot then
		return false
	end

	-- Check if victim is at the reported hit position (with tolerance for latency)
	local tolerance = 10 -- studs
	local victimPosition = victimRoot.Position
	local distance = (hitPosition - victimPosition).Magnitude

	if distance > tolerance then
		warn("CombatService: Hit validation failed - position mismatch")
		return false
	end

	-- Check if attacker has line of sight
	local raycastParams = RaycastParams.new()
	raycastParams.FilterDescendantsInstances = {attackerCharacter}
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local direction = (victimPosition - attackerRoot.Position).Unit
	local rayDistance = (victimPosition - attackerRoot.Position).Magnitude
	local rayResult = workspace:Raycast(attackerRoot.Position, direction * rayDistance, raycastParams)

	if rayResult and rayResult.Instance:IsDescendantOf(victimCharacter) then
		return true
	end

	return false
end

function CombatService:Destroy()
	for _, remote in self.remotes do
		remote:Destroy()
	end
	table.clear(self.remotes)

	self.OnPlayerDamaged:Destroy()
	self.OnPlayerKilled:Destroy()
end

return CombatService
