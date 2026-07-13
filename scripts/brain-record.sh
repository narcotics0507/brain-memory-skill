#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=brain-common.sh
source "$SCRIPT_DIR/brain-common.sh"

if [[ $# -lt 2 ]]; then
  printf 'Usage: %s <project> <note>\n' "$(basename "$0")" >&2
  exit 2
fi

project="$1"
shift
note="$*"
dir="$(brain_dir)"
project_dir="$dir/$project"
inbox="$project_dir/inbox.md"

require_brain_dir
maybe_pull_brain

if contains_secret_text "$note"; then
  printf 'Refusing to record secret-looking content. Store secret names or variable names only.\n' >&2
  exit 1
fi

mkdir -p "$project_dir"
if [[ ! -f "$inbox" ]]; then
  printf '# %s 记忆收件箱\n\n候选记忆先放这里；保存或整理时再提升到主记忆、decisions、runbooks、bugs、patterns 或 mistakes。\n' "$project" > "$inbox"
fi

{
  printf '\n## %s\n' "$(date '+%Y-%m-%d %H:%M')"
  printf -- '- %s\n' "$note"
} >> "$inbox"

printf 'Recorded inbox note: %s\n' "$(relpath "$inbox")"
