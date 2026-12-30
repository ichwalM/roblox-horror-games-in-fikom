---
name: roblox-20p-horror-design
description: 20-player cooperative horror design guide for MALAM DI GEDUNG FIKOM covering anti-zerg Crowd-Noise Heat, 4-floor campus layout, monster AI, CCTV, and Indonesian atmosphere.
---

# Roblox 20-Player Horror Design

Use this skill when designing or modifying gameplay balance, map flow, monsters, objectives, or UI for **MALAM DI GEDUNG FIKOM**.

## Core Pillars (`v2.0.0` FIKOM UMI Makassar)

1. **Authentic 4-Floor FIKOM UMI Makassar Architecture**:
   - `F1` (`Floor1_DekanatWS`, Active High-Fidelity): 29 canonical rooms (`F1_OS_West`, `F1_OS_Front`, `F1_GZ_West`, `F1_GZ_East`, `F1_DS_Dean`, `F1_WS_WorkingSpace`, `F1_ER1_Logistics`, `F1_ER2_Archive`, `F1_PR_Musholla`, `F1_LR_Lecturer`, etc.) + exterior 4-story cantilevered facade.
   - `F2` (`Floor2_ICLabs`), `F3` (`Floor3_AulaKelasLibrary`), `F4` (`Floor4_Classrooms`): structural hooks reserved for subsequent focused waves.
2. **Build Pelan-Pelan Tapi Maksimal (Maximum Visual & Horror Realism)**:
   - Leverage capable desktop GPU hardware (`GlobalShadows = true`, layered atmospheric fog, realistic marble/brick/concrete roughness & reflectance, localized spotlights, dust motes, exposed hanging wires, bloody/aged horror decals, emergency strobe cones) without hurting smooth 20P performance.
   - Make ghosts genuinely terrifying & uncanny (`Sang Penguji Malam` gaunt elongated corpse-lecturer + articulated clawed fingers, sunken hollow sockets, pale cracked skull, tattered academic toga; `Manekin Sistem` fractured porcelain/fiberglass test dummy with asymmetrical twisted spine & head-snap poses).
3. **4-Act Story Progression (*Tragedi Skripsi 1998* — Fase 2)**:
   - Bab 1 (Multiple Choice, `WS`/Dekanat) -> Bab 2 (Code Blocks + Co-op Clue, `Prodi`/`ER1`) -> Bab 3 (Free Typing / Debugging + Stabilizer Breakers/Fuses, `LR`/`EL`) -> Bab 4 (Final Skripsi 1998 Compile in `ER2`) + Normal Ending vs True Ending (`>= 6/12` Thesis Tapes).
4. **Anti-Zerg Crowd-Noise Heat & Scaling (`N = 1..20`)**: Discourage >5-player blobs via `CrowdNoiseHeat` + `SquadSanityAura`, always deriving scaling from `BalanceConfig.getMatchScaling(playerCount)`.
5. **No Dead-Time Loop & Network Discipline**: Downed teammates have 45s revive windows; spectators operate 16 WITA CCTV cameras (`CAM-01`..`CAM-16`). Keep `PlayerVitalsSync` `< 6 KB/s` (`VitalsCodec`) and total active 20P egress `< 28 KB/s`.
