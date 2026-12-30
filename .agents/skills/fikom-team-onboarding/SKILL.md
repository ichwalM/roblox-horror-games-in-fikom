---
name: fikom-team-onboarding
description: Complete team onboarding, live context bootstrap, role ownership map, architectural guardrails, and v1.2+ task backlog for MALAM DI GEDUNG FIKOM (20-player cooperative Indonesian university Roblox horror game). Activate whenever a teammate or AI agent opens this repo, asks to understand the project, check progress/status, pick a task, run a parallel/swarm sprint, resume after a pause/quota limit, or develop v1.2+ features (lanjutkan pengembangan, pahami konteks project, apa yang harus dikerjakan).
---

# MALAM DI GEDUNG FIKOM — Team Onboarding & Context Skill

Use this skill as the **entry point** whenever you join or resume work on **MALAM DI GEDUNG FIKOM** (20-player cooperative Indonesian university survival horror game on Roblox, built with Rojo 7.8, strict Luau, Lune headless simulation, Selene, and StyLua).

## 1. 60-Second Context Bootstrap (Run First!)

Before editing **any** file, run these reads/checks so you start from exact ground truth instead of guessing:

1. **Check Git state & recent commits:**
   ```bash
   git status -sb && git log -8 --oneline
   ```
2. **Read latest progress, SHAs & quota checkpoints:**
   - `docs/PROGRESS_LOG.md` (single source of truth for completed milestones, active branch SHAs, known backlog, and any quota-limit pause state)
3. **Read locked shared contracts (mandatory before touching `src/`):**
   - `docs/SHARED_CONTRACTS.md` (Sections 1–5 cover all `v1.0.0` + `v1.1.0` APIs & wire formats)
   - `src/Shared/Constants.luau` (Floors, Rooms, Tags, Remotes, RoundPhases, NightModifiers, LightingEffectNames, PlayerAttributes)
   - `src/Shared/Types.luau` (all exported `--!strict` payload & domain types)
4. **Verify local CLI toolchain (defined in `rokit.toml`):**
   ```bash
   for cmd in rojo luau luau-analyze selene stylua lune python3; do
     command -v "$cmd" >/dev/null && echo "$cmd: OK" || echo "$cmd: MISSING"
   done
   ```

> If the teammate hasn't specified which role or feature to work on yet, summarize the current state from `docs/PROGRESS_LOG.md` and ask which role/pillar from **Section 4** they want to take on before modifying production files.

---

## 2. Current Baseline & Active Roadmap (`v1.5.1` -> `v2.0.0` Fase 1)

- **Active Focus (`Fase 1 — Grafik Realistis & Hantu Ultra-Seram`, Build Pelan-Pelan Maksimal):**
  - High-fidelity 1:1 **FIKOM UMI Makassar Lantai 1 (`Floor1_DekanatWS`)**: `29` rooms, `1,562+` BaseParts including 4-story cantilevered exterior facade (`ExteriorFacade_Floors2to4`), dark marble Working Space, red brick lobby walls, `16` WITA CCTVs (`CAM-01`..`CAM-16`), `20` spawns, `28` lockers, `12` under-desks, `5` coding terminals, `3` clue boards, and structural hooks `Floor2_ICLabs` / `Floor3_AulaKelasLibrary` / `Floor4_Classrooms`.
  - **Current Sprint Goal (`v2.0.0` Fase 1):** Upgrade visual realism (PBR campus lighting, volumetric dust/sparks/spotlights, creepy weathered corridor detail, glowing CRT/error screens) AND overhaul ghost rigs (`EntityRigBuilder.luau`) + 3D jumpscares (`Jumpscare3DController.luau`) + audio terror (`AssetManifest` + `HorrorAtmosphereController`) so both look truly realistic and terrifying — with zero half-baked placeholders!
  - **Next Sprint Goal (`v2.0.0` Fase 2):** 4-Act Story Mode (*Tragedi Skripsi 1998*), randomized question banks per level, sequential door/terminal locking, and Normal vs True Ending (`>= 6/12` Thesis Tapes).
- **Verified CI Baseline:** `stylua` `0` diffs, `selene src` `0` warnings, **`35/35` Lune tests PASS**, `VitalsCodec` `3.98 KB/s @ 10Hz`, total active 20P egress `10.14 KB/s` (`< 28 KB/s`), `verify_rbxlx.py` PASS.
  - Two procedural 3D animated entities in `Workspace.FikomEntities`: **Sang Penguji Malam** (multi-floor BFS + FSM) and **Manekin Penyiaran** (Weeping-Angel FOV dot-product + 3D raycast occlusion freeze)
  - **Binary `VitalsCodec.luau` (Luau `buffer`):** `6B` header + `20B/player` = **`3.98 KB/s @ 10Hz`** per client (**-79.5%** vs v1.0.0 `19.42 KB/s`), full active 20P match egress **`10.16 KB/s`** (well under `< 28 KB/s` cap)
  - **Persistent `ProfileService.luau` + `ProfileSync` + HUD Lore Gallery:** `DataStoreService` (`pcall` + retry + offline fallback) persisting 12 *Rekaman & Berkas Skripsi Terlarang*
  - **5 Night Modifiers (*Jadwal Sidang Acak*):** `NormalLockdown`, `HujanBadaiPetir`, `PemadamanSektorF2`, `PengujiTamu`, `SiaranCepat`
  - **24 zero-403 `rbxasset://sounds/...` procedural DSP audio recipes** + responsive PC/Mobile Indonesian HUD (`HudBuilder.luau`) + 8-camera CCTV Overwatch (`CAM-01`..`CAM-08`)
- **Automated QA:** **`32/32` headless Lune tests PASSED** (`0` runtime errors), `stylua --check src tests` (`0` diffs), `selene src` (`0` errors / `0` warnings).

---

## 3. Codebase Map & Strict Role Ownership

Work in **one role's scope at a time** (and when running multiple teammates or agents in parallel, isolate each in its own `git worktree` on `feat/<role>-<topic>` — **never** have two agents edit the same file):

| Role | Branch Pattern | Exclusive Paths Owned | Primary Docs / Contracts |
| :--- | :--- | :--- | :--- |
| **`pm`** (PM & Architect) | `feat/pm-*` | `docs/{PRD,ARCHITECTURE,SHARED_CONTRACTS,MEETING_MINUTES,PROGRESS_LOG}.md`, `src/Shared/{Types,Constants}.luau` | Lock contracts & record checkpoints |
| **`map-builder`** (3D World) | `feat/map-*` | `tools/generate_fikom_world.py`, `src/Workspace/FikomBuilding.rbxmx`, `src/Lighting/HorrorEffects.rbxmx`, `src/Shared/MapLayout.luau`, `src/Server/MapControllers/*`, `docs/map_blueprints/*`, `tools/preview/*` | Regenerate `.rbxmx` via Python script! |
| **`gameplay-dev`** (Server & AI) | `feat/server-*` | `src/Server/init.server.luau`, `src/Server/Services/*` (`PlayerStateService`, `ObjectiveService`, `DirectorService`, `EntityAIService`, `EntityRigBuilder`, `RoundManager`, `ProfileService`) | Authoritative server & AI logic |
| **`net-ui-dev`** (Net, Client & UI) | `feat/client-*` | `src/Shared/Net/*` (`Remotes`, `RateLimiter`, `VitalsCodec`), `src/Client/init.client.luau`, `src/Client/Controllers/*`, `src/Client/UI/HudBuilder.luau` | Remotes, buffer codec, HUD & SFX |
| **`data-analyst`** (Balance & ML) | `feat/data-*` | `analytics/*`, `docs/DATA_ANALYSIS_REPORT.md`, `src/Shared/BalanceConfig.luau` | Monte Carlo balancing & bandwidth |
| **`resource-scout`** (Audio & Lore) | `feat/lore-*` | `docs/RESOURCE_CATALOG.md`, `src/Shared/AssetManifest.luau`, `src/Shared/LoreData.luau` | Zero-403 audio, palettes & lore |
| **`devops`** (CI & Tooling) | `feat/devops-*` | `default.project.json`, `rokit.toml`, `stylua.toml`, `selene.toml`, `roblox.yml`, `.luaurc`, `Makefile`, `scripts/ci_verify.sh`, `.github/workflows/ci.yml`, `AGENTS.md`, `.agents/skills/*` | Toolchain, CI & workspace rules |
| **`qa-lead`** (QA & Integration) | `main` (merge gate) | `tests/{mock_roblox,run_all}.luau`, `tests/verify_rbxlx.py`, `docs/QA_TEST_REPORT.md`, `README.md` | **Never edit `src/`!** Report bugs to owners |

### Parallel / Git Worktree Workflow
```bash
git worktree add -B feat/<role>-<topic> .worktrees/<role> main
# ...work, lint, test, and commit strictly inside .worktrees/<role>...
# QA merges back on main with: git merge --no-ff feat/<role>-<topic>
```
Remember to clean up merged worktrees with `git worktree remove --force .worktrees/<role>`.

---

## 4. What To Work On Next (`v1.2.0` Actionable Backlog)

Pick one cohesive vertical slice at a time; update `docs/SHARED_CONTRACTS.md`, `Types.luau`, and `Constants.luau` **first** if adding new remotes, tags, attributes, or modifier IDs:

### Pillar A — Visual, Interior Detail, Cutscenes & Mobile Settings (Highest Player Impact)
- **Rich Indonesian FIKOM Interiors** (`tools/generate_fikom_world.py` -> regenerate `.rbxmx`): tiered auditorium seating, TV studio camera rigs & cables, torn mading posters, stacked thesis papers on lecturer desks, basement puddles/dust particles, richer material contrast.
- **3D Jumpscare & Phase Cutscenes** (`src/Client/Controllers/HorrorAtmosphereController.luau` + `src/Server/Services/RoundManager.luau`): lobby lockdown gate intro shot, VHS-distorted *Sang Penguji Malam* catch camera, Phase 3 shutter-opening pan.
- **In-Game Settings Menu** (`src/Client/UI/HudBuilder.luau` + `HorrorAtmosphereController.luau`): Brightness/Gamma slider, Master/SFX/Ambient volume, and *Low Graphics Mode* toggle for mobile devices in 20P lobbies.

### Pillar B — 20-Player Co-op Depth & Replayability
- **Selectable Student Roles (Lobby)** (`Types.luau`, `Constants.luau`, `PlayerStateService.luau`, `ObjectiveService.luau`, `HudBuilder.luau`): *Kameramen FIKOM* (camera flash stun), *Teknisi Siaran/MCR* (`+30%` breaker/radio speed), *Medis UKM PMR* (`2.0s` revive + 1x P3K), *Penjelajah/Mapala* (longer battery + objective ping).
- **Tactical Items & Building Interactions:** spare batteries, dropped *Glowstick* trail markers, cross-floor *Walkie-Talkie* quick ping, temporary classroom door barricade, and functional **Lift Tua FIKOM** (risk of mid-floor power cut).
- **3rd Entity (CCTV / Darkroom Anomaly):** shadow entity visible primarily on `CAM-01`..`CAM-08` night-vision or `B1_Darkroom` crimson light, making CCTV Overwatch essential.

### Pillar C — Lobby, Progression & Roblox Publish Readiness
- **Pre-Round Lobby & Difficulty Tiers:** global `OrderedDataStore` leaderboard (Most Escapes, Fastest Run, Most Revives), player voting for Night Modifiers, and difficulty presets (*Normal*, *Lembur Tengah Malam*, *Sidang Terbuka Hardcore*).
- **Roblox Badges & Cosmetics:** `BadgeService` integration in `ProfileService.luau`, flashlight skins, and *KTM FIKOM* player card titles.
- **Live Roblox Studio Playtest Calibration:** verify R15/R6 door clearances, stair climb smoothness, locker camera angles, mobile touch ergonomics, and `Workspace.StreamingEnabled` tuning with `20` players (*Game Settings -> Places -> Max Players = 20*).

---

## 5. Non-Negotiable Technical Guardrails

1. **Strict Luau (`--!strict`):** Every production `.luau` file under `src/` MUST start with `--!strict`. Keep shared types in `src/Shared/Types.luau` and magic strings in `src/Shared/Constants.luau`.
2. **Server Authority & Anti-Exploit:** Validate `typeof(...)`, finite numbers (`x == x and math.abs(x) < math.huge`), alive/hidden state, server distance (`<= 12` studs), and token-bucket `RateLimiter` on every client-to-server remote. Clean up all connections & tables on `Players.PlayerRemoving`.
3. **20-Player Network Budget:** Keep `PlayerVitalsSync` via binary `VitalsCodec` (`< 6.00 KB/s` per client @ `10 Hz`) and total active egress `< 28.00 KB/s` per client. Use `UnreliableRemoteEvent` (`FlashlightAimUnreliable`) for cosmetic vectors.
4. **Zero-403 Assets:** Only use verified built-in `rbxasset://sounds/...` audio paths + procedural DSP (`PitchShift`, `Reverb`, `Distortion`, `Equalizer`). Never commit unverified external asset IDs.
5. **Rojo 7.8.1 `.rbxmx` Rule:** `.rbxmx` files **must have exactly one top-level `<Item>`**. Never hand-edit `src/Workspace/FikomBuilding.rbxmx` or write proprietary binary `AttributesSerialize` blobs — modify `tools/generate_fikom_world.py` and re-run it; let `PropBinder.luau` set runtime attributes.
6. **Live-Studio Safety Patterns (Learned in `v1.0.0` Audit):**
   - Always use `ReplicatedStorage:WaitForChild("Shared")` (never dot-index `ReplicatedStorage.Shared.*` in server binders/client scripts).
   - Keep `HumanoidRootPart.Anchored = true` while `Hidden` and restore `false` on exit/down/dead/reset/`PlayerRemoving`.
   - Manage `Lighting` post-effects directly under `Lighting` via `Constants.LightingEffectNames` — **never** touch `FikomCCTVNightVision`.
   - Keep `FlashlightController` initial state aligned with server (`false`).
   - Use `task.spawn`/`task.defer`/`task.delay`/`task.wait` (never deprecated globals).
7. **Quota / Token Limit Checkpoint Rule:** Whenever quota/token approaches limit (`<= 15%`), hits a rate/capacity pause, or you finish a wave/milestone, immediately:
   - Append exact task progress ("task sudah sampai mana") to `docs/PROGRESS_LOG.md` (timestamp WITA, quota %, branch, commit SHA, verified checks, pending tasks, exact resume command).
   - Commit safe work cleanly (`git add` + `git commit`).
   - Push to remote (`git push`) before pausing/stopping.

---

## 6. Verification Gate (Definition of Done)

Every task is **not done** until the full 6-stage CI script exits `0` and `git status` is clean:

```bash
bash scripts/ci_verify.sh
```

What it verifies:
1. `stylua --check src tests` (`0` diffs; tabs width 4, col width 100, Unix LF)
2. `selene src` (`0` errors, `0` warnings using offline `roblox.yml`)
3. `rojo sourcemap default.project.json -o sourcemap.json` + `luau-analyze --mode=strict`
4. `lune run tests/run_all.luau` (`32/32+` headless 20P tests passing, `< 6 KB/s` `VitalsCodec` gate)
5. `rojo build` -> `build/FikomHorror20P.rbxl` & `build/FikomHorror20P.rbxlx`
6. `python3 tests/verify_rbxlx.py` (4-floor part counts, 20 spawns, Indonesian signs, tags, Lighting effects, script count)

Always update `docs/PROGRESS_LOG.md` (and `docs/QA_TEST_REPORT.md` when adding tests) before finishing a milestone.

---

## 7. Related Workspace Skills

Read the matching specialist skill alongside this one:
- `.agents/skills/roblox-20p-horror-design/SKILL.md` — Gameplay balance, Crowd-Noise Heat, 4-floor design, AI entities, CCTV, Indonesian horror tone.
- `.agents/skills/roblox-rojo-workflow/SKILL.md` — Rojo 7.8 build/serve commands, CLI toolchain, worktree workflow.
- `.agents/skills/roblox-qa-simulation/SKILL.md` — Lune `MockRoblox` harness, adding tests, `.rbxlx` audit rules.
