# QA Verification & 20-Player Headless Simulation Report — MALAM DI GEDUNG FIKOM

> **QA Gatekeeper:** `qa-lead` (Lead QA Architect, Headless 20-Player Simulation Author & Git Integration Gatekeeper)  
> **Target Branch:** `main`  
> **Toolchain:** Rojo `7.8.1` • Luau / `luau-analyze` `0.751` • Selene `0.33.0` • StyLua `2.7.0` • Lune `0.11.2` • Python `3.12`  
> **Final Verdict:** **PASS — RELEASE READY (`22/22` Headless Tests Passed • `6/6` CI Stages Green • `0` Lint Warnings/Errors)**

---

## 1. Executive Summary

**MALAM DI GEDUNG FIKOM** passed every Wave 1, Wave 2, and Wave 3 quality, security, performance, and build-integrity gate on `main` without modifying production `src/` files during QA integration:

| Verification Gate | Command | Result | Key Verified Metric |
| :--- | :--- | :--- | :--- |
| **Formatting** | `stylua --check src tests` | **PASS** | `0` formatting diffs across all `src/` and `tests/` Luau files |
| **Static Linting** | `selene src` | **PASS** | `0` errors, `0` warnings, `0` parse errors (offline `roblox.yml` std) |
| **Sourcemap & Strict Luau** | `rojo sourcemap` + `luau-analyze --mode=strict` | **PASS** | `sourcemap.json` generated; `--!strict` header verified across `src/` |
| **Headless 20P Simulation** | `lune run tests/run_all.luau` | **PASS** | **`22 / 22` tests passed (`0` failed, `0` runtime errors)** across 1P, 8P & 20P |
| **Rojo Place Compilation** | `rojo build default.project.json` | **PASS** | `FikomHorror20P.rbxl` (`161,556 B`) & `FikomHorror20P.rbxlx` (`1,389,224 B`) |
| **3D Place & XML Audit** | `python3 tests/verify_rbxlx.py` | **PASS** | `642` BaseParts across 4 floors, `20` Spawns, `44` SurfaceGuis (`52` Indo signs), `14/14` tags |

---

## 2. Headless 20-Player Simulation Architecture (`tests/mock_roblox.luau`)

To test unmodified Roblox production scripts (`src/Shared/*`, `src/Server/*`, `src/Client/*`, `src/Workspace/FikomBuilding.rbxmx`, and `src/Lighting/HorrorEffects.rbxmx`) without requiring an interactive Roblox Studio GUI session, `tests/mock_roblox.luau` implements a deterministic Roblox DataModel runtime on Lune `0.11.2` (`@lune/fs`, `@lune/luau`, `@lune/serde`):

1. **Isolated Server + 20 Client VM Contexts:** Uses `luau.compile` + `luau.load(..., { environment = env, injectGlobals = false })` with coroutine-bound player ownership (`coroutinePlayer[thread] = player`) and separate `serverModuleCache` vs per-player `clientModuleCaches[player]`. `Players.LocalPlayer` and `RunService:IsClient()`/`IsServer()` resolve accurately across 20 concurrent client instances (`Mahasiswa_01`..`Mahasiswa_20`) inside a single Lune process.
2. **Full Rojo 7.8 Tree & `.rbxmx` Loader:** Parses `default.project.json`, directory `init*.luau` upgrades, `.meta.json`, `.model.json`, and single-root `.rbxmx` XML models — including pure-Luau RFC 4648 base64 decoding of null-delimited `<BinaryString name="Tags">` directly into `CollectionService`.
3. **3D Spatial & Physics Primitives:** Full 12-component orthonormal `CFrame` math, `Vector3`/`Vector2`/`Color3`/`UDim2`, 3D Oriented Bounding Box (OBB) slab intersection in `Workspace:Raycast(origin, direction, raycastParams)`, `GetPartBoundsInRadius`/`InBox`, `PathfindingService:CreatePath`, `TweenService:Create`, `Humanoid` health/damage/death, `ProximityPrompt`, and deterministic virtual-clock stepping (`task.spawn/defer/delay/wait/cancel`, `os.clock`, `time`, `tick`, `RunService.Heartbeat`).
4. **Dual Wire-Framed & Raw Network Telemetry:** Intercepts every `RemoteEvent` and `UnreliableRemoteEvent` (`FireServer`, `FireClient`, `FireAllClients`) to record packet counts, Roblox wire-framed dictionary-interned byte volume, and raw un-interned JSON-equivalent byte volume per client.

---

## 3. Complete 22-Test Verification Matrix (`tests/run_all.luau`)

### Suite 1 — `MockRoblox` Headless Engine Primitives (5/5 PASS)
- **`DataTypes, typeof(), CFrame & Vector3 math`:** Verified custom `typeof()` fastcall override (`Instance`, `Vector3`, `CFrame`, `Color3`, `EnumItem`, `RBXScriptSignal`), `CFrame.lookAt`, `:Inverse()`, and world/object space round-trips (`< 1e-5` error).
- **`Instance hierarchy, Attributes & CollectionService 14-tag engine`:** Verified parenting signals, `SetAttribute`/`GetAttributeChangedSignal`, `CollectionService:GetInstanceAddedSignal`/`GetInstanceRemovedSignal`, deep `:Clone()` tag/attribute preservation, and `:Destroy()` tag cleanup.
- **`3D OBB Workspace:Raycast & Spatial Radius Query`:** Verified exact distance/normal slab hit against concrete walls, `RaycastParams` `Exclude` filtering, and `GetPartBoundsInRadius`.
- **`20-Player RemoteEvent & UnreliableRemoteEvent isolation + egress telemetry`:** Verified 20 concurrent client coroutines firing `InteractRequest` + `FlashlightAimUnreliable`, targeted `FireClient` non-leakage across players 1..20, and `FireAllClients` fan-out accounting.
- **`Deterministic virtual clock, TweenService, PathfindingService & Humanoid`:** Verified virtual `task.delay`, midpoint/endpoint `Tween` interpolation, multi-waypoint `Path:ComputeAsync`, and `Humanoid:TakeDamage` -> `Died`.

### Suite 2 — Wave 1 Locked Shared Contracts (5/5 PASS)
- **`Require Types, Constants, BalanceConfig, AssetManifest & LoreData`:** Loaded all 5 `ReplicatedStorage.Shared` `--!strict` modules unmodified with `0` runtime errors.
- **`Constants.luau` Contract Check:** Verified `MAX_PLAYERS = 20`, `MIN_PLAYERS_TO_START = 1`, `NETWORK_HZ = 10`, `MAX_EGRESS_KBPS_PER_CLIENT = 28`, 4 `Floors`/`FloorFolders`, 21 `Rooms`, 14 `Tags`, 11 `Remotes` (`FlashlightAimUnreliable` unreliable), and 6 `RoundPhases`.
- **`BalanceConfig.luau` Scaling & Anti-Zerg Math:** Swept `getMatchScaling(1..20)` monotonicity, verified steep quadratic anti-zerg `CrowdNoiseHeat` spike for `> 5` clustered players (`8` players -> `ZergBeacon`), and verified `SquadSanityAura` mitigation (`3` teammates reduces dark sanity loss).
- **`AssetManifest.luau` Zero-403 Audit:** Audited all 24 procedural audio recipes — **100% use verified built-in `rbxasset://sounds/...` paths** with procedural DSP chains (`PitchShift`, `Reverb`, `Distortion`, `Equalizer`), `OptionalMarketplaceSlots` all `nil` by default, 4 floor material palettes, and 5 `LightingPresets`.
- **`LoreData.luau` Narrative & Signage Completeness:** Verified all 12 *Rekaman & Berkas Skripsi Terlarang* (`3` per floor across `B1`..`F3`), all 21 Indonesian `RoomSigns`, 8 `CCTVCameras` (`CAM-01`..`CAM-08`), 2 `EntityDossiers`, and 6 `PhasePrompts`.

### Suite 3 — 4-Floor Gedung FIKOM 3D Map, Waypoint Graph & Hiding Contention (3/3 PASS)
- **`FikomBuilding.rbxmx` & `MapControllers` Integration:** Verified `642` BaseParts, `20` `SpawnLocation`s, `44` `SurfaceGui`s, all 4 floor folders, live instances across all `14/14` canonical `CollectionService` tags (`28` lockers, `12` tapes, `3` breakers, `2` exit shutters), door toggle, and building blackout controllers.
- **`55-Waypoint` 4-Floor Bidirectional BFS Connectivity & `21-Room` Lookup:** Verified all 21 room centers resolve `(floorId, roomId)` via `MapLayout.getRoomAtPosition`, symmetric neighbor references, and 100% all-pairs reachability across `55` waypoints spanning `B1 <-> F1 <-> F2 <-> F3` stairwells.
- **`20-Player` Single-Occupant Locker Contention:** Fired 20 simultaneous `InteractRequest` (`EnterHide`) packets at a single `FikomLocker` on the same tick — verified **strictly 1 player** entered `Hidden` while **19 contenders** remained `Alive` (`HidingSpotOccupied`), followed by clean release upon `ExitHide`.

### Suite 4 — Anti-Exploit Security, `RateLimiter` & Server Authority (2/2 PASS)
- **`Token-Bucket RateLimiter Flood Protection`:** Sent 70 rapid `ToggleFlashlight` + `InteractRequest` packets inside a single tick — verified instant burst throttling (`1` transition permitted, flood dropped) and clean recovery after a `2.0s` virtual refill window.
- **`NaN/Inf, Type Fuzzing & Spoofed-Distance Rejection`:** Injected `0/0` (`NaN`), `math.huge` (`Inf`), wrong primitive/table types, invalid movement enum strings, and a `120-stud` spoofed `CollectTape` request (`> MAX_INTERACT_DISTANCE = 12.0`) — verified `0` server state corruption, `0` unauthorized tape pickups, and `0` unhandled exceptions.

### Suite 5 — 20-Player Tactical Horror Mechanics, Dual Entity AI & CCTV Overwatch (4/4 PASS)
- **`20-Player Boot & FikomHorrorHUD Creation`:** Spawned `Mahasiswa_01`..`Mahasiswa_20` running full `init.client.luau` + 4 client controllers + `HudBuilder`; verified all 20 spawn in `F1_MainLobby` and build `PlayerGui.FikomHorrorHUD` cleanly.
- **`Anti-Zerg 8P Clump vs 4P Stealth Squad & SquadSanityAura`:** Verified an 8-player sprinting blob on `F2` spikes `ZergBeacon` (`>= 80`) and pulls *Sang Penguji Malam* into `InvestigateNoise`/`Hunt` toward `F2`, whereas a 4-player walking squad stays `Quiet` (`< 25`) and preserves higher Sanity than an isolated solo player in `B1_Darkroom`.
- **`Sang Penguji Malam` Hunt -> Downed Strike -> `3.5s` Co-op Revive -> `45s` Bleed-out -> `8-Cam` CCTV Warning Ping:** Verified full entity strike into `Downed` (`45s` timer), `3.5s` co-op `ReviveRequest` restoring `Alive` (`revivesPerformed = 1`), unrevived `45s` bleed-out transitioning to `Spectating`, spectator `CCTVPingRequest` broadcasting `CCTVPingAlert` (`CAM-08`), and strict `6s` ping cooldown enforcement.
- **`Manekin Penyiaran` FOV Dot-Product + 3D Raycast Occlusion Freeze:** Verified mannequin freezes (`FrozenObserved`, `speed = 0`, `0.000` stud drift) when inside an alive player's FOV with unobstructed raycast, advances (`WeepingStalk`) when player turns 180° away, and advances behind an opaque concrete wall (`Part`) blocking `Workspace:Raycast` line of sight.

### Suite 6 — Multi-Scale Full Match Victory Playthroughs & `< 28 KB/s` Bandwidth Gate (3/3 PASS)
- **`1-Player Solo Survival Victory Playthrough (N=1 scaling)`:** Full `LobbyWaiting -> LockdownIntro -> Phase1_Investigation -> Phase2_PowerAndBroadcast -> Phase3_BlackoutEscape -> PostMatchSummary` victory (`1/1` escaped).
- **`8-Player Two-Squad Cooperative Victory Playthrough (N=8 scaling)`:** Full scaled tapes/fuses/breakers/FIKOM FM broadcast/shutter extraction victory (`8/8` escaped).
- **`20-Player Full Server Victory + 4 Post-Match Awards + Round 2 Reset + Disconnect Cleanup`:** Full 20-player (`Mahasiswa_01`..`Mahasiswa_20`) end-to-end victory (`20/20` escaped, `12/12` tapes), all 4 awards populated (`MostEvidence`, `TeamMedic`, `ChaseSurvivor`, `CCTVSpotter`), clean automatic transition to **Round 2 (`LobbyWaiting`)** with world objectives reset, and zero state leaks after disconnecting 5 players (`PlayerRemoving`).

---

## 4. 20-Player Network Bandwidth & Place Build Telemetry

### 4.1 Server-to-Client Egress Budget (`< 28.00 KB/s` Cap)
| Metric | Measured Value | Budget / Reference | Status |
| :--- | :---: | :---: | :---: |
| **10Hz `PlayerVitalsSync` Snapshot (20P, Roblox wire-framed)** | **`19.42 KB/s`** per client | `< 28.00 KB/s` (`data-analyst` model: `16.03 KB/s`) | **PASS** |
| **Full Active 20P Match Egress (All 11 Remotes, wire-framed)** | **`24.48 KB/s`** per client | `< 28.00 KB/s` project cap / `< 50.00 KB/s` Roblox cap | **PASS** |
| *Reference: Raw un-interned JSON string-key equivalent* | *`62.07 KB/s`* | *Informational (before Roblox packet key interning)* | *Info* |

### 4.2 Built `.rbxl` & `.rbxlx` Structural Audit (`tests/verify_rbxlx.py`)
- **Binary Place (`build/FikomHorror20P.rbxl`):** `161,556 bytes` (valid `<roblox!\x89\xff\r\n\x1a\n` header)
- **XML Place (`build/FikomHorror20P.rbxlx`):** `1,389,224 bytes`
- **3D BaseParts (`642` total > `400` gate):**
  - `Basement_B1`: `159` parts
  - `Floor1_LobbyTUAuditorium`: `189` parts
  - `Floor2_ClassesAndLabs`: `192` parts
  - `Floor3_BroadcastingWing`: `102` parts
- **Spawns & Indonesian Signage:** `20` `SpawnLocation`s • `44` `SurfaceGui`s (`52` verified Indonesian campus `TextLabel`s)
- **Baked `CollectionService` Tags (`14 / 14`):** `FikomWaypoint` (55), `FikomLightFixture` (42), `FikomLocker` (28), `FikomDoor` (24), `FikomSpawn` (20), `FikomThesisTape` (12), `FikomUnderDesk` (12), `FikomFuseItem` (10), `FikomCCTV` (9), `FikomFuseSocket` (8), `FikomBreaker` (3), `FikomExitShutter` (2), `FikomSafeZone` (2), `FikomRadioConsole` (1)
- **Lighting Post-Effects (`4 / 4`):** `Atmosphere`, `ColorCorrectionEffect`, `BloomEffect`, `DepthOfFieldEffect`

---

## 5. Git Branch Integration History on `main`

- **Checkpoint 1 (Wave 1 Foundation):**
  - `feat/devops-toolchain-plugin` (`0e37134` -> merged `07e11db`)
  - `feat/data-20p-balancing` (`523081f` -> merged `631a161`)
  - `feat/resources-lore` (`6eec084` -> merged `6dcabd4`)
  - `feat/pm-prd-contracts` (`0ad58af` -> merged `0340b65`)
- **Checkpoint 2 (Wave 2 Parallel Engineering):**
  - `feat/map-gedung-fikom` (`2fcf5a6` -> merged `6145af2`)
  - `feat/client-net-ui` (`09fc355` -> merged `bd4508c`)
  - `feat/server-gameplay-ai` (`e3dd710` -> merged `2b36b35`)
