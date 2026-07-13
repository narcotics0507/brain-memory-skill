# Brain Memory Skill Open-Source Release Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (- [ ]) syntax for tracking.

**Goal:** Publish the Brain Memory skill as a tested MIT-licensed GitHub repository that works with GitHub, GitLab, Gitee, Gitea, and standard Git remotes.

**Architecture:** Keep repository root as the installable skill directory. Preserve the Bash/Python implementation, replace hard-coded origin branch pulls with Git's configured upstream, and add documentation, metadata, ignore rules, and CI. Keep actual brain contents in a separate private BRAIN_DIR repository.

**Tech Stack:** Markdown, Bash, Python 3 standard library (sqlite3), Git, GitHub Actions.

## Global Constraints

- Publish only general-purpose source, tests, docs, and metadata; never add user brain contents, credentials, keys, caches, or absolute user paths.
- License all new repository content under MIT.
- Use configured Git upstream; do not hard-code a host, remote name, or branch name.
- Support Chinese filenames and Markdown content.
- Keep tests self-contained with mktemp fixtures and no network access.
- Use public GitHub repository brain-memory-skill with default branch main.

---

## File Structure

- Modify: SKILL.md — hosting-neutral instructions.
- Modify: scripts/brain-common.sh — upstream-aware pull helper.
- Modify: tests/test-brain-memory-scripts.sh — non-origin remote and missing-upstream coverage.
- Create: README.md — install, private repository setup, commands, host examples, and safety.
- Create: LICENSE — MIT license.
- Create: .gitignore — generated artifacts.
- Create: agents/openai.yaml — Codex UI metadata.
- Create: .github/scripts/validate-skill.py — dependency-free manifest validation.
- Create: .github/workflows/test.yml — GitHub Actions test workflow.

### Task 1: Make automatic pull use the configured upstream

**Files:**

- Modify: scripts/brain-common.sh:31-58
- Modify: tests/test-brain-memory-scripts.sh:48-57

**Interfaces:**

- Consumes: git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' for the current brain branch.
- Produces: maybe_pull_brain runs git pull --ff-only for a configured upstream; without one, it returns success and prints a setup command pattern.

- [ ] **Step 1: Write the failing non-origin remote test**

After the seed commit in tests/test-brain-memory-scripts.sh, add:

~~~bash
git -C "$BRAIN_DIR" branch -M main
git init --bare -q "$TMP_DIR/gitee-remote.git"
git -C "$BRAIN_DIR" remote add gitee "$TMP_DIR/gitee-remote.git"
git -C "$BRAIN_DIR" push -qu gitee main

unset BRAIN_MEMORY_SKIP_PULL
"$SCRIPTS_DIR/brain-status.sh" ProjA > "$TMP_DIR/upstream-status.out" 2>&1
grep -F "Git branch: main" "$TMP_DIR/upstream-status.out"
! grep -F "Brain pull warning:" "$TMP_DIR/upstream-status.out"

git -C "$BRAIN_DIR" branch --unset-upstream
"$SCRIPTS_DIR/brain-status.sh" ProjA > "$TMP_DIR/no-upstream-status.out" 2>&1
grep -F "Brain pull skipped: current branch has no upstream. Configure one with: git push -u <remote> <branch>" "$TMP_DIR/no-upstream-status.out"

git -C "$BRAIN_DIR" branch --set-upstream-to=gitee/main main
export BRAIN_MEMORY_SKIP_PULL=1
~~~

- [ ] **Step 2: Run the suite to verify the old implementation fails**

Run:

~~~bash
bash tests/test-brain-memory-scripts.sh
~~~

Expected: failure because the existing helper requests origin main, which does not exist in the fixture.

- [ ] **Step 3: Implement upstream-aware pull logic**

In scripts/brain-common.sh, replace the hard-coded remote selection in maybe_pull_brain with:

~~~bash
  local branch upstream lock acquired
  branch="$(git -C "$dir" branch --show-current 2>/dev/null || true)"
  [[ -n "$branch" ]] || return 0
  upstream="$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
  if [[ -z "$upstream" ]]; then
    printf 'Brain pull skipped: current branch has no upstream. Configure one with: git push -u <remote> <branch>\n' >&2
    return 0
  fi
~~~

Replace the pull command with:

~~~bash
  pull_output="$(git -C "$dir" pull --ff-only 2>&1 >/dev/null)"
~~~

- [ ] **Step 4: Run the suite to verify the behavior passes**

Run:

~~~bash
bash tests/test-brain-memory-scripts.sh
~~~

Expected: exit code 0 and final output brain-memory script tests passed.

- [ ] **Step 5: Commit the behavior change**

~~~bash
git add scripts/brain-common.sh tests/test-brain-memory-scripts.sh
git commit -m "fix: use configured git upstream for brain sync"
~~~

### Task 2: Make instructions and README hosting-neutral

**Files:**

- Modify: SKILL.md:9-18, 204-208, 296-349
- Create: README.md

**Interfaces:**

- Consumes: Codex installation path, Git, and any private Git remote.
- Produces: consistent instructions for GitHub, GitLab, Gitee, Gitea, and any host supporting a Git tracking branch.

- [ ] **Step 1: Update SKILL.md lifecycle instructions**

Replace the hosting description with:

~~~markdown
The user owns the memory repository; it can be a private GitHub, GitLab,
Gitee, Gitea, or other Git remote.
~~~

Replace fixed-branch pull/push requirements with:

~~~markdown
Run git pull --ff-only on the current branch's configured upstream. If no
upstream exists, tell the user to configure one with git push -u <remote> <branch>.
~~~

~~~markdown
Commit with the subject docs: <shortTopic> and push the current branch's
configured upstream. Stop and report the setup command pattern if no upstream exists.
~~~

- [ ] **Step 2: Write README.md with installation and private data setup**

Include these exact commands and host examples:

~~~bash
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
git clone https://github.com/<owner>/brain-memory-skill.git "$CODEX_HOME/skills/brain-memory"
mkdir -p "$HOME/Documents/brain"
cd "$HOME/Documents/brain"
git init -b main
printf '# My Brain\n\nPrivate project memory. Never store secrets.\n' > README.md
git add README.md
git commit -m "docs: initialize private brain"
~~~

~~~text
GitHub: git@github.com:<owner>/brain.git
GitLab: git@gitlab.com:<namespace>/brain.git
Gitee:  git@gitee.com:<namespace>/brain.git
Gitea:  git@<host>:<namespace>/brain.git
~~~

~~~bash
git remote add origin git@github.com:<owner>/brain.git
git push -u origin main
~~~

Include a command-reference table covering 加载记忆, 加载完整记忆, 记忆状态, 记忆索引, 搜索记忆 <关键词>, 记录记忆 <内容>, 整理记忆, 保存记忆. State that BRAIN_DIR overrides the private data path and that the public skill repository must never contain the private brain repository.

- [ ] **Step 3: Verify documentation language**

~~~bash
! rg -n 'push to master|git pull --ff-only origin' SKILL.md
rg -n 'GitHub|GitLab|Gitee|Gitea|BRAIN_DIR|加载记忆|保存记忆|Never store secrets' README.md
~~~

Expected: the first command has no match; the second lists all hosting, setup, command, and safety topics.

- [ ] **Step 4: Commit documentation**

~~~bash
git add SKILL.md README.md
git commit -m "docs: add cross-host installation guide"
~~~

### Task 3: Add license, discovery metadata, and CI

**Files:**

- Create: .gitignore
- Create: LICENSE
- Create: agents/openai.yaml
- Create: .github/scripts/validate-skill.py
- Create: .github/workflows/test.yml

**Interfaces:**

- Consumes: Bash and Python 3 on Ubuntu.
- Produces: a clean MIT-licensed, Codex-discoverable repository with CI validation.

- [ ] **Step 1: Create ignore rules and UI metadata**

Write .gitignore as:

~~~gitignore
.DS_Store
.brain-cache/
__pycache__/
*.py[cod]
.pytest_cache/
~~~

Write agents/openai.yaml as:

~~~yaml
interface:
  display_name: "Brain Memory"
  short_description: "Git-backed long-term project memory for Codex"
  default_prompt: "Use $brain-memory to load the current project's durable memory before we continue."
~~~

- [ ] **Step 2: Create the MIT license**

Write LICENSE using the standard MIT text, beginning exactly with:

~~~text
MIT License

Copyright (c) 2026 Zhao Zongxian
~~~

and ending exactly with:

~~~text
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
~~~

- [ ] **Step 3: Create a dependency-free manifest validator**

Write .github/scripts/validate-skill.py as:

~~~python
from pathlib import Path


content = Path("SKILL.md").read_text(encoding="utf-8")
assert content.startswith("---\n"), "SKILL.md must start with YAML frontmatter"
frontmatter = content.split("---", 2)[1]
assert "name: brain-memory" in frontmatter, "frontmatter must name brain-memory"
assert "description:" in frontmatter, "frontmatter must include a description"
print("skill manifest validation passed")
~~~

- [ ] **Step 4: Create the GitHub Actions workflow**

Write .github/workflows/test.yml as:

~~~yaml
name: test

on:
  push:
  pull_request:

jobs:
  shell-tests:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run brain-memory script tests
        run: bash tests/test-brain-memory-scripts.sh
      - name: Validate skill manifest
        run: python3 .github/scripts/validate-skill.py
~~~

- [ ] **Step 5: Validate locally and commit**

~~~bash
python3 .github/scripts/validate-skill.py
bash tests/test-brain-memory-scripts.sh
git add .gitignore LICENSE agents/openai.yaml .github
git commit -m "chore: add open-source metadata and test workflow"
~~~

Expected: both validation commands exit 0 before the commit.

### Task 4: Verify the full release tree and publish

**Files:**

- Verify: all tracked files

**Interfaces:**

- Consumes: an authenticated gh CLI account with repository-creation permission.
- Produces: public brain-memory-skill repository, main upstream, and a triggered test workflow.

- [ ] **Step 1: Run complete local verification**

~~~bash
python3 .github/scripts/validate-skill.py
bash tests/test-brain-memory-scripts.sh
python3 "$CODEX_HOME/skills/.system/skill-creator/scripts/quick_validate.py" .
git diff --check HEAD~3..HEAD
~~~

Expected: every command exits 0.

- [ ] **Step 2: Scan release content for secrets**

~~~bash
rg -n -i --glob '!docs/superpowers/**' --glob '!tests/**' '(sk-[A-Za-z0-9_-]{8,}|BEGIN [A-Z ]*PRIVATE KEY|api[_-]?key\s*[:=]|access[_-]?token\s*[:=]|password\s*[:=])' .
~~~

Expected: no output and exit code 1; treat that no-match exit code as a successful scan.

- [ ] **Step 3: Create and push the public GitHub repository**

~~~bash
gh auth status
gh repo create brain-memory-skill --public --source=. --remote=origin --push
~~~

Expected: GitHub reports the new public repository URL and main is pushed to origin.

- [ ] **Step 4: Confirm publication**

~~~bash
git remote -v
git branch -vv
gh repo view --web=false --json name,url,visibility,defaultBranchRef
~~~

Expected: brain-memory-skill, PUBLIC, main, and a tracking upstream appear in the output.
