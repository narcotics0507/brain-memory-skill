#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=brain-common.sh
source "$SCRIPT_DIR/brain-common.sh"

if [[ $# -lt 1 ]]; then
  printf 'Usage: %s --rebuild | search [--project <project>] <query>\n' "$(basename "$0")" >&2
  exit 2
fi

dir="$(brain_dir)"
db="$(brain_index_db)"
python_bin="${PYTHON3:-python3}"

require_brain_dir
ensure_cache_excluded

case "$1" in
  --rebuild|rebuild)
    maybe_pull_brain
    mkdir -p "$(brain_cache_dir)"
    "$python_bin" "$SCRIPT_DIR/brain-index.py" rebuild --brain-dir "$dir" --db "$db"
    ;;
  search)
    shift
    project=""
    if [[ "${1:-}" == "--project" ]]; then
      project="${2:-}"
      shift 2
    fi
    if [[ $# -lt 1 ]]; then
      printf 'Usage: %s search [--project <project>] <query>\n' "$(basename "$0")" >&2
      exit 2
    fi
    if [[ ! -f "$db" ]]; then
      "$0" --rebuild >/dev/null
    fi
    "$python_bin" "$SCRIPT_DIR/brain-index.py" search --brain-dir "$dir" --db "$db" --project "$project" "$*"
    ;;
  *)
    printf 'Unknown brain-index command: %s\n' "$1" >&2
    exit 2
    ;;
esac
