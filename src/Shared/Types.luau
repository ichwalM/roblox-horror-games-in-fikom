--!strict
--[[
	Types.luau
	Strict Luau type definitions & payload contracts for "MALAM DI GEDUNG FIKOM" (20P).
	Owned by `pm` — imported across Server, Client, Shared modules, and QA simulation suites.
]]

export type FloorId = "B1" | "F1" | "F2" | "F3"

export type FloorFolderName =
	"Basement_B1"
	| "Floor1_LobbyTUAuditorium"
	| "Floor2_ClassesAndLabs"
	| "Floor3_BroadcastingWing"

export type RoomId =
	"B1_Archive"
	| "B1_Darkroom"
	| "B1_Electrical"
	| "B1_CanteenMusholla"
	| "B1_ParkingShutter"
	| "F1_MainLobby"
	| "F1_TataUsaha"
	| "F1_Auditorium"
	| "F1_SecurityCCTV"
	| "F1_Corridor"
	| "F1_Restroom"
	| "F2_Classroom201"
	| "F2_Classroom202"
	| "F2_Classroom203"
	| "F2_MultimediaLab"
	| "F2_ThesisDefenseRoom"
	| "F2_VoidBalcony"
	| "F3_TVGreenScreenStudio"
	| "F3_MasterControlRoom"
	| "F3_FikomFMRadio"
	| "F3_EmergencyStair"

export type FikomTag =
	"FikomDoor"
	| "FikomLocker"
	| "FikomUnderDesk"
	| "FikomBreaker"
	| "FikomFuseSocket"
	| "FikomFuseItem"
	| "FikomThesisTape"
	| "FikomRadioConsole"
	| "FikomCCTV"
	| "FikomExitShutter"
	| "FikomSpawn"
	| "FikomWaypoint"
	| "FikomSafeZone"
	| "FikomLightFixture"

export type RemoteName =
	"RoundStateSync"
	| "PlayerVitalsSync"
	| "ObjectiveSync"
	| "InteractRequest"
	| "ToggleFlashlight"
	| "MovementStateRequest"
	| "ReviveRequest"
	| "CCTVPingRequest"
	| "DirectorCue"
	| "MatchSummarySync"
	| "ProfileSync"
	| "FlashlightAimUnreliable"

export type RoundPhase =
	"LobbyWaiting"
	| "LockdownIntro"
	| "Phase1_Investigation"
	| "Phase2_PowerAndBroadcast"
	| "Phase3_BlackoutEscape"
	| "PostMatchSummary"

export type PlayerStatus = "Alive" | "Hidden" | "Downed" | "Escaped" | "Dead" | "Spectating"

export type MovementState = "Walk" | "Sprint" | "Crouch" | "Hidden"

export type InteractAction =
	"ToggleDoor"
	| "EnterHide"
	| "ExitHide"
	| "CollectTape"
	| "PickupFuse"
	| "InsertFuse"
	| "FlipBreaker"
	| "OperateRadio"
	| "AccessCCTV"
	| "TriggerExit"

export type EntityType = "SangPengujiMalam" | "ManekinPenyiaran"

export type EntityState =
	"Idle"
	| "Patrol"
	| "InvestigateNoise"
	| "Hunt"
	| "Search"
	| "Cooldown"
	| "FrozenObserved"
	| "WeepingStalk"

export type LightingPresetName =
	"LockdownAmbient"
	| "FlickerWarning"
	| "BlackoutHunt"
	| "DarkroomRed"
	| "RadioClimax"

export type DirectorCueType =
	"LightingPreset"
	| "SoundStinger"
	| "FlickerPulse"
	| "CrowdNoiseWarning"
	| "CCTVPingAlert"
	| "LoreUnlocked"
	| "SystemToast"

export type NightModifierId =
	"NormalLockdown"
	| "HujanBadaiPetir"
	| "PemadamanSektorF2"
	| "PengujiTamu"
	| "SiaranCepat"

export type NightModifierSpec = {
	id: NightModifierId,
	title: string,
	subtitle: string,
	mannequinMultiplier: number,
	maxMannequins: number,
	radioDurationMultiplier: number,
	stalkerSpeedMultiplier: number,
	sanityDrainMultiplier: number,
	initialBlackoutFloor: FloorId?,
	lightningIntervalSec: number?,
}

-- BalanceConfig Contracts
export type NoiseBand = "Quiet" | "Elevated" | "Loud" | "ZergBeacon"

export type MatchScaling = {
	playerCount: number,
	thesisTapesRequired: number,
	fusesRequired: number,
	breakersRequired: number,
	radioBroadcastSeconds: number,
	stalkerPatrolSpeed: number,
	stalkerHuntSpeed: number,
	mannequinCount: number,
	mannequinSpeed: number?,
	crowdNoiseThreshold: number,
	expectedDurationSec: number,
	sanityDrainPerSec: number?,
	squadSanityAura: number?,
	downedBleedoutSeconds: number?,
	reviveSeconds: number?,
	cctvPingCooldownSeconds: number?,
}

-- AssetManifest & LoreData Contracts
export type SoundEffectSpec = {
	pitchOctave: number?,
	reverbDecayTime: number?,
	reverbWetLevel: number?,
	distortionLevel: number?,
	lowGain: number?,
	midGain: number?,
	highGain: number?,
}

export type SoundRecipe = {
	soundId: string,
	volume: number,
	playbackSpeed: number,
	looped: boolean,
	rollOffMaxDistance: number?,
	effects: SoundEffectSpec?,
}

export type MaterialSwatch = {
	material: Enum.Material,
	color: Color3,
	description: string?,
}

export type LightingPresetSpec = {
	ambient: Color3,
	outdoorAmbient: Color3,
	brightness: number,
	clockTime: number,
	fogColor: Color3,
	fogStart: number,
	fogEnd: number,
	tintColor: Color3?,
	contrast: number?,
	saturation: number?,
	bloomIntensity: number?,
	atmosphereDensity: number?,
}

export type ThesisTapeLore = {
	id: string,
	title: string,
	floor: FloorId,
	room: RoomId,
	author: string,
	timestamp: string,
	transcript: string,
}

export type CCTVCameraSpec = {
	id: string,
	label: string,
	floor: FloorId,
	room: RoomId,
	position: Vector3?,
	lookAt: Vector3?,
}

export type EntityDossier = {
	id: EntityType,
	name: string,
	subtitle: string,
	originRoom: RoomId,
	behaviorSummary: string,
	counterplayTip: string,
}

-- MapLayout Contracts
export type RoomSpec = {
	id: RoomId,
	floor: FloorId,
	displayName: string,
	center: Vector3,
	size: Vector3,
	paletteKey: string?,
}

export type WaypointNode = {
	id: string,
	floor: FloorId,
	room: RoomId,
	position: Vector3,
	neighbors: { string },
}

-- Remote Payload Schemas (Server <-> Client)

-- 1. RoundStateSync (Server -> All Clients)
export type RoundStatePayload = {
	phase: RoundPhase,
	phaseTimeRemaining: number,
	elapsedMatchSec: number,
	activePlayerCount: number,
	aliveCount: number,
	escapedCount: number,
	promptTitle: string?,
	promptSubtitle: string?,
	modifierId: NightModifierId?,
	modifierTitle: string?,
	modifierSubtitle: string?,
}

-- 2. PlayerVitalsSync (Server -> All Clients @ 10Hz Batched; v1.1.0 Luau buffer via VitalsCodec)
export type PlayerVitalRecord = {
	userId: number,
	name: string,
	status: PlayerStatus,
	movement: MovementState,
	floor: FloorId,
	room: RoomId?,
	health: number,
	stamina: number,
	sanity: number,
	battery: number,
	crowdNoise: number,
	flashlightOn: boolean,
	bleedoutRemaining: number,
	carryingFuse: boolean,
	tapesCollected: number,
	reviveProgress: number?,
	voiceActive: boolean?,
	voiceNoise: number?,
}

export type PlayerVitalsBatchPayload = {
	serverTime: number,
	players: { PlayerVitalRecord },
}

export type VitalsWirePacket = buffer | PlayerVitalsBatchPayload

-- 3. ObjectiveSync (Server -> All Clients, Event-Driven Delta/Snapshot)
export type ObjectiveSyncPayload = {
	phase: RoundPhase,
	tapesCollected: number,
	tapesRequired: number,
	collectedTapeIds: { string },
	fusesInserted: number,
	fusesRequired: number,
	breakersFlipped: number,
	breakersRequired: number,
	powerRestored: boolean,
	radioProgressSec: number,
	radioRequiredSec: number,
	radioBroadcastComplete: boolean,
	exitShutterOpen: boolean,
	escapedUserIds: { number },
}

-- 4. InteractRequest (Client -> Server)
export type InteractRequestPayload = {
	targetId: string,
	tag: FikomTag,
	action: InteractAction,
	targetInstance: Instance?,
}

-- 5. ToggleFlashlight (Client -> Server)
export type ToggleFlashlightPayload = {
	enabled: boolean?,
}

-- 6. MovementStateRequest (Client -> Server)
export type MovementStateRequestPayload = {
	state: MovementState,
}

-- 7. ReviveRequest (Client -> Server)
export type ReviveRequestPayload = {
	targetUserId: number,
	active: boolean,
}

-- 8. CCTVPingRequest (Client -> Server)
export type CCTVPingRequestPayload = {
	cameraId: string,
	alertKind: ("Entity" | "Objective" | "Hazard")?,
}

-- 9. DirectorCue (Server -> Client / All Clients)
export type DirectorCuePayload = {
	cueType: DirectorCueType,
	preset: LightingPresetName?,
	soundKey: string?,
	room: RoomId?,
	floor: FloorId?,
	worldPosition: Vector3?,
	cameraId: string?,
	loreId: string?,
	message: string?,
	intensity: number?,
	durationSec: number?,
}

-- 10. MatchSummarySync (Server -> All Clients)
export type PlayerMatchStat = {
	userId: number,
	name: string,
	finalStatus: PlayerStatus,
	tapesCollected: number,
	fusesInstalled: number,
	revivesPerformed: number,
	cctvPingsSent: number,
	peakCrowdNoise: number,
}

export type MatchAwardEntry = {
	userId: number,
	name: string,
	label: string,
	value: number,
}

export type MatchAwardsTable = {
	MostEvidence: MatchAwardEntry?,
	TeamMedic: MatchAwardEntry?,
	ChaseSurvivor: MatchAwardEntry?,
	CCTVSpotter: MatchAwardEntry?,
}

export type MatchSummaryPayload = {
	victory: boolean,
	outcomeReason: string,
	durationSec: number,
	totalPlayers: number,
	escapedCount: number,
	tapesCollected: number,
	tapesRequired: number,
	unlockedTapeIds: { string },
	playerStats: { PlayerMatchStat },
	awards: MatchAwardsTable?,
	modifierId: NightModifierId?,
}

-- 11. ProfileSync (Server -> Client Persistent Profile & 12-Tape Lore Archive)
export type PlayerProfileData = {
	schemaVersion: number,
	matchesPlayed: number,
	matchesEscaped: number,
	totalTapesCollected: number,
	totalRevives: number,
	totalCctvPings: number,
	unlockedTapeIds: { string },
	unlockedTitles: { string },
	equippedTitle: string?,
	lastModifierPlayed: NightModifierId?,
}

export type ProfileSyncPayload = {
	userId: number,
	profile: PlayerProfileData,
	newlyUnlockedTapeId: string?,
}

-- 12. FlashlightAimUnreliable (Bidirectional UnreliableRemoteEvent @ 10Hz)
export type ClientFlashlightAimPayload = {
	pitchDeg: number,
	yawDeg: number,
}

export type ReplicatedFlashlightAimEntry = {
	userId: number,
	pitchDeg: number,
	yawDeg: number,
}

export type ServerFlashlightAimBatchPayload = {
	entries: { ReplicatedFlashlightAimEntry },
}

-- Runtime Entity Snapshot (Server Services, 3D Rig Builder & QA Inspection)
export type EntityRuntimeSnapshot = {
	id: string,
	entityType: EntityType,
	state: EntityState,
	floor: FloorId,
	room: RoomId?,
	position: Vector3,
	yawRad: number?,
	targetUserId: number?,
	currentSpeed: number,
	rigName: string?,
	isObserved: boolean?,
}

local Types = {}
return table.freeze(Types)
