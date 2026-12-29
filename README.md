# MALAM DI GEDUNG FIKOM — 20-Player Cooperative Roblox Survival Horror

**MALAM DI GEDUNG FIKOM** is a 20-player cooperative Indonesian university survival horror game built for Roblox with **Rojo 7.8.1**, **strict Luau (`--!strict`)**, **Selene**, **StyLua**, **Python ML/Monte Carlo balancing**, and a **headless Lune 20-player simulation harness**.

Trapped inside the locked 4-floor **Gedung Fakultas Ilmu Komunikasi (FIKOM)** at `23:45 WIB`, up to **20 students (`Mahasiswa_01`..`Mahasiswa_20`)** must split into disciplined 3–5 player squads to uncover 12 forbidden thesis recordings (*Rekaman Skripsi Terlarang*), restore basement electrical power, broadcast an emergency SOS from the Floor 3 **FIKOM FM** radio studio, and escape through the basement shutters during a building-wide blackout — while hunted by **Sang Penguji Malam** and **Manekin Penyiaran**.

---

## Key Features

- **True 20-Player Anti-Zerg Horror Design:**
  - **Crowd-Noise Heat (`24-stud` radius):** Groups larger than 5 players trigger a steep quadratic noise penalty (`ZergBeacon >= 80`), drawing *Sang Penguji Malam* directly to noisy blobs while rewarding tactical 3–5 player squads.
  - **Squad Sanity Aura:** Staying near 1–3 squadmates mitigates darkness sanity drain (`BalanceConfig.calculateSanityDelta`), balancing isolation terror against overcrowding risk.
- **4-Floor Authentic Indonesian Campus (`642` 3D BaseParts, `21` Rooms, `55` AI Waypoints):**
  - **`Basement_B1` (`159` parts):** Gudang Arsip, Kamar Gelap Fotografi (`#8B0000` safelight), Ruang Genset & Panel MCB, Kantin Malam & Musholla, Rolling Door Parkir B1.
  - **`Floor1_LobbyTUAuditorium` (`189` parts):** Lobi Utama (20 `SpawnLocation`s & Mading Kampus), Ruang Tata Usaha, Auditorium Utama, Pos Satpam & Monitor CCTV, Koridor & Toilet.
  - **`Floor2_ClassesAndLabs` (`192` parts):** Ruang Kuliah 201–203, Lab Multimedia, Ruang Sidang Skripsi, Balkon Void Lobi.
  - **`Floor3_BroadcastingWing` (`102` parts):** Studio TV Chroma-Key (`#00B140`), Master Control Room (MCR), Studio Siaran **FIKOM FM**, Tangga Darurat Timur.
- **Dual Server-Authoritative Horror Entities:**
  - **Sang Penguji Malam (Primary Stalker):** Multi-floor BFS waypoint graph + `PathfindingService` navigation with 6-state FSM (`Patrol -> InvestigateNoise -> Stalk -> Hunt -> SearchLocker -> EnragedBlackout`) and anti-zerg aggro rotation.
  - **Manekin Penyiaran (Broadcast Weeping-Angel Anomaly):** Camera FOV dot-product + 3D `Workspace:Raycast` occlusion detection — freezes completely while observed under unobstructed line of sight and stalks rapidly in darkness or behind walls.
- **Co-op Downed/Revive & 8-Camera Night-Vision CCTV Overwatch:**
  - `45s` downed bleed-out window with `3.5s` cooperative teammate revive (`ReviveRequest`).
  - Eliminated spectators and living terminal operators switch across `CAM-01`..`CAM-08` and send `CCTVPingRequest` hazard/entity alerts (`6s` cooldown) to guide surviving squads.
- **10Hz Batched Networking (`< 28 KB/s` Budget) & Anti-Exploit Security:**
  - `10 Hz` batched `PlayerVitalsSync` (`19.42 KB/s` wire-framed snapshot; `24.48 KB/s` full-match measured egress per client across all 11 remotes) + `UnreliableRemoteEvent` (`FlashlightAimUnreliable`) for 3rd-person flashlight beams.
  - Per-player token-bucket `RateLimiter`, finite-number (`NaN`/`Inf`) validation, `12-stud` server distance enforcement, and strict single-occupant 28-locker/12-desk locking.
- **100% Self-Contained Zero-403 Audio & Visual Assets:**
  - 24 procedural horror audio recipes built exclusively on verified built-in `rbxasset://sounds/...` assets + Roblox DSP effect chains (`PitchShiftSoundEffect`, `ReverbSoundEffect`, `DistortionSoundEffect`, `EqualizerSoundEffect`).

---

## Repository Architecture

```text
.
├── default.project.json                 # Rojo 7.8.1 DataModel mapping
├── src/
│   ├── Shared/                          # ReplicatedStorage.Shared (--!strict)
│   │   ├── Types.luau                   # Exported network, state, AI & map types
│   │   ├── Constants.luau               # Canonical floors, 21 rooms, 14 tags, 11 remotes, 6 phases
│   │   ├── BalanceConfig.luau           # Calibrated 1..20P scaling, CrowdNoiseHeat & Sanity math
│   │   ├── AssetManifest.luau           # 24 zero-403 audio DSP recipes, floor palettes & 5 lighting presets
│   │   ├── LoreData.luau                # 12 Skripsi tapes, 21 room signs, 8 CCTV specs & Indonesian prompts
│   │   ├── MapLayout.luau               # 4-floor coordinates, 21 room bounds, 55 waypoints & BFS pathing
│   │   └── Net/
│   │       ├── RateLimiter.luau         # Per-player token bucket & NaN/Inf/distance validators
│   │       └── Remotes.luau             # 11-remote registry, 10Hz batcher & wire byte estimator
│   ├── Server/                          # ServerScriptService.Server (--!strict)
│   │   ├── init.server.luau             # Authoritative bootstrap, anti-exploit gates & 10Hz loop
│   │   ├── MapControllers/              # Doors, 28 single-occupant lockers, lighting blackout & PropBinder
│   │   └── Services/                    # RoundManager, PlayerState, Objective, Director & EntityAI services
│   ├── Client/                          # StarterPlayer.StarterPlayerScripts.Client (--!strict)
│   │   ├── init.client.luau             # Client bootstrap & character respawn lifecycle
│   │   ├── Controllers/                 # Movement/Stamina, Flashlight, HorrorAtmosphere & 8-Cam CCTV
│   │   └── UI/HudBuilder.luau           # Responsive PC + Mobile Indonesian Horror HUD & 20P squad roster
│   ├── Workspace/FikomBuilding.rbxmx    # Static 642-part 4-floor 3D campus model (20 spawns, 44 SurfaceGuis)
│   └── Lighting/HorrorEffects.rbxmx     # Static Atmosphere, ColorCorrection, Bloom & DepthOfField effects
├── analytics/                           # 1,200-session K-Means/PCA & 2,500-round 20P Monte Carlo balancing
├── tools/                               # Deterministic 3D .rbxmx world generator, HTML preview & Luau types
├── tests/                               # Lune MockRoblox 20P engine, 22-test suite & Python RBXLX verifier
└── docs/                                # PRD, Architecture, Shared Contracts, Data, Resource & QA reports
```

---

## Quickstart & Verification

### 1. Prerequisite CLI Toolchain (`/home/ichwal/.local/bin`)
- `rojo` `7.8.1` • `luau` & `luau-analyze` `0.751` • `selene` `0.33.0` • `stylua` `2.7.0` • `lune` `0.11.2` • `python3` `3.12`

### 2. Run Full CI Pipeline (Format, Lint, Typecheck, 20P Headless Sim, Rojo Build & XML Audit)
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
# Run all 22 headless Luau unit, anti-exploit, AI, and 1P/8P/20P match lifecycle simulations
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
- [4-Floor Architectural Blueprint (`docs/map_blueprints/fikom_4floors_blueprint.png`)](docs/map_blueprints/fikom_4floors_blueprint.png)
- [Contributor & Worktree Guide (`CONTRIBUTING.md`)](CONTRIBUTING.md)
