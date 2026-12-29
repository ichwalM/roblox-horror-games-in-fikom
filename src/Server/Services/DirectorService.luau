--!strict
--[[
	DirectorService.luau
	AI Tension Director for "MALAM DI GEDUNG FIKOM UMI".
	Monitors aggregate Crowd-Noise Heat, floor occupancy, and Sanity across F1 (and future F2-F4).
	Triggers localized light flickers, Meeting Room/Working Space anomalies, server static cues,
	ambient horror cues, and Blackout Hunts during Phase 3 or extreme zerg spikes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BalanceConfig = require(Shared:WaitForChild("BalanceConfig"))
local Constants = require(Shared:WaitForChild("Constants"))
local LoreData = require(Shared:WaitForChild("LoreData"))
local Types = require(Shared:WaitForChild("Types"))

export type ServiceDeps = {
	mapControllers: any?,
	sendCueAll: ((payload: Types.DirectorCuePayload) -> ())?,
	sendCuePlayer: ((player: Player, payload: Types.DirectorCuePayload) -> ())?,
	onNoiseSpike: ((position: Vector3, floor: Types.FloorId, heat: number) -> ())?,
	onBlackoutTriggered: ((active: boolean) -> ())?,
}

export type DirectorContext = {
	phase: Types.RoundPhase,
	hotspot: {
		userId: number,
		position: Vector3,
		floor: Types.FloorId,
		room: Types.RoomId?,
		heat: number,
		clusterSize: number,
		sprintingCount: number,
		band: Types.NoiseBand,
	}?,
	averageSanity: number,
	floorOccupancy: { [Types.FloorId]: number },
	nowSec: number?,
}

local DirectorService = {}

local DEPS: ServiceDeps = {}
local TENSION = 0.1
local BLACKOUT_ACTIVE = false
local CURRENT_PRESET: Types.LightingPresetName = Constants.LightingPresets.LockdownAmbient

local LAST_FLICKER_TIME = -100
local LAST_CROWD_WARN_TIME = -100
local LAST_AMBIENT_TIME = -100
local LAST_PROJECTOR_TIME = -100
local LAST_RADIO_STATIC_TIME = -100
local LAST_LIGHTNING_TIME = 0.0
local LAST_CLOCK_SEC = 0.0
local ACTIVE_MODIFIER_SPEC: any = nil

local FLICKER_COOLDOWN_SEC = 10.0
local CROWD_WARN_COOLDOWN_SEC = 9.0
local AMBIENT_COOLDOWN_SEC = 18.0
local PROJECTOR_COOLDOWN_SEC = 30.0
local RADIO_STATIC_COOLDOWN_SEC = 24.0

function DirectorService.init(deps: ServiceDeps?)
	if deps then
		DEPS = deps
	end
end

function DirectorService.resetForNewRound()
	TENSION = 0.1
	BLACKOUT_ACTIVE = false
	CURRENT_PRESET = Constants.LightingPresets.LockdownAmbient
	LAST_FLICKER_TIME = -100
	LAST_CROWD_WARN_TIME = -100
	LAST_AMBIENT_TIME = -100
	LAST_PROJECTOR_TIME = -100
	LAST_RADIO_STATIC_TIME = -100
	LAST_LIGHTNING_TIME = LAST_CLOCK_SEC
	ACTIVE_MODIFIER_SPEC = nil
	if DEPS.mapControllers and typeof(DEPS.mapControllers.setBuildingBlackout) == "function" then
		DEPS.mapControllers.setBuildingBlackout(false)
	end
end

local F1_BLACKOUT_SECTOR_ROOMS: { Types.RoomId } = {
	Constants.Rooms.F1_DS_Dean,
	Constants.Rooms.F1_VD1_Office,
	Constants.Rooms.F1_VD2_Office,
	Constants.Rooms.F1_VD3_Office,
	Constants.Rooms.F1_DeanCorridor,
	Constants.Rooms.F1_MR_Meeting,
	Constants.Rooms.F1_ProdiTI,
	Constants.Rooms.F1_ProdiSI,
	Constants.Rooms.F1_AR_ArchiveEast,
	Constants.Rooms.F1_ER1_Logistics,
	Constants.Rooms.F1_ER2_Archive,
	Constants.Rooms.F1_LR_Lecturer,
}

function DirectorService.setModifierSpec(spec: any)
	ACTIVE_MODIFIER_SPEC = spec
	LAST_LIGHTNING_TIME = LAST_CLOCK_SEC
	if spec and spec.initialBlackoutFloor then
		if DEPS.mapControllers and typeof(DEPS.mapControllers.setFloorPower) == "function" then
			DEPS.mapControllers.setFloorPower(spec.initialBlackoutFloor, false)
		end
		-- Flicker / dim East Wing & Dekanat blackout sector rooms on active Lantai 1
		if spec.initialBlackoutFloor == Constants.Floors.F1 then
			for _, roomId in ipairs(F1_BLACKOUT_SECTOR_ROOMS) do
				if
					DEPS.mapControllers
					and typeof(DEPS.mapControllers.flickerRoomLights) == "function"
				then
					DEPS.mapControllers.flickerRoomLights(roomId, 6.0)
				end
			end
		end
		DirectorService.broadcastCue({
			cueType = Constants.DirectorCueTypes.SystemToast,
			soundKey = "BreakerToggleClunk",
			floor = spec.initialBlackoutFloor,
			room = Constants.Rooms.F1_DeanCorridor,
			message = "PERINGATAN: Sayap Timur & Dekanat F1 padam total! Pulihkan Panel Listrik F1!",
			durationSec = 5.0,
		})
	end
end

function DirectorService.broadcastCue(payload: Types.DirectorCuePayload)
	if DEPS.sendCueAll then
		DEPS.sendCueAll(payload)
	end
end

function DirectorService.sendCueToPlayer(player: Player, payload: Types.DirectorCuePayload)
	if DEPS.sendCuePlayer then
		DEPS.sendCuePlayer(player, payload)
	end
end

function DirectorService.applyLightingPreset(preset: Types.LightingPresetName)
	CURRENT_PRESET = preset
	if DEPS.mapControllers and typeof(DEPS.mapControllers.setLightingPreset) == "function" then
		DEPS.mapControllers.setLightingPreset(preset)
	end
	DirectorService.broadcastCue({
		cueType = Constants.DirectorCueTypes.LightingPreset,
		preset = preset,
	})
end

function DirectorService.isBlackoutActive(): boolean
	return BLACKOUT_ACTIVE
end

function DirectorService.getTension(): number
	return TENSION
end

function DirectorService.getCurrentPreset(): Types.LightingPresetName
	return CURRENT_PRESET
end

function DirectorService.triggerBlackout(reason: string?)
	if BLACKOUT_ACTIVE then
		return
	end
	BLACKOUT_ACTIVE = true
	TENSION = 1.0
	if DEPS.mapControllers and typeof(DEPS.mapControllers.setBuildingBlackout) == "function" then
		DEPS.mapControllers.setBuildingBlackout(true)
	end
	DirectorService.applyLightingPreset(Constants.LightingPresets.BlackoutHunt)
	DirectorService.broadcastCue({
		cueType = Constants.DirectorCueTypes.SoundStinger,
		soundKey = "EmergencyBroadcastSiren",
		message = reason or LoreData.BroadcastDialogue.BlackoutStart,
		intensity = 1.0,
		durationSec = 6.0,
	})
	if DEPS.onBlackoutTriggered then
		DEPS.onBlackoutTriggered(true)
	end
end

function DirectorService.flickerRoom(
	roomId: Types.RoomId,
	floor: Types.FloorId,
	durationSec: number?
)
	local dur = durationSec or 3.5
	if DEPS.mapControllers and typeof(DEPS.mapControllers.flickerRoomLights) == "function" then
		DEPS.mapControllers.flickerRoomLights(roomId, dur)
	end
	DirectorService.broadcastCue({
		cueType = Constants.DirectorCueTypes.FlickerPulse,
		soundKey = "FluorescentHum",
		room = roomId,
		floor = floor,
		durationSec = dur,
		intensity = math.clamp(TENSION + 0.25, 0.3, 1.0),
	})
end

function DirectorService.step(dt: number, ctx: DirectorContext)
	if dt <= 0 then
		return
	end
	local nowSec = ctx.nowSec or (LAST_CLOCK_SEC + dt)
	LAST_CLOCK_SEC = nowSec
	local hotspot = ctx.hotspot
	local phase = ctx.phase

	if
		phase == Constants.RoundPhases.LobbyWaiting
		or phase == Constants.RoundPhases.PostMatchSummary
	then
		return
	end

	-- Compute target tension from Crowd-Noise Heat, average sanity, and round phase
	local noiseFactor = if hotspot then math.clamp(hotspot.heat / 100, 0, 1) else 0
	local sanityFactor = math.clamp((100 - ctx.averageSanity) / 100, 0, 1)
	local phaseBonus = 0.0
	if phase == Constants.RoundPhases.Phase2_PowerAndBroadcast then
		phaseBonus = 0.25
	elseif phase == Constants.RoundPhases.Phase3_BlackoutEscape then
		phaseBonus = 0.55
	end

	local targetTension =
		math.clamp(noiseFactor * 0.55 + sanityFactor * 0.35 + phaseBonus, 0.08, 1.0)
	TENSION += (targetTension - TENSION) * math.min(1, dt * 0.65)

	-- Anti-zerg spike response
	if
		hotspot
		and (
			hotspot.heat >= BalanceConfig.NOISE_BAND_ZERG_BEACON
			or hotspot.clusterSize > BalanceConfig.NOISE_ZERG_THRESHOLD
		)
	then
		if (nowSec - LAST_CROWD_WARN_TIME) >= CROWD_WARN_COOLDOWN_SEC then
			LAST_CROWD_WARN_TIME = nowSec
			DirectorService.broadcastCue({
				cueType = Constants.DirectorCueTypes.CrowdNoiseWarning,
				soundKey = "HeartbeatPulse",
				floor = hotspot.floor,
				room = hotspot.room,
				worldPosition = hotspot.position,
				intensity = math.clamp(hotspot.heat / 100, 0.5, 1.0),
				message = string.format(
					"TERLALU RAMAI (%d orang)! Sang Penguji Malam mendengar langkah kalian!",
					hotspot.clusterSize
				),
				durationSec = 4.0,
			})
			if DEPS.onNoiseSpike then
				DEPS.onNoiseSpike(hotspot.position, hotspot.floor, hotspot.heat)
			end
		end

		if (nowSec - LAST_FLICKER_TIME) >= FLICKER_COOLDOWN_SEC then
			LAST_FLICKER_TIME = nowSec
			DirectorService.flickerRoom(
				hotspot.room or Constants.Rooms.F1_DeanCorridor,
				hotspot.floor,
				3.5
			)
			if not BLACKOUT_ACTIVE then
				DirectorService.applyLightingPreset(Constants.LightingPresets.FlickerWarning)
			end
		end
	elseif not BLACKOUT_ACTIVE and TENSION < 0.45 then
		if CURRENT_PRESET == Constants.LightingPresets.FlickerWarning then
			DirectorService.applyLightingPreset(Constants.LightingPresets.LockdownAmbient)
		end
	end

	-- Meeting Room / Working Space anomaly when players occupy F1 or tension rises
	if
		(ctx.floorOccupancy.F1 or 0) > 0
		and TENSION >= 0.35
		and (nowSec - LAST_PROJECTOR_TIME) >= PROJECTOR_COOLDOWN_SEC
	then
		LAST_PROJECTOR_TIME = nowSec
		DirectorService.flickerRoom(Constants.Rooms.F1_MR_Meeting, Constants.Floors.F1, 4.0)
	end

	-- Emergency Server / Archive static cue during Phase 2 or high tension on F1
	if
		(
			(ctx.floorOccupancy.F1 or 0) > 0
			or phase == Constants.RoundPhases.Phase2_PowerAndBroadcast
		) and (nowSec - LAST_RADIO_STATIC_TIME) >= RADIO_STATIC_COOLDOWN_SEC
	then
		LAST_RADIO_STATIC_TIME = nowSec
		DirectorService.broadcastCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "RadioStaticLoop",
			floor = Constants.Floors.F1,
			room = Constants.Rooms.F1_ER2_Archive,
			intensity = math.clamp(TENSION, 0.3, 0.9),
			durationSec = 3.0,
		})
	end

	-- Ambient horror cue on low sanity / high tension
	if TENSION >= 0.5 and (nowSec - LAST_AMBIENT_TIME) >= AMBIENT_COOLDOWN_SEC then
		LAST_AMBIENT_TIME = nowSec
		DirectorService.broadcastCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "FootstepEntityHeavy",
			floor = if hotspot then hotspot.floor else Constants.Floors.F1,
			room = if hotspot then hotspot.room else Constants.Rooms.F1_LR_Lecturer,
			intensity = TENSION,
			durationSec = 2.0,
		})
	end

	-- Storm lightning modifier ("HujanBadaiPetir")
	if
		ACTIVE_MODIFIER_SPEC
		and typeof(ACTIVE_MODIFIER_SPEC.lightningIntervalSec) == "number"
		and ACTIVE_MODIFIER_SPEC.lightningIntervalSec > 0
		and (nowSec - LAST_LIGHTNING_TIME) >= ACTIVE_MODIFIER_SPEC.lightningIntervalSec
	then
		LAST_LIGHTNING_TIME = nowSec
		local flashRoom = if hotspot and hotspot.room
			then hotspot.room
			else Constants.Rooms.F1_WS_WorkingSpace
		local flashFloor = if hotspot then hotspot.floor else Constants.Floors.F1
		DirectorService.flickerRoom(flashRoom, flashFloor, 2.2)
		DirectorService.broadcastCue({
			cueType = Constants.DirectorCueTypes.SoundStinger,
			soundKey = "FootstepEntityHeavy",
			floor = flashFloor,
			room = flashRoom,
			intensity = 0.85,
			durationSec = 1.5,
		})
	end

	-- Enforce Blackout Hunt during Phase 3
	if phase == Constants.RoundPhases.Phase3_BlackoutEscape and not BLACKOUT_ACTIVE then
		DirectorService.triggerBlackout(LoreData.BroadcastDialogue.BlackoutStart)
	end
end

return DirectorService
