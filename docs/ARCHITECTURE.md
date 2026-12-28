# Technical Architecture: MALAM DI GEDUNG FIKOM (20-Player Roblox Horror)

> **Engine & Toolchain:** Roblox Luau (`--!strict`) • Rojo `7.8.1` • Luau/Luau-Analyze `0.751` • Selene `0.33.0` • StyLua `2.7.0` • Lune `0.11.2`  
> **Network Tick & Budget:** `10 Hz` Batched Replication • `< 28 KB/s` Server Egress per Client @ 20 Concurrent Players  
> **Document Owner:** Product Manager & Chief Architect (`pm`)

---

## 1. Rojo 7.8.1 Project Layout & DataModel Topology

The repository maps cleanly onto the Roblox `DataModel` via `default.project.json` (Rojo `7.8.1`), separating deterministic shared contracts/configs, authoritative server services, responsive client controllers, and declarative map/lighting hierarchies:

```text
Roblox-horor-game-fikom/
├── default.project.json                 # Rojo 7.8.1 DataModel mapping
├── .luaurc                              # {"languageMode": "strict"}
├── stylua.toml                          # Tabs (width 4), col 100, Luau syntax
├── selene.toml & roblox.yml             # Offline Roblox std lint config
├── scripts/ci_verify.sh                 # Full offline lint + analyze + test + build gate
├── src/
│   ├── Shared/                          # -> game.ReplicatedStorage.Shared
│   │   ├── Types.luau                   # [Wave 1: pm] Strict shared Luau type definitions
│   │   ├── Constants.luau               # [Wave 1: pm] Floors, Rooms, Tags, Remotes, Phases
│   │   ├── BalanceConfig.luau           # [Wave 1: data-analyst] N=1..20 scaling & vitals math
│   │   ├── AssetManifest.luau           # [Wave 1: resource-scout] Zero-403 audio, palettes, presets
│   │   ├── LoreData.luau                # [Wave 1: resource-scout] 12 Thesis tapes, signs, 8 CCTVs
│   │   ├── MapLayout.luau               # [Wave 2: map-builder] 4-floor coordinates, rooms, waypoints
│   │   ├── Remotes.luau                 # [Wave 2: net-ui-dev] Typed RemoteEvent/Unreliable registry
│   │   └── RateLimiter.luau             # [Wave 2: net-ui-dev] Per-player token-bucket limiter
│   ├── Server/                          # -> game.ServerScriptService.Server
│   │   ├── init.server.luau             # [Wave 2: gameplay-dev] Deterministic server bootstrap
│   │   ├── Map/
│   │   │   ├── MapBuilder.luau          # [Wave 2: map-builder] Procedural >400-part 4-floor builder
│   │   │   └── MapControllers.luau      # [Wave 2: map-builder] Doors, shutters, lights, hiding spots
│   │   └── Services/
│   │       ├── RoundService.luau        # [Wave 2: gameplay-dev] 6-phase match state machine
│   │       ├── PlayerVitalsService.luau # [Wave 2: gameplay-dev] Health/Downed/Stamina/Sanity/Noise
│   │       ├── ObjectiveService.luau    # [Wave 2: gameplay-dev] Tapes, fuses, breakers, FM radio
│   │       ├── EntityAIService.luau     # [Wave 2: gameplay-dev] Sang Penguji & Manekin Penyiaran FSMs
│   │       ├── DirectorService.luau     # [Wave 2: gameplay-dev] Dynamic pacing, lighting & audio cues
│   │       └── CCTVService.luau         # [Wave 2: gameplay-dev] CAM-01..08 validation & ping broadcast
│   ├── Client/                          # -> game.StarterPlayer.StarterPlayerScripts.Client
│   │   ├── init.client.luau             # [Wave 2: net-ui-dev] Client bootstrap & controller lifecycle
│   │   └── Controllers/
│   │       ├── InputMovementController.luau   # Sprint/Crouch/Interact PC + Mobile touch bindings
│   │       ├── FlashlightController.luau      # Local spot beam + 10Hz UnreliableRemote aim sync
│   │       ├── HUDController.luau             # Vitals, phase prompts, lore reader, match summary
│   │       ├── CCTVOverlayController.luau     # 8-camera surveillance feed & ping UI
│   │       ├── AudioAtmosphereController.luau # Procedural rbxasset:// SoundEffect chains & Lighting
│   │       └── SpectatorController.luau       # Zero-dead-time post-bleedout Overwatch camera loop
│   ├── Workspace/                       # -> game.Workspace.FikomMap ($ignoreUnknownInstances: true)
│   └── Lighting/                        # -> game.Lighting (23:45 WIB horror defaults)
└── tests/                               # [qa-lead] Lune mock Roblox env, 20P sim & .rbxlx verifier
```

### DataModel Runtime & Static Serialization Tree
- `game.ReplicatedStorage.Shared`: Immutable `--!strict` ModuleScripts shared across server, client, and Lune headless tests.
- `game.ReplicatedStorage.Remotes`: Created/bound idempotently on server startup by `Remotes.luau` with 10 `RemoteEvent` instances and 1 `UnreliableRemoteEvent` (`FlashlightAimUnreliable`).
- `game.Workspace.FikomMap` (`src/Workspace/`): **Static + Runtime Parity Requirement** — Because `rojo build` serializes disk files directly into `.rbxl`/`.rbxlx` without executing server scripts, `src/Workspace/` MUST contain static Rojo `.model.json` or `.rbxmx` definitions for `Basement_B1`, `Floor1_LobbyTUAuditorium`, `Floor2_ClassesAndLabs`, and `Floor3_BroadcastingWing` (`>400` 3D `Part`s, `>=20` `SpawnLocation`s, and Indonesian `SurfaceGui` signage), while `MapBuilder.luau` ensures runtime tags/attributes and dynamic prop hooks are idempotently bound in both Roblox Server and `tests/mock_roblox.luau`.
- `game.Lighting` (`src/Lighting/`): Static Rojo `.model.json` / `.rbxmx` post-processing instances (`Atmosphere`, `ColorCorrectionEffect`, `BloomEffect`, `DepthOfFieldEffect`) paired with `default.project.json` base horror lighting properties (`ClockTime = 23.75`, `Brightness = 0.35`, `FogEnd = 150.0`, `GlobalShadows = true`).

---

## 2. Client-Server Authority Model

To prevent speedhacks, remote spoofing, instant-objective exploits, or infinite battery/stamina cheats in public 20-player lobbies, **all gameplay truth lives exclusively on the Server**:

```mermaid
sequenceDiagram
    participant C as Client (PC / Mobile)
    participant RL as Shared/RateLimiter (Server Gate)
    participant S as Authoritative Server Services
    participant M as MapControllers & Workspace

    C->>RL: MovementStateRequest("Sprint" | "Crouch" | "Walk")
    RL->>S: Validated intent (rate + enum check)
    S->>S: Update Stamina, WalkSpeed & CrowdNoiseHeat
    C->>RL: InteractRequest({ targetId, tag, action })
    RL->>S: Validated intent
    S->>S: Check Phase + Alive/NotDowned + Distance <= 12 studs
    S->>M: Mutate Door / Locker / Fuse / Tape / Radio state
    S-->>C: ObjectiveSync (event-driven delta to all 20 clients)
    loop Every 0.10s (10 Hz Tick)
        S-->>C: PlayerVitalsSync (batched compact snapshot for up to 20P)
    end
    C-->>RL: FlashlightAimUnreliable (10 Hz yaw/pitch)
    RL-->>C: Batched active flashlight aim angles (UnreliableRemoteEvent)
```

| Domain | Server Responsibility (Authoritative) | Client Responsibility (Predictive / Presentation) |
| :--- | :--- | :--- |
| **Round Lifecycle** | Owns phase clock, scaling (`BalanceConfig.getMatchScaling`), win/loss check, teleport & extraction detection. | Renders phase banners (`LoreData.PhasePrompts`), countdown timer, and `PostMatchSummary` screen. |
| **Player Vitals** | Integrates Stamina, Sanity, Battery, Bleed-out (`45s`), Revive channel (`3.5s`), and `CrowdNoiseHeat`. Sets `Humanoid.WalkSpeed`. | Renders smooth HUD bars, low-sanity distortion, directional heartbeat vignette, and bleed-out radial gauge. |
| **Objectives & Hiding** | Spawns/validates 12 `FikomThesisTape`s, fuse inventory, breaker states, F3 Radio holdout timer, and single-occupant locker/desk locks. | Displays `ProximityPrompt` / mobile context action buttons and plays local interaction feedback sounds. |
| **Entities (AI)** | Steps **Sang Penguji Malam** waypoint/noise FSM and **Manekin Penyiaran** observer-frustum ray/cone checks. | Plays 3D spatialized procedural `SoundEffect` layers, bell tolls, and stinger cues (`DirectorCue`). |
| **Flashlights & CCTV** | Validates battery > 0, tracks on/off boolean, validates `CCTVPingRequest` cooldown & camera ID (`CAM-01`..`CAM-08`). | Smoothly interpolates remote players' `SpotLight` orientations from `FlashlightAimUnreliable` and renders CCTV HUD overlay. |

---

## 3. 10Hz Batched Networking & `< 28 KB/s` Egress Budget

Roblox enforces a ~`50 KB/s` per-client soft throughput ceiling before reliable replication queues begin adding latency spikes. In a 20-player co-op game (`O(N²)` broadcast risk), firing individual per-player remotes at `60 Hz` would consume `>95 KB/s` per client. We enforce a strict **`10 Hz` (`BalanceConfig.NETWORK_HZ = 10`) batched replication protocol** targeting **`< 28 KB/s` total server egress per client at `N = 20`**:

### Per-Client Server Egress Breakdown at `N = 20` Players (Verified via `analytics/simulate_20p_fikom.py`)

| Stream / Remote | Transport | Rate | Payload Structure (20P) | Avg Egress | P95 Zerg Spike |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Roblox Humanoid Physics** | Engine Native | Engine Adaptive | 20 character transforms (interior room occlusion/throttling) | `12.73 KB/s` | `18.60 KB/s` |
| **`PlayerVitalsSync`** | `RemoteEvent` (Batched) | `10 Hz` (`0.1s`) | Single table of 20 quantized player records (`userId`, uint8 `hp/stam/san/bat/noise`, enum `status/move`, `bleedout`) | `2.05 KB/s` | `2.65 KB/s` |
| **`FlashlightAimUnreliable`** | `UnreliableRemoteEvent` | `10 Hz` (`0.1s`) | Batched `[userId, pitchDeg, yawDeg]` only for active flashlights within relevant range | `0.88 KB/s` | `1.52 KB/s` |
| **`ObjectiveSync` & `RoundStateSync`** | `RemoteEvent` (Delta) | Event-driven (`~0.5–1 Hz` peak) | Phase transitions, tape pickup, fuse/breaker change, radio progress integer tick | `0.21 KB/s` | `0.75 KB/s` |
| **`DirectorCue` & `CCTVPing`** | `RemoteEvent` | Event-driven (`~0.3 Hz` avg) | Lighting preset key, procedural audio recipe ID, or `{ cameraId, room, worldPosition }` ping | `0.16 KB/s` | `0.70 KB/s` |
| **TOTAL SERVER EGRESS / CLIENT** | — | — | **86.8% reduction vs naive 60Hz (`121.16 KB/s`)** | **`16.03 KB/s`** | **`24.22 KB/s` (`< 28 KB/s`)** |

### Key Bandwidth Engineering Rules
1. **Never fire per-player vitals in a `60 Hz` `Heartbeat` loop:** `PlayerVitalsService` accumulates `dt` and flushes one consolidated `PlayerVitalsSync` snapshot every `0.10s` (`1 / Constants.NETWORK_HZ`).
2. **Quantize numeric telemetry:** Percentages (`health`, `stamina`, `sanity`, `battery`, `noise`) are rounded to integers (`0..100`) before serialization rather than full-precision floats.
3. **Unreliable transport for ephemeral aim vectors:** Dropped `FlashlightAimUnreliable` packets never stall reliable `InteractRequest` or `ObjectiveSync` delivery.
4. **Event-driven objective & lighting sync:** `ObjectiveSync`, `RoundStateSync`, and `DirectorCue` fire only on state transitions (or 1Hz integer ticks during active F3 Radio holdout), never on idle frames.

---

## 4. Wave 1 / Wave 2 / Wave 3 Module Dependency Graph

To maximize parallel development velocity with zero merge conflicts, modules follow a strict acyclic dependency hierarchy:

```mermaid
flowchart TD
    subgraph W1["Wave 1: Locked Contracts, Balancing, Assets & Toolchain"]
        T["src/Shared/Types.luau (pm)"]
        C["src/Shared/Constants.luau (pm)"]
        BC["src/Shared/BalanceConfig.luau (data-analyst)"]
        AM["src/Shared/AssetManifest.luau (resource-scout)"]
        LD["src/Shared/LoreData.luau (resource-scout)"]
        DO["default.project.json + CI Toolchain (devops)"]
        MR["tests/mock_roblox.luau (qa-lead)"]
        C --> T
        BC --> T
        AM --> C
        LD --> C
    end

    subgraph W2["Wave 2: Parallel Builders (Disjoint File Ownership)"]
        subgraph MB["map-builder"]
            ML["src/Shared/MapLayout.luau"]
            MBld["src/Server/Map/MapBuilder.luau"]
            MCtl["src/Server/Map/MapControllers.luau"]
        end
        subgraph NU["net-ui-dev"]
            RM["src/Shared/Remotes.luau"]
            RL["src/Shared/RateLimiter.luau"]
            CL["src/Client/init.client.luau + Controllers/*"]
        end
        subgraph GD["gameplay-dev"]
            SV["src/Server/init.server.luau + Services/*"]
        end
    end

    subgraph W3["Wave 3: QA Verification & Binary Artifact Gate"]
        RA["tests/run_all.luau (Lune 20P Headless Sim)"]
        VR["tests/verify_rbxlx.py (>400 Parts / 20 Spawns / Lighting)"]
        RB["build/FikomHorror20P.rbxl & .rbxlx"]
    end

    C & T & AM & LD --> ML --> MBld --> MCtl
    C & T & BC --> RM & RL
    RM & RL & AM & LD & BC --> CL
    C & T & BC & LD & AM & ML & MCtl & RM & RL --> SV
    DO & MBld & CL & SV & MR --> RA & RB --> VR
```

---

## 5. Security, Anti-Exploit Boundaries & Rate Limiting

Every Client -> Server remote passes through a three-stage defensive pipeline before mutating game state:

1. **Stage 1 — Per-Player Token-Bucket Rate Limiting (`src/Shared/RateLimiter.luau`):**
   - `InteractRequest`: max `5 req/sec` burst (`refill = 3/s`)
   - `ToggleFlashlight`: max `4 req/sec` burst (`refill = 2/s`)
   - `MovementStateRequest`: max `8 req/sec` burst (`refill = 5/s`)
   - `ReviveRequest`: max `4 req/sec` burst (`refill = 2/s`)
   - `CCTVPingRequest`: hard cooldown (`BalanceConfig.CCTV_PING_COOLDOWN_SEC`) + burst gate (`2 req/sec`)
   - `FlashlightAimUnreliable`: max `15 pkt/sec` (excess silently dropped without warning log spam)
2. **Stage 2 — Strict Runtime Schema & Finite Number Validation:**
   - Rejects `nil`, wrong `typeof(...)`, `NaN` (`x ~= x`), `math.huge`, unknown `Constants.Tags`, unknown `Constants.MovementStates`, or invalid `CAM-01`..`CAM-08` IDs.
   - Clamps pitch (`[-80°, 80°]`) and yaw (`[-180°, 180°]`) on `FlashlightAimUnreliable`.
3. **Stage 3 — Spatial, Phase & State Authority Checks:**
   - **Distance Check:** `InteractRequest` and `ReviveRequest` verify server-side `(playerRoot.Position - targetPosition).Magnitude <= Constants.MAX_INTERACT_DISTANCE` (`12.0` studs including latency margin).
   - **Player Status Gate:** `Downed`, `Dead`, `Escaped`, or `Spectating` players cannot pick up items, flip breakers, toggle flashlights, or revive others. `Hidden` players cannot sprint or interact with external objectives until exiting their `FikomLocker` / `FikomUnderDesk`.
   - **Hiding Occupancy Mutex:** Each `FikomLocker` / `FikomUnderDesk` instance stores a single `OccupantUserId` attribute on the server so 20 players cannot stack inside one locker.
   - **Phase Progression Gate:** `FikomRadioConsole` rejects activation outside `Phase2_PowerAndBroadcast` (or before required fuses & breakers are restored); `FikomExitShutter` extraction triggers only during `Phase3_BlackoutEscape`.

---

## 6. Offline Verification & Build Pipeline (`scripts/ci_verify.sh`)

All commits merged to `main` by `qa-lead` pass six deterministic offline verification steps using `/home/ichwal/.local/bin/`:

1. **Formatting:** `stylua --check src tests` (`StyLua 2.7.0`)
2. **Static Linting:** `selene src` (`Selene 0.33.0` against offline `roblox.yml`)
3. **Sourcemap & Type Analysis:** `rojo sourcemap default.project.json -o sourcemap.json` + `luau-analyze --mode=strict --formatter=plain` (`Luau 0.751`)
4. **Headless 20-Player Simulation:** `lune run tests/run_all.luau` (`Lune 0.11.2` driving unmodified `src/` modules inside `tests/mock_roblox.luau` from `LobbyWaiting` -> `PostMatchSummary` with 20 simulated players)
5. **Place Binary & XML Compilation:** `rojo build default.project.json -o build/FikomHorror20P.rbxl` and `build/FikomHorror20P.rbxlx` (`Rojo 7.8.1`)
6. **Artifact Structural Audit:** `python3 tests/verify_rbxlx.py` (verifies `>400` 3D `Part`s across all 4 `FloorFolders`, 20 `SpawnLocation`s, Indonesian `SurfaceGui` signage, `Lighting` horror properties, and complete Server/Client/Shared script injection).
