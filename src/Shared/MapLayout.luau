--!strict
--[[
	MapLayout.luau
	Single source of truth for Gedung FIKOM UMI Makassar Lantai 1 (v1.2.0-F1, WITA).
	1:1 synced with reference/dena/lantai1.jpeg, tools/generate_fikom_world.py,
	and src/Workspace/FikomBuilding.rbxmx (29 rooms, 16 CCTVs, 62 symmetric waypoints).
]]

local Constants = require(script.Parent:WaitForChild("Constants"))
local Types = require(script.Parent:WaitForChild("Types"))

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

local MapLayout = {}

MapLayout.FLOOR_CLEAR_HEIGHT = 15.0
MapLayout.SLAB_THICKNESS = 2.0
MapLayout.BuildingBounds = { min = Vector3.new(-176, 0, -80), max = Vector3.new(152, 18, 86) }
MapLayout.FloorHeights =
	{ F1 = 0.0, F2 = 18.0, F3 = 36.0, F4 = 54.0 } :: { [Types.FloorId]: number }
MapLayout.FloorFolders = Constants.FloorFolders
MapLayout.Stairwells = {
	{
		id = "F1_ST_StairsSouth",
		minX = 48,
		maxX = 104,
		minZ = 72,
		maxZ = 86,
		connectsFloors = { "F1", "F2" },
	},
}

local function makeRoom(
	id: Types.RoomId,
	displayName: string,
	x1: number,
	x2: number,
	z1: number,
	z2: number
): Types.RoomSpec
	return {
		id = id,
		floor = "F1",
		displayName = displayName,
		center = Vector3.new((x1 + x2) * 0.5, MapLayout.FLOOR_CLEAR_HEIGHT * 0.5, (z1 + z2) * 0.5),
		size = Vector3.new(x2 - x1, MapLayout.FLOOR_CLEAR_HEIGHT, z2 - z1),
	}
end

MapLayout.Rooms = {
	F1_OS_West = makeRoom("F1_OS_West", "Outdoor Barat", -176, -104, -80, 12),
	F1_OS_Front = makeRoom("F1_OS_Front", "Pelataran Depan", -104, 48, 8, 86),
	F1_GZ_West = makeRoom("F1_GZ_West", "Gazebo Barat", -82, -52, 44, 72),
	F1_GZ_East = makeRoom("F1_GZ_East", "Gazebo Timur", -14, 16, 44, 72),
	F1_DS_Dean = makeRoom("F1_DS_Dean", "Dean of Senate (DS)", -96, -52, -80, -34),
	F1_TL_Dean = makeRoom("F1_TL_Dean", "Toilet Dekanat", -52, -32, -80, -66),
	F1_SS_Shop = makeRoom("F1_SS_Shop", "Small Shop (SS)", -96, -74, -34, 8),
	F1_VD1_Office = makeRoom("F1_VD1_Office", "Vice Dean 1", -74, -52, -34, -13),
	F1_VD3_Office = makeRoom("F1_VD3_Office", "Vice Dean 3", -74, -52, -13, 8),
	F1_DeanCorridor = makeRoom("F1_DeanCorridor", "Koridor Dekanat", -52, -32, -66, 8),
	F1_MR_Meeting = makeRoom("F1_MR_Meeting", "Meeting Room (MR)", -32, 10, -66, -34),
	F1_AR_ArchiveMid = makeRoom("F1_AR_ArchiveMid", "Archive Tengah", -32, 10, -34, -26),
	F1_VD2_Office = makeRoom("F1_VD2_Office", "Vice Dean 2", -32, -12, -26, -12),
	F1_AR_Admin = makeRoom("F1_AR_Admin", "Admin & CCTV (AR)", -32, 10, -12, 8),
	F1_WS_WorkingSpace = makeRoom("F1_WS_WorkingSpace", "Working Space (WS)", 10, 48, -66, 8),
	F1_KT_Kitchen = makeRoom("F1_KT_Kitchen", "Kitchen / Pantry (KT)", -32, 138, -80, -66),
	F1_WH_North = makeRoom("F1_WH_North", "Warehouse Utara", 48, 66, -66, -54),
	F1_TL_Mid = makeRoom("F1_TL_Mid", "Toilet Tengah", 48, 66, -54, -44),
	F1_VD4_Office = makeRoom("F1_VD4_Office", "Vice Dean 4", 48, 66, -44, -28),
	F1_GR_Guest = makeRoom("F1_GR_Guest", "Guest Room (GR)", 66, 98, -44, -28),
	F1_ProdiTI = makeRoom("F1_ProdiTI", "Prodi TI (HE/SE/IE)", 98, 118, -66, -28),
	F1_ProdiSI = makeRoom("F1_ProdiSI", "Prodi SI (HS/SS/IS)", 118, 138, -66, -28),
	F1_AR_ArchiveEast = makeRoom("F1_AR_ArchiveEast", "Archive Timur", 138, 152, -66, -28),
	F1_ER1_Logistics = makeRoom("F1_ER1_Logistics", "Logistik (ER1)", 48, 76, -18, 10),
	F1_ER2_Archive = makeRoom("F1_ER2_Archive", "Arsip/Server (ER2)", 76, 104, -18, 10),
	F1_EL_StudentExec = makeRoom("F1_EL_StudentExec", "BEM & BLM (EL)", 48, 104, 10, 40),
	F1_PR_Musholla = makeRoom("F1_PR_Musholla", "Musholla & Wudhu", 48, 74, 40, 72),
	F1_ST_StairsSouth = makeRoom("F1_ST_StairsSouth", "Tangga Lt.2 (ST)", 48, 104, 72, 86),
	F1_LR_Lecturer = makeRoom("F1_LR_Lecturer", "Lecturer Room (LR)", 104, 152, -18, 86),
} :: { [Types.RoomId]: Types.RoomSpec }

MapLayout.SpawnPositions = {
	Vector3.new(16.0, 0.5, -56.0),
	Vector3.new(22.5, 0.5, -56.0),
	Vector3.new(29.0, 0.5, -56.0),
	Vector3.new(35.5, 0.5, -56.0),
	Vector3.new(42.0, 0.5, -56.0),
	Vector3.new(16.0, 0.5, -49.5),
	Vector3.new(22.5, 0.5, -49.5),
	Vector3.new(29.0, 0.5, -49.5),
	Vector3.new(35.5, 0.5, -49.5),
	Vector3.new(42.0, 0.5, -49.5),
	Vector3.new(16.0, 0.5, -43.0),
	Vector3.new(22.5, 0.5, -43.0),
	Vector3.new(29.0, 0.5, -43.0),
	Vector3.new(35.5, 0.5, -43.0),
	Vector3.new(42.0, 0.5, -43.0),
	Vector3.new(16.0, 0.5, -36.5),
	Vector3.new(22.5, 0.5, -36.5),
	Vector3.new(29.0, 0.5, -36.5),
	Vector3.new(35.5, 0.5, -36.5),
	Vector3.new(42.0, 0.5, -36.5),
} :: { Vector3 }
MapLayout.SpawnPoints = MapLayout.SpawnPositions

MapLayout.Lockers = {
	{
		id = "LOCK-01",
		floor = "F1",
		room = "F1_DS_Dean",
		position = Vector3.new(-92.0, 4, -72.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-02",
		floor = "F1",
		room = "F1_DS_Dean",
		position = Vector3.new(-92.0, 4, -44.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-03",
		floor = "F1",
		room = "F1_SS_Shop",
		position = Vector3.new(-92.0, 4, -24.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-04",
		floor = "F1",
		room = "F1_SS_Shop",
		position = Vector3.new(-92.0, 4, 0.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-05",
		floor = "F1",
		room = "F1_VD1_Office",
		position = Vector3.new(-56.0, 4, -28.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-06",
		floor = "F1",
		room = "F1_VD3_Office",
		position = Vector3.new(-56.0, 4, 2.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-07",
		floor = "F1",
		room = "F1_DeanCorridor",
		position = Vector3.new(-36.0, 4, -56.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-08",
		floor = "F1",
		room = "F1_MR_Meeting",
		position = Vector3.new(-28.0, 4, -58.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-09",
		floor = "F1",
		room = "F1_MR_Meeting",
		position = Vector3.new(6.0, 4, -40.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-10",
		floor = "F1",
		room = "F1_VD2_Office",
		position = Vector3.new(-28.0, 4, -18.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-11",
		floor = "F1",
		room = "F1_AR_Admin",
		position = Vector3.new(6.0, 4, -4.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-12",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		position = Vector3.new(12.0, 4, -36.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-13",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		position = Vector3.new(42.0, 4, -10.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-14",
		floor = "F1",
		room = "F1_KT_Kitchen",
		position = Vector3.new(22.0, 4, -76.0),
		rotationYDeg = 0,
	},
	{
		id = "LOCK-15",
		floor = "F1",
		room = "F1_KT_Kitchen",
		position = Vector3.new(78.0, 4, -76.0),
		rotationYDeg = 0,
	},
	{
		id = "LOCK-16",
		floor = "F1",
		room = "F1_WH_North",
		position = Vector3.new(62.0, 4, -63.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-17",
		floor = "F1",
		room = "F1_VD4_Office",
		position = Vector3.new(52.0, 4, -32.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-18",
		floor = "F1",
		room = "F1_GR_Guest",
		position = Vector3.new(94.0, 4, -36.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-19",
		floor = "F1",
		room = "F1_ProdiTI",
		position = Vector3.new(101.0, 4, -58.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-20",
		floor = "F1",
		room = "F1_ProdiSI",
		position = Vector3.new(135.0, 4, -58.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-21",
		floor = "F1",
		room = "F1_AR_ArchiveEast",
		position = Vector3.new(148.0, 4, -34.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-22",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(52.0, 4, 4.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-23",
		floor = "F1",
		room = "F1_ER2_Archive",
		position = Vector3.new(100.0, 4, -4.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-24",
		floor = "F1",
		room = "F1_EL_StudentExec",
		position = Vector3.new(52.0, 4, 20.0),
		rotationYDeg = 90,
	},
	{
		id = "LOCK-25",
		floor = "F1",
		room = "F1_EL_StudentExec",
		position = Vector3.new(98.0, 4, 34.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-26",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(148.0, 4, -8.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-27",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(148.0, 4, 32.0),
		rotationYDeg = -90,
	},
	{
		id = "LOCK-28",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(148.0, 4, 74.0),
		rotationYDeg = -90,
	},
} :: { AnchorSpec }

MapLayout.UnderDesks = {
	{
		id = "DESK-01",
		floor = "F1",
		room = "F1_DS_Dean",
		position = Vector3.new(-74.0, 2.6, -68.0),
	},
	{
		id = "DESK-02",
		floor = "F1",
		room = "F1_MR_Meeting",
		position = Vector3.new(-12.0, 2.6, -44.0),
	},
	{
		id = "DESK-03",
		floor = "F1",
		room = "F1_VD1_Office",
		position = Vector3.new(-64.0, 2.6, -20.0),
	},
	{
		id = "DESK-04",
		floor = "F1",
		room = "F1_VD2_Office",
		position = Vector3.new(-20.0, 2.6, -18.0),
	},
	{
		id = "DESK-05",
		floor = "F1",
		room = "F1_VD3_Office",
		position = Vector3.new(-64.0, 2.6, -2.0),
	},
	{ id = "DESK-06", floor = "F1", room = "F1_AR_Admin", position = Vector3.new(-14.0, 2.6, 2.0) },
	{
		id = "DESK-07",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		position = Vector3.new(28.0, 2.6, -16.0),
	},
	{
		id = "DESK-08",
		floor = "F1",
		room = "F1_VD4_Office",
		position = Vector3.new(58.0, 2.6, -39.0),
	},
	{
		id = "DESK-09",
		floor = "F1",
		room = "F1_ProdiTI",
		position = Vector3.new(108.0, 2.6, -56.0),
	},
	{
		id = "DESK-10",
		floor = "F1",
		room = "F1_ProdiSI",
		position = Vector3.new(128.0, 2.6, -56.0),
	},
	{
		id = "DESK-11",
		floor = "F1",
		room = "F1_EL_StudentExec",
		position = Vector3.new(78.0, 2.6, 22.0),
	},
	{
		id = "DESK-12",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(124.0, 2.6, 24.0),
	},
} :: { AnchorSpec }

MapLayout.ThesisTapeSpawns = {
	{
		id = "TAPE_01_DEKANAT_DS",
		floor = "F1",
		room = "F1_DS_Dean",
		position = Vector3.new(-74.0, 3.05, -56.0),
	},
	{
		id = "TAPE_02_RAPAT_MR",
		floor = "F1",
		room = "F1_MR_Meeting",
		position = Vector3.new(-12.0, 3.05, -50.0),
	},
	{
		id = "TAPE_03_WD1_AKADEMIK",
		floor = "F1",
		room = "F1_VD1_Office",
		position = Vector3.new(-63.0, 3.05, -24.0),
	},
	{
		id = "TAPE_04_WD2_KEUANGAN",
		floor = "F1",
		room = "F1_VD2_Office",
		position = Vector3.new(-22.0, 3.05, -19.0),
	},
	{
		id = "TAPE_05_AR_ADMIN",
		floor = "F1",
		room = "F1_AR_Admin",
		position = Vector3.new(-14.0, 3.05, -2.0),
	},
	{
		id = "TAPE_06_WD4_KERJASAMA",
		floor = "F1",
		room = "F1_VD4_Office",
		position = Vector3.new(57.0, 3.05, -36.0),
	},
	{
		id = "TAPE_07_PRODI_TI",
		floor = "F1",
		room = "F1_ProdiTI",
		position = Vector3.new(108.0, 3.05, -48.0),
	},
	{
		id = "TAPE_08_PRODI_SI",
		floor = "F1",
		room = "F1_ProdiSI",
		position = Vector3.new(128.0, 3.05, -48.0),
	},
	{
		id = "TAPE_09_ER1_LOGISTIK",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(62.0, 3.05, -4.0),
	},
	{
		id = "TAPE_10_ER2_ARSIP",
		floor = "F1",
		room = "F1_ER2_Archive",
		position = Vector3.new(90.0, 3.05, -8.0),
	},
	{
		id = "TAPE_11_BEM_BLM_EL",
		floor = "F1",
		room = "F1_EL_StudentExec",
		position = Vector3.new(76.0, 3.05, 26.0),
	},
	{
		id = "TAPE_12_RUANG_DOSEN_LR",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(128.0, 3.05, 42.0),
	},
} :: { AnchorSpec }

MapLayout.Breakers = {
	{
		id = "BRK-01",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(54.0, 4.5, -12.0),
	},
	{ id = "BRK-02", floor = "F1", room = "F1_WH_North", position = Vector3.new(56.0, 4.5, -61.0) },
	{
		id = "BRK-03",
		floor = "F1",
		room = "F1_KT_Kitchen",
		position = Vector3.new(4.0, 4.5, -75.0),
	},
} :: { AnchorSpec }

MapLayout.FuseSockets = {
	{
		id = "FSOCK-01",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(54.0, 4.0, -2.0),
	},
	{
		id = "FSOCK-02",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(62.0, 4.0, -14.0),
	},
	{
		id = "FSOCK-03",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(70.0, 4.0, -14.0),
	},
	{
		id = "FSOCK-04",
		floor = "F1",
		room = "F1_ER2_Archive",
		position = Vector3.new(82.0, 4.0, -14.0),
	},
	{
		id = "FSOCK-05",
		floor = "F1",
		room = "F1_ER2_Archive",
		position = Vector3.new(96.0, 4.0, -14.0),
	},
	{
		id = "FSOCK-06",
		floor = "F1",
		room = "F1_WH_North",
		position = Vector3.new(62.0, 4.0, -60.0),
	},
	{
		id = "FSOCK-07",
		floor = "F1",
		room = "F1_AR_ArchiveMid",
		position = Vector3.new(-10.0, 4.0, -30.0),
	},
	{
		id = "FSOCK-08",
		floor = "F1",
		room = "F1_AR_ArchiveEast",
		position = Vector3.new(145.0, 4.0, -46.0),
	},
} :: { AnchorSpec }

MapLayout.FuseSpawns = {
	{
		id = "FUSE-01",
		floor = "F1",
		room = "F1_SS_Shop",
		position = Vector3.new(-85.0, 1.4, -12.0),
	},
	{
		id = "FUSE-02",
		floor = "F1",
		room = "F1_ProdiTI",
		position = Vector3.new(106.0, 1.4, -36.0),
	},
	{
		id = "FUSE-03",
		floor = "F1",
		room = "F1_ProdiSI",
		position = Vector3.new(126.0, 1.4, -36.0),
	},
	{
		id = "FUSE-04",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(136.0, 1.4, 12.0),
	},
	{
		id = "FUSE-05",
		floor = "F1",
		room = "F1_EL_StudentExec",
		position = Vector3.new(62.0, 1.4, 32.0),
	},
	{
		id = "FUSE-06",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(70.0, 1.4, 2.0),
	},
	{
		id = "FUSE-07",
		floor = "F1",
		room = "F1_ER2_Archive",
		position = Vector3.new(98.0, 1.4, 4.0),
	},
	{
		id = "FUSE-08",
		floor = "F1",
		room = "F1_WH_North",
		position = Vector3.new(52.0, 1.4, -58.0),
	},
	{
		id = "FUSE-09",
		floor = "F1",
		room = "F1_AR_ArchiveMid",
		position = Vector3.new(-24.0, 1.4, -30.0),
	},
	{
		id = "FUSE-10",
		floor = "F1",
		room = "F1_AR_ArchiveEast",
		position = Vector3.new(145.0, 1.4, -58.0),
	},
} :: { AnchorSpec }

MapLayout.RadioConsole = {
	id = "RADIO-FIKOM-FM",
	floor = "F1",
	room = "F1_ER2_Archive",
	position = Vector3.new(88.0, 2.2, 2.0),
} :: AnchorSpec
MapLayout.CCTVTerminal = {
	id = "TERMINAL",
	floor = "F1",
	room = "F1_AR_Admin",
	position = Vector3.new(-12.0, 2.2, 4.0),
} :: AnchorSpec

MapLayout.ExitShutters = {
	{
		id = "EXIT-01",
		floor = "F1",
		room = "F1_OS_Front",
		position = Vector3.new(-32.0, 6.0, 85.0),
		width = 24.0,
		height = 12.0,
		rotationYDeg = 0,
	},
	{
		id = "EXIT-02",
		floor = "F1",
		room = "F1_OS_West",
		position = Vector3.new(-175.0, 6.0, -34.0),
		width = 24.0,
		height = 12.0,
		rotationYDeg = 90,
	},
} :: { ExitShutterSpec }

MapLayout.SafeZones = {
	{
		id = "SAFE_LOBBY",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		zoneType = "Lobby",
		center = Vector3.new(29.0, 5, -44.0),
		size = Vector3.new(32.0, 10, 30.0),
	},
	{
		id = "SAFE_EXTRACTION",
		floor = "F1",
		room = "F1_OS_Front",
		zoneType = "Extraction",
		center = Vector3.new(-32.0, 5, 70.0),
		size = Vector3.new(38.0, 10, 24.0),
	},
} :: { SafeZoneSpec }

MapLayout.Doors = {
	{
		id = "DOOR-01",
		floor = "F1",
		room = "F1_DS_Dean",
		position = Vector3.new(-52.0, 4.75, -52.0),
		width = 8.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-02",
		floor = "F1",
		room = "F1_TL_Dean",
		position = Vector3.new(-42.0, 4.75, -66.0),
		width = 6.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-03",
		floor = "F1",
		room = "F1_SS_Shop",
		position = Vector3.new(-84.0, 4.75, 8.0),
		width = 7.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-04",
		floor = "F1",
		room = "F1_VD1_Office",
		position = Vector3.new(-52.0, 4.75, -24.0),
		width = 6.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-05",
		floor = "F1",
		room = "F1_VD3_Office",
		position = Vector3.new(-52.0, 4.75, -2.0),
		width = 6.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-06",
		floor = "F1",
		room = "F1_DeanCorridor",
		position = Vector3.new(-42.0, 4.75, 8.0),
		width = 10.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-07",
		floor = "F1",
		room = "F1_MR_Meeting",
		position = Vector3.new(-32.0, 4.75, -50.0),
		width = 8.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-08",
		floor = "F1",
		room = "F1_VD2_Office",
		position = Vector3.new(-32.0, 4.75, -18.0),
		width = 6.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-09",
		floor = "F1",
		room = "F1_AR_Admin",
		position = Vector3.new(-2.0, 4.75, 8.0),
		width = 8.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-10",
		floor = "F1",
		room = "F1_WS_WorkingSpace",
		position = Vector3.new(28.0, 4.75, 8.0),
		width = 12.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-11",
		floor = "F1",
		room = "F1_KT_Kitchen",
		position = Vector3.new(28.0, 4.75, -66.0),
		width = 8.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-12",
		floor = "F1",
		room = "F1_WH_North",
		position = Vector3.new(56.0, 4.75, -54.0),
		width = 6.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-13",
		floor = "F1",
		room = "F1_TL_Mid",
		position = Vector3.new(48.0, 4.75, -49.0),
		width = 5.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-14",
		floor = "F1",
		room = "F1_VD4_Office",
		position = Vector3.new(56.0, 4.75, -28.0),
		width = 6.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-15",
		floor = "F1",
		room = "F1_GR_Guest",
		position = Vector3.new(82.0, 4.75, -28.0),
		width = 8.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-16",
		floor = "F1",
		room = "F1_ProdiTI",
		position = Vector3.new(108.0, 4.75, -28.0),
		width = 8.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-17",
		floor = "F1",
		room = "F1_ProdiSI",
		position = Vector3.new(128.0, 4.75, -28.0),
		width = 8.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-18",
		floor = "F1",
		room = "F1_AR_ArchiveEast",
		position = Vector3.new(145.0, 4.75, -28.0),
		width = 6.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-19",
		floor = "F1",
		room = "F1_ER1_Logistics",
		position = Vector3.new(48.0, 4.75, -4.0),
		width = 8.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-20",
		floor = "F1",
		room = "F1_ER2_Archive",
		position = Vector3.new(76.0, 4.75, -4.0),
		width = 8.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-21",
		floor = "F1",
		room = "F1_EL_StudentExec",
		position = Vector3.new(76.0, 4.75, 10.0),
		width = 8.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-22",
		floor = "F1",
		room = "F1_PR_Musholla",
		position = Vector3.new(48.0, 4.75, 56.0),
		width = 8.0,
		rotationYDeg = 90,
	},
	{
		id = "DOOR-23",
		floor = "F1",
		room = "F1_LR_Lecturer",
		position = Vector3.new(124.0, 4.75, -18.0),
		width = 10.0,
		rotationYDeg = 0,
	},
	{
		id = "DOOR-24",
		floor = "F1",
		room = "F1_ST_StairsSouth",
		position = Vector3.new(48.0, 4.75, 78.0),
		width = 8.0,
		rotationYDeg = 90,
	},
} :: { DoorSpec }

local function makeCam(
	id: string,
	room: Types.RoomId,
	x: number,
	z: number,
	tx: number,
	tz: number
): CCTVCameraEntry
	local pos = Vector3.new(x, MapLayout.FLOOR_CLEAR_HEIGHT - 1.8, z)
	local look = Vector3.new(tx, 4.0, tz)
	return {
		id = id,
		floor = "F1",
		room = room,
		position = pos,
		lookAt = look,
		cframe = CFrame.lookAt(pos, look),
	}
end

MapLayout.CCTVCameras = {
	["CAM-01"] = makeCam("CAM-01", "F1_OS_West", -107.0, -78.0, -148.0, -36.0),
	["CAM-02"] = makeCam("CAM-02", "F1_OS_West", -107.0, -68.0, -146.0, -12.0),
	["CAM-03"] = makeCam("CAM-03", "F1_SS_Shop", -77.0, -31.0, -90.0, -4.0),
	["CAM-04"] = makeCam("CAM-04", "F1_DeanCorridor", -50.0, -63.0, -42.0, -10.0),
	["CAM-05"] = makeCam("CAM-05", "F1_MR_Meeting", 7.0, -63.0, -22.0, -42.0),
	["CAM-06"] = makeCam("CAM-06", "F1_AR_Admin", -10.0, -23.0, -20.0, 2.0),
	["CAM-07"] = makeCam("CAM-07", "F1_WS_WorkingSpace", 34.0, -63.0, 30.0, -18.0),
	["CAM-08"] = makeCam("CAM-08", "F1_KT_Kitchen", 134.0, -76.0, 30.0, -73.0),
	["CAM-09"] = makeCam("CAM-09", "F1_ER1_Logistics", 46.0, -14.0, 68.0, -2.0),
	["CAM-10"] = makeCam("CAM-10", "F1_LR_Lecturer", 124.0, -22.0, 128.0, 24.0),
	["CAM-11"] = makeCam("CAM-11", "F1_AR_ArchiveEast", 149.0, -31.0, 118.0, -24.0),
	["CAM-12"] = makeCam("CAM-12", "F1_AR_ArchiveEast", 149.0, -63.0, 144.0, -34.0),
	["CAM-13"] = makeCam("CAM-13", "F1_LR_Lecturer", 107.0, 82.0, 132.0, 28.0),
	["CAM-14"] = makeCam("CAM-14", "F1_LR_Lecturer", 149.0, 82.0, 122.0, 26.0),
	["CAM-15"] = makeCam("CAM-15", "F1_OS_Front", 42.0, 74.0, 8.0, 48.0),
	["CAM-16"] = makeCam("CAM-16", "F1_OS_Front", 42.0, 82.0, -38.0, 62.0),
} :: { [string]: CCTVCameraEntry }

local function wp(
	id: string,
	room: Types.RoomId,
	x: number,
	z: number,
	neighbors: { string }
): Types.WaypointNode
	return {
		id = id,
		floor = "F1",
		room = room,
		position = Vector3.new(x, 3.0, z),
		neighbors = neighbors,
	}
end

MapLayout.Waypoints = {
	WP_OSW_N = wp("WP_OSW_N", "F1_OS_West", -138, -56, { "WP_OSW_EXIT", "WP_OSW_M", "WP_OSW_NW" }),
	WP_OSW_EXIT = wp(
		"WP_OSW_EXIT",
		"F1_OS_West",
		-166,
		-34,
		{ "WP_OSW_N", "WP_OSW_NW", "WP_OSW_S", "WP_OSW_SW" }
	),
	WP_OSW_M = wp("WP_OSW_M", "F1_OS_West", -124, -24, { "WP_OSW_N", "WP_OSW_S" }),
	WP_OSW_S = wp(
		"WP_OSW_S",
		"F1_OS_West",
		-118,
		22,
		{ "WP_OSF_W", "WP_OSW_EXIT", "WP_OSW_M", "WP_OSW_SW" }
	),
	WP_OSF_W = wp(
		"WP_OSF_W",
		"F1_OS_Front",
		-84,
		24,
		{ "WP_GZ_W", "WP_OSF_MID", "WP_OSW_S", "WP_SS_C" }
	),
	WP_OSF_MID = wp(
		"WP_OSF_MID",
		"F1_OS_Front",
		-40,
		24,
		{ "WP_DNC_S", "WP_OSF_E", "WP_OSF_GATE", "WP_OSF_GZN", "WP_OSF_W" }
	),
	WP_OSF_GATE = wp(
		"WP_OSF_GATE",
		"F1_OS_Front",
		-32,
		68,
		{ "WP_GZ_E", "WP_GZ_ES", "WP_GZ_W", "WP_GZ_WS", "WP_OSF_GZN", "WP_OSF_MID" }
	),
	WP_GZ_W = wp("WP_GZ_W", "F1_GZ_West", -67, 58, { "WP_GZ_WS", "WP_OSF_GATE", "WP_OSF_W" }),
	WP_GZ_E = wp("WP_GZ_E", "F1_GZ_East", 1, 58, { "WP_GZ_ES", "WP_OSF_E", "WP_OSF_GATE" }),
	WP_OSF_E = wp(
		"WP_OSF_E",
		"F1_OS_Front",
		28,
		24,
		{ "WP_AR_ADM", "WP_GZ_E", "WP_OSF_MID", "WP_PR_DOOR", "WP_ST_DOOR", "WP_WS_S" }
	),
	WP_PR_DOOR = wp("WP_PR_DOOR", "F1_OS_Front", 38, 56, { "WP_OSF_E", "WP_PR_C", "WP_ST_DOOR" }),
	WP_ST_DOOR = wp("WP_ST_DOOR", "F1_OS_Front", 38, 78, { "WP_OSF_E", "WP_PR_DOOR", "WP_ST_C" }),
	WP_DS_C = wp("WP_DS_C", "F1_DS_Dean", -72, -56, { "WP_DNC_N", "WP_DS_W" }),
	WP_TL_D = wp("WP_TL_D", "F1_TL_Dean", -42, -72, { "WP_DNC_N", "WP_KT_W" }),
	WP_DNC_N = wp(
		"WP_DNC_N",
		"F1_DeanCorridor",
		-42,
		-52,
		{ "WP_DNC_M", "WP_DS_C", "WP_MR_W", "WP_TL_D" }
	),
	WP_DNC_M = wp(
		"WP_DNC_M",
		"F1_DeanCorridor",
		-42,
		-24,
		{ "WP_DNC_N", "WP_DNC_S", "WP_VD1_C", "WP_VD2_C" }
	),
	WP_DNC_S = wp("WP_DNC_S", "F1_DeanCorridor", -42, -2, { "WP_DNC_M", "WP_OSF_MID", "WP_VD3_C" }),
	WP_SS_C = wp("WP_SS_C", "F1_SS_Shop", -84, -8, { "WP_OSF_W" }),
	WP_VD1_C = wp("WP_VD1_C", "F1_VD1_Office", -63, -24, { "WP_DNC_M" }),
	WP_VD3_C = wp("WP_VD3_C", "F1_VD3_Office", -63, -2, { "WP_DNC_S" }),
	WP_MR_W = wp("WP_MR_W", "F1_MR_Meeting", -24, -50, { "WP_DNC_N", "WP_MR_C" }),
	WP_MR_C = wp("WP_MR_C", "F1_MR_Meeting", -8, -50, { "WP_KT_W", "WP_MR_W" }),
	WP_AR_MID = wp("WP_AR_MID", "F1_AR_ArchiveMid", -12, -30, { "WP_VD2_C" }),
	WP_VD2_C = wp("WP_VD2_C", "F1_VD2_Office", -22, -18, { "WP_AR_ADM", "WP_AR_MID", "WP_DNC_M" }),
	WP_AR_ADM = wp(
		"WP_AR_ADM",
		"F1_AR_Admin",
		-10,
		-2,
		{ "WP_OSF_E", "WP_VD2_C", "WP_WS_S", "WP_WS_SW" }
	),
	WP_WS_N = wp(
		"WP_WS_N",
		"F1_WS_WorkingSpace",
		28,
		-52,
		{ "WP_KT_C", "WP_TL_M", "WP_WS_C", "WP_WS_NE" }
	),
	WP_WS_C = wp(
		"WP_WS_C",
		"F1_WS_WorkingSpace",
		28,
		-24,
		{ "WP_ER1_W", "WP_WS_E", "WP_WS_N", "WP_WS_NE", "WP_WS_S", "WP_WS_SW" }
	),
	WP_WS_S = wp(
		"WP_WS_S",
		"F1_WS_WorkingSpace",
		28,
		-2,
		{ "WP_AR_ADM", "WP_OSF_E", "WP_WS_C", "WP_WS_SW" }
	),
	WP_WS_E = wp(
		"WP_WS_E",
		"F1_WS_WorkingSpace",
		62,
		-22,
		{ "WP_ER1_W", "WP_GR_C", "WP_HALL_E", "WP_VD4_C", "WP_WS_C" }
	),
	WP_KT_W = wp("WP_KT_W", "F1_KT_Kitchen", -12, -73, { "WP_KT_C", "WP_MR_C", "WP_TL_D" }),
	WP_KT_C = wp(
		"WP_KT_C",
		"F1_KT_Kitchen",
		28,
		-73,
		{ "WP_KT_E", "WP_KT_M", "WP_KT_W", "WP_WS_N" }
	),
	WP_KT_E = wp(
		"WP_KT_E",
		"F1_KT_Kitchen",
		88,
		-73,
		{ "WP_KT_C", "WP_KT_FAR", "WP_KT_M", "WP_WH_N" }
	),
	WP_KT_FAR = wp("WP_KT_FAR", "F1_KT_Kitchen", 128, -73, { "WP_KT_E", "WP_PRODI_SI" }),
	WP_WH_N = wp("WP_WH_N", "F1_WH_North", 56, -60, { "WP_KT_E", "WP_TL_M" }),
	WP_TL_M = wp("WP_TL_M", "F1_TL_Mid", 56, -49, { "WP_VD4_C", "WP_WH_N", "WP_WS_N" }),
	WP_VD4_C = wp("WP_VD4_C", "F1_VD4_Office", 56, -36, { "WP_TL_M", "WP_WS_E" }),
	WP_GR_C = wp("WP_GR_C", "F1_GR_Guest", 82, -36, { "WP_HALL_E", "WP_WS_E" }),
	WP_HALL_E = wp(
		"WP_HALL_E",
		"F1_WS_WorkingSpace",
		108,
		-22,
		{ "WP_GR_C", "WP_LR_N", "WP_PRODI_SI", "WP_PRODI_TI", "WP_WS_E" }
	),
	WP_PRODI_TI = wp("WP_PRODI_TI", "F1_ProdiTI", 108, -48, { "WP_HALL_E", "WP_PRODI_SI" }),
	WP_PRODI_SI = wp(
		"WP_PRODI_SI",
		"F1_ProdiSI",
		128,
		-48,
		{ "WP_AR_E", "WP_HALL_E", "WP_KT_FAR", "WP_PRODI_TI" }
	),
	WP_AR_E = wp("WP_AR_E", "F1_AR_ArchiveEast", 145, -48, { "WP_LR_N", "WP_PRODI_SI" }),
	WP_ER1_W = wp(
		"WP_ER1_W",
		"F1_ER1_Logistics",
		56,
		-4,
		{ "WP_ER1_E", "WP_ER2_C", "WP_WS_C", "WP_WS_E" }
	),
	WP_ER2_C = wp("WP_ER2_C", "F1_ER2_Archive", 90, -4, { "WP_EL_C", "WP_ER1_E", "WP_ER1_W" }),
	WP_EL_C = wp(
		"WP_EL_C",
		"F1_EL_StudentExec",
		76,
		24,
		{ "WP_EL_E", "WP_EL_W", "WP_ER2_C", "WP_PR_C" }
	),
	WP_EL_E = wp("WP_EL_E", "F1_EL_StudentExec", 96, 24, { "WP_EL_C", "WP_LR_M" }),
	WP_PR_C = wp("WP_PR_C", "F1_PR_Musholla", 60, 56, { "WP_EL_C", "WP_PR_DOOR", "WP_ST_C" }),
	WP_ST_C = wp("WP_ST_C", "F1_ST_StairsSouth", 74, 78, { "WP_LR_S", "WP_PR_C", "WP_ST_DOOR" }),
	WP_LR_N = wp("WP_LR_N", "F1_LR_Lecturer", 126, -6, { "WP_AR_E", "WP_HALL_E", "WP_LR_M" }),
	WP_LR_M = wp(
		"WP_LR_M",
		"F1_LR_Lecturer",
		126,
		28,
		{ "WP_EL_E", "WP_LR_N", "WP_LR_S", "WP_LR_SE" }
	),
	WP_LR_S = wp("WP_LR_S", "F1_LR_Lecturer", 126, 68, { "WP_LR_M", "WP_LR_SE", "WP_ST_C" }),
	WP_OSW_SW = wp("WP_OSW_SW", "F1_OS_West", -156, 2, { "WP_OSW_EXIT", "WP_OSW_S" }),
	WP_OSW_NW = wp("WP_OSW_NW", "F1_OS_West", -156, -70, { "WP_OSW_EXIT", "WP_OSW_N" }),
	WP_OSF_GZN = wp("WP_OSF_GZN", "F1_OS_Front", -32, 42, { "WP_OSF_GATE", "WP_OSF_MID" }),
	WP_GZ_WS = wp("WP_GZ_WS", "F1_GZ_West", -67, 70, { "WP_GZ_W", "WP_OSF_GATE" }),
	WP_GZ_ES = wp("WP_GZ_ES", "F1_GZ_East", 1, 70, { "WP_GZ_E", "WP_OSF_GATE" }),
	WP_DS_W = wp("WP_DS_W", "F1_DS_Dean", -86, -56, { "WP_DS_C" }),
	WP_WS_NE = wp("WP_WS_NE", "F1_WS_WorkingSpace", 38, -52, { "WP_WS_C", "WP_WS_N" }),
	WP_WS_SW = wp("WP_WS_SW", "F1_WS_WorkingSpace", 18, -12, { "WP_AR_ADM", "WP_WS_C", "WP_WS_S" }),
	WP_KT_M = wp("WP_KT_M", "F1_KT_Kitchen", 58, -73, { "WP_KT_C", "WP_KT_E" }),
	WP_ER1_E = wp("WP_ER1_E", "F1_ER1_Logistics", 68, -4, { "WP_ER1_W", "WP_ER2_C" }),
	WP_EL_W = wp("WP_EL_W", "F1_EL_StudentExec", 58, 24, { "WP_EL_C" }),
	WP_LR_SE = wp("WP_LR_SE", "F1_LR_Lecturer", 142, 68, { "WP_LR_M", "WP_LR_S" }),
} :: { [string]: Types.WaypointNode }

function MapLayout.getFloorAtY(y: number): Types.FloorId
	if y < 17 then
		return "F1"
	elseif y < 35 then
		return "F2"
	elseif y < 53 then
		return "F3"
	else
		return "F4"
	end
end

function MapLayout.getRoomAtPosition(position: Vector3): (Types.FloorId, Types.RoomId?)
	local floor = MapLayout.getFloorAtY(position.Y)
	-- Prefer smaller interior rooms before outer courtyard bounding boxes
	local bestRoom: Types.RoomId? = nil
	local bestArea = math.huge
	for roomId, spec in pairs(MapLayout.Rooms) do
		if spec.floor == floor then
			local hx = spec.size.X * 0.5 + 0.8
			local hz = spec.size.Z * 0.5 + 0.8
			if
				math.abs(position.X - spec.center.X) <= hx
				and math.abs(position.Z - spec.center.Z) <= hz
			then
				local area = spec.size.X * spec.size.Z
				if area < bestArea then
					bestArea = area
					bestRoom = roomId
				end
			end
		end
	end
	return floor, bestRoom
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
	local bestId = "WP_WS_C"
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
		local cur = queue[head]
		head += 1
		if cur == goalId then
			local path: { string } = {}
			local cursor: string? = goalId
			while cursor do
				table.insert(path, 1, cursor)
				cursor = cameFrom[cursor]
			end
			return path
		end
		local node = MapLayout.Waypoints[cur]
		if node then
			for _, n in ipairs(node.neighbors) do
				if not visited[n] and MapLayout.Waypoints[n] then
					visited[n] = true
					cameFrom[n] = cur
					table.insert(queue, n)
				end
			end
		end
	end
	return {}
end

return MapLayout
