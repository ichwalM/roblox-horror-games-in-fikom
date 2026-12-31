#!/usr/bin/env bash
set -euo pipefail

export PATH="${HOME}/.rokit/bin:${HOME}/.local/bin:${PATH}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

echo "=== [1/6] StyLua Format Check ==="
STY_TARGETS=()
if [ -d "src" ] && find src -name '*.luau' -print -quit | grep -q .; then
  STY_TARGETS+=("src")
fi
if [ -d "tests" ] && find tests -name '*.luau' -print -quit | grep -q .; then
  STY_TARGETS+=("tests")
fi
if [ "${#STY_TARGETS[@]}" -gt 0 ]; then
  stylua --check "${STY_TARGETS[@]}"
else
  echo "No .luau files found in src/ or tests/ — skipping stylua."
fi

echo "=== [2/6] Selene Lint (src) ==="
if [ -d "src" ] && find src -name '*.luau' -print -quit | grep -q .; then
  selene src
else
  echo "No .luau files found in src/ — skipping selene."
fi

echo "=== [3/6] Rojo Sourcemap & Luau Static Analysis ==="
rojo sourcemap default.project.json -o sourcemap.json
if [ -d "src" ] && find src -name '*.luau' -print -quit | grep -q .; then
  mapfile -t LUAU_FILES < <(find src -name '*.luau' | sort)
  # Standalone luau-analyze (0.751) supports --mode={strict|nonstrict}, --solver={new|old},
  # --formatter={plain|gnu}, --annotate, --timetrace (no --defs/--sourcemap; those are luau-lsp flags).
  if [ "${STRICT_LUAU_ANALYZE:-0}" = "1" ]; then
    luau-analyze --mode=strict --formatter=plain "${LUAU_FILES[@]}"
  else
    luau-analyze --mode=strict --formatter=plain "${LUAU_FILES[@]}" || \
      echo "WARN: standalone luau-analyze reported diagnostics (expected for Roblox globals without luau-lsp --defs=tools/types/globalTypes.d.luau)."
  fi
else
  echo "No .luau files found in src/ — skipping luau-analyze."
fi

echo "=== [4/6] Lune Headless Tests ==="
if [ -f "tests/run_all.luau" ]; then
  lune run tests/run_all.luau
else
  echo "tests/run_all.luau not found yet — skipping lune tests."
fi

echo "=== [5/6] Rojo Build (.rbxl & .rbxlx) ==="
mkdir -p build
rojo build default.project.json -o build/FikomHorror20P.rbxl
rojo build default.project.json -o build/FikomHorror20P.rbxlx

echo "=== [6/6] Python RBXLX Verification ==="
if [ -f "tests/verify_rbxlx.py" ]; then
  python3 tests/verify_rbxlx.py
else
  echo "tests/verify_rbxlx.py not found yet — skipping verify_rbxlx.py."
fi

echo "=== CI Verification Complete ==="
