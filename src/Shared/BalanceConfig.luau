--!strict
--[[
	MALAM DI GEDUNG FIKOM — Calibrated 20-Player Balance Configuration
	Source of truth derived from analytics/simulate_20p_fikom.py (seed=42,
	1,200 clustered sessions, 2,500 Monte Carlo rounds across N=1..20, and
	Roblox server egress bandwidth modeling).
	See docs/DATA_ANALYSIS_REPORT.md and analytics/data/balance_summary.json.
]]

export type MatchScaling = {
	playerCount: number,
	thesisTapesRequired: number,
	fusesRequired: number,
	breakersRequired: number,
	radioBroadcastSeconds: number,
	stalkerPatrolSpeed: number,
	stalkerHuntSpeed: number,
	mannequinCount: number,
	mannequinSpeed: number,
	crowdNoiseThreshold: number,
	expectedDurationSec: number,
	sanityDrainPerSec: number,
	squadSanityAura: number,
	downedBleedoutSeconds: number,
	reviveSeconds: number,
	cctvPingCooldownSeconds: number,
}

export type NoiseBand = "Quiet" | "Elevated" | "Loud" | "ZergBeacon"

local BalanceConfig = {}

-- Networking & replication budget (per client server egress)
BalanceConfig.NETWORK_HZ = 10
BalanceConfig.FLASHLIGHT_AIM_HZ = 8
BalanceConfig.MAX_EGRESS_KBPS_PER_CLIENT = 28

-- Lobby & objective anchors
BalanceConfig.MIN_PLAYERS = 1
BalanceConfig.MAX_PLAYERS = 20
BalanceConfig.BREAKERS_REQUIRED = 3

-- Player movement (studs/s)
BalanceConfig.PLAYER_WALK_SPEED = 12.0
BalanceConfig.PLAYER_CROUCH_SPEED = 7.0
BalanceConfig.PLAYER_SPRINT_SPEED = 21.0

-- Stamina
BalanceConfig.MAX_STAMINA = 100.0
BalanceConfig.STAMINA_DRAIN_PER_SEC = 18.0
BalanceConfig.STAMINA_REGEN_PER_SEC = 11.5
BalanceConfig.STAMINA_MIN_TO_SPRINT = 15.0

-- Flashlight
BalanceConfig.MAX_FLASHLIGHT_BATTERY = 100.0
BalanceConfig.FLASHLIGHT_BATTERY_SEC = 180.0
BalanceConfig.FLASHLIGHT_DRAIN_PER_SEC = 100.0 / 180.0
BalanceConfig.FLASHLIGHT_LOW_BATTERY_PCT = 20.0

-- Sanity & squad aura (units per second on a 0..100 scale)
BalanceConfig.MAX_SANITY = 100.0
BalanceConfig.SANITY_BASE_DARK_DRAIN = 0.85
BalanceConfig.SANITY_ENTITY_NEAR_DRAIN = 0.90
BalanceConfig.SANITY_DOWNED_DRAIN = 0.45
BalanceConfig.SANITY_SQUAD_AURA_PER_MATE = 0.28
BalanceConfig.SANITY_SQUAD_AURA_MAX_MATES = 3
BalanceConfig.SANITY_LIGHT_RECOVERY = 0.60

-- Downed / Revive / CCTV tactical cooldowns
BalanceConfig.DOWNED_BLEEDOUT_SEC = 45.0
BalanceConfig.REVIVE_DURATION_SEC = 3.5
BalanceConfig.REVIVE_RESTORE_HEALTH = 40.0
BalanceConfig.CCTV_PING_COOLDOWN_SEC = 6.0

-- Anti-zerg CrowdNoiseHeat parameters (0..100 scale within 24-stud radius)
BalanceConfig.NOISE_RADIUS_STUDS = 24.0
BalanceConfig.NOISE_BASE_PER_PLAYER = 3.0
BalanceConfig.NOISE_ZERG_THRESHOLD = 5
BalanceConfig.NOISE_ZERG_LINEAR = 14.0
BalanceConfig.NOISE_ZERG_QUADRATIC = 3.2
BalanceConfig.NOISE_SPRINT_ADD = 11.5
BalanceConfig.NOISE_SPRINT_ZERG_MULT = 0.12

-- CrowdNoiseHeat threat bands
BalanceConfig.NOISE_BAND_ELEVATED = 30.0
BalanceConfig.NOISE_BAND_LOUD = 60.0
BalanceConfig.NOISE_BAND_ZERG_BEACON = 80.0

--[[
	Returns calibrated scaling parameters for a given lobby size (clamped 1..20).
	Matches analytics/simulate_20p_fikom.py:get_match_scaling() 1:1.
]]
function BalanceConfig.getMatchScaling(playerCount: number): MatchScaling
	local n = math.clamp(
		math.floor(playerCount + 0.5),
		BalanceConfig.MIN_PLAYERS,
		BalanceConfig.MAX_PLAYERS
	)
	local thesisTapesRequired = math.clamp(math.floor(3 + (n - 1) * 9 / 19 + 0.5), 3, 12)
	local fusesRequired = math.clamp(2 + math.floor((n - 1) / 5), 2, 5)
	local radioBroadcastSeconds = math.clamp(math.floor(45 + (n - 1) * 45 / 19 + 0.5), 45, 90)
	local stalkerPatrolSpeed = math.floor((10.5 + (n - 1) * 0.20) * 100 + 0.5) / 100
	local stalkerHuntSpeed = math.floor((16.5 + (n - 1) * 0.18) * 100 + 0.5) / 100
	local mannequinCount = if n <= 10 then 1 else 2
	local mannequinSpeed = math.floor((15.0 + (n - 1) * 0.15) * 100 + 0.5) / 100
	local expectedDurationSec = math.floor(620 + (n - 1) * 14.5 + 0.5)

	return {
		playerCount = n,
		thesisTapesRequired = thesisTapesRequired,
		fusesRequired = fusesRequired,
		breakersRequired = BalanceConfig.BREAKERS_REQUIRED,
		radioBroadcastSeconds = radioBroadcastSeconds,
		stalkerPatrolSpeed = stalkerPatrolSpeed,
		stalkerHuntSpeed = stalkerHuntSpeed,
		mannequinCount = mannequinCount,
		mannequinSpeed = mannequinSpeed,
		crowdNoiseThreshold = BalanceConfig.NOISE_ZERG_THRESHOLD,
		expectedDurationSec = expectedDurationSec,
		sanityDrainPerSec = BalanceConfig.SANITY_BASE_DARK_DRAIN,
		squadSanityAura = BalanceConfig.SANITY_SQUAD_AURA_PER_MATE,
		downedBleedoutSeconds = BalanceConfig.DOWNED_BLEEDOUT_SEC,
		reviveSeconds = BalanceConfig.REVIVE_DURATION_SEC,
		cctvPingCooldownSeconds = BalanceConfig.CCTV_PING_COOLDOWN_SEC,
	}
end

--[[
	Computes CrowdNoiseHeat in [0, 100] inside a 24-stud cluster.
	@param nearbyPlayers Total players inside the cluster (including self).
	@param sprintingCount Number of players currently sprinting (clamped 0..nearbyPlayers).
]]
function BalanceConfig.calculateCrowdNoise(nearbyPlayers: number, sprintingCount: number): number
	local players = math.max(0, math.floor(nearbyPlayers))
	if players == 0 then
		return 0.0
	end
	local sprinters = math.clamp(math.floor(sprintingCount), 0, players)
	local base = players * BalanceConfig.NOISE_BASE_PER_PLAYER
	local excess = math.max(0, players - BalanceConfig.NOISE_ZERG_THRESHOLD)
	local zergPenalty = BalanceConfig.NOISE_ZERG_LINEAR * excess
		+ BalanceConfig.NOISE_ZERG_QUADRATIC * excess * excess
	local sprintNoise = BalanceConfig.NOISE_SPRINT_ADD
		* sprinters
		* (1.0 + BalanceConfig.NOISE_SPRINT_ZERG_MULT * excess)

	return math.clamp(base + zergPenalty + sprintNoise, 0.0, 100.0)
end

--[[
	Classifies a CrowdNoiseHeat score into its gameplay threat band.
]]
function BalanceConfig.getNoiseBand(heat: number): NoiseBand
	if heat >= BalanceConfig.NOISE_BAND_ZERG_BEACON then
		return "ZergBeacon"
	elseif heat >= BalanceConfig.NOISE_BAND_LOUD then
		return "Loud"
	elseif heat >= BalanceConfig.NOISE_BAND_ELEVATED then
		return "Elevated"
	end
	return "Quiet"
end

--[[
	Computes net sanity change per second (positive = recovery, negative = drain).
	@param inDarkness True when player is outside lit safe zones / flickering areas.
	@param nearbySquadCount Count of OTHER teammates within aura range (capped at 3).
	@param isDowned True while bleeding out (45s timer).
	@param isEntityNear True when Sang Penguji Malam or Manekin Penyiaran is within threat range.
]]
function BalanceConfig.calculateSanityDelta(
	inDarkness: boolean,
	nearbySquadCount: number,
	isDowned: boolean,
	isEntityNear: boolean
): number
	local delta = 0.0
	if inDarkness then
		delta -= BalanceConfig.SANITY_BASE_DARK_DRAIN
	else
		delta += BalanceConfig.SANITY_LIGHT_RECOVERY
	end
	if isEntityNear then
		delta -= BalanceConfig.SANITY_ENTITY_NEAR_DRAIN
	end
	if isDowned then
		delta -= BalanceConfig.SANITY_DOWNED_DRAIN
	end
	local effectiveMates =
		math.clamp(math.floor(nearbySquadCount), 0, BalanceConfig.SANITY_SQUAD_AURA_MAX_MATES)
	delta += effectiveMates * BalanceConfig.SANITY_SQUAD_AURA_PER_MATE

	return math.floor(delta * 10000 + 0.5) / 10000
end

return BalanceConfig
