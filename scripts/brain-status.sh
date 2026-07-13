#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=brain-common.sh
source "$SCRIPT_DIR/brain-common.sh"

project="${1:-$(default_project)}"
dir="$(brain_dir)"

require_brain_dir
maybe_pull_brain

printf 'Brain dir: %s\n' "$dir"
printf 'Project: %s\n' "$project"

if [[ -d "$dir/$project" ]]; then
  printf 'Project dir: present\n'
else
  printf 'Project dir: missing\n'
fi

if [[ -f "$(project_main_file "$project")" ]]; then
  printf 'Main memory: present\n'
else
  printf 'Main memory: missing\n'
fi

if [[ -d "$dir/.git" ]]; then
  branch="$(git -C "$dir" branch --show-current 2>/dev/null || true)"
  remote_name=""
  if [[ -n "$branch" ]]; then
    remote_name="$(git -C "$dir" config --get "branch.$branch.remote" 2>/dev/null || true)"
  fi
  remote=""
  if [[ -n "$remote_name" ]]; then
    remote="$(git -C "$dir" remote get-url "$remote_name" 2>/dev/null | sanitize_remote_url || true)"
  fi
  status="$(git -C "$dir" status --short)"
  printf 'Git branch: %s\n' "${branch:-unknown}"
  printf 'Git remote: %s\n' "${remote:-none}"
  if [[ -z "$status" ]]; then
    printf 'Git status: clean\n'
  else
    printf 'Git status: dirty\n'
    printf '%s\n' "$status"
  fi
else
  printf 'Git status: not a git repository\n'
fi

conv_dir="$dir/$project/conversations"
if [[ -d "$conv_dir" ]]; then
  printf 'Recent conversations:\n'
  find "$conv_dir" -type f -name '*.md' | sort -r | head -n 5 | while IFS= read -r file; do
    printf '%s\n' "- $(relpath "$file")"
  done
else
  printf 'Recent conversations: none\n'
fi
