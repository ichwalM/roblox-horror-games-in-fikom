--!strict
--[[
	MapLayout.luau
	Single source of truth for Gedung FIKOM 4-floor geometry, room bounds,
	navigation waypoint graph, spawn anchors, hiding spots, objective props,
	and CCTV camera CFrames.
	Synced 1:1 with tools/generate_fikom_world.py & src/Workspace/FikomBuilding.rbxmx.
]]

local Constants = require(script.Parent.Constants)
local Types = require(script.Parent.Types)

export type AnchorSpec = {
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	position: Vector3,
	rotationYDeg: number?,
}

export type DoorSpec = {
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	position: Vector3,
	width: number,
	rotationYDeg: number,
}

export type ExitShutterSpec = {
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	position: Vector3,
	width: number,
	height: number,
	rotationYDeg: number,
}

export type SafeZoneSpec = {
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	zoneType: "Lobby" | "Extraction",
	center: Vector3,
	size: Vector3,
}

export type CCTVCameraEntry = {
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	position: Vector3,
	lookAt: Vector3,
	cframe: CFrame,
}

export type StairwellSpec = {
	id: string,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	connectsFloors: { Types.FloorId },
}

export type LightFixtureSpec = {
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	position: Vector3,
	color: Color3,
	brightness: number,
	range: number,
}

local MapLayout = {}

MapLayout.FLOOR_CLEAR_HEIGHT = 16.0
MapLayout.SLAB_THICKNESS = 2.0

MapLayout.BuildingBounds = {
	min = Vector3.new(-118, -18, -88),
	max = Vector3.new(118, 54, 88),
}

MapLayout.FloorHeights = {
	B1 = -18.0,
	F1 = 0.0,
	F2 = 18.0,
	F3 = 36.0,
} :: { [Types.FloorId]: number }

MapLayout.FloorFolders = Constants.FloorFolders

MapLayout.Stairwells = {
	{
		id = "StairA_Central",
		minX = -24,
		maxX = 4,
		minZ = -86,
		maxZ = -60,
		connectsFloors = { "B1", "F1", "F2", "F3" },
	},
	{
		id = "StairB_EastEmergency",
		minX = 86,
		maxX = 116,
		minZ = 46,
		maxZ = 86,
		connectsFloors = { "B1", "F1", "F2", "F3" },
	},
} :: { StairwellSpec }

local function makeRoom(
	id: Types.RoomId,
	floor: Types.FloorId,
	displayName: string,
	x1: number,
	x2: number,
	z1: number,
	z2: number,
	paletteKey: string
): Types.RoomSpec
	local yf = MapLayout.FloorHeights[floor]
	return {
		id = id,
		floor = floor,
		displayName = displayName,
		center = Vector3.new(
			(x1 + x2) * 0.5,
			yf + MapLayout.FLOOR_CLEAR_HEIGHT * 0.5,
			(z1 + z2) * 0.5
		),
		size = Vector3.new(x2 - x1, MapLayout.FLOOR_CLEAR_HEIGHT, z2 - z1),
		paletteKey = paletteKey,
	}
end

-- Canonical 21 Rooms across B1..F3
MapLayout.Rooms = {
	-- B1 (5)
	B1_Archive = makeRoom("B1_Archive", "B1", "Gudang Arsip", -116, -28, -86, -2, "Archive"),
	B1_Electrical = makeRoom(
		"B1_Electrical",
		"B1",
		"Ruang Genset & MCB",
		-26,
		44,
		-86,
		-2,
		"Electrical"
	),
	B1_Darkroom = makeRoom("B1_Darkroom", "B1", "Kamar Gelap", -116, -44, 2, 86, "Darkroom"),
	B1_CanteenMusholla = makeRoom(
		"B1_CanteenMusholla",
		"B1",
		"Kantin & Musholla",
		-42,
		44,
		2,
		86,
		"Canteen"
	),
	B1_ParkingShutter = makeRoom(
		"B1_ParkingShutter",
		"B1",
		"Parkir & Pintu Keluar",
		46,
		116,
		-86,
		86,
		"Parking"
	),
	-- F1 (6)
	F1_Auditorium = makeRoom(
		"F1_Auditorium",
		"F1",
		"Auditorium FIKOM",
		-116,
		-28,
		-86,
		-2,
		"Auditorium"
	),
	F1_Corridor = makeRoom("F1_Corridor", "F1", "Koridor Utama F1", -26, 44, -86, -2, "Corridor"),
	F1_SecurityCCTV = makeRoom(
		"F1_SecurityCCTV",
		"F1",
		"Pos Keamanan & CCTV",
		46,
		116,
		-86,
		-12,
		"Security"
	),
	F1_TataUsaha = makeRoom("F1_TataUsaha", "F1", "Tata Usaha", -116, -44, 2, 86, "TU"),
	F1_MainLobby = makeRoom("F1_MainLobby", "F1", "Lobi Utama", -42, 44, 2, 86, "Lobby"),
	F1_Restroom = makeRoom(
		"F1_Restroom",
		"F1",
		"Toilet & Tangga Timur",
		46,
		116,
		-10,
		86,
		"Restroom"
	),
	-- F2 (6)
	F2_MultimediaLab = makeRoom(
		"F2_MultimediaLab",
		"F2",
		"Lab Multimedia",
		-116,
		-28,
		-86,
		-2,
		"Lab"
	),
	F2_VoidBalcony = makeRoom(
		"F2_VoidBalcony",
		"F2",
		"Balkon Void F2",
		-26,
		44,
		-86,
		-2,
		"Balcony"
	),
	F2_ThesisDefenseRoom = makeRoom(
		"F2_ThesisDefenseRoom",
		"F2",
		"Ruang Sidang Skripsi",
		46,
		116,
		-86,
		-2,
		"Defense"
	),
	F2_Classroom201 = makeRoom("F2_Classroom201", "F2", "Kelas 201", -116, -46, 2, 86, "Class"),
	F2_Classroom202 = makeRoom("F2_Classroom202", "F2", "Kelas 202", -44, 24, 2, 86, "Class"),
	F2_Classroom203 = makeRoom("F2_Classroom203", "F2", "Kelas 203", 26, 116, 2, 86, "Class"),
	-- F3 (4)
	F3_TVGreenScreenStudio = makeRoom(
		"F3_TVGreenScreenStudio",
		"F3",
		"Studio TV Chroma-Key",
		-116,
		-28,
		-86,
		86,
		"TVStudio"
	),
	F3_MasterControlRoom = makeRoom(
		"F3_MasterControlRoom",
		"F3",
		"Master Control Room",
		-26,
		54,
		-86,
		-2,
		"MCR"
	),
	F3_FikomFMRadio = makeRoom(
		"F3_FikomFMRadio",
		"F3",
		"Studio FIKOM FM 107.7",
		-26,
		54,
		2,
		86,
		"Radio"
	),
	F3_EmergencyStair = makeRoom(
		"F3_EmergencyStair",
		"F3",
		"Sayap Tangga Darurat",
		56,
		116,
		-86,
		86,
		"Emergency"
	),
} :: { [Types.RoomId]: Types.RoomSpec }

-- 20 Non-overlapping lobby spawns in F1_MainLobby (4 x 5 grid)
local spawnList: { Vector3 } = {}
for row = 0, 3 do
	for col = 0, 4 do
		local sx = -18 + col * 9
		local sz = 34 + row * 9
		table.insert(spawnList, Vector3.new(sx, 0.5, sz))
	end
end
MapLayout.SpawnPositions = spawnList
MapLayout.SpawnPoints = spawnList

-- 28 Hiding Lockers (7 per floor)
MapLayout.Lockers = {
	{
		id = "LOCK-B1-01",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-110, -14, -70),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-B1-02",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-110, -14, -58),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-B1-03",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-34, -14, -68),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-B1-04",
		floor = "B1",
		room = "B1_Darkroom",
		position = Vector3.new(-110, -14, 26),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-B1-05",
		floor = "B1",
		room = "B1_Darkroom",
		position = Vector3.new(-110, -14, 74),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-B1-06",
		floor = "B1",
		room = "B1_Electrical",
		position = Vector3.new(38, -14, -40),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-B1-07",
		floor = "B1",
		room = "B1_CanteenMusholla",
		position = Vector3.new(38, -14, 72),
		rotationYDeg = -90,
	},

	{
		id = "LOCK-F1-01",
		floor = "F1",
		room = "F1_MainLobby",
		position = Vector3.new(-36, 4, 74),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F1-02",
		floor = "F1",
		room = "F1_MainLobby",
		position = Vector3.new(38, 4, 74),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-F1-03",
		floor = "F1",
		room = "F1_TataUsaha",
		position = Vector3.new(-110, 4, 32),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F1-04",
		floor = "F1",
		room = "F1_TataUsaha",
		position = Vector3.new(-110, 4, 64),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F1-05",
		floor = "F1",
		room = "F1_Auditorium",
		position = Vector3.new(-110, 4, -24),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F1-06",
		floor = "F1",
		room = "F1_SecurityCCTV",
		position = Vector3.new(110, 4, -34),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-F1-07",
		floor = "F1",
		room = "F1_Restroom",
		position = Vector3.new(52, 4, 68),
		rotationYDeg = 90,
	},

	{
		id = "LOCK-F2-01",
		floor = "F2",
		room = "F2_Classroom201",
		position = Vector3.new(-110, 22, 68),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F2-02",
		floor = "F2",
		room = "F2_Classroom202",
		position = Vector3.new(-38, 22, 74),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F2-03",
		floor = "F2",
		room = "F2_Classroom203",
		position = Vector3.new(32, 22, 74),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F2-04",
		floor = "F2",
		room = "F2_MultimediaLab",
		position = Vector3.new(-110, 22, -70),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F2-05",
		floor = "F2",
		room = "F2_MultimediaLab",
		position = Vector3.new(-110, 22, -24),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F2-06",
		floor = "F2",
		room = "F2_ThesisDefenseRoom",
		position = Vector3.new(110, 22, -70),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-F2-07",
		floor = "F2",
		room = "F2_VoidBalcony",
		position = Vector3.new(38, 22, -70),
		rotationYDeg = -90,
	},

	{
		id = "LOCK-F3-01",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-110, 40, -68),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F3-02",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-110, 40, 0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F3-03",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-110, 40, 68),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F3-04",
		floor = "F3",
		room = "F3_MasterControlRoom",
		position = Vector3.new(48, 40, -18),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-F3-05",
		floor = "F3",
		room = "F3_FikomFMRadio",
		position = Vector3.new(-20, 40, 68),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-F3-06",
		floor = "F3",
		room = "F3_FikomFMRadio",
		position = Vector3.new(48, 40, 68),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-F3-07",
		floor = "F3",
		room = "F3_EmergencyStair",
		position = Vector3.new(62, 40, -70),
		rotationYDeg = 90,
	},
} :: { AnchorSpec }

-- 12 Under-Desk Hiding Spots
MapLayout.UnderDesks = {
	{
		id = "DESK-B1-01",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-70, -15.2, -20),
	},
	{
		id = "DESK-B1-02",
		floor = "B1",
		room = "B1_CanteenMusholla",
		position = Vector3.new(8, -15.2, 44),
	},
	{
		id = "DESK-F1-01",
		floor = "F1",
		room = "F1_TataUsaha",
		position = Vector3.new(-76, 2.8, 64),
	},
	{
		id = "DESK-F1-02",
		floor = "F1",
		room = "F1_SecurityCCTV",
		position = Vector3.new(82, 2.8, -34),
	},
	{
		id = "DESK-F1-03",
		floor = "F1",
		room = "F1_MainLobby",
		position = Vector3.new(-16, 2.8, 18),
	},
	{
		id = "DESK-F2-01",
		floor = "F2",
		room = "F2_Classroom201",
		position = Vector3.new(-80, 20.8, 28),
	},
	{
		id = "DESK-F2-02",
		floor = "F2",
		room = "F2_Classroom201",
		position = Vector3.new(-80, 20.8, 56),
	},
	{
		id = "DESK-F2-03",
		floor = "F2",
		room = "F2_Classroom202",
		position = Vector3.new(-10, 20.8, 30),
	},
	{
		id = "DESK-F2-04",
		floor = "F2",
		room = "F2_Classroom203",
		position = Vector3.new(58, 20.8, 28),
	},
	{
		id = "DESK-F2-05",
		floor = "F2",
		room = "F2_MultimediaLab",
		position = Vector3.new(-72, 20.8, -24),
	},
	{
		id = "DESK-F2-06",
		floor = "F2",
		room = "F2_ThesisDefenseRoom",
		position = Vector3.new(82, 20.8, -24),
	},
	{
		id = "DESK-F3-01",
		floor = "F3",
		room = "F3_MasterControlRoom",
		position = Vector3.new(18, 38.8, -24),
	},
} :: { AnchorSpec }

-- 12 Thesis Tape Spawns (matches LoreData.ThesisTapes IDs/floors/rooms)
MapLayout.ThesisTapeSpawns = {
	{
		id = "TAPE_01_ARSIP_1998",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-88, -14.75, -56),
	},
	{
		id = "TAPE_02_KAMAR_GELAP",
		floor = "B1",
		room = "B1_Darkroom",
		position = Vector3.new(-92, -14.75, 56),
	},
	{
		id = "TAPE_03_MUSHOLLA_B1",
		floor = "B1",
		room = "B1_CanteenMusholla",
		position = Vector3.new(-14, -14.75, 54),
	},
	{
		id = "TAPE_04_TATA_USAHA",
		floor = "F1",
		room = "F1_TataUsaha",
		position = Vector3.new(-84, 3.25, 48),
	},
	{
		id = "TAPE_05_AUDITORIUM",
		floor = "F1",
		room = "F1_Auditorium",
		position = Vector3.new(-74, 3.25, -68),
	},
	{
		id = "TAPE_06_POS_CCTV",
		floor = "F1",
		room = "F1_SecurityCCTV",
		position = Vector3.new(82, 3.25, -54),
	},
	{
		id = "TAPE_07_KELAS_202",
		floor = "F2",
		room = "F2_Classroom202",
		position = Vector3.new(-8, 21.25, 58),
	},
	{
		id = "TAPE_08_LAB_MULTIMEDIA",
		floor = "F2",
		room = "F2_MultimediaLab",
		position = Vector3.new(-78, 21.25, -52),
	},
	{
		id = "TAPE_09_RUANG_SIDANG",
		floor = "F2",
		room = "F2_ThesisDefenseRoom",
		position = Vector3.new(84, 21.25, -48),
	},
	{
		id = "TAPE_10_STUDIO_TV",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-72, 39.25, 12),
	},
	{
		id = "TAPE_11_MASTER_CONTROL",
		floor = "F3",
		room = "F3_MasterControlRoom",
		position = Vector3.new(26, 39.25, -46),
	},
	{
		id = "TAPE_12_FIKOM_FM",
		floor = "F3",
		room = "F3_FikomFMRadio",
		position = Vector3.new(12, 39.25, 46),
	},
} :: { AnchorSpec }

-- 3 Basement Master Breakers
MapLayout.Breakers = {
	{ id = "BRK-01", floor = "B1", room = "B1_Electrical", position = Vector3.new(18, -13.5, -76) },
	{ id = "BRK-02", floor = "B1", room = "B1_Electrical", position = Vector3.new(28, -13.5, -76) },
	{ id = "BRK-03", floor = "B1", room = "B1_Electrical", position = Vector3.new(38, -13.5, -76) },
} :: { AnchorSpec }

-- 8 Fuse Sockets
MapLayout.FuseSockets = {
	{
		id = "FSOCK-01",
		floor = "B1",
		room = "B1_Electrical",
		position = Vector3.new(-12, -13.8, -28),
	},
	{
		id = "FSOCK-02",
		floor = "B1",
		room = "B1_Electrical",
		position = Vector3.new(0, -13.8, -28),
	},
	{
		id = "FSOCK-03",
		floor = "B1",
		room = "B1_Electrical",
		position = Vector3.new(12, -13.8, -28),
	},
	{
		id = "FSOCK-04",
		floor = "B1",
		room = "B1_Electrical",
		position = Vector3.new(24, -13.8, -28),
	},
	{
		id = "FSOCK-05",
		floor = "B1",
		room = "B1_CanteenMusholla",
		position = Vector3.new(36, -13.8, 22),
	},
	{
		id = "FSOCK-06",
		floor = "B1",
		room = "B1_CanteenMusholla",
		position = Vector3.new(36, -13.8, 38),
	},
	{
		id = "FSOCK-07",
		floor = "F3",
		room = "F3_MasterControlRoom",
		position = Vector3.new(46, 40.2, -64),
	},
	{
		id = "FSOCK-08",
		floor = "F3",
		room = "F3_MasterControlRoom",
		position = Vector3.new(46, 40.2, -48),
	},
} :: { AnchorSpec }

-- 10 Fuse Item Spawns (2 backup spares for 20-player matches)
MapLayout.FuseSpawns = {
	{ id = "FUSE-01", floor = "B1", room = "B1_Archive", position = Vector3.new(-52, -16.6, -28) },
	{ id = "FUSE-02", floor = "B1", room = "B1_Darkroom", position = Vector3.new(-64, -16.6, 26) },
	{
		id = "FUSE-03",
		floor = "B1",
		room = "B1_CanteenMusholla",
		position = Vector3.new(-28, -16.6, 26),
	},
	{ id = "FUSE-04", floor = "F1", room = "F1_TataUsaha", position = Vector3.new(-68, 1.4, 26) },
	{ id = "FUSE-05", floor = "F1", room = "F1_Auditorium", position = Vector3.new(-52, 1.4, -26) },
	{ id = "FUSE-06", floor = "F1", room = "F1_Restroom", position = Vector3.new(62, 1.4, 22) },
	{
		id = "FUSE-07",
		floor = "F2",
		room = "F2_Classroom201",
		position = Vector3.new(-94, 19.4, 44),
	},
	{
		id = "FUSE-08",
		floor = "F2",
		room = "F2_Classroom203",
		position = Vector3.new(58, 19.4, 42),
	},
	{
		id = "FUSE-09",
		floor = "F2",
		room = "F2_MultimediaLab",
		position = Vector3.new(-48, 19.4, -34),
	},
	{
		id = "FUSE-10",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-56, 37.4, -56),
	},
} :: { AnchorSpec }

-- Floor 3 FIKOM FM Broadcast Console
MapLayout.RadioConsole = {
	id = "RADIO-FIKOM-FM",
	floor = "F3",
	room = "F3_FikomFMRadio",
	position = Vector3.new(14, 38.2, 46),
} :: AnchorSpec

-- 2 Final Exit Shutters in B1_ParkingShutter
MapLayout.ExitShutters = {
	{
		id = "EXIT-01",
		floor = "B1",
		room = "B1_ParkingShutter",
		position = Vector3.new(78, -12, -86.5),
		width = 22,
		height = 12,
		rotationYDeg = 0,
	},
	{
		id = "EXIT-02",
		floor = "B1",
		room = "B1_ParkingShutter",
		position = Vector3.new(116.5, -12, -24),
		width = 22,
		height = 12,
		rotationYDeg = 90,
	},
} :: { ExitShutterSpec }

-- Safe Zones
MapLayout.SafeZones = {
	{
		id = "SAFE_LOBBY",
		floor = "F1",
		room = "F1_MainLobby",
		zoneType = "Lobby",
		center = Vector3.new(0, 5, 48),
		size = Vector3.new(56, 10, 46),
	},
	{
		id = "SAFE_EXTRACTION",
		floor = "B1",
		room = "B1_ParkingShutter",
		zoneType = "Extraction",
		center = Vector3.new(84, -13, -56),
		size = Vector3.new(48, 10, 44),
	},
} :: { SafeZoneSpec }

-- 24 Interior Doors
MapLayout.Doors = {
	{
		id = "DOOR-B1-01",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-27, -13, -32),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-B1-02",
		floor = "B1",
		room = "B1_Archive",
		position = Vector3.new(-74, -13, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-B1-03",
		floor = "B1",
		room = "B1_Darkroom",
		position = Vector3.new(-43, -13, 44),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-B1-04",
		floor = "B1",
		room = "B1_Electrical",
		position = Vector3.new(10, -13, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-B1-05",
		floor = "B1",
		room = "B1_ParkingShutter",
		position = Vector3.new(45, -13, -36),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-B1-06",
		floor = "B1",
		room = "B1_ParkingShutter",
		position = Vector3.new(45, -13, 44),
		width = 12,
		rotationYDeg = 90,
	},

	{
		id = "DOOR-F1-01",
		floor = "F1",
		room = "F1_Auditorium",
		position = Vector3.new(-27, 5, -32),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F1-02",
		floor = "F1",
		room = "F1_TataUsaha",
		position = Vector3.new(-43, 5, 44),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F1-03",
		floor = "F1",
		room = "F1_MainLobby",
		position = Vector3.new(10, 5, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-F1-04",
		floor = "F1",
		room = "F1_SecurityCCTV",
		position = Vector3.new(45, 5, -44),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F1-05",
		floor = "F1",
		room = "F1_Restroom",
		position = Vector3.new(45, 5, 36),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F1-06",
		floor = "F1",
		room = "F1_Restroom",
		position = Vector3.new(82, 5, -11),
		width = 12,
		rotationYDeg = 0,
	},

	{
		id = "DOOR-F2-01",
		floor = "F2",
		room = "F2_MultimediaLab",
		position = Vector3.new(-27, 23, -32),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F2-02",
		floor = "F2",
		room = "F2_ThesisDefenseRoom",
		position = Vector3.new(45, 23, -32),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F2-03",
		floor = "F2",
		room = "F2_Classroom201",
		position = Vector3.new(-80, 23, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-F2-04",
		floor = "F2",
		room = "F2_Classroom202",
		position = Vector3.new(-10, 23, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-F2-05",
		floor = "F2",
		room = "F2_Classroom203",
		position = Vector3.new(68, 23, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-F2-06",
		floor = "F2",
		room = "F2_Classroom202",
		position = Vector3.new(-45, 23, 44),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F2-07",
		floor = "F2",
		room = "F2_Classroom203",
		position = Vector3.new(25, 23, 44),
		width = 12,
		rotationYDeg = 90,
	},

	{
		id = "DOOR-F3-01",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-27, 41, -32),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F3-02",
		floor = "F3",
		room = "F3_TVGreenScreenStudio",
		position = Vector3.new(-27, 41, 44),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F3-03",
		floor = "F3",
		room = "F3_FikomFMRadio",
		position = Vector3.new(14, 41, 0),
		width = 12,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-F3-04",
		floor = "F3",
		room = "F3_EmergencyStair",
		position = Vector3.new(55, 41, -36),
		width = 12,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-F3-05",
		floor = "F3",
		room = "F3_EmergencyStair",
		position = Vector3.new(55, 41, 44),
		width = 12,
		rotationYDeg = 90,
	},
} :: { DoorSpec }

-- 8 CCTV Camera CFrames (keyed by CAM-01..CAM-08)
local function makeCam(
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	x: number,
	z: number,
	tx: number,
	tz: number
): CCTVCameraEntry
	local yf = MapLayout.FloorHeights[floor]
	local pos = Vector3.new(x, yf + MapLayout.FLOOR_CLEAR_HEIGHT - 2, z)
	local look = Vector3.new(tx, yf + 4, tz)
	return {
		id = id,
		floor = floor,
		room = room,
		position = pos,
		lookAt = look,
		cframe = CFrame.lookAt(pos, look),
	}
end

MapLayout.CCTVCameras = {
	["CAM-01"] = makeCam("CAM-01", "B1", "B1_Archive", -34, -80, -86, -30),
	["CAM-02"] = makeCam("CAM-02", "B1", "B1_Electrical", 40, -10, 0, -68),
	["CAM-03"] = makeCam("CAM-03", "F1", "F1_MainLobby", 38, 10, -20, 54),
	["CAM-04"] = makeCam("CAM-04", "F1", "F1_Auditorium", -34, -10, -90, -62),
	["CAM-05"] = makeCam("CAM-05", "F2", "F2_Classroom202", 20, 10, -20, 48),
	["CAM-06"] = makeCam("CAM-06", "F2", "F2_ThesisDefenseRoom", 52, -78, 88, -32),
	["CAM-07"] = makeCam("CAM-07", "F3", "F3_TVGreenScreenStudio", -34, -78, -82, 28),
	["CAM-08"] = makeCam("CAM-08", "F3", "F3_FikomFMRadio", 48, 10, 4, 52),
} :: { [string]: CCTVCameraEntry }

MapLayout.CCTVTerminal = {
	id = "TERMINAL",
	floor = "F1",
	room = "F1_SecurityCCTV",
	position = Vector3.new(82, 2.2, -68),
} :: AnchorSpec

-- 55 Multi-Floor Patrol & Stairwell Waypoints (bidirectional adjacency graph)
local function wp(
	id: string,
	floor: Types.FloorId,
	room: Types.RoomId,
	x: number,
	y: number,
	z: number,
	neighbors: { string }
): Types.WaypointNode
	return {
		id = id,
		floor = floor,
		room = room,
		position = Vector3.new(x, y, z),
		neighbors = neighbors,
	}
end

MapLayout.Waypoints = {
	-- B1 (15)
	WP_B1_ARC_N = wp("WP_B1_ARC_N", "B1", "B1_Archive", -74, -15, -62, { "WP_B1_ARC_C" }),
	WP_B1_ARC_C = wp(
		"WP_B1_ARC_C",
		"B1",
		"B1_Archive",
		-74,
		-15,
		-32,
		{ "WP_B1_ARC_N", "WP_B1_ARC_E", "WP_B1_DRK_N" }
	),
	WP_B1_ARC_E = wp(
		"WP_B1_ARC_E",
		"B1",
		"B1_Archive",
		-40,
		-15,
		-32,
		{ "WP_B1_ARC_C", "WP_B1_ELC_W" }
	),
	WP_B1_ELC_W = wp(
		"WP_B1_ELC_W",
		"B1",
		"B1_Electrical",
		-10,
		-15,
		-32,
		{ "WP_B1_ARC_E", "WP_B1_STAIR_A", "WP_B1_ELC_C" }
	),
	WP_B1_STAIR_A = wp(
		"WP_B1_STAIR_A",
		"B1",
		"B1_Electrical",
		-10,
		-15,
		-56,
		{ "WP_B1_ELC_W", "WP_F1_STAIR_A" }
	),
	WP_B1_ELC_C = wp(
		"WP_B1_ELC_C",
		"B1",
		"B1_Electrical",
		10,
		-15,
		-32,
		{ "WP_B1_ELC_W", "WP_B1_ELC_E", "WP_B1_CAN_C" }
	),
	WP_B1_ELC_E = wp(
		"WP_B1_ELC_E",
		"B1",
		"B1_Electrical",
		34,
		-15,
		-36,
		{ "WP_B1_ELC_C", "WP_B1_PRK_N" }
	),
	WP_B1_DRK_N = wp(
		"WP_B1_DRK_N",
		"B1",
		"B1_Darkroom",
		-74,
		-15,
		22,
		{ "WP_B1_ARC_C", "WP_B1_DRK_S" }
	),
	WP_B1_DRK_S = wp(
		"WP_B1_DRK_S",
		"B1",
		"B1_Darkroom",
		-74,
		-15,
		44,
		{ "WP_B1_DRK_N", "WP_B1_CAN_W" }
	),
	WP_B1_CAN_W = wp(
		"WP_B1_CAN_W",
		"B1",
		"B1_CanteenMusholla",
		-28,
		-15,
		44,
		{ "WP_B1_DRK_S", "WP_B1_CAN_C" }
	),
	WP_B1_CAN_C = wp(
		"WP_B1_CAN_C",
		"B1",
		"B1_CanteenMusholla",
		10,
		-15,
		44,
		{ "WP_B1_CAN_W", "WP_B1_ELC_C", "WP_B1_PRK_S" }
	),
	WP_B1_PRK_N = wp(
		"WP_B1_PRK_N",
		"B1",
		"B1_ParkingShutter",
		74,
		-15,
		-36,
		{ "WP_B1_ELC_E", "WP_B1_PRK_EXIT", "WP_B1_PRK_S" }
	),
	WP_B1_PRK_EXIT = wp(
		"WP_B1_PRK_EXIT",
		"B1",
		"B1_ParkingShutter",
		78,
		-15,
		-70,
		{ "WP_B1_PRK_N" }
	),
	WP_B1_PRK_S = wp(
		"WP_B1_PRK_S",
		"B1",
		"B1_ParkingShutter",
		74,
		-15,
		42,
		{ "WP_B1_CAN_C", "WP_B1_PRK_N", "WP_B1_STAIR_B" }
	),
	WP_B1_STAIR_B = wp(
		"WP_B1_STAIR_B",
		"B1",
		"B1_ParkingShutter",
		96,
		-15,
		44,
		{ "WP_B1_PRK_S", "WP_F1_STAIR_B" }
	),

	-- F1 (16)
	WP_F1_AUD_N = wp("WP_F1_AUD_N", "F1", "F1_Auditorium", -74, 3, -64, { "WP_F1_AUD_C" }),
	WP_F1_AUD_C = wp(
		"WP_F1_AUD_C",
		"F1",
		"F1_Auditorium",
		-74,
		3,
		-32,
		{ "WP_F1_AUD_N", "WP_F1_AUD_E" }
	),
	WP_F1_AUD_E = wp(
		"WP_F1_AUD_E",
		"F1",
		"F1_Auditorium",
		-40,
		3,
		-32,
		{ "WP_F1_AUD_C", "WP_F1_COR_W" }
	),
	WP_F1_COR_W = wp(
		"WP_F1_COR_W",
		"F1",
		"F1_Corridor",
		-10,
		3,
		-32,
		{ "WP_F1_AUD_E", "WP_F1_STAIR_A", "WP_F1_COR_C" }
	),
	WP_F1_STAIR_A = wp(
		"WP_F1_STAIR_A",
		"F1",
		"F1_Corridor",
		-10,
		3,
		-56,
		{ "WP_F1_COR_W", "WP_B1_STAIR_A", "WP_F2_STAIR_A" }
	),
	WP_F1_COR_C = wp(
		"WP_F1_COR_C",
		"F1",
		"F1_Corridor",
		10,
		3,
		-32,
		{ "WP_F1_COR_W", "WP_F1_COR_E", "WP_F1_LOB_N" }
	),
	WP_F1_COR_E = wp(
		"WP_F1_COR_E",
		"F1",
		"F1_Corridor",
		34,
		3,
		-44,
		{ "WP_F1_COR_C", "WP_F1_SEC_C" }
	),
	WP_F1_SEC_C = wp(
		"WP_F1_SEC_C",
		"F1",
		"F1_SecurityCCTV",
		78,
		3,
		-44,
		{ "WP_F1_COR_E", "WP_F1_RST_N" }
	),
	WP_F1_TU_C = wp("WP_F1_TU_C", "F1", "F1_TataUsaha", -74, 3, 44, { "WP_F1_TU_E" }),
	WP_F1_TU_E = wp(
		"WP_F1_TU_E",
		"F1",
		"F1_TataUsaha",
		-56,
		3,
		44,
		{ "WP_F1_TU_C", "WP_F1_LOB_W" }
	),
	WP_F1_LOB_N = wp(
		"WP_F1_LOB_N",
		"F1",
		"F1_MainLobby",
		10,
		3,
		18,
		{ "WP_F1_COR_C", "WP_F1_LOB_C" }
	),
	WP_F1_LOB_W = wp(
		"WP_F1_LOB_W",
		"F1",
		"F1_MainLobby",
		-26,
		3,
		44,
		{ "WP_F1_TU_E", "WP_F1_LOB_C" }
	),
	WP_F1_LOB_C = wp(
		"WP_F1_LOB_C",
		"F1",
		"F1_MainLobby",
		10,
		3,
		44,
		{ "WP_F1_LOB_N", "WP_F1_LOB_W", "WP_F1_RST_W" }
	),
	WP_F1_RST_N = wp(
		"WP_F1_RST_N",
		"F1",
		"F1_Restroom",
		78,
		3,
		14,
		{ "WP_F1_SEC_C", "WP_F1_RST_W" }
	),
	WP_F1_RST_W = wp(
		"WP_F1_RST_W",
		"F1",
		"F1_Restroom",
		68,
		3,
		36,
		{ "WP_F1_LOB_C", "WP_F1_RST_N", "WP_F1_STAIR_B" }
	),
	WP_F1_STAIR_B = wp(
		"WP_F1_STAIR_B",
		"F1",
		"F1_Restroom",
		96,
		3,
		44,
		{ "WP_F1_RST_W", "WP_B1_STAIR_B", "WP_F2_STAIR_B" }
	),

	-- F2 (12)
	WP_F2_LAB_N = wp("WP_F2_LAB_N", "F2", "F2_MultimediaLab", -74, 21, -60, { "WP_F2_LAB_C" }),
	WP_F2_LAB_C = wp(
		"WP_F2_LAB_C",
		"F2",
		"F2_MultimediaLab",
		-74,
		21,
		-32,
		{ "WP_F2_LAB_N", "WP_F2_BAL_W", "WP_F2_C201_C" }
	),
	WP_F2_BAL_W = wp(
		"WP_F2_BAL_W",
		"F2",
		"F2_VoidBalcony",
		-10,
		21,
		-32,
		{ "WP_F2_LAB_C", "WP_F2_STAIR_A", "WP_F2_BAL_C" }
	),
	WP_F2_STAIR_A = wp(
		"WP_F2_STAIR_A",
		"F2",
		"F2_VoidBalcony",
		-10,
		21,
		-56,
		{ "WP_F2_BAL_W", "WP_F1_STAIR_A", "WP_F3_STAIR_A" }
	),
	WP_F2_BAL_C = wp(
		"WP_F2_BAL_C",
		"F2",
		"F2_VoidBalcony",
		10,
		21,
		-32,
		{ "WP_F2_BAL_W", "WP_F2_BAL_E", "WP_F2_C202_N" }
	),
	WP_F2_BAL_E = wp(
		"WP_F2_BAL_E",
		"F2",
		"F2_VoidBalcony",
		34,
		21,
		-32,
		{ "WP_F2_BAL_C", "WP_F2_DEF_C" }
	),
	WP_F2_DEF_C = wp(
		"WP_F2_DEF_C",
		"F2",
		"F2_ThesisDefenseRoom",
		78,
		21,
		-32,
		{ "WP_F2_BAL_E", "WP_F2_C203_C" }
	),
	WP_F2_C201_C = wp(
		"WP_F2_C201_C",
		"F2",
		"F2_Classroom201",
		-80,
		21,
		44,
		{ "WP_F2_LAB_C", "WP_F2_C202_C" }
	),
	WP_F2_C202_N = wp(
		"WP_F2_C202_N",
		"F2",
		"F2_Classroom202",
		-10,
		21,
		18,
		{ "WP_F2_BAL_C", "WP_F2_C202_C" }
	),
	WP_F2_C202_C = wp(
		"WP_F2_C202_C",
		"F2",
		"F2_Classroom202",
		-10,
		21,
		44,
		{ "WP_F2_C201_C", "WP_F2_C202_N", "WP_F2_C203_C" }
	),
	WP_F2_C203_C = wp(
		"WP_F2_C203_C",
		"F2",
		"F2_Classroom203",
		68,
		21,
		40,
		{ "WP_F2_C202_C", "WP_F2_DEF_C", "WP_F2_STAIR_B" }
	),
	WP_F2_STAIR_B = wp(
		"WP_F2_STAIR_B",
		"F2",
		"F2_Classroom203",
		96,
		21,
		44,
		{ "WP_F2_C203_C", "WP_F1_STAIR_B", "WP_F3_STAIR_B" }
	),

	-- F3 (12)
	WP_F3_TV_N = wp("WP_F3_TV_N", "F3", "F3_TVGreenScreenStudio", -74, 39, -56, { "WP_F3_TV_C" }),
	WP_F3_TV_C = wp(
		"WP_F3_TV_C",
		"F3",
		"F3_TVGreenScreenStudio",
		-74,
		39,
		-10,
		{ "WP_F3_TV_N", "WP_F3_TV_S", "WP_F3_MCR_W" }
	),
	WP_F3_TV_S = wp(
		"WP_F3_TV_S",
		"F3",
		"F3_TVGreenScreenStudio",
		-74,
		39,
		44,
		{ "WP_F3_TV_C", "WP_F3_FM_W" }
	),
	WP_F3_MCR_W = wp(
		"WP_F3_MCR_W",
		"F3",
		"F3_MasterControlRoom",
		-10,
		39,
		-32,
		{ "WP_F3_TV_C", "WP_F3_STAIR_A", "WP_F3_MCR_C" }
	),
	WP_F3_STAIR_A = wp(
		"WP_F3_STAIR_A",
		"F3",
		"F3_MasterControlRoom",
		-10,
		39,
		-56,
		{ "WP_F3_MCR_W", "WP_F2_STAIR_A" }
	),
	WP_F3_MCR_C = wp(
		"WP_F3_MCR_C",
		"F3",
		"F3_MasterControlRoom",
		20,
		39,
		-36,
		{ "WP_F3_MCR_W", "WP_F3_FM_N", "WP_F3_EMG_N" }
	),
	WP_F3_FM_W = wp(
		"WP_F3_FM_W",
		"F3",
		"F3_FikomFMRadio",
		-10,
		39,
		44,
		{ "WP_F3_TV_S", "WP_F3_FM_C" }
	),
	WP_F3_FM_N = wp(
		"WP_F3_FM_N",
		"F3",
		"F3_FikomFMRadio",
		14,
		39,
		18,
		{ "WP_F3_MCR_C", "WP_F3_FM_C" }
	),
	WP_F3_FM_C = wp(
		"WP_F3_FM_C",
		"F3",
		"F3_FikomFMRadio",
		14,
		39,
		44,
		{ "WP_F3_FM_W", "WP_F3_FM_N", "WP_F3_EMG_S" }
	),
	WP_F3_EMG_N = wp(
		"WP_F3_EMG_N",
		"F3",
		"F3_EmergencyStair",
		78,
		39,
		-36,
		{ "WP_F3_MCR_C", "WP_F3_EMG_S" }
	),
	WP_F3_EMG_S = wp(
		"WP_F3_EMG_S",
		"F3",
		"F3_EmergencyStair",
		78,
		39,
		40,
		{ "WP_F3_EMG_N", "WP_F3_FM_C", "WP_F3_STAIR_B" }
	),
	WP_F3_STAIR_B = wp(
		"WP_F3_STAIR_B",
		"F3",
		"F3_EmergencyStair",
		96,
		39,
		44,
		{ "WP_F3_EMG_S", "WP_F2_STAIR_B" }
	),
} :: { [string]: Types.WaypointNode }

function MapLayout.getFloorAtY(y: number): Types.FloorId
	if y < -1 then
		return "B1"
	elseif y < 17 then
		return "F1"
	elseif y < 35 then
		return "F2"
	else
		return "F3"
	end
end

function MapLayout.getRoomAtPosition(position: Vector3): (Types.FloorId, Types.RoomId?)
	local floor = MapLayout.getFloorAtY(position.Y)
	for roomId, spec in pairs(MapLayout.Rooms) do
		if spec.floor == floor then
			local halfX = spec.size.X * 0.5 + 1.0
			local halfZ = spec.size.Z * 0.5 + 1.0
			if
				math.abs(position.X - spec.center.X) <= halfX
				and math.abs(position.Z - spec.center.Z) <= halfZ
			then
				return floor, roomId
			end
		end
	end
	return floor, nil
end

function MapLayout.getFloorWaypoints(floor: Types.FloorId): { Types.WaypointNode }
	local out: { Types.WaypointNode } = {}
	for _, node in pairs(MapLayout.Waypoints) do
		if node.floor == floor then
			table.insert(out, node)
		end
	end
	table.sort(out, function(a, b)
		return a.id < b.id
	end)
	return out
end

function MapLayout.getNeighbors(waypointId: string): { string }
	local node = MapLayout.Waypoints[waypointId]
	if not node then
		return {}
	end
	local copy: { string } = {}
	for _, n in ipairs(node.neighbors) do
		table.insert(copy, n)
	end
	return copy
end

function MapLayout.getNearestWaypoint(position: Vector3, floorFilter: Types.FloorId?): string
	local bestId = "WP_F1_LOB_C"
	local bestDist = math.huge
	for id, node in pairs(MapLayout.Waypoints) do
		if not floorFilter or node.floor == floorFilter then
			local d = (node.position - position).Magnitude
			if d < bestDist then
				bestDist = d
				bestId = id
			end
		end
	end
	return bestId
end

-- Breadth-first shortest path over the 4-floor waypoint graph (handles B1<->F1<->F2<->F3 stairs)
function MapLayout.findPath(startId: string, goalId: string): { string }
	if not MapLayout.Waypoints[startId] or not MapLayout.Waypoints[goalId] then
		return {}
	end
	if startId == goalId then
		return { startId }
	end

	local queue: { string } = { startId }
	local head = 1
	local cameFrom: { [string]: string } = {}
	local visited: { [string]: boolean } = { [startId] = true }

	while head <= #queue do
		local current = queue[head]
		head += 1
		if current == goalId then
			local path: { string } = {}
			local cursor: string? = goalId
			while cursor do
				table.insert(path, 1, cursor)
				cursor = cameFrom[cursor]
			end
			return path
		end
		local node = MapLayout.Waypoints[current]
		if node then
			for _, neighborId in ipairs(node.neighbors) do
				if not visited[neighborId] and MapLayout.Waypoints[neighborId] then
					visited[neighborId] = true
					cameFrom[neighborId] = current
					table.insert(queue, neighborId)
				end
			end
		end
	end

	return {}
end

return MapLayout
