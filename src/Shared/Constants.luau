--!strict
--[[
	Constants.luau
	Canonical shared constants for "MALAM DI GEDUNG FIKOM" (20-Player Cooperative Horror).
	Owned by `pm` — locked contract across Server, Client, Map, Data, Lore, and QA tests.
]]

local Constants = {}

-- Lobby & Networking Budgets
Constants.GAME_TITLE = "MALAM DI GEDUNG FIKOM"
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

-- Remotes Folder & Remote Names (ReplicatedStorage.Remotes)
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
})

-- Canonical 4 Floors of Gedung FIKOM
Constants.Floors = table.freeze({
	B1 = "B1",
	F1 = "F1",
	F2 = "F2",
	F3 = "F3",
})

Constants.FloorOrder = table.freeze({
	"B1",
	"F1",
	"F2",
	"F3",
})

Constants.FloorFolders = table.freeze({
	B1 = "Basement_B1",
	F1 = "Floor1_LobbyTUAuditorium",
	F2 = "Floor2_ClassesAndLabs",
	F3 = "Floor3_BroadcastingWing",
})

-- Canonical 21 Named Rooms across B1, F1, F2, F3
Constants.Rooms = table.freeze({
	-- Basement B1 (5 Rooms)
	B1_Archive = "B1_Archive",
	B1_Darkroom = "B1_Darkroom",
	B1_Electrical = "B1_Electrical",
	B1_CanteenMusholla = "B1_CanteenMusholla",
	B1_ParkingShutter = "B1_ParkingShutter",

	-- Floor 1: Lobby, TU & Auditorium (6 Rooms)
	F1_MainLobby = "F1_MainLobby",
	F1_TataUsaha = "F1_TataUsaha",
	F1_Auditorium = "F1_Auditorium",
	F1_SecurityCCTV = "F1_SecurityCCTV",
	F1_Corridor = "F1_Corridor",
	F1_Restroom = "F1_Restroom",

	-- Floor 2: Classes & Labs (6 Rooms)
	F2_Classroom201 = "F2_Classroom201",
	F2_Classroom202 = "F2_Classroom202",
	F2_Classroom203 = "F2_Classroom203",
	F2_MultimediaLab = "F2_MultimediaLab",
	F2_ThesisDefenseRoom = "F2_ThesisDefenseRoom",
	F2_VoidBalcony = "F2_VoidBalcony",

	-- Floor 3: Broadcasting Wing (4 Rooms)
	F3_TVGreenScreenStudio = "F3_TVGreenScreenStudio",
	F3_MasterControlRoom = "F3_MasterControlRoom",
	F3_FikomFMRadio = "F3_FikomFMRadio",
	F3_EmergencyStair = "F3_EmergencyStair",
})

Constants.RoomsByFloor = table.freeze({
	B1 = table.freeze({
		"B1_Archive",
		"B1_Darkroom",
		"B1_Electrical",
		"B1_CanteenMusholla",
		"B1_ParkingShutter",
	}),
	F1 = table.freeze({
		"F1_MainLobby",
		"F1_TataUsaha",
		"F1_Auditorium",
		"F1_SecurityCCTV",
		"F1_Corridor",
		"F1_Restroom",
	}),
	F2 = table.freeze({
		"F2_Classroom201",
		"F2_Classroom202",
		"F2_Classroom203",
		"F2_MultimediaLab",
		"F2_ThesisDefenseRoom",
		"F2_VoidBalcony",
	}),
	F3 = table.freeze({
		"F3_TVGreenScreenStudio",
		"F3_MasterControlRoom",
		"F3_FikomFMRadio",
		"F3_EmergencyStair",
	}),
})

Constants.RoomToFloor = table.freeze({
	B1_Archive = "B1",
	B1_Darkroom = "B1",
	B1_Electrical = "B1",
	B1_CanteenMusholla = "B1",
	B1_ParkingShutter = "B1",

	F1_MainLobby = "F1",
	F1_TataUsaha = "F1",
	F1_Auditorium = "F1",
	F1_SecurityCCTV = "F1",
	F1_Corridor = "F1",
	F1_Restroom = "F1",

	F2_Classroom201 = "F2",
	F2_Classroom202 = "F2",
	F2_Classroom203 = "F2",
	F2_MultimediaLab = "F2",
	F2_ThesisDefenseRoom = "F2",
	F2_VoidBalcony = "F2",

	F3_TVGreenScreenStudio = "F3",
	F3_MasterControlRoom = "F3",
	F3_FikomFMRadio = "F3",
	F3_EmergencyStair = "F3",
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
})

Constants.NoiseBands = table.freeze({
	Quiet = "Quiet",
	Elevated = "Elevated",
	Loud = "Loud",
	ZergBeacon = "ZergBeacon",
})

-- Canonical 8 CCTV Camera IDs
Constants.CameraIds = table.freeze({
	"CAM-01",
	"CAM-02",
	"CAM-03",
	"CAM-04",
	"CAM-05",
	"CAM-06",
	"CAM-07",
	"CAM-08",
})

-- Canonical Enum Orders for v1.1.0 Binary VitalsCodec (Luau buffer bit-packing)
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

Constants.RoomOrder = table.freeze({
	"B1_Archive",
	"B1_Darkroom",
	"B1_Electrical",
	"B1_CanteenMusholla",
	"B1_ParkingShutter",
	"F1_MainLobby",
	"F1_TataUsaha",
	"F1_Auditorium",
	"F1_SecurityCCTV",
	"F1_Corridor",
	"F1_Restroom",
	"F2_Classroom201",
	"F2_Classroom202",
	"F2_Classroom203",
	"F2_MultimediaLab",
	"F2_ThesisDefenseRoom",
	"F2_VoidBalcony",
	"F3_TVGreenScreenStudio",
	"F3_MasterControlRoom",
	"F3_FikomFMRadio",
	"F3_EmergencyStair",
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

-- v1.1.0 Persistent Profile & DataStore Settings
Constants.Profile = table.freeze({
	DATASTORE_NAME = "FikomHorror_PlayerProfiles_v1",
	SCHEMA_VERSION = 1,
	MAX_RETRIES = 3,
	AUTO_SAVE_INTERVAL_SEC = 180,
})

-- v1.1.0 Optional VoiceChatService Mic-Noise Hook
Constants.VoiceNoise = table.freeze({
	ENABLED_BY_DEFAULT = true,
	MAX_BONUS_HEAT = 22.0,
	DECAY_PER_SEC = 12.0,
})

-- v1.1.0 Night Modifiers ("Jadwal Sidang Acak")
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
		title = "LOCKDOWN REGULER",
		subtitle = "Protokol standar penutupan malam Gedung FIKOM 23:45 WIB.",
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
		title = "HUJAN BADAI PETIR",
		subtitle = "Kilat badai memicu kedipan lampu berkala dan tekanan kewarasan lebih tinggi.",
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
		title = "PEMADAMAN SEKTOR F2",
		subtitle = "Lantai 2 (Ruang Kelas & Sidang) padam total hingga panel listrik B1 pulih.",
		mannequinMultiplier = 1.0,
		maxMannequins = 2,
		radioDurationMultiplier = 1.0,
		stalkerSpeedMultiplier = 1.0,
		sanityDrainMultiplier = 1.05,
		initialBlackoutFloor = "F2",
		lightningIntervalSec = nil,
	}),
	PengujiTamu = table.freeze({
		id = "PengujiTamu",
		title = "PENGUJI TAMU",
		subtitle = "Manekin Penyiaran berlipat ganda — selalu jaga kontak pandang berpasangan!",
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
		title = "SIARAN DARURAT CEPAT",
		subtitle = "Durasi siaran FIKOM FM lebih singkat, namun Sang Penguji Malam bergerak lebih agresif.",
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
