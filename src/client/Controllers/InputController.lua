--[[
	InputController - Handles player input for hero abilities and weapons
	Maps keybinds to hero actions
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = require(ReplicatedStorage.Shared)
local Utils = Shared.Utils
local Signal = Utils.Signal
local Constants = Utils.Constants

local InputController = {}
InputController.__index = InputController

local LocalPlayer = Players.LocalPlayer

function InputController.new(): any
	local self = setmetatable({}, InputController)

	self.hero = nil
	self.isEnabled = false
	self.isFiring = false
	self.moveDirection = Vector3.zero

	-- Events
	self.OnAbilityInput = Signal.new()
	self.OnFireInput = Signal.new()
	self.OnReloadInput = Signal.new()

	-- Connections
	self._connections = {}

	return self
end

function InputController:Start()
	self.isEnabled = true

	-- Input began
	local inputBeganConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		self:HandleInputBegan(input)
	end)
	table.insert(self._connections, inputBeganConnection)

	-- Input ended
	local inputEndedConnection = UserInputService.InputEnded:Connect(function(input, gameProcessed)
		self:HandleInputEnded(input)
	end)
	table.insert(self._connections, inputEndedConnection)

	-- Update loop for continuous firing
	local updateConnection = RunService.RenderStepped:Connect(function(deltaTime)
		self:Update(deltaTime)
	end)
	table.insert(self._connections, updateConnection)
end

function InputController:SetHero(hero: any)
	self.hero = hero
end

function InputController:HandleInputBegan(input: InputObject)
	if not self.isEnabled or not self.hero then return end

	local keybinds = Constants.KEYBINDS

	-- Primary Fire (Mouse1)
	if input.UserInputType == keybinds.PRIMARY_FIRE then
		self.isFiring = true
		self:HandleFire()
	end

	-- Secondary Fire / Grapple (Mouse2)
	if input.UserInputType == keybinds.SECONDARY_FIRE then
		self:HandleSecondaryFire()
	end

	-- Ability 1 (Shift) - Blink / Roll Mode
	if input.KeyCode == keybinds.ABILITY_1 then
		self:HandleAbility1()
	end

	-- Ability 2 (E) - Recall / Grappling Hook
	if input.KeyCode == keybinds.ABILITY_2 then
		self:HandleAbility2()
	end

	-- Reload (R)
	if input.KeyCode == keybinds.RELOAD then
		self:HandleReload()
	end

	-- Ultimate (Q)
	if input.KeyCode == keybinds.ULTIMATE then
		self:HandleUltimate()
	end
end

function InputController:HandleInputEnded(input: InputObject)
	local keybinds = Constants.KEYBINDS

	-- Stop firing
	if input.UserInputType == keybinds.PRIMARY_FIRE then
		self.isFiring = false
		if self.hero then
			self.hero:StopFiring()
		end
	end

	-- Release secondary (for grapple detach)
	if input.UserInputType == keybinds.SECONDARY_FIRE then
		self:HandleSecondaryFireRelease()
	end
end

function InputController:HandleFire()
	if not self.hero then return end

	local targetPosition = self:GetAimPosition()
	self.hero:StartFiring()
	self.OnFireInput:Fire(targetPosition)
end

function InputController:HandleSecondaryFire()
	if not self.hero then return end

	local heroName = self.hero.config.name

	if heroName == "WreckingBall" then
		-- Grappling hook
		local targetPosition = self:GetAimPosition()
		self.hero:Grapple(targetPosition)
		self.OnAbilityInput:Fire("GrapplingHook", targetPosition)
	end
end

function InputController:HandleSecondaryFireRelease()
	if not self.hero then return end

	local heroName = self.hero.config.name

	if heroName == "WreckingBall" then
		-- Detach grapple
		self.hero:DetachGrapple()
	end
end

function InputController:HandleAbility1()
	if not self.hero then return end

	local heroName = self.hero.config.name

	if heroName == "Tracer" then
		-- Blink in movement direction
		local moveDirection = self:GetMoveDirection()
		self.hero:Blink(moveDirection)
		self.OnAbilityInput:Fire("Blink", moveDirection)
	elseif heroName == "WreckingBall" then
		-- Toggle Roll Mode
		self.hero:ToggleRollMode()
		self.OnAbilityInput:Fire("RollMode")
	end
end

function InputController:HandleAbility2()
	if not self.hero then return end

	local heroName = self.hero.config.name

	if heroName == "Tracer" then
		-- Recall
		self.hero:Recall()
		self.OnAbilityInput:Fire("Recall")
	elseif heroName == "WreckingBall" then
		-- Grappling hook (alternate binding)
		local targetPosition = self:GetAimPosition()
		self.hero:Grapple(targetPosition)
		self.OnAbilityInput:Fire("GrapplingHook", targetPosition)
	end
end

function InputController:HandleReload()
	if not self.hero then return end

	self.hero:Reload()
	self.OnReloadInput:Fire()
end

function InputController:HandleUltimate()
	if not self.hero then return end

	-- Ultimate abilities would be implemented here
	self.OnAbilityInput:Fire("Ultimate")
end

function InputController:GetAimPosition(): Vector3
	local mouse = LocalPlayer:GetMouse()
	local camera = workspace.CurrentCamera

	if not camera then
		return Vector3.zero
	end

	-- Raycast from camera to get aim position
	local mouseRay = camera:ScreenPointToRay(mouse.X, mouse.Y)
	local raycastParams = RaycastParams.new()

	local character = LocalPlayer.Character
	if character then
		raycastParams.FilterDescendantsInstances = {character}
	end
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local rayResult = workspace:Raycast(mouseRay.Origin, mouseRay.Direction * 1000, raycastParams)

	if rayResult then
		return rayResult.Position
	else
		return mouseRay.Origin + mouseRay.Direction * 1000
	end
end

function InputController:GetMoveDirection(): Vector3
	local character = LocalPlayer.Character
	if not character then return Vector3.zero end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return Vector3.zero end

	local moveDirection = humanoid.MoveDirection

	if moveDirection.Magnitude < 0.1 then
		-- If not moving, use look direction
		local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
		if humanoidRootPart then
			return humanoidRootPart.CFrame.LookVector
		end
	end

	return moveDirection
end

function InputController:Update(deltaTime: number)
	if not self.isEnabled or not self.hero then return end

	-- Handle continuous firing
	if self.isFiring and self.hero:IsFiring() then
		local targetPosition = self:GetAimPosition()

		local heroName = self.hero.config.name
		if heroName == "Tracer" then
			self.hero:FirePistols(targetPosition)
		elseif heroName == "WreckingBall" then
			self.hero:FireCannons(targetPosition)
		end
	end

	-- Update hero abilities
	self.hero:Update(deltaTime)
end

function InputController:Stop()
	self.isEnabled = false
	self.isFiring = false

	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
end

function InputController:Destroy()
	self:Stop()
	self.OnAbilityInput:Destroy()
	self.OnFireInput:Destroy()
	self.OnReloadInput:Destroy()
end

return InputController
