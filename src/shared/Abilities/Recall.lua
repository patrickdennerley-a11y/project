--[[
	Recall - Tracer's time travel ability
	Returns Tracer to her position and health from a few seconds ago
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Constants = Utils.Constants
local BaseAbility = require(script.Parent.BaseAbility)

local Recall = {}
Recall.__index = Recall
setmetatable(Recall, BaseAbility)

local TRACER_CONFIG = Constants.HEROES.TRACER

export type HistorySnapshot = {
	position: Vector3,
	rotation: CFrame,
	health: number,
	timestamp: number,
}

function Recall.new(hero: any): any
	local config = {
		name = "Recall",
		cooldown = TRACER_CONFIG.RECALL_COOLDOWN,
		duration = 0.5, -- Brief invulnerability during recall
	}

	local self = setmetatable(BaseAbility.new(hero, config), Recall)

	self.historyDuration = TRACER_CONFIG.RECALL_DURATION
	self.historyInterval = TRACER_CONFIG.RECALL_HISTORY_INTERVAL
	self.history = {} :: {HistorySnapshot}
	self.lastRecordTime = 0
	self.isRecording = true

	return self
end

function Recall:RecordSnapshot()
	local character = self.hero.character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	local currentTime = tick()
	local currentHealth = character:GetAttribute(Constants.ATTRIBUTES.HEALTH) or TRACER_CONFIG.MAX_HEALTH

	local snapshot: HistorySnapshot = {
		position = humanoidRootPart.Position,
		rotation = humanoidRootPart.CFrame,
		health = currentHealth,
		timestamp = currentTime,
	}

	table.insert(self.history, snapshot)

	-- Remove old snapshots beyond the history duration
	local cutoffTime = currentTime - self.historyDuration
	while #self.history > 0 and self.history[1].timestamp < cutoffTime do
		table.remove(self.history, 1)
	end
end

function Recall:OnActivate()
	if #self.history == 0 then
		return
	end

	local character = self.hero.character
	if not character then return end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then return end

	-- Stop recording during recall
	self.isRecording = false

	-- Get the oldest snapshot (furthest back in time)
	local targetSnapshot = self.history[1]

	-- Make character invulnerable during recall animation
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- Store original properties for restoration if needed
	end

	-- Teleport to the recorded position
	humanoidRootPart.CFrame = targetSnapshot.rotation

	-- Restore health (but not exceeding max)
	local maxHealth = character:GetAttribute(Constants.ATTRIBUTES.MAX_HEALTH) or TRACER_CONFIG.MAX_HEALTH
	local restoredHealth = math.min(targetSnapshot.health, maxHealth)
	character:SetAttribute(Constants.ATTRIBUTES.HEALTH, restoredHealth)

	-- Clear history after recall
	table.clear(self.history)

	-- Resume recording after a short delay
	task.delay(0.5, function()
		self.isRecording = true
	end)
end

function Recall:OnUpdate(deltaTime: number)
	if not self.isRecording then return end
	if not self.hero.isAlive then return end

	local currentTime = tick()
	if currentTime - self.lastRecordTime >= self.historyInterval then
		self:RecordSnapshot()
		self.lastRecordTime = currentTime
	end
end

function Recall:GetHistoryLength(): number
	return #self.history
end

function Recall:ClearHistory()
	table.clear(self.history)
end

function Recall:Destroy()
	table.clear(self.history)
	BaseAbility.Destroy(self)
end

return Recall
