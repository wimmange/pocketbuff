# Pocketbuff — developer tasks. Run on a desktop; Termux only needs the scripts.
SHELL := /bin/bash
SCRIPTS := install.sh bin/pocketbuff \
           scripts/lib/common.sh scripts/bootstrap.sh scripts/deps.sh \
           scripts/upstream-package.sh scripts/repair.sh scripts/build-launcher.sh \
           scripts/uninstall.sh test/smoke.sh

.PHONY: help check syntax shellcheck build dry-run test clean

help:
	@echo "make check      syntax + shellcheck + C build + dry run"
	@echo "make syntax     bash -n on every script"
	@echo "make build      compile the launcher to build/freebuff-launcher"
	@echo "make dry-run    exercise the installer without changing anything"
	@echo "make clean      remove build output"

check: syntax build dry-run
	@if command -v shellcheck >/dev/null 2>&1; then $(MAKE) shellcheck; \
	 else echo "  (shellcheck not installed; skipping)"; fi
	@echo "all checks passed"

syntax:
	@echo "==> bash -n"
	@for f in $(SCRIPTS); do bash -n "$$f" || exit 1; echo "    ok $$f"; done

shellcheck:
	@echo "==> shellcheck"
	@shellcheck -x -S warning -e SC1091 $(SCRIPTS)

build:
	@echo "==> C launcher"
	@mkdir -p build
	@cc -O2 -Wall -Wextra -static -o build/freebuff-launcher scripts/wrapper.c 2>/dev/null \
	 || cc -O2 -Wall -Wextra -o build/freebuff-launcher scripts/wrapper.c
	@echo "    ok build/freebuff-launcher"

dry-run:
	@echo "==> installer dry run"
	@bash ./install.sh --dry-run >/dev/null
	@echo "    ok install.sh --dry-run"

test: check
	@bash test/smoke.sh

clean:
	@rm -rf build
