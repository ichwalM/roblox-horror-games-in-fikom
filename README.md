# MALAM DI GEDUNG FIKOM (`v1.1.0`) — 20-Player Cooperative Roblox Survival Horror

**MALAM DI GEDUNG FIKOM** is a 20-player cooperative Indonesian university survival horror game built for Roblox with **Rojo 7.8.1**, **strict Luau (`--!strict`)**, **Luau `buffer` binary networking**, **Selene**, **StyLua**, **Python ML/Monte Carlo balancing**, and a **headless Lune 20-player simulation harness (`32/32` passing tests)**.

Trapped inside the locked 4-floor **Gedung Fakultas Ilmu Komunikasi (FIKOM)** at `23:45 WIB`, up to **20 students (`Mahasiswa_01`..`Mahasiswa_20`)** must split into disciplined 3–5 player squads to uncover 12 forbidden thesis recordings (*Rekaman Skripsi Terlarang*), restore basement electrical power, broadcast an emergency SOS from the Floor 3 **FIKOM FM** radio studio, and escape through the basement shutters during a building-wide blackout — while hunted by **Sang Penguji Malam** and **Manekin Penyiaran**.

---

## Key Features (`v1.1.0`)

- **True 20-Player Anti-Zerg Horror Design:**
  - **Crowd-Noise Heat (`24-stud` radius) + Optional `VoiceChatService` Mic-Noise Hook:** Groups larger than 5 players trigger a steep quadratic noise penalty (`ZergBeacon >= 80`), drawing *Sang Penguji Malam* directly to noisy blobs while rewarding tactical 3–5 player squads. Spatial mic activity safely feeds into `VoiceNoise` and `CrowdNoiseHeat`.
  - **Squad Sanity Aura:** Staying near 1–3 squadmates mitigates darkness sanity drain (`BalanceConfig.calculateSanityDelta`), balancing isolation terror against overcrowding risk.
- **4-Floor Authentic Indonesian Campus (`642` 3D BaseParts, `21` Rooms, `55` AI Waypoints, `101` Indonesian `ProximityPrompt`s):**
  - **`Basement_B1` (`159` parts):** Gudang Arsip, Kamar Gelap Fotografi (`#8B0000` safelight), Ruang Genset & Panel MCB, Kantin Malam & Musholla, Rolling Door Parkir B1.
  - **`Floor1_LobbyTUAuditorium` (`189` parts):** Lobi Utama (20 `SpawnLocation`s & Mading Kampus), Ruang Tata Usaha, Auditorium Utama, Pos Satpam & Monitor CCTV, Koridor & Toilet.
  - **`Floor2_ClassesAndLabs` (`192` parts):** Ruang Kuliah 201–203, Lab Multimedia, Ruang Sidang Skripsi, Balkon Void Lobi.
  - **`Floor3_BroadcastingWing` (`102` parts):** Studio TV Chroma-Key (`#00B140`), Master Control Room (MCR), Studio Siaran **FIKOM FM**, Tangga Darurat Timur.
- **Procedural 3D Multi-Part Horror Entities (`Workspace.FikomEntities`):**
  - **Sang Penguji Malam (Primary Stalker):** Stylized dark toga cloak + glowing projector lantern rig with multi-floor BFS waypoint graph + `PathfindingService` navigation and 6-state FSM (`Patrol -> InvestigateNoise -> Stalk -> Hunt -> SearchLocker -> EnragedBlackout`).
  - **Manekin Penyiaran (Broadcast Weeping-Angel Anomaly):** Articulated broadcast mannequin with studio tally light; freezes completely under unobstructed camera FOV (`Workspace:Raycast` self-excluding `Workspace.FikomEntities`) and stalks rapidly when unseen or wall-occluded.
- **5 Night Modifiers (*Jadwal Sidang Acak*):**
  - `NormalLockdown` (baseline), `HujanBadaiPetir` (storm lightning flickers + `1.15x` sanity drain), `PemadamanSektorF2` (Floor 2 starts blacked out), `PengujiTamu` (double *Manekin Penyiaran* spawns), and `SiaranCepat` (`0.75x` FIKOM FM broadcast hold + faster stalker).
- **Persistent 12-Tape Lore Archive & Player Profiles (`ProfileService` + `ProfileSync`):**
  - `DataStoreService` persistence with bounded retries and offline Studio fallback, powering an interactive **12-Tape Lore Archive Gallery (`ARSIP SKRIPSI X/12`)** and unlockable titles in the HUD.
- **Co-op Downed/Revive & 8-Camera Night-Vision CCTV Overwatch:**
  - `45s` downed bleed-out window with live `3.5s` cooperative teammate revive progress ring (`ReviveRequest`) and safe anchored single-occupant locker/under-desk hiding.
  - Eliminated spectators and living terminal operators cycle `CAM-01`..`CAM-08` (isolated `FikomCCTVNightVision` post-effect) and fire `CCTVPingRequest` alerts (`6s` cooldown).
- **Ultra-Compact Binary Luau `buffer` Networking (`3.98 KB/s` Vitals @ `10 Hz`) & Anti-Exploit Security:**
  - `VitalsCodec.luau` packs 20 players into **`406 B/tick`** (`408 B` wire = **`3.98 KB/s @ 10 Hz`**, **-79.5%** vs `v1.0.0`), keeping full active 20-player match egress at **`10.16 KB/s` per client** (strictly `< 28 KB/s` cap) across all `12` remotes (`11` `RemoteEvent` + `FlashlightAimUnreliable`).
  - Per-player token-bucket `RateLimiter`, finite-number (`NaN`/`Inf`) validation, `12-stud` server distance enforcement, and 100% zero-403 built-in `rbxasset://sounds/...` procedural DSP audio.

---

## Repository Architecture

```text
.
├── default.project.json                 # Rojo 7.8.1 DataModel mapping
├── src/
│   ├── Shared/                          # ReplicatedStorage.Shared (--!strict, 9 modules)
│   │   ├── Types.luau                   # Exported network, profile, modifier, AI & map types
│   │   ├── Constants.luau               # Floors, 21 rooms/RoomOrder, 14 tags, 12 remotes, 5 modifiers
│   │   ├── BalanceConfig.luau           # Calibrated 1..20P scaling, CrowdNoiseHeat & Sanity math
│   │   ├── AssetManifest.luau           # 24 zero-403 audio DSP recipes, floor palettes & 5 lighting presets
│   │   ├── LoreData.luau                # 12 Skripsi tapes, 21 room signs, 8 CCTV specs & Indonesian prompts
│   │   ├── MapLayout.luau               # 4-floor coordinates, 21 room bounds, 55 waypoints & BFS pathing
│   │   └── Net/
│   │       ├── RateLimiter.luau         # Per-player token bucket & NaN/Inf/distance validators
│   │       ├── Remotes.luau             # 12-remote registry (incl. ProfileSync), batcher & buffer byte estimator
│   │       └── VitalsCodec.luau         # 6B+20B/player Luau buffer codec (406 B/tick = 3.98 KB/s @ 10Hz)
│   ├── Server/                          # ServerScriptService.Server (--!strict, 13 scripts)
│   │   ├── init.server.luau             # Authoritative bootstrap, CharacterAdded/Died, ProximityPrompt & 10Hz loop
│   │   ├── MapControllers/              # 101 ProximityPrompts, Doors, 28 Lockers, Lighting/DoF & PropBinder
│   │   └── Services/                    # RoundManager, PlayerState, Objective, Director, EntityAI, EntityRigBuilder & ProfileService
│   ├── Client/                          # StarterPlayer.StarterPlayerScripts.Client (--!strict, 6 scripts)
│   │   ├── init.client.luau             # Client bootstrap, VitalsCodec decode, ProfileSync & respawn teardown
│   │   ├── Controllers/                 # Movement/Stamina, Flashlight, HorrorAtmosphere & 8-Cam CCTV
│   │   └── UI/HudBuilder.luau           # Responsive PC + Mobile HUD, 20P roster, Lore Gallery & Night Modifier badge
│   ├── Workspace/FikomBuilding.rbxmx    # Static 642-part 4-floor 3D campus model (20 spawns, 44 SurfaceGuis)
│   └── Lighting/HorrorEffects.rbxmx     # Static Atmosphere, ColorCorrection, Bloom & DepthOfField effects
├── analytics/                           # 1,200-session K-Means/PCA & 2,500-round 20P Monte Carlo balancing
├── tools/                               # Deterministic 3D .rbxmx world generator, HTML preview & Luau types
├── tests/                               # Lune MockRoblox 20P engine, 32-test suite & Python RBXLX verifier
└── docs/                                # PRD, Architecture, Shared Contracts, Data, Resource, QA & Progress Log
```

---

## Quickstart & Verification

### 1. Prerequisite CLI Toolchain (`/home/ichwal/.local/bin`)
- `rojo` `7.8.1` • `luau` & `luau-analyze` `0.751` • `selene` `0.33.0` • `stylua` `2.7.0` • `lune` `0.11.2` • `python3` `3.12`

### 2. Run Full 6-Stage CI Pipeline (Format, Lint, Typecheck, 32-Test 20P Sim, Rojo Build & XML Audit)
```bash
bash scripts/ci_verify.sh
```

### 3. Build & Open in Roblox Studio
```bash
mkdir -p build
rojo build default.project.json -o build/FikomHorror20P.rbxl
rojo build default.project.json -o build/FikomHorror20P.rbxlx
python3 tests/verify_rbxlx.py
```
Open `build/FikomHorror20P.rbxl` directly in **Roblox Studio** (or run `rojo serve default.project.json` for live sync) and press **Play** (or launch a multi-client local server test).

### 4. Run Headless 20-Player Simulation & Analytics Independently
```bash
# Run all 32 headless Luau unit, Studio P0/P1 regression, v1.1.0 feature & 1P/8P/20P match simulations
lune run tests/run_all.luau

# Re-generate 3D FikomBuilding.rbxmx, HorrorEffects.rbxmx, 4-floor blueprint PNG & HTML viewer
python3 tools/generate_fikom_world.py

# Re-run 2,500-round Monte Carlo balancing & ML regression/clustering analysis
python3 analytics/simulate_20p_fikom.py
```

---

## Documentation Index

- [Product Requirements Document (`docs/PRD.md`)](docs/PRD.md)
- [System & Network Architecture (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Locked Shared Contracts (`docs/SHARED_CONTRACTS.md`)](docs/SHARED_CONTRACTS.md)
- [20-Player Data Balancing & ML Report (`docs/DATA_ANALYSIS_REPORT.md`)](docs/DATA_ANALYSIS_REPORT.md)
- [Zero-403 Audio, Material & Lore Catalog (`docs/RESOURCE_CATALOG.md`)](docs/RESOURCE_CATALOG.md)
- [QA Verification & 20P Headless Simulation Report (`docs/QA_TEST_REPORT.md`)](docs/QA_TEST_REPORT.md)
- [Engineering Sprint Meeting Minutes (`docs/MEETING_MINUTES.md`)](docs/MEETING_MINUTES.md)
- [Project Progress & Quota Checkpoint Log (`docs/PROGRESS_LOG.md`)](docs/PROGRESS_LOG.md)
- [4-Floor Architectural Blueprint (`docs/map_blueprints/fikom_4floors_blueprint.png`)](docs/map_blueprints/fikom_4floors_blueprint.png)
- [Contributor & Worktree Guide (`CONTRIBUTING.md`)](CONTRIBUTING.md)
