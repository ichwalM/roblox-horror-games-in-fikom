# Product Requirements Document (PRD): MALAM DI GEDUNG FIKOM

> **Project Code:** `FikomHorror20P`  
> **Platform:** Roblox (PC, Mobile, Tablet — Cross-Platform Cooperative Multiplayer)  
> **Capacity:** 1–20 Players per Server Instance (`Constants.MAX_PLAYERS = 20`, `Constants.MIN_PLAYERS_TO_START = 1`)  
> **Setting:** Gedung Fakultas Ilmu Komunikasi (FIKOM) — 4 Levels (`B1`, `F1`, `F2`, `F3`), ~124,000 sq studs  
> **Document Owner:** Product Manager & Chief Architect (`pm`)

---

## 1. Executive Summary & Vision

**"MALAM DI GEDUNG FIKOM"** (*Night at the Faculty of Communication Sciences Building*) is a 20-player cooperative Indonesian university survival horror experience on Roblox. Trapped inside a sprawling, brutalist-tropical four-level campus building at **23:45 WIB** during a torrential monsoon storm and anomalous campus lockdown, up to 20 students (*mahasiswa lembur*) must self-organize into small tactical squads, investigate 12 forbidden thesis recordings (*Rekaman & Berkas Skripsi Terlarang*), restore emergency electrical power, transmit an SOS distress signal from **Studio Radio FIKOM FM**, and survive a full-building blackout descent to the **Basement B1 Parking Shutter**.

### Core Design Pillars
1. **Authentic Indonesian Campus Horror:** Grounded in recognizable Indonesian university spaces — *Loket Tata Usaha (TU)*, *Ruang Sidang Skripsi*, *Kantin Malam & Musholla B1*, *Kamar Gelap Fotografi*, *Mading Kampus*, *Lab Multimedia*, *Studio Green Screen TV*, and *Studio FIKOM FM*.
2. **20-Player Anti-Zerg Tactical Co-op:** Designed specifically to solve the 20-player horror "zerg blob" problem via opposing **Squad Sanity Aura** (punishing solo isolation) and **Crowd-Noise Heat** (super-linearly punishing groups larger than 5 players), naturally splitting 20 players into **4–5 squads of 3–5 players** across 4 floors.
3. **Zero Dead-Time Elimination Loop:** Downed teammates have a 45-second cooperative revive window; eliminated or spectating players transition into **CCTV Overwatch** (`CAM-01`..`CAM-08`), actively pinging entity sightings and guiding surviving squads.
4. **100% Self-Contained & Network-Disciplined:** Uses 100% built-in `rbxasset://` procedural audio chains (zero 403 errors) and a strict 10Hz batched networking budget (`< 28 KB/s` server egress per client at 20 concurrent players).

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

## 5. Gedung FIKOM 4-Floor Spatial Layout (~124,000 sq studs)

All map geometry resides under `Workspace.FikomMap` organized into four canonical floor folders (`Constants.FloorFolders`) and **21 named rooms** (`Constants.Rooms`), interconnected by main central stairs, a vertical void atrium (`F2_VoidBalcony` overlooking `F1_MainLobby`), and the east emergency stairwell (`F3_EmergencyStair` down to `B1`).

```mermaid
flowchart TD
    subgraph F3["Floor 3: Floor3_BroadcastingWing"]
        F3A["F3_TVGreenScreenStudio"] --- F3B["F3_MasterControlRoom"]
        F3B --- F3C["F3_FikomFMRadio (SOS Console)"]
        F3C --- F3D["F3_EmergencyStair"]
    end

    subgraph F2["Floor 2: Floor2_ClassesAndLabs"]
        F2A["F2_Classroom201"] --- F2F["F2_VoidBalcony"]
        F2B["F2_Classroom202"] --- F2F
        F2C["F2_Classroom203"] --- F2D["F2_MultimediaLab"]
        F2D --- F2E["F2_ThesisDefenseRoom (Ruang Sidang)"]
    end

    subgraph F1["Floor 1: Floor1_LobbyTUAuditorium"]
        F1A["F1_MainLobby (20 Spawns)"] --- F1E["F1_Corridor (Mading)"]
        F1E --- F1B["F1_TataUsaha (Loket TU)"]
        F1E --- F1C["F1_Auditorium"]
        F1E --- F1D["F1_SecurityCCTV (8 Monitors)"]
        F1E --- F1F["F1_Restroom"]
    end

    subgraph B1["Basement: Basement_B1"]
        B1A["B1_Archive (Gudang Skripsi)"] --- B1C["B1_Electrical (Main Panel)"]
        B1B["B1_Darkroom (Kamar Gelap #8B0000)"] --- B1C
        B1C --- B1D["B1_CanteenMusholla"]
        B1D --- B1E["B1_ParkingShutter (Final Exit)"]
    end

    F3D ==> F2F
    F2F ==> F1A
    F1E ==> B1C
    F3D -. "Emergency Descent" .-> B1E
```

### Floor-by-Floor Gameplay Role
- **Basement (`Basement_B1`):** Claustrophobic concrete & rusted archive shelving. Houses the main breaker bank (`B1_Electrical`), crimson-lit photography darkroom (`B1_Darkroom`, `#8B0000`), old thesis storage (`B1_Archive`), night canteen/prayer room (`B1_CanteenMusholla`), and the final escape gate (`B1_ParkingShutter`).
- **Floor 1 (`Floor1_LobbyTUAuditorium`):** Terrazzo cream tile & dark teak woodwork. Contains the 20-player spawn hub (`F1_MainLobby`), administrative counter (`F1_TataUsaha`), tiered lecture hall (`F1_Auditorium`), central *mading* hallway (`F1_Corridor`), restrooms (`F1_Restroom`), and the physical 8-feed surveillance hub (`F1_SecurityCCTV`).
- **Floor 2 (`Floor2_ClassesAndLabs`):** Aged academic plaster & slate lab flooring. Features three lecture rooms (`F2_Classroom201`–`203`) rich in `FikomUnderDesk` & `FikomLocker` hiding spots, computer rows (`F2_MultimediaLab`), the high-lore *Ruang Sidang Skripsi* (`F2_ThesisDefenseRoom`), and the atrium overlook (`F2_VoidBalcony`).
- **Floor 3 (`Floor3_BroadcastingWing`):** Acoustic charcoal foam & `#00B140` chroma-key green screen studio (`F3_TVGreenScreenStudio`), broadcast switcher room (`F3_MasterControlRoom`), the climax holdout room (`F3_FikomFMRadio`), and the vertical escape route (`F3_EmergencyStair`).

---

## 6. Entities (Antagonists)

### 6.1 "Sang Penguji Malam" (*The Midnight Thesis Examiner*)
- **Role:** Primary building-wide apex stalker and anti-zerg punisher.
- **Visual & Audio Signature:** Towering gaunt figure in tattered academic toga carrying an echoing brass bell and casting a harsh overhead slide-projector beam. Preceded by rhythmic heavy footsteps, fluorescent light flicker (`FlickerWarning`), and sub-bass heartbeat pressure.
- **AI State Machine (`Constants.EntityStates`):**
  - `Patrol`: Traverses `FikomWaypoint` graph across B1–F3 at `stalkerPatrolSpeed(N)`.
  - `InvestigateNoise`: Triggered when any squad's `CrowdNoiseHeat` exceeds alert threshold or a fuse/radio event fires; pathfinds toward the acoustic origin.
  - `Hunt`: Triggered by line-of-sight or severe zerg noise (`>5` players); pursues at `stalkerHuntSpeed(N)`. Entering `FikomLocker` or `FikomUnderDesk` out of direct line-of-sight breaks pursuit during `Search`.
  - `Search` & `Cooldown`: Sweeps nearest hiding waypoints before returning to `Patrol` so squads have fair counterplay windows.

### 6.2 "Manekin Penyiaran" (*Broadcasting Mannequins*)
- **Role:** Secondary sightline-denial hazard scaling with lobby size (`mannequinCount(N)`).
- **Locations:** Concentrated around `F3_TVGreenScreenStudio`, `F2_MultimediaLab`, `F1_Auditorium`, and `B1_Darkroom`.
- **Weeping-Sightline Mechanic:**
  - `FrozenObserved`: Completely motionless while inside any nearby alive player's forward view cone (when room lights are active or an active flashlight beam hits within range).
  - `WeepingStalk`: The instant all observers look away, blink during a `FlickerWarning` pulse, or lose power in `BlackoutHunt`, the mannequin glides rapidly toward the nearest isolated student, dealing heavy Sanity shock and physical damage on contact.
- **Co-op Synergy:** Encourages two-player buddy movement — one player watches/illuminates the mannequin while the other repairs a `FikomFuseSocket` or operates `FikomRadioConsole`.

---

## 7. CCTV Surveillance & Spectator Overwatch

Eight fixed surveillance cameras (`CAM-01` through `CAM-08` in `LoreData.CCTVCameras`, tagged `FikomCCTV`) cover critical chokepoints from `B1_Archive` up to `F3_FikomFMRadio`:

1. **In-World Operator (`F1_SecurityCCTV`):** Living players interacting with the security desk can view camera status and broadcast tactical `CCTVPingRequest` alerts.
2. **Eliminated Player Overwatch (`Spectating`):** Players who bleed out transition seamlessly into the CCTV & squad spectator feed. They retain full `CCTVPingRequest` capability (subject to server-enforced `CCTV_PING_COOLDOWN_SEC` via `RateLimiter`), placing a temporary 3D/HUD warning marker for living teammates when spotting an entity or uncollected objective.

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
