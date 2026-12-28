# Contributing to MALAM DI GEDUNG FIKOM

## Prerequisites

Install the pinned CLI tools defined in [`rokit.toml`](rokit.toml):

| Tool | Version | Purpose |
| :--- | :--- | :--- |
| `rojo` | `7.8.1` | Place builds & sourcemaps |
| `luau` / `luau-analyze` | `0.751` | Luau runtime & static analysis |
| `selene` | `0.33.0` | Roblox-aware linter (offline `roblox.yml`) |
| `stylua` | `2.7.0` | Code formatter (`stylua.toml`) |
| `lune` | `0.11.2` | Headless Luau simulation runner |

With [Rokit](https://github.com/rojo-rbx/rokit):
```bash
rokit install
```
Or install the Linux x86_64 binaries directly into `~/.local/bin/` (see `.github/workflows/ci.yml`).

## Branch & Worktree Workflow

1. Work exclusively on your assigned feature branch (`feat/<scope>`).
2. Keep edits strictly within your owned module boundaries defined in `docs/SHARED_CONTRACTS.md`.
3. Do not edit `.gitignore`, `main`, or another contributor's files directly.
4. Commit clean, verified changes and hand off to `@qa-lead` for integration merge into `main`.

## Local Checks Before Committing

```bash
make format        # auto-format src/ and tests/ with StyLua
make ci            # runs scripts/ci_verify.sh (format, lint, sourcemap, typecheck, Lune tests, build, XML audit)
```

## Notes on Static Analysis

- `selene src` runs fully offline using the committed `roblox.yml` standard library definition.
- `luau-analyze` (0.751) runs in `--mode=strict --formatter=plain`. It does **not** support `--defs` or `--sourcemap` (those flags belong to `luau-lsp`). For IDE diagnostics with full Roblox globals, point `luau-lsp` at `sourcemap.json` and `tools/types/globalTypes.d.luau`.
- Generated artifacts (`build/`, `sourcemap.json`) are temporary build outputs and should not be committed.
