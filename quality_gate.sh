#!/usr/bin/env bash
set -uo pipefail

CONFIG_FILE="${QUALITY_GATE_CONFIG:-.quality_gate.conf}"
if [ -f "$CONFIG_FILE" ]; then
  # shellcheck source=/dev/null
  source "$CONFIG_FILE"
fi

MODE="full"
TARGET="all"
CI_MODE=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --quick|-q) MODE="quick"; shift ;;
    --full|-f) MODE="full"; shift ;;
    --ci) MODE="ci"; CI_MODE=true; COVERAGE_THRESHOLD="${CI_COVERAGE_THRESHOLD:-90}"; MAX_FILE_LINES="${CI_MAX_FILE_LINES:-250}"; shift ;;
    --strict|-s) MODE="strict"; CI_MODE=true; COVERAGE_THRESHOLD="${CI_COVERAGE_THRESHOLD:-90}"; MAX_FILE_LINES="${CI_MAX_FILE_LINES:-250}"; shift ;;
    --backend|-b) TARGET="python"; shift ;;
    --frontend) TARGET="node"; shift ;;
    --java) TARGET="java"; shift ;;
    --health) MODE="health"; shift ;;
    --help|-h) echo "Usage: ./quality_gate.sh [--quick|--full|--ci|--strict|--backend|--frontend|--java|--health]"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

COVERAGE_THRESHOLD="${COVERAGE_THRESHOLD:-85}"
MAX_FILE_LINES="${MAX_FILE_LINES:-300}"
FAILED=0

step() { echo; echo "==> $*"; }
fail() { echo "FAIL: $*" >&2; FAILED=$((FAILED + 1)); }
has_script() {
  local dir="$1" script="$2"
  (cd "$dir" && node -e 'const p=require("./package.json"); process.exit(p.scripts && p.scripts[process.argv[1]] ? 0 : 1)' "$script") >/dev/null 2>&1
}
run_script_if_present() {
  local dir="$1" script="$2"
  if has_script "$dir" "$script"; then
    step "npm run $script ($dir)"
    (cd "$dir" && npm run "$script") || fail "npm script failed: $script"
    return 0
  fi
  return 1
}
python_cmd() {
  local dir="$1"
  if [ -x "$dir/venv/bin/python" ]; then echo "$dir/venv/bin/python"; return; fi
  if [ -x "$dir/.venv/bin/python" ]; then echo "$dir/.venv/bin/python"; return; fi
  echo "python"
}
run_python() {
  [ -n "${CHT_PYTHON_DIR:-}" ] || return 0
  [ -d "$CHT_PYTHON_DIR" ] || { fail "Python dir missing: $CHT_PYTHON_DIR"; return; }
  local py; py="$(python_cmd "$CHT_PYTHON_DIR")"
  local paths=("${CHT_PYTHON_SOURCE_DIRS[@]}" "${CHT_PYTHON_TEST_DIRS[@]}")
  step "Python lint"
  (cd "$CHT_PYTHON_DIR" && "$py" -m ruff check "${paths[@]}") || fail "ruff failed"
  step "Python format"
  (cd "$CHT_PYTHON_DIR" && "$py" -m ruff format --check "${paths[@]}") || { $CI_MODE && fail "ruff format failed" || true; }
  step "Python typecheck"
  (cd "$CHT_PYTHON_DIR" && "$py" -m mypy "${CHT_PYTHON_SOURCE_DIRS[@]}" --ignore-missing-imports) || { $CI_MODE && fail "mypy failed" || true; }
  if [ "${#CHT_PYTHON_TEST_DIRS[@]}" -gt 0 ]; then
    local cov_args=()
    for src in "${CHT_PYTHON_SOURCE_DIRS[@]}"; do cov_args+=(--cov="$src"); done
    step "Python tests"
    (cd "$CHT_PYTHON_DIR" && "$py" -m pytest "${CHT_PYTHON_TEST_DIRS[@]}" -v --tb=short "${cov_args[@]}" --cov-branch --cov-report=term-missing:skip-covered --cov-fail-under="$COVERAGE_THRESHOLD") || fail "pytest failed"
  fi
}
run_node() {
  [ -n "${CHT_NODE_DIR:-}" ] || return 0
  [ -f "$CHT_NODE_DIR/package.json" ] || { fail "package.json missing: $CHT_NODE_DIR"; return; }
  run_script_if_present "$CHT_NODE_DIR" lint || true
  run_script_if_present "$CHT_NODE_DIR" typecheck || run_script_if_present "$CHT_NODE_DIR" type-check || true
  run_script_if_present "$CHT_NODE_DIR" test:run || run_script_if_present "$CHT_NODE_DIR" test || true
  [ "$MODE" = "quick" ] || run_script_if_present "$CHT_NODE_DIR" test:coverage || run_script_if_present "$CHT_NODE_DIR" coverage || true
  [ "$MODE" = "quick" ] || run_script_if_present "$CHT_NODE_DIR" build || true
}
run_java() {
  [ -n "${CHT_JAVA_DIR:-}" ] || return 0
  [ -f "$CHT_JAVA_DIR/pom.xml" ] || { fail "pom.xml missing: $CHT_JAVA_DIR"; return; }
  local mvn="mvn"
  [ -x "$CHT_JAVA_DIR/mvnw" ] && mvn="./mvnw"
  step "Maven test"
  (cd "$CHT_JAVA_DIR" && "$mvn" test) || fail "maven test failed"
}
check_sizes() {
  [ "${#CHT_SIZE_PATHS[@]}" -gt 0 ] || return 0
  step "File sizes (max: $MAX_FILE_LINES)"
  while IFS= read -r file; do
    lines=$(wc -l < "$file")
    [ "$lines" -le "$MAX_FILE_LINES" ] || fail "$file has $lines lines"
  done < <(find "${CHT_SIZE_PATHS[@]}" -type f \( -name '*.py' -o -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' -o -name '*.java' \) 2>/dev/null)
}

[ "$TARGET" = "all" ] || [ "$TARGET" = "python" ] && run_python
[ "$TARGET" = "all" ] || [ "$TARGET" = "node" ] && run_node
[ "$TARGET" = "all" ] || [ "$TARGET" = "java" ] && run_java
[ "$MODE" = "health" ] || check_sizes

if [ "$FAILED" -gt 0 ]; then
  echo; echo "Quality gate failed: $FAILED issue(s)" >&2; exit 1
fi
echo; echo "Quality gate passed"
