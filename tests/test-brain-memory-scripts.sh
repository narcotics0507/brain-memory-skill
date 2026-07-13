#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_DIR="$ROOT_DIR/scripts"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

export BRAIN_DIR="$TMP_DIR/brain"
export BRAIN_MEMORY_SKIP_PULL=1

default_brain_dir="$(
  unset BRAIN_DIR
  HOME="$TMP_DIR/home" bash -c 'source "$1"; brain_dir' _ "$SCRIPTS_DIR/brain-common.sh"
)"
test "$default_brain_dir" = "$TMP_DIR/home/Documents/brain"

mkdir -p "$BRAIN_DIR/ProjA/conversations/2026/07" "$BRAIN_DIR/ProjB"

cat > "$BRAIN_DIR/README.md" <<'EOF'
# Brain
EOF

cat > "$BRAIN_DIR/ProjA/README.md" <<'EOF'
# ProjA
Project memory README.
EOF

cat > "$BRAIN_DIR/ProjA/ProjA项目记忆.md" <<'EOF'
# ProjA 项目记忆
- Current durable fact: ProjA uses Git-backed brain memory.
- Search ranking: ProjA primary memory owns the sqlite memory index decision.
EOF

cat > "$BRAIN_DIR/ProjA/conversations/2026/07/2026-07-08-memory-test.md" <<'EOF'
# Memory test archive
- Recent finding: load should include recent archives.
- Historical note: sqlite memory index appeared in a conversation first.
EOF

mkdir -p "$BRAIN_DIR/ProjA/decisions"
cat > "$BRAIN_DIR/ProjA/decisions/2026-07-08-memory-index.md" <<'EOF'
# Memory index decision
- Decision: Use Markdown as source of truth and SQLite FTS as a rebuildable index.
EOF

cat > "$BRAIN_DIR/ProjB/ProjB项目记忆.md" <<'EOF'
# ProjB 项目记忆
- Decision: Use PKCE for OAuth handoff.
- Search ranking: ProjB also mentions sqlite memory index, but it is not current project.
EOF

git -C "$BRAIN_DIR" init -q
git -C "$BRAIN_DIR" add .
git -C "$BRAIN_DIR" -c user.name='Brain Test' -c user.email='brain-test@example.invalid' commit -qm 'seed brain fixture'

git -C "$BRAIN_DIR" branch -M main
git init --bare -q "$TMP_DIR/gitee-remote.git"
git -C "$BRAIN_DIR" remote add gitee "$TMP_DIR/gitee-remote.git"
git -C "$BRAIN_DIR" push -qu gitee main

git clone -q --branch main "$TMP_DIR/gitee-remote.git" "$TMP_DIR/remote-writer"
printf '%s\n' '- Remote durable fact: configured-upstream pulls are tested with brain-load.' >> "$TMP_DIR/remote-writer/ProjA/ProjA项目记忆.md"
git -C "$TMP_DIR/remote-writer" add ProjA/ProjA项目记忆.md
git -C "$TMP_DIR/remote-writer" -c user.name='Brain Test' -c user.email='brain-test@example.invalid' commit -qm 'add remote memory fact'
git -C "$TMP_DIR/remote-writer" push -q

unset BRAIN_MEMORY_SKIP_PULL
export BRAIN_MEMORY_REQUIRE_PULL=1
"$SCRIPTS_DIR/brain-load.sh" ProjA > "$TMP_DIR/upstream-load.out" 2>&1
grep -F "Remote durable fact: configured-upstream pulls are tested with brain-load." "$TMP_DIR/upstream-load.out"
! grep -F "Brain pull warning:" "$TMP_DIR/upstream-load.out"

git -C "$BRAIN_DIR" branch --unset-upstream
"$SCRIPTS_DIR/brain-load.sh" ProjA > "$TMP_DIR/no-upstream-load.out" 2>&1
grep -F "Brain pull skipped: current branch has no upstream. Configure one with: git push -u <remote> <branch>" "$TMP_DIR/no-upstream-load.out"

git -C "$BRAIN_DIR" branch --set-upstream-to=gitee/main main
git -C "$BRAIN_DIR" remote set-url gitee "$TMP_DIR/unavailable-remote.git"
if ! "$SCRIPTS_DIR/brain-status.sh" ProjA > "$TMP_DIR/read-only-status.out" 2>&1; then
  cat "$TMP_DIR/read-only-status.out" >&2
  echo "expected brain-status.sh to remain read-only when its configured remote is unavailable" >&2
  exit 1
fi
grep -F "Project: ProjA" "$TMP_DIR/read-only-status.out"
grep -F "Git remote: $TMP_DIR/unavailable-remote.git" "$TMP_DIR/read-only-status.out"
! grep -F "Brain pull warning:" "$TMP_DIR/read-only-status.out"

unset BRAIN_MEMORY_REQUIRE_PULL
git -C "$BRAIN_DIR" remote set-url gitee "$TMP_DIR/gitee-remote.git"
export BRAIN_MEMORY_SKIP_PULL=1

"$SCRIPTS_DIR/brain-status.sh" ProjA > "$TMP_DIR/status.out"
grep -F "Project: ProjA" "$TMP_DIR/status.out"
grep -F "Git remote: $TMP_DIR/gitee-remote.git" "$TMP_DIR/status.out"
grep -F "Git status: clean" "$TMP_DIR/status.out"
grep -F "Main memory: present" "$TMP_DIR/status.out"

"$SCRIPTS_DIR/brain-search.sh" PKCE > "$TMP_DIR/search.out"
grep -F "ProjB/ProjB项目记忆.md" "$TMP_DIR/search.out"
grep -F "Use PKCE" "$TMP_DIR/search.out"

"$SCRIPTS_DIR/brain-index.sh" --rebuild > "$TMP_DIR/index.out"
grep -F "Indexed markdown files:" "$TMP_DIR/index.out"
test -f "$BRAIN_DIR/.brain-cache/search.sqlite"
grep -F ".brain-cache/" "$BRAIN_DIR/.git/info/exclude"
test -z "$(git -C "$BRAIN_DIR" status --porcelain)"

"$SCRIPTS_DIR/brain-search.sh" --project ProjA "sqlite memory index" > "$TMP_DIR/index-search.out"
grep -F "[rank=" "$TMP_DIR/index-search.out"
grep -F "ProjA/ProjA项目记忆.md" "$TMP_DIR/index-search.out"
first_hit="$(grep -m1 '^\[rank=' "$TMP_DIR/index-search.out")"
case "$first_hit" in
  *"ProjA/ProjA项目记忆.md"*) ;;
  *)
    echo "expected current project main memory to rank first, got: $first_hit" >&2
    exit 1
    ;;
esac

"$SCRIPTS_DIR/brain-load.sh" ProjA > "$TMP_DIR/load.out"
grep -F "Loaded: ProjA/README.md" "$TMP_DIR/load.out"
grep -F "Current durable fact" "$TMP_DIR/load.out"
grep -F "Recent finding" "$TMP_DIR/load.out"

"$SCRIPTS_DIR/brain-record.sh" ProjA "Remember that ProjA validates memory scripts with temp repos." > "$TMP_DIR/record.out"
grep -F "Recorded inbox note: ProjA/inbox.md" "$TMP_DIR/record.out"
grep -F "validates memory scripts" "$BRAIN_DIR/ProjA/inbox.md"

if "$SCRIPTS_DIR/brain-record.sh" ProjA "OPENAI_API_KEY=sk-test-secret" > "$TMP_DIR/secret.out" 2>&1; then
  echo "expected brain-record.sh to reject secret-looking content" >&2
  exit 1
fi
grep -F "Refusing to record secret-looking content" "$TMP_DIR/secret.out"

"$SCRIPTS_DIR/brain-save-check.sh" ProjA > "$TMP_DIR/save-check.out"
grep -F "Changed files under project:" "$TMP_DIR/save-check.out"
grep -F "ProjA/inbox.md" "$TMP_DIR/save-check.out"
grep -F "Secret scan: passed" "$TMP_DIR/save-check.out"

echo "brain-memory script tests passed"
