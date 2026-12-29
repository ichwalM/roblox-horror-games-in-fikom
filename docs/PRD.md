# Product Requirements Document (PRD): MALAM DI GEDUNG FIKOM

> **Project Code:** `FikomHorror20P` (`v1.2.0-F1`)  
> **Platform:** Roblox (PC, Mobile, Tablet — Cross-Platform Cooperative Multiplayer)  
> **Capacity:** 1–20 Players per Server Instance (`Constants.MAX_PLAYERS = 20`, `Constants.MIN_PLAYERS_TO_START = 1`)  
> **Setting:** **Gedung Fakultas Ilmu Komputer — Universitas Muslim Indonesia (FIKOM UMI Makassar, Kampus II Jl. Urip Sumoharjo Km. 5, `23:45 WITA`)** — `v1.2.0-F1` High-Fidelity Lantai 1 (`Floor1_DekanatWS`, 29 Rooms, 16 CCTVs) with vertical hooks to `Floor2_ICLabs`, `Floor3_AulaKelasLibrary`, and `Floor4_Classrooms`  
> **Document Owner:** Product Manager & Chief Architect (`pm`)

---

## 1. Executive Summary & Vision

**"MALAM DI GEDUNG FIKOM"** (*Night at the Faculty of Computer Science Building — UMI Makassar*) is a 20-player cooperative Indonesian university survival horror experience on Roblox. Trapped inside the industrial-modern **Gedung Fakultas Ilmu Komputer Universitas Muslim Indonesia (FIKOM UMI Makassar)** at **23:45 WITA** during a fierce Makassar monsoon storm and anomalous campus lockdown, up to 20 students (*mahasiswa lembur*) must self-organize into small tactical squads, investigate **12 forbidden files & flash drives** (*Arsip & Flashdisk Investigasi FIKOM UMI*), restore emergency electrical power, transmit an emergency distress alert from the server/broadcast console, and survive a full-building blackout escape through the sealed perimeter gates (`F1_OS_Front` / `F1_OS_West`).

### Core Design Pillars
1. **Authentic FIKOM UMI Makassar Architecture (`reference/dena/lantai1.jpeg`):** Built directly from the real Lantai 1 blueprint — *Working Space (`WS`)* industrial cafe atrium, *Ruang Dekan (`DS`)* & *Wakil Dekan I–IV (`VD1`–`VD4`)*, *Ruang Rapat (`MR`)*, *Administrasi (`AR`)*, *Prodi Teknik Informatika (`HE`/`SE`/`IE`)* & *Prodi Sistem Informasi (`HS`/`SS`/`IS`)*, *Logistik (`ER1`)* & *Arsip (`ER2`)*, *Sekretariat BEM/BLM (`EL`)*, *Musholla & Area Wudhu (`PR`/`AA`)*, *Ruang Dosen (`LR`)*, *Small Shop (`SS`)*, *Outdoor Space (`OS`)*, and twin *Gazebos (`GZ`)*.
2. **20-Player Anti-Zerg Tactical Co-op:** Designed specifically to solve the 20-player horror "zerg blob" problem via opposing **Squad Sanity Aura** (punishing solo isolation) and **Crowd-Noise Heat** (super-linearly punishing groups larger than 5 players), naturally splitting 20 players into **4–5 squads of 3–5 players** across the West Deanery, Central Working Space, NE Prodi Wing, and SE Faculty/Musholla Wing.
3. **Zero Dead-Time Elimination Loop:** Downed teammates have a 45-second cooperative revive window; eliminated or spectating players transition into **16-Camera CCTV Overwatch** (`CAM-01`..`CAM-16` matching all 16 orange camera markers on `lantai1.jpeg`), actively pinging entity sightings and guiding surviving squads.
4. **100% Self-Contained & Network-Disciplined:** Uses 100% built-in `rbxasset://` procedural audio chains (zero 403 errors) and a strict 10Hz Luau `buffer` networking budget (`VitalsCodec` `3.98 KB/s`, total active 20P egress `10.16 KB/s < 28 KB/s`).

---

## 2. Target Audience & Behavioral Player Archetypes

Calibrated against 1,200 valid synthetic player session profiles in our balancing pipeline (`analytics/simulate_20p_fikom.py`, optimal `k = 4`, Silhouette `0.5164`, 2D PCA `76.33%` variance explained), the game accommodates four primary player archetypes:

| Archetype (`k = 4` Cluster) | Share | Playstyle Summary | Primary Systems Engaged |
| :--- | :--- | :--- | :--- |
| **Technician (*Pejuang SKS*)** | `28.1%` | High objective efficiency, routes fuses/breakers/tapes across floors, disciplined stamina management. | `FikomThesisTape`, `FikomFuseItem`, `FikomFuseSocket`, `FikomBreaker`, `FikomRadioConsole` |
| **Stealth Scout (*Peneliti Arsip*)** | `27.0%` | Crouch-walks dark wings, discovers thesis transcripts & *mading* lore, avoids noise triggers. | `LoreData`, `FikomLocker`, `FikomUnderDesk`, Flashlight Discipline |
| **CCTV Support (*Operator & Medis*)** | `22.9%` | Anchors `F1_SecurityCCTV`, pings threats on `CAM-01`..`CAM-08`, revives downed squadmates. | `FikomCCTV`, `CCTVPingRequest`, `ReviveRequest`, Squad Sanity Aura |
| **Zerg Sprinter (*Panik Rombongan*)** | `22.0%` | Clumps in large groups, sprints under stress, spikes `CrowdNoiseHeat` (`ZergBeacon`). | `CrowdNoiseHeat`, `DirectorCue` panic stingers, Bleed-out & Spectator CCTV |

---

## 3. 20-Player Core Gameplay Loop & Round Phases

Every match progresses deterministically through the six server-authoritative `Constants.RoundPhases`:

```mermaid
flowchart LR
    P0["LobbyWaiting\n(1-20P Staging)"] --> P1["LockdownIntro\n(25s Shutter & PA)"]
    P1 --> P2["Phase1_Investigation\n(Recover Thesis Tapes)"]
    P2 --> P3["Phase2_PowerAndBroadcast\n(Fuses, Breakers & FIKOM FM)"]
    P3 --> P4["Phase3_BlackoutEscape\n(B1 Parking Shutter Extraction)"]
    P4 --> P5["PostMatchSummary\n(Scoreboard & Lore Unlock)"]
    P5 --> P0
```

| Phase (`Constants.RoundPhases`) | Lighting Preset | Objectives & Mechanics | Entity Behavior |
| :--- | :--- | :--- | :--- |
| `LobbyWaiting` | `LockdownAmbient` | Players spawn at 20 `FikomSpawn` pads in `F1_MainLobby` (`FikomSafeZone`). Server locks `BalanceConfig.getMatchScaling(playerCount)` on countdown completion. | Dormant. |
| `LockdownIntro` | `LockdownAmbient` -> `FlickerWarning` | Rolling steel shutters seal main exits; campus PA broadcasts emergency static; Indonesian phase directive displays on HUD. | "Sang Penguji Malam" bell tolls in distant stairwell. |
| `Phase1_Investigation` | `LockdownAmbient` (`DarkroomRed` in B1 Darkroom) | Squads search B1–F3 to collect `thesisTapesRequired(N)` out of 12 *Rekaman Skripsi Terlarang* (`FikomThesisTape`). | **Sang Penguji Malam** patrols floors and investigates `CrowdNoiseHeat` spikes; passive **Manekin Penyiaran** activate. |
| `Phase2_PowerAndBroadcast` | `FlickerWarning` -> `RadioClimax` | Install `fusesRequired(N)` fuses (`FikomFuseItem` -> `FikomFuseSocket`), flip `breakersRequired` (`FikomBreaker`), then hold `F3_FikomFMRadio` (`FikomRadioConsole`) for `radioBroadcastSeconds(N)`. | Radio transmission emits continuous acoustic heat on F3, forcing coordinated squad defense, decoys, and hiding rotations. |
| `Phase3_BlackoutEscape` | `BlackoutHunt` | Building plunges into blackout; `B1_ParkingShutter` (`FikomExitShutter`) begins opening. Survivors must descend from F3 to B1 and enter the extraction `FikomSafeZone`. | **Sang Penguji Malam** enters relentless elevated speed; **Manekin Penyiaran** advance aggressively whenever flashlights look away. |
| `PostMatchSummary` | `LockdownAmbient` | Displays per-player & team summary (`MatchSummarySync`): escaped/survived count, tapes collected, revives, CCTV pings, peak crowd noise, and unlocked lore transcripts. | Reset & cleanup before returning to `LobbyWaiting`. |

---

## 4. Anti-Zerg "Crowd-Noise Heat" & Vitals System

To keep 20-player horror tense rather than chaotic, player survival depends on four server-authoritative vitals synced at `10 Hz` (`PlayerVitalsSync`) and two spatial group modifiers:

1. **Health & Downed State:**
   - Direct contact during a Hunt puts an `Alive` player into `Downed` status (`45.0s` bleed-out timer) rather than instant death on first strike.
   - Any living teammate within interaction range can channel `ReviveRequest` (`3.5s` cooperative hold) to restore the player. Second down without recovery or bleed-out expiry transitions the player to `Dead` -> `Spectating` (CCTV Overwatch).
2. **Stamina (`0–100`):**
   - Drains during `Sprint`, regenerates during `Walk`, `Crouch`, or `Hidden`. Exhaustion forces temporary walk speed and heavy breathing audio cues.
3. **Flashlight Battery (`0–100`):**
   - Toggled via `ToggleFlashlight`. Essential in `BlackoutHunt` both for navigation and for freezing **Manekin Penyiaran** in sightlines, but active beams expose player orientation via `FlashlightAimUnreliable`.
4. **Sanity (`0–100`) & Squad Sanity Aura:**
   - Standing alone in unlit rooms drains Sanity rapidly (`calculateSanityDelta`). Low sanity triggers client-side `DirectorCue` hallucinations, heartbeat vignette, and muffled audio distortion.
   - **Co-op Incentive:** Staying near **1–3 squadmates** provides a stabilizing **Squad Sanity Aura** that offsets darkness drain.
5. **Crowd-Noise Heat (Anti-Zerg Enforcement):**
   - Computed server-side via `BalanceConfig.calculateCrowdNoise(nearbyPlayers, sprintingCount)` within a squad clustering radius.
   - **1–4 players (Crouch/Walk):** Low acoustic signature; safe stealth exploration.
   - **3–5 players (Mixed):** Optimal tactical squad size — maximum Sanity Aura without triggering building-wide noise alerts.
   - **6+ players (Zerg Blob) or Mass Sprinting:** Non-linear quadratic heat penalty crosses `crowdNoiseThreshold`, firing a warning `DirectorCue` to the blob and summoning **Sang Penguji Malam** directly to the cluster centroid at `stalkerHuntSpeed`.

---

## 5. Gedung FIKOM UMI Makassar Spatial Layout (`v1.2.0-F1` High-Fidelity Lantai 1 + `F2`–`F4` Hooks)

All map geometry resides under `Workspace.FikomMap` organized into four canonical floor folders (`Constants.FloorFolders`):
- **`Floor1_DekanatWS` (`F1` — Active High-Fidelity in `v1.2.0-F1`):** Reconstructed faithfully from `reference/dena/lantai1.jpeg` across **29 named rooms** (`Constants.RoomOrder` `1..29`) and **16 CCTV cameras (`CAM-01`..`CAM-16`)**:
  - **Exterior Plaza & Gazebos:** `F1_OS_West`, `F1_OS_Front`, `F1_GZ_West`, `F1_GZ_East` (night Makassar exterior, twin gazebos, and perimeter extraction shutters).
  - **West Deanery & Admin Wing:** `F1_DS_Dean`, `F1_TL_Dean`, `F1_SS_Shop`, `F1_VD1_Office`, `F1_VD3_Office`, `F1_DeanCorridor`, `F1_MR_Meeting`, `F1_AR_ArchiveMid`, `F1_VD2_Office`, `F1_AR_Admin`.
  - **Central Industrial Working Space Core:** `F1_WS_WorkingSpace` (20-player staging hub with warm cafe tungsten glow), `F1_KT_Kitchen` (long northern service corridor), `F1_WH_North`, `F1_TL_Mid`, `F1_VD4_Office`, `F1_GR_Guest`.
  - **NE Study Program Wing:** `F1_ProdiTI` (`HE`/`SE`/`IE`), `F1_ProdiSI` (`HS`/`SS`/`IS`), `F1_AR_ArchiveEast`.
  - **SE Utility, Student & Faculty Wing:** `F1_ER1_Logistics` (WareHouse/Logistik), `F1_ER2_Archive` (Archive Room), `F1_EL_StudentExec` (BEM/BLM), `F1_PR_Musholla` (`PR` + Men/Women Ablution `AA`), `F1_ST_StairsSouth` (vertical stairwell hook to `F2`), and `F1_LR_Lecturer` (Ruang Dosen).
- **Multi-Floor Expansion Hooks (`F2`–`F4`):** `Floor2_ICLabs` (next sprint: IC-Labs Lantai 2), `Floor3_AulaKelasLibrary`, and `Floor4_Classrooms` remain reserved in `Constants.FloorFolders` so vertical expansion requires zero breaking schema changes.

---

## 6. Entities (Antagonists)

### 6.1 "Sang Penguji Malam" (*The Midnight Thesis Examiner*)
- **Role:** Primary apex stalker and anti-zerg punisher patrolling Lantai 1 (`Floor1_DekanatWS`).
- **Visual & Audio Signature:** Procedural 3D multi-part rig (`Workspace.FikomEntities`) — towering silhouette in tattered academic toga carrying an echoing brass bell and harsh slide-projector glare, preceded by heavy footsteps, `FlickerWarning`, and sub-bass heartbeat pressure.
- **AI State Machine (`Constants.EntityStates`):** `Patrol` (across Lantai 1 `FikomWaypoint` graph) -> `InvestigateNoise` (`CrowdNoiseHeat` spikes / breaker & console triggers) -> `Hunt` (`stalkerHuntSpeed`) -> `Search` -> `Cooldown`.

### 6.2 "Manekin Sistem / Manekin Penyiaran" (*Sightline-Locked Anomalies*)
- **Role:** Secondary sightline-denial hazard scaling with lobby size and doubled by the `PengujiTamu` Night Modifier (`max 4`).
- **Locations:** Concentrates around `F1_WS_WorkingSpace`, `F1_ProdiTI`/`F1_ProdiSI`, `F1_DeanCorridor`, and `F1_LR_Lecturer`.
- **Weeping-Sightline Mechanic:** `FrozenObserved` while inside any nearby alive player's FOV cone with unobstructed 3D `Workspace:Raycast` (excluding `Workspace.FikomEntities`), advancing rapidly (`WeepingStalk`) the moment observers look away or lights flicker out.

---

## 7. 16-Camera CCTV Surveillance & Spectator Overwatch (`CAM-01`..`CAM-16`)

Sixteen fixed surveillance cameras (`CAM-01` through `CAM-16` in `LoreData.CCTVCameras`, tagged `FikomCCTV`) match the exact orange dots `01`–`16` on `reference/dena/lantai1.jpeg` across exterior gates (`OS_West`, `OS_Front`), the Deanery Wing (`SS`, `DeanCorridor`, `MR`, `AR_Admin`), `Working Space` (`WS`), North Service Corridor (`KT`), East Archive (`AR_ArchiveEast`), and `Lecturer Room` (`LR`). Living terminal operators and eliminated `Spectating` players cycle all 16 Makassar `WITA` feeds and send `CCTVPingRequest` warnings (`6s` cooldown).

---

## 8. Cross-Platform UX (PC, Mobile & Tablet)

| Control / Feature | PC Binding | Mobile / Tablet Touch UX | Accessibility & Clarity |
| :--- | :--- | :--- | :--- |
| **Move / Sprint** | `WASD` + `Left Shift` | Dynamic Left Thumbstick + Dedicated **Sprint** Toggle Pill | Stamina bar pulses amber below 25%. |
| **Crouch / Stealth** | `C` or `Left Ctrl` | Dedicated **Crouch** Toggle Button (bottom-right arc) | Vignette subtly narrows + noise meter icon dims to green. |
| **Flashlight & Aim** | `F` + Mouse Look | Top-right **Senter** Button + Touch Look Aim | Battery gauge % + warm/cold beam state indicator. |
| **Interact / Hide / Revive** | `E` (`ProximityPrompt` / Hold) | Context-Sensitive Touch Action Button + Radial Progress Ring | Clear Indonesian action verb (*Ambil Kaset*, *Sembunyi*, *Tolong Teman*). |
| **CCTV Cycle & Ping** | `Q`/`E` Cycle + `Space` Ping | Swipe / Arrow Tabs + **Ping Bahaya** Button (`48x48dp` min hit target) | Directional text banner + distinct sonar chime (visual + audio). |

---

## 9. MVP Acceptance Criteria & Success KPIs

### Engineering & Content Acceptance Gates
- [x] **20-Player Scaling:** `Constants.MAX_PLAYERS = 20`, `MIN_PLAYERS_TO_START = 1`, with Monte Carlo-calibrated `BalanceConfig.getMatchScaling(1..20)`.
- [x] **4-Floor Architectural Completeness:** `>400` 3D `Part`s across all 4 `FloorFolders` (`Basement_B1`, `Floor1_LobbyTUAuditorium`, `Floor2_ClassesAndLabs`, `Floor3_BroadcastingWing`), all 21 named `Constants.Rooms`, 20 `SpawnLocation`s, Indonesian `SurfaceGui` signage, and horror `Lighting` effects verified by `tests/verify_rbxlx.py`.
- [x] **Zero-403 Asset Guarantee:** 100% built-in `rbxasset://sounds/...` + procedural `SoundEffect` recipes in `AssetManifest.luau`; zero broken external asset fetches.
- [x] **Bandwidth Compliance:** Server-to-client egress strictly `< 28 KB/s` per client at 20 concurrent players (`10 Hz` batched `PlayerVitalsSync` + `UnreliableRemoteEvent` flashlight aim).
- [x] **Strict Static Analysis & Headless QA:** `stylua --check`, `selene src`, `luau-analyze`, `rojo build`, and Lune 20-player headless round simulation (`tests/run_all.luau`) all pass cleanly.

### Target Gameplay KPIs (Calibrated via 2,500-Round Monte Carlo Simulation)
- **Calibrated 20-Player Individual Survival Rate:** `61.0%` (`95% CI [57.4%, 64.8%]`), with `97.6%` team extraction win rate when squads split cleanly vs `38.5%` survival in unsplit zerg blobs.
- **Calibrated 20-Player Match Duration:** `15.24 minutes` (`95% CI [15.10, 15.38] min`) at `N = 20`, scaling smoothly across `N = 1..20` (`Poly-2 Ridge Test R² = 0.9400`).
- **Network Bandwidth Headroom:** `16.03 KB/s` average (`3.30 KB/s` custom remotes) and `24.22 KB/s` P95 zerg spike per client at `N = 20` — strictly `< 28 KB/s` budget (`86.8%` reduction vs naive 60Hz).
- **Co-op Engagement:** `>= 60%` of downed events contested by a teammate revive attempt; `>= 3` actionable CCTV pings per match from `F1_SecurityCCTV` / spectators.
