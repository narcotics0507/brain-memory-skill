#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=brain-common.sh
source "$SCRIPT_DIR/brain-common.sh"

project="${1:-$(default_project)}"
dir="$(brain_dir)"

require_brain_dir

if [[ ! -d "$dir/.git" ]]; then
  printf 'Brain directory is not a git repository: %s\n' "$dir" >&2
  exit 1
fi

changes="$(git -C "$dir" status --porcelain -- "$project" | sed -E 's/^...//' || true)"

if [[ -z "$changes" ]]; then
  printf 'Changed files under project: none\n'
  printf 'Secret scan: passed\n'
  exit 0
fi

printf 'Changed files under project:\n'
printf '%s\n' "$changes" | while IFS= read -r rel; do
  [[ -n "$rel" ]] && printf '%s\n' "- $rel"
done

failed=0
while IFS= read -r rel; do
  [[ -n "$rel" ]] || continue
  file="$dir/$rel"
  [[ -f "$file" ]] || continue
  if grep -EIniq "$(secret_pattern)" "$file"; then
    printf 'Secret scan hit: %s\n' "$rel" >&2
    failed=1
  fi
done <<< "$changes"

if [[ "$failed" -ne 0 ]]; then
  printf 'Secret scan: failed\n' >&2
  exit 1
fi

printf 'Secret scan: passed\n'
