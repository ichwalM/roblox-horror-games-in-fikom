.PHONY: all format format-check lint typecheck sourcemap test build verify-xml ci clean

ROJO ?= rojo
STYLUA ?= stylua
SELENE ?= selene
LUAU_ANALYZE ?= luau-analyze
LUNE ?= lune
PYTHON ?= python3

BUILD_DIR := build
RBXL := $(BUILD_DIR)/FikomHorror20P.rbxl
RBXLX := $(BUILD_DIR)/FikomHorror20P.rbxlx
SOURCEMAP := sourcemap.json

all: ci

format:
	$(STYLUA) src tests

format-check:
	$(STYLUA) --check src tests

lint:
	$(SELENE) src

sourcemap:
	$(ROJO) sourcemap default.project.json -o $(SOURCEMAP)

typecheck:
	@files=$$(find src -name '*.luau' | sort); \
	if [ -n "$$files" ]; then \
		$(LUAU_ANALYZE) --mode=strict --formatter=plain $$files; \
	else \
		echo "No .luau files in src/ yet — skipping luau-analyze"; \
	fi

test:
	$(LUNE) run tests/run_all.luau

build:
	mkdir -p $(BUILD_DIR)
	$(ROJO) build default.project.json -o $(RBXL)
	$(ROJO) build default.project.json -o $(RBXLX)

verify-xml: build
	$(PYTHON) tests/verify_rbxlx.py

ci:
	bash scripts/ci_verify.sh

clean:
	rm -rf $(BUILD_DIR) $(SOURCEMAP)
