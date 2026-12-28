---
name: roblox-qa-simulation
description: Guidelines for running and interpreting headless Lune 20-player simulations, Roblox XML place audits, and QA integration gates for MALAM DI GEDUNG FIKOM.
---

# Roblox QA Simulation

Use this skill when writing tests, running headless simulations, or verifying built `.rbxl`/`.rbxlx` artifacts.

## Headless Test Suite (`lune run tests/run_all.luau`)

- `tests/mock_roblox.luau` loads unmodified production Luau scripts under Lune (`@lune/fs` + `@lune/luau`) with mocked Roblox globals (`game`, `workspace`, `Instance`, `Vector3`, `CFrame`, `Color3`, `Enum`, `task`, services, and Instance-aware `require`).
- `tests/run_all.luau` validates round lifecycle transitions, 20-player scaling invariants, anti-exploit `RemoteEvent` rejections (type mismatch, NaN/inf, distance spoof, rate limit bursts), Crowd-Noise Heat calculations, and objective completion paths.

## Place Artifact Verification (`python3 tests/verify_rbxlx.py`)

Audits `build/FikomHorror20P.rbxl` and `build/FikomHorror20P.rbxlx` to confirm:
- Valid non-empty binary and XML place builds.
- Sufficient 3D `Part` coverage across all 4 floors of Gedung FIKOM.
- 20 `SpawnLocation` instances for full-lobby capacity.
- Indonesian `SurfaceGui` room signage and `Lighting` horror configuration.
- Presence of all expected `Server`, `Client`, and `Shared` scripts mapped via `default.project.json`.

## CI Gate Rules

- `qa-lead` owns `tests/` and merges `feat/*` branches into `main`.
- Any lint, formatting, simulation, or build failure must be reported back to the owning branch author rather than hot-fixed directly inside `src/` by QA.
