#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="180"
SKILL_SLUG="llm-tool-calling-agent-design"
REPO_URL="https://github.com/vbc-official/llm-tool-calling-agent-design.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Tool Inventory" "List of backend functions/APIs, parameter schemas, and whether each is read-only or mutating."
  printf '  - %s: %s\n' "Loop Budget & SLA" "Maximum tool-call turns, per-tool timeout, and total request wall-clock budget."
  printf '  - %s: %s\n' "Error Taxonomy" "Expected transient (429, 503) vs. permanent (400, 403, 404) error types."
  printf '  - %s: %s\n' "State Persistence" "Where intermediate tool results and idempotency keys are stored across turns."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Typed tool schemas with strict parameter descriptions and risk tags."
  printf '%s\n' "2. [ ] Structured error envelope mapper for transient vs. validation errors."
  printf '%s\n' "3. [ ] Loop controller with `max_steps`, timeout, and duplicate-call circuit breaker."
  printf '%s\n' "4. [ ] Integration test suite covering tool failure recovery and idempotency."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
