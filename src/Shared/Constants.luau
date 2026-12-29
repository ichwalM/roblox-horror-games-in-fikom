--!strict
--[[
	Constants.luau
	Canonical shared constants for "MALAM DI GEDUNG FIKOM" (20-Player Cooperative Horror).
	v1.2.0-F1: High-Fidelity Gedung FIKOM UMI Makassar (Lantai 1 Target + F2..F4 Hooks).
	Owned by `pm` — locked contract across Server, Client, Map, Data, Lore, and QA tests.
]]

local Constants = {}

-- Identity, Campus & Timezone (FIKOM UMI Makassar, WITA UTC+8)
Constants.GAME_TITLE = "MALAM DI GEDUNG FIKOM"
Constants.CAMPUS_NAME = "Fakultas Ilmu Komputer — Universitas Muslim Indonesia"
Constants.CAMPUS_SHORT = "FIKOM UMI Makassar"
Constants.CAMPUS_ADDRESS = "Kampus II Jl. Urip Sumoharjo Km. 5, Makassar"
Constants.TIMEZONE = "WITA"
Constants.TIMEZONE_OFFSET_HOURS = 8

-- Lobby & Networking Budgets
Constants.MAX_PLAYERS = 20
Constants.MIN_PLAYERS_TO_START = 1
Constants.NETWORK_HZ = 10
Constants.NETWORK_TICK_SEC = 1 / Constants.NETWORK_HZ
Constants.MAX_EGRESS_KBPS_PER_CLIENT = 28

-- Spatial & Interaction Thresholds (Studs / Seconds)
Constants.MAX_INTERACT_DISTANCE = 12.0
Constants.MAX_REVIVE_DISTANCE = 10.0
Constants.HIDING_EXIT_OFFSET_STUDS = 3.5
Constants.SQUAD_AURA_RADIUS_STUDS = 24.0
Constants.CROWD_NOISE_RADIUS_STUDS = 24.0
Constants.ZERG_PENALTY_PLAYER_THRESHOLD = 5
Constants.MANNEQUIN_OBSERVE_RANGE_STUDS = 65.0
Constants.MANNEQUIN_OBSERVE_DOT_THRESHOLD = 0.55

-- Movement Speeds (Studs / Sec — synced with BalanceConfig)
Constants.SPEED_WALK = 12.0
Constants.SPEED_SPRINT = 21.0
Constants.SPEED_CROUCH = 7.0
Constants.SPEED_DOWNED_CRAWL = 4.0

-- Remotes Folder & Root Names
Constants.REMOTES_FOLDER_NAME = "Remotes"
Constants.MAP_ROOT_NAME = "FikomMap"
Constants.ENTITIES_ROOT_NAME = "FikomEntities"

Constants.Remotes = table.freeze({
	RoundStateSync = "RoundStateSync",
	PlayerVitalsSync = "PlayerVitalsSync",
	ObjectiveSync = "ObjectiveSync",
	InteractRequest = "InteractRequest",
	ToggleFlashlight = "ToggleFlashlight",
	MovementStateRequest = "MovementStateRequest",
	ReviveRequest = "ReviveRequest",
	CCTVPingRequest = "CCTVPingRequest",
	DirectorCue = "DirectorCue",
	MatchSummarySync = "MatchSummarySync",
	ProfileSync = "ProfileSync",
	CodingPuzzleSync = "CodingPuzzleSync",
	CodingPuzzleSubmit = "CodingPuzzleSubmit",
	FlashlightAimUnreliable = "FlashlightAimUnreliable",
})

Constants.UnreliableRemotes = table.freeze({
	FlashlightAimUnreliable = true,
})

-- CollectionService Instance Tags (14 Canonical Tags)
Constants.Tags = table.freeze({
	FikomDoor = "FikomDoor",
	FikomLocker = "FikomLocker",
	FikomUnderDesk = "FikomUnderDesk",
	FikomBreaker = "FikomBreaker",
	FikomFuseSocket = "FikomFuseSocket",
	FikomFuseItem = "FikomFuseItem",
	FikomThesisTape = "FikomThesisTape",
	FikomRadioConsole = "FikomRadioConsole",
	FikomCCTV = "FikomCCTV",
	FikomExitShutter = "FikomExitShutter",
	FikomSpawn = "FikomSpawn",
	FikomWaypoint = "FikomWaypoint",
	FikomSafeZone = "FikomSafeZone",
	FikomLightFixture = "FikomLightFixture",
	FikomCodeTerminal = "FikomCodeTerminal",
	FikomClueBoard = "FikomClueBoard",
})

-- Canonical 4 Floors of Gedung FIKOM UMI Makassar (v1.2.0-F1 active: F1; F2..F4 hooks ready)
Constants.Floors = table.freeze({
	F1 = "F1",
	F2 = "F2",
	F3 = "F3",
	F4 = "F4",
})

Constants.FloorOrder = table.freeze({
	"F1",
	"F2",
	"F3",
	"F4",
})

Constants.ACTIVE_FLOORS = table.freeze({
	"F1",
})

Constants.FloorFolders = table.freeze({
	F1 = "Floor1_DekanatWS",
	F2 = "Floor2_ICLabs",
	F3 = "Floor3_AulaKelasLibrary",
	F4 = "Floor4_Classrooms",
})

-- Canonical 29 Lantai 1 Named Rooms (aligned with reference/dena/lantai1.jpeg)
Constants.Rooms = table.freeze({
	F1_OS_West = "F1_OS_West",
	F1_OS_Front = "F1_OS_Front",
	F1_GZ_West = "F1_GZ_West",
	F1_GZ_East = "F1_GZ_East",
	F1_DS_Dean = "F1_DS_Dean",
	F1_TL_Dean = "F1_TL_Dean",
	F1_SS_Shop = "F1_SS_Shop",
	F1_VD1_Office = "F1_VD1_Office",
	F1_VD3_Office = "F1_VD3_Office",
	F1_DeanCorridor = "F1_DeanCorridor",
	F1_MR_Meeting = "F1_MR_Meeting",
	F1_AR_ArchiveMid = "F1_AR_ArchiveMid",
	F1_VD2_Office = "F1_VD2_Office",
	F1_AR_Admin = "F1_AR_Admin",
	F1_WS_WorkingSpace = "F1_WS_WorkingSpace",
	F1_KT_Kitchen = "F1_KT_Kitchen",
	F1_WH_North = "F1_WH_North",
	F1_TL_Mid = "F1_TL_Mid",
	F1_VD4_Office = "F1_VD4_Office",
	F1_GR_Guest = "F1_GR_Guest",
	F1_ProdiTI = "F1_ProdiTI",
	F1_ProdiSI = "F1_ProdiSI",
	F1_AR_ArchiveEast = "F1_AR_ArchiveEast",
	F1_ER1_Logistics = "F1_ER1_Logistics",
	F1_ER2_Archive = "F1_ER2_Archive",
	F1_EL_StudentExec = "F1_EL_StudentExec",
	F1_PR_Musholla = "F1_PR_Musholla",
	F1_ST_StairsSouth = "F1_ST_StairsSouth",
	F1_LR_Lecturer = "F1_LR_Lecturer",
})

-- Canonical RoomOrder (1..29 <= 31: preserves 5-bit VitalsCodec roomIndex & 20B/player!)
Constants.RoomOrder = table.freeze({
	"F1_OS_West",
	"F1_OS_Front",
	"F1_GZ_West",
	"F1_GZ_East",
	"F1_DS_Dean",
	"F1_TL_Dean",
	"F1_SS_Shop",
	"F1_VD1_Office",
	"F1_VD3_Office",
	"F1_DeanCorridor",
	"F1_MR_Meeting",
	"F1_AR_ArchiveMid",
	"F1_VD2_Office",
	"F1_AR_Admin",
	"F1_WS_WorkingSpace",
	"F1_KT_Kitchen",
	"F1_WH_North",
	"F1_TL_Mid",
	"F1_VD4_Office",
	"F1_GR_Guest",
	"F1_ProdiTI",
	"F1_ProdiSI",
	"F1_AR_ArchiveEast",
	"F1_ER1_Logistics",
	"F1_ER2_Archive",
	"F1_EL_StudentExec",
	"F1_PR_Musholla",
	"F1_ST_StairsSouth",
	"F1_LR_Lecturer",
})

Constants.RoomsByFloor = table.freeze({
	F1 = Constants.RoomOrder,
	F2 = table.freeze({}),
	F3 = table.freeze({}),
	F4 = table.freeze({}),
})

Constants.RoomToFloor = table.freeze({
	F1_OS_West = "F1",
	F1_OS_Front = "F1",
	F1_GZ_West = "F1",
	F1_GZ_East = "F1",
	F1_DS_Dean = "F1",
	F1_TL_Dean = "F1",
	F1_SS_Shop = "F1",
	F1_VD1_Office = "F1",
	F1_VD3_Office = "F1",
	F1_DeanCorridor = "F1",
	F1_MR_Meeting = "F1",
	F1_AR_ArchiveMid = "F1",
	F1_VD2_Office = "F1",
	F1_AR_Admin = "F1",
	F1_WS_WorkingSpace = "F1",
	F1_KT_Kitchen = "F1",
	F1_WH_North = "F1",
	F1_TL_Mid = "F1",
	F1_VD4_Office = "F1",
	F1_GR_Guest = "F1",
	F1_ProdiTI = "F1",
	F1_ProdiSI = "F1",
	F1_AR_ArchiveEast = "F1",
	F1_ER1_Logistics = "F1",
	F1_ER2_Archive = "F1",
	F1_EL_StudentExec = "F1",
	F1_PR_Musholla = "F1",
	F1_ST_StairsSouth = "F1",
	F1_LR_Lecturer = "F1",
})

-- Round Lifecycle Phases
Constants.RoundPhases = table.freeze({
	LobbyWaiting = "LobbyWaiting",
	LockdownIntro = "LockdownIntro",
	Phase1_Investigation = "Phase1_Investigation",
	Phase2_PowerAndBroadcast = "Phase2_PowerAndBroadcast",
	Phase3_BlackoutEscape = "Phase3_BlackoutEscape",
	PostMatchSummary = "PostMatchSummary",
})

-- Player Life & Movement States
Constants.PlayerStatuses = table.freeze({
	Alive = "Alive",
	Hidden = "Hidden",
	Downed = "Downed",
	Escaped = "Escaped",
	Dead = "Dead",
	Spectating = "Spectating",
})

Constants.MovementStates = table.freeze({
	Walk = "Walk",
	Sprint = "Sprint",
	Crouch = "Crouch",
	Hidden = "Hidden",
})

-- Interaction Verbs for InteractRequest
Constants.InteractActions = table.freeze({
	ToggleDoor = "ToggleDoor",
	EnterHide = "EnterHide",
	ExitHide = "ExitHide",
	CollectTape = "CollectTape",
	PickupFuse = "PickupFuse",
	InsertFuse = "InsertFuse",
	FlipBreaker = "FlipBreaker",
	OperateRadio = "OperateRadio",
	AccessCCTV = "AccessCCTV",
	TriggerExit = "TriggerExit",
	OpenTerminal = "OpenTerminal",
	ReadClueBoard = "ReadClueBoard",
})

-- Entities & AI States
Constants.Entities = table.freeze({
	SangPengujiMalam = "SangPengujiMalam",
	ManekinPenyiaran = "ManekinPenyiaran",
})

Constants.EntityStates = table.freeze({
	Idle = "Idle",
	Patrol = "Patrol",
	InvestigateNoise = "InvestigateNoise",
	Hunt = "Hunt",
	Search = "Search",
	Cooldown = "Cooldown",
	FrozenObserved = "FrozenObserved",
	WeepingStalk = "WeepingStalk",
})

-- Lighting & Director Cue Presets (Aligned with AssetManifest)
Constants.LightingPresets = table.freeze({
	LockdownAmbient = "LockdownAmbient",
	FlickerWarning = "FlickerWarning",
	BlackoutHunt = "BlackoutHunt",
	DarkroomRed = "DarkroomRed",
	RadioClimax = "RadioClimax",
})

Constants.DirectorCueTypes = table.freeze({
	LightingPreset = "LightingPreset",
	SoundStinger = "SoundStinger",
	FlickerPulse = "FlickerPulse",
	CrowdNoiseWarning = "CrowdNoiseWarning",
	CCTVPingAlert = "CCTVPingAlert",
	LoreUnlocked = "LoreUnlocked",
	SystemToast = "SystemToast",
	Jumpscare = "Jumpscare",
	ExorcismPurge = "ExorcismPurge",
})

Constants.NoiseBands = table.freeze({
	Quiet = "Quiet",
	Elevated = "Elevated",
	Loud = "Loud",
	ZergBeacon = "ZergBeacon",
})

-- Canonical 16 CCTV Camera IDs (matching orange dots 01..16 on reference/dena/lantai1.jpeg)
Constants.CCTV_COUNT = 16
Constants.CameraIds = table.freeze({
	"CAM-01",
	"CAM-02",
	"CAM-03",
	"CAM-04",
	"CAM-05",
	"CAM-06",
	"CAM-07",
	"CAM-08",
	"CAM-09",
	"CAM-10",
	"CAM-11",
	"CAM-12",
	"CAM-13",
	"CAM-14",
	"CAM-15",
	"CAM-16",
})

-- Canonical Enum Orders for Binary VitalsCodec (Luau buffer bit-packing)
Constants.PlayerStatusOrder = table.freeze({
	"Alive",
	"Hidden",
	"Downed",
	"Escaped",
	"Dead",
	"Spectating",
})

Constants.MovementStateOrder = table.freeze({
	"Walk",
	"Sprint",
	"Crouch",
	"Hidden",
})

Constants.VitalsCodec = table.freeze({
	VERSION = 1,
	HEADER_BYTES = 6,
	RECORD_BYTES = 20,
	TARGET_MAX_KBPS_20P = 6.0,
})

-- Canonical Direct-Under-Lighting Effect Names (prevents CCTV NightVision collision)
Constants.LightingEffectNames = table.freeze({
	Atmosphere = "FikomAtmosphere",
	ColorCorrection = "FikomColorCorrection",
	Bloom = "FikomBloom",
	DepthOfField = "FikomDepthOfField",
	CCTVNightVision = "FikomCCTVNightVision",
})

-- Canonical Player Instance Attributes (mirrored server -> client for Studio ergonomics)
Constants.PlayerAttributes = table.freeze({
	Status = "Status",
	HidingSpotId = "HidingSpotId",
	HidingTag = "HidingTag",
	ReviveProgress = "ReviveProgress",
	ReviveTargetUserId = "ReviveTargetUserId",
	VoiceNoise = "VoiceNoise",
})

-- Persistent Profile & DataStore Settings
Constants.Profile = table.freeze({
	DATASTORE_NAME = "FikomHorror_PlayerProfiles_v1",
	SCHEMA_VERSION = 1,
	MAX_RETRIES = 3,
	AUTO_SAVE_INTERVAL_SEC = 180,
})

-- Optional VoiceChatService Mic-Noise Hook
Constants.VoiceNoise = table.freeze({
	ENABLED_BY_DEFAULT = true,
	MAX_BONUS_HEAT = 22.0,
	DECAY_PER_SEC = 12.0,
})

-- Night Modifiers ("Jadwal Sidang Acak" — enum IDs preserved, localized for FIKOM UMI Makassar F1)
Constants.NightModifiers = table.freeze({
	NormalLockdown = "NormalLockdown",
	HujanBadaiPetir = "HujanBadaiPetir",
	PemadamanSektorF2 = "PemadamanSektorF2",
	PengujiTamu = "PengujiTamu",
	SiaranCepat = "SiaranCepat",
})

Constants.NightModifierOrder = table.freeze({
	"NormalLockdown",
	"HujanBadaiPetir",
	"PemadamanSektorF2",
	"PengujiTamu",
	"SiaranCepat",
})

Constants.NightModifierSpecs = table.freeze({
	NormalLockdown = table.freeze({
		id = "NormalLockdown",
		title = "LOCKDOWN FIKOM UMI",
		subtitle = "Protokol penutupan malam Gedung FIKOM UMI Makassar pukul 23:45 WITA.",
		mannequinMultiplier = 1.0,
		maxMannequins = 2,
		radioDurationMultiplier = 1.0,
		stalkerSpeedMultiplier = 1.0,
		sanityDrainMultiplier = 1.0,
		initialBlackoutFloor = nil,
		lightningIntervalSec = nil,
	}),
	HujanBadaiPetir = table.freeze({
		id = "HujanBadaiPetir",
		title = "HUJAN BADAI MAKASSAR",
		subtitle = "Badai petir Jl. Urip Sumoharjo memicu kedipan lampu berkala dan tekanan kewarasan lebih tinggi.",
		mannequinMultiplier = 1.0,
		maxMannequins = 2,
		radioDurationMultiplier = 1.0,
		stalkerSpeedMultiplier = 1.0,
		sanityDrainMultiplier = 1.15,
		initialBlackoutFloor = nil,
		lightningIntervalSec = 18.0,
	}),
	PemadamanSektorF2 = table.freeze({
		id = "PemadamanSektorF2",
		title = "PEMADAMAN SAYAP TIMUR & DEKANAT",
		subtitle = "Sayap Timur & Dekanat Lantai 1 padam total hingga panel listrik utama pulih.",
		mannequinMultiplier = 1.0,
		maxMannequins = 2,
		radioDurationMultiplier = 1.0,
		stalkerSpeedMultiplier = 1.0,
		sanityDrainMultiplier = 1.05,
		initialBlackoutFloor = "F1",
		lightningIntervalSec = nil,
	}),
	PengujiTamu = table.freeze({
		id = "PengujiTamu",
		title = "PENGUJI TAMU",
		subtitle = "Manekin Sistem berlipat ganda di area Working Space & Prodi — jaga kontak pandang berpasangan!",
		mannequinMultiplier = 2.0,
		maxMannequins = 4,
		radioDurationMultiplier = 1.0,
		stalkerSpeedMultiplier = 1.05,
		sanityDrainMultiplier = 1.0,
		initialBlackoutFloor = nil,
		lightningIntervalSec = nil,
	}),
	SiaranCepat = table.freeze({
		id = "SiaranCepat",
		title = "DARURAT SERVER CEPAT",
		subtitle = "Transmisi darurat konsol Server lebih singkat, namun Sang Penguji Malam bergerak lebih agresif.",
		mannequinMultiplier = 1.0,
		maxMannequins = 2,
		radioDurationMultiplier = 0.75,
		stalkerSpeedMultiplier = 1.12,
		sanityDrainMultiplier = 1.0,
		initialBlackoutFloor = nil,
		lightningIntervalSec = nil,
	}),
})

return table.freeze(Constants)
