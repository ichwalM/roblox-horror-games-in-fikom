--!strict
--[[
	Types.luau
	Strict Luau type definitions & payload contracts for "MALAM DI GEDUNG FIKOM" (20P).
	Owned by `pm` — imported across Server, Client, Shared modules, and QA simulation suites.
]]

export type FloorId = "F1" | "F2" | "F3" | "F4"

export type FloorFolderName =
	"Floor1_DekanatWS"
	| "Floor2_ICLabs"
	| "Floor3_AulaKelasLibrary"
	| "Floor4_Classrooms"

export type RoomId =
	"F1_OS_West"
	| "F1_OS_Front"
	| "F1_GZ_West"
	| "F1_GZ_East"
	| "F1_DS_Dean"
	| "F1_TL_Dean"
	| "F1_SS_Shop"
	| "F1_VD1_Office"
	| "F1_VD3_Office"
	| "F1_DeanCorridor"
	| "F1_MR_Meeting"
	| "F1_AR_ArchiveMid"
	| "F1_VD2_Office"
	| "F1_AR_Admin"
	| "F1_WS_WorkingSpace"
	| "F1_KT_Kitchen"
	| "F1_WH_North"
	| "F1_TL_Mid"
	| "F1_VD4_Office"
	| "F1_GR_Guest"
	| "F1_ProdiTI"
	| "F1_ProdiSI"
	| "F1_AR_ArchiveEast"
	| "F1_ER1_Logistics"
	| "F1_ER2_Archive"
	| "F1_EL_StudentExec"
	| "F1_PR_Musholla"
	| "F1_ST_StairsSouth"
	| "F1_LR_Lecturer"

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
	| "FikomCodeTerminal"
	| "FikomClueBoard"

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
	| "CodingPuzzleSync"
	| "CodingPuzzleSubmit"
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
	| "OpenTerminal"
	| "ReadClueBoard"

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
	| "Jumpscare"
	| "ExorcismPurge"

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

-- 13 & 14. CodingPuzzleSync / CodingPuzzleSubmit (v1.3.0 Compile Against Darkness)
export type CodingDifficulty = "Easy" | "Medium" | "Hard"

export type CodingSlotSpec = {
	slotIndex: number,
	placeholder: string,
	options: { string },
	correctOption: string,
}

export type CodingTerminalSpec = {
	id: string,
	title: string,
	subtitle: string,
	language: string,
	difficulty: CodingDifficulty,
	tierNumber: number,
	room: RoomId,
	floor: FloorId,
	position: Vector3,
	codeLines: { string },
	slots: { CodingSlotSpec },
	rewardRooms: { RoomId },
	clueId: string?,
	isKillSwitch: boolean,
	minPredecessors: number,
	hintText: string,
}

export type ClueBoardSpec = {
	id: string,
	title: string,
	room: RoomId,
	floor: FloorId,
	position: Vector3,
	clueKey: string,
	clueValue: string,
	targetTerminalId: string,
	displayText: string,
}

export type CodingPuzzleSyncPayload = {
	solvedTerminalIds: { string },
	discoveredClueIds: { string },
	killSwitchProgress: number,
	exorcismCompleted: boolean,
	totalTerminals: number,
	openTerminalId: string?,
	feedbackTerminalId: string?,
	feedbackOk: boolean?,
	feedbackMessage: string?,
	cooldownRemainingSec: number?,
}

export type CodingPuzzleSubmitPayload = {
	action: "Open"
		| "Close"
		| "Submit"
		| "ReadClue"
		| "QA_Teleport"
		| "QA_ToggleAI"
		| "QA_RefillVitals"
		| "QA_TestJumpscare",
	terminalId: string?,
	clueId: string?,
	answers: { string }?,
}

local Types = {}
return table.freeze(Types)
