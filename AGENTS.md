# MALAM DI GEDUNG FIKOM — Agent Guidelines

Welcome to **MALAM DI GEDUNG FIKOM**, a 20-player cooperative Indonesian university survival horror game built in Roblox using Rojo 7.8, strict Luau, Lune headless simulation, Selene, and StyLua.

## Source of Truth & Architecture

- **Shared Contracts**: Always read `docs/SHARED_CONTRACTS.md`, `src/Shared/Types.luau`, and `src/Shared/Constants.luau` before modifying gameplay, map, networking, or UI code.
- **Rojo Mapping (`default.project.json`)**:
  - `src/Shared` -> `ReplicatedStorage.Shared`
  - `src/Server` -> `ServerScriptService.Server`
  - `src/Client` -> `StarterPlayer.StarterPlayerScripts.Client`
  - `src/Workspace` -> `Workspace.FikomMap` (`$ignoreUnknownInstances: true`)
  - `src/Lighting` -> `Lighting` (`$ignoreUnknownInstances: true`)
  - `SoundService` -> configured with `AmbientReverb = "Auditorium"`, `RolloffScale = 1.15`
- **4 Floors**: `B1` (`Basement_B1`), `F1` (`Floor1_LobbyTUAuditorium`), `F2` (`Floor2_ClassesAndLabs`), `F3` (`Floor3_BroadcastingWing`).

## Coding Standards

1. **Strict Luau**: Start every `.luau` file in `src/` with `--!strict`. Keep types exported from `src/Shared/Types.luau`.
2. **Server Authority**: Never trust client-supplied positions, inventory, damage, objective progress, or revives. Validate types, finite numbers (`x == x and math.abs(x) < math.huge`), distances, life state, and rate limits on every `RemoteEvent`.
3. **10Hz Network Budget**: Keep steady-state replication `< 28 KB/s` per client for 20 players. Batch vitals/objectives at <= 10Hz and use `UnreliableRemoteEvent` for high-frequency cosmetic vectors like flashlight aim.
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
