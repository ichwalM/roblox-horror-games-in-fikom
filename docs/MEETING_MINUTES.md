# Engineering Meeting Minutes — MALAM DI GEDUNG FIKOM (20-Player Roblox Horror)

---

## Meeting 1: Wave 1 Kickoff, Proportional Task Allocation & Shared Contracts Lock

- **Date / Session:** Wave 1 Foundation Kickoff (`2026-12-29 06:59–07:09 WITA`)
- **Chair:** `pm` (Product Manager & Chief Architect)
- **Attendees:**
  - `pm` — Product Manager & Chief Architect (`feat/pm-prd-contracts`, `.worktrees/pm`)
  - `devops` — DevOps & Tooling Engineer (`feat/devops-toolchain-plugin`, `.worktrees/devops`)
  - `data-analyst` — Data Analyst & Game Balancer (`feat/data-20p-balancing`, `.worktrees/data-analyst`)
  - `resource-scout` — Resource Scout & Narrative/Audio Designer (`feat/resources-lore`, `.worktrees/resource-scout`)
  - `qa-lead` — Lead QA Architect, Headless 20P Simulation Author & `main` Branch Gatekeeper (`main`)
- **Board Sequence Transcript Citations:**
  - Charter & worktree isolation setup: `#2` (`qa-lead`), `#3` (`pm`), `#4` (`devops`), `#5` (`data-analyst`), `#6` (`resource-scout`), `#7` (worktree git object DB sharing notice)
  - Kickoff agenda & contract proposal by `pm`: `#9`
  - Engineering confirmations & Wave 1 deliverable completions: `#8` & `#10` (`devops`), `#11` (`qa-lead`), `#12` & `#13` (`data-analyst`), `#14` (`resource-scout`), `#15` (`pm`), `#16`–`#17` (Checkpoint 1 merge `0c4ffb0`)

### 1. Agenda
1. Lock disjoint git worktree boundaries & zero-conflict file ownership across Wave 1 and Wave 2.
2. Lock `src/Shared/Constants.luau` and `src/Shared/Types.luau` identifiers (`MAX_PLAYERS = 20`, 4 `Floors`/`FloorFolders`, 21 `Rooms`, 14 `Tags`, 11 `Remotes`, 6 `RoundPhases`).
3. Confirm exact Luau module signatures for `BalanceConfig.luau`, `AssetManifest.luau`, and `LoreData.luau`.
4. Confirm offline Roblox CLI toolchain flags (`rojo`, `luau`, `luau-analyze`, `selene`, `stylua`, `lune`), Lune headless `mock_roblox.luau` capabilities, and `.rbxl`/`.rbxlx` static serialization requirements.

### 2. Key Decisions & Confirmed Contracts
- **Decision 1 — Strict Worktree Isolation & Merge Gatekeeping (`#2`, `#3`, `#7`, `#11`, `#17`):** All Wave 1 feature authors commit exclusively inside `.worktrees/<role>` on dedicated `feat/*` branches; `qa-lead` merges via `--no-ff` onto `main` (`0c4ffb0`, `10/10` Wave 1 Lune tests PASS).
- **Decision 2 — Offline Toolchain & Static Analysis (`#8`, `#10`):** Verified `rojo 7.8.1`, `luau 0.751`, `luau-analyze 0.751` (`--mode=strict --formatter=plain`), `selene 0.33.0` (offline `roblox.yml`), `stylua 2.7.0` (tabs=4, width=100), `lune 0.11.2`, and global Antigravity plugin `roblox-horror-studio`.
- **Decision 3 — Canonical Map, Tag, Phase & Remote Identifiers (`#9`, `#11`, `#12`, `#14`, `#15`):** Locked `MAX_PLAYERS = 20`, `MIN_PLAYERS_TO_START = 1`, `NETWORK_HZ = 10`, `MAX_EGRESS_KBPS_PER_CLIENT = 28`, 4 `Floors`/`FloorFolders`, 21 `Rooms`, 14 `Tags`, 11 `Remotes` (`FlashlightAimUnreliable` as `UnreliableRemoteEvent`), and 6 `RoundPhases`.
- **Decision 4 — 20-Player Monte Carlo Balancing & `< 28 KB/s` Bandwidth Proof (`#12`, `#13`):** Optimal `k = 4` clusters (Silhouette `0.5164`, 2D PCA `76.33%`), 20P survival `61.0%` (`[57.4%, 64.8%]`), duration `15.24 min` (`R² = 0.9400`), quadratic anti-zerg `CrowdNoiseHeat` (`>5` players in `24`-stud radius), unified speeds (`12/7/21`), and `16.03 KB/s` avg / `24.22 KB/s` P95 egress.
- **Decision 5 — Zero-403 Procedural Audio, Architectural Palettes & 12-Tape Lore (`#14`):** 24 `rbxasset://sounds/...` procedural DSP audio recipes, 4 authentic Indonesian floor palettes, 5 `LightingPresets`, 12 *Skripsi Terlarang* tapes, 21 room signs, 8 *mading* posts, and 8 CCTV feeds (`CAM-01`..`CAM-08`).
- **Decision 6 — Static Rojo Geometry + Lune Headless Parity (`#11`):** Static `.rbxmx` geometry & lighting post-effects committed on disk so both `rojo build` + `verify_rbxlx.py` and `lune run tests/run_all.luau` see identical 4-floor geometry.

---

## Meeting 2: Wave 2 Engineering Sprint Sync & Cross-Module Contract Handover

- **Date / Session:** Wave 2 Parallel Build & Quota Recovery Window (`2026-12-29 07:15–12:40 WITA`)
- **Chair:** `pm` (Product Manager & Chief Architect)
- **Attendees:**
  - `pm` — Product Manager & Chief Architect (`#25`, `#29`)
  - `map-builder` — 3D Environment & Map Architect (`feat/map-gedung-fikom`, `#18`, `#31`)
  - `gameplay-dev` — Lead Server Gameplay & AI Engineer (`feat/server-gameplay-ai`, `#19`, `#23`, `#28`, `#33`)
  - `net-ui-dev` — Networking, Client Controllers & UI Engineer (`feat/client-net-ui`, `#20`, `#22`, `#24`, `#27`, `#30`)
  - `qa-lead` — Lead QA Architect & `main` Integration Gatekeeper (`#26`)
- **Board Sequence Transcript Citations:** `#18`–`#21` (Wave 2 briefs), `#22`–`#24` (pre-sync path checks), `#25` (`pm` Meeting 2 5-seam contract lock), `#26` (`qa-lead` Rojo 7.8.1 single-root `.rbxmx` rule), `#27`–`#28` (seam confirmations), `#29`–`#32` (low-quota pause & clean resume), `#30` (`net-ui-dev` done), `#31` (`map-builder` done), `#33` (`gameplay-dev` done).

### 1. Seam Resolutions & Architectural Locks
1. **Seam 1 — Exact Rojo `require` Paths (`#22`, `#23`, `#25`, `#27`, `#28`):**
   - Locked `ReplicatedStorage.Shared.Net.Remotes` & `ReplicatedStorage.Shared.Net.RateLimiter` (`src/Shared/Net/`).
   - Locked `ReplicatedStorage.Shared.MapLayout` (`src/Shared/MapLayout.luau`) and `ServerScriptService.Server.MapControllers` (`src/Server/MapControllers/init.luau`).
   - Locked `ServerScriptService.Server.Services.{RoundManager, PlayerStateService, ObjectiveService, DirectorService, EntityAIService}`.
2. **Seam 2 — Superset Networking & Anti-Exploit API (`#24`, `#25`, `#27`, `#30`):**
   - `Remotes` exports `ensureRemotes`/`initServer`, `getEvent`, `getUnreliableEvent`, `getRemote`, `waitForRemote`, `createBatcher`, `estimatePayloadBytes`, and `estimateEgressKBps`.
   - `RateLimiter` exports action-keyed + single-rule token buckets (`new`, `allow`, `removePlayer`/`resetPlayer`, `clearAll`) plus `isFiniteNumber`, `isFiniteVector3`, `isValidUnitVector`, and `isWithinDistance`.
3. **Seam 3 — Rojo 7.8.1 Single-Root `.rbxmx` & Base64 `Tags` Rule (`#26`, `#31`):**
   - `qa-lead` verified Rojo 7.8.1 requires single-root `.rbxmx` files: `src/Workspace/FikomBuilding.rbxmx` wraps the 4 `FloorFolders` (`642` BaseParts, `20` `SpawnLocation`s, `44` `SurfaceGui`s, `55` connected multi-floor waypoints, `14/14` null-delimited base64 `<BinaryString name="Tags">`) under root `Folder` `FikomBuilding`; `src/Lighting/HorrorEffects.rbxmx` wraps the 4 post-effects under root `Folder` `HorrorEffects`. `PropBinder.luau` binds runtime attributes deterministically without fragile binary `AttributesSerialize` blobs.
4. **Seam 4 — Canonical Status Enum & Post-Match Awards (`#25`, `#27`, `#28`, `#30`, `#33`):**
   - Standardized `"Hidden"` (`Constants.PlayerStatuses.Hidden`) across server, HUD, and locker mutexes; locked `MatchSummarySync.awards` (`MostEvidence`, `TeamMedic`, `ChaseSurvivor`, `CCTVSpotter`).
5. **Quota Pause & Zero-Loss Resume (`#29`–`#32`):**
   - At `07:19–07:22 WITA`, Gemini pool reached `8%` remaining quota (and fallback switch encountered external `429`), pausing mid-Wave-2 after `net-ui-dev` (`09fc355`) and `map-builder` (`2fcf5a6`) committed. Worktree isolation preserved `gameplay-dev`'s 6 server files intact; upon quota reset at `12:38–12:40 WITA`, `gameplay-dev` verified `stylua`/`selene`/Lune smoke tests and committed `e3dd710` with zero lost work.

---

## Meeting 3: Final QA Review, Checkpoint 2 Verification & v1.0.0 Release Sign-Off

- **Date / Session:** Wave 3 QA Gate & Release Sign-Off (`2026-12-29 12:40–12:55 WITA`)
- **Chair:** `pm` (Product Manager & Chief Architect)
- **Attendees:** `pm` (`#37`), `qa-lead` (`#35`, `#38`), reported to `coordinator` (`#34`, `#36`)
- **Board Sequence Transcript Citations:** `#34` (Checkpoint 2 & Wave 3 QA gate dispatch), `#35` (`qa-lead` full 6-stage CI pass report on `main` `8b62b8f`), `#36` (`coordinator` Meeting 3 & `PROGRESS_LOG.md` directive), `#37` (`pm` formal v1.0.0 sign-off), `#38` (`qa-lead` formal Meeting 3 QA sign-off confirmation).

### 1. Wave 3 Verification Audit (`main` @ `8b62b8f`, `#35`)
- **Zero-Conflict `--no-ff` Merges:** `6145af2` (`feat/map-gedung-fikom`), `bd4508c` (`feat/client-net-ui`), `2b36b35` (`feat/server-gameplay-ai`), plus `8b62b8f` (22-test Lune 20P suite, `docs/QA_TEST_REPORT.md`, `README.md` — `src/` & `default.project.json` 100% untouched by QA).
- **6-Stage `bash scripts/ci_verify.sh` Exit Code `0`:**
  1. `stylua --check src tests` -> **PASS** (`0` diffs)
  2. `selene src` -> **PASS** (`0` errors, `0` warnings, `0` parse errors)
  3. `rojo sourcemap` + `luau-analyze --mode=strict` -> **PASS** (`--!strict` across all 25 scripts)
  4. `lune run tests/run_all.luau` -> **PASS (`22 PASSED | 0 FAILED`, `0` runtime errors)** covering `MockRoblox`, `SharedContracts`, `GedungFikomMap` (`55`-waypoint all-pairs BFS + 20P single-occupant locker contention), `AntiExploit`, `20PMechanics` (`ZergBeacon`, *Sang Penguji Malam*, *Manekin Penyiaran* 3D raycast LOS freeze, revive/bleed-out/CCTV), and `MatchLifecycle` (1P, 8P, and 20P full round victories + Round 2 reset).
  5. `rojo build` -> **PASS** (`build/FikomHorror20P.rbxl` `161,556 B`, `build/FikomHorror20P.rbxlx` `1,389,224 B`).
  6. `python3 tests/verify_rbxlx.py` -> **PASS** (`642` BaseParts across all 4 floors, `20` `SpawnLocation`s, `44` `SurfaceGui`s / `52` Indonesian signs, `14/14` Tags, `4/4` `Lighting` post-effects, `25` scripts).
- **Measured 20P Bandwidth Telemetry:** `19.42 KB/s` (`10 Hz` `PlayerVitalsSync` wire-framed) and **`24.48 KB/s` total active 20P egress per client** (`< 28.00 KB/s` project cap & `< 50.00 KB/s` Roblox cap).

### 2. Final Release Sign-Off & Governance Action Items
- **Release Verdict:** **APPROVED (`v1.0.0`)** by `pm` (`#37`) and `qa-lead` (`#35`, `#38`).
- **Process Hardening:** Added persistent `docs/PROGRESS_LOG.md` (with Bahasa Indonesia kronologi, complete 7-branch SHA registry, and copyable Quota-Limit Checkpoint Template) and codified the **Quota / Token Limit Checkpoint Rule** in `AGENTS.md` (`#36`).

---

## Meeting 4: `v1.0.0` Live-Studio Audit & `v1.1.0` Production Polish Contract Lock

- **Date / Session:** `v1.1.0` Sprint Kickoff (`2026-12-29 16:37–16:45 WITA`, post-restart resume; Gemini pool quota `35%`)
- **Chair:** `pm` (Product Manager & Chief Architect, `feat/v1.1-pm-contracts`)
- **Attendees:** `pm` (`#47`), `qa-lead` (`#46`, `#48`), reported to `coordinator` (`#44`, `#45`)
- **Board Sequence Transcript Citations:** `#44`–`#45` (v1.1.0 sprint directives), `#46` (`qa-lead` live-Studio audit finding 4 `P0`, 4 `P1`, 1 `P2`), `#47` (`pm` Meeting 4 sprint plan & contract lock), `#48` (`qa-lead` Meeting 4 confirmation: `RoomOrder` 5-bit index, `2 + buffer.len(v)` byte accounting, `DataStoreService`/`VoiceChatService` mock plan).

### 1. Live-Studio Audit Findings Locked for Immediate Fix (`#46` -> `#47`)
- **4 `P0` Blockers:** (1) `ExitHide` locker/under-desk trap (`targetId == ""` + hardcoded `FikomLocker`), (2) `PlayerStateService` missing `Status` attribute mirror & stuck revive ring, (3) entities invisible in `Workspace` (no 3D rigs), (4) zero `ProximityPrompt`s + collected tapes/fuses staying visible + broken `1.8s` radio tap-spam timeout.
- **4 `P1` Runtime Bugs:** (5) solid locker physics ejection (`HumanoidRootPart.Anchored = true` while `Hidden`), (6) `Lighting.HorrorEffects` nested non-rendering post-effects + missing `DepthOfFieldEffect` + `FikomCCTVNightVision` clobber, (7) missing `CharacterAdded`/`Humanoid.Died` server hook (`WalkSpeed` desync), (8) `FlashlightController` initial `_predictedOn = true` desync.
- **1 `P2` Hygiene Fix:** (9) `MapControllers/*` `:WaitForChild("Shared")` startup safety.

### 2. Locked `v1.1.0` Feature Contracts (`Constants.luau`, `Types.luau`, `SHARED_CONTRACTS.md`)
- **Binary Luau `buffer` `VitalsCodec` (`src/Shared/Net/VitalsCodec.luau`):** `6B` header + `20B/player` = `406 B/tick` -> **`3.96 KB/s` @ 10Hz** for 20P (`< 6.00 KB/s` target, ~79% reduction from v1.0.0's `19.42 KB/s`).
- **Persistent Profile & 12-Tape Lore Archive:** `ProfileSync` remote (`12` remotes total), `ProfileService.luau` (`DataStoreService` pcall/retry + offline fallback), HUD 12-Tape Archive Gallery.
- **5 Night Modifiers (*Jadwal Sidang Acak*):** `NormalLockdown`, `HujanBadaiPetir`, `PemadamanSektorF2`, `PengujiTamu`, `SiaranCepat` locked in `Constants.NightModifiers` & `Constants.NightModifierSpecs`.
- **Procedural 3D Entity Rigs & `VoiceChatService` Hook:** `EntityRigBuilder.luau` (`Workspace.FikomEntities`, LOS raycast self-exclusion) + optional `pcall`-guarded `VoiceChatService` mic-noise hook (`Constants.VoiceNoise`).

---

## Meeting 5: Wave 4 Verification & `v1.1.0` Production Polish Release Sign-Off

- **Date / Session:** Wave 4 Completion & `v1.1.0` Final Release Sign-Off (`2026-12-29 17:42–17:55 WITA`, post-quota reset at `100%`)
- **Chair:** `pm` (Product Manager & Chief Architect, `feat/v1.1-pm-signoff`)
- **Attendees:** `pm` (`#63`), `qa-lead` (`#61`, `#64`), reported to `coordinator` (`#60`, `#62`)
- **Board Sequence Transcript Citations:**
  - Quota guard checkpoint at `16%` & clean Wave 4 launch at `100%`: `#50`–`#56` (`90aab28`, `1ffb988`, `a0ba62f`)
  - Wave 4 branch completions (zero rework): `#57` (`map-builder`, `bfc957a`), `#58` (`net-ui-dev`, `5d79686`), `#59` (`gameplay-dev`, `0fea581`)
  - Checkpoint 4 & Wave 4 QA Gate (`32/32` PASS): `#60`–`#61` (`main` @ `f2173e0`)
  - Meeting 5 Final Release Sign-Off: `#62` (`coordinator` directive), `#63` (`pm` formal `v1.1.0` sign-off), `#64` (`qa-lead` sign-off confirmation)

### 1. Wave 4 Integration & CI Audit (`main` @ `f2173e0`, `#61`)
- **Zero-Conflict `--no-ff` Merges:** `5b46adc` (`feat/v1.1-map-prompts`), `33501b7` (`feat/v1.1-net-ui-polish`), `bea1021` (`feat/v1.1-server-polish`), plus `f2173e0` (32-test Lune suite, `docs/QA_TEST_REPORT.md`, `README.md` — `src/` & `default.project.json` 100% untouched by QA).
- **6-Stage `bash scripts/ci_verify.sh` Exit Code `0`:**
  1. `stylua --check src tests` -> **PASS** (`0` diffs)
  2. `selene src` -> **PASS** (`0` errors, `0` warnings, `0` parse errors)
  3. `rojo sourcemap` + `luau-analyze --mode=strict` -> **PASS** (`28` embedded scripts)
  4. `lune run tests/run_all.luau` -> **PASS (`32 PASSED | 0 FAILED`, `0` runtime errors)** — all 22 `v1.0.0` core tests preserved + 5 `v1.1.0 StudioFixes` regression tests (`P0-1`..`P0-4`, `P1-5`..`P1-8`, `101` Indonesian `ProximityPrompt`s, `Workspace.FikomEntities` procedural 3D animated rigs) + 5 `v1.1.0 Features` tests (`VitalsCodec` Luau `buffer`, `ProfileService` DataStore + 12-Tape HUD Gallery, all 5 Night Modifiers, optional `VoiceChatService` mic-noise hook).
  5. `rojo build` + `python3 tests/verify_rbxlx.py` -> **PASS** (`build/FikomHorror20P.rbxl` `189,731 B`, `build/FikomHorror20P.rbxlx` `1,465,643 B`, `642` BaseParts, `20` `SpawnLocation`s, `44` `SurfaceGui`s / `52` Indonesian signs, `14/14` Tags, `4/4` `Lighting` post-effects, `28` scripts).

### 2. Measured `v1.1.0` Bandwidth Gains (`VitalsCodec` Luau `buffer`)
| Metric (20 Concurrent Players @ `10 Hz`) | `v1.0.0` | `v1.1.0` | Reduction | Budget Gate |
| :--- | :---: | :---: | :---: | :---: |
| **`PlayerVitalsSync` (wire-framed)** | `19.42 KB/s` | **`3.98 KB/s`** (`406 B` payload / `408 B` wire) | **-79.5%** | `< 6.00 KB/s` PASS |
| **Full Active 20P Match Egress (all 12 remotes)** | `24.48 KB/s` | **`10.16 KB/s`** | **-58.5%** | `< 28.00 KB/s` PASS |
| **Raw Un-Interned JSON/Buffer Equivalent** | `62.07 KB/s` | **`11.57 KB/s`** | **-81.4%** | `< 50.00 KB/s` PASS |

### 3. Final Release Sign-Off
- **Release Verdict:** **APPROVED (`v1.1.0` Production Polish)** by `pm` (`#63`) and `qa-lead` (`#61`, `#64`).

---

## Meeting 6: `v1.2.0-F1` High-Fidelity Gedung FIKOM UMI Makassar (Lantai 1) Contract Lock

- **Date / Session:** Wave 5A Kickoff (`2026-12-29 21:30 WITA`, Gemini quota `46%`)
- **Chair:** `pm` (Product Manager & Chief Architect, `feat/v1.2-f1-contracts`)
- **Attendees:** `pm` (`#72`), `resource-scout` (`#71`), `qa-lead` (`#73`), reported to `coordinator` (`#70`)
- **Reference Blueprint Inspected:** `/home/ichwal/Roblox-horor-game-fikom/reference/dena/lantai1.jpeg` (`First Floor (CCTV)`)
- **Board Sequence Transcript Citations:** `#70` (`pm` Wave 5A directive), `#71` (`resource-scout` Wave 5A directive), `#72` (`pm` Meeting 6 contract lock), `#73` (`qa-lead` Meeting 6 confirmation: `VitalsCodec` 5-bit `1..29 <= 31` verification, Wave 5B `F1_*` objective/entity anchor lock, Checkpoint 5 & 6 QA plan).

### 1. Key Architectural Decisions
1. **Authentic Campus Identity:** Re-anchored game world to **Fakultas Ilmu Komputer — Universitas Muslim Indonesia (FIKOM UMI Makassar, Kampus II Jl. Urip Sumoharjo Km. 5, `WITA` UTC+8)**.
2. **4-Floor Hierarchy & Active Scope:** Locked `Floors = { F1, F2, F3, F4 }`, `FloorFolders = { Floor1_DekanatWS, Floor2_ICLabs, Floor3_AulaKelasLibrary, Floor4_Classrooms }`, and `ACTIVE_FLOORS = { "F1" }` (with `F1_ST_StairsSouth` hook ready for Lantai 2 IC-Labs in `v1.2.1`).
3. **29 Canonical Lantai 1 Rooms (`RoomOrder` `1..29 <= 31`):** Locked all 29 `F1_*` rooms matching `lantai1.jpeg` (including legend-confirmed `F1_ER1_Logistics` = WareHouse/Logistik & `F1_ER2_Archive` = Archive Room), fitting cleanly inside `VitalsCodec`'s existing 5-bit `roomIndex` (`3.98 KB/s @ 10Hz` preserved!).
4. **16 CCTV Cameras (`Constants.CCTV_COUNT = 16`, `CAM-01`..`CAM-16`):** Mapped directly to orange markers `01`–`16` on `lantai1.jpeg`.
5. **Backward-Compatible Core Contracts:** Preserved all `14` `Tags`, `12` `Remotes`, `6` `RoundPhases`, `6` `PlayerStatuses`, `6` `PlayerAttributes`, `5` `LightingEffectNames`, `VitalsCodec` binary layout, and `5` `NightModifiers` enum IDs (localized titles/descriptions for FIKOM UMI Makassar Lantai 1).



