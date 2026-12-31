# MALAM DI GEDUNG FIKOM — Agent Guidelines

Welcome to **MALAM DI GEDUNG FIKOM**, a 20-player cooperative Indonesian university survival horror game built in Roblox using Rojo 7.8, strict Luau, Lune headless simulation, Selene, and StyLua.

## Team Onboarding Skill (Start Here!)

At the start of any session (or when a teammate/agent joins the repo), **immediately read**:
- `docs/README.md` — active vs historical documentation index & quick file lookup.
- `CONTRIBUTING.md` — GitHub contributor setup, PR checklist & module ownership.
- `.agents/skills/fikom-team-onboarding/SKILL.md` — `v2.1.0` snapshot, 60-second context bootstrap, role ownership map, active backlog, Studio guardrails & Definition of Done.

Specialist workspace skills under `.agents/skills/`:
- `fikom-team-onboarding` — Project context bootstrap, status, role map & `v1.2+` backlog
- `roblox-20p-horror-design` — Anti-zerg Crowd-Noise Heat, 4-floor layout, AI, CCTV & atmosphere
- `roblox-rojo-workflow` — Rojo 7.8 build/serve, CLI toolchain & worktree steps
- `roblox-qa-simulation` — Lune 20P `MockRoblox` simulation & `.rbxlx` verification

## Source of Truth & Architecture

- **Shared Contracts**: Always read `docs/SHARED_CONTRACTS.md`, `src/Shared/Types.luau`, and `src/Shared/Constants.luau` before modifying gameplay, map, networking, or UI code.
- **Rojo Mapping (`default.project.json`)**:
  - `src/Shared` -> `ReplicatedStorage.Shared`
  - `src/Server` -> `ServerScriptService.Server`
  - `src/Client` -> `StarterPlayer.StarterPlayerScripts.Client`
  - `src/Workspace` -> `Workspace.FikomMap` (`$ignoreUnknownInstances: true`)
  - `src/Lighting` -> `Lighting` (`$ignoreUnknownInstances: true`)
  - `SoundService` -> configured with `AmbientReverb = "Auditorium"`, `RolloffScale = 1.15`
- **4 Floors**: `F1` (`Floor1_DekanatWS`, Active High-Fidelity), `F2` (`Floor2_ICLabs`, Hook Ready), `F3` (`Floor3_AulaKelasLibrary`, Hook Ready), `F4` (`Floor4_Classrooms`, Hook Ready).

## Visual Quality, Horror Realism & Iterative Build Standard (`v2.1.0`)

1. **Zero Half-Baked Work ("Build Pelan-Pelan Tapi Maksimal di Satu Fitur"):** Never ship rushed placeholder visuals or half-finished mechanics. Focus deeply on **one feature wave at a time** until visual fidelity, horror atmosphere, audio, and 36+ QA checks pass cleanly in live Roblox Studio:
   - **Selesai (`v2.0.0-Fase1` & `v2.1.0`):** Grafik Realistis & Pencahayaan Horor Navigable (`2,091` BaseParts, `80` SurfaceGuis, lampu darurat & pemandu kusen pintu/koridor, rig hantu `104`/`84` BaseParts + 3D jumpscare `79` BaseParts) serta kerangka **10 Chapter (`ChapterData.luau`)** dengan HUD awal Chapter 1–2 yang ringkas dan bebas tumpang tindih.
   - **Aktif Berikutnya:** Pendalaman gameplay, cerita & interaksi detail **Chapter 2–10** secara bertahap (serta ekspansi bertahap ke `Floor2_ICLabs` saat siap).
2. **Realistic Horror Entities & Lighting:** Exploit capable GPU hardware (`GlobalShadows = true`, calibrated hero shadow lights `<= 10`, localized volumetric beams/spots, flickering fluorescent tubes, grime/crack/cable campus horror clutter, dark wet/marble specular reflections) and sculpt unsettling, non-blocky 3D ghost rigs (`EntityRigBuilder.luau` + `Jumpscare3DController.luau`) with eerie posture twitches, sunken eyes, tattered cloth strips, skeletal proportions, and multi-layered sub-bass + glitch stingers.

## Coding Standards

1. **Strict Luau**: Start every `.luau` file in `src/` with `--!strict`. Keep types exported from `src/Shared/Types.luau`.
2. **Server Authority**: Never trust client-supplied positions, inventory, damage, objective progress, or revives. Validate types, finite numbers (`x == x and math.abs(x) < math.huge`), distances, life state, and rate limits on every `RemoteEvent`.
3. **10Hz Network Budget**: Keep `PlayerVitalsSync` encoded via binary Luau `buffer` (`src/Shared/Net/VitalsCodec.luau`, `< 6 KB/s` per client for 20P) and total active egress `< 28 KB/s` per client. Use `UnreliableRemoteEvent` (`FlashlightAimUnreliable`) for high-frequency cosmetic vectors.
4. **Zero-403 Assets**: Use verified built-in `rbxasset://sounds/...` audio paths with procedural sound effects (`PitchShiftSoundEffect`, `ReverbSoundEffect`, `DistortionSoundEffect`, `EqualizerSoundEffect`) rather than unverified external asset IDs.
5. **Formatting & Linting**: Tabs (width 4), column width 100, Unix line endings (`stylua.toml`), and offline Roblox std (`roblox.yml` + `selene.toml`).
6. **Worktree Isolation**: Never commit directly to another role's files or edit root `main` while working on a `feat/*` branch. Do not modify `.gitignore` unnecessarily.

## Verification Commands

```bash
bash scripts/ci_verify.sh
```

Individual steps:
- Format check: `stylua --check src tests`
- Lint: `selene src`
- Sourcemap: `rojo sourcemap default.project.json -o sourcemap.json`
- Static typecheck: `luau-analyze --mode=strict --formatter=plain $(find src -name '*.luau' | sort)` (Note: standalone `luau-analyze` 0.751 does **not** accept `--defs` or `--sourcemap`; use `tools/types/globalTypes.d.luau` with `luau-lsp` in editors.)
- Headless tests: `lune run tests/run_all.luau`
- Build: `rojo build default.project.json -o build/FikomHorror20P.rbxl` and `build/FikomHorror20P.rbxlx`
- XML verification: `python3 tests/verify_rbxlx.py`

## Quota / Token Limit Checkpoint Rule

Whenever an agent receives a `[quota]` low-quota warning (`<= 15%` remaining), hits a rate/capacity pause, or completes a major Wave/Checkpoint milestone, you **MUST** immediately:
1. Document exact task progress ("task sudah sampai mana") in `docs/PROGRESS_LOG.md` (using the **Quota-Limit Checkpoint Template** inside `docs/PROGRESS_LOG.md`) with timestamp, remaining quota %, current branch & commit SHA, verified tests/checks, pending tasks, and exact resume command.
2. Stage and commit all completed or safe in-progress work in your assigned branch (`git add` + `git commit`, avoiding corrupt partial edits).
3. Push the committed branch cleanly to `origin` (`git push`) before pausing or ending the turn, so progress is always backed up on GitHub.

