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

### 1.2 Floors & Floor Folders (`Constants.Floors`, `Constants.FloorFolders` — `v1.2.0-F1` FIKOM UMI Makassar)
| `FloorId` (`Constants.Floors`) | `FloorFolderName` (`Constants.FloorFolders`) | Status (`ACTIVE_FLOORS`) | Canonical Rooms (`Constants.RoomsByFloor[floorId]`) |
| :--- | :--- | :---: | :--- |
| `"F1"` | `"Floor1_DekanatWS"` | **Active (`v1.2.0-F1`)** | **29 Rooms** (`F1_OS_West`, `F1_OS_Front`, `F1_GZ_West`, `F1_GZ_East`, `F1_DS_Dean`, `F1_TL_Dean`, `F1_SS_Shop`, `F1_VD1_Office`, `F1_VD3_Office`, `F1_DeanCorridor`, `F1_MR_Meeting`, `F1_AR_ArchiveMid`, `F1_VD2_Office`, `F1_AR_Admin`, `F1_WS_WorkingSpace`, `F1_KT_Kitchen`, `F1_WH_North`, `F1_TL_Mid`, `F1_VD4_Office`, `F1_GR_Guest`, `F1_ProdiTI`, `F1_ProdiSI`, `F1_AR_ArchiveEast`, `F1_ER1_Logistics`, `F1_ER2_Archive`, `F1_EL_StudentExec`, `F1_PR_Musholla`, `F1_ST_StairsSouth`, `F1_LR_Lecturer`) |
| `"F2"` | `"Floor2_ICLabs"` | Hook Ready (`v1.2.1`) | `{}` *(Reserved for IC-Labs Lantai 2)* |
| `"F3"` | `"Floor3_AulaKelasLibrary"` | Hook Ready (`v1.2.2`) | `{}` *(Reserved for Aula, Kelas & Perpustakaan)* |
| `"F4"` | `"Floor4_Classrooms"` | Hook Ready (`v1.2.3`) | `{}` *(Reserved for Ruang Kelas Lantai 4)* |

- Flat dictionary lookup: `Constants.Rooms.<RoomId> == "<RoomId>"` (e.g., `Constants.Rooms.F1_WS_WorkingSpace == "F1_WS_WorkingSpace"`).
- Reverse floor lookup: `Constants.RoomToFloor[roomId]` -> `"F1" | "F2" | "F3" | "F4"`.
- Canonical `Constants.RoomOrder` (`1..29 <= 31`) preserves `VitalsCodec`'s 5-bit `roomIndex` (`0 = nil`, `1..29`) with **zero byte overhead** (`406 B/tick` = **`3.98 KB/s @ 10Hz`**).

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

All 12 remotes (`v1.1.0`) reside under `game.ReplicatedStorage.Remotes`:
- **11 `RemoteEvent` instances:** `RoundStateSync`, `PlayerVitalsSync`, `ObjectiveSync`, `InteractRequest`, `ToggleFlashlight`, `MovementStateRequest`, `ReviveRequest`, `CCTVPingRequest`, `DirectorCue`, `MatchSummarySync`, `ProfileSync`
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

---

## 5. `v1.1.0` Production Polish Sprint Contracts (Locked in Meeting 4, `#46`–`#48`)

### 5.1 Live-Studio `P0` / `P1` / `P2` Fix Matrix
| ID | Sev | Owner | Contract Requirement |
| :--- | :-: | :--- | :--- |
| `P0-1` | P0 | `gameplay-dev` + `net-ui-dev` | `ObjectiveService.handleInteract` resolves `pState.hidingSpotId` authoritatively on `ExitHide` (allows empty `targetId` and both `FikomLocker`/`FikomUnderDesk`). Client caches `activeHidingSpotId` / `activeHidingTag`. |
| `P0-2` | P0 | `gameplay-dev` + `net-ui-dev` | `PlayerStateService` mirrors `Constants.PlayerAttributes` (`Status`, `HidingSpotId`, `HidingTag`, `ReviveProgress`, `ReviveTargetUserId`, `VoiceNoise`) onto `Player` attributes + `PlayerVitalRecord`. Client animates `0 -> 1` revive ring, sends `{ active = false }` on cancel/release, and clears ring on completion. |
| `P0-3` | P0 | `gameplay-dev` | Procedural 3D multi-part rigs (`src/Server/Services/EntityRigBuilder.luau`) parented under `Workspace.FikomEntities` (`Constants.ENTITIES_ROOT_NAME`) for *Sang Penguji Malam* & *Manekin Penyiaran*, keyframe-animated in `EntityAIService.step(dt)` and excluded via `RaycastParams.FilterDescendantsInstances` from `ManekinPenyiaran` LOS raycasts. |
| `P0-4` | P0 | `map-builder` + `gameplay-dev` + `net-ui-dev` | `PropBinder.luau` attaches Indonesian `ProximityPrompt`s (`MaxActivationDistance <= 10`, `RequiresLineOfSight = false` for lockers/desks/tapes/fuses). Server wires `ProximityPrompt.Triggered` -> interact handler, hides collected tapes/fuses (`Transparency = 1`, `prompt.Enabled = false`, restored on round reset), and allows continuous/toggle `FikomRadioConsole` progression without spamming `E`. |
| `P1-5` | P1 | `gameplay-dev` | `PlayerStateService.enterHiding` sets `HumanoidRootPart.Anchored = true` (preventing solid locker physics ejection) and restores `Anchored = false` on `exitHiding`, `downPlayer`, `markDeadOrSpectating`, `resetAllForNewRound`, and `PlayerRemoving`. |
| `P1-6` | P1 | `map-builder` + `net-ui-dev` | `LightingBlackoutController` applies `preset.depthOfField` and both `LightingBlackoutController` + `HorrorAtmosphereController` resolve/clone post-effects **directly under `Lighting`** by `Constants.LightingEffectNames` (`FikomAtmosphere`, `FikomColorCorrection`, `FikomBloom`, `FikomDepthOfField`) without ever clobbering `FikomCCTVNightVision`. |
| `P1-7` | P1 | `gameplay-dev` | Hook `player.CharacterAdded` & `Humanoid.Died` on server (apply `WalkSpeed = 12`, safe lobby spawn, clean disconnect on `PlayerRemoving`). |
| `P1-8` | P1 | `net-ui-dev` | `FlashlightController.new` defaults `_predictedOn = false, _serverOn = false` matching `PlayerStateService`. |
| `P2-9` | P2 | `map-builder` | All `MapControllers/*` modules use `ReplicatedStorage:WaitForChild("Shared")` instead of unsafe dot-indexing. |

### 5.2 Binary Luau `buffer` Vitals Codec (`src/Shared/Net/VitalsCodec.luau` — `net-ui-dev`)
Replaces verbose key-value table replication on `PlayerVitalsSync` with a fixed-width Luau `buffer` packet (`< 6.00 KB/s` @ 20 players, `10 Hz`):
- **Header (`6 bytes`, `Constants.VitalsCodec.HEADER_BYTES`):**
  - Offset `0`: `u8 version` (`1`)
  - Offset `1`: `u8 count` (`0..20`)
  - Offset `2`: `f32 serverTime`
- **Per-Player Record (`20 bytes`, `Constants.VitalsCodec.RECORD_BYTES`):**
  - Offset `0` (`8B`): `f64 userId` (exact integer precision up to `2^53` for 64-bit Roblox UserIds)
  - Offset `8` (`1B`): `u8 flagsA` = `(statusIdx: 3 bits [0..5]) | (movementIdx: 2 bits [0..3] << 3) | (floorIdx: 2 bits [0..3] << 5) | (flashlightOn: 1 bit << 7)` (indices from `Constants.PlayerStatusOrder`, `Constants.MovementStateOrder`, `Constants.FloorOrder`, 0-based)
  - Offset `9` (`1B`): `u8 flagsB` = `(roomIdx: 5 bits [0=nil, 1..21=Constants.RoomOrder]) | (carryingFuse: 1 bit << 5) | (voiceActive: 1 bit << 6)`
  - Offset `10..15` (`6B`): `u8 health`, `u8 stamina`, `u8 sanity`, `u8 battery`, `u8 crowdNoise`, `u8 tapesCollected`
  - Offset `16` (`2B`): `u16 bleedoutTenths` (`math.clamp(math.round(bleedoutRemaining * 10), 0, 65535)`)
  - Offset `18` (`1B`): `u8 reviveProgressPct` (`math.clamp(math.round(reviveProgress * 100), 0, 100)`, decoded as `pct / 100`)
  - Offset `19` (`1B`): `u8 voiceNoiseByte` (`0..100`)
- **20P Wire Size & Byte Accounting:** `6 + 20 * 20 = 406 bytes/tick` -> **`3.96 KB/s` payload @ `10 Hz`** (well under `6.00 KB/s` target!). Both `Remotes.estimatePayloadBytes` and `tests/mock_roblox.luau` measure `typeof(v) == "buffer"` as `2 + buffer.len(v)` (`408 B/tick` -> **`3.98 KB/s`**).
- **Exports:**
  ```luau
  VitalsCodec.VERSION: number -- 1
  VitalsCodec.HEADER_BYTES: number -- 6
  VitalsCodec.RECORD_BYTES: number -- 20
  function VitalsCodec.encodeBatch(payload: Types.PlayerVitalsBatchPayload): buffer
  function VitalsCodec.decodeBatch(
  	packet: Types.VitalsWirePacket,
  	nameLookup: ((number) -> string)?
  ): Types.PlayerVitalsBatchPayload
  function VitalsCodec.isBufferPacket(packet: any): boolean
  function VitalsCodec.getByteLength(playerCount: number): number
  ```

### 5.3 Persistent Profile & 12-Tape Lore Archive (`src/Server/Services/ProfileService.luau` — `gameplay-dev`)
- Uses `DataStoreService:GetDataStore(Constants.Profile.DATASTORE_NAME)` wrapped in `pcall` + bounded retry (`MAX_RETRIES = 3`), gracefully degrading to in-memory session profiles in offline Studio / unpublished places.
- Fires `ProfileSync` (`Types.ProfileSyncPayload`) to the player on join, on new thesis tape unlock, and at `PostMatchSummary`; saves cleanly on `PlayerRemoving` and `game:BindToClose`.
- **Exports:** `init(deps)`, `loadProfile(player: Player): Types.PlayerProfileData`, `getProfile(userId: number): Types.PlayerProfileData?`, `unlockTape(userId: number, tapeId: string): boolean`, `recordMatchResult(userId: number, stats: Types.PlayerMatchStat, escaped: boolean, modifierId: Types.NightModifierId?)`, `saveProfile(userId: number): boolean`, `saveAll()`, `removePlayer(userId: number)`.

### 5.4 Night Modifiers (*Jadwal Sidang Acak* — `Constants.NightModifiers` & `Constants.NightModifierSpecs`)
- Selected on round start in `RoundManager` (rotatable / forceable for QA via `RoundManager.setNextModifier(modifierId: Types.NightModifierId?)`) and broadcast on `RoundStateSync` (`modifierId`, `modifierTitle`, `modifierSubtitle`) & `MatchSummarySync`:
  1. `NormalLockdown` — standard baseline (`1.0x`)
  2. `HujanBadaiPetir` — periodic storm lightning flashes (`lightningIntervalSec = 18s`) + `1.15x` sanity drain
  3. `PemadamanSektorF2` — Floor 2 (`F2`) starts unpowered (`setFloorPower("F2", false)`) until B1 breakers restore power
  4. `PengujiTamu` — doubles active *Manekin Penyiaran* (`2.0x`, max `4`) + `1.05x` stalker speed
  5. `SiaranCepat` — `0.75x` FIKOM FM radio hold duration + `1.12x` stalker speed

### 5.5 Procedural 3D Entity Rigs & Optional `VoiceChatService` Hook (`gameplay-dev`)
- **`src/Server/Services/EntityRigBuilder.luau`:** Constructs stylized multi-part `Model` rigs under `Workspace.FikomEntities` for `SangPengujiMalam` (tattered dark toga torso/cloak, glowing projector head lantern, brass bell arm, articulated limbs) and `ManekinPenyiaran` (broadcast mannequin torso, articulated poseable arms, studio tally light/head). Exposes `ensureRoot(): Folder`, `createRig(entityId, entityType, position): Model`, `updateRigPose(rig, entityType, position, yawRad, state, dt, isObserved)`, `destroyAll()`.
- **Optional `VoiceChatService` Mic-Noise Hook (`PlayerStateService`):** Wrapped in `pcall` so offline Studio/Lune never throws. Exposes `PlayerStateService.reportVoiceActivity(userId: number, level: number)` (clamped `0..100`, decays at `Constants.VoiceNoise.DECAY_PER_SEC`, adds up to `Constants.VoiceNoise.MAX_BONUS_HEAT` into `CrowdNoiseHeat` and mirrors `VoiceNoise` attribute + `VitalsCodec` byte).

---

## 6. `v1.2.0-F1` High-Fidelity Gedung FIKOM UMI Makassar (Lantai 1) Contracts (Locked in Meeting 6, `#70`–`#72+`)

### 6.1 Identity, Setting & Floor Hierarchy
- **Campus Identity:** **Fakultas Ilmu Komputer — Universitas Muslim Indonesia (FIKOM UMI Makassar, Kampus II Jl. Urip Sumoharjo Km. 5)**, local timezone **`WITA` (`UTC+8`, `23:45 WITA`)**.
- **Reference Blueprint:** `/home/ichwal/Roblox-horor-game-fikom/reference/dena/lantai1.jpeg` (`First Floor (CCTV)`).
- **Floor Structure (`Constants.Floors`, `Constants.FloorFolders`, `Constants.ACTIVE_FLOORS`):**
  - Active in `v1.2.0-F1`: `F1` (`Floor1_DekanatWS`) containing all **29** canonical rooms (`Constants.RoomOrder` `1..29 <= 31`, preserving `VitalsCodec`'s 5-bit `roomIndex`, `6B + 20B/player = 3.98 KB/s`).
  - Future floor hooks (`RoomsByFloor = {}`): `F2` (`Floor2_ICLabs`), `F3` (`Floor3_AulaKelasLibrary`), `F4` (`Floor4_Classrooms`), anchored vertically via `F1_ST_StairsSouth`.

### 6.2 Canonical 29 Lantai 1 Rooms (`reference/dena/lantai1.jpeg`)
| # | `RoomId` | Blueprint Code & Zone Role |
| :-: | :--- | :--- |
| 1–4 | `F1_OS_West`, `F1_OS_Front`, `F1_GZ_West`, `F1_GZ_East` | Exterior West/Front Outdoor Spaces (`OS`) & 2 Student Gazebos (`GZ`) — Front plaza & final shutter extraction perimeter |
| 5–10 | `F1_DS_Dean`, `F1_TL_Dean`, `F1_SS_Shop`, `F1_VD1_Office`, `F1_VD3_Office`, `F1_DeanCorridor` | West Deanery Wing: Dean of Senate (`DS`), Dean Toilet (`TL`), Small Shop (`SS`), Vice Dean I (`VD1`), Vice Dean III (`VD3`), Glass-Door Main Dean Corridor |
| 11–14 | `F1_MR_Meeting`, `F1_AR_ArchiveMid`, `F1_VD2_Office`, `F1_AR_Admin` | Central-West Administration Block: Meeting Room (`MR`), Mid Archive (`AR`), Vice Dean II (`VD2`), Academic Administration (`AR`) |
| 15–20 | `F1_WS_WorkingSpace`, `F1_KT_Kitchen`, `F1_WH_North`, `F1_TL_Mid`, `F1_VD4_Office`, `F1_GR_Guest` | Central Industrial-Cafe Core: Open-plan Working Space (`WS`, primary 20P spawn/staging hub), North Service Kitchen Corridor (`KT`), North Warehouse (`WH`), Mid Toilet (`TL`), Vice Dean IV (`VD4`), Guest Room (`GR`) |
| 21–23 | `F1_ProdiTI`, `F1_ProdiSI`, `F1_AR_ArchiveEast` | NE Study Program Wing: Informatics Engineering (`HE`/`SE`/`IE`), Information Systems (`HS`/`SS`/`IS`), East Archive (`AR`) |
| 24–25 | `F1_ER1_Logistics`, `F1_ER2_Archive` | East Utility Block (confirmed per legend): WareHouse / Logistics (`ER1`) & Archive Room (`ER2`) |
| 26–29 | `F1_EL_StudentExec`, `F1_PR_Musholla`, `F1_ST_StairsSouth`, `F1_LR_Lecturer` | SE Student, Worship & Faculty Wing: Student Executive & Legislative BEM/BLM (`EL`), Pray Room & Men/Women Ablution (`PR`/`AA`), South Stairwell (`ST` -> future `F2`), and Lecturer Room (`LR`) |

### 6.3 16 Canonical CCTV Cameras (`Constants.CCTV_COUNT = 16`, `CAM-01`..`CAM-16`)
Mapped directly to the 16 orange camera markers (`01`–`16`) on `reference/dena/lantai1.jpeg` (`floor = "F1"`):
- `CAM-01` (`F1_OS_West` NW Exterior), `CAM-02` (`F1_OS_West` Dean Facade), `CAM-03` (`F1_SS_Shop` NE Corner), `CAM-04` (`F1_DeanCorridor` North / West Entry), `CAM-05` (`F1_MR_Meeting` NE), `CAM-06` (`F1_AR_Admin` North), `CAM-07` (`F1_WS_WorkingSpace` North/KT), `CAM-08` (`F1_KT_Kitchen` Far-NE), `CAM-09` (`F1_WS_WorkingSpace` East / `F1_ER1_Logistics`), `CAM-10` (`F1_LR_Lecturer` North Entry Hall), `CAM-11` (`F1_AR_ArchiveEast` SE / East Exit), `CAM-12` (`F1_AR_ArchiveEast` NE), `CAM-13` (`F1_LR_Lecturer` SW), `CAM-14` (`F1_LR_Lecturer` SE), `CAM-15` (`F1_OS_Front` SE Gate), `CAM-16` (`F1_OS_Front` South Perimeter / Gazebo View).

### 6.4 Preserved Gameplay & Wire Contracts + Wave 5B `F1_*` Anchor Lock (`#73`)
- All `14` `Constants.Tags`, `12` `Constants.Remotes` (incl. `ProfileSync` & `FlashlightAimUnreliable`), `6` `RoundPhases`, `6` `PlayerStatuses`, `6` `PlayerAttributes`, `5` `LightingEffectNames`, `VitalsCodec` (`6B+20B` = **`3.98 KB/s @ 10Hz`**), and `5` `NightModifiers` enum IDs remain **100% intact** (`NightModifierSpecs` titles/subtitles localized for FIKOM UMI Makassar Lantai 1; `PemadamanSektorF2` sets `initialBlackoutFloor = "F1"` targeting the Deanery & East Wing rooms until B1/F1 main breakers are restored).
- **Locked Wave 5B `F1_*` Objective, Terminal & Entity Anchors** (replacing legacy `B1`/`F3` IDs in lockstep across `map-builder`, `gameplay-dev`, `net-ui-dev`, and `qa-lead`):
  - **20 `FikomSpawn`s + Lobby `FikomSafeZone`:** `F1_WS_WorkingSpace` & `F1_OS_Front` covered entrance terrace.
  - **12 `FikomThesisTape`s (*Arsip & Flashdisk Investigasi FIKOM UMI*):** Distributed across `F1` rooms matching `LoreData.ThesisTapes` (`1..12`, `floor = "F1"`).
  - **3 `FikomBreaker`s:** `F1_ER1_Logistics` (Main East Panel), `F1_WH_North` (North Service Panel), `F1_KT_Kitchen` (West Service Panel).
  - **8 `FikomFuseSocket`s & 10 `FikomFuseItem`s:** Distributed across `F1_ER1_Logistics`, `F1_ER2_Archive`, `F1_WH_North`, `F1_AR_ArchiveMid`, `F1_AR_ArchiveEast`, `F1_SS_Shop`, `F1_ProdiTI`, `F1_ProdiSI`, `F1_LR_Lecturer`, `F1_EL_StudentExec`.
  - **1 Emergency Broadcast / Server Terminal (`FikomRadioConsole` tag preserved):** `F1_ER2_Archive` (Emergency Server & Archive Console).
  - **16 `FikomCCTV` Cameras (`CAM-01`..`CAM-16`) + `CCTV_TERMINAL`:** `CCTV_TERMINAL` placed in `F1_AR_Admin` (Administration Monitor Desk).
  - **2 `FikomExitShutter`s + Extraction `FikomSafeZone`:** `F1_OS_Front` (South Perimeter Gate near Gazebos) & `F1_OS_West` (West Courtyard Gate).
  - **Entity Anchors (`F1`):** *Sang Penguji Malam* origin in `F1_DS_Dean` / `F1_DeanCorridor`; *Manekin Penyiaran / Sistem* anchors in `F1_LR_Lecturer`, `F1_ProdiTI`, `F1_MR_Meeting`, and `F1_EL_StudentExec` (up to `4` under `PengujiTamu`).
  - **Waypoints & Hiding:** `>= 60` symmetrically connected Lantai 1 `FikomWaypoint`s covering all 29 rooms + `28` `FikomLocker`s & `12` `FikomUnderDesk`s across office/prodi/student rooms.
  - **`PemadamanSektorF2` Lantai 1 Blackout Sector Rooms:** `F1_DS_Dean`, `F1_VD1_Office`, `F1_VD2_Office`, `F1_VD3_Office`, `F1_DeanCorridor`, `F1_MR_Meeting`, `F1_ProdiTI`, `F1_ProdiSI`, `F1_AR_ArchiveEast`, `F1_ER1_Logistics`, `F1_ER2_Archive`, `F1_LR_Lecturer`.

---

## 7. `v2.0.0` Phased Swarm Plan: Maximum Realism & "Tragedi Skripsi 1998" Story Mode

> **Engineering Mandate ("Build Pelan-Pelan Tapi Maksimal di Satu Fitur"):**
> Leverage strong client/host GPU hardware without bloating 20-player network egress (`< 28 KB/s`). Execute **Fase 1** to 100% polish and live Studio verification BEFORE modifying story mechanics in **Fase 2**.

### 7.1 Fase 1 (ACTIVE SWARM TARGET): Realistic Horror Graphics, Terrifying Entities & Audio Terror
Strict disjoint file ownership across swarm workers (never edit outside owned files):

| Worker | Owned Files | Deliverable Scope (Maximum Quality) |
| :--- | :--- | :--- |
| **`resource-scout`** | `src/Shared/AssetManifest.luau`, `src/Shared/LoreData.luau` | Refine `LightingPresets` (`LockdownAmbient`, `FlickerWarning`, `BlackoutHunt`, `DarkroomRed`, `RadioClimax`) for deep moody shadows, rain/storm volumetric haze, rich specular floors, and multi-layered horror `Sound` DSP chains (breathing, wet scrape, deep sub-bass proximity rumble, harsher realistic jumpscare screech). |
| **`map-builder`** | `tools/generate_fikom_world.py`, `src/Lighting/HorrorEffects.rbxmx`, `src/Workspace/FikomBuilding.rbxmx`, `src/Server/MapControllers/LightingBlackoutController.luau` | Upgrade architectural & micro-horror realism on F1: detailed wooden/glass doors with steel handles & kickplates, dark corridor emergency exit signs, hanging ceiling cables/broken acoustic tiles, abandoned flickering workstation screens, realistic ER2 server cable bundles, ambient floating dust motes (`ParticleEmitter` on hero fixtures), localized volumetric spotlight beams, and calibrated hero shadow lights (`<= 10` shadow `Light`s total) + flickering off/on emergency strobe behavior. Preserve 100% of 29 rooms & `16/16` tags! |
| **`gameplay-dev`** | `src/Server/Services/EntityRigBuilder.luau`, `src/Server/Services/EntityAIService.luau` | Complete hyper-detailed scary 3D horror overhaul (`50+` sculpted organic/anatomical parts per entity): **Sang Penguji Malam** (gaunt 8.5-stud decaying lecturer: cracked pale-ash cranium, deep void sockets with tiny pinprick cold/blood-red pupils, unhinged gaping jaw with teeth/collarbone, wet ragged black hair strands, protruding spine/ribs through tattered dark FIKOM jacket, 5-joint elongated arms + razor claw fingers, dripping black mist & ember particles, erratic head-twitch, hunched sprint lunge, close-range intimidation lean). **Manekin Sistem** (uncanny cracked fiberglass/porcelain campus dummy, rusted neck/elbow/knee ball-joints, faceless bleeding vertical crack or painted crooked smile, randomized eerie asymmetrical twisted pose per movement step). Must keep headless Lune compatibility and preserve LOS raycast exclusion! |
| **`net-ui-dev`** | `src/Client/Controllers/Jumpscare3DController.luau`, `src/Client/Controllers/HorrorAtmosphereController.luau`, `src/Client/Controllers/FlashlightController.luau` | Overhaul `Jumpscare3DController` into a terrifying high-detail 3D camera-space attack (mirroring new skull/jaw/eyes/hair geometry, dynamic under-chin crimson/cold rim-light strobing, jaw unhinging snap, flying hair wisps, blood-static vignette) + flashlight volumetric cone/beam realism, subtle flicker when ghost < 35 studs, and proximity heartbeat/camera breathing micro-shake. |
| **`qa-lead`** | `tests/run_all.luau`, `tests/verify_rbxlx.py`, `docs/QA_TEST_REPORT.md` | Enforce strict shadow/perf budget (`<= 10` shadow lights), verify rig part-count/structure & zero Luau/Selene regressions, run full `bash scripts/ci_verify.sh`, and run live Roblox Studio visual verification (interior + entities + 3D jumpscare). |

### 7.2 Fase 2 (LOCKED SPEC — Execute After Fase 1 Sign-Off): 4-Act Story Mode (*Tragedi Skripsi 1998*)
Locked in `/grill-me` (Questions 1–6):
1. **Sequential 4 Acts inside F1:** Bab 1 (*Inisialisasi Daya*: Working Space & Dekanat, **Multiple Choice Murni**, sanity `-5` minor shock on miss) -> Bab 2 (*Membuka Arsip*: Prodi TI/SI & ER1, **Klik Blok Kode + Clue Papan Tulis**, opens East/ER2 doors) -> Bab 3 (*Menjinakkan Bug*: LR/BEM/East Wing, **Ketik Kode Bebas/Debug + Breaker/Fuse Stabilization**, full 3D jumpscare + spawns Penguji Malam on miss) -> Bab 4 (*Sidang Terakhir ER2*: **Compile Skripsi 1998** using `KEY_PURGE`).
2. **Randomized Question Banks:** 3–5 programming/logic variations per Act so replays stay fresh.
3. **Story Embedded in Code & Radio:** Ghost personal logs in code comments + Radio narrative beats between Acts.
4. **2 Endings:** `< 6/12` Thesis Tapes -> **Normal Ending** (temporary force-kill banish, escape at 23:45); `>= 6/12` Thesis Tapes -> **True Ending 1998** (`"STATUS SIDANG: LULUS — BERKAS SELESAI"`, ghost finds peace, warm dawn lighting opens gates).


