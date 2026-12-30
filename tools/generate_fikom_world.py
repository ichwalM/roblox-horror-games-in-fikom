#!/usr/bin/env python3
"""
Deterministic High-Fidelity 3D World, Lighting, Blueprint & Interactive Viewer Generator
for "MALAM DI GEDUNG FIKOM UMI MAKASSAR" (v1.2.0-F1, Lantai 1 — Kampus II, WITA).

Exact 1:1 architectural adaptation of reference/dena/lantai1.jpeg:
  - Single-root src/Workspace/FikomBuilding.rbxmx (>1,100 anchored BaseParts in Floor1_DekanatWS,
    plus structural folder hooks Floor2_ICLabs, Floor3_AulaKelasLibrary, Floor4_Classrooms)
  - Single-root src/Lighting/HorrorEffects.rbxmx (LockdownAmbient post-effects)
  - Crisp 1:1 architectural blueprint docs/map_blueprints/fikom_4floors_blueprint.png
  - Interactive standalone HTML floorplan & AI route viewer tools/preview/fikom_map_preview.html

Uses only Python stdlib + matplotlib + Pillow. Zero external downloads / pip installs.
"""

from __future__ import annotations

import argparse
import base64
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

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent

FLOOR_ORDER = ["F1", "F2", "F3", "F4"]
FLOOR_FOLDERS = {
    "F1": "Floor1_DekanatWS",
    "F2": "Floor2_ICLabs",
    "F3": "Floor3_AulaKelasLibrary",
    "F4": "Floor4_Classrooms",
}

FLOOR_Y = 0.0
CLEAR_H = 15.0
SLAB_T = 2.0
WALL_T = 1.6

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
    "Granite": 832,
    "CorrodedMetal": 1040,
    "DiamondPlate": 1056,
    "Metal": 1088,
    "Fabric": 1312,
    "Plaster": 1328,
    "Carpet": 1344,
    "CeramicTiles": 1360,
    "Asphalt": 1376,
    "Grass": 1280,
    "Glass": 1568,
}

NORMAL_ID = {"Right": 0, "Top": 1, "Back": 2, "Left": 3, "Bottom": 4, "Front": 5}
FONT = {"SourceSans": 3, "SourceSansBold": 4, "GothamBold": 19, "RobotoMono": 20, "Oswald": 21}

# FIKOM UMI Makassar Authentic Industrial-Modern Palette (from real campus photos & Virtual Tour!)
UMI_EMERALD = (14, 107, 62)       # #0E6B3E
UMI_GOLD = (212, 175, 55)         # #D4AF37
MUSHOLLA_GREEN = (15, 81, 50)     # #0F5132
ABLUTION_TILE = (221, 235, 240)   # #DDEBF0
GRANITE_FLOOR = (146, 148, 150)   # Polished exposed-cement / grey granite tiles
DARK_MARBLE = (66, 70, 76)        # Authentic dark veined marble (Working Space & Lobby)
EXPOSED_BRICK = (138, 76, 56)     # Authentic red-brown exposed brick (Lobby, WS, Gazebo pillars)
RAW_CONCRETE = (126, 128, 130)    # Raw brushed cement walls (Corridors & stair atrium)
CREAM_STONE = (158, 144, 122)     # Ground-floor facade warm cream-stone cladding
FACADE_WHITE = (206, 212, 216)    # Iconic horizontal white spandrel bands (Floors 2-4)
FACADE_DARK_GREY = (42, 48, 54)   # Upper cornice / fascia trim
CONCRETE_DARK = (36, 40, 44)      # Dark structural columns & ceiling slabs
CONCRETE_WALL = (152, 152, 148)   # Interior brushed concrete walls
WALL_AGED = (132, 132, 128)
STEEL_BLACK = (22, 25, 29)        # Matte black steel beams, mullions, pergolas & gazebo frames
CEILING_BLACK = (18, 20, 24)      # Industrial exposed black ceiling (Working Space)
DUCT_GREY = (108, 114, 120)
OAK_WOOD = (196, 158, 108)        # Light oak curved tables, wooden crates & gazebo planters
CAFE_WOOD = (148, 104, 66)        # Medium warm wood (wood drop-ceiling & trim)
DARK_TEAK = (78, 48, 32)
GLASS_TINT = (42, 58, 68)         # Reflective dark architectural curtain-wall glass
GLASS_INTERIOR = (98, 122, 132)   # Frosted/clear interior black-framed glass partitions
MEMBRANE_CREAM = (218, 214, 202)  # Tensile membrane canopy (front-west drop-off)
ASPHALT = (38, 40, 44)
PAVING_GREY = (86, 88, 90)        # Hex/conblock parking & courtyard paving
GRASS_NIGHT = (26, 46, 30)
HEDGE_GREEN = (22, 56, 28)        # Long manicured perimeter hedge
WARM_TUNGSTEN = (255, 198, 128)
AMBER_WINDOW = (184, 106, 44)     # Subtle night-time amber glow behind select upper windows
COOL_FLUOR = (204, 224, 220)
HAZARD_RED = (176, 32, 32)
SILVER_STEEL = (178, 182, 186)    # Stainless steel ramp handrails

# 29 Canonical F1 Rooms matching reference/dena/lantai1.jpeg
# (id, display_name, x1, x2, z1, z2, map_tint_hex, enclosed_roof)
ROOMS: list[tuple[str, str, float, float, float, float, str, bool]] = [
    ("F1_OS_West", "Outdoor Barat", -176, -104, -80, 12, "#243038", False),
    ("F1_OS_Front", "Pelataran Depan", -104, 48, 8, 86, "#27333a", False),
    ("F1_GZ_West", "Gazebo Barat", -82, -52, 44, 72, "#1c4a32", False),
    ("F1_GZ_East", "Gazebo Timur", -14, 16, 44, 72, "#1c4a32", False),
    ("F1_DS_Dean", "Dean of Senate (DS)", -96, -52, -80, -34, "#c97b18", True),
    ("F1_TL_Dean", "Toilet Dekanat", -52, -32, -80, -66, "#c9b828", True),
    ("F1_SS_Shop", "Small Shop (SS)", -96, -74, -34, 8, "#4799a8", True),
    ("F1_VD1_Office", "Vice Dean 1", -74, -52, -34, -13, "#6d787c", True),
    ("F1_VD3_Office", "Vice Dean 3", -74, -52, -13, 8, "#636e72", True),
    ("F1_DeanCorridor", "Koridor Dekanat", -52, -32, -66, 8, "#8c897e", True),
    ("F1_MR_Meeting", "Meeting Room (MR)", -32, 10, -66, -34, "#c97b18", True),
    ("F1_AR_ArchiveMid", "Archive Tengah", -32, 10, -34, -26, "#788084", True),
    ("F1_VD2_Office", "Vice Dean 2", -32, -12, -26, -12, "#6d787c", True),
    ("F1_AR_Admin", "Admin & CCTV (AR)", -32, 10, -12, 8, "#b86b18", True),
    ("F1_WS_WorkingSpace", "Working Space (WS)", 10, 48, -66, 8, "#b8b4aa", True),
    ("F1_KT_Kitchen", "Kitchen / Pantry (KT)", -32, 138, -80, -66, "#667074", True),
    ("F1_WH_North", "Warehouse Utara", 48, 66, -66, -54, "#5c666b", True),
    ("F1_TL_Mid", "Toilet Tengah", 48, 66, -54, -44, "#c9b828", True),
    ("F1_VD4_Office", "Vice Dean 4", 48, 66, -44, -28, "#6d787c", True),
    ("F1_GR_Guest", "Guest Room (GR)", 66, 98, -44, -28, "#c97b18", True),
    ("F1_ProdiTI", "Prodi TI (HE/SE/IE)", 98, 118, -66, -28, "#72828a", True),
    ("F1_ProdiSI", "Prodi SI (HS/SS/IS)", 118, 138, -66, -28, "#708088", True),
    ("F1_AR_ArchiveEast", "Archive Timur", 138, 152, -66, -28, "#6a7478", True),
    ("F1_ER1_Logistics", "Logistik (ER1)", 48, 76, -18, 10, "#4799a8", True),
    ("F1_ER2_Archive", "Arsip/Server (ER2)", 76, 104, -18, 10, "#3b8c9c", True),
    ("F1_EL_StudentExec", "BEM & BLM (EL)", 48, 104, 10, 40, "#4292a2", True),
    ("F1_PR_Musholla", "Musholla & Wudhu", 48, 74, 40, 72, "#b52828", True),
    ("F1_ST_StairsSouth", "Tangga Lt.2 (ST)", 48, 104, 72, 86, "#586066", True),
    ("F1_LR_Lecturer", "Lecturer Room (LR)", 104, 152, -18, 86, "#687276", True),
]

ROOM_SIGNS = {
    "F1_OS_West": ("OS-W", "OUTDOOR SPACE BARAT", "PANTAUAN CAM-01 & CAM-02"),
    "F1_OS_Front": ("OS-F", "PELATARAN DEPAN & GERBANG", "TERKUNCI LOCKDOWN 23:45 WITA"),
    "F1_GZ_West": ("GZ-W", "GAZEBO BARAT", "Area Diskusi Mahasiswa"),
    "F1_GZ_East": ("GZ-E", "GAZEBO TIMUR", "Area Diskusi Mahasiswa"),
    "F1_DS_Dean": ("DS", "DEAN OF THE SENATE", "Ruang Dekan / Ketua Senat"),
    "F1_TL_Dean": ("TL-D", "TOILET DEKANAT", "Restroom Sayap Utara"),
    "F1_SS_Shop": ("SS", "SMALL SHOP / KOPERASI", "TUTUP 22:00 WITA"),
    "F1_VD1_Office": ("VD1", "VICE DEAN 1 OFFICE", "Akademik & Pengajaran"),
    "F1_VD3_Office": ("VD3", "VICE DEAN 3 OFFICE", "Kemahasiswaan"),
    "F1_DeanCorridor": ("KOR-DS", "KORIDOR DEKANAT", "HARAP HENING"),
    "F1_MR_Meeting": ("MR", "MEETING ROOM", "Rapat Senat FIKOM UMI"),
    "F1_AR_ArchiveMid": ("AR-M", "ARCHIVE ROOM TENGAH", "DOKUMEN FAKULTAS"),
    "F1_VD2_Office": ("VD2", "VICE DEAN 2 OFFICE", "Keuangan & SDM"),
    "F1_AR_Admin": ("AR-ADM", "ADMINISTRATION ROOM", "POS MONITOR 16 CCTV"),
    "F1_WS_WorkingSpace": ("WS", "WORKING SPACE", "JANGAN BERKERUMUN >5 ORANG"),
    "F1_KT_Kitchen": ("KT", "KITCHEN / PANTRY", "Jalur Servis Utara"),
    "F1_WH_North": ("WH-N", "WAREHOUSE UTARA", "Panel Listrik & Logistik"),
    "F1_TL_Mid": ("TL-M", "TOILET TENGAH", "Restroom Working Space"),
    "F1_VD4_Office": ("VD4", "VICE DEAN 4 OFFICE", "Kerja Sama & Dakwah"),
    "F1_GR_Guest": ("GR", "GUEST ROOM", "Ruang Tamu FIKOM UMI"),
    "F1_ProdiTI": ("TI", "PRODI TEKNIK INFORMATIKA", "HE / SE / IE"),
    "F1_ProdiSI": ("SI", "PRODI SISTEM INFORMASI", "HS / SS / IS"),
    "F1_AR_ArchiveEast": ("AR-E", "ARCHIVE ROOM TIMUR", "PANTAUAN CAM-11 & CAM-12"),
    "F1_ER1_Logistics": ("ER1", "WAREHOUSE / LOGISTIK", "PANEL UTAMA & SEKRING"),
    "F1_ER2_Archive": ("ER2", "ARCHIVE / SERVER DARURAT", "TERMINAL EVAKUASI"),
    "F1_EL_StudentExec": ("EL", "BEM & BLM FIKOM UMI", "BATAS LEMBUR 22:00 WITA"),
    "F1_PR_Musholla": ("PR/AA", "MUSHOLLA & WUDHU", "Area Ibadah Putra/Putri"),
    "F1_ST_StairsSouth": ("ST-S", "TANGGA SELATAN", "LANTAI 2 IC-LABS — TERKUNCI"),
    "F1_LR_Lecturer": ("LR", "LECTURER ROOM", "Ruang Dosen FIKOM UMI"),
}

# 12 Thesis Tapes / Investigation Logs (EXACT IDs & rooms from LoreData.luau)
THESIS_TAPES = [
    ("TAPE_01_DEKANAT_DS", "F1_DS_Dean", -74.0, -56.0),
    ("TAPE_02_RAPAT_MR", "F1_MR_Meeting", -12.0, -50.0),
    ("TAPE_03_WD1_AKADEMIK", "F1_VD1_Office", -63.0, -24.0),
    ("TAPE_04_WD2_KEUANGAN", "F1_VD2_Office", -22.0, -19.0),
    ("TAPE_05_AR_ADMIN", "F1_AR_Admin", -14.0, -2.0),
    ("TAPE_06_WD4_KERJASAMA", "F1_VD4_Office", 57.0, -36.0),
    ("TAPE_07_PRODI_TI", "F1_ProdiTI", 108.0, -48.0),
    ("TAPE_08_PRODI_SI", "F1_ProdiSI", 128.0, -48.0),
    ("TAPE_09_ER1_LOGISTIK", "F1_ER1_Logistics", 62.0, -4.0),
    ("TAPE_10_ER2_ARSIP", "F1_ER2_Archive", 90.0, -8.0),
    ("TAPE_11_BEM_BLM_EL", "F1_EL_StudentExec", 76.0, 26.0),
    ("TAPE_12_RUANG_DOSEN_LR", "F1_LR_Lecturer", 128.0, 42.0),
]

# 3 Master Breakers (F1_ER1_Logistics, F1_WH_North, F1_KT_Kitchen)
BREAKERS = [
    ("BRK-01", "F1_ER1_Logistics", 54.0, -12.0),
    ("BRK-02", "F1_WH_North", 56.0, -61.0),
    ("BRK-03", "F1_KT_Kitchen", 4.0, -75.0),
]

# 8 Fuse Sockets
FUSE_SOCKETS = [
    ("FSOCK-01", "F1_ER1_Logistics", 54.0, -2.0),
    ("FSOCK-02", "F1_ER1_Logistics", 62.0, -14.0),
    ("FSOCK-03", "F1_ER1_Logistics", 70.0, -14.0),
    ("FSOCK-04", "F1_ER2_Archive", 82.0, -14.0),
    ("FSOCK-05", "F1_ER2_Archive", 96.0, -14.0),
    ("FSOCK-06", "F1_WH_North", 62.0, -60.0),
    ("FSOCK-07", "F1_AR_ArchiveMid", -10.0, -30.0),
    ("FSOCK-08", "F1_AR_ArchiveEast", 145.0, -46.0),
]

# 10 Fuse Item Spawns
FUSE_ITEMS = [
    ("FUSE-01", "F1_SS_Shop", -85.0, -12.0),
    ("FUSE-02", "F1_ProdiTI", 106.0, -36.0),
    ("FUSE-03", "F1_ProdiSI", 126.0, -36.0),
    ("FUSE-04", "F1_LR_Lecturer", 136.0, 12.0),
    ("FUSE-05", "F1_EL_StudentExec", 62.0, 32.0),
    ("FUSE-06", "F1_ER1_Logistics", 70.0, 2.0),
    ("FUSE-07", "F1_ER2_Archive", 98.0, 4.0),
    ("FUSE-08", "F1_WH_North", 52.0, -58.0),
    ("FUSE-09", "F1_AR_ArchiveMid", -24.0, -30.0),
    ("FUSE-10", "F1_AR_ArchiveEast", 145.0, -58.0),
]

# 28 Hiding Lockers across offices, prodi, admin, BEM, LR, ER1/ER2, WS, SS
LOCKERS = [
    ("LOCK-01", "F1_DS_Dean", -92.0, -72.0, 90),
    ("LOCK-02", "F1_DS_Dean", -92.0, -44.0, 90),
    ("LOCK-03", "F1_SS_Shop", -92.0, -24.0, 90),
    ("LOCK-04", "F1_SS_Shop", -92.0, 0.0, 90),
    ("LOCK-05", "F1_VD1_Office", -56.0, -28.0, -90),
    ("LOCK-06", "F1_VD3_Office", -56.0, 2.0, -90),
    ("LOCK-07", "F1_DeanCorridor", -36.0, -56.0, -90),
    ("LOCK-08", "F1_MR_Meeting", -28.0, -58.0, 90),
    ("LOCK-09", "F1_MR_Meeting", 6.0, -40.0, -90),
    ("LOCK-10", "F1_VD2_Office", -28.0, -18.0, 90),
    ("LOCK-11", "F1_AR_Admin", 6.0, -4.0, -90),
    ("LOCK-12", "F1_WS_WorkingSpace", 12.0, -36.0, 90),
    ("LOCK-13", "F1_WS_WorkingSpace", 42.0, -10.0, -90),
    ("LOCK-14", "F1_KT_Kitchen", 22.0, -76.0, 0),
    ("LOCK-15", "F1_KT_Kitchen", 78.0, -76.0, 0),
    ("LOCK-16", "F1_WH_North", 62.0, -63.0, -90),
    ("LOCK-17", "F1_VD4_Office", 52.0, -32.0, 90),
    ("LOCK-18", "F1_GR_Guest", 94.0, -36.0, -90),
    ("LOCK-19", "F1_ProdiTI", 101.0, -58.0, 90),
    ("LOCK-20", "F1_ProdiSI", 135.0, -58.0, -90),
    ("LOCK-21", "F1_AR_ArchiveEast", 148.0, -34.0, -90),
    ("LOCK-22", "F1_ER1_Logistics", 52.0, 4.0, 90),
    ("LOCK-23", "F1_ER2_Archive", 100.0, -4.0, -90),
    ("LOCK-24", "F1_EL_StudentExec", 52.0, 20.0, 90),
    ("LOCK-25", "F1_EL_StudentExec", 98.0, 34.0, -90),
    ("LOCK-26", "F1_LR_Lecturer", 148.0, -8.0, -90),
    ("LOCK-27", "F1_LR_Lecturer", 148.0, 32.0, -90),
    ("LOCK-28", "F1_LR_Lecturer", 148.0, 74.0, -90),
]

# 12 Under-Desk Hiding Spots
UNDER_DESKS = [
    ("DESK-01", "F1_DS_Dean", -74.0, -68.0),
    ("DESK-02", "F1_MR_Meeting", -12.0, -44.0),
    ("DESK-03", "F1_VD1_Office", -64.0, -20.0),
    ("DESK-04", "F1_VD2_Office", -20.0, -18.0),
    ("DESK-05", "F1_VD3_Office", -64.0, -2.0),
    ("DESK-06", "F1_AR_Admin", -14.0, 2.0),
    ("DESK-07", "F1_WS_WorkingSpace", 28.0, -16.0),
    ("DESK-08", "F1_VD4_Office", 58.0, -39.0),
    ("DESK-09", "F1_ProdiTI", 108.0, -56.0),
    ("DESK-10", "F1_ProdiSI", 128.0, -56.0),
    ("DESK-11", "F1_EL_StudentExec", 78.0, 22.0),
    ("DESK-12", "F1_LR_Lecturer", 124.0, 24.0),
]

# 16 CCTV Cameras mapped 1:1 to orange dots 01..16 on reference/dena/lantai1.jpeg
# (cam_id, room, x, z, look_x, look_z)
CCTV_CAMERAS = [
    ("CAM-01", "F1_OS_West", -107.0, -78.0, -148.0, -36.0),
    ("CAM-02", "F1_OS_West", -107.0, -68.0, -146.0, -12.0),
    ("CAM-03", "F1_SS_Shop", -77.0, -31.0, -90.0, -4.0),
    ("CAM-04", "F1_DeanCorridor", -50.0, -63.0, -42.0, -10.0),
    ("CAM-05", "F1_MR_Meeting", 7.0, -63.0, -22.0, -42.0),
    ("CAM-06", "F1_AR_Admin", -10.0, -23.0, -20.0, 2.0),
    ("CAM-07", "F1_WS_WorkingSpace", 34.0, -63.0, 30.0, -18.0),
    ("CAM-08", "F1_KT_Kitchen", 134.0, -76.0, 30.0, -73.0),
    ("CAM-09", "F1_ER1_Logistics", 46.0, -14.0, 68.0, -2.0),
    ("CAM-10", "F1_LR_Lecturer", 124.0, -22.0, 128.0, 24.0),
    ("CAM-11", "F1_AR_ArchiveEast", 149.0, -31.0, 118.0, -24.0),
    ("CAM-12", "F1_AR_ArchiveEast", 149.0, -63.0, 144.0, -34.0),
    ("CAM-13", "F1_LR_Lecturer", 107.0, 82.0, 132.0, 28.0),
    ("CAM-14", "F1_LR_Lecturer", 149.0, 82.0, 122.0, 26.0),
    ("CAM-15", "F1_OS_Front", 42.0, 74.0, 8.0, 48.0),
    ("CAM-16", "F1_OS_Front", 42.0, 82.0, -38.0, 62.0),
]

# 20 Non-overlapping lobby SpawnLocations in F1_WS_WorkingSpace (4x5 grid)
SPAWN_POSITIONS: list[tuple[float, float, float]] = [
    (16.0 + col * 6.5, 0.5, -56.0 + row * 6.5) for row in range(4) for col in range(5)
]

# 2 Final Exit Shutters (South OS_Front Gate & West OS_West Gate)
EXIT_SHUTTERS = [
    ("EXIT-01", "F1_OS_Front", -32.0, 85.0, 24.0, 12.0, 0),
    ("EXIT-02", "F1_OS_West", -175.0, -34.0, 24.0, 12.0, 90),
]

# Emergency Terminal (FikomRadioConsole tag preserved) & CCTV Monitor Terminal
RADIO_CONSOLE = ("RADIO-FIKOM-FM", "F1_ER2_Archive", 88.0, 2.0)
CCTV_TERMINAL = ("CCTV_TERMINAL", "F1_AR_Admin", -12.0, 4.0)

# Safe Zones
SAFE_ZONES = [
    ("SAFE_LOBBY", "F1_WS_WorkingSpace", "Lobby", 29.0, -44.0, 32.0, 30.0),
    ("SAFE_EXTRACTION", "F1_OS_Front", "Extraction", -32.0, 70.0, 38.0, 24.0),
]

# 24 Interior Doors: (id, room, x, z, width, rot_y)
DOORS = [
    ("DOOR-01", "F1_DS_Dean", -52.0, -52.0, 8.0, 90),
    ("DOOR-02", "F1_TL_Dean", -42.0, -66.0, 6.0, 0),
    ("DOOR-03", "F1_SS_Shop", -84.0, 8.0, 7.0, 0),
    ("DOOR-04", "F1_VD1_Office", -52.0, -24.0, 6.0, 90),
    ("DOOR-05", "F1_VD3_Office", -52.0, -2.0, 6.0, 90),
    ("DOOR-06", "F1_DeanCorridor", -42.0, 8.0, 10.0, 0),
    ("DOOR-07", "F1_MR_Meeting", -32.0, -50.0, 8.0, 90),
    ("DOOR-08", "F1_VD2_Office", -32.0, -18.0, 6.0, 90),
    ("DOOR-09", "F1_AR_Admin", -2.0, 8.0, 8.0, 0),
    ("DOOR-10", "F1_WS_WorkingSpace", 28.0, 8.0, 12.0, 0),
    ("DOOR-11", "F1_KT_Kitchen", 28.0, -66.0, 8.0, 0),
    ("DOOR-12", "F1_WH_North", 56.0, -54.0, 6.0, 0),
    ("DOOR-13", "F1_TL_Mid", 48.0, -49.0, 5.0, 90),
    ("DOOR-14", "F1_VD4_Office", 56.0, -28.0, 6.0, 0),
    ("DOOR-15", "F1_GR_Guest", 82.0, -28.0, 8.0, 0),
    ("DOOR-16", "F1_ProdiTI", 108.0, -28.0, 8.0, 0),
    ("DOOR-17", "F1_ProdiSI", 128.0, -28.0, 8.0, 0),
    ("DOOR-18", "F1_AR_ArchiveEast", 145.0, -28.0, 6.0, 0),
    ("DOOR-19", "F1_ER1_Logistics", 48.0, -4.0, 8.0, 90),
    ("DOOR-20", "F1_ER2_Archive", 76.0, -4.0, 8.0, 90),
    ("DOOR-21", "F1_EL_StudentExec", 76.0, 10.0, 8.0, 0),
    ("DOOR-22", "F1_PR_Musholla", 48.0, 56.0, 8.0, 90),
    ("DOOR-23", "F1_LR_Lecturer", 124.0, -18.0, 10.0, 0),
    ("DOOR-24", "F1_ST_StairsSouth", 48.0, 78.0, 8.0, 90),
]

# 64 Bidirectional Waypoints covering ALL 29 canonical F1 rooms (100% connected!)
WAYPOINT_DEFS: list[tuple[str, str, float, float, list[str]]] = [
    ("WP_OSW_N", "F1_OS_West", -138, -56, ["WP_OSW_M", "WP_OSW_EXIT"]),
    ("WP_OSW_EXIT", "F1_OS_West", -166, -34, ["WP_OSW_N", "WP_OSW_S"]),
    ("WP_OSW_M", "F1_OS_West", -124, -24, ["WP_OSW_N", "WP_OSW_S"]),
    ("WP_OSW_S", "F1_OS_West", -118, 22, ["WP_OSW_M", "WP_OSW_EXIT", "WP_OSF_W"]),
    ("WP_OSF_W", "F1_OS_Front", -84, 24, ["WP_OSW_S", "WP_SS_C", "WP_GZ_W", "WP_OSF_MID"]),
    ("WP_OSF_MID", "F1_OS_Front", -40, 24, ["WP_OSF_W", "WP_DNC_S", "WP_OSF_GATE", "WP_OSF_E"]),
    ("WP_OSF_GATE", "F1_OS_Front", -32, 68, ["WP_OSF_MID", "WP_GZ_W", "WP_GZ_E"]),
    ("WP_GZ_W", "F1_GZ_West", -67, 58, ["WP_OSF_W", "WP_OSF_GATE"]),
    ("WP_GZ_E", "F1_GZ_East", 1, 58, ["WP_OSF_GATE", "WP_OSF_E"]),
    ("WP_OSF_E", "F1_OS_Front", 28, 24, ["WP_OSF_MID", "WP_GZ_E", "WP_WS_S", "WP_AR_ADM", "WP_PR_DOOR", "WP_ST_DOOR"]),
    ("WP_PR_DOOR", "F1_OS_Front", 38, 56, ["WP_OSF_E", "WP_PR_C", "WP_ST_DOOR"]),
    ("WP_ST_DOOR", "F1_OS_Front", 38, 78, ["WP_OSF_E", "WP_PR_DOOR", "WP_ST_C"]),
    ("WP_DS_C", "F1_DS_Dean", -72, -56, ["WP_DNC_N"]),
    ("WP_TL_D", "F1_TL_Dean", -42, -72, ["WP_DNC_N", "WP_KT_W"]),
    ("WP_DNC_N", "F1_DeanCorridor", -42, -52, ["WP_DS_C", "WP_TL_D", "WP_MR_W", "WP_DNC_M"]),
    ("WP_DNC_M", "F1_DeanCorridor", -42, -24, ["WP_DNC_N", "WP_VD1_C", "WP_VD2_C", "WP_DNC_S"]),
    ("WP_DNC_S", "F1_DeanCorridor", -42, -2, ["WP_DNC_M", "WP_VD3_C", "WP_OSF_MID"]),
    ("WP_SS_C", "F1_SS_Shop", -84, -8, ["WP_OSF_W"]),
    ("WP_VD1_C", "F1_VD1_Office", -63, -24, ["WP_DNC_M"]),
    ("WP_VD3_C", "F1_VD3_Office", -63, -2, ["WP_DNC_S"]),
    ("WP_MR_W", "F1_MR_Meeting", -24, -50, ["WP_DNC_N", "WP_MR_C"]),
    ("WP_MR_C", "F1_MR_Meeting", -8, -50, ["WP_MR_W", "WP_KT_W"]),
    ("WP_AR_MID", "F1_AR_ArchiveMid", -12, -30, ["WP_VD2_C"]),
    ("WP_VD2_C", "F1_VD2_Office", -22, -18, ["WP_DNC_M", "WP_AR_MID", "WP_AR_ADM"]),
    ("WP_AR_ADM", "F1_AR_Admin", -10, -2, ["WP_VD2_C", "WP_OSF_E", "WP_WS_S"]),
    ("WP_WS_N", "F1_WS_WorkingSpace", 28, -52, ["WP_KT_C", "WP_WS_C", "WP_TL_M"]),
    ("WP_WS_C", "F1_WS_WorkingSpace", 28, -24, ["WP_WS_N", "WP_WS_E", "WP_WS_S", "WP_ER1_W"]),
    ("WP_WS_S", "F1_WS_WorkingSpace", 28, -2, ["WP_WS_C", "WP_AR_ADM", "WP_OSF_E"]),
    ("WP_WS_E", "F1_WS_WorkingSpace", 62, -22, ["WP_WS_C", "WP_VD4_C", "WP_GR_C", "WP_HALL_E", "WP_ER1_W"]),
    ("WP_KT_W", "F1_KT_Kitchen", -12, -73, ["WP_TL_D", "WP_MR_C", "WP_KT_C"]),
    ("WP_KT_C", "F1_KT_Kitchen", 28, -73, ["WP_KT_W", "WP_WS_N", "WP_KT_E"]),
    ("WP_KT_E", "F1_KT_Kitchen", 88, -73, ["WP_KT_C", "WP_WH_N", "WP_KT_FAR"]),
    ("WP_KT_FAR", "F1_KT_Kitchen", 128, -73, ["WP_KT_E", "WP_PRODI_SI"]),
    ("WP_WH_N", "F1_WH_North", 56, -60, ["WP_KT_E", "WP_TL_M"]),
    ("WP_TL_M", "F1_TL_Mid", 56, -49, ["WP_WS_N", "WP_WH_N", "WP_VD4_C"]),
    ("WP_VD4_C", "F1_VD4_Office", 56, -36, ["WP_TL_M", "WP_WS_E"]),
    ("WP_GR_C", "F1_GR_Guest", 82, -36, ["WP_WS_E", "WP_HALL_E"]),
    ("WP_HALL_E", "F1_WS_WorkingSpace", 108, -22, ["WP_WS_E", "WP_GR_C", "WP_PRODI_TI", "WP_PRODI_SI", "WP_LR_N"]),
    ("WP_PRODI_TI", "F1_ProdiTI", 108, -48, ["WP_HALL_E", "WP_PRODI_SI"]),
    ("WP_PRODI_SI", "F1_ProdiSI", 128, -48, ["WP_HALL_E", "WP_PRODI_TI", "WP_KT_FAR", "WP_AR_E"]),
    ("WP_AR_E", "F1_AR_ArchiveEast", 145, -48, ["WP_PRODI_SI", "WP_LR_N"]),
    ("WP_ER1_W", "F1_ER1_Logistics", 56, -4, ["WP_WS_C", "WP_WS_E", "WP_ER2_C"]),
    ("WP_ER2_C", "F1_ER2_Archive", 90, -4, ["WP_ER1_W", "WP_EL_C"]),
    ("WP_EL_C", "F1_EL_StudentExec", 76, 24, ["WP_ER2_C", "WP_EL_E", "WP_PR_C"]),
    ("WP_EL_E", "F1_EL_StudentExec", 96, 24, ["WP_EL_C", "WP_LR_M"]),
    ("WP_PR_C", "F1_PR_Musholla", 60, 56, ["WP_PR_DOOR", "WP_EL_C", "WP_ST_C"]),
    ("WP_ST_C", "F1_ST_StairsSouth", 74, 78, ["WP_ST_DOOR", "WP_PR_C", "WP_LR_S"]),
    ("WP_LR_N", "F1_LR_Lecturer", 126, -6, ["WP_HALL_E", "WP_AR_E", "WP_LR_M"]),
    ("WP_LR_M", "F1_LR_Lecturer", 126, 28, ["WP_LR_N", "WP_EL_E", "WP_LR_S"]),
    ("WP_LR_S", "F1_LR_Lecturer", 126, 68, ["WP_LR_M", "WP_ST_C"]),
    # Extra 12 tactical patrol/flank waypoints for 62 total nodes (20P smooth AI navigation!)
    ("WP_OSW_SW", "F1_OS_West", -156, 2, ["WP_OSW_EXIT", "WP_OSW_S"]),
    ("WP_OSW_NW", "F1_OS_West", -156, -70, ["WP_OSW_N", "WP_OSW_EXIT"]),
    ("WP_OSF_GZN", "F1_OS_Front", -32, 42, ["WP_OSF_MID", "WP_OSF_GATE"]),
    ("WP_GZ_WS", "F1_GZ_West", -67, 70, ["WP_GZ_W", "WP_OSF_GATE"]),
    ("WP_GZ_ES", "F1_GZ_East", 1, 70, ["WP_GZ_E", "WP_OSF_GATE"]),
    ("WP_DS_W", "F1_DS_Dean", -86, -56, ["WP_DS_C"]),
    ("WP_WS_NE", "F1_WS_WorkingSpace", 38, -52, ["WP_WS_N", "WP_WS_C"]),
    ("WP_WS_SW", "F1_WS_WorkingSpace", 18, -12, ["WP_WS_C", "WP_WS_S", "WP_AR_ADM"]),
    ("WP_KT_M", "F1_KT_Kitchen", 58, -73, ["WP_KT_C", "WP_KT_E"]),
    ("WP_ER1_E", "F1_ER1_Logistics", 68, -4, ["WP_ER1_W", "WP_ER2_C"]),
    ("WP_EL_W", "F1_EL_StudentExec", 58, 24, ["WP_EL_C"]),
    ("WP_LR_SE", "F1_LR_Lecturer", 142, 68, ["WP_LR_S", "WP_LR_M"]),
]

# Enforce symmetry automatically
_WP_MAP: dict[str, set[str]] = {w[0]: set(w[4]) for w in WAYPOINT_DEFS}
for wid, _, _, _, nbrs in WAYPOINT_DEFS:
    for n in list(nbrs):
        if n in _WP_MAP:
            _WP_MAP[n].add(wid)
WAYPOINTS = [
    (w[0], w[1], w[2], w[3], sorted(_WP_MAP[w[0]])) for w in WAYPOINT_DEFS
]


# ---------------------------------------------------------------------------
# XML Helpers
# ---------------------------------------------------------------------------


def encode_tags(tags: list[str]) -> str:
    return base64.b64encode(b"\x00".join(t.encode("utf-8") for t in tags)).decode("ascii")


def rot_x(deg: float) -> tuple[float, ...]:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (1.0, 0.0, 0.0, 0.0, c, -s, 0.0, s, c)


def rot_y(deg: float) -> tuple[float, ...]:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (c, 0.0, s, 0.0, 1.0, 0.0, -s, 0.0, c)


def rot_z(deg: float) -> tuple[float, ...]:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (c, -s, 0.0, s, c, 0.0, 0.0, 0.0, 1.0)


def mat_mul(a: tuple[float, ...], b: tuple[float, ...]) -> tuple[float, ...]:
    return (
        a[0] * b[0] + a[1] * b[3] + a[2] * b[6],
        a[0] * b[1] + a[1] * b[4] + a[2] * b[7],
        a[0] * b[2] + a[1] * b[5] + a[2] * b[8],
        a[3] * b[0] + a[4] * b[3] + a[5] * b[6],
        a[3] * b[1] + a[4] * b[4] + a[5] * b[7],
        a[3] * b[2] + a[4] * b[5] + a[5] * b[8],
        a[6] * b[0] + a[7] * b[3] + a[8] * b[6],
        a[6] * b[1] + a[7] * b[4] + a[8] * b[7],
        a[6] * b[2] + a[7] * b[5] + a[8] * b[8],
    )


def rot_xyz(rx_deg: float, ry_deg: float, rz_deg: float) -> tuple[float, ...]:
    return mat_mul(rot_y(ry_deg), mat_mul(rot_x(rx_deg), rot_z(rz_deg)))


def cf_point(
    origin: tuple[float, float, float],
    rot: tuple[float, ...],
    local: tuple[float, float, float],
) -> tuple[float, float, float]:
    lx, ly, lz = local
    return (
        origin[0] + rot[0] * lx + rot[1] * ly + rot[2] * lz,
        origin[1] + rot[3] * lx + rot[4] * ly + rot[5] * lz,
        origin[2] + rot[6] * lx + rot[7] * ly + rot[8] * lz,
    )


def look_at(px: float, py: float, pz: float, tx: float, ty: float, tz: float) -> tuple[float, ...]:
    fx, fy, fz = tx - px, ty - py, tz - pz
    fl = math.sqrt(fx * fx + fy * fy + fz * fz) or 1.0
    bx, by, bz = -fx / fl, -fy / fl, -fz / fl
    rx, ry, rz = bz, 0.0, -bx
    rl = math.sqrt(rx * rx + rz * rz)
    rx, rz = (1.0, 0.0) if rl < 1e-4 else (rx / rl, rz / rl)
    ux = by * rz - bz * ry
    uy = bz * rx - bx * rz
    uz = bx * ry - by * rx
    return (rx, ux, bx, ry, uy, by, rz, uz, bz)


@dataclass
class Refs:
    n: int = 0

    def next(self) -> str:
        self.n += 1
        return f"RBX{self.n:06d}"


@dataclass
class Stats:
    parts: int = 0
    tags: dict[str, int] = field(default_factory=dict)
    guis: int = 0
    lights: int = 0

    def add(self, tags: list[str] | None = None):
        self.parts += 1
        if tags:
            for t in tags:
                self.tags[t] = self.tags.get(t, 0) + 1


def p_str(p: ET.Element, k: str, v: str):
    ET.SubElement(p, "string", {"name": k}).text = v


def p_bool(p: ET.Element, k: str, v: bool):
    ET.SubElement(p, "bool", {"name": k}).text = "true" if v else "false"


def p_flt(p: ET.Element, k: str, v: float):
    ET.SubElement(p, "float", {"name": k}).text = f"{v:.4f}"


def p_int(p: ET.Element, k: str, v: int):
    ET.SubElement(p, "int", {"name": k}).text = str(v)


def p_tok(p: ET.Element, k: str, v: int):
    ET.SubElement(p, "token", {"name": k}).text = str(v)


def p_vec2(p: ET.Element, k: str, x: float, y: float):
    el = ET.SubElement(p, "Vector2", {"name": k})
    ET.SubElement(el, "X").text = f"{x:.1f}"
    ET.SubElement(el, "Y").text = f"{y:.1f}"


def p_vec3(p: ET.Element, k: str, x: float, y: float, z: float):
    el = ET.SubElement(p, "Vector3", {"name": k})
    ET.SubElement(el, "X").text = f"{x:.3f}"
    ET.SubElement(el, "Y").text = f"{y:.3f}"
    ET.SubElement(el, "Z").text = f"{z:.3f}"


def p_col3(p: ET.Element, k: str, r: int, g: int, b: int):
    el = ET.SubElement(p, "Color3", {"name": k})
    ET.SubElement(el, "R").text = f"{r / 255.0:.4f}"
    ET.SubElement(el, "G").text = f"{g / 255.0:.4f}"
    ET.SubElement(el, "B").text = f"{b / 255.0:.4f}"


def p_cf(p: ET.Element, k: str, x: float, y: float, z: float, r: tuple[float, ...] | None = None):
    cf = ET.SubElement(p, "CoordinateFrame", {"name": k})
    ET.SubElement(cf, "X").text = f"{x:.3f}"
    ET.SubElement(cf, "Y").text = f"{y:.3f}"
    ET.SubElement(cf, "Z").text = f"{z:.3f}"
    m = r or (1, 0, 0, 0, 1, 0, 0, 0, 1)
    for lbl, val in zip(("R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22"), m):
        ET.SubElement(cf, lbl).text = f"{val:.4f}"


def folder(parent: ET.Element, refs: Refs, name: str) -> ET.Element:
    it = ET.SubElement(parent, "Item", {"class": "Folder", "referent": refs.next()})
    p_str(ET.SubElement(it, "Properties"), "Name", name)
    return it


def part(
    parent: ET.Element,
    refs: Refs,
    st: Stats,
    name: str,
    pos: tuple[float, float, float],
    size: tuple[float, float, float],
    rgb: tuple[int, int, int],
    mat: str = "Concrete",
    *,
    cls: str = "Part",
    rot: tuple[float, ...] | None = None,
    collide: bool = True,
    shadow: bool | None = None,
    anchored: bool = True,
    massless: bool = False,
    trans: float = 0.0,
    refl: float = 0.0,
    tags: list[str] | None = None,
) -> ET.Element:
    it = ET.SubElement(parent, "Item", {"class": cls, "referent": refs.next()})
    pr = ET.SubElement(it, "Properties")
    p_str(pr, "Name", name)
    p_bool(pr, "Anchored", anchored)
    p_bool(pr, "CanCollide", collide)
    p_bool(pr, "CanQuery", collide or bool(tags))
    p_bool(pr, "CanTouch", bool(tags) or cls == "SpawnLocation")
    p_bool(pr, "CastShadow", collide if shadow is None else shadow)
    if massless:
        p_bool(pr, "Massless", True)
    p_cf(pr, "CFrame", pos[0], pos[1], pos[2], rot)
    p_vec3(pr, "size", size[0], size[1], size[2])
    p_tok(pr, "Material", MAT.get(mat, MAT["Concrete"]))
    p_flt(pr, "Transparency", trans)
    p_flt(pr, "Reflectance", refl)
    p_tok(pr, "TopSurface", 0)
    p_tok(pr, "BottomSurface", 0)
    r, g, b = rgb
    packed = (0xFF << 24) | (max(0, min(255, r)) << 16) | (max(0, min(255, g)) << 8) | max(0, min(255, b))
    ET.SubElement(pr, "Color3uint8", {"name": "Color3uint8"}).text = str(packed)
    if cls == "SpawnLocation":
        p_bool(pr, "Neutral", True)
        p_int(pr, "Duration", 0)
        p_bool(pr, "Enabled", True)
    if tags:
        ET.SubElement(pr, "BinaryString", {"name": "Tags"}).text = encode_tags(tags)
    st.add(tags)
    return it


def sign_gui(
    host: ET.Element,
    refs: Refs,
    st: Stats,
    face: str,
    title: str,
    sub: str = "",
    bg: tuple[int, int, int] = (14, 38, 28),
    fg: tuple[int, int, int] = (242, 236, 220),
    acc: tuple[int, int, int] = UMI_GOLD,
):
    sg = ET.SubElement(host, "Item", {"class": "SurfaceGui", "referent": refs.next()})
    sp = ET.SubElement(sg, "Properties")
    p_str(sp, "Name", "SignGui")
    p_bool(sp, "AlwaysOnTop", False)
    p_tok(sp, "Face", NORMAL_ID.get(face, NORMAL_ID["Front"]))
    p_flt(sp, "LightInfluence", 0.0)
    p_flt(sp, "MaxDistance", 95.0)
    # Match CanvasSize 1:1 to physical host face dimensions so text NEVER stretches!
    host_props = host.find("Properties")
    sz_el = host_props.find("Vector3[@name='size']") if host_props is not None else None
    fw, fh = 12.0, 6.0
    if sz_el is not None:
        hx = float((sz_el.findtext("X") or "12").strip())
        hy = float((sz_el.findtext("Y") or "6").strip())
        hz = float((sz_el.findtext("Z") or "1").strip())
        if face in ("Left", "Right"):
            fw, fh = hz, hy
        elif face in ("Top", "Bottom"):
            fw, fh = hx, hz
        else:
            fw, fh = hx, hy
    cw = max(256, min(2048, int(round(fw * 52.0))))
    ch = max(128, min(2048, int(round(fh * 52.0))))
    p_tok(sp, "SizingMode", 0)  # Enum.SurfaceGuiSizingMode.FixedSize -> honors exact CanvasSize
    p_vec2(sp, "CanvasSize", float(cw), float(ch))
    lbl = ET.SubElement(sg, "Item", {"class": "TextLabel", "referent": refs.next()})
    lp = ET.SubElement(lbl, "Properties")
    p_str(lp, "Name", "TitleLabel")
    p_str(lp, "Text", title)
    p_bool(lp, "TextScaled", True)
    p_bool(lp, "TextWrapped", True)
    p_tok(lp, "Font", FONT["GothamBold"])
    p_col3(lp, "BackgroundColor3", *bg)
    p_flt(lp, "BackgroundTransparency", 0.05)
    p_col3(lp, "TextColor3", *fg)
    sz = ET.SubElement(lp, "UDim2", {"name": "Size"})
    ET.SubElement(sz, "XS").text = "1"; ET.SubElement(sz, "XO").text = "0"
    ET.SubElement(sz, "YS").text = "0.62" if sub else "1"; ET.SubElement(sz, "YO").text = "0"
    if sub:
        sb = ET.SubElement(sg, "Item", {"class": "TextLabel", "referent": refs.next()})
        sbp = ET.SubElement(sb, "Properties")
        p_str(sbp, "Name", "SubtitleLabel")
        p_str(sbp, "Text", sub)
        p_bool(sbp, "TextScaled", True)
        p_bool(sbp, "TextWrapped", True)
        p_tok(sbp, "Font", FONT["RobotoMono"])
        p_col3(sbp, "BackgroundColor3", *bg)
        p_flt(sbp, "BackgroundTransparency", 0.05)
        p_col3(sbp, "TextColor3", *acc)
        ps = ET.SubElement(sbp, "UDim2", {"name": "Position"})
        ET.SubElement(ps, "XS").text = "0"; ET.SubElement(ps, "XO").text = "0"
        ET.SubElement(ps, "YS").text = "0.62"; ET.SubElement(ps, "YO").text = "0"
        ssz = ET.SubElement(sbp, "UDim2", {"name": "Size"})
        ET.SubElement(ssz, "XS").text = "1"; ET.SubElement(ssz, "XO").text = "0"
        ET.SubElement(ssz, "YS").text = "0.38"; ET.SubElement(ssz, "YO").text = "0"
    st.guis += 1


def point_light(
    host: ET.Element,
    refs: Refs,
    st: Stats,
    rgb: tuple[int, int, int],
    bright: float,
    rng: float,
    shadows: bool = False,
):
    lt = ET.SubElement(host, "Item", {"class": "PointLight", "referent": refs.next()})
    pr = ET.SubElement(lt, "Properties")
    p_str(pr, "Name", "FixtureLight")
    p_col3(pr, "Color", *rgb)
    p_flt(pr, "Brightness", bright)
    p_flt(pr, "Range", rng)
    p_bool(pr, "Shadows", shadows)
    p_bool(pr, "Enabled", True)
    st.lights += 1


def wall_with_doors(
    parent: ET.Element,
    refs: Refs,
    st: Stats,
    prefix: str,
    axis: str,
    fixed: float,
    start: float,
    end: float,
    rgb: tuple[int, int, int],
    mat: str,
    doors: list[tuple[float, float]],
    door_h: float = 9.5,
    h: float = CLEAR_H,
):
    cur = start
    idx = 0
    for dc, dw in sorted(doors, key=lambda x: x[0]):
        d1, d2 = max(start, dc - dw / 2.0), min(end, dc + dw / 2.0)
        if d1 - cur > 0.4:
            ln, mid = d1 - cur, (cur + d1) / 2.0
            pos = (mid, h / 2.0, fixed) if axis == "X" else (fixed, h / 2.0, mid)
            sz = (ln, h, WALL_T) if axis == "X" else (WALL_T, h, ln)
            part(parent, refs, st, f"{prefix}_W{idx}", pos, sz, rgb, mat)
            idx += 1
        lh = h - door_h
        if lh > 0.4:
            mid = (d1 + d2) / 2.0
            pos = (mid, door_h + lh / 2.0, fixed) if axis == "X" else (fixed, door_h + lh / 2.0, mid)
            sz = (d2 - d1, lh, WALL_T) if axis == "X" else (WALL_T, lh, d2 - d1)
            part(parent, refs, st, f"{prefix}_L{idx}", pos, sz, rgb, mat)
        cur = d2
    if end - cur > 0.4:
        ln, mid = end - cur, (cur + end) / 2.0
        pos = (mid, h / 2.0, fixed) if axis == "X" else (fixed, h / 2.0, mid)
        sz = (ln, h, WALL_T) if axis == "X" else (WALL_T, h, ln)
        part(parent, refs, st, f"{prefix}_W{idx}", pos, sz, rgb, mat)


# ---------------------------------------------------------------------------
# Architectural & Furniture Builders (Industrial-Modern UMI Detail!)
# ---------------------------------------------------------------------------


def build_glass_partition(
    f1: ET.Element,
    refs: Refs,
    st: Stats,
    name: str,
    x1: float,
    z1: float,
    x2: float,
    z2: float,
    sticker: str = "",
    door_gap: tuple[float, float] | None = None,
):
    """Authentic FIKOM black-aluminum framed glass partition with doorway cutout & frosted lettering."""
    is_x = abs(x2 - x1) > abs(z2 - z1)
    spans: list[tuple[float, float]] = []
    p0, p1 = (min(x1, x2), max(x1, x2)) if is_x else (min(z1, z2), max(z1, z2))
    fixed = (z1 + z2) / 2.0 if is_x else (x1 + x2) / 2.0
    if door_gap is not None:
        dc, dw = door_gap
        g0, g1 = max(p0, dc - dw / 2.0), min(p1, dc + dw / 2.0)
        if g0 - p0 > 1.2:
            spans.append((p0, g0))
        if p1 - g1 > 1.2:
            spans.append((g1, p1))
        # Glass transom above doorway
        gm, gl = (g0 + g1) / 2.0, g1 - g0
        pos_t = (gm, 10.6, fixed) if is_x else (fixed, 10.6, gm)
        sz_t = (gl, 1.8, 0.35) if is_x else (0.35, 1.8, gl)
        part(f1, refs, st, f"{name}_Transom", pos_t, sz_t, GLASS_INTERIOR, "Glass", collide=False, shadow=False, trans=0.52, refl=0.14)
    else:
        spans.append((p0, p1))

    for si, (a, b) in enumerate(spans):
        ln = b - a
        mid = (a + b) / 2.0
        pos = lambda y: (mid, y, fixed) if is_x else (fixed, y, mid)
        sz = lambda h, t: (ln, h, t) if is_x else (t, h, ln)
        part(f1, refs, st, f"{name}_Glass{si}", pos(5.6), sz(9.6, 0.32), GLASS_INTERIOR, "Glass", shadow=False, trans=0.56, refl=0.14)
        part(f1, refs, st, f"{name}_FrameBot{si}", pos(0.5), sz(1.0, 0.6), STEEL_BLACK, "Metal", shadow=False)
        part(f1, refs, st, f"{name}_FrameMid{si}", pos(5.4), sz(0.35, 0.55), STEEL_BLACK, "Metal", collide=False, shadow=False)
        part(f1, refs, st, f"{name}_FrameTop{si}", pos(10.6), sz(0.6, 0.6), STEEL_BLACK, "Metal", shadow=False)
        if sticker and si == 0 and ln >= 4.0:
            strip = part(f1, refs, st, f"{name}_Frost", pos(4.6), sz(1.5, 0.4), (218, 224, 228), "SmoothPlastic", collide=False, shadow=False, trans=0.25)
            sign_gui(strip, refs, st, "Back" if is_x else "Right", sticker, "", (214, 220, 224), STEEL_BLACK, STEEL_BLACK)
        mullions = max(1, int(ln / 7.5))
        for i in range(mullions + 1):
            c = a + ln * (i / mullions)
            mpos = (c, 5.6, fixed) if is_x else (fixed, 5.6, c)
            part(f1, refs, st, f"{name}_Mul{si}_{i}", mpos, (0.42, 10.2, 0.6), STEEL_BLACK, "Metal", collide=False, shadow=False)


def build_gazebo(f1: ET.Element, refs: Refs, st: Stats, name: str, cx: float, cz: float, w: float = 24.0, d: float = 20.0):
    """Authentic FIKOM UMI Industrial Gazebo (Gazebo-1536x864.jpg & pratinjau_v5):
    Concrete plinth, double matte-black steel posts, slatted flat black steel roof,
    vertical light-oak corner planters with snake-plants, oak benches & warm downlight."""
    part(f1, refs, st, f"{name}_Plinth", (cx, 0.45, cz), (w, 0.9, d), PAVING_GREY, "Concrete")
    # 4 main corner steel posts + paired inner slender steel posts (signature FIKOM gazebo detail!)
    for dx in (-1, 1):
        for dz in (-1, 1):
            px, pz = cx + dx * (w / 2 - 1.4), cz + dz * (d / 2 - 1.4)
            part(f1, refs, st, f"{name}_ColA_{dx}_{dz}", (px, 5.6, pz), (0.75, 9.6, 0.75), STEEL_BLACK, "Metal", shadow=False)
            part(f1, refs, st, f"{name}_ColB_{dx}_{dz}", (px - dx * 1.4, 5.6, pz), (0.45, 9.6, 0.45), STEEL_BLACK, "Metal", collide=False, shadow=False)
    # 2 front vertical light-oak planter boxes with snake-plant (lidah mertua) foliage
    for dx in (-1, 1):
        px, pz = cx + dx * (w / 2 - 1.2), cz - d / 2 + 0.6
        part(f1, refs, st, f"{name}_Planter_{dx}", (px, 1.9, pz), (2.8, 3.8, 2.8), OAK_WOOD, "WoodPlanks", shadow=False)
        part(f1, refs, st, f"{name}_Foliage_{dx}", (px, 4.6, pz), (2.1, 2.4, 2.1), HEDGE_GREEN, "Grass", collide=False, shadow=False)
    # Oak perimeter benches with matte-black steel frames
    part(f1, refs, st, f"{name}_BenchW", (cx - w / 2 + 2.4, 2.0, cz), (2.2, 0.5, d - 5.5), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_BenchBackW", (cx - w / 2 + 1.4, 3.3, cz), (0.45, 1.8, d - 5.5), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_BenchE", (cx + w / 2 - 2.4, 2.0, cz), (2.2, 0.5, d - 5.5), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_BenchBackE", (cx + w / 2 - 1.4, 3.3, cz), (0.45, 1.8, d - 5.5), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_BenchS", (cx, 2.0, cz + d / 2 - 2.4), (w - 6.0, 0.5, 2.2), OAK_WOOD, "WoodPlanks", shadow=False)
    # Center oak study table on black steel pedestal
    part(f1, refs, st, f"{name}_TableTop", (cx, 3.2, cz), (8.4, 0.45, 5.4), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_TablePed", (cx, 1.9, cz), (1.4, 2.2, 1.4), STEEL_BLACK, "Metal", shadow=False)
    # Flat stepped industrial black steel slatted roof (authentic Gazebo-1536x864.jpg!)
    part(f1, refs, st, f"{name}_Fascia1", (cx, 10.6, cz), (w + 3.4, 0.55, d + 3.4), STEEL_BLACK, "Metal", shadow=False)
    part(f1, refs, st, f"{name}_Fascia2", (cx, 11.2, cz), (w + 2.4, 0.55, d + 2.4), STEEL_BLACK, "Metal", shadow=False)
    part(f1, refs, st, f"{name}_RoofDeck", (cx, 11.65, cz), (w + 1.8, 0.45, d + 1.8), (16, 18, 22), "Metal", shadow=False)
    for si in range(7):
        sx = cx - w / 2 + 1.0 + si * ((w - 2.0) / 6.0)
        part(f1, refs, st, f"{name}_Slat_{si}", (sx, 10.25, cz), (0.45, 0.35, d + 2.2), STEEL_BLACK, "Metal", collide=False, shadow=False)
    # Compact square concrete-steel bin beside gazebo
    part(f1, refs, st, f"{name}_Bin", (cx + w / 2 + 1.8, 1.3, cz - d / 2 + 2.0), (1.8, 2.6, 1.8), CONCRETE_DARK, "Concrete", shadow=False)
    # Warm tungsten recessed downlight
    lamp = part(f1, refs, st, f"{name}_Lamp", (cx, 10.0, cz), (1.3, 0.35, 1.3), WARM_TUNGSTEN, "Neon", collide=False, shadow=False, tags=["FikomLightFixture"])
    point_light(lamp, refs, st, WARM_TUNGSTEN, 1.15, 28.0, shadows=False)


def build_upper_facade_shell(f1: ET.Element, refs: Refs, st: Stats):
    """Authentic 4-Story Modern Cantilevered Gedung FIKOM UMI Exterior Shell (Floors 2, 3, 4 + Roof).
    Matches gedung-fikom-malam.webp, gedung-fikom-siang.webp, pratinjau_v5/1-fikom.jpg & bangunan.py:
    - Bold horizontal white spandrel bands (PITA_PUTIH) cantilevered +2.2 studs past Floor 1
    - Matte-black horizontal cornice ledges & vertical window mullions
    - Full-height dark reflective curtain-wall glass
    - Eerie horror-night amber interior glow on select upper windows (0 extra PointLights = 0 FPS drop!)
    - Cantilevered Floor 2 glass bay-window box on the inner courtyard corner"""
    shell = folder(f1, refs, "ExteriorFacade_Floors2to4")
    # L-shape footprint segments: (name, axis, fixed_coord, start, end, outward_sign)
    # Main North/West/South-West block: X[-96, 152], Z[-80, 8]; South-East wing: X[48, 152], Z[8, 86]
    cant = 2.2  # Overhang cantilever past Floor 1 podium!
    segments = [
        ("FrontSW", "X", 8.0 + cant, -96.0 - cant, 48.0 - cant, 1.0),
        ("InnerSE", "Z", 48.0 - cant, 8.0 + cant, 86.0 + cant, -1.0),
        ("FrontSE", "X", 86.0 + cant, 48.0 - cant, 152.0 + cant, 1.0),
        ("EastAll", "Z", 152.0 + cant, -80.0 - cant, 86.0 + cant, 1.0),
        ("NorthAll", "X", -80.0 - cant, -96.0 - cant, 152.0 + cant, -1.0),
        ("WestAll", "Z", -96.0 - cant, -80.0 - cant, 8.0 + cant, -1.0),
    ]

    # Cantilever soffit slab under Floor 2 (dark matte underside seen from courtyard!)
    part(shell, refs, st, "CantileverSoffit_N", (28.0, CLEAR_H + 0.5, -36.0), (252.4, 1.0, 92.4), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(shell, refs, st, "CantileverSoffit_SE", (100.0, CLEAR_H + 0.5, 47.0), (108.4, 1.0, 82.4), STEEL_BLACK, "Metal", collide=False, shadow=False)

    # 3 Upper Stories: Floor 2 (Y=15..28), Floor 3 (Y=28..41), Floor 4 (Y=41..54)
    floor_ys = [(2, 15.0), (3, 28.0), (4, 41.0)]
    for fl_num, y0 in floor_ys:
        spandrel_h = 3.8
        glass_h = 8.2
        cornice_h = 1.0
        spandrel_col = RAW_CONCRETE if fl_num == 2 else FACADE_WHITE
        spandrel_mat = "Concrete" if fl_num == 2 else "SmoothPlastic"

        for sname, axis, fixed, p0, p1, out_dir in segments:
            ln = p1 - p0
            mid = (p0 + p1) / 2.0
            # 1. Iconic White/Concrete Horizontal Spandrel Band
            if axis == "X":
                part(shell, refs, st, f"F{fl_num}_{sname}_Band", (mid, y0 + spandrel_h / 2.0, fixed), (ln, spandrel_h, 1.4), spandrel_col, spandrel_mat, collide=False, shadow=False)
                # 2. Black Horizontal Cornice Ledge (protruding further out!)
                part(shell, refs, st, f"F{fl_num}_{sname}_Cornice", (mid, y0 + spandrel_h + glass_h + cornice_h / 2.0, fixed + out_dir * 0.9), (ln + 2.4, cornice_h, 2.8), FACADE_DARK_GREY, "Metal", collide=False, shadow=False)
                # 3. Full-height Dark Reflective Curtain-Wall Glass (transparent enough for iconic night amber glow!)
                part(shell, refs, st, f"F{fl_num}_{sname}_Glass", (mid, y0 + spandrel_h + glass_h / 2.0, fixed - out_dir * 0.3), (ln, glass_h, 0.35), GLASS_TINT, "Glass", collide=False, shadow=False, trans=0.58, refl=0.24)
                # Dark interior backing slab behind glass
                part(shell, refs, st, f"F{fl_num}_{sname}_Back", (mid, y0 + spandrel_h + glass_h / 2.0, fixed - out_dir * 1.4), (ln - 1.0, glass_h - 0.4, 0.4), (10, 12, 16), "SmoothPlastic", collide=False, shadow=False)
            else:
                part(shell, refs, st, f"F{fl_num}_{sname}_Band", (fixed, y0 + spandrel_h / 2.0, mid), (1.4, spandrel_h, ln), spandrel_col, spandrel_mat, collide=False, shadow=False)
                part(shell, refs, st, f"F{fl_num}_{sname}_Cornice", (fixed + out_dir * 0.9, y0 + spandrel_h + glass_h + cornice_h / 2.0, mid), (2.8, cornice_h, ln + 2.4), FACADE_DARK_GREY, "Metal", collide=False, shadow=False)
                part(shell, refs, st, f"F{fl_num}_{sname}_Glass", (fixed - out_dir * 0.3, y0 + spandrel_h + glass_h / 2.0, mid), (0.35, glass_h, ln), GLASS_TINT, "Glass", collide=False, shadow=False, trans=0.58, refl=0.24)
                part(shell, refs, st, f"F{fl_num}_{sname}_Back", (fixed - out_dir * 1.4, y0 + spandrel_h + glass_h / 2.0, mid), (0.4, glass_h - 0.4, ln - 1.0), (10, 12, 16), "SmoothPlastic", collide=False, shadow=False)

            # 4. Vertical Structural Black Mullions + Iconic Warm Golden-Amber Lit Windows (gedung-fikom-malam.webp!)
            bay_step = 14.0
            n_bays = max(2, int(ln / bay_step))
            step = ln / n_bays
            for bi in range(n_bays + 1):
                c = p0 + bi * step
                if axis == "X":
                    part(shell, refs, st, f"F{fl_num}_{sname}_Mul{bi}", (c, y0 + 6.5, fixed + out_dir * 0.25), (0.65, 13.0, 1.3), STEEL_BLACK, "Metal", collide=False, shadow=False)
                else:
                    part(shell, refs, st, f"F{fl_num}_{sname}_Mul{bi}", (fixed + out_dir * 0.25, y0 + 6.5, c), (1.3, 13.0, 0.65), STEEL_BLACK, "Metal", collide=False, shadow=False)

                # ~70% warm golden-amber lit campus rooms + ~30% pitch-black unlit horror rooms (exact gedung-fikom-malam.webp vibe!)
                if bi < n_bays and sname in ("FrontSW", "InnerSE", "FrontSE", "WestAll") and ((bi * 7 + fl_num * 3) % 5 != 1):
                    wc = c + step * 0.5
                    wlen = step * 0.84
                    wrgb = (242, 162, 72) if (bi + fl_num) % 2 == 0 else (218, 132, 54)
                    if axis == "X":
                        part(shell, refs, st, f"F{fl_num}_{sname}_Glow{bi}", (wc, y0 + spandrel_h + glass_h * 0.52, fixed - out_dir * 0.72), (wlen, glass_h * 0.78, 0.28), wrgb, "Neon", collide=False, shadow=False, trans=0.10)
                    else:
                        part(shell, refs, st, f"F{fl_num}_{sname}_Glow{bi}", (fixed - out_dir * 0.72, y0 + spandrel_h + glass_h * 0.52, wc), (0.28, glass_h * 0.78, wlen), wrgb, "Neon", collide=False, shadow=False, trans=0.10)

    # Top White Roof Parapet Crown (Y=54..59) — iconic thick white penthouse band from gedung-fikom-malam.webp!
    y_top = 54.0
    for sname, axis, fixed, p0, p1, out_dir in segments:
        ln = p1 - p0
        mid = (p0 + p1) / 2.0
        if axis == "X":
            part(shell, refs, st, f"Crown_{sname}", (mid, y_top + 2.4, fixed + out_dir * 0.5), (ln + 1.4, 4.8, 1.8), FACADE_WHITE, "SmoothPlastic", collide=False, shadow=False)
        else:
            part(shell, refs, st, f"Crown_{sname}", (fixed + out_dir * 0.5, y_top + 2.4, mid), (1.8, 4.8, ln + 1.4), FACADE_WHITE, "SmoothPlastic", collide=False, shadow=False)
    part(shell, refs, st, "UpperRoofDeck_N", (28.0, y_top + 4.2, -36.0), (252.0, 1.2, 92.0), CONCRETE_DARK, "Concrete", collide=False, shadow=False)
    part(shell, refs, st, "UpperRoofDeck_SE", (100.0, y_top + 4.2, 47.0), (108.0, 1.2, 82.0), CONCRETE_DARK, "Concrete", collide=False, shadow=False)

    # Cantilevered Floor 2 Glass Bay-Window Box (seen in fakultas.png at inner L-corner!)
    bx, bz = 38.0, 19.0
    part(shell, refs, st, "BayBox_Base", (bx, 16.6, bz), (16.0, 3.2, 14.0), RAW_CONCRETE, "Concrete", collide=False, shadow=False)
    part(shell, refs, st, "BayBox_Glass", (bx, 22.3, bz), (15.4, 8.2, 13.4), GLASS_TINT, "Glass", collide=False, shadow=False, trans=0.56, refl=0.26)
    part(shell, refs, st, "BayBox_Glow", (bx, 22.3, bz), (13.8, 6.8, 11.8), (242, 162, 72), "Neon", collide=False, shadow=False, trans=0.12)
    part(shell, refs, st, "BayBox_Roof", (bx, 27.1, bz), (17.2, 1.4, 15.2), STEEL_BLACK, "Metal", collide=False, shadow=False)
    # 2 Non-shadow exterior architectural wash lights bathing the 4-story white spandrels at night (0 shadow cost!)
    wash1 = part(shell, refs, st, "FacadeWash_W", (-32.0, 28.0, 26.0), (1.0, 1.0, 1.0), WARM_TUNGSTEN, "SmoothPlastic", collide=False, shadow=False, trans=1.0)
    point_light(wash1, refs, st, (230, 196, 152), 1.45, 60.0, shadows=False)
    wash2 = part(shell, refs, st, "FacadeWash_E", (22.0, 28.0, 30.0), (1.0, 1.0, 1.0), WARM_TUNGSTEN, "SmoothPlastic", collide=False, shadow=False, trans=1.0)
    point_light(wash2, refs, st, (230, 196, 152), 1.45, 60.0, shadows=False)


def build_exterior_campus_landmarks(f1: ET.Element, refs: Refs, st: Stats):
    """Authentic FIKOM UMI Makassar Front Courtyard Landmarks (pratinjau_v5/1-fikom.jpg, 00-16-17.png, gedung-fikom-malam.webp):
    1. Iconic Black Vertical Monument Totem Sign ('FAKULTAS ILMU KOMPUTER / UMI / TI & SI') with uplight
    2. Front Black Steel Entrance Pergola Canopy with Red Exposed Brick Pillar Bases & Accessibility Ramp
    3. Tensile White-Cream Membrane Canopy on the West Drop-off
    4. Manicured Green Perimeter Hedges with Warm Amber Uplights
    5. Concrete Stepping-Stone Pathways with Grass Seams & Tropical Campus Trees"""
    ext = folder(f1, refs, "ExteriorLandmarks_FIKOM")

    # 1. Iconic Black Vertical Monument Totem Sign (front center-east, facing South/courtyard!)
    tx, tz = -16.0, 25.0
    part(ext, refs, st, "Totem_Plinth", (tx, 0.8, tz), (6.4, 1.6, 3.2), PAVING_GREY, "Concrete")
    part(ext, refs, st, "Totem_Body", (tx, 6.8, tz), (5.2, 10.6, 1.8), STEEL_BLACK, "Metal")
    part(ext, refs, st, "Totem_HeaderGold", (tx, 13.0, tz), (5.2, 2.2, 1.85), (96, 78, 56), "Metal")
    part(ext, refs, st, "Totem_AccentBar", (tx, 11.6, tz), (5.35, 0.25, 1.95), FACADE_WHITE, "Neon", collide=False, shadow=False)
    sign_gui(
        part(ext, refs, st, "Totem_PlateS", (tx, 7.6, tz + 0.96), (4.8, 9.8, 0.12), STEEL_BLACK, "SmoothPlastic", collide=False, shadow=False),
        refs, st, "Back",
        "FAKULTAS\nILMU KOMPUTER\nUniversitas Muslim Indonesia",
        "Program Studi:\n• Teknik Informatika  ↗\n• Sistem Informasi   ↗\n[ UMI MAKASSAR ]",
        (22, 24, 28), (248, 246, 240), UMI_GOLD,
    )
    sign_gui(
        part(ext, refs, st, "Totem_PlateN", (tx, 7.6, tz - 0.96), (4.8, 9.8, 0.12), STEEL_BLACK, "SmoothPlastic", collide=False, shadow=False),
        refs, st, "Front",
        "FAKULTAS\nILMU KOMPUTER\nUniversitas Muslim Indonesia",
        "Program Studi:\n• Teknik Informatika  ↗\n• Sistem Informasi   ↗",
        (22, 24, 28), (248, 246, 240), UMI_GOLD,
    )
    # Warm ground uplights illuminating the monument totem!
    totem_up = part(ext, refs, st, "Totem_Uplight", (tx, 0.35, tz + 2.2), (3.2, 0.3, 0.8), WARM_TUNGSTEN, "Neon", collide=False, shadow=False)
    point_light(totem_up, refs, st, WARM_TUNGSTEN, 1.3, 22.0, shadows=False)

    # 2. Continuous Black Steel Front Entrance Pergola Canopy + Red Exposed Brick Plinth Pillars!
    part(ext, refs, st, "Pergola_Deck", (-24.0, 11.4, 13.5), (144.0, 0.7, 11.0), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(ext, refs, st, "Pergola_Fascia", (-24.0, 11.2, 19.1), (145.0, 1.1, 0.55), STEEL_BLACK, "Metal", collide=False, shadow=False)
    for px in (-90.0, -70.0, -52.0, -32.0, -10.0, 12.0, 32.0, 46.0):
        # Authentic red-brick pillar plinth + slender black steel column (pratinjau_v5/1-fikom.jpg!)
        part(ext, refs, st, f"PergolaBrick_{int(px)}", (px, 1.8, 18.4), (1.8, 3.6, 1.8), EXPOSED_BRICK, "Brick", shadow=False)
        part(ext, refs, st, f"PergolaPost_{int(px)}", (px, 7.2, 18.4), (0.65, 7.8, 0.65), STEEL_BLACK, "Metal", shadow=False)
    # Recessed warm soffit downlights under entrance pergola (emissive strips only, 1 shared non-shadow light)
    for lx in (-78.0, -42.0, -4.0, 28.0):
        part(ext, refs, st, f"PergolaGlow_{int(lx)}", (lx, 10.95, 13.8), (1.2, 0.2, 1.2), WARM_TUNGSTEN, "Neon", collide=False, shadow=False)
    perg_lt = part(ext, refs, st, "Pergola_MainGlow", (28.0, 10.9, 14.5), (1.6, 0.25, 1.6), WARM_TUNGSTEN, "Neon", collide=False, shadow=False)
    point_light(perg_lt, refs, st, WARM_TUNGSTEN, 1.25, 34.0, shadows=False)

    # Accessibility Ramp with Stainless Steel Handrails (front entrance to Deanery/WS)
    part(ext, refs, st, "EntryRamp_Deck", (-56.0, 0.35, 22.0), (14.0, 0.5, 6.0), PAVING_GREY, "Concrete", shadow=False)
    for rz in (19.3, 24.7):
        part(ext, refs, st, f"RampRail_{int(rz)}", (-56.0, 2.8, rz), (14.0, 0.22, 0.22), SILVER_STEEL, "Metal", collide=False, shadow=False)
        for rx in (-62.5, -56.0, -49.5):
            part(ext, refs, st, f"RampPost_{int(rz)}_{int(rx)}", (rx, 1.5, rz), (0.22, 2.6, 0.22), SILVER_STEEL, "Metal", collide=False, shadow=False)

    # 3. Tensile White-Cream Membrane Canopy on the West Drop-off (00-16-17.png & fakultas.png!)
    r_tilt = (1.0, 0.0, 0.0, 0.0, 0.94, -0.34, 0.0, 0.34, 0.94)
    part(ext, refs, st, "MembraneCanopy_Sail1", (-112.0, 12.2, 22.0), (26.0, 0.35, 18.0), MEMBRANE_CREAM, "Fabric", rot=r_tilt, collide=False, shadow=False)
    part(ext, refs, st, "MembraneCanopy_Sail2", (-138.0, 12.2, 22.0), (26.0, 0.35, 18.0), MEMBRANE_CREAM, "Fabric", rot=r_tilt, collide=False, shadow=False)
    for mx in (-148.0, -125.0, -102.0):
        part(ext, refs, st, f"MembraneMast_{int(mx)}", (mx, 7.0, 22.0), (0.9, 14.0, 0.9), FACADE_WHITE, "Metal", shadow=False)

    # 4. Manicured Green Perimeter Hedge Wall with Warm Amber Uplights (gedung-fikom-malam.webp!)
    for hx, hz, hw, hd in [
        (-86.0, 32.0, 28.0, 3.6),
        (24.0, 32.0, 36.0, 3.6),
        (-102.0, -28.0, 3.8, 72.0),
    ]:
        part(ext, refs, st, f"HedgeBase_{int(hx)}_{int(hz)}", (hx, 0.7, hz), (hw, 1.4, hd), CREAM_STONE, "Concrete", shadow=False)
        part(ext, refs, st, f"HedgeBush_{int(hx)}_{int(hz)}", (hx, 3.1, hz), (hw - 0.4, 3.6, hd - 0.4), HEDGE_GREEN, "Grass", shadow=False)
    for ux in (-96.0, -86.0, -76.0, 12.0, 24.0, 36.0):
        part(ext, refs, st, f"HedgeUplight_{int(ux)}", (ux, 1.6, 34.0), (0.7, 0.9, 0.4), WARM_TUNGSTEN, "Neon", collide=False, shadow=False)

    # 5. Concrete Stepping Stones with Grass Seams (Gazebo-1536x864.jpg!)
    part(ext, refs, st, "SteppingGrass_BedW", (-66.0, 0.14, 39.0), (26.0, 0.14, 10.0), GRASS_NIGHT, "Grass", collide=False, shadow=False)
    part(ext, refs, st, "SteppingGrass_BedE", (2.0, 0.14, 39.0), (26.0, 0.14, 10.0), GRASS_NIGHT, "Grass", collide=False, shadow=False)
    for si in range(5):
        for sj in range(2):
            part(ext, refs, st, f"StepStoneW_{si}_{sj}", (-76.0 + si * 5.0, 0.22, 36.8 + sj * 4.4), (3.8, 0.14, 3.2), PAVING_GREY, "Concrete", collide=False, shadow=False)
            part(ext, refs, st, f"StepStoneE_{si}_{sj}", (-8.0 + si * 5.0, 0.22, 36.8 + sj * 4.4), (3.8, 0.14, 3.2), PAVING_GREY, "Concrete", collide=False, shadow=False)

    # 6. Makassar Night Campus Trees (pale trunks + dark lush silhouettes framing the building!)
    for ti, (txp, tzp, th) in enumerate([
        (-96.0, 56.0, 15.0), (-96.0, 76.0, 17.0), (36.0, 52.0, 14.0),
        (36.0, 72.0, 16.0), (-158.0, -72.0, 18.0), (-158.0, 4.0, 16.0),
        (-28.0, 34.0, 13.0),
    ]):
        part(ext, refs, st, f"TreeTrunk_{ti}", (txp, th * 0.45, tzp), (1.4, th * 0.9, 1.4), (118, 106, 92), "Wood", shadow=False)
        part(ext, refs, st, f"TreeCanopyA_{ti}", (txp, th, tzp), (10.5, 6.2, 10.5), (18, 42, 22), "Grass", collide=False, shadow=False)
        part(ext, refs, st, f"TreeCanopyB_{ti}", (txp + 2.0, th + 3.2, tzp - 1.5), (7.2, 4.6, 7.2), (22, 50, 26), "Grass", collide=False, shadow=False)


def build_ws_curved_table(f1: ET.Element, refs: Refs, st: Stats, name: str, cx: float, cz: float):
    """Authentic FIKOM Working Space Light-Oak Organic Curved Table + Wooden Crate Stools + Black Mesh Chairs
    (WORKING-SPACE_21-1536x1024.jpg & 00-16-59.png)."""
    # Segmented S-curve oak table wings (zero collision conflict, walkable around!)
    part(f1, refs, st, f"{name}_WingA", (cx - 4.2, 2.75, cz - 1.0), (8.6, 0.45, 4.2), OAK_WOOD, "WoodPlanks", rot=rot_y(16), shadow=False)
    part(f1, refs, st, f"{name}_WingB", (cx + 4.2, 2.75, cz + 1.0), (8.6, 0.45, 4.2), OAK_WOOD, "WoodPlanks", rot=rot_y(-16), shadow=False)
    part(f1, refs, st, f"{name}_PedA", (cx - 4.2, 1.35, cz - 1.0), (1.0, 2.5, 1.0), STEEL_BLACK, "Metal", shadow=False)
    part(f1, refs, st, f"{name}_PedB", (cx + 4.2, 1.35, cz + 1.0), (1.0, 2.5, 1.0), STEEL_BLACK, "Metal", shadow=False)
    # Authentic wooden crates (peti kayu) & ergonomic black mesh chairs
    part(f1, refs, st, f"{name}_Crate1", (cx - 5.2, 0.95, cz - 4.0), (2.2, 1.9, 2.2), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_Crate2", (cx + 5.2, 0.95, cz + 4.0), (2.2, 1.9, 2.2), OAK_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_MeshChair1", (cx - 1.8, 1.75, cz + 2.8), (2.1, 2.5, 2.1), STEEL_BLACK, "Fabric", shadow=False)
    part(f1, refs, st, f"{name}_MeshChair2", (cx + 2.0, 1.75, cz - 2.8), (2.1, 2.5, 2.1), STEEL_BLACK, "Fabric", shadow=False)
    # Abandoned student laptop glowing faintly on table
    part(f1, refs, st, f"{name}_LaptopBase", (cx + 3.0, 3.05, cz + 0.8), (1.8, 0.12, 1.3), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(f1, refs, st, f"{name}_LaptopScr", (cx + 3.0, 3.65, cz + 0.2), (1.8, 1.15, 0.12), (48, 86, 112), "Neon", collide=False, shadow=False)


def build_desk_set(f1: ET.Element, refs: Refs, st: Stats, name: str, x: float, z: float, w: float = 8.0, d: float = 4.0, monitor: bool = True, rot_deg: float = 0.0):
    r = rot_y(rot_deg)
    part(f1, refs, st, f"{name}_Top", (x, 2.8, z), (w, 0.45, d), DARK_TEAK, "Wood", rot=r, shadow=False)
    part(f1, refs, st, f"{name}_LegL", (x - w * 0.4, 1.3, z), (0.5, 2.6, d * 0.8), STEEL_BLACK, "Metal", rot=r, shadow=False)
    part(f1, refs, st, f"{name}_LegR", (x + w * 0.4, 1.3, z), (0.5, 2.6, d * 0.8), STEEL_BLACK, "Metal", rot=r, shadow=False)
    part(f1, refs, st, f"{name}_Chair", (x, 1.8, z + d * 0.75), (2.4, 2.4, 2.4), (36, 40, 46), "Fabric", rot=r, shadow=False)
    if monitor:
        part(f1, refs, st, f"{name}_PC", (x, 3.9, z - 0.6), (2.8, 1.7, 0.3), (38, 62, 82), "Neon", collide=False, shadow=False, rot=r)


def build_cafe_table(f1: ET.Element, refs: Refs, st: Stats, name: str, x: float, z: float):
    part(f1, refs, st, f"{name}_Top", (x, 2.7, z), (6.4, 0.45, 4.0), CAFE_WOOD, "WoodPlanks", shadow=False)
    part(f1, refs, st, f"{name}_Leg1", (x - 2.6, 1.3, z), (0.4, 2.6, 3.4), STEEL_BLACK, "Metal", shadow=False)
    part(f1, refs, st, f"{name}_Leg2", (x + 2.6, 1.3, z), (0.4, 2.6, 3.4), STEEL_BLACK, "Metal", shadow=False)
    part(f1, refs, st, f"{name}_BenchN", (x, 1.6, z - 2.8), (5.8, 0.4, 1.4), CAFE_WOOD, "Wood", shadow=False)
    part(f1, refs, st, f"{name}_BenchS", (x, 1.6, z + 2.8), (5.8, 0.4, 1.4), CAFE_WOOD, "Wood", shadow=False)


def build_shelf_rack(f1: ET.Element, refs: Refs, st: Stats, name: str, x: float, z: float, w: float = 2.8, d: float = 12.0, col: tuple[int, int, int] = (72, 78, 86)):
    part(f1, refs, st, f"{name}_Frame", (x, 4.2, z), (w, 8.4, d), col, "Metal")
    for sy in (2.0, 4.2, 6.4):
        part(f1, refs, st, f"{name}_Shelf_{int(sy)}", (x, sy, z), (w + 0.2, 0.3, d - 0.6), (118, 92, 68), "Wood", shadow=False)
        part(f1, refs, st, f"{name}_Box_{int(sy)}", (x, sy + 0.9, z - d * 0.2), (w * 0.7, 1.4, 3.0), (146, 128, 98), "Fabric", shadow=False)


def weld(
    parent: ET.Element,
    refs: Refs,
    name: str,
    part0_ref: str,
    part1_ref: str,
    c0_xyz: tuple[float, float, float],
) -> None:
    it = ET.SubElement(parent, "Item", {"class": "Weld", "referent": refs.next()})
    pr = ET.SubElement(it, "Properties")
    p_str(pr, "Name", name)
    p_cf(pr, "C0", c0_xyz[0], c0_xyz[1], c0_xyz[2])
    p_cf(pr, "C1", 0.0, 0.0, 0.0)
    ET.SubElement(pr, "Ref", {"name": "Part0"}).text = part0_ref
    ET.SubElement(pr, "Ref", {"name": "Part1"}).text = part1_ref


def build_light_fixture(
    f1: ET.Element,
    refs: Refs,
    st: Stats,
    name: str,
    x: float,
    z: float,
    rgb: tuple[int, int, int] = COOL_FLUOR,
    bright: float = 0.95,
    rng: float = 34.0,
    pendant: bool = False,
    shadows: bool = False,
):
    if pendant:
        part(f1, refs, st, f"{name}_Rod", (x, 13.0, z), (0.2, 3.8, 0.2), STEEL_BLACK, "Metal", collide=False, shadow=False)
        bar = part(f1, refs, st, name, (x, 10.9, z), (2.2, 0.8, 2.2), rgb, "Neon", collide=False, shadow=False, tags=["FikomLightFixture"])
    else:
        bar = part(f1, refs, st, name, (x, CLEAR_H - 0.7, z), (6.0, 0.4, 1.1), rgb, "Neon", collide=False, shadow=False, tags=["FikomLightFixture"])
    point_light(bar, refs, st, rgb, bright, rng, shadows=shadows)


def build_door_with_hardware(
    f1: ET.Element,
    refs: Refs,
    st: Stats,
    did: str,
    dx: float,
    dz: float,
    dw: float,
    rot_deg: float,
):
    """Build FikomDoor leaf with welded brushed-steel lever handles & kickplates plus structural jambs."""
    r = rot_y(rot_deg)
    origin = (dx, 4.75, dz)
    w_leaf = dw - 0.3
    door_el = part(
        f1, refs, st, did, origin, (w_leaf, 9.5, 0.7), DARK_TEAK, "Wood", rot=r, tags=["FikomDoor"]
    )
    door_ref = door_el.attrib["referent"]

    # Stationary structural door frame jambs, header lintel, luminous doorway beacons & latch strike plate
    jamb_col = (34, 38, 42)
    part(f1, refs, st, f"{did}_JambL", cf_point(origin, r, (-dw / 2.0 + 0.12, 0.0, 0.0)), (0.32, 9.6, 1.85), jamb_col, "Metal", rot=r, collide=False, shadow=False)
    part(f1, refs, st, f"{did}_JambR", cf_point(origin, r, (dw / 2.0 - 0.12, 0.0, 0.0)), (0.32, 9.6, 1.85), jamb_col, "Metal", rot=r, collide=False, shadow=False)
    part(f1, refs, st, f"{did}_Header", cf_point(origin, r, (0.0, 4.88, 0.0)), (dw + 0.35, 0.36, 1.85), jamb_col, "Metal", rot=r, collide=False, shadow=False)
    part(f1, refs, st, f"{did}_GuideF", cf_point(origin, r, (0.0, 4.88, 0.96)), (max(2.6, dw * 0.52), 0.12, 0.08), (92, 198, 146), "Neon", rot=r, collide=False, shadow=False)
    part(f1, refs, st, f"{did}_GuideB", cf_point(origin, r, (0.0, 4.88, -0.96)), (max(2.6, dw * 0.52), 0.12, 0.08), (92, 198, 146), "Neon", rot=r, collide=False, shadow=False)
    part(f1, refs, st, f"{did}_Strike", cf_point(origin, r, (dw / 2.0 - 0.28, -0.90, 0.0)), (0.10, 0.70, 0.48), SILVER_STEEL, "Metal", rot=r, collide=False, shadow=False)

    # Door-mounted metallic kickplates & steel lever handles (welded to swing cleanly with door leaf)
    kick_w = max(1.6, w_leaf - 0.45)
    latch_x = w_leaf * 0.5 - 0.68
    lever_x = latch_x - 0.22
    for side_lbl, z_sign in (("F", 1.0), ("B", -1.0)):
        kick_off = (0.0, -4.08, z_sign * 0.38)
        kick_el = part(
            door_el, refs, st, f"{did}_Kick{side_lbl}", cf_point(origin, r, kick_off),
            (kick_w, 1.20, 0.06), (146, 152, 158), "Metal", rot=r,
            collide=False, shadow=False, anchored=False, massless=True, refl=0.18,
        )
        weld(door_el, refs, f"{did}_WeldKick{side_lbl}", door_ref, kick_el.attrib["referent"], kick_off)

        esc_off = (latch_x, -0.92, z_sign * 0.38)
        esc_el = part(
            door_el, refs, st, f"{did}_Esc{side_lbl}", cf_point(origin, r, esc_off),
            (0.32, 0.92, 0.06), SILVER_STEEL, "Metal", rot=r,
            collide=False, shadow=False, anchored=False, massless=True, refl=0.22,
        )
        weld(door_el, refs, f"{did}_WeldEsc{side_lbl}", door_ref, esc_el.attrib["referent"], esc_off)

        lev_off = (lever_x, -0.82, z_sign * 0.52)
        lev_el = part(
            door_el, refs, st, f"{did}_Lever{side_lbl}", cf_point(origin, r, lev_off),
            (0.76, 0.15, 0.16), SILVER_STEEL, "Metal", rot=r,
            collide=False, shadow=False, anchored=False, massless=True, refl=0.28,
        )
        weld(door_el, refs, f"{did}_WeldLev{side_lbl}", door_ref, lev_el.attrib["referent"], lev_off)


def build_exit_sign(
    f1: ET.Element,
    refs: Refs,
    st: Stats,
    name: str,
    pos: tuple[float, float, float],
    rot_deg: float,
    face: str,
    sub_label: str = "EXIT  ▼",
):
    """Backlit emergency KELUAR / EXIT sign mounted above corridor doors (zero physics/light cost)."""
    r = rot_y(rot_deg)
    part(f1, refs, st, f"{name}_Box", pos, (3.8, 1.15, 0.36), STEEL_BLACK, "Metal", rot=r, collide=False, shadow=False)
    panel = part(f1, refs, st, name, pos, (3.5, 0.92, 0.42), (34, 198, 96), "Neon", rot=r, collide=False, shadow=False)
    sign_gui(panel, refs, st, face, "KELUAR", sub_label, (8, 42, 22), (232, 255, 236), (118, 255, 152))


def build_horror_campus_details(f1: ET.Element, refs: Refs, st: Stats):
    """Abandoned F1 Makassar campus horror dressing (all collide=False, shadow=False, untagged)."""
    det = folder(f1, refs, "HorrorCampusDetails_F1")

    # 1. Hanging black power cables & dislodged/dark ceiling tiles (DeanCorridor, ER1, ER2, LR)
    hanging_cables = [
        ("Cable_DeanN", -46.0, -54.0, 4.2, 12.0, -16.0),
        ("Cable_DeanM", -37.5, -30.0, 3.6, -14.0, 18.0),
        ("Cable_DeanS", -45.5, -8.0, 4.5, 10.0, 14.0),
        ("Cable_ER1_A", 55.0, -8.0, 3.8, -12.0, -14.0),
        ("Cable_ER1_B", 69.0, 4.5, 4.4, 16.0, 10.0),
        ("Cable_ER2_A", 84.5, -12.5, 3.7, -10.0, 15.0),
        ("Cable_ER2_B", 95.5, 2.5, 4.1, 14.0, -12.0),
        ("Cable_LR_A", 112.0, 8.0, 4.0, 12.0, 14.0),
        ("Cable_LR_B", 136.0, 36.0, 4.6, -15.0, -12.0),
        ("Cable_LR_C", 122.0, 66.0, 3.9, 10.0, -16.0),
    ]
    for cname, cx, cz, drop_len, rx_d, rz_d in hanging_cables:
        part(det, refs, st, f"{cname}_JBox", (cx, CLEAR_H - 0.25, cz), (0.9, 0.45, 0.9), STEEL_BLACK, "Metal", collide=False, shadow=False)
        crot = rot_xyz(rx_d, 0.0, rz_d)
        top_len = drop_len * 0.56
        bot_len = drop_len * 0.48
        p1 = cf_point((cx, CLEAR_H - 0.35, cz), crot, (0.0, -top_len * 0.5, 0.0))
        part(det, refs, st, f"{cname}_Seg1", p1, (0.20, top_len, 0.20), (16, 18, 22), "Fabric", rot=crot, collide=False, shadow=False)
        tip_anchor = cf_point((cx, CLEAR_H - 0.35, cz), crot, (0.0, -top_len, 0.0))
        crot2 = rot_xyz(-rx_d * 0.6, 22.0, -rz_d * 0.7)
        p2 = cf_point(tip_anchor, crot2, (0.0, -bot_len * 0.5, 0.0))
        part(det, refs, st, f"{cname}_Seg2", p2, (0.16, bot_len, 0.16), (20, 22, 26), "Fabric", rot=crot2, collide=False, shadow=False)
        p_tip = cf_point(tip_anchor, crot2, (0.0, -bot_len, 0.0))
        part(det, refs, st, f"{cname}_Copper", p_tip, (0.22, 0.24, 0.22), (162, 102, 48), "Metal", rot=crot2, collide=False, shadow=False)

    dislodged_tiles = [
        ("Tile_Dean_1", -42.0, 14.3, -46.0, 14.0, 8.0, -18.0),
        ("Tile_Dean_2", -41.0, 14.2, -16.0, -16.0, -12.0, 12.0),
        ("Tile_ER1_1", 60.0, 14.25, -4.0, 18.0, 15.0, -10.0),
        ("Tile_ER2_1", 90.0, 14.2, -6.0, -14.0, 20.0, 16.0),
        ("Tile_LR_1", 126.0, 14.3, 18.0, 12.0, -10.0, 18.0),
        ("Tile_LR_2", 132.0, 14.2, 54.0, -15.0, 14.0, -14.0),
    ]
    for tname, tx, ty, tz, rx_d, ry_d, rz_d in dislodged_tiles:
        part(det, refs, st, f"{tname}_Gap", (tx, CLEAR_H - 0.05, tz), (4.2, 0.2, 4.2), (10, 12, 14), "SmoothPlastic", collide=False, shadow=False)
        part(det, refs, st, tname, (tx, ty, tz), (3.9, 0.16, 3.9), (38, 40, 38), "Plaster", rot=rot_xyz(rx_d, ry_d, rz_d), collide=False, shadow=False)
    for fi, (fx, fz, fy_rot) in enumerate([(-49.2, -44.0, 28.0), (51.0, -15.2, -35.0), (107.0, 42.0, 18.0)]):
        part(det, refs, st, f"FallenTileShard_{fi}", (fx, 0.24, fz), (2.6, 0.14, 2.2), (46, 46, 42), "Plaster", rot=rot_y(fy_rot), collide=False, shadow=False)

    # 2. Glowing faint blue/amber error-screen monitors on desks (WorkingSpace, AR_Admin, ProdiTI/SI)
    error_monitors = [
        ("ErrMon_WS_Blue", 25.2, 3.65, -22.2, 14.0, (34, 84, 152), "Back", "BSOD 0x0000DEAD", "CRITICAL_PROCESS_DIED"),
        ("ErrMon_WS_Amber", 32.8, 3.65, -6.2, -18.0, (176, 102, 28), "Back", "KERNEL PANIC", "POWER_SURGE // 23:45"),
        ("ErrMon_AR_1", -20.5, 4.95, 2.2, 0.0, (34, 84, 152), "Back", "CAM-09 OFFLINE", "ERR_SIGNAL_LOST"),
        ("ErrMon_AR_2", -13.5, 4.95, 2.2, 0.0, (176, 102, 28), "Back", "LOCKDOWN OVERRIDE", "AUTH_FAIL_23:45"),
        ("ErrMon_AR_3", -5.5, 4.95, 2.2, 0.0, (34, 84, 152), "Back", "NO CARRIER", "FEED_CORRUPTED"),
        ("ErrMon_TI_1", 110.2, 3.9, -56.6, 12.0, (34, 84, 152), "Back", "SEGFAULT (11)", "THREAD_LOCKED"),
        ("ErrMon_TI_2", 106.2, 3.9, -42.6, -10.0, (176, 102, 28), "Back", "COMPILE HALT", "PIN_PRODI_ERR"),
        ("ErrMon_SI_1", 130.2, 3.9, -56.6, -12.0, (176, 102, 28), "Back", "DEADLOCK DETECTED", "DB_TIMEOUT"),
        ("ErrMon_SI_2", 126.2, 3.9, -42.6, 10.0, (34, 84, 152), "Back", "0xC000021A", "SYSTEM_HALTED"),
    ]
    for ename, ex, ey, ez, erot, ergb, eface, etitle, esub in error_monitors:
        mr = rot_y(erot)
        part(det, refs, st, f"{ename}_Stand", (ex, ey - 0.65, ez), (0.6, 0.55, 0.5), STEEL_BLACK, "Metal", rot=mr, collide=False, shadow=False)
        part(det, refs, st, f"{ename}_Bezel", (ex, ey, ez), (2.45, 1.50, 0.22), STEEL_BLACK, "SmoothPlastic", rot=mr, collide=False, shadow=False)
        scr = part(det, refs, st, ename, cf_point((ex, ey, ez), mr, (0.0, 0.0, 0.08)), (2.25, 1.32, 0.14), ergb, "Neon", rot=mr, collide=False, shadow=False, trans=0.14)
        sign_gui(scr, refs, st, eface, etitle, esub, (12, 20, 32) if ergb[2] > ergb[0] else (32, 18, 8), (206, 232, 255), ergb)

    # 3. Dark grime / oil / rust stain slabs near ER1_Logistics & ER2_Archive
    stain_specs = [
        ("Stain_ER1_Oil1", 52.5, 0.20, -10.5, 6.2, 0.04, 4.8, (22, 20, 18), "Slate", 0.28, 18.0),
        ("Stain_ER1_Rust1", 61.5, 0.20, -14.8, 5.4, 0.04, 3.6, (66, 32, 20), "CorrodedMetal", 0.34, -12.0),
        ("Stain_ER1_Grime1", 68.0, 0.20, -2.5, 7.0, 0.04, 5.2, (32, 34, 28), "Slate", 0.38, 25.0),
        ("Stain_ER1_Door", 49.8, 0.20, -4.0, 3.8, 0.04, 4.4, (26, 24, 22), "Slate", 0.32, 6.0),
        ("Stain_ER2_Oil1", 80.5, 0.20, -13.5, 5.6, 0.04, 4.2, (20, 20, 22), "Slate", 0.30, -20.0),
        ("Stain_ER2_Rust1", 92.0, 0.20, -7.5, 4.8, 0.04, 6.2, (64, 30, 20), "CorrodedMetal", 0.36, 14.0),
        ("Stain_ER2_Grime1", 99.5, 0.20, 3.0, 5.0, 0.04, 4.6, (30, 32, 28), "Slate", 0.36, -8.0),
        # Lower wall damp/rust streaks
        ("WallRust_ER1_N", 58.0, 1.8, -17.05, 8.5, 3.2, 0.12, (62, 32, 22), "CorrodedMetal", 0.42, 0.0),
        ("WallGrime_ER1_W", 48.95, 1.6, 3.5, 0.12, 2.8, 7.2, (28, 30, 26), "Slate", 0.42, 0.0),
        ("WallRust_ER2_N", 90.0, 1.9, -17.05, 10.0, 3.4, 0.12, (58, 30, 22), "CorrodedMetal", 0.42, 0.0),
    ]
    for sname, sx, sy, sz, sw, sh, sd, srgb, smat, strans, srot in stain_specs:
        part(det, refs, st, sname, (sx, sy, sz), (sw, sh, sd), srgb, smat, rot=rot_y(srot), collide=False, shadow=False, trans=strans)

    # 4. Heavy braided server cable trunks + red/green rack status LEDs in ER2_Archive
    # Overhead steel cable tray & braided trunks linking ER2_ServerA (82,-10), ER2_ServerB (98,-10), RADIO-FIKOM-FM (88,2)
    part(det, refs, st, "ER2_TrayCross", (90.0, 9.1, -10.0), (20.0, 0.35, 1.8), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(det, refs, st, "ER2_TrayDropA", (82.0, 9.1, -4.0), (1.4, 0.35, 13.0), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(det, refs, st, "ER2_TrayDropB", (98.0, 9.1, -4.0), (1.4, 0.35, 13.0), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(det, refs, st, "ER2_TrayRadio", (90.0, 9.1, 2.0), (17.5, 0.35, 1.4), STEEL_BLACK, "Metal", collide=False, shadow=False)
    # Thick braided cable trunks (CorrodedMetal/Fabric dark charcoal)
    for bi, (bx, by, bz, bsz, brot) in enumerate([
        (90.0, 8.85, -10.0, (19.0, 0.55, 0.85), 0.0),
        (82.0, 8.85, -4.0, (0.75, 0.55, 12.6), 0.0),
        (98.0, 8.85, -4.0, (0.75, 0.55, 12.6), 0.0),
        (88.0, 6.6, 1.2, (0.75, 4.8, 0.75), 0.0),
        (82.6, 5.4, -14.8, (0.65, 6.8, 0.65), 0.0),
        (97.4, 5.4, -14.8, (0.65, 6.8, 0.65), 0.0),
        (85.0, 0.34, -3.5, (0.85, 0.42, 12.5), 24.0),
        (93.0, 0.34, -3.5, (0.85, 0.42, 12.5), -24.0),
    ]):
        part(det, refs, st, f"ER2_BraidedTrunk_{bi}", (bx, by, bz), bsz, (20, 22, 26), "CorrodedMetal", rot=rot_y(brot), collide=False, shadow=False)

    # Dense red/green blinking-style rack status LEDs on ER2_ServerA, ER2_ServerB, and RADIO-FIKOM-FM
    for ri, rx in enumerate((82.0, 98.0)):
        for row in range(8):
            ly = 1.6 + row * 0.82
            for col in range(3):
                lz = -14.5 + col * 4.5
                is_red = ((ri + row + col) % 3 == 0)
                led_rgb = (212, 32, 38) if is_red else (42, 212, 96)
                part(det, refs, st, f"ER2_RackLED_{ri}_{row}_{col}", (rx - 1.38, ly, lz), (0.14, 0.16, 0.36), led_rgb, "Neon", collide=False, shadow=False)
                part(det, refs, st, f"ER2_RackLEDE_{ri}_{row}_{col}", (rx + 1.38, ly, lz), (0.14, 0.16, 0.36), led_rgb, "Neon", collide=False, shadow=False)
    for ci, cx_off in enumerate((-3.4, -1.8, -0.2, 1.4, 3.0)):
        led_rgb = (212, 32, 38) if ci % 2 == 0 else (42, 212, 96)
        part(det, refs, st, f"ER2_RadioLED_{ci}", (88.0 + cx_off, 3.9, 4.15), (0.35, 0.20, 0.12), led_rgb, "Neon", collide=False, shadow=False)

    # 5. Backlit emergency KELUAR / EXIT signs above main corridor & wing doors
    exit_signs = [
        ("ExitSign_DeanDoor", -52.4, 10.4, -52.0, 90.0, "Left", "KORIDOR  ▼"),
        ("ExitSign_DeanSouth", -42.0, 10.4, 7.6, 0.0, "Front", "KELUAR  ▼"),
        ("ExitSign_AdminSouth", -2.0, 10.4, 7.6, 0.0, "Front", "KELUAR  ▼"),
        ("ExitSign_WSSouth", 28.0, 10.4, 7.6, 0.0, "Front", "EVAKUASI  ▼"),
        ("ExitSign_ER1Door", 47.6, 10.4, -4.0, 90.0, "Left", "LOGISTIK / ER2  ▼"),
        ("ExitSign_Musholla", 48.4, 10.4, 56.0, 90.0, "Right", "PELATARAN  ▼"),
        ("ExitSign_LRDoor", 124.0, 10.4, -17.6, 0.0, "Back", "KORIDOR UTAMA  ▼"),
        ("ExitSign_StairsS", 48.4, 10.4, 78.0, 90.0, "Right", "EXIT  ▼"),
    ]
    for sname, sx, sy, sz, srot, sface, ssub in exit_signs:
        build_exit_sign(det, refs, st, sname, (sx, sy, sz), srot, sface, ssub)

    # 6. Architectural baseboard trims & subtle floor-level corridor guide strips (navigable night corridors!)
    corridor_guides = [
        ("CorridorGuide_DeanSpine", -42.0, 0.16, -24.0, (0.18, 0.04, 62.0), (88, 178, 148)),
        ("CorridorGuide_AdminE", -10.0, 0.16, 4.0, (44.0, 0.04, 0.18), (88, 178, 148)),
        ("CorridorGuide_WSSouth", 28.0, 0.16, 4.5, (28.0, 0.04, 0.18), (112, 224, 152)),
        ("CorridorGuide_ProdiCross", 92.0, 0.16, -20.5, (48.0, 0.04, 0.18), (88, 178, 148)),
        ("CorridorGuide_ER1Spine", 60.0, 0.16, -4.0, (18.0, 0.04, 0.18), (214, 148, 72)),
        ("CorridorGuide_ER2Spine", 88.0, 0.16, -4.0, (18.0, 0.04, 0.18), (214, 148, 72)),
    ]
    for gname, gx, gy, gz, gsz, grgb in corridor_guides:
        part(det, refs, st, gname, (gx, gy, gz), gsz, grgb, "Neon", collide=False, shadow=False, trans=0.35)

    skirting_specs = [
        ("Skirt_DeanW", -52.2, 0.45, -24.0, (0.14, 0.55, 62.0)),
        ("Skirt_DeanE", -32.2, 0.45, -24.0, (0.14, 0.55, 62.0)),
        ("Skirt_WS_N", 24.0, 0.45, -36.8, (42.0, 0.55, 0.14)),
        ("Skirt_WS_E", 47.4, 0.45, -16.0, (0.14, 0.55, 42.0)),
        ("Skirt_Prodi_N", 112.0, 0.45, -66.8, (54.0, 0.55, 0.14)),
        ("Skirt_LR_E", 142.8, 0.45, 22.0, (0.14, 0.55, 76.0)),
    ]
    for kname, kx, ky, kz, ksz in skirting_specs:
        part(det, refs, st, kname, (kx, ky, kz), ksz, CONCRETE_DARK, "SmoothPlastic", collide=False, shadow=False)

    # 7. Corridor acoustic ceiling baffles & recessed frame surrounds in Working Space & Dean Corridor
    for bi, bz in enumerate((-32.0, -22.0, -12.0, -2.0)):
        part(det, refs, st, f"WS_CeilingBeam_{bi}", (24.0, CLEAR_H - 0.32, bz), (36.0, 0.38, 0.55), STEEL_BLACK, "Metal", collide=False, shadow=False)
    for di, dz in enumerate((-52.0, -36.0, -20.0, -4.0)):
        part(det, refs, st, f"Dean_CeilingRib_{di}", (-42.0, CLEAR_H - 0.28, dz), (16.0, 0.32, 0.48), CONCRETE_DARK, "Metal", collide=False, shadow=False)


# ---------------------------------------------------------------------------
# Main World Generator (Target: >1,100 anchored BaseParts!)
# ---------------------------------------------------------------------------


def generate_building_rbxmx(out_path: pathlib.Path) -> Stats:
    refs = Refs()
    st = Stats()
    root = ET.Element("roblox", {"version": "4"})
    bld = folder(root, refs, "FikomBuilding")
    f1 = folder(bld, refs, FLOOR_FOLDERS["F1"])
    # Empty structural floor hooks ready for future IC-Labs / Aula / Classrooms builds
    for fut in ("F2", "F3", "F4"):
        folder(bld, refs, FLOOR_FOLDERS[fut])

    # 1. Ground & Outdoor Courtyard Base (Night Makassar Asphalt + Lawn borders)
    part(f1, refs, st, "GroundBase_Main", (-12.0, -SLAB_T / 2.0, 4.0), (360.0, SLAB_T, 204.0), ASPHALT, "Asphalt")
    part(f1, refs, st, "OS_West_Lawn", (-156.0, 0.1, -34.0), (30.0, 0.2, 76.0), GRASS_NIGHT, "Grass")
    part(f1, refs, st, "OS_Front_Plaza", (-28.0, 0.1, 46.0), (144.0, 0.2, 72.0), (132, 134, 130), "Concrete")
    part(f1, refs, st, "OS_Front_Walkway", (-32.0, 0.18, 46.0), (16.0, 0.16, 76.0), GRANITE_FLOOR, "Granite")
    # Low perimeter courtyard fences/walls
    part(f1, refs, st, "Fence_OSW_N", (-140.0, 4.5, -80.0), (72.0, 9.0, 1.5), CONCRETE_DARK, "Concrete")
    wall_with_doors(f1, refs, st, "Fence_OSW_W", "Z", -176.0, -80.0, 12.0, CONCRETE_DARK, "Concrete", [(-34.0, 24.0)], door_h=12.0, h=9.0)
    part(f1, refs, st, "Fence_OSW_S", (-140.0, 4.5, 12.0), (72.0, 9.0, 1.5), CONCRETE_DARK, "Concrete")
    wall_with_doors(f1, refs, st, "Fence_OSF_S", "X", 86.0, -104.0, 48.0, CONCRETE_DARK, "Concrete", [(-32.0, 24.0)], door_h=12.0, h=9.0)
    part(f1, refs, st, "Fence_OSF_W", (-104.0, 4.5, 12.0), (1.5, 9.0, 148.0), CONCRETE_DARK, "Concrete")

    # 2. Authentic Interior Building Floors:
    # Dark Veined Marble in Working Space & Lobby/Deanery Corridor (WORKING-SPACE_21 & 00-16-59.png!)
    part(f1, refs, st, "BldFloor_West", (-52.0, 0.08, -36.0), (88.0, 0.2, 88.0), GRANITE_FLOOR, "Concrete")
    part(f1, refs, st, "BldFloor_DeanLobbyMarble", (-21.0, 0.10, -29.0), (62.0, 0.2, 74.0), DARK_MARBLE, "Marble", refl=0.08)
    part(f1, refs, st, "BldFloor_WS_DarkMarble", (29.0, 0.12, -29.0), (38.0, 0.22, 74.0), DARK_MARBLE, "Marble", refl=0.10)
    part(f1, refs, st, "BldFloor_NorthE", (100.0, 0.08, -54.0), (104.0, 0.2, 52.0), GRANITE_FLOOR, "Concrete")
    part(f1, refs, st, "BldFloor_SouthE", (100.0, 0.08, 34.0), (104.0, 0.2, 104.0), GRANITE_FLOOR, "Concrete")
    part(f1, refs, st, "BldFloor_HallE", (100.0, 0.08, -23.0), (104.0, 0.2, 10.0), (118, 120, 122), "Concrete")

    # Sealed Building Roof Slabs (Interior pitch-black horror containment + Industrial Black WS ceiling!)
    part(f1, refs, st, "Roof_MainNorth", (28.0, CLEAR_H + 1.0, -54.0), (248.0, 2.0, 52.0), CONCRETE_DARK, "Concrete")
    part(f1, refs, st, "Roof_WestSouth", (-24.0, CLEAR_H + 1.0, -10.0), (144.0, 2.0, 36.0), CONCRETE_DARK, "Concrete")
    part(f1, refs, st, "Roof_EastSouth", (100.0, CLEAR_H + 1.0, 28.0), (104.0, 2.0, 116.0), CONCRETE_DARK, "Concrete")
    # Industrial exposed black ceiling soffit & track-light rails in Working Space (WORKING-SPACE_21 & 00-16-59.png)
    part(f1, refs, st, "WS_BlackCeiling", (29.0, CLEAR_H - 0.15, -29.0), (37.5, 0.3, 73.0), CEILING_BLACK, "Metal", collide=False, shadow=False)
    for tx in (18.0, 29.0, 40.0):
        part(f1, refs, st, f"WS_TrackRail_{int(tx)}", (tx, CLEAR_H - 0.85, -29.0), (0.35, 0.35, 68.0), STEEL_BLACK, "Metal", collide=False, shadow=False)
    # Modern Warm-Wood Drop-Ceilings + White AC Cassettes in Meeting Room (MR) & Dean of Senate (DS) (foto_HD_2!)
    part(f1, refs, st, "MR_WoodCeiling", (-11.0, CLEAR_H - 0.45, -50.0), (38.0, 0.4, 28.0), CAFE_WOOD, "WoodPlanks", collide=False, shadow=False)
    part(f1, refs, st, "MR_ACCassette", (-11.0, CLEAR_H - 0.8, -50.0), (4.6, 0.45, 4.6), (232, 236, 238), "SmoothPlastic", collide=False, shadow=False)
    part(f1, refs, st, "DS_WoodCeiling", (-74.0, CLEAR_H - 0.45, -57.0), (40.0, 0.4, 42.0), CAFE_WOOD, "WoodPlanks", collide=False, shadow=False)
    part(f1, refs, st, "DS_ACCassette", (-74.0, CLEAR_H - 0.8, -57.0), (4.6, 0.45, 4.6), (232, 236, 238), "SmoothPlastic", collide=False, shadow=False)

    # 3. Exposed Industrial Ceiling Steel Beams, AC Ducting & Concrete Columns
    for bx in range(-88, 152, 24):
        part(f1, refs, st, f"BeamX_{bx}", (bx, CLEAR_H - 1.2, -52.0), (1.2, 1.4, 52.0), STEEL_BLACK, "Metal", collide=False, shadow=False)
    for bz in (-64, -44, -22, 6, 36, 68):
        x_start = -92 if bz < 8 else 48
        ln = 150 - x_start
        part(f1, refs, st, f"BeamZ_{bz}", (x_start + ln / 2.0, CLEAR_H - 1.2, bz), (ln, 1.2, 1.2), STEEL_BLACK, "Metal", collide=False, shadow=False)
    # Suspended AC Duct runs along Working Space & East corridor
    part(f1, refs, st, "ACDuct_North", (28.0, CLEAR_H - 2.1, -60.0), (200.0, 1.6, 2.2), DUCT_GREY, "Metal", collide=False, shadow=False)
    part(f1, refs, st, "ACDuct_East", (128.0, CLEAR_H - 2.1, 30.0), (2.2, 1.6, 84.0), DUCT_GREY, "Metal", collide=False, shadow=False)
    # Exposed matte-black & raw-cement structural columns
    for cx, cz in [(-52, -66), (-32, -66), (10, -66), (48, -66), (98, -66), (138, -66), (10, -28), (48, -28), (48, 8), (104, 10), (104, 40), (104, 72)]:
        part(f1, refs, st, f"Col_{cx}_{cz}", (cx, CLEAR_H / 2.0, cz), (2.0, CLEAR_H, 2.0), STEEL_BLACK, "Metal", shadow=False)

    # 4. Authentic 4-Story Exterior Facade Shell (Floors 2-4) + Courtyard Landmarks (Totem, Pergola, Membrane, Hedges!)
    build_upper_facade_shell(f1, refs, st)
    build_exterior_campus_landmarks(f1, refs, st)

    # Main Facade Plaque mounted cleanly on the Floor 2 Cantilever Front Band (1:1 aspect ratio, unstretched!)
    facade = part(f1, refs, st, "FacadeSign_FIKOM_UMI", (-24.0, 16.9, 11.2), (38.0, 3.6, 0.7), STEEL_BLACK, "Metal", collide=False, shadow=False)
    part(f1, refs, st, "FacadeTrim_GoldTop", (-24.0, 18.82, 11.2), (39.0, 0.25, 0.9), UMI_GOLD, "Metal", collide=False, shadow=False)
    part(f1, refs, st, "FacadeTrim_GoldBot", (-24.0, 14.98, 11.2), (39.0, 0.25, 0.9), UMI_GOLD, "Metal", collide=False, shadow=False)
    sign_gui(facade, refs, st, "Back", "FAKULTAS ILMU KOMPUTER", "UNIVERSITAS MUSLIM INDONESIA • KAMPUS II MAKASSAR", (18, 22, 26), (252, 248, 238), UMI_GOLD)

    # 5. Exterior & Interior Walls with Real Door Cutouts (1:1 lantai1.jpeg + real FIKOM materials!)
    # Outer Ground-Floor Podium Envelope: Warm Cream Stone Cladding (fakultas.png!) + Black Plinth Trim
    part(f1, refs, st, "ExtW_North", (28.0, CLEAR_H / 2.0, -80.0), (248.0, CLEAR_H, WALL_T), CREAM_STONE, "Slate")
    part(f1, refs, st, "ExtW_West", (-96.0, CLEAR_H / 2.0, -36.0), (WALL_T, CLEAR_H, 88.0), CREAM_STONE, "Slate")
    wall_with_doors(f1, refs, st, "ExtW_SouthLeft", "X", 8.0, -96.0, 48.0, CREAM_STONE, "Slate", [(-84.0, 7.0), (-42.0, 10.0), (-2.0, 8.0), (28.0, 12.0)])
    part(f1, refs, st, "ExtW_EastNorth", (152.0, CLEAR_H / 2.0, -47.0), (WALL_T, CLEAR_H, 66.0), CREAM_STONE, "Slate")
    part(f1, refs, st, "ExtW_EastSouth", (152.0, CLEAR_H / 2.0, 34.0), (WALL_T, CLEAR_H, 104.0), CREAM_STONE, "Slate")
    part(f1, refs, st, "ExtW_SouthEast", (100.0, CLEAR_H / 2.0, 86.0), (104.0, CLEAR_H, WALL_T), CREAM_STONE, "Slate")
    wall_with_doors(f1, refs, st, "ExtW_SEWest", "Z", 48.0, 8.0, 86.0, CREAM_STONE, "Slate", [(56.0, 8.0), (78.0, 8.0)])

    # Kitchen corridor divider (Z=-66) — Raw brushed concrete
    wall_with_doors(f1, refs, st, "IntW_KT_Div", "X", -66.0, -52.0, 152.0, RAW_CONCRETE, "Concrete", [(-42.0, 6.0), (28.0, 8.0)])
    # West Deanery Wing partitions — Brushed concrete
    wall_with_doors(f1, refs, st, "IntW_DS_East", "Z", -52.0, -80.0, 8.0, RAW_CONCRETE, "Concrete", [(-52.0, 8.0), (-24.0, 6.0), (-2.0, 6.0)])
    part(f1, refs, st, "IntW_DS_South", (-74.0, CLEAR_H / 2.0, -34.0), (44.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_SS_East", (-74.0, CLEAR_H / 2.0, -13.0), (WALL_T, CLEAR_H, 42.0), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_VD13_Div", (-63.0, CLEAR_H / 2.0, -13.0), (22.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")

    # Mid Block (MR, AR_Mid, VD2, AR_Admin) — Authentic Exposed Red Brick facing Working Space (00-16-59.png!)
    wall_with_doors(f1, refs, st, "IntW_Mid_W", "Z", -32.0, -66.0, 8.0, RAW_CONCRETE, "Concrete", [(-50.0, 8.0), (-18.0, 6.0)])
    part(f1, refs, st, "IntW_Mid_E", (10.0, CLEAR_H / 2.0, -29.0), (WALL_T, CLEAR_H, 74.0), EXPOSED_BRICK, "Brick")
    part(f1, refs, st, "IntW_MR_S", (-11.0, CLEAR_H / 2.0, -34.0), (42.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_ARMid_S", (-11.0, CLEAR_H / 2.0, -26.0), (42.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_VD2_E", (-12.0, CLEAR_H / 2.0, -19.0), (WALL_T, CLEAR_H, 14.0), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_VD2_S", (-22.0, CLEAR_H / 2.0, -12.0), (20.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")

    # Authentic Red Exposed Brick feature cladding inside Working Space North/East & Lobby + Red Hydrant Pipes (00-16-59 & 00-18-02!)
    part(f1, refs, st, "WS_BrickFeature_N1", (16.5, 6.5, -65.0), (13.0, 13.0, 0.45), EXPOSED_BRICK, "Brick", collide=False, shadow=False)
    part(f1, refs, st, "WS_BrickFeature_N2", (40.5, 6.5, -65.0), (13.0, 13.0, 0.45), EXPOSED_BRICK, "Brick", collide=False, shadow=False)
    for bpx, bpz in [(-50.8, -42.0), (-33.2, -42.0), (46.8, -36.0), (46.8, -14.0), (66.0, -19.2)]:
        part(f1, refs, st, f"BrickPier_{int(bpx)}_{int(bpz)}", (bpx, 7.2, bpz), (2.2, 14.4, 2.2), EXPOSED_BRICK, "Brick", collide=False, shadow=False)
    # Exposed Red Vertical Fire-Hydrant Standpipes (00-18-02.png & 00-18-08.png signature detail!)
    for hpi, (hpx, hpz) in enumerate([(-33.0, -6.0), (11.2, -14.0), (49.2, -26.0), (49.2, 68.0)]):
        part(f1, refs, st, f"HydrantPipe_{hpi}", (hpx, 7.4, hpz), (0.38, 14.6, 0.38), HAZARD_RED, "Metal", collide=False, shadow=False)
        part(f1, refs, st, f"HydrantBox_{hpi}", (hpx, 3.6, hpz), (1.1, 1.4, 0.8), HAZARD_RED, "Metal", collide=False, shadow=False)
    # Black Typography Wall Mural: "INFORMATION SYSTEM • COMPUTER SCIENCE • NETWORKING" (00-18-02.png!)
    mural = part(f1, refs, st, "FIKOM_TypographyMural", (74.0, 6.8, -26.9), (26.0, 9.6, 0.35), (18, 20, 24), "SmoothPlastic", collide=False, shadow=False)
    sign_gui(mural, refs, st, "Front", "INFORMATION SYSTEM  •  INFORMATICS", "ALGORITHM • DATA SCIENCE • COMPUTER NETWORK • CYBER SECURITY • AI • IoT • FIKOM UMI", (18, 20, 24), (218, 224, 232), (220, 92, 58))

    # Glass partitions with matte-black frames, doorway cutouts & frosted campus stickers (WORKING-SPACE_21 & Gadde-Gadde!)
    build_glass_partition(f1, refs, st, "Glass_DeanFront", -50.0, 6.8, -34.0, 6.8, "DEKANAT FIKOM UMI", door_gap=(-42.0, 10.0))
    build_glass_partition(f1, refs, st, "Glass_WS_Front", 12.0, 6.8, 46.0, 6.8, "WORKING SPACE  •  TARIK", door_gap=(28.0, 12.0))
    build_glass_partition(f1, refs, st, "Glass_GaddeFront", -94.0, 6.8, -76.0, 6.8, "gadde  •  gadde", door_gap=(-84.0, 7.0))
    build_glass_partition(f1, refs, st, "Glass_ProdiTI", 98.0, -28.0, 118.0, -28.0, "PRODI TEKNIK INFORMATIKA", door_gap=(108.0, 8.0))
    build_glass_partition(f1, refs, st, "Glass_ProdiSI", 118.0, -28.0, 138.0, -28.0, "PRODI SISTEM INFORMASI", door_gap=(128.0, 8.0))

    # WH_North / TL_Mid / VD4 / GR / Prodi / AR_East block
    wall_with_doors(f1, refs, st, "IntW_MidCluster_W", "Z", 48.0, -66.0, -28.0, CONCRETE_WALL, "Plaster", [(-49.0, 5.0)])
    wall_with_doors(f1, refs, st, "IntW_WH_S", "X", -54.0, 48.0, 66.0, CONCRETE_WALL, "Plaster", [(56.0, 6.0)])
    part(f1, refs, st, "IntW_TLM_S", (57.0, CLEAR_H / 2.0, -44.0), (18.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_WHCluster_E", (66.0, CLEAR_H / 2.0, -47.0), (WALL_T, CLEAR_H, 38.0), CONCRETE_WALL, "Plaster")
    wall_with_doors(f1, refs, st, "IntW_Prodi_S", "X", -28.0, 48.0, 152.0, CONCRETE_WALL, "Plaster", [(56.0, 6.0), (82.0, 8.0), (108.0, 8.0), (128.0, 8.0), (145.0, 6.0)])
    part(f1, refs, st, "IntW_GR_E", (98.0, CLEAR_H / 2.0, -47.0), (WALL_T, CLEAR_H, 38.0), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_TI_E", (118.0, CLEAR_H / 2.0, -47.0), (WALL_T, CLEAR_H, 38.0), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_SI_E", (138.0, CLEAR_H / 2.0, -47.0), (WALL_T, CLEAR_H, 38.0), CONCRETE_WALL, "Plaster")

    # East Utility (ER1/ER2), BEM/BLM (EL), Musholla (PR/AA), Stairs (ST), Lecturer (LR)
    wall_with_doors(f1, refs, st, "IntW_ER_N", "X", -18.0, 48.0, 152.0, CONCRETE_WALL, "Plaster", [(124.0, 10.0)])
    wall_with_doors(f1, refs, st, "IntW_ER12_Div", "Z", 76.0, -18.0, 10.0, CONCRETE_WALL, "Plaster", [(-4.0, 8.0)])
    wall_with_doors(f1, refs, st, "IntW_ER_EL", "X", 10.0, 48.0, 104.0, CONCRETE_WALL, "Plaster", [(76.0, 8.0)])
    part(f1, refs, st, "IntW_LR_W", (104.0, CLEAR_H / 2.0, 34.0), (WALL_T, CLEAR_H, 104.0), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_EL_S", (76.0, CLEAR_H / 2.0, 40.0), (56.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_PR_E", (74.0, CLEAR_H / 2.0, 56.0), (WALL_T, CLEAR_H, 32.0), CONCRETE_WALL, "Plaster")
    part(f1, refs, st, "IntW_PR_S", (76.0, CLEAR_H / 2.0, 72.0), (56.0, CLEAR_H, WALL_T), CONCRETE_WALL, "Plaster")
    # EL 3-section partitions (BEM/BLM rooms per lantai1.jpeg)
    part(f1, refs, st, "IntW_EL_Sub1", (68.0, CLEAR_H / 2.0, 26.0), (WALL_T, CLEAR_H, 28.0), (144, 184, 192), "Plaster")
    part(f1, refs, st, "IntW_EL_Sub2", (86.0, CLEAR_H / 2.0, 26.0), (WALL_T, CLEAR_H, 28.0), (144, 184, 192), "Plaster")

    # 6. Two Detailed 3D Gazebos (GZ West & GZ East)
    build_gazebo(f1, refs, st, "Gazebo_West", -67.0, 58.0)
    build_gazebo(f1, refs, st, "Gazebo_East", 1.0, 58.0)

    # 7. Rich Authentic Room Interiors (matched to WORKING-SPACE_21, 00-16-59, Gadde-Gadde & foto_HD_2!)
    # Working Space (WS): Light-Oak organic curved tables, wooden crate stools, trophy cabinet, Visi-Misi board & warm tungsten track spots!
    # (Keep north spawn zone Z < -34 clear!)
    build_ws_curved_table(f1, refs, st, "WSCurved_N", 29.0, -22.0)
    build_ws_curved_table(f1, refs, st, "WSCurved_S", 29.0, -7.0)
    for i, (wx, wz) in enumerate([(18, -22), (36, -22), (34, -8), (18, -8)]):
        build_light_fixture(f1, refs, st, f"Light_WS_Pendant_{i}", wx, wz, WARM_TUNGSTEN, 1.05, 28.0, pendant=True, shadows=(i in (0, 2)))
    # Authentic Glass Trophy Cabinet (Lemari Piala FIKOM UMI from 00-16-59.png!)
    part(f1, refs, st, "WS_TrophyBase", (44.8, 1.2, 2.5), (2.4, 2.4, 6.0), STEEL_BLACK, "Metal", shadow=False)
    part(f1, refs, st, "WS_TrophyGlass", (44.8, 5.2, 2.5), (2.2, 5.6, 5.6), GLASS_INTERIOR, "Glass", trans=0.62, shadow=False)
    for ti, tzp in enumerate((0.8, 2.5, 4.2)):
        part(f1, refs, st, f"WS_TrophyCup_{ti}", (44.8, 4.2 + (ti % 2) * 1.4, tzp), (0.7, 1.3, 0.7), UMI_GOLD, "Metal", collide=False, shadow=False)
    # Visi & Misi FIKOM UMI Acrylic Board on Red Brick Wall (00-16-59.png!)
    visi = part(f1, refs, st, "WS_VisiMisiBoard", (11.1, 6.6, -22.0), (0.3, 4.8, 10.0), (242, 240, 234), "SmoothPlastic", collide=False, shadow=False)
    sign_gui(visi, refs, st, "Right", "VISI & MISI FIKOM UMI", "FAKULTAS ILMU KOMPUTER • UNGGUL & BERKARAKTER ISLAMI", (242, 240, 234), (24, 30, 38), UMI_EMERALD)
    # Dean of Senate (DS): Executive desk, UMI crest backdrop, bookshelf, leather sofa
    build_desk_set(f1, refs, st, "DS_ExecDesk", -74.0, -68.0, 12.0, 5.0)
    build_shelf_rack(f1, refs, st, "DS_Bookshelf", -93.0, -58.0, 2.4, 18.0, DARK_TEAK)
    part(f1, refs, st, "DS_UMICrest", (-74.0, 8.0, -78.6), (14.0, 6.0, 0.5), UMI_EMERALD, "SmoothPlastic")
    part(f1, refs, st, "DS_Sofa", (-68.0, 1.6, -42.0), (14.0, 3.2, 4.2), (62, 42, 34), "Fabric")
    # Meeting Room (MR): Long conference table + 10 chairs + Smart TV!
    part(f1, refs, st, "MR_ConfTable", (-11.0, 2.8, -50.0), (24.0, 0.6, 8.0), DARK_TEAK, "WoodPlanks")
    part(f1, refs, st, "MR_TableBase", (-11.0, 1.3, -50.0), (18.0, 2.4, 4.0), STEEL_BLACK, "Metal")
    for ci in range(5):
        cx = -20.0 + ci * 4.5
        part(f1, refs, st, f"MR_ChairN_{ci}", (cx, 1.8, -56.0), (2.4, 3.2, 2.4), (36, 40, 48), "Fabric")
        part(f1, refs, st, f"MR_ChairS_{ci}", (cx, 1.8, -44.0), (2.4, 3.2, 2.4), (36, 40, 48), "Fabric")
    smart_tv = part(f1, refs, st, "MR_SmartTV", (8.8, 7.2, -50.0), (0.6, 6.5, 13.0), (24, 36, 48), "Neon", collide=False)
    sign_gui(smart_tv, refs, st, "Left", "SIDANG FIKOM UMI", "23:45 WITA — MODE LOCKDOWN", (12, 22, 30), (200, 232, 255), UMI_GOLD)
    # Vice Dean Offices & Admin Counters
    for nm, vx, vz in [("VD1", -64, -20), ("VD2", -20, -18), ("VD3", -64, -2), ("VD4", 58, -39)]:
        build_desk_set(f1, refs, st, f"{nm}_Desk", vx, vz, 7.5, 3.6)
    part(f1, refs, st, "AR_AdminCounter", (-12.0, 2.0, 2.5), (26.0, 4.0, 3.0), DARK_TEAK, "Wood")
    # Small Shop (SS): Authentic "gadde • gadde" FIKOM Mini-Mart (white-red snack racks + POS cashier counter!)
    part(f1, refs, st, "SS_Counter", (-82.0, 1.9, -1.5), (10.0, 3.8, 3.0), (236, 238, 240), "SmoothPlastic", shadow=False)
    part(f1, refs, st, "SS_POSMonitor", (-82.0, 4.6, -1.5), (2.2, 1.6, 0.3), (48, 74, 92), "Neon", collide=False, shadow=False)
    build_shelf_rack(f1, refs, st, "SS_SnackRack1", -93.0, -16.0, 2.2, 16.0, (232, 234, 236))
    build_shelf_rack(f1, refs, st, "SS_SnackRack2", -77.5, -18.0, 2.2, 14.0, (232, 234, 236))
    part(f1, refs, st, "SS_RackAccent1", (-91.8, 4.2, -16.0), (0.2, 8.2, 0.4), HAZARD_RED, "Metal", collide=False, shadow=False)
    part(f1, refs, st, "SS_RackAccent2", (-78.7, 4.2, -18.0), (0.2, 8.2, 0.4), HAZARD_RED, "Metal", collide=False, shadow=False)
    # Guest Room (GR): Sofa set & coffee table
    part(f1, refs, st, "GR_SofaA", (82.0, 1.6, -40.5), (14.0, 3.2, 3.8), UMI_EMERALD, "Fabric")
    part(f1, refs, st, "GR_CoffeeTbl", (82.0, 1.2, -34.5), (7.0, 2.0, 3.6), CAFE_WOOD, "Wood")
    # Prodi TI & SI desks & whiteboards
    for nm, px in [("TI", 108), ("SI", 128)]:
        build_desk_set(f1, refs, st, f"{nm}_HeadDesk", px, -56.0, 9.0, 4.0)
        build_desk_set(f1, refs, st, f"{nm}_SecDesk", px, -42.0, 8.0, 3.6)
        part(f1, refs, st, f"{nm}_Board", (px, 6.8, -64.8), (11.0, 4.2, 0.4), (234, 238, 240), "SmoothPlastic")
    # Archive racks in AR_Mid, AR_East, WH_North, ER1_Logistics, ER2_Archive
    for nm, rx, rz, rd in [
        ("ARMid_R1", -24, -30, 3.0), ("ARMid_R2", -8, -30, 3.0),
        ("AREast_R1", 145, -56, 12.0), ("AREast_R2", 145, -38, 12.0),
        ("WH_R1", 52, -62, 6.0), ("ER1_R1", 62, -10, 10.0), ("ER1_R2", 70, 2, 10.0),
        ("ER2_ServerA", 82, -10, 10.0), ("ER2_ServerB", 98, -10, 10.0),
    ]:
        build_shelf_rack(f1, refs, st, nm, rx, rz, 2.6, rd)
    # Emergency Server Terminal (FikomRadioConsole tag preserved!) in F1_ER2_Archive
    radio = part(f1, refs, st, RADIO_CONSOLE[0], (RADIO_CONSOLE[2], 2.2, RADIO_CONSOLE[3]), (10.0, 4.4, 4.2), UMI_EMERALD, "DiamondPlate", tags=["FikomRadioConsole"])
    sign_gui(radio, refs, st, "Front", "TERMINAL SERVER DARURAT", "TAHAN SIARAN EVAKUASI 100%", (12, 34, 24), (242, 248, 238), UMI_GOLD)
    # CCTV Monitor Desk in F1_AR_Admin
    cctv_term = part(f1, refs, st, CCTV_TERMINAL[0], (CCTV_TERMINAL[2], 2.2, CCTV_TERMINAL[3]), (10.0, 4.4, 3.8), STEEL_BLACK, "Metal", tags=["FikomCCTV"])
    sign_gui(cctv_term, refs, st, "Back", "TERMINAL 16 CCTV", "TEKAN E — CAM-01 s/d CAM-16", (10, 22, 14), (118, 255, 152), UMI_GOLD)
    # BEM & BLM (EL) 3-section tables & whiteboards
    for i, ex in enumerate((58, 77, 95)):
        build_cafe_table(f1, refs, st, f"EL_Table_{i}", ex, 24.0)
        part(f1, refs, st, f"EL_Board_{i}", (ex, 6.8, 38.8), (11.0, 4.0, 0.4), (236, 240, 242), "SmoothPlastic")
    # Musholla (PR) Deep Emerald Carpet + Ablution (AA) Blue-White Tiles + Mihrab Arch
    part(f1, refs, st, "PR_Carpet", (61.0, 0.22, 54.0), (22.0, 0.16, 22.0), MUSHOLLA_GREEN, "Carpet")
    part(f1, refs, st, "PR_Mihrab", (49.2, 6.0, 54.0), (1.0, 12.0, 9.0), UMI_EMERALD, "Marble")
    part(f1, refs, st, "PR_MihrabGold", (49.5, 11.4, 54.0), (1.2, 0.8, 10.0), UMI_GOLD, "Metal")
    part(f1, refs, st, "AA_MenTiles", (56.0, 0.24, 68.5), (12.0, 0.18, 6.0), ABLUTION_TILE, "CeramicTiles")
    part(f1, refs, st, "AA_WomenTiles", (68.0, 0.24, 68.5), (11.0, 0.18, 6.0), ABLUTION_TILE, "CeramicTiles")
    # Lecturer Room (LR): 10 rich faculty cubicles!
    for idx in range(10):
        col = idx % 2
        row = idx // 2
        lx = 116.0 if col == 0 else 138.0
        lz = -2.0 + row * 17.5
        build_desk_set(f1, refs, st, f"LR_Cubicle_{idx+1}", lx, lz, 8.5, 4.0)
        part(f1, refs, st, f"LR_Divider_{idx+1}", (lx, 2.8, lz - 5.2), (10.0, 5.2, 0.4), WALL_AGED, "Fabric")
    # South Staircase (ST) stepped treads + "LANTAI 2 IC-LABS — TERKUNCI" barrier!
    for si in range(8):
        part(f1, refs, st, f"ST_Step_{si+1}", (58.0 + si * 4.2, 0.6 + si * 0.9, 79.0), (4.2, 1.2 + si * 1.8, 10.0), CONCRETE_DARK, "Concrete")
    barrier = part(f1, refs, st, "ST_LockBarrier", (54.0, 3.8, 79.0), (1.0, 5.2, 11.5), HAZARD_RED, "Metal")
    sign_gui(barrier, refs, st, "Left", "LANTAI 2 IC-LABS", "DITUTUP / TERKUNCI — 23:45 WITA", (64, 14, 14), (255, 240, 210), UMI_GOLD)

    # 8. Room Signage Plaques (ALL 29 canonical rooms using LoreData.RoomSigns!)
    for rid, _, x1, x2, z1, z2, _, enclosed in ROOMS:
        plate, title_id, warn = ROOM_SIGNS[rid]
        cx, cz = (x1 + x2) / 2.0, (z1 + z2) / 2.0
        sy = 10.6 if enclosed else 8.8
        sp = part(f1, refs, st, f"Sign_{rid}", (cx, sy, z1 + 1.2), (11.0, 2.3, 0.4), UMI_EMERALD, "Metal", collide=False)
        sign_gui(sp, refs, st, "Back", f"{plate} // {title_id}", warn or "")

    # 9. Ceiling Fluorescent Fixtures across all interior rooms (8 total shadows=True: 6 rooms + 2 WS pendants)
    hero_shadow_rooms = {
        "F1_DS_Dean",
        "F1_MR_Meeting",
        "F1_ER1_Logistics",
        "F1_ER2_Archive",
        "F1_ProdiTI",
        "F1_LR_Lecturer",
    }
    for rid, _, x1, x2, z1, z2, _, enclosed in ROOMS:
        if not enclosed or rid == "F1_WS_WorkingSpace":
            continue
        cx, cz = (x1 + x2) / 2.0, (z1 + z2) / 2.0
        lrgb = WARM_TUNGSTEN if rid in ("F1_PR_Musholla", "F1_GR_Guest", "F1_DS_Dean") else COOL_FLUOR
        build_light_fixture(f1, refs, st, f"Light_{rid}", cx, cz, lrgb, 0.95, 32.0, shadows=(rid in hero_shadow_rooms))

    # 10. Interactive Gameplay Anchors (100% synced with SHARED_CONTRACTS.md Section 6!)
    # 20 Spawns in F1_WS_WorkingSpace (flush & invisible so marble floor looks clean)
    for i, (sx, sy, sz) in enumerate(SPAWN_POSITIONS, start=1):
        part(f1, refs, st, f"Spawn_{i:02d}", (sx, 0.25, sz), (4.0, 0.2, 4.0), UMI_EMERALD, "SmoothPlastic", cls="SpawnLocation", collide=False, shadow=False, trans=1.0, tags=["FikomSpawn"])
    # 24 Doors with frame jambs, steel lever handles & metallic kickplates
    for did, _, dx, dz, dw, rot_deg in DOORS:
        build_door_with_hardware(f1, refs, st, did, dx, dz, dw, rot_deg)
    # 28 Lockers + 12 Under-Desks
    for lid, _, lx, lz, rot_deg in LOCKERS:
        part(f1, refs, st, lid, (lx, 4.0, lz), (3.2, 8.0, 2.6), (56, 78, 72), "Metal", rot=rot_y(rot_deg), tags=["FikomLocker"])
    for did, _, dx, dz in UNDER_DESKS:
        part(f1, refs, st, did, (dx, 2.6, dz), (5.8, 0.5, 3.6), CAFE_WOOD, "Wood", tags=["FikomUnderDesk"])
    # 12 Thesis Tapes / Investigation Logs
    for tid, _, tx, tz in THESIS_TAPES:
        part(f1, refs, st, f"{tid}_Stand", (tx, 1.4, tz), (2.6, 2.8, 2.2), DARK_TEAK, "Wood")
        tp = part(f1, refs, st, tid, (tx, 3.05, tz), (1.5, 0.4, 1.0), UMI_GOLD, "Neon", collide=False, tags=["FikomThesisTape"])
        point_light(tp, refs, st, (255, 212, 92), 0.75, 10.0)
    # 3 Breakers, 8 Fuse Sockets, 10 Fuse Items
    for bid, _, bx, bz in BREAKERS:
        bp = part(f1, refs, st, bid, (bx, 4.5, bz), (3.8, 6.0, 1.6), (48, 56, 62), "DiamondPlate", tags=["FikomBreaker"])
        sign_gui(bp, refs, st, "Back", f"MCB {bid}", "TARIK TUAS", (28, 22, 14), UMI_GOLD)
    for sid, _, sx, sz in FUSE_SOCKETS:
        part(f1, refs, st, sid, (sx, 4.0, sz), (2.2, 3.0, 1.2), (56, 64, 70), "DiamondPlate", tags=["FikomFuseSocket"])
    for fid, _, fx, fz in FUSE_ITEMS:
        fp = part(f1, refs, st, fid, (fx, 1.4, fz), (1.3, 0.75, 0.75), (118, 255, 152), "Neon", collide=False, tags=["FikomFuseItem"])
        point_light(fp, refs, st, (118, 255, 152), 0.65, 9.0)
    # 16 CCTV Cameras (orange dots 01..16!)
    for cid, _, cx, cz, tx, tz in CCTV_CAMERAS:
        cy = CLEAR_H - 1.8
        part(f1, refs, st, cid, (cx, cy, cz), (1.3, 0.9, 2.0), STEEL_BLACK, "Metal", rot=look_at(cx, cy, cz, tx, 4.0, tz), collide=False, tags=["FikomCCTV"])
        part(f1, refs, st, f"{cid}_LED", (cx, cy + 0.6, cz), (0.35, 0.35, 0.35), (255, 148, 42), "Neon", collide=False)
    # 2 Exit Shutters
    for eid, _, ex, ez, ew, eh, rot_deg in EXIT_SHUTTERS:
        sh = part(f1, refs, st, eid, (ex, eh / 2.0, ez), (ew, eh, 1.8), HAZARD_RED, "CorrodedMetal", rot=rot_y(rot_deg), tags=["FikomExitShutter"])
        sign_gui(sh, refs, st, "Front" if rot_deg == 0 else "Right", f"GERBANG KELUAR // {eid}", "EVAKUASI FIKOM UMI", (56, 16, 16), (255, 240, 210), UMI_GOLD)

    # v1.3.0: 5 Glowing CRT Coding Terminals (FikomCodeTerminal) — visible beacons in pitch-black horror!
    coding_terminals = [
        ("TERM-L1-WS", 22.0, -54.0, "Back", "TERMINAL LV.1 (MUDAH)", "NYALAKAN LAMPU WS • TEKAN E", (32, 230, 118)),
        ("TERM-L1-DEAN", -42.0, -34.0, "Back", "TERMINAL LV.1 (MUDAH)", "RELAY DEKANAT • TEKAN E", (32, 230, 118)),
        ("TERM-L2-PRODI", 108.0, -48.0, "Back", "TERMINAL LV.2 (C++)", "FIREWALL PRODI • BUTUH CLUE MR", (240, 180, 48)),
        ("TERM-L2-ER1", 60.0, -6.0, "Back", "TERMINAL LV.2 (PYTHON)", "GENSET ER1 • BUTUH CLUE LR", (240, 180, 48)),
        ("TERM-L3-KILLSWITCH", 88.0, -4.0, "Back", "KILL-SWITCH EXORCISM", "LEVEL 3 FINAL • MUSNAHKAN SETAN!", (235, 42, 48)),
    ]
    for tid, tx, tz, tface, ttitle, tsub, glow_rgb in coding_terminals:
        part(f1, refs, st, f"{tid}_Desk", (tx, 1.4, tz), (4.6, 2.8, 2.4), STEEL_BLACK, "Metal", shadow=False)
        term = part(f1, refs, st, tid, (tx, 3.8, tz), (4.0, 2.6, 1.2), (14, 24, 20), "SmoothPlastic", shadow=False, tags=["FikomCodeTerminal"])
        sign_gui(term, refs, st, tface, ttitle, tsub, (8, 18, 14), glow_rgb, UMI_GOLD)
        crt_bar = part(f1, refs, st, f"{tid}_Glow", (tx, 5.25, tz), (3.8, 0.25, 0.4), glow_rgb, "Neon", collide=False, shadow=False)
        point_light(crt_bar, refs, st, glow_rgb, 0.85, 13.0, shadows=False)

    # v1.3.0: 3 Asymmetric Co-op Clue Whiteboards (FikomClueBoard)
    clue_boards = [
        ("CLUE-MR", 6.0, -50.0, "Left", "CLUE PRODI TI (MR)", "int PIN_PRODI = 404;"),
        ("CLUE-LR", 124.0, 26.0, "Back", "CLUE GENSET ER1 (LR)", "PORT_GENSET = 8080"),
        ("CLUE-PRODI", 128.0, -62.0, "Back", "CLUE KILL-SWITCH (SI)", 'KEY_PURGE = "UMI_0xDEAD"'),
    ]
    for cid, cx, cz, cface, ctitle, cval in clue_boards:
        crot = rot_y(90 if cface in ("Left", "Right") else 0)
        cb = part(f1, refs, st, cid, (cx, 5.2, cz), (6.4, 3.6, 0.4), (228, 232, 230), "SmoothPlastic", rot=crot, collide=False, shadow=False, tags=["FikomClueBoard"])
        sign_gui(cb, refs, st, cface, ctitle, cval, (20, 28, 36), (255, 224, 110), (118, 255, 152))

    # v1.3.0: 6 Faint Crimson Emergency Corridor Beacons (ominous horror depth when main lights are OFF)
    for ei, (ex, ez) in enumerate([(28.0, -64.0), (-42.0, -6.0), (48.0, -24.0), (102.0, -22.0), (76.0, 12.0), (124.0, 48.0)]):
        eb = part(f1, refs, st, f"EmergRed_{ei}", (ex, 11.4, ez), (1.8, 0.45, 0.5), (186, 18, 22), "Neon", collide=False, shadow=False)
        point_light(eb, refs, st, (190, 20, 24), 0.55, 16.0, shadows=False)
    # Safe Zones
    for szid, _, _, sx, sz, w, d in SAFE_ZONES:
        part(f1, refs, st, szid, (sx, 5.0, sz), (w, 10.0, d), UMI_EMERALD, "SmoothPlastic", collide=False, shadow=False, trans=0.92, tags=["FikomSafeZone"])
    # 50 Symmetric Connected Waypoints
    for wid, _, wx, wz, _ in WAYPOINTS:
        part(f1, refs, st, wid, (wx, 3.0, wz), (1.4, 1.4, 1.4), UMI_GOLD, "Neon", collide=False, shadow=False, trans=0.95, tags=["FikomWaypoint"])

    # Additional Makassar campus architectural details (exterior bollards, matte-black louvers, rooftop HVAC on Floor 4 roof)
    for i in range(12):
        bx = -92.0 + i * 12.0
        part(f1, refs, st, f"PlazaBollard_{i}", (bx, 1.5, 17.5), (0.65, 3.0, 0.65), STEEL_BLACK, "Metal", shadow=False)
        part(f1, refs, st, f"PlazaBollardCap_{i}", (bx, 3.1, 17.5), (0.75, 0.3, 0.75), WARM_TUNGSTEN, "Neon", collide=False, shadow=False)
    for r_idx in range(10):
        part(f1, refs, st, f"RoofHVAC_{r_idx}", (-72.0 + r_idx * 20.0, 59.8, -56.0), (5.2, 2.2, 4.0), DUCT_GREY, "Metal", collide=False, shadow=False)

    # --- High-Fidelity Industrial-Modern FIKOM UMI Polish ---
    # 1. Ground-floor matte-black plinth trim & vertical architectural mullions
    part(f1, refs, st, "Plinth_FrontSW", (-24.0, 0.55, 8.95), (144.0, 1.1, 0.35), STEEL_BLACK, "Metal", collide=False, shadow=False)
    for i in range(16):
        lz = -76.0 + i * 9.8
        part(f1, refs, st, f"FacadeLouver_E_{i}", (153.1, 7.5, lz), (0.7, 13.0, 0.45), STEEL_BLACK, "Metal", collide=False, shadow=False)
    for i in range(10):
        lz = -74.0 + i * 7.8
        part(f1, refs, st, f"FacadeLouver_W_{i}", (-97.1, 7.5, lz), (0.7, 13.0, 0.45), STEEL_BLACK, "Metal", collide=False, shadow=False)

    # 2. Matte-black & concrete structural column bases
    for cx, cz in [(-52, -66), (-32, -66), (10, -66), (48, -66), (98, -66), (138, -66), (10, -28), (48, -28), (48, 8), (104, 10), (104, 40), (104, 72)]:
        part(f1, refs, st, f"ColBase_{cx}_{cz}", (cx, 0.7, cz), (2.3, 1.4, 2.3), CONCRETE_DARK, "Concrete", shadow=False)

    # 3. 8 Mading Campus Bulletin Boards (synced with LoreData.MadingPosts)
    mading_specs = [
        ("MADING_01_LEMBUR_WITA", 11.4, -36.0, "Right", "LEMBUR > 22:00 WITA"),
        ("MADING_02_IC_LABS_LT2", 46.8, 72.0, "Left", "IC-LABS LT.2 DITUTUP"),
        ("MADING_03_PRODI_TI_SI", 116.8, -42.0, "Left", "BERKAS SKRIPSI TI/SI"),
        ("MADING_04_BEM_BLM", 58.0, 11.2, "Back", "TATA TERTIB BEM/BLM"),
        ("MADING_05_MUSHOLLA_AA", 72.8, 48.0, "Left", "TATA TERTIB MUSHOLLA"),
        ("MADING_06_LOGISTIK_ER1", 49.2, -10.0, "Right", "INVENTARIS LOGISTIK ER1"),
        ("MADING_07_KOPERASI_SS", -75.2, 2.0, "Left", "JAM SMALL SHOP 22:00"),
        ("MADING_08_CCTV_16", 8.8, -2.0, "Left", "PANDUAN 16 KANAL CCTV"),
    ]
    for mid, mx, mz, mface, mtitle in mading_specs:
        mrot = rot_y(90 if mface in ("Left", "Right") else 0)
        mb = part(f1, refs, st, mid, (mx, 5.2, mz), (7.6, 4.6, 0.45), CAFE_WOOD, "Wood", rot=mrot, collide=False)
        sign_gui(mb, refs, st, mface, f"MADING // {mtitle}", "FIKOM UMI MAKASSAR", (36, 30, 24), (242, 232, 206), UMI_GOLD)
        part(f1, refs, st, f"{mid}_Frame", (mx, 7.6, mz), (7.8, 0.35, 0.55), UMI_EMERALD, "Metal", rot=mrot, collide=False)

    # 4. Exterior Makassar Night Courtyard Street Lamps & Parking Striping
    for i, (lx, lz) in enumerate([(-160, -68), (-160, -2), (-118, -68), (-118, -2), (-90, 74), (-48, 74), (24, 74)]):
        part(f1, refs, st, f"YardLampPole_{i}", (lx, 6.0, lz), (0.6, 12.0, 0.6), STEEL_BLACK, "Metal")
        part(f1, refs, st, f"YardLampArm_{i}", (lx + 1.2, 11.8, lz), (2.8, 0.4, 0.5), STEEL_BLACK, "Metal", collide=False)
        head = part(f1, refs, st, f"YardLampHead_{i}", (lx + 2.2, 11.5, lz), (1.4, 0.4, 1.4), WARM_TUNGSTEN, "Neon", collide=False, shadow=False)
        if i % 2 == 0:
            point_light(head, refs, st, WARM_TUNGSTEN, 0.85, 28.0)
    for i in range(9):
        part(f1, refs, st, f"ParkLine_{i}", (-166.0 + i * 7.0, 0.14, -56.0), (0.4, 0.08, 16.0), (218, 214, 198), "SmoothPlastic", collide=False)
        part(f1, refs, st, f"ParkLineS_{i}", (-166.0 + i * 7.0, 0.14, -10.0), (0.4, 0.08, 16.0), (218, 214, 198), "SmoothPlastic", collide=False)

    # 5. Server Rack LED strips (ER2), Kitchen counter/sink (KT), Toilet stalls (TL) & Thesis stacks
    for si, sx in enumerate((82.0, 98.0)):
        for li in range(6):
            lcol = (48, 224, 125) if li % 2 == 0 else (255, 192, 62)
            part(f1, refs, st, f"ER2_LED_{si}_{li}", (sx, 1.8 + li * 1.1, -4.8), (1.8, 0.25, 0.2), lcol, "Neon", collide=False)
    for ki in range(4):
        kx = -18.0 + ki * 26.0
        part(f1, refs, st, f"KT_Counter_{ki}", (kx, 1.8, -77.5), (12.0, 3.6, 3.0), (192, 198, 202), "Marble")
        part(f1, refs, st, f"KT_Sink_{ki}", (kx, 3.7, -77.5), (3.2, 0.3, 2.2), (112, 122, 128), "Metal")
    for ti in range(3):
        part(f1, refs, st, f"TLD_Stall_{ti}", (-48.0 + ti * 6.0, 3.5, -75.0), (0.4, 7.0, 6.0), ABLUTION_TILE, "CeramicTiles")
        part(f1, refs, st, f"TLM_Stall_{ti}", (52.0 + ti * 5.0, 3.5, -49.0), (0.4, 7.0, 6.0), ABLUTION_TILE, "CeramicTiles")
    # Thesis / Archive paper stacks on lecturer, admin, and Prodi desks
    for idx, (px, pz) in enumerate([(-74, -67), (-12, -49), (-16, 2), (108, -55), (128, -55), (116, -2), (138, 15), (116, 33), (138, 50), (116, 68)]):
        part(f1, refs, st, f"ThesisStack_{idx}_A", (px + 2.2, 3.25, pz), (1.2, 0.6, 1.5), (236, 232, 222), "Fabric", collide=False)
        part(f1, refs, st, f"ThesisStack_{idx}_B", (px + 2.2, 3.7, pz + 0.1), (1.1, 0.35, 1.4), UMI_EMERALD, "Fabric", collide=False)
    # Additional Working Space laptops, espresso counter & potted indoor palms
    part(f1, refs, st, "WS_CoffeeBar", (36.0, 2.0, -61.5), (16.0, 4.0, 3.2), CAFE_WOOD, "WoodPlanks")
    part(f1, refs, st, "WS_EspressoMach", (32.0, 4.8, -61.5), (3.4, 1.8, 2.2), STEEL_BLACK, "Metal")
    part(f1, refs, st, "WS_MenuBoard", (36.0, 8.2, -64.8), (12.0, 3.2, 0.35), (24, 28, 30), "Slate", collide=False)
    for pi, (px, pz) in enumerate([(12, 4), (44, 4), (12, -62), (-48, 2), (-36, 2), (108, 82), (148, 82), (-92, 4)]):
        part(f1, refs, st, f"Pot_{pi}", (px, 1.1, pz), (2.0, 2.2, 2.0), CONCRETE_DARK, "Concrete")
        part(f1, refs, st, f"Plant_{pi}", (px, 3.0, pz), (2.6, 2.2, 2.6), UMI_EMERALD, "Grass", collide=False)
    # Raised corridor ceiling light baffles inside Working Space
    for bi in range(8):
        part(f1, refs, st, f"WS_Baffle_{bi}", (28.0, 12.6, -54.0 + bi * 8.0), (28.0, 1.2, 0.5), CAFE_WOOD, "Wood", collide=False)
    # Campus exterior benches flanking Gazebo Walkway (Light Oak + Matte Black Steel)
    for bi, bz in enumerate((48.0, 62.0)):
        part(f1, refs, st, f"WalkBenchW_{bi}", (-44.0, 1.4, bz), (2.0, 0.55, 6.8), OAK_WOOD, "WoodPlanks", shadow=False)
        part(f1, refs, st, f"WalkBenchWLeg_{bi}", (-44.0, 0.6, bz), (1.4, 1.2, 5.2), STEEL_BLACK, "Metal", shadow=False)
        part(f1, refs, st, f"WalkBenchE_{bi}", (-20.0, 1.4, bz), (2.0, 0.55, 6.8), OAK_WOOD, "WoodPlanks", shadow=False)
        part(f1, refs, st, f"WalkBenchELeg_{bi}", (-20.0, 0.6, bz), (1.4, 1.2, 5.2), STEEL_BLACK, "Metal", shadow=False)
    # Extra interior shelving boxes in ER1 & AR_East + hallway directional signs
    for si in range(10):
        part(f1, refs, st, f"ER1_Crate_{si}", (54.0 + (si % 5) * 4.2, 1.1, 6.0 if si < 5 else -15.0), (3.0, 2.2, 2.6), CAFE_WOOD, "Wood", shadow=False)
        part(f1, refs, st, f"ARE_Box_{si}", (141.5 + (si % 2) * 5.0, 1.0, -62.0 + (si // 2) * 6.5), (2.8, 2.0, 2.8), (138, 118, 86), "Fabric", shadow=False)
    # Safety fire extinguishers & AC split wall units inside wing corridors
    for fi, (fx, fz) in enumerate([(-34, -40), (12, -32), (46, -24), (106, -12), (50, 26), (106, 48)]):
        part(f1, refs, st, f"APAR_{fi}", (fx, 2.4, fz), (0.8, 2.4, 0.8), HAZARD_RED, "Metal", collide=False)
        part(f1, refs, st, f"ACUnit_{fi}", (fx, 10.2, fz + 2.0), (1.2, 1.6, 4.4), (232, 236, 238), "SmoothPlastic", collide=False)

    # Architectural & creepy abandoned FIKOM campus horror dressing (shadow=False, collide=False)
    build_horror_campus_details(f1, refs, st)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root, space="  ")
    ET.ElementTree(root).write(out_path, encoding="utf-8", xml_declaration=True)
    return st


def generate_lighting_rbxmx(out_path: pathlib.Path) -> None:
    refs = Refs()
    root = ET.Element("roblox", {"version": "4"})
    fx = folder(root, refs, "HorrorEffects")

    # Synced 1:1 with AssetManifest.LightingPresets.LockdownAmbient (v2.1.0 navigable horror!)
    at = ET.SubElement(fx, "Item", {"class": "Atmosphere", "referent": refs.next()})
    ap = ET.SubElement(at, "Properties")
    p_str(ap, "Name", "FikomAtmosphere"); p_flt(ap, "Density", 0.34); p_flt(ap, "Offset", 0.14)
    p_col3(ap, "Color", 18, 26, 44); p_col3(ap, "Decay", 7, 10, 18); p_flt(ap, "Glare", 0.0); p_flt(ap, "Haze", 1.9)

    cc = ET.SubElement(fx, "Item", {"class": "ColorCorrectionEffect", "referent": refs.next()})
    cp = ET.SubElement(cc, "Properties")
    p_str(cp, "Name", "FikomColorCorrection"); p_flt(cp, "Brightness", 0.02); p_flt(cp, "Contrast", 0.24)
    p_flt(cp, "Saturation", -0.18); p_col3(cp, "TintColor", 214, 224, 240); p_bool(cp, "Enabled", True)

    bl = ET.SubElement(fx, "Item", {"class": "BloomEffect", "referent": refs.next()})
    bp = ET.SubElement(bl, "Properties")
    p_str(bp, "Name", "FikomBloom"); p_flt(bp, "Intensity", 0.58); p_flt(bp, "Size", 24.0)
    p_flt(bp, "Threshold", 1.08); p_bool(bp, "Enabled", True)

    df = ET.SubElement(fx, "Item", {"class": "DepthOfFieldEffect", "referent": refs.next()})
    dp = ET.SubElement(df, "Properties")
    p_str(dp, "Name", "FikomDepthOfField"); p_bool(dp, "Enabled", True); p_flt(dp, "FarIntensity", 0.12)
    p_flt(dp, "FocusDistance", 52.0); p_flt(dp, "InFocusRadius", 48.0); p_flt(dp, "NearIntensity", 0.04)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(root, space="  ")
    ET.ElementTree(root).write(out_path, encoding="utf-8", xml_declaration=True)


def generate_blueprint_png(out_path: pathlib.Path, total_parts: int) -> None:
    fig, ax = plt.subplots(figsize=(18, 10.5), facecolor="#0a0e14")
    ax.set_facecolor("#0f1722")
    ax.set_xlim(-186, 162)
    ax.set_ylim(-92, 96)
    ax.invert_yaxis()
    ax.set_aspect("equal")
    ax.grid(True, color="#1f2d3d", linestyle=":", linewidth=0.5)
    ax.tick_params(colors="#6c7d8e", labelsize=8)

    fig.suptitle(
        "MALAM DI GEDUNG FIKOM UMI MAKASSAR — LANTAI 1 ARCHITECTURAL BLUEPRINT (1:1 lantai1.jpeg)",
        color="#eae4d6",
        fontsize=16,
        fontweight="bold",
        y=0.96,
    )
    fig.text(
        0.5,
        0.922,
        f"29 Rooms • {total_parts} Anchored BaseParts • 16 CCTV Cameras (CAM-01..16) • 20 WS Spawns • 28 Lockers • 12 Tapes • 3 Breakers • 8 Fuses • {len(WAYPOINTS)} AI Waypoints • WITA",
        color="#8eb8c8",
        fontsize=10,
        ha="center",
    )

    for rid, disp, x1, x2, z1, z2, tint, _ in ROOMS:
        rect = patches.Rectangle((x1, z1), x2 - x1, z2 - z1, facecolor=tint, edgecolor="#e2e8f0", linewidth=1.2, alpha=0.78)
        ax.add_patch(rect)
        fs = 6.3 if (x2 - x1) < 24 or (z2 - z1) < 16 else 7.6
        ax.text((x1 + x2) / 2, (z1 + z2) / 2 - 2.2, disp, color="#ffffff", fontsize=fs, fontweight="bold", ha="center", va="center")
        ax.text((x1 + x2) / 2, (z1 + z2) / 2 + 4.0, rid, color="#d6e2ec", fontsize=5.2, ha="center", va="center", alpha=0.88)

    wp_map = {w[0]: w for w in WAYPOINTS}
    for wid, _, wx, wz, nbrs in WAYPOINTS:
        for n in nbrs:
            nw = wp_map.get(n)
            if nw and wid < n:
                ax.plot([wx, nw[2]], [wz, nw[3]], color="#5fd3ff", lw=1.0, ls="--", alpha=0.6, zorder=3)
    ax.scatter([w[2] for w in WAYPOINTS], [w[3] for w in WAYPOINTS], s=18, c="#5fd3ff", zorder=4)

    ax.scatter([p[0] for p in SPAWN_POSITIONS], [p[2] for p in SPAWN_POSITIONS], s=30, c="#30e07d", marker="^", zorder=6)
    ax.scatter([l[2] for l in LOCKERS], [l[3] for l in LOCKERS], s=26, c="#4ee6c0", marker="s", zorder=5)
    ax.scatter([t[2] for t in THESIS_TAPES], [t[3] for t in THESIS_TAPES], s=68, c="#ffd24d", marker="*", edgecolors="#261c00", zorder=7)
    ax.scatter([b[2] for b in BREAKERS], [b[3] for b in BREAKERS], s=60, c="#ff5e3a", marker="D", edgecolors="#1f0804", zorder=7)
    ax.scatter([f[2] for f in FUSE_SOCKETS], [f[3] for f in FUSE_SOCKETS], s=30, c="#b388ff", marker="P", zorder=6)
    ax.scatter([RADIO_CONSOLE[2]], [RADIO_CONSOLE[3]], s=110, c="#ff385c", marker="H", edgecolors="#fff", zorder=8)
    ax.scatter([CCTV_TERMINAL[2]], [CCTV_TERMINAL[3]], s=90, c="#76ff98", marker="s", edgecolors="#fff", zorder=8)

    for eid, _, ex, ez, _, _, _ in EXIT_SHUTTERS:
        ax.scatter([ex], [ez], s=105, c="#ff3333", marker="X", edgecolors="#fff", zorder=8)
        ax.text(ex, ez - 5, eid, color="#ff9494", fontsize=6.5, fontweight="bold", ha="center")

    for cid, _, cx, cz, _, _ in CCTV_CAMERAS:
        ax.scatter([cx], [cz], s=50, c="#ff942a", marker="o", edgecolors="#261200", linewidths=0.8, zorder=9)
        ax.text(cx, cz - 3.6, cid.replace("CAM-", ""), color="#ffd699", fontsize=6.2, fontweight="bold", ha="center")

    legend_items = [
        Line2D([0], [0], marker="^", color="w", label="20 Spawns (WS)", markerfacecolor="#30e07d", markersize=8, linestyle="None"),
        Line2D([0], [0], marker="s", color="w", label="28 Lockers", markerfacecolor="#4ee6c0", markersize=7, linestyle="None"),
        Line2D([0], [0], marker="*", color="w", label="12 Thesis Tapes", markerfacecolor="#ffd24d", markersize=11, linestyle="None"),
        Line2D([0], [0], marker="D", color="w", label="3 Breakers", markerfacecolor="#ff5e3a", markersize=7, linestyle="None"),
        Line2D([0], [0], marker="P", color="w", label="8 Fuse Sockets", markerfacecolor="#b388ff", markersize=7, linestyle="None"),
        Line2D([0], [0], marker="o", color="w", label="16 CCTV (01–16)", markerfacecolor="#ff942a", markersize=8, linestyle="None"),
        Line2D([0], [0], marker="H", color="w", label="Server Terminal (ER2)", markerfacecolor="#ff385c", markersize=9, linestyle="None"),
        Line2D([0], [0], marker="X", color="w", label="2 Exit Gates", markerfacecolor="#ff3333", markersize=9, linestyle="None"),
        Line2D([0], [0], color="#5fd3ff", lw=1.4, ls="--", label=f"AI Graph ({len(WAYPOINTS)} nodes)"),
    ]
    fig.legend(handles=legend_items, loc="lower center", ncol=5, frameon=True, facecolor="#121a26", edgecolor="#2d3f54", labelcolor="#eae4d6", fontsize=9, bbox_to_anchor=(0.5, 0.015))
    plt.tight_layout(rect=[0.01, 0.06, 0.99, 0.905])
    out_path.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(out_path, dpi=150, facecolor=fig.get_facecolor())
    plt.close(fig)


def generate_preview_html(out_path: pathlib.Path, total_parts: int) -> None:
    payload = {
        "rooms": [{"id": r[0], "name": r[1], "x1": r[2], "x2": r[3], "z1": r[4], "z2": r[5], "color": r[6], "plate": ROOM_SIGNS[r[0]][0], "title": ROOM_SIGNS[r[0]][1]} for r in ROOMS],
        "waypoints": [{"id": w[0], "room": w[1], "x": w[2], "z": w[3], "neighbors": w[4]} for w in WAYPOINTS],
        "lockers": [{"id": l[0], "room": l[1], "x": l[2], "z": l[3]} for l in LOCKERS],
        "tapes": [{"id": t[0], "room": t[1], "x": t[2], "z": t[3]} for t in THESIS_TAPES],
        "breakers": [{"id": b[0], "room": b[1], "x": b[2], "z": b[3]} for b in BREAKERS],
        "fuses": [{"id": f[0], "room": f[1], "x": f[2], "z": f[3]} for f in FUSE_SOCKETS],
        "cctvs": [{"id": c[0], "room": c[1], "x": c[2], "z": c[3], "tx": c[4], "tz": c[5]} for c in CCTV_CAMERAS],
        "spawns": [{"id": f"Spawn_{i+1:02d}", "x": p[0], "z": p[2]} for i, p in enumerate(SPAWN_POSITIONS)],
        "exits": [{"id": e[0], "room": e[1], "x": e[2], "z": e[3]} for e in EXIT_SHUTTERS],
    }
    doc = f"""<!doctype html>
<html lang="id"><head><meta charset="utf-8"/>
<title>FIKOM UMI Makassar — Lantai 1 Map &amp; 16-CCTV Viewer (v1.2.0-F1)</title>
<style>
  body {{ margin:0; font-family:ui-monospace,Menlo,monospace; background:#0a0e14; color:#eae4d6; display:flex; flex-direction:column; height:100vh; }}
  header {{ padding:10px 18px; background:#0e3d28; border-bottom:2px solid #d4af37; display:flex; justify-content:space-between; align-items:center; }}
  h1 {{ font-size:15px; margin:0; }}
  .main {{ display:flex; flex:1; overflow:hidden; }}
  .wrap {{ flex:1; display:flex; align-items:center; justify-content:center; padding:12px; overflow:auto; }}
  svg {{ background:#0f1722; border:1px solid #2a394b; border-radius:6px; max-width:100%; max-height:100%; }}
  aside {{ width:290px; background:#111822; border-left:1px solid #2a394b; padding:14px; font-size:12px; overflow-y:auto; }}
  label {{ display:flex; align-items:center; gap:6px; margin:6px 0; cursor:pointer; }}
  .box {{ margin-top:12px; padding:10px; background:#182332; border:1px solid #31455e; border-radius:4px; }}
</style></head><body>
<header><h1>FIKOM UMI MAKASSAR — LANTAI 1 (1:1 lantai1.jpeg) • {total_parts} Parts • 16 CCTV • WITA</h1><span>v1.2.0-F1</span></header>
<div class="main">
  <div class="wrap"><svg id="svg" viewBox="-186 -92 348 188" width="1100" height="620"></svg></div>
  <aside>
    <strong>Layers</strong>
    <label><input type="checkbox" id="cR" checked/> AI Patrol Graph ({len(WAYPOINTS)} nodes)</label>
    <label><input type="checkbox" id="cC" checked/> 16 CCTV Cameras (01–16)</label>
    <label><input type="checkbox" id="cL" checked/> 28 Lockers</label>
    <label><input type="checkbox" id="cT" checked/> 12 Thesis Tapes</label>
    <label><input type="checkbox" id="cO" checked/> Breakers, Fuses &amp; Exits</label>
    <label><input type="checkbox" id="cS" checked/> 20 Spawns (WS)</label>
    <div class="box" id="info">Click or hover any room, camera, locker, tape, or waypoint.</div>
  </aside>
</div>
<script>
const D={json.dumps(payload, separators=(",", ":"))};
const wpM=Object.fromEntries(D.waypoints.map(w=>[w.id,w]));
const svg=document.getElementById("svg"), info=document.getElementById("info");
const el=(t,a={{}},tx=null)=>{{const n=document.createElementNS("http://www.w3.org/2000/svg",t);for(const[k,v]of Object.entries(a))n.setAttribute(k,v);if(tx!==null)n.textContent=tx;return n;}};
function render(){{
  svg.innerHTML="";
  for(const r of D.rooms){{
    const rc=el("rect",{{x:r.x1,y:r.z1,width:r.x2-r.x1,height:r.z2-r.z1,fill:r.color,"fill-opacity":0.76,stroke:"#d4dbe2","stroke-width":0.7}});
    rc.onclick=()=>info.innerHTML=`<strong>${{r.plate}} — ${{r.title}}</strong><br/>${{r.id}}<br/>X[${{r.x1}},${{r.x2}}] Z[${{r.z1}},${{r.z2}}]`;
    svg.appendChild(rc);
    svg.appendChild(el("text",{{x:(r.x1+r.x2)/2,y:(r.z1+r.z2)/2-1.5,fill:"#fff","font-size":3.8,"font-weight":"bold","text-anchor":"middle"}},r.name));
    svg.appendChild(el("text",{{x:(r.x1+r.x2)/2,y:(r.z1+r.z2)/2+3.0,fill:"#d0dce8","font-size":2.4,"text-anchor":"middle"}},r.id));
  }}
  if(document.getElementById("cR").checked){{
    for(const w of D.waypoints)for(const n of w.neighbors){{const nw=wpM[n];if(nw&&w.id<n)svg.appendChild(el("line",{{x1:w.x,y1:w.z,x2:nw.x,y2:nw.z,stroke:"#5fd3ff","stroke-width":0.7,"stroke-dasharray":"2 1.5"}}));}}
    for(const w of D.waypoints){{const c=el("circle",{{cx:w.x,cy:w.z,r:1.5,fill:"#5fd3ff"}});c.onmouseenter=()=>info.innerHTML=`<strong>${{w.id}}</strong> (${{w.room}})<br/>Neighbors: ${{w.neighbors.join(", ")}}`;svg.appendChild(c);}}
  }}
  if(document.getElementById("cL").checked)for(const l of D.lockers){{const r=el("rect",{{x:l.x-1.6,y:l.z-1.6,width:3.2,height:3.2,fill:"#4ee6c0",stroke:"#0a1f1c","stroke-width":0.4}});r.onmouseenter=()=>info.innerHTML=`<strong>${{l.id}}</strong> in ${{l.room}}`;svg.appendChild(r);}}
  if(document.getElementById("cT").checked)for(const t of D.tapes){{const c=el("circle",{{cx:t.x,cy:t.z,r:2.6,fill:"#ffd24d",stroke:"#2b1d00","stroke-width":0.5}});c.onmouseenter=()=>info.innerHTML=`<strong>${{t.id}}</strong> (${{t.room}})`;svg.appendChild(c);}}
  if(document.getElementById("cO").checked){{
    for(const b of D.breakers)svg.appendChild(el("rect",{{x:b.x-2.2,y:b.z-2.2,width:4.4,height:4.4,fill:"#ff5e3a",stroke:"#fff","stroke-width":0.4}}));
    for(const f of D.fuses)svg.appendChild(el("circle",{{cx:f.x,cy:f.z,r:1.8,fill:"#b388ff"}}));
    for(const e of D.exits)svg.appendChild(el("rect",{{x:e.x-3.5,y:e.z-3.5,width:7,height:7,fill:"#ff3333",stroke:"#fff","stroke-width":0.6}}));
  }}
  if(document.getElementById("cC").checked)for(const c of D.cctvs){{
    svg.appendChild(el("line",{{x1:c.x,y1:c.z,x2:c.tx,y2:c.tz,stroke:"#ff942a","stroke-opacity":0.25,"stroke-width":0.7}}));
    const d=el("circle",{{cx:c.x,cy:c.z,r:2.5,fill:"#ff942a",stroke:"#1f0e00","stroke-width":0.5}});
    d.onmouseenter=()=>info.innerHTML=`<strong>${{c.id}}</strong> (${{c.room}})`;
    svg.appendChild(d);
  }}
  if(document.getElementById("cS").checked)for(const s of D.spawns)svg.appendChild(el("circle",{{cx:s.x,cy:s.z,r:1.5,fill:"#30e07d"}}));
}}
["cR","cC","cL","cT","cO","cS"].forEach(id=>document.getElementById(id).onchange=render);
render();
</script></body></html>"""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(doc, encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo-root", type=pathlib.Path, default=REPO_ROOT)
    root = ap.parse_args().repo_root.resolve()

    st = generate_building_rbxmx(root / "src" / "Workspace" / "FikomBuilding.rbxmx")
    generate_lighting_rbxmx(root / "src" / "Lighting" / "HorrorEffects.rbxmx")
    generate_blueprint_png(root / "docs" / "map_blueprints" / "fikom_4floors_blueprint.png", st.parts)
    generate_preview_html(root / "tools" / "preview" / "fikom_map_preview.html", st.parts)

    print(f"[OK] FikomBuilding.rbxmx: {st.parts} BaseParts, {st.guis} SurfaceGuis, {st.lights} Lights")
    print(f"     Tags: {dict(sorted(st.tags.items()))}")
    print(f"     Waypoints: {len(WAYPOINTS)} (symmetric)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
