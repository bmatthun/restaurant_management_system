# Project-specific Code Health Toolkit Makefile
# Project: restaurant_management_system

.PHONY: help install check quality ci strict test coverage lint format typecheck clean

help:
	@echo "restaurant_management_system - Code Health Toolkit (java)"
	@echo "make check | quality | ci | strict | test | coverage"

check:
	@./quality_gate.sh --quick
quality:
	@./quality_gate.sh --full
ci:
	@./quality_gate.sh --ci
strict:
	@./quality_gate.sh --strict
test:
	@./quality_gate.sh --java --full
coverage:
	@./quality_gate.sh --java --full
lint format typecheck install clean:
	@echo "Use project-native commands or ./quality_gate.sh for this target."
