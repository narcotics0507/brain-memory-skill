#!/usr/bin/env bash

brain_dir() {
  printf '%s\n' "${BRAIN_DIR:-$HOME/Documents/brain}"
}

brain_cache_dir() {
  local dir
  dir="$(brain_dir)"
  printf '%s\n' "${BRAIN_CACHE_DIR:-$dir/.brain-cache}"
}

brain_index_db() {
  printf '%s/search.sqlite\n' "$(brain_cache_dir)"
}

ensure_cache_excluded() {
  local dir exclude
  dir="$(brain_dir)"
  [[ -d "$dir/.git" ]] || return 0
  exclude="$dir/.git/info/exclude"
  mkdir -p "$(dirname "$exclude")"
  touch "$exclude"
  grep -Fxq '.brain-cache/' "$exclude" || printf '\n.brain-cache/\n' >> "$exclude"
}

default_project() {
  basename "${PWD:-.}"
}

require_brain_dir() {
  local dir
  dir="$(brain_dir)"
  if [[ ! -d "$dir" ]]; then
    printf 'Brain directory not found: %s\n' "$dir" >&2
    return 1
  fi
}

maybe_pull_brain() {
  local dir
  dir="$(brain_dir)"
  [[ "${BRAIN_MEMORY_SKIP_PULL:-}" == "1" ]] && return 0
  [[ -d "$dir/.git" ]] || return 0
  local branch upstream lock acquired
  branch="$(git -C "$dir" branch --show-current 2>/dev/null || true)"
  [[ -n "$branch" ]] || return 0
  upstream="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
  if [[ -z "$upstream" ]]; then
    printf 'Brain pull skipped: current branch has no upstream. Configure one with: git push -u <remote> <branch>\n' >&2
    return 0
  fi
  lock="$dir/.git/brain-memory-pull.lock"
  acquired=0
  for _ in 1 2 3 4 5; do
    if mkdir "$lock" 2>/dev/null; then
      acquired=1
      break
    fi
    sleep 0.2
  done
  [[ "$acquired" -eq 1 ]] || return 0
  local rc pull_output
  set +e
  pull_output="$(git -C "$dir" pull --ff-only 2>&1 >/dev/null)"
  rc=$?
  set -e
  rmdir "$lock" 2>/dev/null || true
  if [[ "$rc" -ne 0 ]]; then
    printf 'Brain pull warning: %s\n' "$pull_output" >&2
    [[ "${BRAIN_MEMORY_REQUIRE_PULL:-}" == "1" ]] && return "$rc"
  fi
  return 0
}

project_main_file() {
  local project="$1"
  printf '%s/%s/%s项目记忆.md\n' "$(brain_dir)" "$project" "$project"
}

relpath() {
  local path="$1"
  local dir
  dir="$(brain_dir)"
  printf '%s\n' "${path#"$dir"/}"
}

sanitize_remote_url() {
  sed -E 's#(https?://[^:/@]+):[^@/]+@#\1:***@#g'
}

secret_pattern() {
  printf '%s\n' '(api[_-]?key|access[_-]?token|secret|password|passwd|private[_-]?key|BEGIN [A-Z ]*PRIVATE KEY|sk-[A-Za-z0-9_-]{8,}|xox[baprs]-[A-Za-z0-9-]+)'
}

contains_secret_text() {
  local text="$1"
  printf '%s\n' "$text" | grep -Eiq "$(secret_pattern)"
}

print_file_block() {
  local label="$1"
  local file="$2"
  [[ -f "$file" ]] || return 0
  printf '\n--- %s ---\n' "$label"
  printf 'Loaded: %s\n' "$(relpath "$file")"
  sed -n '1,220p' "$file"
}
