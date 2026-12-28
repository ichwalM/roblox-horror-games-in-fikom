# Shared Contracts Specification: MALAM DI GEDUNG FIKOM (20P)

> **Status:** LOCKED FOR WAVE 1, WAVE 2 & WAVE 3  
> **Canonical Sources:** `src/Shared/Constants.luau` • `src/Shared/Types.luau` • `src/Shared/BalanceConfig.luau` • `src/Shared/AssetManifest.luau` • `src/Shared/LoreData.luau`  
> **Contract Owner:** Product Manager & Chief Architect (`pm`), aligned in **Meeting 1** (`#9`–`#13+`)

Every Wave 2 builder (`map-builder`, `gameplay-dev`, `net-ui-dev`) and QA test harness (`qa-lead`: `tests/mock_roblox.luau`, `tests/run_all.luau`, `tests/verify_rbxlx.py`) MUST code strictly against the identifiers, attributes, payloads, and module signatures documented here.

---

## 1. Core Constants (`src/Shared/Constants.luau`)

### 1.1 Lobby, Tick & Spatial Budgets
| Constant | Value | Purpose |
| :--- | :--- | :--- |
| `Constants.MAX_PLAYERS` | `20` | Maximum concurrent players per server instance |
| `Constants.MIN_PLAYERS_TO_START` | `1` | Minimum players required to transition out of `LobbyWaiting` |
| `Constants.NETWORK_HZ` | `10` | Authoritative batch replication rate (`0.10s` tick, matches `BalanceConfig.NETWORK_HZ`) |
| `Constants.MAX_EGRESS_KBPS_PER_CLIENT` | `28` | Hard server-to-client bandwidth ceiling (`KB/s`) at 20 concurrent players |
| `Constants.MAX_INTERACT_DISTANCE` | `12.0` | Server-enforced max stud distance for `InteractRequest` |
| `Constants.MAX_REVIVE_DISTANCE` | `10.0` | Server-enforced max stud distance for `ReviveRequest` |
| `Constants.CROWD_NOISE_RADIUS_STUDS` | `24.0` | Clustering radius for `CrowdNoiseHeat` & `SquadSanityAura` (`BalanceConfig.NOISE_RADIUS_STUDS`) |
| `Constants.ZERG_PENALTY_PLAYER_THRESHOLD` | `5` | Cluster size above which quadratic anti-zerg noise penalty activates |
| `Constants.SPEED_WALK` / `SPRINT` / `CROUCH` / `DOWNED_CRAWL` | `12.0` / `21.0` / `7.0` / `4.0` | Authoritative `Humanoid.WalkSpeed` values |
| `Constants.REMOTES_FOLDER_NAME` | `"Remotes"` | Child `Folder` under `game.ReplicatedStorage` holding all 11 remotes |
| `Constants.MAP_ROOT_NAME` | `"FikomMap"` | Root `Folder` under `game.Workspace` (`Workspace.FikomMap`) |

### 1.2 Floors & Floor Folders (`Constants.Floors`, `Constants.FloorFolders`)
| `FloorId` (`Constants.Floors`) | `FloorFolderName` (`Constants.FloorFolders`) | Canonical `Constants.RoomsByFloor[floorId]` (21 Total Rooms) |
| :--- | :--- | :--- |
| `"B1"` | `"Basement_B1"` | `B1_Archive`, `B1_Darkroom`, `B1_Electrical`, `B1_CanteenMusholla`, `B1_ParkingShutter` |
| `"F1"` | `"Floor1_LobbyTUAuditorium"` | `F1_MainLobby`, `F1_TataUsaha`, `F1_Auditorium`, `F1_SecurityCCTV`, `F1_Corridor`, `F1_Restroom` |
| `"F2"` | `"Floor2_ClassesAndLabs"` | `F2_Classroom201`, `F2_Classroom202`, `F2_Classroom203`, `F2_MultimediaLab`, `F2_ThesisDefenseRoom`, `F2_VoidBalcony` |
| `"F3"` | `"Floor3_BroadcastingWing"` | `F3_TVGreenScreenStudio`, `F3_MasterControlRoom`, `F3_FikomFMRadio`, `F3_EmergencyStair` |

- Flat dictionary lookup: `Constants.Rooms.<RoomId> == "<RoomId>"` (e.g., `Constants.Rooms.F3_FikomFMRadio == "F3_FikomFMRadio"`).
- Reverse floor lookup: `Constants.RoomToFloor[roomId]` -> `"B1" | "F1" | "F2" | "F3"`.

### 1.3 Round Phases (`Constants.RoundPhases`)
1. `"LobbyWaiting"`
2. `"LockdownIntro"`
3. `"Phase1_Investigation"`
4. `"Phase2_PowerAndBroadcast"`
5. `"Phase3_BlackoutEscape"`
6. `"PostMatchSummary"`

---

## 2. `CollectionService` Tags & Required Instance Attributes (`Constants.Tags`)

Every interactive or structural gameplay object inside `Workspace.FikomMap` MUST carry its canonical `CollectionService` tag and the attributes below so `MapControllers`, `ObjectiveService`, `EntityAIService`, and `tests/run_all.luau` resolve objects without fragile hardcoded paths:

| `Constants.Tags` Key | Instance Type(s) | Required Attributes (`GetAttribute`) | Valid `InteractActions` |
| :--- | :--- | :--- | :--- |
| `FikomDoor` | `BasePart` or `Model` | `Id: string`, `Floor: FloorId`, `Room: RoomId`, `IsOpen: boolean`, `Locked: boolean` | `"ToggleDoor"` |
| `FikomLocker` | `Model` or `BasePart` | `Id: string`, `Floor: FloorId`, `Room: RoomId`, `OccupantUserId: number?` (`0` or `nil` when empty) | `"EnterHide"`, `"ExitHide"` |
| `FikomUnderDesk` | `Model` or `BasePart` | `Id: string`, `Floor: FloorId`, `Room: RoomId`, `OccupantUserId: number?` (`0` or `nil` when empty) | `"EnterHide"`, `"ExitHide"` |
| `FikomBreaker` | `Model` or `BasePart` | `Id: string`, `Floor: FloorId`, `Room: RoomId`, `IsOn: boolean` | `"FlipBreaker"` |
| `FikomFuseSocket` | `Model` or `BasePart` | `Id: string`, `Floor: FloorId`, `Room: RoomId`, `HasFuse: boolean` | `"InsertFuse"` |
| `FikomFuseItem` | `BasePart` or `Model` | `Id: string`, `Floor: FloorId`, `Room: RoomId`, `PickedUp: boolean` | `"PickupFuse"` |
| `FikomThesisTape` | `BasePart` or `Model` | `Id: string` (matches `LoreData` tape `id`), `Floor: FloorId`, `Room: RoomId`, `Collected: boolean` | `"CollectTape"` |
| `FikomRadioConsole` | `Model` or `BasePart` | `Id: string`, `Floor: "F3"`, `Room: "F3_FikomFMRadio"`, `Active: boolean`, `ProgressSec: number` | `"OperateRadio"` |
| `FikomCCTV` | `BasePart` or `Model` | `CameraId: string` (`"CAM-01"`..`"CAM-08"`, or `"TERMINAL"` at `F1_SecurityCCTV`), `Floor: FloorId`, `Room: RoomId` | `"AccessCCTV"` |
| `FikomExitShutter` | `Model` or `BasePart` | `Id: string`, `Floor: "B1"`, `Room: "B1_ParkingShutter"`, `IsOpen: boolean` | `"TriggerExit"` |
| `FikomSpawn` | `SpawnLocation` (`20` total) | `SpawnIndex: number` (`1..20`), `Floor: "F1"`, `Room: "F1_MainLobby"` | *(Passive spawn)* |
| `FikomWaypoint` | `BasePart` (anchored, non-collidable) | `WaypointId: string`, `Floor: FloorId`, `Room: RoomId`, `Neighbors: string` (comma-separated IDs) | *(AI Navigation)* |
| `FikomSafeZone` | `BasePart` (zone volume) | `ZoneType: "Lobby" \| "Extraction"`, `Floor: FloorId`, `Room: RoomId` | *(Zone trigger)* |
| `FikomLightFixture` | `BasePart` or `Model` (with `Light` child) | `Floor: FloorId`, `Room: RoomId`, `Powered: boolean` | *(Controlled by `MapControllers`)* |

> [!IMPORTANT]
> **Static Rojo Build Requirement (`rojo build` & `tests/verify_rbxlx.py`):**
> Because `rojo build default.project.json -o build/FikomHorror20P.rbxlx` serializes static disk files without executing runtime scripts, **`map-builder` MUST commit static Rojo `.model.json` or `.rbxmx` geometry inside `src/Workspace/`** (all 4 `FloorFolders`, `>400` 3D `Part`s across all 4 floors, `>=20` `SpawnLocation`s, and Indonesian `SurfaceGui` `TextLabel` signs) **and static post-processing effects inside `src/Lighting/`** (`Atmosphere`, `ColorCorrectionEffect`, `BloomEffect`, `DepthOfFieldEffect`). `MapBuilder.build(workspaceRoot)` must detect already-present static geometry idempotently (or construct/tag missing dynamic attributes/waypoints cleanly) so both `rojo build` + `verify_rbxlx.py` and `lune run tests/run_all.luau` see the exact same 4-floor world!

---

## 3. Networking & Remote Payload Schemas (`Constants.Remotes` & `Types.luau`)

All 11 remotes reside under `game.ReplicatedStorage.Remotes`:
- **10 `RemoteEvent` instances:** `RoundStateSync`, `PlayerVitalsSync`, `ObjectiveSync`, `InteractRequest`, `ToggleFlashlight`, `MovementStateRequest`, `ReviveRequest`, `CCTVPingRequest`, `DirectorCue`, `MatchSummarySync`
- **1 `UnreliableRemoteEvent` instance:** `FlashlightAimUnreliable`

| Remote Name | Direction | Rate / Cadence | Payload Schema (`Types.luau`) |
| :--- | :--- | :--- | :--- |
| `RoundStateSync` | `S -> All C` | Phase transitions + 1Hz clock sync | `RoundStatePayload`: `{ phase: RoundPhase, phaseTimeRemaining: number, elapsedMatchSec: number, activePlayerCount: number, aliveCount: number, escapedCount: number, promptTitle: string?, promptSubtitle: string? }` |
| `PlayerVitalsSync` | `S -> All C` | **`10 Hz` batched** (`0.10s`) | `PlayerVitalsBatchPayload`: `{ serverTime: number, players: { PlayerVitalRecord } }` where each `PlayerVitalRecord` has `{ userId, name, status, movement, floor, room, health, stamina, sanity, battery, crowdNoise, flashlightOn, bleedoutRemaining, carryingFuse, tapesCollected }` |
| `ObjectiveSync` | `S -> All C` | Event-driven delta/snapshot | `ObjectiveSyncPayload`: `{ phase, tapesCollected, tapesRequired, collectedTapeIds, fusesInserted, fusesRequired, breakersFlipped, breakersRequired, powerRestored, radioProgressSec, radioRequiredSec, radioBroadcastComplete, exitShutterOpen, escapedUserIds }` |
| `InteractRequest` | `C -> S` | Player input (`RateLimiter`: 5 burst / 3/s) | `InteractRequestPayload`: `{ targetId: string, tag: FikomTag, action: InteractAction, targetInstance: Instance? }` |
| `ToggleFlashlight` | `C -> S` | Player input (`RateLimiter`: 4 burst / 2/s) | `ToggleFlashlightPayload`: `{ enabled: boolean? }` (`nil` toggles current state) |
| `MovementStateRequest` | `C -> S` | Player input (`RateLimiter`: 8 burst / 5/s) | `MovementStateRequestPayload`: `{ state: MovementState }` (`"Walk" \| "Sprint" \| "Crouch"`) |
| `ReviveRequest` | `C -> S` | Hold start/stop (`RateLimiter`: 4 burst / 2/s) | `ReviveRequestPayload`: `{ targetUserId: number, active: boolean }` |
| `CCTVPingRequest` | `C -> S` | Cooldown `6s` (`BalanceConfig.CCTV_PING_COOLDOWN_SEC`) | `CCTVPingRequestPayload`: `{ cameraId: string, alertKind: ("Entity" \| "Objective" \| "Hazard")? }` |
| `DirectorCue` | `S -> C / All C` | Event-driven atmospheric/alert cue | `DirectorCuePayload`: `{ cueType: DirectorCueType, preset: LightingPresetName?, soundKey: string?, room: RoomId?, floor: FloorId?, worldPosition: Vector3?, cameraId: string?, loreId: string?, message: string?, intensity: number?, durationSec: number? }` |
| `MatchSummarySync` | `S -> All C` | End of round (`PostMatchSummary`) | `MatchSummaryPayload`: `{ victory: boolean, outcomeReason: string, durationSec: number, totalPlayers: number, escapedCount: number, tapesCollected: number, tapesRequired: number, unlockedTapeIds: { string }, playerStats: { PlayerMatchStat } }` |
| `FlashlightAimUnreliable` | `C -> S` & `S -> All C` | **`10 Hz` `UnreliableRemoteEvent`** | **C->S:** `ClientFlashlightAimPayload` `{ pitchDeg: number, yawDeg: number }`<br>**S->C:** `ServerFlashlightAimBatchPayload` `{ entries: { { userId: number, pitchDeg: number, yawDeg: number } } }` |

---

## 4. Cross-Module Luau API Signatures

### 4.1 Wave 1 Shared Modules (`ReplicatedStorage.Shared`)

#### `BalanceConfig.luau` (`data-analyst` — Confirmed `#12`, `#13`)
```luau
BalanceConfig.NETWORK_HZ: number -- 10
BalanceConfig.MAX_EGRESS_KBPS_PER_CLIENT: number -- 28
BalanceConfig.BREAKERS_REQUIRED: number -- 3
BalanceConfig.MAX_STAMINA: number -- 100
BalanceConfig.STAMINA_DRAIN_PER_SEC: number -- 18
BalanceConfig.STAMINA_REGEN_PER_SEC: number -- 11.5
BalanceConfig.FLASHLIGHT_BATTERY_SEC: number -- 180
BalanceConfig.MAX_SANITY: number -- 100
BalanceConfig.DOWNED_BLEEDOUT_SEC: number -- 45
BalanceConfig.REVIVE_DURATION_SEC: number -- 3.5
BalanceConfig.CCTV_PING_COOLDOWN_SEC: number -- 6
BalanceConfig.NOISE_ZERG_THRESHOLD: number -- 5
BalanceConfig.NOISE_RADIUS_STUDS: number -- 24
BalanceConfig.PLAYER_WALK_SPEED: number -- 12
BalanceConfig.PLAYER_CROUCH_SPEED: number -- 7
BalanceConfig.PLAYER_SPRINT_SPEED: number -- 21

function BalanceConfig.getMatchScaling(playerCount: number): Types.MatchScaling
function BalanceConfig.calculateCrowdNoise(nearbyPlayers: number, sprintingCount: number): number -- [0, 100]
function BalanceConfig.getNoiseBand(heat: number): Types.NoiseBand -- "Quiet" | "Elevated" | "Loud" | "ZergBeacon"
function BalanceConfig.calculateSanityDelta(
	inDarkness: boolean,
	nearbySquadCount: number,
	isDowned: boolean,
	isEntityNear: boolean
): number
```

#### `AssetManifest.luau` (`resource-scout` — Confirmed `#14`)
- **100% Zero-403 Guarantee:** 24 `rbxasset://sounds/...` recipes with `CoreBuiltin`/`LegacyBuiltin` tier tags, `CoreBuiltin` `fallbackSoundId` (e.g. `ouch.ogg`), and procedural DSP chains (`PitchShift`, `Reverb`, `Distortion`, `Equalizer`, `Tremolo`, `Echo`); `OptionalMarketplaceSlots` default to `nil`.
```luau
AssetManifest.Sounds: { [string]: any } -- 24 zero-403 procedural audio recipes
AssetManifest.Palettes: { [Types.FloorId]: any } -- B1, F1, F2, F3 architectural material/color swatches
AssetManifest.RoomAccents: { [Types.RoomId]: any } -- Per-room accent overrides (incl. B1_Darkroom #8B0000, F3 #00B140)
AssetManifest.LightingPresets: { [Types.LightingPresetName]: any } -- { lighting, atmosphere, colorCorrection, bloom, depthOfField }
AssetManifest.UITheme: { [string]: any }
AssetManifest.BuiltinSoundPaths: { [string]: string }
AssetManifest.OptionalMarketplaceSlots: { [string]: string? }
AssetManifest.ColorSwatches: { [string]: Color3 }

function AssetManifest.getSound(id: string)
function AssetManifest.getPalette(floorId: Types.FloorId)
function AssetManifest.getLightingPreset(presetId: Types.LightingPresetName)
function AssetManifest.getRoomAccent(roomId: Types.RoomId)
function AssetManifest.listSoundIds(): { string }
```

#### `LoreData.luau` (`resource-scout` — Confirmed `#14`)
```luau
LoreData.ThesisTapes: { Types.ThesisTapeLore } -- 12 entries (3 per floor across B1..F3)
LoreData.RoomSigns: { [Types.RoomId]: any } -- All 21 Constants.Rooms IDs
LoreData.MadingPosts: { any } -- 8 campus bulletin board notices
LoreData.CCTVCameras: { Types.CCTVCameraSpec } -- CAM-01 // GUDANG ARSIP B1 .. CAM-08 // STUDIO FIKOM FM
LoreData.EntityDossiers: { [Types.EntityType]: any } -- SangPengujiMalam & ManekinPenyiaran
LoreData.PhasePrompts: { [Types.RoundPhase]: any } -- All 6 RoundPhases
LoreData.SurvivalTips: { string } -- 10 Indonesian tactical tips
LoreData.BroadcastDialogue: { any } -- 6 PA & FIKOM FM emergency cues

function LoreData.getTapeById(id: string): Types.ThesisTapeLore?
function LoreData.getTapesByFloor(floorId: Types.FloorId): { Types.ThesisTapeLore }
function LoreData.getSignage(roomId: Types.RoomId)
function LoreData.getCameraById(cameraId: string): Types.CCTVCameraSpec?
function LoreData.getEntityDossier(entityId: Types.EntityType)
function LoreData.getPhasePrompt(phase: Types.RoundPhase)
```

---

### 4.2 Wave 2 Modules (Locked Interfaces for Parallel Builders)

#### `src/Shared/MapLayout.luau` & `src/Server/Map/{MapBuilder,MapControllers}.luau` (`map-builder`)
```luau
-- MapLayout.luau
MapLayout.Rooms: { [Types.RoomId]: Types.RoomSpec }
MapLayout.Waypoints: { [string]: Types.WaypointNode }
MapLayout.SpawnPositions: { Vector3 } -- 20 F1_MainLobby spawn positions
function MapLayout.getRoomAtPosition(position: Vector3): (Types.FloorId, Types.RoomId?)
function MapLayout.getFloorWaypoints(floor: Types.FloorId): { Types.WaypointNode }

-- MapBuilder.luau
function MapBuilder.build(parent: Instance?): Folder -- Ensures Workspace.FikomMap has all 4 FloorFolders, >400 Parts, 20 Spawns, tags & attributes
function MapBuilder.resetForNewRound(mapRoot: Folder)

-- MapControllers.luau
function MapControllers.init(mapRoot: Folder)
function MapControllers.toggleDoor(doorId: string, forceState: boolean?): boolean
function MapControllers.tryEnterHidingSpot(spotId: string, userId: number): (boolean, Vector3?)
function MapControllers.exitHidingSpot(spotId: string, userId: number): (boolean, Vector3?)
function MapControllers.setFloorPower(floor: Types.FloorId, powered: boolean)
function MapControllers.setBuildingBlackout(blackout: boolean)
function MapControllers.setExitShutterOpen(isOpen: boolean)
```

#### `src/Shared/Remotes.luau` & `src/Shared/RateLimiter.luau` (`net-ui-dev`)
```luau
-- Remotes.luau
function Remotes.initServer(): Folder -- Creates ReplicatedStorage.Remotes (10 RemoteEvents + 1 UnreliableRemoteEvent)
function Remotes.getEvent(name: Types.RemoteName): RemoteEvent
function Remotes.getUnreliableEvent(name: Types.RemoteName): UnreliableRemoteEvent

-- RateLimiter.luau
function RateLimiter.new(capacity: number, refillPerSec: number, minIntervalSec: number?)
function limiter:allow(userId: number, nowSec: number?): boolean
function limiter:resetPlayer(userId: number)
function limiter:clearAll()
```

#### `src/Server/Services/*.luau` (`gameplay-dev`)
- **`RoundService`**: `init(deps)`, `startMatchIfReady()`, `step(dt: number)`, `getState(): Types.RoundStatePayload`, `forcePhaseForTest(phase: Types.RoundPhase)`
- **`PlayerVitalsService`**: `init(deps)`, `registerPlayer(player: Player)`, `unregisterPlayer(player: Player)`, `setMovementState(player: Player, state: Types.MovementState): boolean`, `toggleFlashlight(player: Player, enabled: boolean?): boolean`, `downPlayer(player: Player, source: Types.EntityType)`, `handleReviveRequest(medic: Player, targetUserId: number, active: boolean): boolean`, `markEscaped(player: Player)`, `step(dt: number)` (flushes `PlayerVitalsSync` every `0.10s`), `getPlayerRecord(userId: number): Types.PlayerVitalRecord?`
- **`ObjectiveService`**: `init(deps)`, `configureForLobby(scaling: Types.MatchScaling)`, `handleInteract(player: Player, payload: Types.InteractRequestPayload): (boolean, string?)`, `step(dt: number)`, `getSnapshot(): Types.ObjectiveSyncPayload`
- **`EntityAIService`**: `init(deps)`, `spawnForRound(scaling: Types.MatchScaling)`, `notifyNoiseSpike(position: Vector3, floor: Types.FloorId, heat: number)`, `step(dt: number)`, `getSnapshots(): { Types.EntityRuntimeSnapshot }`
- **`CCTVService`**: `init(deps)`, `handlePing(player: Player, payload: Types.CCTVPingRequestPayload): (boolean, string?)`
- **`DirectorService`**: `init(deps)`, `applyLightingPreset(preset: Types.LightingPresetName)`, `broadcastCue(payload: Types.DirectorCuePayload)`, `sendCueToPlayer(player: Player, payload: Types.DirectorCuePayload)`
