--[[
	ControlPoint - Manages control point capture mechanics
	Similar to Overwatch's King of the Hill / Control mode
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Signal = Utils.Signal
local Constants = Utils.Constants

local ControlPoint = {}
ControlPoint.__index = ControlPoint

export type ControlPointState = "Neutral" | "Contested" | "Capturing" | "Captured"

export type ControlPoint = {
	part: BasePart,
	radius: number,
	captureTime: number,
	owningTeam: string?,
	contestingTeams: {[string]: {Player}},
	captureProgress: number,
	state: ControlPointState,

	OnStateChanged: Signal.Signal<ControlPointState>,
	OnCaptureProgress: Signal.Signal<number, string?>,
	OnCaptured: Signal.Signal<string>,

	Update: (self: ControlPoint, deltaTime: number) -> (),
	GetPlayersOnPoint: (self: ControlPoint) -> {Player},
	Destroy: (self: ControlPoint) -> (),
}

function ControlPoint.new(part: BasePart): ControlPoint
	local self = setmetatable({}, ControlPoint)

	self.part = part
	self.radius = Constants.GAME.CONTROL_POINT_RADIUS
	self.captureTime = Constants.GAME.CONTROL_POINT_CAPTURE_TIME
	self.owningTeam = nil
	self.contestingTeams = {}
	self.captureProgress = 0
	self.capturingTeam = nil
	self.state = "Neutral" :: ControlPointState

	-- Events
	self.OnStateChanged = Signal.new()
	self.OnCaptureProgress = Signal.new()
	self.OnCaptured = Signal.new()

	return self
end

function ControlPoint:GetPlayersOnPoint(): {Player}
	local playersOnPoint = {}
	local pointPosition = self.part.Position

	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then continue end

		local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
		if not humanoidRootPart then continue end

		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then continue end

		-- Check if player is within radius (horizontal distance)
		local playerPosition = humanoidRootPart.Position
		local horizontalDistance = Vector3.new(
			playerPosition.X - pointPosition.X,
			0,
			playerPosition.Z - pointPosition.Z
		).Magnitude

		-- Check vertical bounds (allow some height variation)
		local verticalDistance = math.abs(playerPosition.Y - pointPosition.Y)

		if horizontalDistance <= self.radius and verticalDistance <= 10 then
			table.insert(playersOnPoint, player)
		end
	end

	return playersOnPoint
end

function ControlPoint:GetTeamCounts(): {[string]: number}
	local teamCounts = {
		[Constants.TEAMS.ATTACKER] = 0,
		[Constants.TEAMS.DEFENDER] = 0,
	}

	local playersOnPoint = self:GetPlayersOnPoint()

	for _, player in playersOnPoint do
		local character = player.Character
		if character then
			local team = character:GetAttribute(Constants.ATTRIBUTES.TEAM)
			if team and teamCounts[team] then
				teamCounts[team] += 1
			end
		end
	end

	return teamCounts
end

function ControlPoint:Update(deltaTime: number)
	local teamCounts = self:GetTeamCounts()
	local attackerCount = teamCounts[Constants.TEAMS.ATTACKER]
	local defenderCount = teamCounts[Constants.TEAMS.DEFENDER]

	local previousState = self.state
	local totalPlayers = attackerCount + defenderCount

	-- Determine new state
	if totalPlayers == 0 then
		-- No one on point
		self:SetState("Neutral")
		-- Slowly decay capture progress towards neutral
		if self.captureProgress > 0 then
			self.captureProgress = math.max(0, self.captureProgress - deltaTime / self.captureTime * 0.5)
			self.OnCaptureProgress:Fire(self.captureProgress, self.capturingTeam)
		elseif self.captureProgress < 0 then
			self.captureProgress = math.min(0, self.captureProgress + deltaTime / self.captureTime * 0.5)
			self.OnCaptureProgress:Fire(self.captureProgress, self.capturingTeam)
		end
	elseif attackerCount > 0 and defenderCount > 0 then
		-- Both teams present - contested
		self:SetState("Contested")
		-- Progress frozen during contest
	elseif attackerCount > 0 then
		-- Only attackers on point
		self.capturingTeam = Constants.TEAMS.ATTACKER
		self:HandleCapture(deltaTime, Constants.TEAMS.ATTACKER, attackerCount)
	elseif defenderCount > 0 then
		-- Only defenders on point
		self.capturingTeam = Constants.TEAMS.DEFENDER
		self:HandleCapture(deltaTime, Constants.TEAMS.DEFENDER, defenderCount)
	end
end

function ControlPoint:HandleCapture(deltaTime: number, team: string, playerCount: number)
	-- More players = faster capture (diminishing returns)
	local captureMultiplier = 1 + (playerCount - 1) * 0.5
	local captureRate = deltaTime / self.captureTime * captureMultiplier

	-- Determine capture direction based on current ownership
	if self.owningTeam == nil then
		-- Neutral point - capture normally
		if team == Constants.TEAMS.ATTACKER then
			self.captureProgress = math.min(1, self.captureProgress + captureRate)
		else
			self.captureProgress = math.max(-1, self.captureProgress - captureRate)
		end
	elseif self.owningTeam == team then
		-- Same team - reinforce/recapture
		if team == Constants.TEAMS.ATTACKER then
			self.captureProgress = math.min(1, self.captureProgress + captureRate)
		else
			self.captureProgress = math.max(-1, self.captureProgress - captureRate)
		end
	else
		-- Enemy team - need to neutralize first
		if team == Constants.TEAMS.ATTACKER then
			self.captureProgress = self.captureProgress + captureRate
		else
			self.captureProgress = self.captureProgress - captureRate
		end

		-- Check if neutralized
		if (self.owningTeam == Constants.TEAMS.DEFENDER and self.captureProgress >= 0) or
		   (self.owningTeam == Constants.TEAMS.ATTACKER and self.captureProgress <= 0) then
			self.owningTeam = nil
		end
	end

	self:SetState("Capturing")
	self.OnCaptureProgress:Fire(self.captureProgress, team)

	-- Check for full capture
	if self.captureProgress >= 1 then
		self:Capture(Constants.TEAMS.ATTACKER)
	elseif self.captureProgress <= -1 then
		self:Capture(Constants.TEAMS.DEFENDER)
	end
end

function ControlPoint:Capture(team: string)
	local previousOwner = self.owningTeam
	self.owningTeam = team

	if team == Constants.TEAMS.ATTACKER then
		self.captureProgress = 1
	else
		self.captureProgress = -1
	end

	self:SetState("Captured")
	self.OnCaptured:Fire(team)

	-- Update visual feedback
	self:UpdateVisuals()
end

function ControlPoint:SetState(newState: ControlPointState)
	if self.state ~= newState then
		self.state = newState
		self.OnStateChanged:Fire(newState)
	end
end

function ControlPoint:UpdateVisuals()
	-- Update the control point's visual appearance based on ownership
	if not self.part then return end

	local color: BrickColor
	if self.owningTeam == Constants.TEAMS.ATTACKER then
		color = BrickColor.new("Bright blue")
	elseif self.owningTeam == Constants.TEAMS.DEFENDER then
		color = BrickColor.new("Bright red")
	else
		color = BrickColor.new("Medium stone grey")
	end

	self.part.BrickColor = color
end

function ControlPoint:GetOwningTeam(): string?
	return self.owningTeam
end

function ControlPoint:GetCaptureProgress(): number
	return self.captureProgress
end

function ControlPoint:GetState(): ControlPointState
	return self.state
end

function ControlPoint:Reset()
	self.owningTeam = nil
	self.captureProgress = 0
	self.capturingTeam = nil
	self:SetState("Neutral")
	self:UpdateVisuals()
end

function ControlPoint:Destroy()
	self.OnStateChanged:Destroy()
	self.OnCaptureProgress:Destroy()
	self.OnCaptured:Destroy()
end

return ControlPoint
