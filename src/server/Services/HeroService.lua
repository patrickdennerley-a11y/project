--[[
	HeroService - Manages hero spawning and state
	Handles hero selection and character setup
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = require(ReplicatedStorage.Shared)
local Utils = Shared.Utils
local Heroes = Shared.Heroes
local Signal = Utils.Signal
local Constants = Utils.Constants

local HeroService = {}
HeroService.__index = HeroService

function HeroService.new(): any
	local self = setmetatable({}, HeroService)

	self.playerHeroes = {} :: {[Player]: any}
	self.playerTeams = {} :: {[Player]: string}
	self.remotes = {}

	-- Events
	self.OnHeroSpawned = Signal.new()
	self.OnHeroDestroyed = Signal.new()
	self.OnHeroSelected = Signal.new()

	return self
end

function HeroService:Initialize()
	self:CreateRemotes()
	self:SetupEventHandlers()
	self:SetupPlayerConnections()
end

function HeroService:CreateRemotes()
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hero")

	-- Select hero remote
	local selectHero = Instance.new("RemoteEvent")
	selectHero.Name = Constants.REMOTES.SELECT_HERO
	selectHero.Parent = remotesFolder
	self.remotes.SelectHero = selectHero

	-- Hero spawned remote
	local heroSpawned = Instance.new("RemoteEvent")
	heroSpawned.Name = Constants.REMOTES.HERO_SPAWNED
	heroSpawned.Parent = remotesFolder
	self.remotes.HeroSpawned = heroSpawned

	-- Use ability remote
	local useAbility = Instance.new("RemoteEvent")
	useAbility.Name = Constants.REMOTES.USE_ABILITY
	useAbility.Parent = remotesFolder
	self.remotes.UseAbility = useAbility

	-- Ability state changed remote
	local abilityStateChanged = Instance.new("RemoteEvent")
	abilityStateChanged.Name = Constants.REMOTES.ABILITY_STATE_CHANGED
	abilityStateChanged.Parent = remotesFolder
	self.remotes.AbilityStateChanged = abilityStateChanged
end

function HeroService:SetupEventHandlers()
	self.remotes.SelectHero.OnServerEvent:Connect(function(player, heroName)
		self:HandleHeroSelection(player, heroName)
	end)

	self.remotes.UseAbility.OnServerEvent:Connect(function(player, abilityName, ...)
		self:HandleAbilityUse(player, abilityName, ...)
	end)
end

function HeroService:SetupPlayerConnections()
	Players.PlayerAdded:Connect(function(player)
		self:OnPlayerJoined(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self:OnPlayerLeaving(player)
	end)

	-- Handle existing players
	for _, player in Players:GetPlayers() do
		self:OnPlayerJoined(player)
	end
end

function HeroService:OnPlayerJoined(player: Player)
	-- Assign team (simple alternating assignment)
	local attackerCount = 0
	local defenderCount = 0

	for _, team in self.playerTeams do
		if team == Constants.TEAMS.ATTACKER then
			attackerCount += 1
		else
			defenderCount += 1
		end
	end

	local team = attackerCount <= defenderCount and Constants.TEAMS.ATTACKER or Constants.TEAMS.DEFENDER
	self.playerTeams[player] = team

	-- Set up character handling
	player.CharacterAdded:Connect(function(character)
		self:OnCharacterAdded(player, character)
	end)

	-- Load character if needed
	if not player.Character then
		player:LoadCharacter()
	end
end

function HeroService:OnPlayerLeaving(player: Player)
	local hero = self.playerHeroes[player]
	if hero then
		hero:Destroy()
		self.playerHeroes[player] = nil
	end

	self.playerTeams[player] = nil
end

function HeroService:OnCharacterAdded(player: Player, character: Model)
	-- Wait for character to fully load
	local humanoid = character:WaitForChild("Humanoid", 10)
	local humanoidRootPart = character:WaitForChild("HumanoidRootPart", 10)

	if not humanoid or not humanoidRootPart then
		warn("HeroService: Character failed to load properly for", player.Name)
		return
	end

	-- Set team attribute
	character:SetAttribute(Constants.ATTRIBUTES.TEAM, self.playerTeams[player])

	-- Check if player already has a hero selected
	local existingHero = self.playerHeroes[player]
	if existingHero then
		-- Reinitialize with new character
		existingHero:Initialize(character)
		self.remotes.HeroSpawned:FireClient(player, existingHero.config.name)
		self.OnHeroSpawned:Fire(player, existingHero)
	else
		-- Default to Tracer for new players
		self:SpawnHero(player, "Tracer")
	end
end

function HeroService:HandleHeroSelection(player: Player, heroName: string)
	-- Validate hero name
	if heroName ~= "Tracer" and heroName ~= "WreckingBall" then
		warn("HeroService: Invalid hero name:", heroName)
		return
	end

	-- Destroy existing hero
	local existingHero = self.playerHeroes[player]
	if existingHero then
		existingHero:Destroy()
		self.playerHeroes[player] = nil
	end

	-- Respawn with new hero
	self:SpawnHero(player, heroName)

	self.OnHeroSelected:Fire(player, heroName)
end

function HeroService:SpawnHero(player: Player, heroName: string)
	local character = player.Character
	if not character then
		player:LoadCharacter()
		character = player.CharacterAdded:Wait()
	end

	-- Create hero instance
	local hero

	if heroName == "Tracer" then
		hero = Heroes.Tracer.new(player)
	elseif heroName == "WreckingBall" then
		hero = Heroes.WreckingBall.new(player)
	else
		warn("HeroService: Unknown hero:", heroName)
		return
	end

	-- Initialize with character
	hero:Initialize(character)

	-- Store hero
	self.playerHeroes[player] = hero

	-- Connect death handler
	hero.OnDeath:Connect(function(killer)
		self.OnHeroDestroyed:Fire(player, killer)
	end)

	-- Notify client
	self.remotes.HeroSpawned:FireClient(player, heroName)

	self.OnHeroSpawned:Fire(player, hero)

	return hero
end

function HeroService:HandleAbilityUse(player: Player, abilityName: string, ...: any)
	local hero = self.playerHeroes[player]
	if not hero then return end

	-- Validate and execute ability on server
	local success = hero:UseAbility(abilityName, ...)

	if success then
		-- Notify all clients of ability state change
		self.remotes.AbilityStateChanged:FireAllClients(player, abilityName, true)
	end
end

function HeroService:GetHero(player: Player): any?
	return self.playerHeroes[player]
end

function HeroService:GetPlayerTeam(player: Player): string?
	return self.playerTeams[player]
end

function HeroService:RespawnPlayer(player: Player)
	local hero = self.playerHeroes[player]
	if not hero then return end

	-- Respawn character
	player:LoadCharacter()
end

function HeroService:Destroy()
	for player, hero in self.playerHeroes do
		hero:Destroy()
	end
	table.clear(self.playerHeroes)
	table.clear(self.playerTeams)

	for _, remote in self.remotes do
		remote:Destroy()
	end
	table.clear(self.remotes)

	self.OnHeroSpawned:Destroy()
	self.OnHeroDestroyed:Destroy()
	self.OnHeroSelected:Destroy()
end

return HeroService
