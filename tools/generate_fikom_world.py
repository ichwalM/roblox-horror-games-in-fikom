#!/usr/bin/env python3
"""
Deterministic 3D World, Lighting, Blueprint, and Interactive Preview Generator
for "MALAM DI GEDUNG FIKOM" (20-Player Cooperative Survival Horror, Roblox).

Generates:
  1. src/Workspace/FikomBuilding.rbxmx         (Static 4-floor 3D map, >750 BaseParts)
  2. src/Lighting/HorrorEffects.rbxmx          (LockdownAmbient post-processing effects)
  3. docs/map_blueprints/fikom_4floors_blueprint.png (Crisp 4-floor architectural blueprint)
  4. tools/preview/fikom_map_preview.html      (Interactive standalone HTML map & AI route viewer)
  5. src/Shared/MapLayout.luau (optional --emit-luau) kept in exact sync with geometry.

Uses only Python stdlib + matplotlib + Pillow. Zero external downloads / pip installs.
"""

from __future__ import annotations

import argparse
import base64
import html
import json
import math
import pathlib
import struct
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from typing import Any

import matplotlib

matplotlib.use("Agg")
import matplotlib.patches as patches
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

# ---------------------------------------------------------------------------
# Project Paths & Canonical Constants (Synced with src/Shared/Constants.luau)
# ---------------------------------------------------------------------------

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent

FLOOR_ORDER = ["B1", "F1", "F2", "F3"]

FLOOR_FOLDERS = {
    "B1": "Basement_B1",
    "F1": "Floor1_LobbyTUAuditorium",
    "F2": "Floor2_ClassesAndLabs",
    "F3": "Floor3_BroadcastingWing",
}

FLOOR_BASE_Y = {
    "B1": -18.0,
    "F1": 0.0,
    "F2": 18.0,
    "F3": 36.0,
}

FLOOR_CLEAR_HEIGHT = 16.0
SLAB_THICKNESS = 2.0
WALL_THICKNESS = 2.0
EXTERIOR_MIN_X = -118.0
EXTERIOR_MAX_X = 118.0
EXTERIOR_MIN_Z = -88.0
EXTERIOR_MAX_Z = 88.0

# Stairwell shaft cutouts (Xmin, Xmax, Zmin, Zmax)
STAIR_A_SHAFT = (-24.0, 4.0, -86.0, -60.0)   # Central-North stairwell (B1<->F1<->F2<->F3)
STAIR_B_SHAFT = (86.0, 116.0, 46.0, 86.0)    # East Emergency stairwell (B1<->F1<->F2<->F3)

# Roblox Enum.Material tokens
MAT = {
    "Plastic": 256,
    "SmoothPlastic": 272,
    "Neon": 288,
    "Wood": 512,
    "WoodPlanks": 528,
    "Marble": 784,
    "Slate": 800,
    "Concrete": 816,
    "Limestone": 820,
    "Brick": 848,
    "CorrodedMetal": 1040,
    "DiamondPlate": 1056,
    "Metal": 1088,
    "Fabric": 1312,
    "Plaster": 1328,
    "Carpet": 1344,
    "CeramicTiles": 1360,
    "Asphalt": 1376,
    "Glass": 1568,
}

# Roblox Enum.NormalId tokens (SurfaceGui.Face)
NORMAL_ID = {
    "Right": 0,
    "Top": 1,
    "Back": 2,
    "Left": 3,
    "Bottom": 4,
    "Front": 5,
}

# Roblox Enum.Font tokens
FONT = {
    "SourceSans": 3,
    "SourceSansBold": 4,
    "GothamBold": 19,
    "RobotoMono": 20,
    "Oswald": 21,
}

# Canonical RGB Palettes (Synced with src/Shared/AssetManifest.luau)
PALETTE = {
    "B1": {
        "floor": (68, 70, 66, "Concrete"),
        "wall": (82, 84, 78, "Concrete"),
        "ceiling": (60, 62, 58, "Concrete"),
        "trim": (110, 62, 44, "CorrodedMetal"),
        "panel": (58, 66, 70, "DiamondPlate"),
        "parking": (40, 42, 46, "Asphalt"),
        "musholla": (26, 78, 62, "Carpet"),
        "darkroom_wall": (56, 20, 22, "Brick"),
        "darkroom_red": (139, 0, 0, "Neon"),
        "light": (198, 224, 220),
    },
    "F1": {
        "floor": (214, 202, 178, "Marble"),
        "wall": (204, 194, 174, "Plaster"),
        "ceiling": (184, 178, 166, "Plaster"),
        "trim": (78, 48, 30, "Wood"),
        "glass": (168, 194, 196, "Glass"),
        "velvet": (98, 24, 32, "Fabric"),
        "tile": (168, 182, 178, "CeramicTiles"),
        "steel": (52, 58, 64, "Metal"),
        "light": (222, 232, 220),
    },
    "F2": {
        "floor": (178, 174, 162, "CeramicTiles"),
        "wall": (196, 188, 168, "Plaster"),
        "ceiling": (174, 170, 158, "Plaster"),
        "wall_aged": (148, 144, 126, "Limestone"),
        "chalk": (36, 68, 52, "Slate"),
        "lab_wall": (64, 74, 86, "Slate"),
        "mahogany": (68, 34, 26, "WoodPlanks"),
        "iron": (38, 40, 44, "Metal"),
        "light": (208, 226, 224),
    },
    "F3": {
        "floor": (42, 46, 52, "SmoothPlastic"),
        "wall": (58, 62, 68, "Concrete"),
        "ceiling": (38, 40, 46, "Concrete"),
        "chroma": (0, 177, 64, "SmoothPlastic"),
        "rig": (24, 26, 30, "Metal"),
        "acoustic": (36, 38, 44, "Fabric"),
        "radio_wood": (108, 70, 42, "Wood"),
        "on_air": (166, 28, 28, "Neon"),
        "light": (190, 220, 214),
    },
}

ROOM_SIGNS = {
    "B1_Archive": ("R.B1-01", "GUDANG ARSIP & SKRIPSI LAMA", "DILARANG MEMBAWA PULANG BERKAS 1998"),
    "B1_Darkroom": ("R.B1-02", "KAMAR GELAP FOTOGRAFI", "LAMPU MERAH AKTIF — JANGAN BUKA PINTU"),
    "B1_Electrical": ("R.B1-03", "RUANG GENSET & PANEL LISTRIK", "BAHAYA SENGATAN LISTRIK 380V"),
    "B1_CanteenMusholla": ("R.B1-04", "KANTIN & MUSHOLLA BASEMENT", "Area Istirahat Civitas Akademika"),
    "B1_ParkingShutter": ("EXT-B1", "PINTU KELUAR PARKIR (ROLLING DOOR)", "TERKUNCI SELAMA LOCKDOWN"),
    "F1_MainLobby": ("LOBI-01", "LOBI UTAMA GEDUNG FIKOM", "JAM MALAM AKTIF PUKUL 22:00 WIB"),
    "F1_TataUsaha": ("R.101", "RUANG TATA USAHA & AKADEMIK", "TUTUP — HANYA PETUGAS RESMI"),
    "F1_Auditorium": ("AUD-01", "AUDITORIUM FIKOM", "HARAP MATIKAN PONSEL & TENANG"),
    "F1_SecurityCCTV": ("SEC-01", "POS KEAMANAN & MONITOR CCTV", "PENGAWASAN 8 KANAL GEDUNG"),
    "F1_Corridor": ("KOR-F1", "KORIDOR UTAMA LANTAI 1", "Akses Tangga Tengah & Lantai 2"),
    "F1_Restroom": ("WC-F1", "TOILET UMUM LANTAI 1", "Pria / Wanita"),
    "F2_Classroom201": ("R.201", "RUANG KULIAH 201", "Pengantar Ilmu Komunikasi"),
    "F2_Classroom202": ("R.202", "RUANG KULIAH 202", "Teori & Filsafat Komunikasi"),
    "F2_Classroom203": ("R.203", "RUANG KULIAH 203", "Jurnalistik & Media Baru"),
    "F2_MultimediaLab": ("LAB-MM", "LABORATORIUM MULTIMEDIA & EDITING", "JANGAN CABUT KABEL RENDERING"),
    "F2_ThesisDefenseRoom": ("R.SIDANG", "RUANG SIDANG SKRIPSI", "SEDANG BERLANGSUNG — DILARANG BISING"),
    "F2_VoidBalcony": ("VOID-F2", "BALKON VOID LANTAI 2", "HATI-HATI PAGAR RENDAH"),
    "F3_TVGreenScreenStudio": ("STD-TV-01", "STUDIO TELEVISI & CHROMA KEY", "HARAP HENING — REKAMAN BERLANGSUNG"),
    "F3_MasterControlRoom": ("MCR-03", "MASTER CONTROL ROOM (MCR)", "KHUSUS TEKNISI PENYIARAN"),
    "F3_FikomFMRadio": ("FM-107.7", "STUDIO RADIO FIKOM FM", "ON AIR — JAGA KEBISINGAN"),
    "F3_EmergencyStair": ("TD-03", "TANGGA DARURAT TIMUR", "PINTU HARUS SELALU TERTUTUP"),
}

MADING_BOARDS = [
    ("MADING_01_JAM_MALAM", "F1", "F1_MainLobby", -16.0, 84.5, "Front", "LOCKDOWN 22:00 WIB"),
    ("MADING_02_LISTRIK_B1", "B1", "B1_Electrical", 18.0, -58.0, "Back", "PEMADAMAN & SEKRING B1"),
    ("MADING_03_SIDANG", "F1", "F1_TataUsaha", -78.0, 3.5, "Front", "SIDANG SKRIPSI TERTUTUP"),
    ("MADING_04_KAMAR_GELAP", "B1", "B1_Darkroom", -80.0, 3.5, "Front", "TATA TERTIB KAMAR GELAP"),
    ("MADING_05_FIKOM_FM", "F3", "F3_FikomFMRadio", 14.0, 3.5, "Front", "FIKOM FM 107.7 ON AIR"),
    ("MADING_06_MANEKIN", "F3", "F3_TVGreenScreenStudio", -30.0, 20.0, "Right", "PERINGATAN MANEKIN STUDIO"),
    ("MADING_07_CROWD_NOISE", "F2", "F2_Classroom201", -80.0, 3.5, "Front", "JAGA KETENANGAN KORIDOR"),
    ("MADING_08_CCTV_GUIDE", "F1", "F1_SecurityCCTV", 48.0, -40.0, "Right", "PANDUAN 8 KANAL CCTV"),
]

# Canonical 21 Rooms: (room_id, floor, display_name, x1, x2, z1, z2, palette_key, map_tint_hex)
ROOMS: list[tuple[str, str, str, float, float, float, float, str, str]] = [
    # B1 (5)
    ("B1_Archive", "B1", "Gudang Arsip", -116, -28, -86, -2, "Archive", "#4a3b33"),
    ("B1_Electrical", "B1", "Ruang Genset & MCB", -26, 44, -86, -2, "Electrical", "#34424a"),
    ("B1_Darkroom", "B1", "Kamar Gelap", -116, -44, 2, 86, "Darkroom", "#5a1d22"),
    ("B1_CanteenMusholla", "B1", "Kantin & Musholla", -42, 44, 2, 86, "Canteen", "#2b4d42"),
    ("B1_ParkingShutter", "B1", "Parkir & Pintu Keluar", 46, 116, -86, 86, "Parking", "#2f333a"),
    # F1 (6)
    ("F1_Auditorium", "F1", "Auditorium FIKOM", -116, -28, -86, -2, "Auditorium", "#5e222b"),
    ("F1_Corridor", "F1", "Koridor Utama F1", -26, 44, -86, -2, "Corridor", "#59544b"),
    ("F1_SecurityCCTV", "F1", "Pos Keamanan & CCTV", 46, 116, -86, -12, "Security", "#2e3f45"),
    ("F1_TataUsaha", "F1", "Tata Usaha", -116, -44, 2, 86, "TU", "#5c4a38"),
    ("F1_MainLobby", "F1", "Lobi Utama", -42, 44, 2, 86, "Lobby", "#6b6352"),
    ("F1_Restroom", "F1", "Toilet & Tangga Timur", 46, 116, -10, 86, "Restroom", "#445a5a"),
    # F2 (6)
    ("F2_MultimediaLab", "F2", "Lab Multimedia", -116, -28, -86, -2, "Lab", "#354557"),
    ("F2_VoidBalcony", "F2", "Balkon Void F2", -26, 44, -86, -2, "Balcony", "#45494e"),
    ("F2_ThesisDefenseRoom", "F2", "Ruang Sidang Skripsi", 46, 116, -86, -2, "Defense", "#4c2c24"),
    ("F2_Classroom201", "F2", "Kelas 201", -116, -46, 2, 86, "Class", "#4e564d"),
    ("F2_Classroom202", "F2", "Kelas 202", -44, 24, 2, 86, "Class", "#4e5a50"),
    ("F2_Classroom203", "F2", "Kelas 203", 26, 116, 2, 86, "Class", "#4b554a"),
    # F3 (4)
    ("F3_TVGreenScreenStudio", "F3", "Studio TV Chroma-Key", -116, -28, -86, 86, "TVStudio", "#156834"),
    ("F3_MasterControlRoom", "F3", "Master Control Room", -26, 54, -86, -2, "MCR", "#363c48"),
    ("F3_FikomFMRadio", "F3", "Studio FIKOM FM 107.7", -26, 54, 2, 86, "Radio", "#593e2e"),
    ("F3_EmergencyStair", "F3", "Sayap Tangga Darurat", 56, 116, -86, 86, "Emergency", "#4f2c2c"),
]

# 12 Thesis Tapes (EXACT match with src/Shared/LoreData.luau ThesisTapes)
THESIS_TAPES = [
    ("TAPE_01_ARSIP_1998", "B1", "B1_Archive", -88.0, -56.0),
    ("TAPE_02_KAMAR_GELAP", "B1", "B1_Darkroom", -92.0, 56.0),
    ("TAPE_03_MUSHOLLA_B1", "B1", "B1_CanteenMusholla", -14.0, 54.0),
    ("TAPE_04_TATA_USAHA", "F1", "F1_TataUsaha", -84.0, 48.0),
    ("TAPE_05_AUDITORIUM", "F1", "F1_Auditorium", -74.0, -68.0),
    ("TAPE_06_POS_CCTV", "F1", "F1_SecurityCCTV", 82.0, -54.0),
    ("TAPE_07_KELAS_202", "F2", "F2_Classroom202", -8.0, 58.0),
    ("TAPE_08_LAB_MULTIMEDIA", "F2", "F2_MultimediaLab", -78.0, -52.0),
    ("TAPE_09_RUANG_SIDANG", "F2", "F2_ThesisDefenseRoom", 84.0, -48.0),
    ("TAPE_10_STUDIO_TV", "F3", "F3_TVGreenScreenStudio", -72.0, 12.0),
    ("TAPE_11_MASTER_CONTROL", "F3", "F3_MasterControlRoom", 26.0, -46.0),
    ("TAPE_12_FIKOM_FM", "F3", "F3_FikomFMRadio", 12.0, 46.0),
]

# 3 Basement Master Breakers
BREAKERS = [
    ("BRK-01", "B1", "B1_Electrical", 18.0, -76.0),
    ("BRK-02", "B1", "B1_Electrical", 28.0, -76.0),
    ("BRK-03", "B1", "B1_Electrical", 38.0, -76.0),
]

# 8 Fuse Sockets across key utility rooms
FUSE_SOCKETS = [
    ("FSOCK-01", "B1", "B1_Electrical", -12.0, -28.0),
    ("FSOCK-02", "B1", "B1_Electrical", 0.0, -28.0),
    ("FSOCK-03", "B1", "B1_Electrical", 12.0, -28.0),
    ("FSOCK-04", "B1", "B1_Electrical", 24.0, -28.0),
    ("FSOCK-05", "B1", "B1_CanteenMusholla", 36.0, 22.0),
    ("FSOCK-06", "B1", "B1_CanteenMusholla", 36.0, 38.0),
    ("FSOCK-07", "F3", "F3_MasterControlRoom", 46.0, -64.0),
    ("FSOCK-08", "F3", "F3_MasterControlRoom", 46.0, -48.0),
]

# 10 Fuse Item Spawns (2 spares for 20-player reliability)
FUSE_ITEMS = [
    ("FUSE-01", "B1", "B1_Archive", -52.0, -28.0),
    ("FUSE-02", "B1", "B1_Darkroom", -64.0, 26.0),
    ("FUSE-03", "B1", "B1_CanteenMusholla", -28.0, 26.0),
    ("FUSE-04", "F1", "F1_TataUsaha", -68.0, 26.0),
    ("FUSE-05", "F1", "F1_Auditorium", -52.0, -26.0),
    ("FUSE-06", "F1", "F1_Restroom", 62.0, 22.0),
    ("FUSE-07", "F2", "F2_Classroom201", -94.0, 44.0),
    ("FUSE-08", "F2", "F2_Classroom203", 58.0, 42.0),
    ("FUSE-09", "F2", "F2_MultimediaLab", -48.0, -34.0),
    ("FUSE-10", "F3", "F3_TVGreenScreenStudio", -56.0, -56.0),
]

# 28 Hiding Lockers (7 per floor)
LOCKERS = [
    # B1 (7)
    ("LOCK-B1-01", "B1", "B1_Archive", -110.0, -70.0, 90),
    ("LOCK-B1-02", "B1", "B1_Archive", -110.0, -58.0, 90),
    ("LOCK-B1-03", "B1", "B1_Archive", -34.0, -68.0, -90),
    ("LOCK-B1-04", "B1", "B1_Darkroom", -110.0, 26.0, 90),
    ("LOCK-B1-05", "B1", "B1_Darkroom", -110.0, 74.0, 90),
    ("LOCK-B1-06", "B1", "B1_Electrical", 38.0, -40.0, -90),
    ("LOCK-B1-07", "B1", "B1_CanteenMusholla", 38.0, 72.0, -90),
    # F1 (7)
    ("LOCK-F1-01", "F1", "F1_MainLobby", -36.0, 74.0, 90),
    ("LOCK-F1-02", "F1", "F1_MainLobby", 38.0, 74.0, -90),
    ("LOCK-F1-03", "F1", "F1_TataUsaha", -110.0, 32.0, 90),
    ("LOCK-F1-04", "F1", "F1_TataUsaha", -110.0, 64.0, 90),
    ("LOCK-F1-05", "F1", "F1_Auditorium", -110.0, -24.0, 90),
    ("LOCK-F1-06", "F1", "F1_SecurityCCTV", 110.0, -34.0, -90),
    ("LOCK-F1-07", "F1", "F1_Restroom", 52.0, 68.0, 90),
    # F2 (7)
    ("LOCK-F2-01", "F2", "F2_Classroom201", -110.0, 68.0, 90),
    ("LOCK-F2-02", "F2", "F2_Classroom202", -38.0, 74.0, 90),
    ("LOCK-F2-03", "F2", "F2_Classroom203", 32.0, 74.0, 90),
    ("LOCK-F2-04", "F2", "F2_MultimediaLab", -110.0, -70.0, 90),
    ("LOCK-F2-05", "F2", "F2_MultimediaLab", -110.0, -24.0, 90),
    ("LOCK-F2-06", "F2", "F2_ThesisDefenseRoom", 110.0, -70.0, -90),
    ("LOCK-F2-07", "F2", "F2_VoidBalcony", 38.0, -70.0, -90),
    # F3 (7)
    ("LOCK-F3-01", "F3", "F3_TVGreenScreenStudio", -110.0, -68.0, 90),
    ("LOCK-F3-02", "F3", "F3_TVGreenScreenStudio", -110.0, 0.0, 90),
    ("LOCK-F3-03", "F3", "F3_TVGreenScreenStudio", -110.0, 68.0, 90),
    ("LOCK-F3-04", "F3", "F3_MasterControlRoom", 48.0, -18.0, -90),
    ("LOCK-F3-05", "F3", "F3_FikomFMRadio", -20.0, 68.0, 90),
    ("LOCK-F3-06", "F3", "F3_FikomFMRadio", 48.0, 68.0, -90),
    ("LOCK-F3-07", "F3", "F3_EmergencyStair", 62.0, -70.0, 90),
]

# 12 Under-Desk Hiding Spots
UNDER_DESKS = [
    ("DESK-B1-01", "B1", "B1_Archive", -70.0, -20.0),
    ("DESK-B1-02", "B1", "B1_CanteenMusholla", 8.0, 44.0),
    ("DESK-F1-01", "F1", "F1_TataUsaha", -76.0, 64.0),
    ("DESK-F1-02", "F1", "F1_SecurityCCTV", 82.0, -34.0),
    ("DESK-F1-03", "F1", "F1_MainLobby", -16.0, 18.0),
    ("DESK-F2-01", "F2", "F2_Classroom201", -80.0, 28.0),
    ("DESK-F2-02", "F2", "F2_Classroom201", -80.0, 56.0),
    ("DESK-F2-03", "F2", "F2_Classroom202", -10.0, 30.0),
    ("DESK-F2-04", "F2", "F2_Classroom203", 58.0, 28.0),
    ("DESK-F2-05", "F2", "F2_MultimediaLab", -72.0, -24.0),
    ("DESK-F2-06", "F2", "F2_ThesisDefenseRoom", 82.0, -24.0),
    ("DESK-F3-01", "F3", "F3_MasterControlRoom", 18.0, -24.0),
]

# 8 CCTV Cameras + 1 Terminal in F1_SecurityCCTV
CCTV_CAMERAS = [
    ("CAM-01", "B1", "B1_Archive", -34.0, -80.0, -86.0, -30.0),
    ("CAM-02", "B1", "B1_Electrical", 40.0, -10.0, 0.0, -68.0),
    ("CAM-03", "F1", "F1_MainLobby", 38.0, 10.0, -20.0, 54.0),
    ("CAM-04", "F1", "F1_Auditorium", -34.0, -10.0, -90.0, -62.0),
    ("CAM-05", "F2", "F2_Classroom202", 20.0, 10.0, -20.0, 48.0),
    ("CAM-06", "F2", "F2_ThesisDefenseRoom", 52.0, -78.0, 88.0, -32.0),
    ("CAM-07", "F3", "F3_TVGreenScreenStudio", -34.0, -78.0, -82.0, 28.0),
    ("CAM-08", "F3", "F3_FikomFMRadio", 48.0, 10.0, 4.0, 52.0),
]

# 2 Exit Shutters in B1_ParkingShutter
EXIT_SHUTTERS = [
    ("EXIT-01", "B1", "B1_ParkingShutter", 78.0, -86.5, 22.0, 12.0, 0),
    ("EXIT-02", "B1", "B1_ParkingShutter", 116.5, -24.0, 22.0, 12.0, 90),
]

# 20 Non-overlapping lobby SpawnLocations inside F1_MainLobby (4 x 5 grid)
SPAWN_POSITIONS: list[tuple[float, float, float]] = []
for row in range(4):
    for col in range(5):
        sx = -18.0 + col * 9.0
        sz = 34.0 + row * 9.0
        SPAWN_POSITIONS.append((sx, 0.5, sz))

# 24 Interior Doors: (id, floor, room, x, z, width, rot_y)
DOORS = [
    # B1 (6)
    ("DOOR-B1-01", "B1", "B1_Archive", -27.0, -32.0, 12.0, 90),
    ("DOOR-B1-02", "B1", "B1_Archive", -74.0, 0.0, 12.0, 0),
    ("DOOR-B1-03", "B1", "B1_Darkroom", -43.0, 44.0, 12.0, 90),
    ("DOOR-B1-04", "B1", "B1_Electrical", 10.0, 0.0, 12.0, 0),
    ("DOOR-B1-05", "B1", "B1_ParkingShutter", 45.0, -36.0, 12.0, 90),
    ("DOOR-B1-06", "B1", "B1_ParkingShutter", 45.0, 44.0, 12.0, 90),
    # F1 (6)
    ("DOOR-F1-01", "F1", "F1_Auditorium", -27.0, -32.0, 12.0, 90),
    ("DOOR-F1-02", "F1", "F1_TataUsaha", -43.0, 44.0, 12.0, 90),
    ("DOOR-F1-03", "F1", "F1_MainLobby", 10.0, 0.0, 12.0, 0),
    ("DOOR-F1-04", "F1", "F1_SecurityCCTV", 45.0, -44.0, 12.0, 90),
    ("DOOR-F1-05", "F1", "F1_Restroom", 45.0, 36.0, 12.0, 90),
    ("DOOR-F1-06", "F1", "F1_Restroom", 82.0, -11.0, 12.0, 0),
    # F2 (7)
    ("DOOR-F2-01", "F2", "F2_MultimediaLab", -27.0, -32.0, 12.0, 90),
    ("DOOR-F2-02", "F2", "F2_ThesisDefenseRoom", 45.0, -32.0, 12.0, 90),
    ("DOOR-F2-03", "F2", "F2_Classroom201", -80.0, 0.0, 12.0, 0),
    ("DOOR-F2-04", "F2", "F2_Classroom202", -10.0, 0.0, 12.0, 0),
    ("DOOR-F2-05", "F2", "F2_Classroom203", 68.0, 0.0, 12.0, 0),
    ("DOOR-F2-06", "F2", "F2_Classroom202", -45.0, 44.0, 12.0, 90),
    ("DOOR-F2-07", "F2", "F2_Classroom203", 25.0, 44.0, 12.0, 90),
    # F3 (5)
    ("DOOR-F3-01", "F3", "F3_TVGreenScreenStudio", -27.0, -32.0, 12.0, 90),
    ("DOOR-F3-02", "F3", "F3_TVGreenScreenStudio", -27.0, 44.0, 12.0, 90),
    ("DOOR-F3-03", "F3", "F3_FikomFMRadio", 14.0, 0.0, 12.0, 0),
    ("DOOR-F3-04", "F3", "F3_EmergencyStair", 55.0, -36.0, 12.0, 90),
    ("DOOR-F3-05", "F3", "F3_EmergencyStair", 55.0, 44.0, 12.0, 90),
]

# Waypoint graph: 56 nodes across all 4 floors + Stairwell A & B transitions
WAYPOINTS: list[tuple[str, str, str, float, float, float, list[str]]] = [
    # B1 (14 nodes)
    ("WP_B1_ARC_N", "B1", "B1_Archive", -74, -15, -62, ["WP_B1_ARC_C"]),
    ("WP_B1_ARC_C", "B1", "B1_Archive", -74, -15, -32, ["WP_B1_ARC_N", "WP_B1_ARC_E", "WP_B1_DRK_N"]),
    ("WP_B1_ARC_E", "B1", "B1_Archive", -40, -15, -32, ["WP_B1_ARC_C", "WP_B1_ELC_W"]),
    ("WP_B1_ELC_W", "B1", "B1_Electrical", -10, -15, -32, ["WP_B1_ARC_E", "WP_B1_STAIR_A", "WP_B1_ELC_C"]),
    ("WP_B1_STAIR_A", "B1", "B1_Electrical", -10, -15, -56, ["WP_B1_ELC_W", "WP_F1_STAIR_A"]),
    ("WP_B1_ELC_C", "B1", "B1_Electrical", 10, -15, -32, ["WP_B1_ELC_W", "WP_B1_ELC_E", "WP_B1_CAN_C"]),
    ("WP_B1_ELC_E", "B1", "B1_Electrical", 34, -15, -36, ["WP_B1_ELC_C", "WP_B1_PRK_N"]),
    ("WP_B1_DRK_N", "B1", "B1_Darkroom", -74, -15, 22, ["WP_B1_ARC_C", "WP_B1_DRK_S"]),
    ("WP_B1_DRK_S", "B1", "B1_Darkroom", -74, -15, 44, ["WP_B1_DRK_N", "WP_B1_CAN_W"]),
    ("WP_B1_CAN_W", "B1", "B1_CanteenMusholla", -28, -15, 44, ["WP_B1_DRK_S", "WP_B1_CAN_C"]),
    ("WP_B1_CAN_C", "B1", "B1_CanteenMusholla", 10, -15, 44, ["WP_B1_CAN_W", "WP_B1_ELC_C", "WP_B1_PRK_S"]),
    ("WP_B1_PRK_N", "B1", "B1_ParkingShutter", 74, -15, -36, ["WP_B1_ELC_E", "WP_B1_PRK_EXIT", "WP_B1_PRK_S"]),
    ("WP_B1_PRK_EXIT", "B1", "B1_ParkingShutter", 78, -15, -70, ["WP_B1_PRK_N"]),
    ("WP_B1_PRK_S", "B1", "B1_ParkingShutter", 74, -15, 42, ["WP_B1_CAN_C", "WP_B1_PRK_N", "WP_B1_STAIR_B"]),
    ("WP_B1_STAIR_B", "B1", "B1_ParkingShutter", 96, -15, 44, ["WP_B1_PRK_S", "WP_F1_STAIR_B"]),
    # F1 (15 nodes)
    ("WP_F1_AUD_N", "F1", "F1_Auditorium", -74, 3, -64, ["WP_F1_AUD_C"]),
    ("WP_F1_AUD_C", "F1", "F1_Auditorium", -74, 3, -32, ["WP_F1_AUD_N", "WP_F1_AUD_E"]),
    ("WP_F1_AUD_E", "F1", "F1_Auditorium", -40, 3, -32, ["WP_F1_AUD_C", "WP_F1_COR_W"]),
    ("WP_F1_COR_W", "F1", "F1_Corridor", -10, 3, -32, ["WP_F1_AUD_E", "WP_F1_STAIR_A", "WP_F1_COR_C"]),
    ("WP_F1_STAIR_A", "F1", "F1_Corridor", -10, 3, -56, ["WP_F1_COR_W", "WP_B1_STAIR_A", "WP_F2_STAIR_A"]),
    ("WP_F1_COR_C", "F1", "F1_Corridor", 10, 3, -32, ["WP_F1_COR_W", "WP_F1_COR_E", "WP_F1_LOB_N"]),
    ("WP_F1_COR_E", "F1", "F1_Corridor", 34, 3, -44, ["WP_F1_COR_C", "WP_F1_SEC_C"]),
    ("WP_F1_SEC_C", "F1", "F1_SecurityCCTV", 78, 3, -44, ["WP_F1_COR_E", "WP_F1_RST_N"]),
    ("WP_F1_TU_C", "F1", "F1_TataUsaha", -74, 3, 44, ["WP_F1_TU_E"]),
    ("WP_F1_TU_E", "F1", "F1_TataUsaha", -56, 3, 44, ["WP_F1_TU_C", "WP_F1_LOB_W"]),
    ("WP_F1_LOB_N", "F1", "F1_MainLobby", 10, 3, 18, ["WP_F1_COR_C", "WP_F1_LOB_C"]),
    ("WP_F1_LOB_W", "F1", "F1_MainLobby", -26, 3, 44, ["WP_F1_TU_E", "WP_F1_LOB_C"]),
    ("WP_F1_LOB_C", "F1", "F1_MainLobby", 10, 3, 44, ["WP_F1_LOB_N", "WP_F1_LOB_W", "WP_F1_RST_W"]),
    ("WP_F1_RST_N", "F1", "F1_Restroom", 78, 3, 14, ["WP_F1_SEC_C", "WP_F1_RST_W"]),
    ("WP_F1_RST_W", "F1", "F1_Restroom", 68, 3, 36, ["WP_F1_LOB_C", "WP_F1_RST_N", "WP_F1_STAIR_B"]),
    ("WP_F1_STAIR_B", "F1", "F1_Restroom", 96, 3, 44, ["WP_F1_RST_W", "WP_B1_STAIR_B", "WP_F2_STAIR_B"]),
    # F2 (14 nodes)
    ("WP_F2_LAB_N", "F2", "F2_MultimediaLab", -74, 21, -60, ["WP_F2_LAB_C"]),
    ("WP_F2_LAB_C", "F2", "F2_MultimediaLab", -74, 21, -32, ["WP_F2_LAB_N", "WP_F2_BAL_W", "WP_F2_C201_C"]),
    ("WP_F2_BAL_W", "F2", "F2_VoidBalcony", -10, 21, -32, ["WP_F2_LAB_C", "WP_F2_STAIR_A", "WP_F2_BAL_C"]),
    ("WP_F2_STAIR_A", "F2", "F2_VoidBalcony", -10, 21, -56, ["WP_F2_BAL_W", "WP_F1_STAIR_A", "WP_F3_STAIR_A"]),
    ("WP_F2_BAL_C", "F2", "F2_VoidBalcony", 10, 21, -32, ["WP_F2_BAL_W", "WP_F2_BAL_E", "WP_F2_C202_N"]),
    ("WP_F2_BAL_E", "F2", "F2_VoidBalcony", 34, 21, -32, ["WP_F2_BAL_C", "WP_F2_DEF_C"]),
    ("WP_F2_DEF_C", "F2", "F2_ThesisDefenseRoom", 78, 21, -32, ["WP_F2_BAL_E", "WP_F2_C203_C"]),
    ("WP_F2_C201_C", "F2", "F2_Classroom201", -80, 21, 44, ["WP_F2_LAB_C", "WP_F2_C202_C"]),
    ("WP_F2_C202_N", "F2", "F2_Classroom202", -10, 21, 18, ["WP_F2_BAL_C", "WP_F2_C202_C"]),
    ("WP_F2_C202_C", "F2", "F2_Classroom202", -10, 21, 44, ["WP_F2_C201_C", "WP_F2_C202_N", "WP_F2_C203_C"]),
    ("WP_F2_C203_C", "F2", "F2_Classroom203", 68, 21, 40, ["WP_F2_C202_C", "WP_F2_DEF_C", "WP_F2_STAIR_B"]),
    ("WP_F2_STAIR_B", "F2", "F2_Classroom203", 96, 21, 44, ["WP_F2_C203_C", "WP_F1_STAIR_B", "WP_F3_STAIR_B"]),
    # F3 (13 nodes)
    ("WP_F3_TV_N", "F3", "F3_TVGreenScreenStudio", -74, 39, -56, ["WP_F3_TV_C"]),
    ("WP_F3_TV_C", "F3", "F3_TVGreenScreenStudio", -74, 39, -10, ["WP_F3_TV_N", "WP_F3_TV_S", "WP_F3_MCR_W"]),
    ("WP_F3_TV_S", "F3", "F3_TVGreenScreenStudio", -74, 39, 44, ["WP_F3_TV_C", "WP_F3_FM_W"]),
    ("WP_F3_MCR_W", "F3", "F3_MasterControlRoom", -10, 39, -32, ["WP_F3_TV_C", "WP_F3_STAIR_A", "WP_F3_MCR_C"]),
    ("WP_F3_STAIR_A", "F3", "F3_MasterControlRoom", -10, 39, -56, ["WP_F3_MCR_W", "WP_F2_STAIR_A"]),
    ("WP_F3_MCR_C", "F3", "F3_MasterControlRoom", 20, 39, -36, ["WP_F3_MCR_W", "WP_F3_FM_N", "WP_F3_EMG_N"]),
    ("WP_F3_FM_W", "F3", "F3_FikomFMRadio", -10, 39, 44, ["WP_F3_TV_S", "WP_F3_FM_C"]),
    ("WP_F3_FM_N", "F3", "F3_FikomFMRadio", 14, 39, 18, ["WP_F3_MCR_C", "WP_F3_FM_C"]),
    ("WP_F3_FM_C", "F3", "F3_FikomFMRadio", 14, 39, 44, ["WP_F3_FM_W", "WP_F3_FM_N", "WP_F3_EMG_S"]),
    ("WP_F3_EMG_N", "F3", "F3_EmergencyStair", 78, 39, -36, ["WP_F3_MCR_C", "WP_F3_EMG_S"]),
    ("WP_F3_EMG_S", "F3", "F3_EmergencyStair", 78, 39, 40, ["WP_F3_EMG_N", "WP_F3_FM_C", "WP_F3_STAIR_B"]),
    ("WP_F3_STAIR_B", "F3", "F3_EmergencyStair", 96, 39, 44, ["WP_F3_EMG_S", "WP_F2_STAIR_B"]),
]

# Safe zones (Lobby + Extraction)
SAFE_ZONES = [
    ("SAFE_LOBBY", "F1", "F1_MainLobby", "Lobby", 0.0, 48.0, 56.0, 46.0),
    ("SAFE_EXTRACTION", "B1", "B1_ParkingShutter", "Extraction", 84.0, -56.0, 48.0, 44.0),
]

# ---------------------------------------------------------------------------
# Roblox XML (.rbxmx) Encoding Helpers
# ---------------------------------------------------------------------------


def encode_attributes(attrs: dict[str, Any]) -> str:
    """Encode Roblox BinaryString AttributesSerialize format."""
    if not attrs:
        return ""
    buf = bytearray()
    items = sorted(attrs.items(), key=lambda kv: kv[0])
    buf.extend(struct.pack("<I", len(items)))
    for key, val in items:
        kb = key.encode("utf-8")
        buf.extend(struct.pack("<I", len(kb)))
        buf.extend(kb)
        if isinstance(val, bool):
            buf.append(0x03)
            buf.append(1 if val else 0)
        elif isinstance(val, (int, float)):
            buf.append(0x06)
            buf.extend(struct.pack("<d", float(val)))
        elif isinstance(val, str):
            vb = val.encode("utf-8")
            buf.append(0x02)
            buf.extend(struct.pack("<I", len(vb)))
            buf.extend(vb)
        else:
            raise TypeError(f"Unsupported attribute type for {key}: {type(val)}")
    return base64.b64encode(bytes(buf)).decode("ascii")


def encode_tags(tags: list[str]) -> str:
    if not tags:
        return ""
    raw = b"\x00".join(t.encode("utf-8") for t in tags)
    return base64.b64encode(raw).decode("ascii")


def rot_y_matrix(deg: float) -> tuple[float, ...]:
    rad = math.radians(deg)
    c = math.cos(rad)
    s = math.sin(rad)
    return (c, 0.0, s, 0.0, 1.0, 0.0, -s, 0.0, c)


def rot_x_matrix(deg: float) -> tuple[float, ...]:
    rad = math.radians(deg)
    c = math.cos(rad)
    s = math.sin(rad)
    return (1.0, 0.0, 0.0, 0.0, c, -s, 0.0, s, c)


def look_at_matrix(px: float, py: float, pz: float, tx: float, ty: float, tz: float) -> tuple[float, ...]:
    fx, fy, fz = tx - px, ty - py, tz - pz
    fl = math.sqrt(fx * fx + fy * fy + fz * fz) or 1.0
    fx, fy, fz = fx / fl, fy / fl, fz / fl
    # Back = -forward
    bx, by, bz = -fx, -fy, -fz
    # Right = up x back (up = 0,1,0)
    rx, ry, rz = bz, 0.0, -bx
    rl = math.sqrt(rx * rx + rz * rz)
    if rl < 1e-4:
        rx, ry, rz = 1.0, 0.0, 0.0
    else:
        rx, rz = rx / rl, rz / rl
    # Up = back x right
    ux = by * rz - bz * ry
    uy = bz * rx - bx * rz
    uz = bx * ry - by * rx
    return (rx, ux, bx, ry, uy, by, rz, uz, bz)


@dataclass
class RefCounter:
    value: int = 0

    def next(self) -> str:
        self.value += 1
        return f"RBX{self.value:06d}"


@dataclass
class WorldStats:
    parts_per_floor: dict[str, int] = field(default_factory=lambda: {f: 0 for f in FLOOR_ORDER})
    tag_counts: dict[str, int] = field(default_factory=dict)
    surface_guis: int = 0
    lights: int = 0

    def record_part(self, floor: str, tags: list[str] | None = None):
        self.parts_per_floor[floor] = self.parts_per_floor.get(floor, 0) + 1
        if tags:
            for t in tags:
                self.tag_counts[t] = self.tag_counts.get(t, 0) + 1


def add_prop_string(props: ET.Element, name: str, val: str) -> None:
    el = ET.SubElement(props, "string", {"name": name})
    el.text = val


def add_prop_bool(props: ET.Element, name: str, val: bool) -> None:
    el = ET.SubElement(props, "bool", {"name": name})
    el.text = "true" if val else "false"


def add_prop_float(props: ET.Element, name: str, val: float) -> None:
    el = ET.SubElement(props, "float", {"name": name})
    el.text = f"{val:.4f}"


def add_prop_int(props: ET.Element, name: str, val: int) -> None:
    el = ET.SubElement(props, "int", {"name": name})
    el.text = str(val)


def add_prop_token(props: ET.Element, name: str, val: int) -> None:
    el = ET.SubElement(props, "token", {"name": name})
    el.text = str(val)


def add_prop_vector3(props: ET.Element, name: str, x: float, y: float, z: float) -> None:
    v = ET.SubElement(props, "Vector3", {"name": name})
    ET.SubElement(v, "X").text = f"{x:.3f}"
    ET.SubElement(v, "Y").text = f"{y:.3f}"
    ET.SubElement(v, "Z").text = f"{z:.3f}"


def add_prop_color3(props: ET.Element, name: str, r: int, g: int, b: int) -> None:
    c = ET.SubElement(props, "Color3", {"name": name})
    ET.SubElement(c, "R").text = f"{r / 255.0:.4f}"
    ET.SubElement(c, "G").text = f"{g / 255.0:.4f}"
    ET.SubElement(c, "B").text = f"{b / 255.0:.4f}"


def add_prop_color3_float(props: ET.Element, name: str, r: float, g: float, b: float) -> None:
    c = ET.SubElement(props, "Color3", {"name": name})
    ET.SubElement(c, "R").text = f"{r:.4f}"
    ET.SubElement(c, "G").text = f"{g:.4f}"
    ET.SubElement(c, "B").text = f"{b:.4f}"


def add_prop_cframe(
    props: ET.Element, name: str, x: float, y: float, z: float, rot: tuple[float, ...] | None = None
) -> None:
    cf = ET.SubElement(props, "CoordinateFrame", {"name": name})
    ET.SubElement(cf, "X").text = f"{x:.3f}"
    ET.SubElement(cf, "Y").text = f"{y:.3f}"
    ET.SubElement(cf, "Z").text = f"{z:.3f}"
    r = rot or (1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0)
    labels = ("R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")
    for lbl, val in zip(labels, r):
        ET.SubElement(cf, lbl).text = f"{val:.4f}"


def make_folder(parent: ET.Element, refs: RefCounter, name: str) -> ET.Element:
    item = ET.SubElement(parent, "Item", {"class": "Folder", "referent": refs.next()})
    props = ET.SubElement(item, "Properties")
    add_prop_string(props, "Name", name)
    return item


def make_part(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    floor: str,
    name: str,
    pos: tuple[float, float, float],
    size: tuple[float, float, float],
    rgb: tuple[int, int, int],
    material: str = "Concrete",
    *,
    class_name: str = "Part",
    rot: tuple[float, ...] | None = None,
    can_collide: bool = True,
    cast_shadow: bool = True,
    transparency: float = 0.0,
    reflectance: float = 0.0,
    tags: list[str] | None = None,
    attrs: dict[str, Any] | None = None,
) -> ET.Element:
    item = ET.SubElement(parent, "Item", {"class": class_name, "referent": refs.next()})
    props = ET.SubElement(item, "Properties")
    add_prop_string(props, "Name", name)
    add_prop_bool(props, "Anchored", True)
    add_prop_bool(props, "CanCollide", can_collide)
    add_prop_bool(props, "CanQuery", can_collide or bool(tags))
    add_prop_bool(props, "CastShadow", cast_shadow)
    add_prop_cframe(props, "CFrame", pos[0], pos[1], pos[2], rot)
    add_prop_vector3(props, "size", size[0], size[1], size[2])
    add_prop_token(props, "Material", MAT.get(material, MAT["Concrete"]))
    add_prop_float(props, "Transparency", transparency)
    add_prop_float(props, "Reflectance", reflectance)
    add_prop_token(props, "TopSurface", 0)
    add_prop_token(props, "BottomSurface", 0)
    # Roblox Color3uint8 packs 0xFFRRGGBB
    r, g, b = rgb
    packed = (0xFF << 24) | (max(0, min(255, r)) << 16) | (max(0, min(255, g)) << 8) | max(0, min(255, b))
    c8 = ET.SubElement(props, "Color3uint8", {"name": "Color3uint8"})
    c8.text = str(packed)
    if class_name == "SpawnLocation":
        add_prop_bool(props, "Neutral", True)
        add_prop_int(props, "Duration", 0)
        add_prop_bool(props, "Enabled", True)
    if tags:
        bs = ET.SubElement(props, "BinaryString", {"name": "Tags"})
        bs.text = encode_tags(tags)
    # Note: Attributes are bound deterministically at runtime by PropBinder.luau
    # so Roblox Studio never encounters hand-rolled binary AttributesSerialize blobs.
    stats.record_part(floor, tags)
    return item


def add_surface_sign(
    part_item: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    face: str,
    title_text: str,
    subtitle_text: str = "",
    bg_rgb: tuple[int, int, int] = (18, 22, 26),
    fg_rgb: tuple[int, int, int] = (234, 228, 214),
    accent_rgb: tuple[int, int, int] = (235, 142, 42),
) -> None:
    sg = ET.SubElement(part_item, "Item", {"class": "SurfaceGui", "referent": refs.next()})
    sg_props = ET.SubElement(sg, "Properties")
    add_prop_string(sg_props, "Name", "SignGui")
    add_prop_bool(sg_props, "Active", False)
    add_prop_bool(sg_props, "AlwaysOnTop", False)
    add_prop_token(sg_props, "Face", NORMAL_ID.get(face, NORMAL_ID["Front"]))
    add_prop_float(sg_props, "LightInfluence", 0.35)
    add_prop_float(sg_props, "MaxDistance", 90.0)
    # Main title label
    lbl = ET.SubElement(sg, "Item", {"class": "TextLabel", "referent": refs.next()})
    lp = ET.SubElement(lbl, "Properties")
    add_prop_string(lp, "Name", "TitleLabel")
    add_prop_string(lp, "Text", title_text)
    add_prop_bool(lp, "TextScaled", True)
    add_prop_bool(lp, "TextWrapped", True)
    add_prop_token(lp, "Font", FONT["GothamBold"])
    add_prop_color3(lp, "BackgroundColor3", *bg_rgb)
    add_prop_float(lp, "BackgroundTransparency", 0.05)
    add_prop_color3(lp, "TextColor3", *fg_rgb)
    sz = ET.SubElement(lp, "UDim2", {"name": "Size"})
    ET.SubElement(sz, "XS").text = "1"
    ET.SubElement(sz, "XO").text = "0"
    ET.SubElement(sz, "YS").text = "0.62" if subtitle_text else "1"
    ET.SubElement(sz, "YO").text = "0"
    if subtitle_text:
        sub = ET.SubElement(sg, "Item", {"class": "TextLabel", "referent": refs.next()})
        sp = ET.SubElement(sub, "Properties")
        add_prop_string(sp, "Name", "SubtitleLabel")
        add_prop_string(sp, "Text", subtitle_text)
        add_prop_bool(sp, "TextScaled", True)
        add_prop_bool(sp, "TextWrapped", True)
        add_prop_token(sp, "Font", FONT["RobotoMono"])
        add_prop_color3(sp, "BackgroundColor3", *bg_rgb)
        add_prop_float(sp, "BackgroundTransparency", 0.05)
        add_prop_color3(sp, "TextColor3", *accent_rgb)
        spos = ET.SubElement(sp, "UDim2", {"name": "Position"})
        ET.SubElement(spos, "XS").text = "0"
        ET.SubElement(spos, "XO").text = "0"
        ET.SubElement(spos, "YS").text = "0.62"
        ET.SubElement(spos, "YO").text = "0"
        ssz = ET.SubElement(sp, "UDim2", {"name": "Size"})
        ET.SubElement(ssz, "XS").text = "1"
        ET.SubElement(ssz, "XO").text = "0"
        ET.SubElement(ssz, "YS").text = "0.38"
        ET.SubElement(ssz, "YO").text = "0"
    stats.surface_guis += 1


def add_point_light(
    part_item: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    rgb: tuple[int, int, int],
    brightness: float,
    rng: float,
) -> None:
    lt = ET.SubElement(part_item, "Item", {"class": "PointLight", "referent": refs.next()})
    lp = ET.SubElement(lt, "Properties")
    add_prop_string(lp, "Name", "FixtureLight")
    add_prop_color3(lp, "Color", *rgb)
    add_prop_float(lp, "Brightness", brightness)
    add_prop_float(lp, "Range", rng)
    add_prop_bool(lp, "Shadows", True)
    add_prop_bool(lp, "Enabled", True)
    stats.lights += 1


def add_spot_light(
    part_item: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    rgb: tuple[int, int, int],
    brightness: float,
    rng: float,
    angle: float = 70.0,
    face: str = "Bottom",
) -> None:
    lt = ET.SubElement(part_item, "Item", {"class": "SpotLight", "referent": refs.next()})
    lp = ET.SubElement(lt, "Properties")
    add_prop_string(lp, "Name", "FixtureSpot")
    add_prop_color3(lp, "Color", *rgb)
    add_prop_float(lp, "Brightness", brightness)
    add_prop_float(lp, "Range", rng)
    add_prop_float(lp, "Angle", angle)
    add_prop_token(lp, "Face", NORMAL_ID.get(face, NORMAL_ID["Bottom"]))
    add_prop_bool(lp, "Shadows", True)
    add_prop_bool(lp, "Enabled", True)
    stats.lights += 1


# ---------------------------------------------------------------------------
# Slab / Wall Segmentation (Cuts real stairwell openings!)
# ---------------------------------------------------------------------------


def subtract_rects(
    base: tuple[float, float, float, float], holes: list[tuple[float, float, float, float]]
) -> list[tuple[float, float, float, float]]:
    """Return disjoint rectangles covering `base` minus all `holes`."""
    rects = [base]
    for hx1, hx2, hz1, hz2 in holes:
        next_rects: list[tuple[float, float, float, float]] = []
        for x1, x2, z1, z2 in rects:
            if hx2 <= x1 or hx1 >= x2 or hz2 <= z1 or hz1 >= z2:
                next_rects.append((x1, x2, z1, z2))
                continue
            if hx1 > x1:
                next_rects.append((x1, hx1, z1, z2))
            if hx2 < x2:
                next_rects.append((hx2, x2, z1, z2))
            ix1, ix2 = max(x1, hx1), min(x2, hx2)
            if hz1 > z1:
                next_rects.append((ix1, ix2, z1, hz1))
            if hz2 < z2:
                next_rects.append((ix1, ix2, hz2, z2))
        rects = next_rects
    return [(x1, x2, z1, z2) for (x1, x2, z1, z2) in rects if x2 - x1 > 0.5 and z2 - z1 > 0.5]


def add_wall_with_door(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    floor: str,
    name_prefix: str,
    axis: str,  # "X" (horizontal wall running along X at fixed Z) or "Z" (along Z at fixed X)
    fixed: float,
    start: float,
    end: float,
    y_floor: float,
    rgb: tuple[int, int, int],
    material: str,
    door_centers: list[float],
    door_w: float = 12.0,
    door_h: float = 10.0,
) -> None:
    """Build a solid wall along X or Z with true 12x10 doorway cutouts and lintels."""
    h = FLOOR_CLEAR_HEIGHT
    yc = y_floor + h / 2.0
    cursor = start
    idx = 0
    for dc in sorted(door_centers):
        d1, d2 = max(start, dc - door_w / 2.0), min(end, dc + door_w / 2.0)
        if d1 - cursor > 0.5:
            mid = (cursor + d1) / 2.0
            ln = d1 - cursor
            pos = (mid, yc, fixed) if axis == "X" else (fixed, yc, mid)
            sz = (ln, h, WALL_THICKNESS) if axis == "X" else (WALL_THICKNESS, h, ln)
            make_part(parent, refs, stats, floor, f"{name_prefix}_W{idx}", pos, sz, rgb, material)
            idx += 1
        # Doorway lintel above opening
        lh = h - door_h
        if lh > 0.5:
            mid = (d1 + d2) / 2.0
            pos = (mid, y_floor + door_h + lh / 2.0, fixed) if axis == "X" else (fixed, y_floor + door_h + lh / 2.0, mid)
            sz = (d2 - d1, lh, WALL_THICKNESS) if axis == "X" else (WALL_THICKNESS, lh, d2 - d1)
            make_part(parent, refs, stats, floor, f"{name_prefix}_L{idx}", pos, sz, rgb, material)
        cursor = d2
    if end - cursor > 0.5:
        mid = (cursor + end) / 2.0
        ln = end - cursor
        pos = (mid, yc, fixed) if axis == "X" else (fixed, yc, mid)
        sz = (ln, h, WALL_THICKNESS) if axis == "X" else (WALL_THICKNESS, h, ln)
        make_part(parent, refs, stats, floor, f"{name_prefix}_W{idx}", pos, sz, rgb, material)


# ---------------------------------------------------------------------------
# Build Stairwell Switchback (Two gentle flights + mid-landing + rails)
# ---------------------------------------------------------------------------


def build_switchback_stair(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    floor: str,
    stair_name: str,
    x_min: float,
    x_max: float,
    z_min: float,
    z_max: float,
    y_low: float,
    y_high: float,
    flip_z: bool = False,
) -> None:
    """Build a solid walkable switchback staircase with stepped treads & guardrails."""
    mid_y = (y_low + y_high) / 2.0
    width = x_max - x_min
    lane_w = (width - 4.0) / 2.0
    x1_c = x_min + 1.5 + lane_w / 2.0
    x2_c = x_max - 1.5 - lane_w / 2.0
    landing_d = 9.0

    if not flip_z:
        # Stair A: opens at z_max (south), mid-landing at z_min (north)
        lz_c = z_min + landing_d / 2.0
        run_z1 = z_max - 1.0
        run_z2 = z_min + landing_d
    else:
        # Stair B: opens at z_min (north), mid-landing at z_max (south)
        lz_c = z_max - landing_d / 2.0
        run_z1 = z_min + 1.0
        run_z2 = z_max - landing_d

    # Mid-landing slab
    make_part(
        parent,
        refs,
        stats,
        floor,
        f"{stair_name}_MidLanding",
        ((x_min + x_max) / 2.0, mid_y - 0.5, lz_c),
        (width - 1.0, 1.0, landing_d),
        (96, 98, 94),
        "Concrete",
    )

    steps = 6
    dz = (run_z2 - run_z1) / steps
    dy = (mid_y - y_low) / steps
    for i in range(steps):
        # Lower flight (y_low -> mid_y)
        step_y = y_low + (i + 0.5) * dy
        step_z = run_z1 + (i + 0.5) * dz
        make_part(
            parent,
            refs,
            stats,
            floor,
            f"{stair_name}_LowStep{i+1}",
            (x1_c, step_y, step_z),
            (lane_w, max(0.8, dy + 0.4), abs(dz) + 0.6),
            (108, 108, 104),
            "Concrete",
        )
        # Upper flight (mid_y -> y_high) returning on second lane
        uy = mid_y + (i + 0.5) * dy
        uz = run_z2 - (i + 0.5) * dz
        make_part(
            parent,
            refs,
            stats,
            floor,
            f"{stair_name}_UpStep{i+1}",
            (x2_c, uy, uz),
            (lane_w, max(0.8, dy + 0.4), abs(dz) + 0.6),
            (108, 108, 104),
            "Concrete",
        )

    # Central steel divider rail & anti-fall guard
    make_part(
        parent,
        refs,
        stats,
        floor,
        f"{stair_name}_RailCenter",
        ((x_min + x_max) / 2.0, mid_y + 1.5, (run_z1 + run_z2) / 2.0),
        (0.6, 4.0, abs(run_z2 - run_z1)),
        (52, 58, 64),
        "Metal",
    )


# ---------------------------------------------------------------------------
# Prop Builders
# ---------------------------------------------------------------------------


def build_locker(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    lid: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
    rot_deg: float,
) -> None:
    rot = rot_y_matrix(rot_deg)
    attrs = {
        "Id": lid,
        "Floor": floor,
        "Room": room,
        "OccupantUserId": 0,
    }
    make_part(
        parent,
        refs,
        stats,
        floor,
        lid,
        (x, y_floor + 4.0, z),
        (3.4, 8.0, 2.8),
        (68, 86, 82),
        "Metal",
        rot=rot,
        tags=["FikomLocker"],
        attrs=attrs,
    )
    # Locker vent detail
    make_part(
        parent,
        refs,
        stats,
        floor,
        f"{lid}_Trim",
        (x, y_floor + 6.4, z),
        (2.8, 0.8, 2.95),
        (38, 44, 46),
        "Metal",
        rot=rot,
        can_collide=False,
    )


def build_under_desk(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    did: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
) -> None:
    attrs = {
        "Id": did,
        "Floor": floor,
        "Room": room,
        "OccupantUserId": 0,
    }
    make_part(
        parent,
        refs,
        stats,
        floor,
        did,
        (x, y_floor + 2.8, z),
        (6.4, 0.5, 4.0),
        (96, 66, 40),
        "Wood",
        tags=["FikomUnderDesk"],
        attrs=attrs,
    )
    for lx in (-2.7, 2.7):
        make_part(
            parent,
            refs,
            stats,
            floor,
            f"{did}_Leg{int(lx)}",
            (x + lx, y_floor + 1.3, z),
            (0.4, 2.6, 3.6),
            (54, 48, 44),
            "Metal",
        )


def build_thesis_tape(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    tid: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
) -> None:
    # Small wooden pedestal/table under tape for clear readability
    make_part(
        parent,
        refs,
        stats,
        floor,
        f"{tid}_Stand",
        (x, y_floor + 1.5, z),
        (3.4, 3.0, 2.6),
        (78, 54, 38),
        "Wood",
    )
    tape = make_part(
        parent,
        refs,
        stats,
        floor,
        tid,
        (x, y_floor + 3.25, z),
        (1.6, 0.4, 1.1),
        (225, 168, 52),
        "Neon",
        can_collide=False,
        tags=["FikomThesisTape"],
        attrs={"Id": tid, "Floor": floor, "Room": room, "Collected": False},
    )
    add_point_light(tape, refs, stats, (255, 198, 92), 0.7, 10.0)


def build_fuse_item(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    fid: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
) -> None:
    item = make_part(
        parent,
        refs,
        stats,
        floor,
        fid,
        (x, y_floor + 1.4, z),
        (1.4, 0.8, 0.8),
        (118, 255, 152),
        "Neon",
        can_collide=False,
        tags=["FikomFuseItem"],
        attrs={"Id": fid, "Floor": floor, "Room": room, "PickedUp": False},
    )
    add_point_light(item, refs, stats, (118, 255, 152), 0.65, 9.0)


def build_fuse_socket(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    sid: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
) -> None:
    make_part(
        parent,
        refs,
        stats,
        floor,
        sid,
        (x, y_floor + 4.2, z),
        (2.4, 3.2, 1.2),
        (58, 66, 70),
        "DiamondPlate",
        tags=["FikomFuseSocket"],
        attrs={"Id": sid, "Floor": floor, "Room": room, "HasFuse": False},
    )


def build_breaker(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    bid: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
) -> None:
    panel = make_part(
        parent,
        refs,
        stats,
        floor,
        bid,
        (x, y_floor + 4.5, z),
        (4.0, 6.2, 1.8),
        (52, 60, 66),
        "DiamondPlate",
        tags=["FikomBreaker"],
        attrs={"Id": bid, "Floor": floor, "Room": room, "IsOn": False},
    )
    add_surface_sign(panel, refs, stats, "Back", f"MCB {bid}", "TARIK TUAS", (26, 22, 16), (255, 200, 90))
    # Indicator bulb
    bulb = make_part(
        parent,
        refs,
        stats,
        floor,
        f"{bid}_Lamp",
        (x, y_floor + 7.9, z),
        (0.8, 0.8, 0.8),
        (200, 42, 42),
        "Neon",
        can_collide=False,
    )
    add_point_light(bulb, refs, stats, (220, 60, 40), 0.9, 12.0)


def build_cctv_mount(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    cid: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
    tx: float,
    tz: float,
) -> None:
    cy = y_floor + FLOOR_CLEAR_HEIGHT - 2.0
    rot = look_at_matrix(x, cy, z, tx, y_floor + 4.0, tz)
    make_part(
        parent,
        refs,
        stats,
        floor,
        cid,
        (x, cy, z),
        (1.4, 1.0, 2.2),
        (42, 46, 52),
        "Metal",
        rot=rot,
        can_collide=False,
        tags=["FikomCCTV"],
        attrs={"CameraId": cid, "Floor": floor, "Room": room},
    )
    make_part(
        parent,
        refs,
        stats,
        floor,
        f"{cid}_LED",
        (x, cy + 0.65, z),
        (0.35, 0.35, 0.35),
        (118, 255, 152),
        "Neon",
        can_collide=False,
    )


def build_fluorescent_fixture(
    parent: ET.Element,
    refs: RefCounter,
    stats: WorldStats,
    name: str,
    floor: str,
    room: str,
    x: float,
    y_floor: float,
    z: float,
    rgb: tuple[int, int, int],
    brightness: float = 1.2,
    rng: float = 34.0,
) -> None:
    fy = y_floor + FLOOR_CLEAR_HEIGHT - 0.65
    bar = make_part(
        parent,
        refs,
        stats,
        floor,
        name,
        (x, fy, z),
        (6.5, 0.45, 1.2),
        rgb,
        "Neon",
        can_collide=False,
        cast_shadow=False,
        tags=["FikomLightFixture"],
        attrs={"Floor": floor, "Room": room, "Powered": True},
    )
    add_point_light(bar, refs, stats, rgb, brightness, rng)


# ---------------------------------------------------------------------------
# Main 3D RBXMX Generator
# ---------------------------------------------------------------------------


def generate_building_rbxmx(out_path: pathlib.Path) -> WorldStats:
    refs = RefCounter()
    stats = WorldStats()
    root = ET.Element("roblox", {"version": "4"})
    # Rojo 7.8 requires a single top-level root instance inside .rbxmx files.
    building_root = make_folder(root, refs, "FikomBuilding")

    floor_folders: dict[str, ET.Element] = {}
    for fid in FLOOR_ORDER:
        floor_folders[fid] = make_folder(building_root, refs, FLOOR_FOLDERS[fid])

    # 1. Floor slabs, ceilings, sealed outer walls & interior partitions
    for fid in FLOOR_ORDER:
        folder = floor_folders[fid]
        yf = FLOOR_BASE_Y[fid]
        pal = PALETTE[fid]

        # Cut stairwell openings out of upper floors (F1, F2, F3)
        holes: list[tuple[float, float, float, float]] = []
        if fid in ("F1", "F2", "F3"):
            holes.append(STAIR_A_SHAFT)
            holes.append(STAIR_B_SHAFT)
        # Central atrium void opening between F1 and F2 inside F2_VoidBalcony
        if fid == "F2":
            holes.append((-12.0, 26.0, -52.0, -16.0))

        slab_rects = subtract_rects((EXTERIOR_MIN_X, EXTERIOR_MAX_X, EXTERIOR_MIN_Z, EXTERIOR_MAX_Z), holes)
        for i, (x1, x2, z1, z2) in enumerate(slab_rects):
            cx, cz = (x1 + x2) / 2.0, (z1 + z2) / 2.0
            sx, sz = x2 - x1, z2 - z1
            make_part(
                folder,
                refs,
                stats,
                fid,
                f"{fid}_FloorSlab_{i}",
                (cx, yf - SLAB_THICKNESS / 2.0, cz),
                (sx, SLAB_THICKNESS, sz),
                pal["floor"][:3],
                pal["floor"][3],
            )

        # Roof slab on top of F3 so entire Gedung FIKOM is pitch-black sealed
        if fid == "F3":
            make_part(
                folder,
                refs,
                stats,
                fid,
                "F3_RoofSealedSlab",
                (0.0, yf + FLOOR_CLEAR_HEIGHT + SLAB_THICKNESS / 2.0, 0.0),
                (EXTERIOR_MAX_X - EXTERIOR_MIN_X, SLAB_THICKNESS, EXTERIOR_MAX_Z - EXTERIOR_MIN_Z),
                pal["ceiling"][:3],
                pal["ceiling"][3],
            )

        # Sealed exterior walls (North, South, West, East)
        wall_h = FLOOR_CLEAR_HEIGHT + SLAB_THICKNESS
        wy = yf + FLOOR_CLEAR_HEIGHT / 2.0
        w_rgb, w_mat = pal["wall"][:3], pal["wall"][3]
        span_x = EXTERIOR_MAX_X - EXTERIOR_MIN_X
        span_z = EXTERIOR_MAX_Z - EXTERIOR_MIN_Z
        make_part(folder, refs, stats, fid, f"{fid}_ExtWall_N", (0.0, wy, EXTERIOR_MIN_Z), (span_x, wall_h, WALL_THICKNESS), w_rgb, w_mat)
        make_part(folder, refs, stats, fid, f"{fid}_ExtWall_S", (0.0, wy, EXTERIOR_MAX_Z), (span_x, wall_h, WALL_THICKNESS), w_rgb, w_mat)
        make_part(folder, refs, stats, fid, f"{fid}_ExtWall_W", (EXTERIOR_MIN_X, wy, 0.0), (WALL_THICKNESS, wall_h, span_z), w_rgb, w_mat)
        make_part(folder, refs, stats, fid, f"{fid}_ExtWall_E", (EXTERIOR_MAX_X, wy, 0.0), (WALL_THICKNESS, wall_h, span_z), w_rgb, w_mat)

        # Room interior partitions with real 12-stud doorway cutouts
        if fid == "B1":
            add_wall_with_door(folder, refs, stats, fid, "B1_SpineMid", "X", 0.0, -116, 44, yf, w_rgb, w_mat, [-74.0, 10.0])
            add_wall_with_door(folder, refs, stats, fid, "B1_DivArcElc", "Z", -27.0, -86, 0, yf, w_rgb, w_mat, [-32.0])
            add_wall_with_door(folder, refs, stats, fid, "B1_DivDrkCan", "Z", -43.0, 0, 86, yf, pal["darkroom_wall"][:3], pal["darkroom_wall"][3], [44.0])
            add_wall_with_door(folder, refs, stats, fid, "B1_DivPark", "Z", 45.0, -86, 86, yf, w_rgb, w_mat, [-36.0, 44.0])
        elif fid == "F1":
            add_wall_with_door(folder, refs, stats, fid, "F1_SpineMid", "X", 0.0, -116, 44, yf, w_rgb, w_mat, [10.0])
            add_wall_with_door(folder, refs, stats, fid, "F1_DivAudCor", "Z", -27.0, -86, 0, yf, w_rgb, w_mat, [-32.0])
            add_wall_with_door(folder, refs, stats, fid, "F1_DivTULob", "Z", -43.0, 0, 86, yf, w_rgb, w_mat, [44.0])
            add_wall_with_door(folder, refs, stats, fid, "F1_DivEast", "Z", 45.0, -86, 86, yf, w_rgb, w_mat, [-44.0, 36.0])
            add_wall_with_door(folder, refs, stats, fid, "F1_DivSecRst", "X", -11.0, 45, 116, yf, w_rgb, w_mat, [82.0])
        elif fid == "F2":
            add_wall_with_door(folder, refs, stats, fid, "F2_SpineMid", "X", 0.0, -116, 116, yf, w_rgb, w_mat, [-80.0, -10.0, 68.0])
            add_wall_with_door(folder, refs, stats, fid, "F2_DivLabBal", "Z", -27.0, -86, 0, yf, pal["lab_wall"][:3], pal["lab_wall"][3], [-32.0])
            add_wall_with_door(folder, refs, stats, fid, "F2_DivBalDef", "Z", 45.0, -86, 0, yf, w_rgb, w_mat, [-32.0])
            add_wall_with_door(folder, refs, stats, fid, "F2_DivC12", "Z", -45.0, 0, 86, yf, w_rgb, w_mat, [44.0])
            add_wall_with_door(folder, refs, stats, fid, "F2_DivC23", "Z", 25.0, 0, 86, yf, w_rgb, w_mat, [44.0])
            # Void balcony waist-high iron guardrails around atrium opening
            for rx, rz, sx, sz, nm in [
                (7.0, -52.5, 39.0, 0.8, "VoidRail_N"),
                (7.0, -15.5, 39.0, 0.8, "VoidRail_S"),
                (-12.5, -34.0, 0.8, 37.0, "VoidRail_W"),
                (26.5, -34.0, 0.8, 37.0, "VoidRail_E"),
            ]:
                make_part(folder, refs, stats, fid, nm, (rx, yf + 2.0, rz), (sx, 4.0, sz), pal["iron"][:3], pal["iron"][3])
        elif fid == "F3":
            add_wall_with_door(folder, refs, stats, fid, "F3_DivTV", "Z", -27.0, -86, 86, yf, pal["wall"][:3], pal["wall"][3], [-32.0, 44.0])
            add_wall_with_door(folder, refs, stats, fid, "F3_DivMcrFM", "X", 0.0, -27, 55, yf, pal["acoustic"][:3], pal["acoustic"][3], [14.0])
            add_wall_with_door(folder, refs, stats, fid, "F3_DivEmg", "Z", 55.0, -86, 86, yf, w_rgb, w_mat, [-36.0, 44.0])

        # Stairwells connecting this floor up to next floor (B1->F1, F1->F2, F2->F3)
        if fid in ("B1", "F1", "F2"):
            y_hi = yf + 18.0
            build_switchback_stair(folder, refs, stats, fid, f"{fid}_StairA", *STAIR_A_SHAFT, yf, y_hi, flip_z=False)
            build_switchback_stair(folder, refs, stats, fid, f"{fid}_StairB", *STAIR_B_SHAFT, yf, y_hi, flip_z=True)

        # Ceiling lights (2 per room zone -> ~40 total)
        rooms_here = [r for r in ROOMS if r[1] == fid]
        for rid, _, _, x1, x2, z1, z2, _, _ in rooms_here:
            cx, cz = (x1 + x2) / 2.0, (z1 + z2) / 2.0
            lrgb = pal["darkroom_red"][:3] if rid == "B1_Darkroom" else pal["light"]
            bright = 1.4 if rid == "F1_MainLobby" else (1.15 if rid == "B1_Darkroom" else 0.95)
            rng = 42.0 if rid == "F1_MainLobby" else 34.0
            build_fluorescent_fixture(folder, refs, stats, f"Light_{rid}_A", fid, rid, cx - (x2 - x1) * 0.18, yf, cz - (z2 - z1) * 0.14, lrgb, bright, rng)
            build_fluorescent_fixture(folder, refs, stats, f"Light_{rid}_B", fid, rid, cx + (x2 - x1) * 0.18, yf, cz + (z2 - z1) * 0.14, lrgb, bright, rng)

        # Indonesian Campus Room Signage plaques (SurfaceGui)
        for rid, _, _, x1, x2, z1, z2, _, _ in rooms_here:
            plate, title_id, warn = ROOM_SIGNS[rid]
            cx, cz = (x1 + x2) / 2.0, (z1 + z2) / 2.0
            sign_part = make_part(
                folder,
                refs,
                stats,
                fid,
                f"Sign_{rid}",
                (cx, yf + 11.4, z1 + 1.4),
                (14.0, 2.8, 0.5),
                (26, 30, 36),
                "Metal",
                can_collide=False,
            )
            add_surface_sign(sign_part, refs, stats, "Back", f"{plate} // {title_id}", warn or "")

    # 2. Iconic Thematic Set-Dressing Props per Room
    # B1: Archive racks, Darkroom safelight trays, Electrical generator, Canteen & Musholla carpet, Parking pillars/cars
    b1 = floor_folders["B1"]
    for i in range(6):
        rx = -104.0 + i * 12.0
        make_part(b1, refs, stats, "B1", f"ArchiveRack_{i}", (rx, -18.0 + 4.5, -52.0), (3.0, 9.0, 28.0), (110, 62, 44), "CorrodedMetal")
    for i in range(3):
        make_part(b1, refs, stats, "B1", f"DarkroomTray_{i}", (-94.0 + i * 14.0, -18.0 + 2.0, 36.0), (8.0, 4.0, 5.0), (56, 20, 22), "Brick")
    make_part(b1, refs, stats, "B1", "DarkroomSafelightBar", (-80.0, -18.0 + 13.0, 44.0), (10.0, 0.8, 0.8), (139, 0, 0), "Neon", can_collide=False)
    make_part(b1, refs, stats, "B1", "MainGeneratorUnit", (-2.0, -18.0 + 4.0, -48.0), (18.0, 8.0, 12.0), (52, 62, 68), "DiamondPlate")
    make_part(b1, refs, stats, "B1", "BackupGeneratorUnit", (24.0, -18.0 + 3.5, -48.0), (14.0, 7.0, 10.0), (48, 56, 62), "DiamondPlate")
    make_part(b1, refs, stats, "B1", "MushollaCarpet", (-14.0, -18.0 + 0.15, 68.0), (36.0, 0.3, 28.0), (26, 78, 62), "Carpet")
    for i in range(4):
        make_part(b1, refs, stats, "B1", f"CanteenTable_{i}", (10.0 + (i % 2) * 16.0, -18.0 + 1.6, 22.0 + (i // 2) * 18.0), (9.0, 3.2, 5.0), (120, 96, 74), "Wood")
    for i in range(4):
        px = 60.0 + (i % 2) * 32.0
        pz = -48.0 + (i // 2) * 44.0
        make_part(b1, refs, stats, "B1", f"ParkingPillar_{i}", (px, -18.0 + 8.0, pz), (3.5, 16.0, 3.5), (96, 98, 92), "Concrete")
    make_part(b1, refs, stats, "B1", "ParkingFloorOverlay", (81.0, -18.0 + 0.08, 0.0), (66.0, 0.16, 168.0), (40, 42, 46), "Asphalt")
    make_part(b1, refs, stats, "B1", "ParkedSedan_1", (68.0, -18.0 + 2.4, 16.0), (8.0, 4.8, 16.0), (44, 52, 64), "Metal")
    make_part(b1, refs, stats, "B1", "ParkedMotor_1", (96.0, -18.0 + 1.8, -16.0), (2.4, 3.6, 6.0), (128, 34, 34), "Metal")

    # F1: Lobby desk & pillars, TU counters, Auditorium velvet seats & stage, CCTV monitors, Restroom stalls
    f1 = floor_folders["F1"]
    make_part(f1, refs, stats, "F1", "LobbyReceptionDesk", (0.0, 2.0, 18.0), (22.0, 4.0, 5.0), (78, 48, 30), "Wood")
    for i in range(4):
        make_part(f1, refs, stats, "F1", f"LobbyPillar_{i}", (-28.0 + (i % 2) * 56.0, 8.0, 24.0 + (i // 2) * 42.0), (3.2, 16.0, 3.2), (204, 194, 174), "Marble")
    make_part(f1, refs, stats, "F1", "TUGlassPartition", (-78.0, 5.0, 22.0), (54.0, 6.0, 0.6), (168, 194, 196), "Glass", transparency=0.55)
    make_part(f1, refs, stats, "F1", "TUServiceCounter", (-78.0, 2.0, 22.0), (54.0, 4.0, 3.5), (78, 48, 30), "Wood")
    for i in range(5):
        make_part(f1, refs, stats, "F1", f"TUFilingCab_{i}", (-104.0 + i * 10.0, 3.5, 78.0), (4.0, 7.0, 3.0), (62, 68, 72), "Metal")
    # Auditorium stage & velvet seat rows
    make_part(f1, refs, stats, "F1", "AuditoriumStage", (-72.0, 1.5, -72.0), (76.0, 3.0, 22.0), (78, 48, 30), "WoodPlanks")
    make_part(f1, refs, stats, "F1", "AuditoriumScreen", (-72.0, 9.0, -83.5), (42.0, 10.0, 0.8), (218, 220, 214), "SmoothPlastic")
    for r in range(4):
        for c in range(2):
            make_part(f1, refs, stats, "F1", f"AudSeatRow_{r}_{c}", (-92.0 + c * 40.0, 1.6, -48.0 + r * 11.0), (26.0, 3.2, 4.0), (98, 24, 32), "Fabric")
    # Security CCTV desk & terminal screen wall
    make_part(f1, refs, stats, "F1", "CCTVMonitorWall", (82.0, 7.0, -80.0), (42.0, 7.5, 1.5), (28, 34, 40), "Metal")
    for m in range(4):
        scr = make_part(f1, refs, stats, "F1", f"CCTVScreen_{m+1}", (66.0 + m * 10.5, 7.2, -78.8), (8.5, 4.8, 0.4), (32, 68, 42), "Neon", can_collide=False)
        add_surface_sign(scr, refs, stats, "Back", f"CAM-0{m+1} / 0{m+5}", "LIVE FEED", (12, 22, 16), (118, 255, 152))
    term = make_part(
        f1,
        refs,
        stats,
        "F1",
        "CCTV_TERMINAL",
        (82.0, 2.2, -68.0),
        (16.0, 4.4, 4.5),
        (52, 58, 64),
        "Metal",
        tags=["FikomCCTV"],
        attrs={"CameraId": "TERMINAL", "Floor": "F1", "Room": "F1_SecurityCCTV"},
    )
    add_surface_sign(term, refs, stats, "Back", "TERMINAL CCTV POS", "TEKAN E UNTUK MEMANTAU", (10, 18, 14), (118, 255, 152))
    # Restroom stall dividers & sinks
    for i in range(4):
        make_part(f1, refs, stats, "F1", f"RestroomStall_{i}", (106.0, 3.6, -4.0 + i * 11.0), (14.0, 7.2, 0.8), (168, 182, 178), "CeramicTiles")
    make_part(f1, refs, stats, "F1", "RestroomSinkCounter", (62.0, 2.0, 4.0), (18.0, 4.0, 4.0), (186, 194, 192), "Marble")

    # F2: Classrooms 201-203 desks & chalkboards, Multimedia Lab PCs, Thesis Defense Mahogany Table
    f2 = floor_folders["F2"]
    for rid, bx, bz in [("201", -82.0, 42.0), ("202", -10.0, 42.0), ("203", 58.0, 34.0)]:
        cb = make_part(f2, refs, stats, "F2", f"Chalkboard_{rid}", (bx, 18.0 + 7.0, 84.0), (26.0, 6.0, 0.6), (36, 68, 52), "Slate")
        add_surface_sign(cb, refs, stats, "Front", f"RUANG {rid}", "FIKOM", (36, 68, 52), (226, 232, 222))
        for r in range(3):
            for c in range(2):
                make_part(f2, refs, stats, "F2", f"ClassDesk_{rid}_{r}_{c}", (bx - 12.0 + c * 24.0, 18.0 + 1.5, bz - 16.0 + r * 14.0), (11.0, 3.0, 4.0), (120, 86, 56), "Wood")
    # Multimedia Lab rows
    for r in range(3):
        make_part(f2, refs, stats, "F2", f"LabBench_{r}", (-74.0, 18.0 + 1.6, -64.0 + r * 20.0), (48.0, 3.2, 5.0), (64, 74, 86), "Slate")
        for c in range(4):
            make_part(f2, refs, stats, "F2", f"LabMonitor_{r}_{c}", (-92.0 + c * 12.0, 18.0 + 4.4, -64.0 + r * 20.0), (4.0, 2.5, 0.6), (34, 48, 62), "Neon", can_collide=False)
    # Thesis Defense Room mahogany table
    make_part(f2, refs, stats, "F2", "DefenseMahoganyTable", (82.0, 18.0 + 1.8, -42.0), (16.0, 3.6, 36.0), (68, 34, 26), "WoodPlanks")
    for i in range(6):
        make_part(f2, refs, stats, "F2", f"DefenseChair_{i}", (68.0 if i < 3 else 96.0, 18.0 + 1.8, -56.0 + (i % 3) * 14.0), (3.2, 3.6, 3.2), (82, 26, 26), "Fabric")

    # F3: Iconic TV Green Screen Cyclorama (#00B140), MCR racks, FIKOM FM Radio Console + ON AIR sign
    f3 = floor_folders["F3"]
    make_part(f3, refs, stats, "F3", "ChromaKeyWallBack", (-112.0, 36.0 + 7.5, 0.0), (1.5, 15.0, 118.0), (0, 177, 64), "SmoothPlastic")
    make_part(f3, refs, stats, "F3", "ChromaKeyFloorMat", (-82.0, 36.0 + 0.15, 0.0), (58.0, 0.3, 114.0), (0, 177, 64), "SmoothPlastic")
    for i in range(3):
        make_part(f3, refs, stats, "F3", f"StudioLightRig_{i}", (-58.0, 36.0 + 12.5, -42.0 + i * 42.0), (3.0, 1.5, 22.0), (24, 26, 30), "Metal")
        make_part(f3, refs, stats, "F3", f"StudioCameraDolly_{i}", (-44.0, 36.0 + 2.6, -24.0 + i * 24.0), (5.0, 5.2, 5.0), (36, 40, 46), "Metal")
    # Master Control Room racks
    for i in range(5):
        make_part(f3, refs, stats, "F3", f"MCRServerRack_{i}", (-10.0 + i * 12.0, 36.0 + 5.0, -78.0), (6.0, 10.0, 4.0), (30, 34, 42), "Metal")
    make_part(f3, refs, stats, "F3", "MCRSwitcherDesk", (14.0, 36.0 + 1.8, -36.0), (32.0, 3.6, 8.0), (42, 46, 54), "Metal")
    # FIKOM FM Radio Console (Objective interactable!)
    radio = make_part(
        f3,
        refs,
        stats,
        "F3",
        "RADIO-FIKOM-FM",
        (14.0, 36.0 + 2.2, 46.0),
        (14.0, 4.4, 6.0),
        (108, 70, 42),
        "Wood",
        tags=["FikomRadioConsole"],
        attrs={
            "Id": "RADIO-FIKOM-FM",
            "Floor": "F3",
            "Room": "F3_FikomFMRadio",
            "Active": False,
            "ProgressSec": 0.0,
        },
    )
    add_surface_sign(radio, refs, stats, "Back", "KONSOL FIKOM FM 107.7", "TAHAN SIARAN DARURAT", (26, 18, 14), (255, 198, 96))
    on_air = make_part(f3, refs, stats, "F3", "OnAirNeonSign", (14.0, 36.0 + 10.5, 83.5), (12.0, 2.8, 1.0), (166, 28, 28), "Neon", can_collide=False)
    add_surface_sign(on_air, refs, stats, "Front", "ON AIR // 107.7 MHz", "FIKOM FM DARURAT", (166, 28, 28), (255, 248, 232), (255, 210, 120))
    add_point_light(on_air, refs, stats, (220, 44, 44), 1.35, 32.0)

    # 3. Doors (24)
    for did, fid, rid, x, z, w, rot_deg in DOORS:
        yf = FLOOR_BASE_Y[fid]
        make_part(
            floor_folders[fid],
            refs,
            stats,
            fid,
            did,
            (x, yf + 5.0, z),
            (w - 0.5, 9.8, 0.9),
            (92, 62, 38),
            "Wood",
            rot=rot_y_matrix(rot_deg),
            tags=["FikomDoor"],
            attrs={"Id": did, "Floor": fid, "Room": rid, "IsOpen": False, "Locked": False},
        )

    # 4. 20 SpawnLocations in F1_MainLobby
    for idx, (sx, sy, sz) in enumerate(SPAWN_POSITIONS, start=1):
        make_part(
            floor_folders["F1"],
            refs,
            stats,
            "F1",
            f"Spawn_{idx:02d}",
            (sx, sy, sz),
            (5.0, 0.8, 5.0),
            (72, 92, 82),
            "SmoothPlastic",
            class_name="SpawnLocation",
            transparency=0.35,
            tags=["FikomSpawn"],
            attrs={"SpawnIndex": idx, "Floor": "F1", "Room": "F1_MainLobby"},
        )

    # 5. 28 Lockers + 12 Under-Desks
    for lid, fid, rid, x, z, rot_deg in LOCKERS:
        build_locker(floor_folders[fid], refs, stats, lid, fid, rid, x, FLOOR_BASE_Y[fid], z, rot_deg)
    for did, fid, rid, x, z in UNDER_DESKS:
        build_under_desk(floor_folders[fid], refs, stats, did, fid, rid, x, FLOOR_BASE_Y[fid], z)

    # 6. 12 Thesis Tapes, 3 Breakers, 8 Fuse Sockets, 10 Fuse Items
    for tid, fid, rid, x, z in THESIS_TAPES:
        build_thesis_tape(floor_folders[fid], refs, stats, tid, fid, rid, x, FLOOR_BASE_Y[fid], z)
    for bid, fid, rid, x, z in BREAKERS:
        build_breaker(floor_folders[fid], refs, stats, bid, fid, rid, x, FLOOR_BASE_Y[fid], z)
    for sid, fid, rid, x, z in FUSE_SOCKETS:
        build_fuse_socket(floor_folders[fid], refs, stats, sid, fid, rid, x, FLOOR_BASE_Y[fid], z)
    for fid_item, fid, rid, x, z in FUSE_ITEMS:
        build_fuse_item(floor_folders[fid], refs, stats, fid_item, fid, rid, x, FLOOR_BASE_Y[fid], z)

    # 7. 8 CCTV Camera Mounts
    for cid, fid, rid, x, z, tx, tz in CCTV_CAMERAS:
        build_cctv_mount(floor_folders[fid], refs, stats, cid, fid, rid, x, FLOOR_BASE_Y[fid], z, tx, tz)

    # 8. 2 Exit Shutters in B1_ParkingShutter
    for eid, fid, rid, x, z, w, h, rot_deg in EXIT_SHUTTERS:
        shutter = make_part(
            floor_folders[fid],
            refs,
            stats,
            fid,
            eid,
            (x, FLOOR_BASE_Y[fid] + h / 2.0, z),
            (w, h, 1.8),
            (118, 42, 34),
            "CorrodedMetal",
            rot=rot_y_matrix(rot_deg),
            tags=["FikomExitShutter"],
            attrs={"Id": eid, "Floor": fid, "Room": rid, "IsOpen": False},
        )
        add_surface_sign(
            shutter,
            refs,
            stats,
            "Back" if rot_deg == 0 else "Left",
            f"PINTU KELUAR // {eid}",
            "EVAKUASI DARURAT B1",
            (64, 16, 16),
            (255, 224, 148),
        )

    # 9. Safe Zones (Lobby & Extraction)
    for szid, fid, rid, ztype, x, z, sx, sz in SAFE_ZONES:
        make_part(
            floor_folders[fid],
            refs,
            stats,
            fid,
            szid,
            (x, FLOOR_BASE_Y[fid] + 5.0, z),
            (sx, 10.0, sz),
            (48, 176, 98),
            "SmoothPlastic",
            can_collide=False,
            cast_shadow=False,
            transparency=0.92,
            tags=["FikomSafeZone"],
            attrs={"ZoneType": ztype, "Floor": fid, "Room": rid},
        )

    # 10. Mading Campus Bulletin Boards (8)
    for mid, fid, rid, x, z, face, headline in MADING_BOARDS:
        rot = rot_y_matrix(90 if face in ("Left", "Right") else 0)
        board = make_part(
            floor_folders[fid],
            refs,
            stats,
            fid,
            mid,
            (x, FLOOR_BASE_Y[fid] + 5.5, z),
            (9.0, 5.2, 0.5),
            (118, 86, 52),
            "Wood",
            rot=rot,
            can_collide=False,
        )
        add_surface_sign(board, refs, stats, face, f"MADING // {headline}", "FIKOM INFO", (48, 38, 28), (242, 232, 206))

    # 11. Waypoints (55 multi-floor graph nodes)
    for wid, fid, rid, wx, wy, wz, neighbors in WAYPOINTS:
        make_part(
            floor_folders[fid],
            refs,
            stats,
            fid,
            wid,
            (wx, wy, wz),
            (1.6, 1.6, 1.6),
            (235, 142, 42),
            "Neon",
            can_collide=False,
            cast_shadow=False,
            transparency=0.95,
            tags=["FikomWaypoint"],
            attrs={
                "WaypointId": wid,
                "Floor": fid,
                "Room": rid,
                "Neighbors": ",".join(neighbors),
            },
        )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root, space="  ")
    tree = ET.ElementTree(root)
    tree.write(out_path, encoding="utf-8", xml_declaration=True)
    return stats


# ---------------------------------------------------------------------------
# Lighting Effects RBXMX Generator
# ---------------------------------------------------------------------------


def generate_lighting_rbxmx(out_path: pathlib.Path) -> None:
    """Matches AssetManifest.LightingPresets.LockdownAmbient (single root Folder for Rojo 7.8)."""
    refs = RefCounter()
    root = ET.Element("roblox", {"version": "4"})
    fx_root = make_folder(root, refs, "HorrorEffects")

    # Atmosphere
    atmo = ET.SubElement(fx_root, "Item", {"class": "Atmosphere", "referent": refs.next()})
    ap = ET.SubElement(atmo, "Properties")
    add_prop_string(ap, "Name", "FikomAtmosphere")
    add_prop_float(ap, "Density", 0.44)
    add_prop_float(ap, "Offset", 0.15)
    add_prop_color3(ap, "Color", 24, 30, 38)
    add_prop_color3(ap, "Decay", 10, 12, 18)
    add_prop_float(ap, "Glare", 0.05)
    add_prop_float(ap, "Haze", 2.4)

    # ColorCorrectionEffect
    cc = ET.SubElement(fx_root, "Item", {"class": "ColorCorrectionEffect", "referent": refs.next()})
    cp = ET.SubElement(cc, "Properties")
    add_prop_string(cp, "Name", "FikomColorCorrection")
    add_prop_float(cp, "Brightness", -0.05)
    add_prop_float(cp, "Contrast", 0.14)
    add_prop_float(cp, "Saturation", -0.28)
    add_prop_color3(cp, "TintColor", 212, 224, 232)
    add_prop_bool(cp, "Enabled", True)

    # BloomEffect
    bl = ET.SubElement(fx_root, "Item", {"class": "BloomEffect", "referent": refs.next()})
    bp = ET.SubElement(bl, "Properties")
    add_prop_string(bp, "Name", "FikomBloom")
    add_prop_float(bp, "Intensity", 0.35)
    add_prop_float(bp, "Size", 18.0)
    add_prop_float(bp, "Threshold", 1.6)
    add_prop_bool(bp, "Enabled", True)

    # DepthOfFieldEffect
    dof = ET.SubElement(fx_root, "Item", {"class": "DepthOfFieldEffect", "referent": refs.next()})
    dp = ET.SubElement(dof, "Properties")
    add_prop_string(dp, "Name", "FikomDepthOfField")
    add_prop_bool(dp, "Enabled", True)
    add_prop_float(dp, "FarIntensity", 0.18)
    add_prop_float(dp, "FocusDistance", 42.0)
    add_prop_float(dp, "InFocusRadius", 38.0)
    add_prop_float(dp, "NearIntensity", 0.08)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root, space="  ")
    ET.ElementTree(root).write(out_path, encoding="utf-8", xml_declaration=True)


# ---------------------------------------------------------------------------
# High-Resolution 4-Floor Architectural Blueprint PNG
# ---------------------------------------------------------------------------


def generate_blueprint_png(out_path: pathlib.Path) -> None:
    fig, axes = plt.subplots(2, 2, figsize=(18, 13.5), facecolor="#0a0e14")
    fig.suptitle(
        "MALAM DI GEDUNG FIKOM  —  4-FLOOR 20-PLAYER ARCHITECTURAL BLUEPRINT",
        color="#eae4d6",
        fontsize=18,
        fontweight="bold",
        y=0.97,
    )
    fig.text(
        0.5,
        0.935,
        "21 Rooms  •  20 Lobby Spawns  •  28 Hiding Lockers  •  12 Thesis Tapes  •  3 Breakers  •  8 Fuse Sockets  •  8 CCTV  •  2 Exit Shutters  •  55 AI Waypoints",
        color="#8eb8c8",
        fontsize=10.5,
        ha="center",
    )

    wp_by_id = {w[0]: w for w in WAYPOINTS}
    titles = {
        "B1": "B1 — Basement_B1 (Y = -18 .. -2) | Arsip, Kamar Gelap, Genset & Parkir",
        "F1": "F1 — Floor1_LobbyTUAuditorium (Y = 0 .. 16) | Lobi 20P, TU, Auditorium & CCTV",
        "F2": "F2 — Floor2_ClassesAndLabs (Y = 18 .. 34) | Kelas 201–203, Lab & Sidang Skripsi",
        "F3": "F3 — Floor3_BroadcastingWing (Y = 36 .. 52) | Studio TV, MCR & FIKOM FM 107.7",
    }

    for ax, fid in zip(axes.flat, FLOOR_ORDER):
        ax.set_facecolor("#0f1722")
        ax.set_xlim(-124, 124)
        ax.set_ylim(-94, 94)
        ax.invert_yaxis()
        ax.set_aspect("equal")
        ax.set_title(titles[fid], color="#f0e6cc", fontsize=11.5, fontweight="bold", pad=8)
        ax.grid(True, color="#1f2d3d", linestyle=":", linewidth=0.5)
        ax.tick_params(colors="#6c7d8e", labelsize=7.5)

        # Rooms
        for rid, rfid, disp, x1, x2, z1, z2, _, tint in ROOMS:
            if rfid != fid:
                continue
            rect = patches.Rectangle((x1, z1), x2 - x1, z2 - z1, facecolor=tint, edgecolor="#d4dbe2", linewidth=1.2, alpha=0.72)
            ax.add_patch(rect)
            ax.text((x1 + x2) / 2, (z1 + z2) / 2 - 4, disp, color="#ffffff", fontsize=8.2, fontweight="bold", ha="center", va="center")
            ax.text((x1 + x2) / 2, (z1 + z2) / 2 + 6, rid, color="#c8d6e5", fontsize=6.2, ha="center", va="center", alpha=0.85)

        # Stairwells
        for s_lbl, (sx1, sx2, sz1, sz2) in [("STAIR A", STAIR_A_SHAFT), ("STAIR B", STAIR_B_SHAFT)]:
            sr = patches.Rectangle((sx1, sz1), sx2 - sx1, sz2 - sz1, facecolor="#243040", edgecolor="#eb8e2a", linewidth=1.5, hatch="///", alpha=0.88)
            ax.add_patch(sr)
            ax.text((sx1 + sx2) / 2, (sz1 + sz2) / 2, s_lbl, color="#ffbe6b", fontsize=7, fontweight="bold", ha="center", va="center")

        # Patrol graph edges
        for wid, wfid, _, wx, _, wz, nbrs in WAYPOINTS:
            if wfid != fid:
                continue
            for n in nbrs:
                nw = wp_by_id.get(n)
                if nw and nw[1] == fid and wid < n:
                    ax.plot([wx, nw[3]], [wz, nw[5]], color="#5fd3ff", linewidth=1.1, alpha=0.65, linestyle="--", zorder=3)

        # Waypoint nodes
        for wid, wfid, _, wx, _, wz, _ in WAYPOINTS:
            if wfid == fid:
                ax.scatter([wx], [wz], s=20, c="#5fd3ff", marker="o", alpha=0.85, zorder=4)

        # 20 Spawns (F1)
        if fid == "F1":
            xs = [p[0] for p in SPAWN_POSITIONS]
            zs = [p[2] for p in SPAWN_POSITIONS]
            ax.scatter(xs, zs, s=36, c="#30e07d", marker="^", edgecolors="#0b2416", linewidths=0.6, zorder=6)

        # Lockers
        lxs = [l[3] for l in LOCKERS if l[1] == fid]
        lzs = [l[4] for l in LOCKERS if l[1] == fid]
        ax.scatter(lxs, lzs, s=30, c="#4ee6c0", marker="s", edgecolors="#0a1f1c", linewidths=0.5, zorder=5)

        # Thesis Tapes
        for tid, tfid, _, tx, tz in THESIS_TAPES:
            if tfid == fid:
                ax.scatter([tx], [tz], s=70, c="#ffd24d", marker="*", edgecolors="#261c00", linewidths=0.6, zorder=7)

        # Breakers
        for bid, bfid, _, bx, bz in BREAKERS:
            if bfid == fid:
                ax.scatter([bx], [bz], s=60, c="#ff5e3a", marker="D", edgecolors="#1f0804", linewidths=0.6, zorder=7)

        # Fuse Sockets
        for sid, sfid, _, sx, sz in FUSE_SOCKETS:
            if sfid == fid:
                ax.scatter([sx], [sz], s=32, c="#b388ff", marker="P", zorder=6)

        # CCTV Cameras
        for cid, cfid, _, cx, cz, _, _ in CCTV_CAMERAS:
            if cfid == fid:
                ax.scatter([cx], [cz], s=48, c="#76ff98", marker="v", edgecolors="#0a2410", linewidths=0.6, zorder=7)
                ly = cz + 6.5 if cz < -68 else cz - 5.0
                ax.text(cx, ly, cid, color="#76ff98", fontsize=6.2, ha="center", fontweight="bold")

        # Radio Console (F3)
        if fid == "F3":
            ax.scatter([14.0], [46.0], s=110, c="#ff385c", marker="H", edgecolors="#ffffff", linewidths=0.9, zorder=8)
            ax.text(14.0, 56.0, "FIKOM FM", color="#ff7f96", fontsize=7, ha="center", fontweight="bold")

        # Exit Shutters (B1)
        if fid == "B1":
            for eid, _, _, ex, ez, _, _, _ in EXIT_SHUTTERS:
                ax.scatter([ex], [ez], s=100, c="#ff3333", marker="X", edgecolors="#ffffff", linewidths=0.8, zorder=8)
                ax.text(ex, ez + 7, eid, color="#ff8585", fontsize=6.6, ha="center", fontweight="bold")

    legend_items = [
        Line2D([0], [0], marker="^", color="w", label="20 Spawns (F1)", markerfacecolor="#30e07d", markersize=8, linestyle="None"),
        Line2D([0], [0], marker="s", color="w", label="28 Hiding Lockers", markerfacecolor="#4ee6c0", markersize=7, linestyle="None"),
        Line2D([0], [0], marker="*", color="w", label="12 Thesis Tapes", markerfacecolor="#ffd24d", markersize=11, linestyle="None"),
        Line2D([0], [0], marker="D", color="w", label="3 Master Breakers", markerfacecolor="#ff5e3a", markersize=7, linestyle="None"),
        Line2D([0], [0], marker="P", color="w", label="8 Fuse Sockets", markerfacecolor="#b388ff", markersize=7, linestyle="None"),
        Line2D([0], [0], marker="v", color="w", label="8 CCTV Cameras", markerfacecolor="#76ff98", markersize=8, linestyle="None"),
        Line2D([0], [0], marker="H", color="w", label="FIKOM FM Console", markerfacecolor="#ff385c", markersize=9, linestyle="None"),
        Line2D([0], [0], marker="X", color="w", label="2 Exit Shutters", markerfacecolor="#ff3333", markersize=9, linestyle="None"),
        Line2D([0], [0], color="#5fd3ff", lw=1.4, linestyle="--", label="AI Patrol Graph (55 Nodes)"),
    ]
    fig.legend(
        handles=legend_items,
        loc="lower center",
        ncol=5,
        frameon=True,
        facecolor="#121a26",
        edgecolor="#2d3f54",
        labelcolor="#eae4d6",
        fontsize=9,
        bbox_to_anchor=(0.5, 0.015),
    )
    plt.tight_layout(rect=[0.01, 0.06, 0.99, 0.92])
    out_path.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(out_path, dpi=150, facecolor=fig.get_facecolor())
    plt.close(fig)


# ---------------------------------------------------------------------------
# Interactive Standalone HTML Floorplan & AI Route Viewer
# ---------------------------------------------------------------------------


def generate_preview_html(out_path: pathlib.Path) -> None:
    payload = {
        "rooms": [
            {"id": r[0], "floor": r[1], "name": r[2], "x1": r[3], "x2": r[4], "z1": r[5], "z2": r[6], "color": r[8], "plate": ROOM_SIGNS[r[0]][0], "title": ROOM_SIGNS[r[0]][1]}
            for r in ROOMS
        ],
        "waypoints": [
            {"id": w[0], "floor": w[1], "room": w[2], "x": w[3], "y": w[4], "z": w[5], "neighbors": w[6]}
            for w in WAYPOINTS
        ],
        "lockers": [{"id": l[0], "floor": l[1], "room": l[2], "x": l[3], "z": l[4]} for l in LOCKERS],
        "tapes": [{"id": t[0], "floor": t[1], "room": t[2], "x": t[3], "z": t[4]} for t in THESIS_TAPES],
        "breakers": [{"id": b[0], "floor": b[1], "x": b[3], "z": b[4]} for b in BREAKERS],
        "fuses": [{"id": f[0], "floor": f[1], "x": f[3], "z": f[4]} for f in FUSE_SOCKETS],
        "cctvs": [{"id": c[0], "floor": c[1], "x": c[3], "z": c[4], "tx": c[5], "tz": c[6]} for c in CCTV_CAMERAS],
        "spawns": [{"id": f"Spawn_{i+1:02d}", "floor": "F1", "x": p[0], "z": p[2]} for i, p in enumerate(SPAWN_POSITIONS)],
        "exits": [{"id": e[0], "floor": e[1], "x": e[3], "z": e[4]} for e in EXIT_SHUTTERS],
        "stairs": [
            {"id": "STAIR A (Main)", "x1": STAIR_A_SHAFT[0], "x2": STAIR_A_SHAFT[1], "z1": STAIR_A_SHAFT[2], "z2": STAIR_A_SHAFT[3]},
            {"id": "STAIR B (Emergency)", "x1": STAIR_B_SHAFT[0], "x2": STAIR_B_SHAFT[1], "z1": STAIR_B_SHAFT[2], "z2": STAIR_B_SHAFT[3]},
        ],
    }
    data_json = json.dumps(payload, separators=(",", ":"))
    doc = f"""<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<title>MALAM DI GEDUNG FIKOM — Interactive 4-Floor Map &amp; AI Route Viewer</title>
<style>
  * {{ box-sizing: border-box; }}
  body {{ margin: 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; background: #0a0e14; color: #eae4d6; display: flex; flex-direction: column; height: 100vh; }}
  header {{ padding: 12px 20px; background: #121821; border-bottom: 1px solid #2a394b; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px; }}
  h1 {{ font-size: 16px; margin: 0; letter-spacing: 0.08em; }}
  .tabs button {{ background: #1b2635; color: #d8e2ec; border: 1px solid #354961; padding: 6px 14px; cursor: pointer; font-family: inherit; margin-right: 4px; border-radius: 4px; }}
  .tabs button.active {{ background: #eb8e2a; color: #0a0e14; font-weight: bold; border-color: #ffbe6b; }}
  .main {{ display: flex; flex: 1; overflow: hidden; }}
  .canvas-wrap {{ flex: 1; display: flex; align-items: center; justify-content: center; padding: 14px; overflow: auto; }}
  svg {{ background: #0f1722; border: 1px solid #2a394b; border-radius: 6px; max-width: 100%; max-height: 100%; }}
  aside {{ width: 310px; background: #111822; border-left: 1px solid #2a394b; padding: 14px; overflow-y: auto; font-size: 12px; }}
  label {{ display: flex; align-items: center; gap: 6px; margin: 6px 0; cursor: pointer; }}
  .info-box {{ margin-top: 14px; padding: 10px; background: #182332; border: 1px solid #31455e; border-radius: 4px; }}
  .badge {{ display: inline-block; padding: 2px 6px; border-radius: 3px; font-size: 10px; background: #26384d; color: #76ff98; }}
</style>
</head>
<body>
<header>
  <h1>MALAM DI GEDUNG FIKOM — 4-FLOOR MAP &amp; AI ROUTE VIEWER</h1>
  <div class="tabs" id="floorTabs"></div>
</header>
<div class="main">
  <div class="canvas-wrap"><svg id="mapSvg" viewBox="-126 -96 252 192" width="960" height="720"></svg></div>
  <aside>
    <strong>Layers</strong>
    <label><input type="checkbox" id="chkRoutes" checked/> AI Patrol Graph (55 nodes)</label>
    <label><input type="checkbox" id="chkLockers" checked/> 28 Hiding Lockers</label>
    <label><input type="checkbox" id="chkTapes" checked/> 12 Thesis Tapes</label>
    <label><input type="checkbox" id="chkObj" checked/> Breakers, Fuses &amp; Exits</label>
    <label><input type="checkbox" id="chkCCTV" checked/> 8 CCTV Cameras</label>
    <label><input type="checkbox" id="chkSpawns" checked/> 20 Lobby Spawns (F1)</label>
    <div class="info-box" id="infoBox">
      <div class="badge">INSPECTOR</div>
      <p>Hover or click any room, locker, tape, CCTV camera, or AI waypoint on the blueprint.</p>
    </div>
  </aside>
</div>
<script>
const DATA = {data_json};
const FLOORS = [
  {{ id: "B1", label: "B1 Basement" }},
  {{ id: "F1", label: "F1 Lobby/TU/Aud" }},
  {{ id: "F2", label: "F2 Classes/Lab" }},
  {{ id: "F3", label: "F3 Broadcast" }},
];
let currentFloor = "F1";
const wpMap = Object.fromEntries(DATA.waypoints.map(w => [w.id, w]));
const svg = document.getElementById("mapSvg");
const info = document.getElementById("infoBox");

function el(tag, attrs = {{}}, text = null) {{
  const n = document.createElementNS("http://www.w3.org/2000/svg", tag);
  for (const [k, v] of Object.entries(attrs)) n.setAttribute(k, v);
  if (text !== null) n.textContent = text;
  return n;
}}

function showInfo(title, body) {{
  info.innerHTML = `<div class="badge">${{title}}</div><p>${{body}}</p>`;
}}

function render() {{
  svg.innerHTML = "";
  const f = currentFloor;
  // Rooms
  for (const r of DATA.rooms.filter(x => x.floor === f)) {{
    const rect = el("rect", {{ x: r.x1, y: r.z1, width: r.x2 - r.x1, height: r.z2 - r.z1, fill: r.color, "fill-opacity": 0.72, stroke: "#d4dbe2", "stroke-width": 0.8 }});
    rect.style.cursor = "pointer";
    rect.addEventListener("click", () => showInfo(r.id, `<strong>${{r.plate}} — ${{r.title}}</strong><br/>Bounds: X[${{r.x1}}, ${{r.x2}}] Z[${{r.z1}}, ${{r.z2}}]`));
    svg.appendChild(rect);
    svg.appendChild(el("text", {{ x: (r.x1 + r.x2) / 2, y: (r.z1 + r.z2) / 2 - 2, fill: "#fff", "font-size": 5.2, "font-weight": "bold", "text-anchor": "middle" }}, r.name));
    svg.appendChild(el("text", {{ x: (r.x1 + r.x2) / 2, y: (r.z1 + r.z2) / 2 + 4.5, fill: "#d0dce8", "font-size": 3.4, "text-anchor": "middle" }}, r.id));
  }}
  // Stairs
  for (const s of DATA.stairs) {{
    svg.appendChild(el("rect", {{ x: s.x1, y: s.z1, width: s.x2 - s.x1, height: s.z2 - s.z1, fill: "#243040", "fill-opacity": 0.85, stroke: "#eb8e2a", "stroke-width": 1.1, "stroke-dasharray": "3 2" }}));
    svg.appendChild(el("text", {{ x: (s.x1 + s.x2) / 2, y: (s.z1 + s.z2) / 2, fill: "#ffbe6b", "font-size": 3.4, "text-anchor": "middle", "font-weight": "bold" }}, s.id));
  }}
  // Patrol routes
  if (document.getElementById("chkRoutes").checked) {{
    for (const w of DATA.waypoints.filter(x => x.floor === f)) {{
      for (const nId of w.neighbors) {{
        const nw = wpMap[nId];
        if (nw && nw.floor === f && w.id < nId) {{
          svg.appendChild(el("line", {{ x1: w.x, y1: w.z, x2: nw.x, y2: nw.z, stroke: "#5fd3ff", "stroke-width": 0.9, "stroke-dasharray": "2.5 1.8" }}));
        }}
      }}
    }}
    for (const w of DATA.waypoints.filter(x => x.floor === f)) {{
      const c = el("circle", {{ cx: w.x, cy: w.z, r: 2.0, fill: "#5fd3ff" }});
      c.addEventListener("mouseenter", () => showInfo("WAYPOINT", `${{w.id}} (${{w.room}})<br/>Neighbors: ${{w.neighbors.join(", ")}}`));
      svg.appendChild(c);
    }}
  }}
  // Lockers
  if (document.getElementById("chkLockers").checked) {{
    for (const l of DATA.lockers.filter(x => x.floor === f)) {{
      const r = el("rect", {{ x: l.x - 1.8, y: l.z - 1.8, width: 3.6, height: 3.6, fill: "#4ee6c0", stroke: "#0a1f1c", "stroke-width": 0.5 }});
      r.addEventListener("mouseenter", () => showInfo("LOCKER", `${{l.id}} in ${{l.room}}`));
      svg.appendChild(r);
    }}
  }}
  // Tapes
  if (document.getElementById("chkTapes").checked) {{
    for (const t of DATA.tapes.filter(x => x.floor === f)) {{
      const c = el("circle", {{ cx: t.x, cy: t.z, r: 3.0, fill: "#ffd24d", stroke: "#2b1d00", "stroke-width": 0.6 }});
      c.addEventListener("mouseenter", () => showInfo("THESIS TAPE", `${{t.id}} (${{t.room}})`));
      svg.appendChild(c);
    }}
  }}
  // Objectives
  if (document.getElementById("chkObj").checked) {{
    for (const b of DATA.breakers.filter(x => x.floor === f)) {{
      svg.appendChild(el("rect", {{ x: b.x - 2.6, y: b.z - 2.6, width: 5.2, height: 5.2, fill: "#ff5e3a", stroke: "#fff", "stroke-width": 0.5 }}));
    }}
    for (const fs of DATA.fuses.filter(x => x.floor === f)) {{
      svg.appendChild(el("circle", {{ cx: fs.x, cy: fs.z, r: 2.1, fill: "#b388ff" }}));
    }}
    for (const ex of DATA.exits.filter(x => x.floor === f)) {{
      svg.appendChild(el("rect", {{ x: ex.x - 4, y: ex.z - 4, width: 8, height: 8, fill: "#ff3333", stroke: "#fff", "stroke-width": 0.7 }}));
    }}
    if (f === "F3") {{
      const rc = el("circle", {{ cx: 14, cy: 46, r: 4.5, fill: "#ff385c", stroke: "#fff", "stroke-width": 0.8 }});
      rc.addEventListener("mouseenter", () => showInfo("FIKOM FM CONSOLE", "F3_FikomFMRadio (107.7 MHz Emergency Broadcast)"));
      svg.appendChild(rc);
    }}
  }}
  // CCTV
  if (document.getElementById("chkCCTV").checked) {{
    for (const c of DATA.cctvs.filter(x => x.floor === f)) {{
      svg.appendChild(el("line", {{ x1: c.x, y1: c.z, x2: c.tx, y2: c.tz, stroke: "#76ff98", "stroke-opacity": 0.28, "stroke-width": 0.8 }}));
      const d = el("circle", {{ cx: c.x, cy: c.z, r: 2.8, fill: "#76ff98", stroke: "#09210f", "stroke-width": 0.6 }});
      d.addEventListener("mouseenter", () => showInfo(c.id, `Floor ${{c.floor}} — looks at (${{c.tx}}, ${{c.tz}})`));
      svg.appendChild(d);
    }}
  }}
  // Spawns
  if (f === "F1" && document.getElementById("chkSpawns").checked) {{
    for (const sp of DATA.spawns) {{
      svg.appendChild(el("circle", {{ cx: sp.x, cy: sp.z, r: 1.9, fill: "#30e07d", stroke: "#0a2013", "stroke-width": 0.5 }}));
    }}
  }}
}}

const tabs = document.getElementById("floorTabs");
for (const fl of FLOORS) {{
  const b = document.createElement("button");
  b.textContent = fl.label;
  if (fl.id === currentFloor) b.classList.add("active");
  b.addEventListener("click", () => {{
    currentFloor = fl.id;
    [...tabs.children].forEach(c => c.classList.remove("active"));
    b.classList.add("active");
    render();
  }});
  tabs.appendChild(b);
}}
for (const id of ["chkRoutes", "chkLockers", "chkTapes", "chkObj", "chkCCTV", "chkSpawns"]) {{
  document.getElementById(id).addEventListener("change", render);
}}
render();
</script>
</body>
</html>
"""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(doc, encoding="utf-8")


# ---------------------------------------------------------------------------
# Entry Point
# ---------------------------------------------------------------------------


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate Gedung FIKOM 3D Roblox world & blueprints")
    parser.add_argument("--repo-root", type=pathlib.Path, default=REPO_ROOT)
    args = parser.parse_args()

    root = args.repo_root.resolve()
    building_path = root / "src" / "Workspace" / "FikomBuilding.rbxmx"
    lighting_path = root / "src" / "Lighting" / "HorrorEffects.rbxmx"
    blueprint_path = root / "docs" / "map_blueprints" / "fikom_4floors_blueprint.png"
    preview_path = root / "tools" / "preview" / "fikom_map_preview.html"

    stats = generate_building_rbxmx(building_path)
    generate_lighting_rbxmx(lighting_path)
    generate_blueprint_png(blueprint_path)
    generate_preview_html(preview_path)

    total_parts = sum(stats.parts_per_floor.values())
    print(f"[OK] Generated {building_path} ({total_parts} BaseParts, {stats.surface_guis} SurfaceGuis, {stats.lights} Lights)")
    print(f"     Floor breakdown: {stats.parts_per_floor}")
    print(f"     Tag counts: {dict(sorted(stats.tag_counts.items()))}")
    print(f"[OK] Generated {lighting_path}")
    print(f"[OK] Generated {blueprint_path}")
    print(f"[OK] Generated {preview_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
