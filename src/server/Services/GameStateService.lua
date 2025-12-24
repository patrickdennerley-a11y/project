--[[
	GameStateService - Manages overall game state and control points
	Handles match flow, scoring, and win conditions
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = require(ReplicatedStorage.Shared)
local Utils = Shared.Utils
local GameState = Shared.GameState
local Signal = Utils.Signal
local Constants = Utils.Constants

local GameStateService = {}
GameStateService.__index = GameStateService

export type MatchState = "WaitingForPlayers" | "Countdown" | "InProgress" | "Overtime" | "Ended"

function GameStateService.new(): any
	local self = setmetatable({}, GameStateService)

	self.matchState = "WaitingForPlayers" :: MatchState
	self.controlPoints = {} :: {any}
	self.teamScores = {
		[Constants.TEAMS.ATTACKER] = 0,
		[Constants.TEAMS.DEFENDER] = 0,
	}
	self.matchTimer = 0
	self.roundTime = 180 -- 3 minutes per round
	self.scoreToWin = 2 -- Best of 3

	self.heroService = nil
	self.remotes = {}

	-- Events
	self.OnMatchStateChanged = Signal.new()
	self.OnScoreChanged = Signal.new()
	self.OnMatchEnded = Signal.new()

	-- Connections
	self._connections = {}

	return self
end

function GameStateService:Initialize(heroService: any)
	self.heroService = heroService
	self:CreateRemotes()
	self:SetupControlPoints()
	self:SetupGameLoop()
end

function GameStateService:CreateRemotes()
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GameState")

	-- Control point update remote
	local controlPointUpdate = Instance.new("RemoteEvent")
	controlPointUpdate.Name = Constants.REMOTES.CONTROL_POINT_UPDATE
	controlPointUpdate.Parent = remotesFolder
	self.remotes.ControlPointUpdate = controlPointUpdate

	-- Game state changed remote
	local gameStateChanged = Instance.new("RemoteEvent")
	gameStateChanged.Name = Constants.REMOTES.GAME_STATE_CHANGED
	gameStateChanged.Parent = remotesFolder
	self.remotes.GameStateChanged = gameStateChanged

	-- Team assigned remote
	local teamAssigned = Instance.new("RemoteEvent")
	teamAssigned.Name = Constants.REMOTES.TEAM_ASSIGNED
	teamAssigned.Parent = remotesFolder
	self.remotes.TeamAssigned = teamAssigned
end

function GameStateService:SetupControlPoints()
	-- Find control point in workspace
	local mapFolder = workspace:FindFirstChild("Map")
	if not mapFolder then
		warn("GameStateService: Map folder not found")
		return
	end

	local controlPointPart = mapFolder:FindFirstChild("ControlPoint")
	if controlPointPart then
		local controlPoint = GameState.ControlPoint.new(controlPointPart)

		-- Connect to control point events
		controlPoint.OnCaptured:Connect(function(team)
			self:HandleControlPointCaptured(controlPoint, team)
		end)

		controlPoint.OnCaptureProgress:Connect(function(progress, team)
			self:BroadcastControlPointUpdate(controlPoint, progress, team)
		end)

		controlPoint.OnStateChanged:Connect(function(state)
			self:BroadcastControlPointUpdate(controlPoint, controlPoint:GetCaptureProgress(), nil)
		end)

		table.insert(self.controlPoints, controlPoint)
	end
end

function GameStateService:SetupGameLoop()
	local updateConnection = RunService.Heartbeat:Connect(function(deltaTime)
		self:Update(deltaTime)
	end)
	table.insert(self._connections, updateConnection)
end

function GameStateService:Update(deltaTime: number)
	-- Update control points
	for _, controlPoint in self.controlPoints do
		controlPoint:Update(deltaTime)
	end

	-- Update match state
	if self.matchState == "WaitingForPlayers" then
		self:CheckPlayerCount()
	elseif self.matchState == "Countdown" then
		self:UpdateCountdown(deltaTime)
	elseif self.matchState == "InProgress" then
		self:UpdateMatch(deltaTime)
	elseif self.matchState == "Overtime" then
		self:UpdateOvertime(deltaTime)
	end
end

function GameStateService:CheckPlayerCount()
	local playerCount = #Players:GetPlayers()
	local requiredPlayers = 2 -- Minimum players to start

	if playerCount >= requiredPlayers then
		self:SetMatchState("Countdown")
		self.countdownTimer = 10 -- 10 second countdown
	end
end

function GameStateService:UpdateCountdown(deltaTime: number)
	self.countdownTimer -= deltaTime

	if self.countdownTimer <= 0 then
		self:StartMatch()
	end
end

function GameStateService:StartMatch()
	self:SetMatchState("InProgress")
	self.matchTimer = self.roundTime

	-- Reset control points
	for _, controlPoint in self.controlPoints do
		controlPoint:Reset()
	end

	-- Reset scores
	self.teamScores[Constants.TEAMS.ATTACKER] = 0
	self.teamScores[Constants.TEAMS.DEFENDER] = 0

	-- Respawn all players
	for _, player in Players:GetPlayers() do
		self.heroService:RespawnPlayer(player)
	end
end

function GameStateService:UpdateMatch(deltaTime: number)
	self.matchTimer -= deltaTime

	-- Check for time running out
	if self.matchTimer <= 0 then
		self:CheckOvertimeOrEnd()
	end
end

function GameStateService:UpdateOvertime(deltaTime: number)
	-- In overtime, match continues until one team fully captures
	local anyContested = false

	for _, controlPoint in self.controlPoints do
		if controlPoint:GetState() == "Contested" or controlPoint:GetState() == "Capturing" then
			anyContested = true
			break
		end
	end

	-- End overtime if point is fully captured
	if not anyContested then
		for _, controlPoint in self.controlPoints do
			if controlPoint:GetState() == "Captured" then
				local winner = controlPoint:GetOwningTeam()
				self:EndMatch(winner)
				return
			end
		end
	end
end

function GameStateService:CheckOvertimeOrEnd()
	-- Check if any team has captured the point
	local attackerCaptures = 0
	local defenderCaptures = 0

	for _, controlPoint in self.controlPoints do
		local owner = controlPoint:GetOwningTeam()
		if owner == Constants.TEAMS.ATTACKER then
			attackerCaptures += 1
		elseif owner == Constants.TEAMS.DEFENDER then
			defenderCaptures += 1
		end
	end

	if attackerCaptures == defenderCaptures then
		-- Overtime!
		self:SetMatchState("Overtime")
	else
		local winner = attackerCaptures > defenderCaptures and Constants.TEAMS.ATTACKER or Constants.TEAMS.DEFENDER
		self:AwardRoundWin(winner)
	end
end

function GameStateService:HandleControlPointCaptured(controlPoint: any, team: string)
	-- Broadcast capture
	self:BroadcastControlPointUpdate(controlPoint, controlPoint:GetCaptureProgress(), team)

	-- Award score if in progress
	if self.matchState == "InProgress" or self.matchState == "Overtime" then
		self:AwardRoundWin(team)
	end
end

function GameStateService:AwardRoundWin(team: string)
	self.teamScores[team] += 1
	self.OnScoreChanged:Fire(self.teamScores)

	-- Broadcast score update
	self.remotes.GameStateChanged:FireAllClients("Score", self.teamScores)

	-- Check for match win
	if self.teamScores[team] >= self.scoreToWin then
		self:EndMatch(team)
	else
		-- Start next round
		self:StartNextRound()
	end
end

function GameStateService:StartNextRound()
	-- Brief intermission
	task.delay(5, function()
		if self.matchState ~= "Ended" then
			self:SetMatchState("InProgress")
			self.matchTimer = self.roundTime

			-- Reset control points
			for _, controlPoint in self.controlPoints do
				controlPoint:Reset()
			end

			-- Respawn all players
			for _, player in Players:GetPlayers() do
				self.heroService:RespawnPlayer(player)
			end
		end
	end)
end

function GameStateService:EndMatch(winningTeam: string)
	self:SetMatchState("Ended")

	self.OnMatchEnded:Fire(winningTeam, self.teamScores)

	-- Broadcast match end
	self.remotes.GameStateChanged:FireAllClients("MatchEnded", winningTeam, self.teamScores)

	-- Restart after delay
	task.delay(15, function()
		self:SetMatchState("WaitingForPlayers")
	end)
end

function GameStateService:SetMatchState(newState: MatchState)
	if self.matchState ~= newState then
		self.matchState = newState
		self.OnMatchStateChanged:Fire(newState)
		self.remotes.GameStateChanged:FireAllClients("State", newState)
	end
end

function GameStateService:BroadcastControlPointUpdate(controlPoint: any, progress: number, team: string?)
	self.remotes.ControlPointUpdate:FireAllClients({
		progress = progress,
		team = team,
		state = controlPoint:GetState(),
		owner = controlPoint:GetOwningTeam(),
	})
end

function GameStateService:GetMatchState(): MatchState
	return self.matchState
end

function GameStateService:GetTeamScores(): {[string]: number}
	return self.teamScores
end

function GameStateService:GetMatchTimer(): number
	return self.matchTimer
end

function GameStateService:Destroy()
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)

	for _, controlPoint in self.controlPoints do
		controlPoint:Destroy()
	end
	table.clear(self.controlPoints)

	for _, remote in self.remotes do
		remote:Destroy()
	end
	table.clear(self.remotes)

	self.OnMatchStateChanged:Destroy()
	self.OnScoreChanged:Destroy()
	self.OnMatchEnded:Destroy()
end

return GameStateService
