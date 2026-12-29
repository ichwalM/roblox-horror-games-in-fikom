# RESOURCE CATALOG — *MALAM DI GEDUNG FIKOM* (`v1.2.0-F1` FIKOM UMI Makassar)

**Owner:** `resource-scout` (branch `feat/v1.2-f1-assets-lore`)  
**Campus Reference:** `reference/dena/lantai1.jpeg` — **Fakultas Ilmu Komputer, Universitas Muslim Indonesia (Kampus II, Jl. Urip Sumoharjo Km. 5, Makassar — `WITA` / `UTC+8`)**  
**Source Modules:** `src/Shared/AssetManifest.luau`, `src/Shared/LoreData.luau`

---

## 1. Zero-403 Compliance & Asset Verification Policy

All runtime audio uses **local Roblox client built-in paths (`rbxasset://sounds/...`)** enhanced by procedural Roblox `SoundEffect` DSP chains (`PitchShiftSoundEffect`, `ReverbSoundEffect`, `DistortionSoundEffect`, `EqualizerSoundEffect`, `TremoloSoundEffect`, `EchoSoundEffect`). Zero external numeric `rbxassetid://` dependencies exist at runtime.

| Tier | Description | Runtime Safety | Usage |
| :--- | :--- | :--- | :--- |
| **`CoreBuiltin`** | Active paths bundled in Roblox's default `RbxCharacterSounds`. | **Guaranteed 0-403** | Default footsteps, hum, heavy entity steps, static, hurt gasp (`ouch.ogg`), and universal `fallbackSoundId`. |
| **`LegacyBuiltin`** | Classic files packaged in Roblox `content/sounds/` archives. | **Local-only 0-403** (paired with `CoreBuiltin` fallback) | UI clicks, lock rattles, metallic slams, heartbeat, stingers, siren pings, exit gate rumble. |
| **`OptionalMarketplace`** | Reserved `nil` slots (`AssetManifest.OptionalMarketplaceSlots`). | **Disabled by default (`nil`)** | Optional team-owned custom audio uploaded under the target Roblox experience universe. |

---

## 2. Procedural Horror Audio Recipes (`AssetManifest.Sounds` — 24 Recipes)

All **24** recipe IDs from `v1.1.0` are preserved for zero breakage, with descriptions refreshed for **FIKOM UMI Makassar Lantai 1**:
`FootstepPlayerWalk`, `FootstepPlayerSprint`, `FootstepPlayerCrouch`, `FootstepEntityHeavy`, `FootstepMannequinScrape`, `FluorescentHum`, `LockerSlam`, `DoorCreakOpen`, `DoorLockedRattle`, `HeartbeatPulse`, `RadioStaticLoop`, `EmergencyBroadcastSiren`, `JumpscareStinger`, `AmbientCampusDrone`, `FuseInsertSnap`, `BreakerToggleClunk`, `FlashlightClick`, `ThesisTapePickup`, `UIClick`, `UICCTVSwitch`, `UITensionPing`, `PlayerDownedGasp`, `ReviveCompleteChime`, `ExitShutterRumble`.

> Legacy `uuhhh.mp3` remains avoided; `PlayerDownedGasp` uses `rbxasset://sounds/ouch.ogg`.

---

## 3. FIKOM UMI Makassar Industrial-Modern Material & Color Palettes (`AssetManifest.Palettes`)

### Identity & Accent Tokens (`AssetManifest.ColorSwatches`)
- **UMI Emerald Green:** `#0E6B3E` (`RGB 14, 107, 62`) & Deep Carpet `#0F5132` (`RGB 15, 81, 50`)
- **UMI Academic Gold:** `#D4AF37` (`RGB 212, 175, 55`)
- **Exposed Industrial Concrete:** `#2E3236` (dark ceiling), `#404448` (walls), `#52565A` (pavers)
- **Polished Granite / Terrazzo Floor:** `#CBC6BC` (`RGB 203, 198, 188`)
- **Warm Cafe Wood (`WS` & `GZ`):** `#8C5E3B` / Dark Jati `#442A1C`
- **Dark Anodized Aluminum + Glass Partition:** `#23272B` + `#9BB2B8` (`T=0.56`)
- **Ablution (`AA`) Blue-White Tiles:** `#DDEBF0` + `#2E7D9B`
- **Night Makassar Outdoors:** Asphalt `#22262A`, Campus Grass `#1C3222`
- **Lighting Contrast:** Warm Tungsten Cafe `#FFB86C` vs Cool Night Corridor `#C8E2E0` vs Emergency Crimson `#9C181C`

### Floor Palettes (`F1`–`F4`)
| Floor Key | Display Name | Scope | Key Surfaces |
| :--- | :--- | :--- | :--- |
| **`F1`** | `Floor1_DekanatWS` | **Active (`v1.2.0-F1`)** | Polished granite floor, exposed dark concrete walls/ceiling, dark aluminum glass partitions, warm cafe wood (`WS`/`GZ`), executive teak (`DS`/`MR`/`LR`), UMI emerald `#0E6B3E` & gold `#D4AF37`, Musholla deep emerald carpet `#0F5132`, ablution blue-white tiles `#DDEBF0`, corroded logistics racks (`ER1`/`ER2`), night Makassar asphalt & grass. |
| **`F2`** | `Floor2_ICLabs` | Next Sprint Hook | Anti-static slate epoxy, server rack matte black, cyan network LED `#48D6E0`, glass observation wall. |
| **`F3`** | `Floor3_AulaKelasLibrary` | Future Hook | Academic plaster, acoustic wood paneling, hall crimson carpet, ceramic tile. |
| **`F4`** | `Floor4_Classrooms` | Future Hook | Corridor ceramic tile, classroom plaster, slate boards, rooftop stairwell concrete. |

### Key `F1` Room Accents (`AssetManifest.RoomAccents` — 17 entries)
Includes `F1_DS_Dean`, `F1_MR_Meeting`, `F1_WS_WorkingSpace`, `F1_PR_Musholla`, `F1_SS_Shop`, `F1_LR_Lecturer`, `F1_EL_StudentExec`, `F1_GZ_West`, `F1_GZ_East`, `F1_ProdiTI`, `F1_ProdiSI`, `F1_AR_Admin`, `F1_ER1_Logistics`, `F1_ER2_Archive`, `F1_OS_West`, `F1_OS_Front`, `F1_ST_StairsSouth`.

---

## 4. Lighting & Post-Processing Presets (`AssetManifest.LightingPresets`)

Tuned for crisp industrial shadows and warm `WS` cafe tungsten glow vs cool night Makassar outdoor contrast:

| Preset ID | Brightness | ClockTime | Fog (Start/End) | Atmo Density | CC (Contrast / Sat) | Bloom (Int / Thr) | Use Case |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `LockdownAmbient` | `0.48` | `23.75` | `22 / 165` | `0.40` | `0.18 / -0.22` | `0.42 / 1.45` | Night Makassar default (`23:45 WITA`), warm `WS` vs cool blue outdoor |
| `FlickerWarning` | `0.26` | `0.50` | `12 / 104` | `0.52` | `0.30 / -0.28` | `0.62 / 1.15` | Voltage drop / entity proximity warning |
| `BlackoutHunt` | `0.08` | `2.00` | `5 / 56` | `0.68` | `0.40 / -0.52` | `0.50 / 0.95` | Full blackout chase (Phase 3) |
| `DarkroomRed` | `0.22` | `1.00` | `6 / 60` | `0.62` | `0.34 / +0.15` | `0.72 / 0.95` | Emergency crimson zone (`ER2` / `ER1`) |
| `RadioClimax` | `0.40` | `4.25` | `14 / 114` | `0.48` | `0.34 / -0.08` | `0.85 / 0.88` | Emergency server 100% & `OS_Front` escape climax |

---

## 5. Lore Index — FIKOM UMI Makassar Lantai 1 (`LoreData.luau`)

### Campus Identity (`LoreData.CampusIdentity`)
- **Facade Title:** `FAKULTAS ILMU KOMPUTER — UNIVERSITAS MUSLIM INDONESIA`
- **Address:** `Kampus II UMI, Jl. Urip Sumoharjo Km. 5, Makassar`
- **Timezone:** `WITA (UTC+8)`

### 12 Collectible *Arsip & Flashdisk Investigasi FIKOM UMI* (`LoreData.ThesisTapes`)
| # | ID | Room | Format | Title | Clue Tag |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `TAPE_01_DEKANAT_DS` | `F1_DS_Dean` | Berkas Skripsi | Map Hijau: Berita Acara Penutupan Malam 23:45 | `DEKANAT` |
| 2 | `TAPE_02_RAPAT_MR` | `F1_MR_Meeting` | Kaset Audio | Notulensi Rapat Senat Tengah Malam | `RAPAT` |
| 3 | `TAPE_03_WD1_AKADEMIK` | `F1_VD1_Office` | Flashdisk USB | Rekap Nilai & NIM Tanpa Pemilik | `WD1` |
| 4 | `TAPE_04_WD2_KEUANGAN` | `F1_VD2_Office` | Log Siaran | Lonjakan Daya Listrik Dini Hari | `WD2` |
| 5 | `TAPE_05_AR_ADMIN` | `F1_AR_Admin` | Berkas Skripsi | Lembar Revisi ke-47: Loket Administrasi FIKOM | `ADMIN` |
| 6 | `TAPE_06_WD4_KERJASAMA` | `F1_VD4_Office` | Log Siaran | Laporan Anomali: 16 Kanal CCTV Kampus II | `CCTV` |
| 7 | `TAPE_07_PRODI_TI` | `F1_ProdiTI` | Flashdisk USB | Commit Terakhir Lab IC-Labs | `PRODI_TI` |
| 8 | `TAPE_08_PRODI_SI` | `F1_ProdiSI` | Berkas Skripsi | Topologi Kabel Bawah Lantai 1 | `PRODI_SI` |
| 9 | `TAPE_09_ER1_LOGISTIK` | `F1_ER1_Logistics` | Log Siaran | Manifest Sekring & Kunci Panel Gudang ER1 | `LOGISTIK` |
| 10 | `TAPE_10_ER2_ARSIP` | `F1_ER2_Archive` | Pita MiniDV | Rekaman Uji Coba Kampus II Makassar | `ARSIP_ER2` |
| 11 | `TAPE_11_BEM_BLM_EL` | `F1_EL_StudentExec` | Kaset Audio | Pesan Terakhir Pengurus BEM & BLM | `BEM_BLM` |
| 12 | `TAPE_12_RUANG_DOSEN_LR` | `F1_LR_Lecturer` | Kaset Audio | Evakuasi Gerbang Selatan | `EVAKUASI` |

### 16 CCTV Camera Labels (`LoreData.CCTVCameras`, Mapped to `lantai1.jpeg` Dots `01`–`16`)
| Cam ID | Label | Room |
| :--- | :--- | :--- |
| `CAM-01` | `CAM-01 // OUTDOOR SPACE BARAT (UTARA)` | `F1_OS_West` |
| `CAM-02` | `CAM-02 // SAMPING BARAT DEKANAT` | `F1_OS_West` |
| `CAM-03` | `CAM-03 // SMALL SHOP & WD1 (SS/VD1)` | `F1_SS_Shop` |
| `CAM-04` | `CAM-04 // KORIDOR DEKANAT & TL UTARA` | `F1_DeanCorridor` |
| `CAM-05` | `CAM-05 // MEETING ROOM (MR)` | `F1_MR_Meeting` |
| `CAM-06` | `CAM-06 // ADMINISTRATION ROOM (AR)` | `F1_AR_Admin` |
| `CAM-07` | `CAM-07 // WORKING SPACE (WS)` | `F1_WS_WorkingSpace` |
| `CAM-08` | `CAM-08 // KITCHEN / DAPUR UTARA (KT)` | `F1_KT_Kitchen` |
| `CAM-09` | `CAM-09 // AKSES LOGISTIK (WS-ER1)` | `F1_ER1_Logistics` |
| `CAM-10` | `CAM-10 // SELASAR PRODI & PINTU DOSEN` | `F1_LR_Lecturer` |
| `CAM-11` | `CAM-11 // ARSIP TIMUR (SELATAN)` | `F1_AR_ArchiveEast` |
| `CAM-12` | `CAM-12 // ARSIP TIMUR (UTARA)` | `F1_AR_ArchiveEast` |
| `CAM-13` | `CAM-13 // LECTURER ROOM (LR BARAT)` | `F1_LR_Lecturer` |
| `CAM-14` | `CAM-14 // LECTURER ROOM (LR TIMUR)` | `F1_LR_Lecturer` |
| `CAM-15` | `CAM-15 // SELASAR TANGGA SELATAN (ST)` | `F1_OS_Front` |
| `CAM-16` | `CAM-16 // GERBANG PELATARAN DEPAN (OS)` | `F1_OS_Front` |

### Room Signage (`LoreData.RoomSigns` — 29 Rooms)
Bilingual Indonesian/English plates covering every canonical `F1_*` room from `reference/dena/lantai1.jpeg` (`OS_West`, `OS_Front`, `GZ_West`, `GZ_East`, `DS_Dean`, `TL_Dean`, `SS_Shop`, `VD1`–`VD4`, `DeanCorridor`, `MR_Meeting`, `AR_ArchiveMid`, `AR_Admin`, `WS_WorkingSpace`, `KT_Kitchen`, `WH_North`, `TL_Mid`, `GR_Guest`, `ProdiTI`, `ProdiSI`, `AR_ArchiveEast`, `ER1_Logistics`, `ER2_Archive`, `EL_StudentExec`, `PR_Musholla`, `ST_StairsSouth`, `LR_Lecturer`).

### Entities (`LoreData.EntityDossiers`)
- **`SangPengujiMalam` (`SUBJEK-98`)** — Acoustic hunter tied to Crowd-Noise Heat (`>5` clustered players) across `WS` and the Dekanat corridors.
- **`ManekinPenyiaran` (`PROP-SYS07`, Display Name: *Manekin Sistem*)** — Preserves the `v1.1.0` lookup key while re-theming its lore to an industrial campus test mannequin stalking `Prodi TI/SI`, `ER1/ER2`, and `LR`.

### UI Theme Tokens (`AssetManifest.UITheme`)
Preserves all existing `HudBuilder.luau` keys, tuned with UMI Emerald (`AccentSafe = #0E6B3E`) and Academic Gold (`AccentAmber = #D4AF37`).
