#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=brain-common.sh
source "$SCRIPT_DIR/brain-common.sh"

if [[ $# -lt 1 ]]; then
  printf 'Usage: %s [--project <project>] <query>\n' "$(basename "$0")" >&2
  exit 2
fi

project=""
if [[ "${1:-}" == "--project" ]]; then
  project="${2:-}"
  shift 2
fi

if [[ $# -lt 1 ]]; then
  printf 'Usage: %s [--project <project>] <query>\n' "$(basename "$0")" >&2
  exit 2
fi

query="$*"
dir="$(brain_dir)"
limit="${BRAIN_SEARCH_LIMIT:-80}"

require_brain_dir
maybe_pull_brain

if [[ "${BRAIN_SEARCH_PLAIN:-}" != "1" ]]; then
  index_args=(search)
  if [[ -n "$project" ]]; then
    index_args+=(--project "$project")
  fi
  index_args+=("$query")
  "$SCRIPT_DIR/brain-index.sh" "${index_args[@]}" | head -n "$limit"
  exit 0
fi

if command -v rg >/dev/null 2>&1; then
  matches="$(rg --hidden --glob '!.git' --fixed-strings -n -- "$query" "$dir" | sed "s#^$dir/##" | head -n "$limit" || true)"
else
  matches="$(grep -RInF --exclude-dir=.git -- "$query" "$dir" | sed "s#^$dir/##" | head -n "$limit" || true)"
fi

if [[ -z "$matches" ]]; then
  printf 'No memory matches for: %s\n' "$query"
else
  printf '%s\n' "$matches"
fi
