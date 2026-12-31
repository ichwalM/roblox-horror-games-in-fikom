# QA Verification & 20-Player Headless Simulation Report — MALAM DI GEDUNG FIKOM (`v1.1.0`)

> **QA Gatekeeper:** `qa-lead` (Lead QA Architect, Headless 20-Player Simulation Author & Git Integration Gatekeeper)  
> **Release Version:** `v1.1.0` (Production Polish Sprint + Live-Studio Audit Fixes)  
> **Target Branch:** `main`  
> **Toolchain:** Rojo `7.8.1` • Luau / `luau-analyze` `0.751` • Selene `0.33.0` • StyLua `2.7.0` • Lune `0.11.2` • Python `3.12`  
> **Final Verdict:** **PASS — `v1.1.0` RELEASE READY (`32/32` Headless Tests Passed • `6/6` CI Stages Green • `3.98 KB/s` 20P VitalsCodec Buffer • `0` Lint Warnings/Errors)**

---

## 1. Executive Summary

**MALAM DI GEDUNG FIKOM `v1.1.0`** resolved all **9 live-Studio audit items (`4 P0`, `4 P1`, `1 P2`)** and delivered all **4 production polish pillars** (Luau `buffer` binary `VitalsCodec`, persistent `DataStoreService` `ProfileService` & 12-Tape Lore Archive Gallery, 5 Night Modifiers *Jadwal Sidang Acak*, and procedural 3D multi-part Entity Rigs + optional `VoiceChatService` mic-noise hook). Every gate passes on `main` without QA ever modifying `src/` or `default.project.json`:

| Verification Gate | Command | Result | Key Verified Metric (`v1.1.0`) |
| :--- | :--- | :--- | :--- |
| **Formatting** | `stylua --check src tests` | **PASS** | `0` formatting diffs across all `src/` and `tests/` Luau files |
| **Static Linting** | `selene src` | **PASS** | `0` errors, `0` warnings, `0` parse errors (offline `roblox.yml` std) |
| **Sourcemap & Strict Luau** | `rojo sourcemap` + `luau-analyze --mode=strict` | **PASS** | `sourcemap.json` generated; `--!strict` across all `28` scripts |
| **Headless 20P Simulation** | `lune run tests/run_all.luau` | **PASS** | **`32 / 32` tests passed (`0` failed, `0` runtime errors)** across 1P, 8P & 20P |
| **20P Binary Vitals Egress** | `VitalsCodec` (`406 B/tick`) @ `10 Hz` | **PASS** | **`3.98 KB/s` per client** (`< 6.00 KB/s` gate; **-79.5%** vs `v1.0.0` `19.42 KB/s`) |
| **20P Total Active Egress** | All `12` remotes measured across 20P match | **PASS** | **`10.16 KB/s` per client** (`< 28.00 KB/s` cap; **-58.5%** vs `v1.0.0` `24.48 KB/s`) |
| **Rojo Place Compilation** | `rojo build default.project.json` | **PASS** | `FikomHorror20P.rbxl` (`189,731 B`) & `FikomHorror20P.rbxlx` (`1,465,643 B`) |
| **3D Place & XML Audit** | `python3 tests/verify_rbxlx.py` | **PASS** | `642` BaseParts, `20` Spawns, `44` SurfaceGuis (`52` Indo signs), `14/14` tags, `28` scripts |

---

## 2. Headless 20-Player Simulation Architecture (`tests/mock_roblox.luau`)

`tests/mock_roblox.luau` executes unmodified Roblox production scripts (`src/Shared/*`, `src/Server/*`, `src/Client/*`, `src/Workspace/FikomBuilding.rbxmx`, and `src/Lighting/HorrorEffects.rbxmx`) deterministically on Lune `0.11.2`:

1. **Isolated Server + 20 Client VM Contexts:** Coroutine-bound `Players.LocalPlayer` and per-player `clientModuleCaches[player]` keep 20 concurrent simulated clients (`Mahasiswa_01`..`Mahasiswa_20`) strictly isolated inside one headless process.
2. **Full Rojo 7.8 & `.rbxmx` Loader:** Parses `default.project.json`, `init*.luau`, `.meta.json`, `.model.json`, and single-root `.rbxmx` XML models with RFC 4648 base64 `<BinaryString name="Tags">` decoding directly into `CollectionService`.
3. **3D Spatial, Physics & Service Mocks:** 12-component `CFrame`, 3D OBB `Workspace:Raycast`, `GetPartBoundsInRadius`/`InBox`, `ProximityPrompt` & `ProximityPromptService.PromptTriggered`, `PathfindingService`, `TweenService`, `Humanoid` (`Health`, `WalkSpeed`, `Died`), in-memory `DataStoreService` (`GetAsync`/`SetAsync`/`UpdateAsync`), optional `VoiceChatService` (`IsVoiceEnabledForUserIdAsync`), and deterministic virtual-clock scheduling (`task.*`, `os.clock`, `RunService.Heartbeat`).
4. **Wire-Framed + Binary `buffer` Telemetry:** Measures `typeof(v) == "buffer"` as `2 + buffer.len(v)` alongside dictionary-interned table packets and raw un-interned equivalents.

---

## 3. Complete 32-Test Verification Matrix (`tests/run_all.luau`)

### Suites 1–6 — `v1.0.0` Core Engine, Contracts, Map, Security, AI & Multi-Scale Match Gate (`22 / 22 PASS`)
- **Suite 1 (`MockRoblox`, 5/5):** DataTypes/CFrame, 14-tag `CollectionService` + attributes, 3D OBB `Workspace:Raycast`, 20P `RemoteEvent`/`UnreliableRemoteEvent` client isolation, virtual clock/Tween/Pathfinding/Humanoid.
- **Suite 2 (`SharedContracts`, 5/5):** `Types`, `Constants` (`20P`, `4` floors, `21` rooms + `RoomOrder`, `14` tags, `12` remotes incl. `ProfileSync`, `6` phases, `5` Night Modifiers, `VitalsCodec` `6B+20B`), `BalanceConfig` (`1..20P` scaling, anti-zerg `CrowdNoiseHeat`, `SquadSanityAura`), `AssetManifest` (`24/24` zero-403 `rbxasset://` sound DSP recipes, `4` palettes, `5` lighting presets), `LoreData` (`12` Skripsi tapes, `21` Indonesian room signs, `8` CCTV specs, `2` dossiers, `6` prompts).
- **Suite 3 (`GedungFikomMap`, 3/3):** `FikomBuilding.rbxmx` + `MapControllers` (`642` BaseParts, `20` Spawns, `44` SurfaceGuis, `14/14` live tags), `55-waypoint` 4-floor all-pairs BFS connectivity (`B1<->F1<->F2<->F3`) + `21-room` spatial lookup, and **20-player simultaneous single-occupant locker contention** (strictly `1` `Hidden`, `19` `Alive`).
- **Suite 4 (`AntiExploit`, 2/2):** Token-bucket `RateLimiter` flood throttling + refill recovery; `NaN`/`Inf`, type fuzzing, and `120-stud` spoofed-distance interaction rejection.
- **Suite 5 (`20PMechanics`, 4/4):** `Mahasiswa_01`..`Mahasiswa_20` lobby spawn + `20` `FikomHorrorHUD` ScreenGuis; 8P `ZergBeacon` vs 4P `Quiet` squad + `SquadSanityAura`; *Sang Penguji Malam* hunt -> `Downed` -> `3.5s` co-op revive -> `45s` bleed-out -> `8-cam` CCTV Warning Ping + `6s` cooldown; *Manekin Penyiaran* FOV dot-product + 3D raycast wall-occlusion freeze/stalk.
- **Suite 6 (`MatchLifecycle`, 3/3):** End-to-end remote-driven victory playthroughs at **1P (`1/1`)**, **8P (`8/8`)**, and **20P (`20/20`, `12/12` tapes)** across all 6 phases, all 4 Post-Match Awards (`MostEvidence`, `TeamMedic`, `ChaseSurvivor`, `CCTVSpotter`), automatic **Round 2 reset** (`LobbyWaiting`), `PlayerRemoving` cleanup, and `< 28 KB/s` total + `< 6.00 KB/s` `VitalsCodec` bandwidth gate.

### Suite 7 — `v1.1.0` Live-Studio `P0` & `P1` Regression Gate (`5 / 5 PASS`)
- **`P0-1 & P1-5`:** Verified `ExitHide` with empty `targetId = ""` works authoritatively for both `FikomLocker` and `FikomUnderDesk`; verified `HumanoidRootPart.Anchored = true` while `Hidden` and restored `false` on `ExitHide`, `downPlayer`, and round reset (preventing Studio solid-locker physics ejection).
- **`P0-2`:** Verified `PlayerAttributes` (`Status`, `HidingSpotId`, `HidingTag`, `ReviveProgress` `0..100`, `ReviveTargetUserId`, `VoiceNoise`) mirror cleanly onto `Player`, with live mid-revive progress tracking, cancel decay, and completion reset.
- **`P0-3`:** Verified procedural 3D multi-part rigs under `Workspace.FikomEntities` (`SangPengujiMalam_1` cloak/projector lantern + `ManekinPenyiaran_1` tally light/limbs), active keyframe pose animation during `step(dt)`, and LOS raycast self-exclusion (`FrozenObserved` still triggers accurately).
- **`P0-4`:** Verified **`101` Indonesian `ProximityPrompt`s (`FikomPrompt`)** bound across all interactive props (`MaxActivationDistance <= 10`), `PromptTriggered` -> unified interact handler, collected tapes & fuses hiding (`Transparency = 1`, `CanCollide = false`, `prompt.Enabled = false`) and restoring on Round 2 reset, plus continuous `FikomRadioConsole` latching on single activation (zero `E`-spamming).
- **`P1-6, P1-7 & P1-8`:** Verified `Lighting.FikomAtmosphere`, `FikomColorCorrection`, `FikomBloom`, and `FikomDepthOfField` (`BlackoutHunt` `FocusDistance = 18`) live directly under `Lighting` without clobbering `FikomCCTVNightVision`; verified `CharacterAdded` enforces `WalkSpeed = 12` and `Humanoid.Died` transitions to `Spectating`; verified `FlashlightController.new()` defaults to `false`.

### Suite 8 — `v1.1.0` Production Polish Features (`5 / 5 PASS`)
- **`VitalsCodec` Binary `buffer`:** Verified bit-exact 20-player encode/decode across all 6 statuses, 4 movements, 4 floors, 21 ordered rooms + `nil`, `flashlightOn`, `carryingFuse`, `voiceActive`, `bleedoutRemaining`, `reviveProgress`, and `voiceNoise` — exact **`406 B` payload / `408 B` wire = `3.98 KB/s @ 10Hz`** (`< 6.00 KB/s`), and confirmed live server `PlayerVitalsSync` fires Luau `buffer` packets decoded cleanly by 20 clients.
- **`ProfileService` & 12-Tape Lore Archive Gallery:** Verified `ProfileSync` pushes on tape unlock, `HudBuilder` renders `3/12` archive UI inside `FikomHorrorHUD`, and `DataStoreService` preserves unlocked tapes & stats cleanly across disconnect + rejoin.
- **5 Night Modifiers (*Jadwal Sidang Acak*):** Verified `NormalLockdown` baseline, `PemadamanSektorF2` (Floor `F2` starts dark while `F1` stays lit), `PengujiTamu` (doubles mannequins + spawns `ManekinPenyiaran_2` 3D rig), `SiaranCepat` (`0.75x` radio duration), and `HujanBadaiPetir` (periodic storm lightning cues + `1.15x` dark sanity drain).
- **Optional `VoiceChatService` Mic-Noise Hook:** Verified `reportVoiceActivity(userId, 95)` updates `VoiceNoise` attribute, boosts `CrowdNoiseHeat` above silent baseline, and decays cleanly to `0` after silence.

---

## 4. `v1.0.0` vs `v1.1.0` Bandwidth & Build Comparison

| Metric | `v1.0.0` Baseline | `v1.1.0` Verified | Delta / Cap |
| :--- | :---: | :---: | :---: |
| **10Hz `PlayerVitalsSync` (20P)** | `19.42 KB/s` (table) | **`3.98 KB/s`** (`406 B` Luau `buffer`) | **-79.5%** (`< 6.00 KB/s`) |
| **Full Active 20P Match Egress (All Remotes)** | `24.48 KB/s` | **`10.16 KB/s`** per client | **-58.5%** (`< 28.00 KB/s`) |
| **Raw Un-Interned Egress Equivalent** | `62.07 KB/s` | **`11.57 KB/s`** per client | **-81.4%** |
| **Headless QA Test Suite** | `22 / 22 PASS` | **`32 / 32 PASS`** (`0` runtime errors) | **+10 v1.1.0 gates** |
| **Indonesian `ProximityPrompt`s** | `0` | **`101` (`FikomPrompt`)** | Full Studio affordance |
| **Embedded Scripts (`.rbxl` / `.rbxlx`)** | `25` (`8` S / `11` Srv / `6` Cli) | **`28` (`9` S / `13` Srv / `6` Cli)** | `+VitalsCodec, EntityRigBuilder, ProfileService` |
| **Built Place File Sizes** | `.rbxl` `161,556 B` / `.rbxlx` `1,389,224 B` | **`.rbxl` `189,731 B` / `.rbxlx` `1,465,643 B`** | `642` BaseParts, `20` Spawns, `44` SurfaceGuis |

---

## 5. Git Branch Integration History on `main`

- **Checkpoint 1 (Wave 1 Foundation):** `feat/devops-toolchain-plugin` (`07e11db`), `feat/data-20p-balancing` (`631a161`), `feat/resources-lore` (`6dcabd4`), `feat/pm-prd-contracts` (`0340b65`).
- **Checkpoint 2 (Wave 2 v1.0.0 Build):** `feat/map-gedung-fikom` (`6145af2`), `feat/client-net-ui` (`bd4508c`), `feat/server-gameplay-ai` (`2b36b35`), Meeting 3 Sign-Off (`018b1c7`).
- **Checkpoint 3 (Meeting 4 v1.1.0 Contracts):** `feat/v1.1-pm-contracts` (`90aab28`), MockRoblox `VoiceChatService` + `buffer` telemetry (`1ffb988`), 16% quota checkpoint (`a0ba62f`).
- **Checkpoint 4 (Wave 4 v1.1.0 Production Polish):** `feat/v1.1-map-prompts` (`5b46adc`), `feat/v1.1-net-ui-polish` (`33501b7`), `feat/v1.1-server-polish` (`bea1021`).


---

## 6. `v1.2.0-F1` Upgrade Audit — High-Fidelity Gedung FIKOM UMI Makassar (Lantai 1)

**Release Scope:** Rebuilt the active playspace 1:1 from `reference/dena/lantai1.jpeg` as **Fakultas Ilmu Komputer — Universitas Muslim Indonesia (FIKOM UMI Makassar, Kampus II Jl. Urip Sumoharjo Km. 5, `WITA` UTC+8)** (`Floor1_DekanatWS` active + structural floor hooks `Floor2_ICLabs`, `Floor3_AulaKelasLibrary`, `Floor4_Classrooms`):

| `v1.2.0-F1` Verification Gate | Result | Verified Metric |
| :--- | :---: | :--- |
| **Formatting (`stylua --check src tests`)** | **PASS** | `0` formatting diffs across all `src/` & `tests/` |
| **Static Linting (`selene src`)** | **PASS** | `0` errors, `0` warnings, `0` parse errors |
| **Headless 20P Simulation (`lune run tests/run_all.luau`)** | **PASS** | **`32 / 32 PASSED` (`0` failed, `0` runtime errors)** |
| **20P Binary `VitalsCodec` @ 10Hz** | **PASS** | **`406 B/tick` (`408 B` wire) = `3.98 KB/s`** (`< 6.00 KB/s`, `29` F1 rooms in 5-bit `roomIdx`) |
| **Full Active 20P Match Egress (12 Remotes)** | **PASS** | **`10.14 KB/s` per client** (`< 28.00 KB/s` cap) |
| **3D Geometry (`tests/verify_rbxlx.py`)** | **PASS** | **`1,060` anchored BaseParts** in `Floor1_DekanatWS`, `20` `SpawnLocation`s, **`47` `SurfaceGui`s**, **`16` physical CCTVs (`CAM-01`..`CAM-16`)** + `1` `CCTV_TERMINAL`, **`62` bidirectional waypoints**, **`101` Indonesian `ProximityPrompt`s**, `14/14` baked tags, `4/4` `Lighting` post-effects, `28` embedded scripts |
| **Wave 5A & 5B `--no-ff` Merges on `main`** | **PASS** | `feat/v1.2-f1-contracts` (`2fd7872`), `feat/v1.2-f1-assets-lore` (`7b1b970`), `feat/v1.2-f1-world-gfx`, `feat/v1.2-f1-ui-cctv`, `feat/v1.2-f1-gameplay` |


---

## 7. `v1.3.0` → `v2.1.0` Milestone Audit Summary

Berikut ringkasan metrik verifikasi terbaru setelah pengembangan Coding Exorcism 3-Tier, Visual Overhaul (`v1.5.0` & `v2.0.0`), Pencahayaan Navigable, dan Sistem 10 Chapter (`v2.1.0`):

| Gerbang Verifikasi | Hasil | Metrik Terverifikasi (`v2.1.0`) |
| :--- | :---: | :--- |
| **Formatting (`stylua --check src tests`)** | **PASS** | `0` perbedaan format |
| **Static Lint (`selene src`)** | **PASS** | `0` errors, `0` warnings, `0` parse errors |
| **Headless 20P Simulation (`lune run tests/run_all.luau`)** | **PASS** | **`36 / 36 PASSED` (`0` failed, `0` runtime errors)** — termasuk `Suite 9` (*Coding Exorcism*, *Full F1 Mission*, & *10-Chapter + Navigable Lighting*) |
| **20P Network Egress** | **PASS** | `VitalsCodec` **`3.98 KB/s @ 10Hz`** (`< 6.00 KB/s`), Total Active 20P **`10.14 KB/s`** (`< 28.00 KB/s`) |
| **Rojo Build & XML Audit (`tests/verify_rbxlx.py`)** | **PASS** | `.rbxl` `291,145 B` / `.rbxlx` `3,943,822 B`, **`2,091` BaseParts** (`Floor1_DekanatWS`), **`80` SurfaceGuis**, **`16/16` tags**, **`35` script Luau** (`11` Shared, `14` Server, `10` Client) |
| **Live Roblox Studio Play Solo (`DISPLAY=:1`)** | **PASS** | Chapter 1 → Chapter 2 transisi aktif, HUD bebas tumpang tindih, Developer Console (`F9`) **`0 errors / 0 warnings`** |

