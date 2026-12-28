# Engineering Meeting Minutes — MALAM DI GEDUNG FIKOM (20-Player Roblox Horror)

---

## Meeting 1: Wave 1 Kickoff, Proportional Task Allocation & Shared Contracts Lock

- **Date / Session:** Wave 1 Foundation Kickoff (`2026-12-29`)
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
  - Engineering confirmations & Wave 1 deliverable completions: `#8` & `#10` (`devops`), `#11` (`qa-lead`), `#12` & `#13` (`data-analyst`), `#14` (`resource-scout`)

---

### 1. Agenda
1. Lock disjoint git worktree boundaries & zero-conflict file ownership across Wave 1 and Wave 2.
2. Lock `src/Shared/Constants.luau` and `src/Shared/Types.luau` identifiers (`MAX_PLAYERS = 20`, 4 `Floors`/`FloorFolders`, 21 `Rooms`, 14 `Tags`, 11 `Remotes`, 6 `RoundPhases`).
3. Confirm exact Luau module signatures for `BalanceConfig.luau`, `AssetManifest.luau`, and `LoreData.luau`.
4. Confirm offline Roblox CLI toolchain flags (`rojo`, `luau`, `luau-analyze`, `selene`, `stylua`, `lune`), Lune headless `mock_roblox.luau` capabilities, and `.rbxl`/`.rbxlx` static serialization requirements.

---

### 2. Key Decisions & Confirmed Contracts

#### Decision 1 — Strict Worktree Isolation & Merge Gatekeeping (`#2`, `#3`, `#7`, `#11`)
- All Wave 1 feature authors commit exclusively inside isolated worktrees under `.worktrees/<role>` on dedicated `feat/*` branches (`feat/pm-prd-contracts`, `feat/devops-toolchain-plugin`, `feat/data-20p-balancing`, `feat/resources-lore`).
- `qa-lead` is the sole gatekeeper allowed to merge branches (`git merge --no-ff <branch>`) onto `main` at Checkpoint 1 and never edits `src/` or `default.project.json` directly.

#### Decision 2 — Offline Toolchain, Formatting & Static Analysis Flags (`#8`, `#10`)
- `devops` installed and verified all 6 Linux x86_64 binaries in `/home/ichwal/.local/bin/`:
  - `rojo 7.8.1`, `luau 0.751`, `luau-analyze 0.751`, `selene 0.33.0` (with committed offline `roblox.yml`), `stylua 2.7.0`, and `lune 0.11.2`.
  - Global Antigravity plugin `roblox-horror-studio` installed and verified enabled via filtered `GetAllPlugins` RPC.
- **Locked `stylua.toml`:** `syntax = "Luau"`, `indent_type = "Tabs"`, `indent_width = 4`, `column_width = 100`, `quote_style = "AutoPreferDouble"`, `call_parentheses = "Always"`, `collapse_simple_statement = "Never"`.
- **Locked `luau-analyze 0.751` invocation:** `--mode=strict --formatter=plain` (note: standalone `0.751` CLI does not take `--defs`/`--sourcemap`; `sourcemap.json` + `tools/types/globalTypes.d.luau` are generated/committed for `luau-lsp`).

#### Decision 3 — Canonical Map, Tag, Phase & Remote Identifiers (`#9`, `#11`, `#12`, `#14`)
- Locked in `src/Shared/Constants.luau` & `src/Shared/Types.luau`:
  - `MAX_PLAYERS = 20`, `MIN_PLAYERS_TO_START = 1`, `NETWORK_HZ = 10`, `MAX_EGRESS_KBPS_PER_CLIENT = 28`.
  - `Floors` (`B1`, `F1`, `F2`, `F3`), `FloorFolders` (`Basement_B1`, `Floor1_LobbyTUAuditorium`, `Floor2_ClassesAndLabs`, `Floor3_BroadcastingWing`), and all 21 `Rooms` (`Rooms.<RoomId>`, `RoomsByFloor.<FloorId>`, `RoomToFloor.<RoomId>`).
  - All 14 `CollectionService` `Tags` (`FikomDoor`, `FikomLocker`, `FikomUnderDesk`, `FikomBreaker`, `FikomFuseSocket`, `FikomFuseItem`, `FikomThesisTape`, `FikomRadioConsole`, `FikomCCTV`, `FikomExitShutter`, `FikomSpawn`, `FikomWaypoint`, `FikomSafeZone`, `FikomLightFixture`).
  - All 11 `Remotes` under `ReplicatedStorage.Remotes` (10 `RemoteEvent`s + 1 `UnreliableRemoteEvent` `FlashlightAimUnreliable`).
  - All 6 `RoundPhases` (`LobbyWaiting`, `LockdownIntro`, `Phase1_Investigation`, `Phase2_PowerAndBroadcast`, `Phase3_BlackoutEscape`, `PostMatchSummary`).

#### Decision 4 — 20-Player Monte Carlo Balancing & `< 28 KB/s` Bandwidth Proof (`#12`, `#13`)
- `data-analyst` confirmed `BalanceConfig.luau` exports and seed-42 simulation findings:
  - Optimal **`k = 4`** player behavior clusters (`Technician` 28.1%, `Stealth Scout` 27.0%, `CCTV Support` 22.9%, `Zerg Sprinter` 22.0%; Silhouette `0.5164`, 2D PCA `76.33%`).
  - 2,500-round Monte Carlo calibration: 20P individual survival rate **`61.0%`** (`95% CI [57.4%, 64.8%]`), duration **`15.24 min`** (`95% CI [15.10, 15.38] min`, Poly-2 Ridge Test `R² = 0.9400`).
  - Quadratic anti-zerg `CrowdNoiseHeat` inside `24`-stud radius (`NOISE_ZERG_THRESHOLD = 5`): 5 walking players = `15.0` (`Quiet`), 6 = `35.2` (`Elevated`), 7 = `61.8` (`Loud`), 8 = `94.8` (`ZergBeacon`).
  - Movement speeds unified across `Constants.luau` & `BalanceConfig.luau`: `Walk = 12`, `Crouch = 7`, `Sprint = 21`, `DownedCrawl = 4`.
  - Bandwidth verified: custom remotes = **`3.30 KB/s`**, combined avg = **`16.03 KB/s`**, P95 zerg spike = **`24.22 KB/s`** (`< 28 KB/s` budget; `86.8%` reduction vs naive 60Hz `121.16 KB/s`).

#### Decision 5 — Zero-403 Procedural Audio, Architectural Palettes & 12-Tape Lore (`#14`)
- `resource-scout` confirmed `AssetManifest.luau` & `LoreData.luau` exports:
  - 24 `rbxasset://sounds/...` procedural DSP audio recipes (`CoreBuiltin`/`LegacyBuiltin` + `CoreBuiltin` `fallbackSoundId` such as `ouch.ogg`), zero external 403 risk (`OptionalMarketplaceSlots` all `nil`).
  - Authentic Indonesian campus palettes (`B1` concrete/rust & `B1_Darkroom` `#8B0000`, `F1` terrazzo cream & dark teak, `F2` academic plaster & lab slate, `F3` `#00B140` chroma-key green & FIKOM FM charcoal) + 5 `LightingPresets` (`LockdownAmbient`, `FlickerWarning`, `BlackoutHunt`, `DarkroomRed`, `RadioClimax`).
  - 12 interconnected *Rekaman & Berkas Skripsi Terlarang* (`ThesisTapes`, 3 per floor), 21 `RoomSigns`, 8 `MadingPosts`, 8 `CCTVCameras` (`CAM-01`..`CAM-08`), 6 `PhasePrompts`, and `EntityDossiers`.

#### Decision 6 — Static Rojo Geometry + Lune Headless Parity Contract (`#11`)
- `qa-lead` flagged and `pm` codified in `docs/SHARED_CONTRACTS.md` & `docs/ARCHITECTURE.md`:
  - `tests/mock_roblox.luau` supports both `RemoteEvent` and `UnreliableRemoteEvent`, per-client `LocalPlayer` isolation for 20 concurrent simulated clients, `Attributes`, `CollectionService` tags, 3D raycast/bounds queries, and Rojo `.model.json`/`.rbxmx` loading.
  - Because `rojo build` serializes disk files without executing server scripts, Wave 2 `map-builder` MUST include static Rojo `.model.json` or `.rbxmx` files in `src/Workspace/` (`>400` `Part`s across all 4 `FloorFolders`, `>=20` `SpawnLocation`s, Indonesian `SurfaceGui` signage) and `src/Lighting/` (post-processing effects), with `MapBuilder.build()` operating idempotently at runtime.

---

### 3. Proportional Task Allocation & Status Matrix

| Role | Branch / Workspace | Owned Deliverables | Wave 1 Status |
| :--- | :--- | :--- | :--- |
| **`pm`** | `feat/pm-prd-contracts` (`.worktrees/pm`) | `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/SHARED_CONTRACTS.md`, `docs/MEETING_MINUTES.md`, `src/Shared/Types.luau`, `src/Shared/Constants.luau` | **Done & Verified** |
| **`devops`** | `feat/devops-toolchain-plugin` (`.worktrees/devops`) | 6 CLI binaries in `~/.local/bin/`, global `roblox-horror-studio` plugin, `default.project.json`, `stylua.toml`, `selene.toml` + `roblox.yml`, `.luaurc`, `Makefile`, `scripts/ci_verify.sh`, CI & agent skills | **Done (`#8`, `#10`)** — `0e371347` |
| **`data-analyst`** | `feat/data-20p-balancing` (`.worktrees/data-analyst`) | `analytics/simulate_20p_fikom.py`, CSV/JSON outputs, 4 PNG plots, `docs/DATA_ANALYSIS_REPORT.md`, `src/Shared/BalanceConfig.luau` | **Done (`#12`, `#13`)** — `523081f3` |
| **`resource-scout`** | `feat/resources-lore` (`.worktrees/resource-scout`) | `docs/RESOURCE_CATALOG.md`, `src/Shared/AssetManifest.luau`, `src/Shared/LoreData.luau` | **Done (`#14`)** — `6eec0841` |
| **`qa-lead`** | `main` (root workspace) | `tests/mock_roblox.luau`, `tests/run_all.luau`, `tests/verify_rbxlx.py`, `docs/QA_TEST_REPORT.md`, `README.md`, Checkpoint 1 & Wave 3 branch merges | **Confirmed (`#11`) -> Ready for Checkpoint 1 Merge** |
| **Wave 2: `map-builder`** | *(Post-Checkpoint 1)* | Static `src/Workspace/*` & `src/Lighting/*` models + `src/Shared/MapLayout.luau`, `src/Server/Map/MapBuilder.luau`, `src/Server/Map/MapControllers.luau` | **Contract Locked in `SHARED_CONTRACTS.md`** |
| **Wave 2: `gameplay-dev`** | *(Post-Checkpoint 1)* | `src/Server/init.server.luau` + `src/Server/Services/{Round,PlayerVitals,Objective,EntityAI,Director,CCTV}Service.luau` | **Contract Locked in `SHARED_CONTRACTS.md`** |
| **Wave 2: `net-ui-dev`** | *(Post-Checkpoint 1)* | `src/Shared/{Remotes,RateLimiter}.luau`, `src/Client/init.client.luau` + 6 Client `Controllers/*` (PC + Mobile UX) | **Contract Locked in `SHARED_CONTRACTS.md`** |
