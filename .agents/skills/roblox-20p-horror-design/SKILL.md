---
name: roblox-20p-horror-design
description: 20-player cooperative horror design guide for MALAM DI GEDUNG FIKOM covering anti-zerg Crowd-Noise Heat, 4-floor campus layout, monster AI, CCTV, and Indonesian atmosphere.
---

# Roblox 20-Player Horror Design

Use this skill when designing or modifying gameplay balance, map flow, monsters, objectives, or UI for **MALAM DI GEDUNG FIKOM**.

## Core Pillars

1. **4-Floor Gedung FIKOM Layout**:
   - `B1` (`Basement_B1`): `B1_Archive`, `B1_Darkroom`, `B1_Electrical`, `B1_CanteenMusholla`, `B1_ParkingShutter`
   - `F1` (`Floor1_LobbyTUAuditorium`): `F1_MainLobby`, `F1_TataUsaha`, `F1_Auditorium`, `F1_SecurityCCTV`, `F1_Corridor`, `F1_Restroom`
   - `F2` (`Floor2_ClassesAndLabs`): `F2_Classroom201`, `F2_Classroom202`, `F2_Classroom203`, `F2_MultimediaLab`, `F2_ThesisDefenseRoom`, `F2_VoidBalcony`
   - `F3` (`Floor3_BroadcastingWing`): `F3_TVGreenScreenStudio`, `F3_MasterControlRoom`, `F3_FikomFMRadio`, `F3_EmergencyStair`
2. **Anti-Zerg Crowd-Noise Heat**: Discourage >5-player blobs by escalating local noise heat when players crowd, sprint, or stack lights. Direct "Sang Penguji Malam" toward high-heat wings so squads split organically across B1–F3.
3. **Scaling Across N = 1..20**: Always derive objective counts, timers, speeds, and sanity parameters from `BalanceConfig.getMatchScaling(playerCount)` so solo QA runs and 20-player lobbies both play smoothly.
4. **Dual Threats**:
   - *Sang Penguji Malam*: acoustic/heat-driven hunter patrolling corridors and responding to breakers, doors, and radio broadcasts.
   - *Manekin Penyiaran*: gaze-reactive threat near broadcast/studio spaces using server-validated dot-product sight checks.
5. **No Dead-Time Loop**: Downed players have bleed-out and revive windows; eliminated players switch to CCTV viewing with rate-limited tactical pings.
6. **Network & Mobile Discipline**: Batch replication at <= 10Hz (`< 28 KB/s` per client), keep flashlight aim on `UnreliableRemoteEvent`, preserve readable shadow detail for mobile screens, and use authentic Indonesian campus signage.
