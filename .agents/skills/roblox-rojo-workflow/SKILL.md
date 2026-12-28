---
name: roblox-rojo-workflow
description: Rojo 7.8 build workflow, CLI toolchain commands, StyLua/Selene/luau-analyze verification, and worktree-safe contribution steps for MALAM DI GEDUNG FIKOM.
---

# Roblox Rojo Workflow

Use this skill when building, syncing, formatting, linting, or verifying **MALAM DI GEDUNG FIKOM**.

## Toolchain Versions (`rokit.toml`)

- `rojo` `7.8.1`
- `luau` & `luau-analyze` `0.751`
- `selene` `0.33.0` (with offline `roblox.yml` std committed at repo root)
- `stylua` `2.7.0`
- `lune` `0.11.2`

## Standard Verification Sequence

1. **Format check**: `stylua --check src tests` (auto-fix with `make format`).
2. **Lint**: `selene src` (uses `selene.toml` + offline `roblox.yml`).
3. **Sourcemap**: `rojo sourcemap default.project.json -o sourcemap.json`.
4. **Typecheck**: `luau-analyze --mode=strict --formatter=plain $(find src -name '*.luau' | sort)`.
   - Standalone `luau-analyze` 0.751 only accepts `--mode`, `--solver`, `--formatter`, `--annotate`, and `--timetrace` (not `--defs` or `--sourcemap`).
   - `tools/types/globalTypes.d.luau` is provided for `luau-lsp` IDE typechecking.
5. **Headless 20P simulation**: `lune run tests/run_all.luau`.
6. **Build places**:
   - `rojo build default.project.json -o build/FikomHorror20P.rbxl`
   - `rojo build default.project.json -o build/FikomHorror20P.rbxlx`
7. **RBXLX audit**: `python3 tests/verify_rbxlx.py`.

Or run everything at once via:
```bash
bash scripts/ci_verify.sh
```

## Ignored Rojo Paths

`default.project.json` excludes `**/.gitkeep`, `**/*.md`, `**/*.spec.luau`, and `.worktrees/**` from Roblox place builds so docs, specs, and local worktrees never pollute the DataModel.
