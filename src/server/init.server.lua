--[[
	Server Entry Point
	Initializes all server services and game systems
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Wait for shared modules
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local Services = require(script:WaitForChild("Services"))
local Utils = Shared.Utils
local Constants = Utils.Constants

print("[Server] Initializing Overwatch Framework...")

-- Create service instances
local heroService = Services.HeroService.new()
local combatService = Services.CombatService.new()
local gameStateService = Services.GameStateService.new()

-- Initialize services in dependency order
heroService:Initialize()
combatService:Initialize(heroService)
gameStateService:Initialize(heroService)

-- Connect hero service events to combat service
heroService.OnHeroSpawned:Connect(function(player, hero)
	print("[Server] Hero spawned for", player.Name, ":", hero.config.name)
end)

heroService.OnHeroDestroyed:Connect(function(player, killer)
	if killer then
		print("[Server]", player.Name, "was eliminated by", killer.Name)
	else
		print("[Server]", player.Name, "died")
	end
end)

-- Connect game state events
gameStateService.OnMatchStateChanged:Connect(function(state)
	print("[Server] Match state changed to:", state)
end)

gameStateService.OnScoreChanged:Connect(function(scores)
	print("[Server] Score update - Attackers:", scores[Constants.TEAMS.ATTACKER], "Defenders:", scores[Constants.TEAMS.DEFENDER])
end)

gameStateService.OnMatchEnded:Connect(function(winner, scores)
	print("[Server] Match ended! Winner:", winner)
	print("[Server] Final score - Attackers:", scores[Constants.TEAMS.ATTACKER], "Defenders:", scores[Constants.TEAMS.DEFENDER])
end)

-- Connect combat events
combatService.OnPlayerDamaged:Connect(function(victim, damage, attacker)
	-- Logging or analytics can go here
end)

combatService.OnPlayerKilled:Connect(function(victim, killer)
	-- Award XP, update stats, etc.
end)

-- Setup map spawn points
local function SetupSpawnPoints()
	local mapFolder = workspace:WaitForChild("Map")
	local spawnPointsFolder = mapFolder:WaitForChild("SpawnPoints")

	-- Create spawn points if they don't exist
	local function CreateSpawnPoint(name: string, position: Vector3, team: string)
		local spawnPoint = Instance.new("SpawnLocation")
		spawnPoint.Name = name
		spawnPoint.Position = position
		spawnPoint.Size = Vector3.new(6, 1, 6)
		spawnPoint.Anchored = true
		spawnPoint.CanCollide = false
		spawnPoint.Neutral = false
		spawnPoint.TeamColor = team == Constants.TEAMS.ATTACKER and BrickColor.new("Bright blue") or BrickColor.new("Bright red")
		spawnPoint.Parent = spawnPointsFolder
		return spawnPoint
	end

	-- Check if spawn points already exist
	if #spawnPointsFolder:GetChildren() == 0 then
		CreateSpawnPoint("AttackerSpawn1", Vector3.new(-50, 5, 0), Constants.TEAMS.ATTACKER)
		CreateSpawnPoint("AttackerSpawn2", Vector3.new(-50, 5, 10), Constants.TEAMS.ATTACKER)
		CreateSpawnPoint("DefenderSpawn1", Vector3.new(50, 5, 0), Constants.TEAMS.DEFENDER)
		CreateSpawnPoint("DefenderSpawn2", Vector3.new(50, 5, 10), Constants.TEAMS.DEFENDER)
	end
end

SetupSpawnPoints()

-- Debug commands (can be removed in production)
local function SetupDebugCommands()
	Players.PlayerAdded:Connect(function(player)
		player.Chatted:Connect(function(message)
			local args = string.split(message, " ")
			local command = args[1]

			if command == "/hero" and args[2] then
				local heroName = args[2]
				if heroName == "tracer" then
					heroService:HandleHeroSelection(player, "Tracer")
				elseif heroName == "ball" or heroName == "wreckingball" then
					heroService:HandleHeroSelection(player, "WreckingBall")
				end
			elseif command == "/respawn" then
				heroService:RespawnPlayer(player)
			elseif command == "/heal" then
				local hero = heroService:GetHero(player)
				if hero then
					hero:Heal(100)
					print("[Debug] Healed", player.Name)
				end
			elseif command == "/damage" then
				local hero = heroService:GetHero(player)
				if hero then
					hero:TakeDamage(50, nil)
					print("[Debug] Damaged", player.Name)
				end
			end
		end)
	end)
end

SetupDebugCommands()

print("[Server] Overwatch Framework initialized successfully!")
print("[Server] Available heroes: Tracer, WreckingBall")
print("[Server] Game mode: Control Point (King of the Hill)")

-- Cleanup on shutdown
game:BindToClose(function()
	heroService:Destroy()
	combatService:Destroy()
	gameStateService:Destroy()
	print("[Server] Services cleaned up")
end)

-- Expose services for other scripts if needed
return {
	HeroService = heroService,
	CombatService = combatService,
	GameStateService = gameStateService,
}
