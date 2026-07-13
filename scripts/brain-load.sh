#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=brain-common.sh
source "$SCRIPT_DIR/brain-common.sh"

mode="default"
project=""
if [[ "${1:-}" == "--full" ]]; then
  mode="full"
  shift
fi
project="${1:-$(default_project)}"
dir="$(brain_dir)"
project_dir="$dir/$project"

require_brain_dir
maybe_pull_brain

if [[ ! -d "$project_dir" ]]; then
  printf 'brain 里还没有 %s，本次按新项目处理\n' "$project"
  exit 0
fi

printf 'Brain project: %s\n' "$project"
printf 'Read mode: %s\n' "$mode"

print_file_block "$project/README.md" "$project_dir/README.md"
print_file_block "$project main memory" "$(project_main_file "$project")"

decisions_dir="$project_dir/decisions"
if [[ -d "$decisions_dir" ]]; then
  find "$decisions_dir" -type f -name '*.md' | sort | while IFS= read -r file; do
    print_file_block "decision $(relpath "$file")" "$file"
  done
else
  printf '\nListed: %s/decisions missing\n' "$project"
fi

runbooks_dir="$project_dir/runbooks"
if [[ -d "$runbooks_dir" ]]; then
  print_file_block "$project/runbooks/README.md" "$runbooks_dir/README.md"
  printf '\nRunbooks inventory:\n'
  find "$runbooks_dir" -type f -name '*.md' | sort | while IFS= read -r file; do
    printf '%s\n' "- $(relpath "$file")"
  done
else
  printf '\nListed: %s/runbooks missing\n' "$project"
fi

conv_dir="$project_dir/conversations"
if [[ -d "$conv_dir" ]]; then
  if [[ "$mode" == "full" ]]; then
    conv_limit="${BRAIN_FULL_CONVERSATION_LIMIT:-40}"
  else
    conv_limit="${BRAIN_CONVERSATION_LIMIT:-3}"
  fi
  printf '\nConversation files loaded newest first, limit %s:\n' "$conv_limit"
  find "$conv_dir" -type f -name '*.md' | sort -r | head -n "$conv_limit" | while IFS= read -r file; do
    print_file_block "conversation $(relpath "$file")" "$file"
  done
else
  printf '\nListed: %s/conversations missing\n' "$project"
fi
