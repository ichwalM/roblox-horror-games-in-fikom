# RESOURCE CATALOG — *MALAM DI GEDUNG FIKOM*

**Owner:** `resource-scout` (branch `feat/resources-lore`)  
**Source Modules:** `src/Shared/AssetManifest.luau`, `src/Shared/LoreData.luau`

---

## 1. Zero-403 Compliance & Asset Verification Policy

*Malam di Gedung FIKOM* is designed to boot cleanly with **zero HTTP 403 / Asset Privacy / Moderation errors** across fresh Roblox experiences, Team Create sessions, and offline `.rbxlx` builds.

All runtime audio uses **local Roblox client built-in paths (`rbxasset://sounds/...`)** enhanced by procedural Roblox `SoundEffect` DSP chains (`PitchShiftSoundEffect`, `ReverbSoundEffect`, `DistortionSoundEffect`, `EqualizerSoundEffect`, `TremoloSoundEffect`, `EchoSoundEffect`).

| Tier | Description | Runtime Safety | Usage |
| :--- | :--- | :--- | :--- |
| **`CoreBuiltin`** | Active paths bundled in Roblox's default `RbxCharacterSounds` / core client runtime. | **Guaranteed 0-403** | Default footsteps, falling hum, jump/land heavy steps, swim static, hurt gasp, and universal `fallbackSoundId`. |
| **`LegacyBuiltin`** | Classic files historically packaged in Roblox `content/sounds/` client archives. | **Local-only 0-403** (every recipe also sets a `CoreBuiltin` `fallbackSoundId`) | Crisp UI clicks, locks, metallic slams, bass heartbeat, distorted stingers, siren pings, shutter rumble. |
| **`OptionalMarketplace`** | Empty (`nil`) slots reserved for team-uploaded owned audio assets. | **Disabled by default (`nil`)** | Optional custom Indonesian voiceover, gamelan horror stinger, or studio ambient loops. |

> **Runtime Note:** Never paste random third-party Creator Store `rbxassetid://` numbers into `src/`. Only populate `AssetManifest.OptionalMarketplaceSlots` with audio uploaded by the owning Roblox group/universe.

---

## 2. Procedural Horror Audio Recipes (`AssetManifest.Sounds`)

| Recipe ID | Tier | Base `rbxasset://` Path | Fallback (`CoreBuiltin`) | Speed / Vol | Looped | Procedural DSP Chain | Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `FootstepPlayerWalk` | CoreBuiltin | `action_footsteps_plastic.mp3` | same | `0.92` / `0.28` | Yes | EQ (Low+2, High-4) + Reverb (1.4s) | Standard campus terrazzo footsteps |
| `FootstepPlayerSprint` | CoreBuiltin | `action_footsteps_plastic.mp3` | same | `1.45` / `0.48` | Yes | EQ (Low+4.5) + Reverb (2.1s) | High-reach sprint steps (Crowd-Noise Heat) |
| `FootstepPlayerCrouch` | CoreBuiltin | `action_footsteps_plastic.mp3` | same | `0.62` / `0.10` | Yes | EQ (Mid-4, High-8) | Stealth crouch movement |
| `FootstepEntityHeavy` | CoreBuiltin | `action_jump_land.mp3` | same | `0.48` / `0.85` | No | PitchShift(0.58) + EQ (Low+10) + Reverb (3.2s) | *Sang Penguji Malam* booming footsteps |
| `FootstepMannequinScrape` | LegacyBuiltin | `snap.mp3` | `action_footsteps_plastic.mp3` | `0.65` / `0.55` | No | PitchShift(1.35) + Distortion(0.25) + Reverb | *Manekin Penyiaran* ceramic/plastic scrape |
| `FluorescentHum` | CoreBuiltin | `action_falling.ogg` | same | `0.32` / `0.16` | Yes | PitchShift(0.5) + EQ (Mid+6) + Tremolo(14Hz) | Aged fluorescent ballast buzz |
| `LockerSlam` | LegacyBuiltin | `collide.wav` | `action_jump_land.mp3` | `0.72` / `0.72` | No | PitchShift(0.75) + Distortion(0.35) + Reverb | Metallic locker hide/exit slam |
| `DoorCreakOpen` | LegacyBuiltin | `swoosh.wav` | `action_get_up.mp3` | `0.36` / `0.42` | No | PitchShift(0.65) + EQ (Mid+5) + Reverb | Teak classroom/TU door hinge creak |
| `DoorLockedRattle` | LegacyBuiltin | `clickfast.wav` | `action_footsteps_plastic.mp3` | `0.58` / `0.48` | No | PitchShift(0.7) + Echo(0.11s) | Locked door handle rattle |
| `HeartbeatPulse` | LegacyBuiltin | `bass.mp3` | `action_jump_land.mp3` | `0.55` / `0.65` | Yes | PitchShift(0.52) + EQ (Low+10) + Tremolo(1.35Hz) | Proximity panic heartbeat (scale speed by threat) |
| `RadioStaticLoop` | CoreBuiltin | `action_swim.mp3` | `action_falling.ogg` | `1.85` / `0.24` | Yes | Distortion(0.65) + EQ (Low-10, Mid+5) + Tremolo | FIKOM FM dead air & CCTV static |
| `EmergencyBroadcastSiren` | LegacyBuiltin | `electronicpingshort.wav` | `action_falling.ogg` | `0.42` / `0.62` | Yes | PitchShift(0.72) + Distortion + Echo + Reverb | Lockdown/Blackout/100% broadcast siren |
| `JumpscareStinger` | LegacyBuiltin | `hit.wav` | `action_jump_land.mp3` | `0.38` / `0.92` | No | PitchShift(0.6) + Distortion(0.85) + EQ + Reverb | Entity ambush / capture stinger |
| `AmbientCampusDrone` | LegacyBuiltin | `impact_explosion_03.mp3` | `action_falling.ogg` | `0.20` / `0.22` | Yes | PitchShift(0.5) + EQ (Low+8) + Reverb(6.5s) | Subterranean concrete night drone |
| `FuseInsertSnap` | LegacyBuiltin | `snap.mp3` | `action_get_up.mp3` | `0.95` / `0.65` | No | EQ (Mid+4, High+2) | Fuse seated into B1 socket |
| `BreakerToggleClunk` | LegacyBuiltin | `collide.wav` | `action_jump_land.mp3` | `0.60` / `0.78` | No | EQ (Low+6) + Reverb(1.8s) | Heavy MCB lever pull |
| `FlashlightClick` | LegacyBuiltin | `clickfast.wav` | `action_footsteps_plastic.mp3` | `1.15` / `0.35` | No | — | Handheld flashlight toggle |
| `ThesisTapePickup` | LegacyBuiltin | `electronicpingshort.wav` | `action_get_up.mp3` | `0.82` / `0.44` | No | Reverb(1.5s) | Collectible tape/thesis pickup cue |
| `UIClick` | LegacyBuiltin | `button.wav` | `action_get_up.mp3` | `1.00` / `0.28` | No | — | Standard PC/Mobile button click |
| `UICCTVSwitch` | LegacyBuiltin | `clickfast.wav` | `action_jump.mp3` | `0.88` / `0.34` | No | Distortion(0.22) | CCTV channel switch click |
| `UITensionPing` | LegacyBuiltin | `electronicpingshort.wav` | `action_jump.mp3` | `1.28` / `0.38` | No | Echo(0.22s) | CCTV operator hazard ping |
| `PlayerDownedGasp` | CoreBuiltin | `ouch.ogg` | `action_jump_land.mp3` | `0.72` / `0.65` | No | Reverb(1.8s) | Downed alert (`uuhhh.mp3` legacy avoided) |
| `ReviveCompleteChime` | LegacyBuiltin | `electronicpingshort.wav` | `action_get_up.mp3` | `1.38` / `0.42` | No | Reverb(1.2s) | Revive success (3.5s hold) |
| `ExitShutterRumble` | LegacyBuiltin | `impact_explosion_03.mp3` | `action_falling.ogg` | `0.34` / `0.75` | Yes | Distortion(0.32) + EQ (Low+7) | Rolling door parking exit opening |

### Note on Legacy `uuhhh.mp3`
Modern Roblox client builds replaced `uuhhh.mp3` with `ouch.ogg` inside `RbxCharacterSounds`. `PlayerDownedGasp` uses `rbxasset://sounds/ouch.ogg` directly.

---

## 3. Architectural Material & Color Swatch Table (`AssetManifest.Palettes`)

### `B1` — `Basement_B1`
| Surface Key | `Enum.Material` | RGB | Hex | Reflectance | Indonesian Context |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Floor` | `Concrete` | `68, 70, 66` | `#444642` | `0.04` | Lantai beton lembap B1 |
| `Wall` | `Concrete` | `82, 84, 78` | `#52544E` | `0.00` | Dinding beton kasar B1 |
| `ArchiveShelf` | `CorrodedMetal` | `110, 62, 44` | `#6E3E2C` | `0.06` | Rak arsip besi berkarat |
| `ElectricalPanel` | `DiamondPlate` | `58, 66, 70` | `#3A4246` | `0.14` | Panel genset & MCB |
| `ParkingFloor` | `Asphalt` | `40, 42, 46` | `#282A2E` | `0.02` | Aspal parkir basement |
| `MushollaCarpet` | `Carpet` | `26, 78, 62` | `#1A4E3E` | `0.00` | Karpet musholla B1 |
| `DarkroomWall` | `Brick` | `56, 20, 22` | `#381416` | `0.00` | Dinding kamar gelap fotografi |
| `DarkroomSafelight` | `Neon` | `139, 0, 0` | `#8B0000` | `0.00` | Lampu merah safelight (`#8B0000`) |

### `F1` — `Floor1_LobbyTUAuditorium`
| Surface Key | `Enum.Material` | RGB | Hex | Reflectance | Indonesian Context |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Floor` | `Marble` | `214, 202, 178` | `#D6CAB2` | `0.12` | Lantai teraso krem kampus |
| `Wall` | `Plaster` | `204, 194, 174` | `#CCC2AE` | `0.00` | Dinding plester lobi FIKOM |
| `TeakTrim` | `Wood` | `78, 48, 30` | `#4E301E` | `0.05` | Panel kayu jati gelap |
| `TUGlass` | `Glass` | `168, 194, 196` | `#A8C2C4` | `0.25` | Partisi kaca Tata Usaha (`T=0.55`) |
| `AuditoriumSeat` | `Fabric` | `98, 24, 32` | `#621820` | `0.00` | Kursi beludru auditorium |
| `RestroomTile` | `CeramicTiles` | `168, 182, 178` | `#A8B6B2` | `0.15` | Keramik toilet kampus |
| `SecurityDesk` | `Metal` | `52, 58, 64` | `#343A40` | `0.18` | Meja baja pos CCTV |

### `F2` — `Floor2_ClassesAndLabs`
| Surface Key | `Enum.Material` | RGB | Hex | Reflectance | Indonesian Context |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Floor` | `CeramicTiles` | `178, 174, 162` | `#B2AEA2` | `0.08` | Keramik koridor kelas 201–203 |
| `Wall` | `Plaster` | `196, 188, 168` | `#C4BCA8` | `0.00` | Dinding plester akademik tua |
| `WallAged` | `Limestone` | `148, 144, 126` | `#94907E` | `0.00` | Dinding lembap berjamur F2 |
| `Chalkboard` | `Slate` | `36, 68, 52` | `#244434` | `0.02` | Papan tulis hijau kelas |
| `MultimediaLabWall` | `Slate` | `64, 74, 86` | `#404A56` | `0.05` | Dinding slate Lab Multimedia |
| `DefenseTable` | `WoodPlanks` | `68, 34, 26` | `#44221A` | `0.10` | Meja mahoni Ruang Sidang Skripsi |
| `BalconyRail` | `Metal` | `38, 40, 44` | `#26282C` | `0.20` | Railing besi balkon void F2 |

### `F3` — `Floor3_BroadcastingWing`
| Surface Key | `Enum.Material` | RGB | Hex | Reflectance | Indonesian Context |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Floor` | `SmoothPlastic` | `42, 46, 52` | `#2A2E34` | `0.08` | Lantai epoksi sayap penyiaran |
| `Wall` | `Concrete` | `58, 62, 68` | `#3A3E44` | `0.00` | Dinding beton studio F3 |
| `ChromaKeyScreen` | `SmoothPlastic` | `0, 177, 64` | `#00B140` | `0.02` | Layar chroma-key TV (`#00B140`) |
| `StudioRig` | `Metal` | `24, 26, 30` | `#181A1E` | `0.12` | Rangka lampu & kamera studio |
| `AcousticFoam` | `Fabric` | `36, 38, 44` | `#24262C` | `0.00` | Busa akustik arang FIKOM FM |
| `RadioBoothWood` | `Wood` | `108, 70, 42` | `#6C462A` | `0.06` | Meja penyiar kayu hangat |
| `OnAirSign` | `Neon` | `166, 28, 28` | `#A61C1C` | `0.00` | Lampu ON AIR FIKOM FM |

---

## 4. Lighting & Post-Processing Presets (`AssetManifest.LightingPresets`)

| Preset ID | Brightness | ClockTime | Fog (Start/End) | Atmosphere Density | ColorCorrection (Contrast / Sat) | Bloom (Int / Thr) | DoF (Enabled / Far) | Use Case |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `LockdownAmbient` | `0.42` | `23.75` | `18 / 148` | `0.44` | `0.14 / -0.28` | `0.35 / 1.60` | `true / 0.18` | Default night campus atmosphere |
| `FlickerWarning` | `0.24` | `0.50` | `10 / 96` | `0.56` | `0.26 / -0.35` | `0.55 / 1.25` | `true / 0.32` | Power dip or entity on same floor |
| `BlackoutHunt` | `0.08` | `2.00` | `4 / 52` | `0.72` | `0.36 / -0.58` | `0.45 / 1.00` | `true / 0.48` | Full blackout chase (Phase 3) |
| `DarkroomRed` | `0.22` | `1.00` | `6 / 58` | `0.62` | `0.34 / +0.15` | `0.72 / 0.95` | `true / 0.36` | Local override inside `B1_Darkroom` |
| `RadioClimax` | `0.38` | `4.25` | `12 / 108` | `0.50` | `0.32 / -0.10` | `0.85 / 0.90` | `true / 0.22` | FIKOM FM 100% emergency climax |

---

## 5. Lore Index — 12 *Rekaman & Berkas Skripsi Terlarang* (`LoreData.ThesisTapes`)

| # | ID | Floor | Room | Format | Title | Author | Clue Tag |
| :-: | :--- | :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | `TAPE_01_ARSIP_1998` | B1 | `B1_Archive` | Berkas Skripsi | Map Merah: Berita Acara Hilangnya Mahasiswa 1998 | Siti Rahmawati | `ARSIP` |
| 2 | `TAPE_02_KAMAR_GELAP` | B1 | `B1_Darkroom` | Negatif Foto | Roll Film 35mm: Bayangan di Balik Tirai Merah | Dimas Prakoso | `DARKROOM` |
| 3 | `TAPE_03_MUSHOLLA_B1` | B1 | `B1_CanteenMusholla` | Kaset Audio | Catatan Kaset: Suara Batuk dari Ruang Genset | Hendra Wijaya | `GENSET` |
| 4 | `TAPE_04_TATA_USAHA` | F1 | `F1_TataUsaha` | Berkas Skripsi | Lembar Revisi ke-47 yang Tidak Pernah Ditandatangani | Nadia Kusuma | `REVISI` |
| 5 | `TAPE_05_AUDITORIUM` | F1 | `F1_Auditorium` | Pita MiniDV | Pita MiniDV: Gladi Resik Wisuda Tanpa Penonton | UKM Sinematografi | `AUDIO` |
| 6 | `TAPE_06_POS_CCTV` | F1 | `F1_SecurityCCTV` | Log Siaran | Buku Jaga Satpam: Anomali CAM-07 dan CAM-08 | Pak Bambang | `CCTV` |
| 7 | `TAPE_07_KELAS_202` | F2 | `F2_Classroom202` | Berkas Skripsi | Absensi Malam: Nama yang Ditulis di Papan Hijau | Raka Mahendra | `KELAS` |
| 8 | `TAPE_08_LAB_MULTIMEDIA` | F2 | `F2_MultimediaLab` | Kaset Audio | Audio Editing Timeline: Track Hantu -24dB | Putri Wulandari | `LAB` |
| 9 | `TAPE_09_RUANG_SIDANG` | F2 | `F2_ThesisDefenseRoom` | Kaset Audio | Transkrip Sidang Tertutup 23:45 | Anonim | `SIDANG` |
| 10 | `TAPE_10_STUDIO_TV` | F3 | `F3_TVGreenScreenStudio` | Pita MiniDV | Pita MiniDV: Siaran Uji Coba Layar Hijau | Bayu Nugroho | `STUDIO` |
| 11 | `TAPE_11_MASTER_CONTROL` | F3 | `F3_MasterControlRoom` | Log Siaran | Log Switcher: Lonjakan Daya dari Bawah Tanah | Bagas Santoso | `KONTROL` |
| 12 | `TAPE_12_FIKOM_FM` | F3 | `F3_FikomFMRadio` | Kaset Audio | Rekaman Terakhir Penyiar FIKOM FM 107.7 | Larasati Devi | `FIKOM_FM` |

### CCTV Camera Labels (`LoreData.CCTVCameras`)
1. `CAM-01 // GUDANG ARSIP B1` (`B1_Archive`)
2. `CAM-02 // KAMAR GELAP & GENSET B1` (`B1_Electrical`)
3. `CAM-03 // LOBI UTAMA & TATA USAHA F1` (`F1_MainLobby`)
4. `CAM-04 // AUDITORIUM FIKOM F1` (`F1_Auditorium`)
5. `CAM-05 // KORIDOR KELAS 201-203 F2` (`F2_Classroom202`)
6. `CAM-06 // LAB MULTIMEDIA & SIDANG F2` (`F2_ThesisDefenseRoom`)
7. `CAM-07 // STUDIO TV CHROMA KEY F3` (`F3_TVGreenScreenStudio`)
8. `CAM-08 // STUDIO FIKOM FM` (`F3_FikomFMRadio`)

### Entities (`LoreData.EntityDossiers`)
- **`SangPengujiMalam` (`SUBJEK-98`)** — Acoustic hunter tied to Crowd-Noise Heat (`>5` clustered players), sprint footsteps, slammed doors/lockers, and MCB noise.
- **`ManekinPenyiaran` (`PROP-TV07`)** — Visual stalker from the F3 Chroma-Key TV studio that advances when unobserved and freezes under direct sightlines or flashlight beams.

---

## 6. UI Theme Tokens (`AssetManifest.UITheme`)

- `Background`: `#0A0C10`
- `Panel`: `#12161A`
- `Border`: `#3A4248`
- `TextPrimary`: `#EAE4D6`
- `TextMuted`: `#94928A`
- `AccentDanger`: `#B82222`
- `AccentAmber`: `#EB8E2A`
- `AccentSafe`: `#30B062`
- `AccentRadio`: `#00B140`
- `CCTVPhosphor`: `#76FF98`
- **Fonts:** `Oswald` (Header), `SourceSans` (Body), `RobotoMono` (Telemetry/CCTV), `GothamBold` (Room Signage)

---

## 7. Wave 2 Integration Quickstart

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetManifest = require(ReplicatedStorage.Shared.AssetManifest)
local LoreData = require(ReplicatedStorage.Shared.LoreData)

local b1Palette = AssetManifest.getPalette("B1")
local siren = AssetManifest.getSound("EmergencyBroadcastSiren")
local redPreset = AssetManifest.getLightingPreset("DarkroomRed")
local sign = LoreData.getSignage("F3_FikomFMRadio")
local cam = LoreData.getCameraById("CAM-08")
```

Note: `AssetManifest.luau` and `LoreData.luau` are **pure data + lookup modules** with zero runtime `Instance.new` side effects on `require()`, making them 100% compatible with Lune headless tests and Rojo runtime builds alike.
