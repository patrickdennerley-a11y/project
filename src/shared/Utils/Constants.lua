--[[
	Constants - Game configuration and hero stats
]]

local Constants = {}

-- Game Settings
Constants.GAME = {
	TICK_RATE = 60,
	RESPAWN_TIME = 5,
	CONTROL_POINT_CAPTURE_TIME = 3,
	CONTROL_POINT_RADIUS = 15,
}

-- Team Configuration
Constants.TEAMS = {
	ATTACKER = "Attacker",
	DEFENDER = "Defender",
}

-- Hero Definitions
Constants.HEROES = {
	TRACER = {
		NAME = "Tracer",
		MAX_HEALTH = 150,
		MOVE_SPEED = 24,

		-- Blink
		BLINK_DISTANCE = 25,
		BLINK_CHARGES = 3,
		BLINK_RECHARGE_TIME = 3,
		BLINK_COOLDOWN = 0.1,

		-- Recall
		RECALL_DURATION = 3,
		RECALL_COOLDOWN = 12,
		RECALL_HISTORY_INTERVAL = 0.1,

		-- Pulse Pistols
		PISTOL_DAMAGE = 6,
		PISTOL_FIRE_RATE = 20, -- shots per second
		PISTOL_MAGAZINE_SIZE = 40,
		PISTOL_RELOAD_TIME = 1,
		PISTOL_RANGE = 100,
		PISTOL_SPREAD = 3, -- degrees
	},

	WRECKING_BALL = {
		NAME = "WreckingBall",
		MAX_HEALTH = 600,
		ARMOR = 100,
		MOVE_SPEED = 16,

		-- Roll Mode
		ROLL_SPEED = 32,
		ROLL_ACCELERATION = 50,
		ROLL_MAX_VELOCITY = 60,
		ROLL_TRANSFORM_TIME = 0.3,

		-- Grappling Hook
		GRAPPLE_RANGE = 80,
		GRAPPLE_SPEED = 100,
		GRAPPLE_COOLDOWN = 5,
		GRAPPLE_MAX_DURATION = 3,
		GRAPPLE_SWING_FORCE = 50,

		-- Quad Cannons
		CANNON_DAMAGE = 5,
		CANNON_FIRE_RATE = 25, -- shots per second
		CANNON_MAGAZINE_SIZE = 80,
		CANNON_RELOAD_TIME = 2,
		CANNON_RANGE = 60,
		CANNON_SPREAD = 4, -- degrees
	},
}

-- Input Keybinds
Constants.KEYBINDS = {
	PRIMARY_FIRE = Enum.UserInputType.MouseButton1,
	SECONDARY_FIRE = Enum.UserInputType.MouseButton2,
	ABILITY_1 = Enum.KeyCode.LeftShift, -- Blink / Roll Mode
	ABILITY_2 = Enum.KeyCode.E, -- Recall / Grappling Hook
	RELOAD = Enum.KeyCode.R,
	ULTIMATE = Enum.KeyCode.Q,
}

-- Network Events
Constants.REMOTES = {
	-- Combat
	FIRE_WEAPON = "FireWeapon",
	DAMAGE_DEALT = "DamageDealt",
	PLAYER_DIED = "PlayerDied",

	-- Hero
	SELECT_HERO = "SelectHero",
	HERO_SPAWNED = "HeroSpawned",
	USE_ABILITY = "UseAbility",
	ABILITY_STATE_CHANGED = "AbilityStateChanged",

	-- Game State
	CONTROL_POINT_UPDATE = "ControlPointUpdate",
	GAME_STATE_CHANGED = "GameStateChanged",
	TEAM_ASSIGNED = "TeamAssigned",
}

-- Attribute Names
Constants.ATTRIBUTES = {
	HEALTH = "Health",
	MAX_HEALTH = "MaxHealth",
	ARMOR = "Armor",
	AMMO = "Ammo",
	MAX_AMMO = "MaxAmmo",
	HERO_NAME = "HeroName",
	TEAM = "Team",
	IS_ROLLING = "IsRolling",
	BLINK_CHARGES = "BlinkCharges",
}

return Constants
