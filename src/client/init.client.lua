--[[
	Client Entry Point
	Initializes all client controllers and connects to server events
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Wait for shared modules to be available
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local Controllers = require(script:WaitForChild("Controllers"))
local Heroes = Shared.Heroes
local Utils = Shared.Utils
local Constants = Utils.Constants

local LocalPlayer = Players.LocalPlayer

-- Controller instances
local inputController = Controllers.InputController.new()
local cameraController = Controllers.CameraController.new()

-- Current hero instance (client-side prediction)
local currentHero = nil

-- Remote references
local heroRemotes = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hero")
local combatRemotes = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Combat")
local gameStateRemotes = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GameState")

-- Hero spawned handler
local heroSpawnedRemote = heroRemotes:WaitForChild(Constants.REMOTES.HERO_SPAWNED)
heroSpawnedRemote.OnClientEvent:Connect(function(heroName: string)
	print("[Client] Hero spawned:", heroName)

	-- Create client-side hero instance for prediction
	local character = LocalPlayer.Character
	if not character then
		character = LocalPlayer.CharacterAdded:Wait()
	end

	-- Destroy previous hero
	if currentHero then
		currentHero:Destroy()
	end

	-- Create new hero based on type
	if heroName == "Tracer" then
		currentHero = Heroes.Tracer.new(LocalPlayer)
	elseif heroName == "WreckingBall" then
		currentHero = Heroes.WreckingBall.new(LocalPlayer)
	end

	if currentHero then
		currentHero:Initialize(character)

		-- Connect controllers
		inputController:SetHero(currentHero)
		cameraController:SetHero(currentHero)
	end
end)

-- Connect input events to server
inputController.OnAbilityInput:Connect(function(abilityName: string, ...)
	local useAbilityRemote = heroRemotes:WaitForChild(Constants.REMOTES.USE_ABILITY)
	useAbilityRemote:FireServer(abilityName, ...)
end)

inputController.OnFireInput:Connect(function(targetPosition: Vector3)
	local fireWeaponRemote = combatRemotes:WaitForChild(Constants.REMOTES.FIRE_WEAPON)
	fireWeaponRemote:FireServer(targetPosition)
end)

-- Game state handlers
local gameStateChangedRemote = gameStateRemotes:WaitForChild(Constants.REMOTES.GAME_STATE_CHANGED)
gameStateChangedRemote.OnClientEvent:Connect(function(eventType: string, ...)
	if eventType == "State" then
		local state = ...
		print("[Client] Game state changed:", state)
	elseif eventType == "Score" then
		local scores = ...
		print("[Client] Score update:", scores[Constants.TEAMS.ATTACKER], "-", scores[Constants.TEAMS.DEFENDER])
	elseif eventType == "MatchEnded" then
		local winner, scores = ...
		print("[Client] Match ended! Winner:", winner)
	end
end)

-- Control point update handler
local controlPointUpdateRemote = gameStateRemotes:WaitForChild(Constants.REMOTES.CONTROL_POINT_UPDATE)
controlPointUpdateRemote.OnClientEvent:Connect(function(data)
	-- Update local UI with control point status
	-- print("[Client] Control point update:", data.state, data.progress)
end)

-- Damage feedback handler
local damageDealtRemote = combatRemotes:WaitForChild(Constants.REMOTES.DAMAGE_DEALT)
damageDealtRemote.OnClientEvent:Connect(function(damage: number, otherPlayer: Player)
	if otherPlayer == LocalPlayer then
		-- We took damage
		-- Play damage indicator effect
	else
		-- We dealt damage
		-- Play hit marker effect
	end
end)

-- Death handler
local playerDiedRemote = combatRemotes:WaitForChild(Constants.REMOTES.PLAYER_DIED)
playerDiedRemote.OnClientEvent:Connect(function(victim: Player, killer: Player?)
	if victim == LocalPlayer then
		print("[Client] You died!")
		-- Show death screen
	elseif killer == LocalPlayer then
		print("[Client] You eliminated", victim.Name)
		-- Show elimination notification
	end
end)

-- Character respawn handling
LocalPlayer.CharacterAdded:Connect(function(character)
	-- Reset camera
	cameraController:ResetFOV()

	-- Hero will be reinitialized via HeroSpawned event
end)

-- Start controllers
inputController:Start()
cameraController:Start()

print("[Client] Overwatch Framework initialized")

-- Hero selection function (can be called from UI)
local function SelectHero(heroName: string)
	local selectHeroRemote = heroRemotes:WaitForChild(Constants.REMOTES.SELECT_HERO)
	selectHeroRemote:FireServer(heroName)
end

-- Expose to other scripts if needed
return {
	SelectHero = SelectHero,
	GetCurrentHero = function() return currentHero end,
	GetInputController = function() return inputController end,
	GetCameraController = function() return cameraController end,
}
