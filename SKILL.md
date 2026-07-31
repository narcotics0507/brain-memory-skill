---
name: brain-memory
description: Use when the user says 加载记忆, 加载完整记忆, 搜索记忆, 记忆索引, 记忆状态, 记录记忆, 整理记忆, 保存记忆, 保存完整记忆, 保存记忆并归档资料, or 保存完整记忆并归档资料 for Git-backed project memory in the brain repository.
---

# Brain Memory

## Purpose

Use this skill to keep long-term project memory in a Git-backed brain
repository. The user owns the memory repository; it can be a private GitHub,
GitLab, Gitee, Gitea, or other Git remote.

```text
git@github.com:<user-or-org>/brain.git
https://gitlab.example.com/<group>/brain.git
```

Default local path:

```text
~/Documents/brain
```

Override the local path with:

```text
BRAIN_DIR=/path/to/brain
```

This is an explicit, Git-backed project memory layer. Do not modify Codex
configuration, enable or disable Codex Memories, or lower Codex's native memory
priority as part of this skill. Treat brain as a user-invoked project knowledge
base that complements Codex's own memory and `AGENTS.md`.

Markdown files are the source of truth. SQLite is only a local, rebuildable
search index/cache and must not replace Markdown as durable memory.

## Trigger Words

Default read/start trigger:

- `加载记忆`

Full-history read trigger:

- `加载完整记忆`

Save/end trigger:

- `保存记忆`
- `保存完整记忆`（保留完整证据链、时间线和安全附件；自动全选保存）
- `保存记忆并归档资料`（先列出候选资料，须经用户明确确认后才归档）
- `保存完整记忆并归档资料`（`保存完整记忆` 的显式同义写法；自动全选安全附件）

Operational triggers:

- `记忆状态`: show current brain project, git status, and available memory files.
- `记忆索引`: rebuild the local SQLite/FTS search index.
- `搜索记忆 <关键词>`: search across the whole brain repository, using the SQLite index when available.
- `记录记忆 <内容>`: append a candidate memory note to the current project's `inbox.md`.
- `整理记忆`: promote useful inbox/conversation material into durable files.

Treat these phrases as standard shortcuts. If the user asks explicitly in normal language to read, search, record, organize, save, or snapshot project memory/materials in `brain`, use this skill too.

## Project Name

Use the current workspace folder basename as the default project name.

Examples:

- cwd `~/Documents/新架构` -> project `新架构`
- cwd `~/Documents/foo` -> project `foo`

If the user explicitly gives a project name, use that instead.

Brain project directory:

```text
$BRAIN_DIR/<projectName>
```

Main memory file:

```text
$BRAIN_DIR/<projectName>/<projectName>项目记忆.md
```

Conversation archive directory:

```text
$BRAIN_DIR/<projectName>/conversations/YYYY/MM
```

Optional durable files:

```text
$BRAIN_DIR/<projectName>/index.md
$BRAIN_DIR/<projectName>/bugs.md
$BRAIN_DIR/<projectName>/patterns.md
$BRAIN_DIR/<projectName>/mistakes.md
$BRAIN_DIR/<projectName>/inbox.md
$BRAIN_DIR/<projectName>/runbooks/*.md
```

## Bundled Scripts

Prefer bundled scripts for repeatable operations. They all respect `BRAIN_DIR`
for tests or alternate checkouts; default is `~/Documents/brain`.

```text
scripts/brain-status.sh <project>
scripts/brain-index.sh --rebuild
scripts/brain-search.sh [--project <project>] <query>
scripts/brain-load.sh [--full] <project>
scripts/brain-record.sh <project> <note>
scripts/brain-save-check.sh <project>
```

Use scripts for status, indexed search, load previews, quick inbox notes, and
pre-save secret checks. The SQLite database lives at `.brain-cache/search.sqlite`
by default and is added to `.git/info/exclude`; it is a generated local cache.
For actual memory consolidation, still inspect and edit Markdown deliberately
with the rules below.

## Safety Rules

- Never record real passwords, tokens, webhook URLs, Kubernetes Secret values, private keys, or personal privacy details in clear text.
- Record variable names, Secret names, and safety rules only.
- Do not dump full raw chat logs, screenshot base64, or huge command logs.
- Respect exclusions written in `$BRAIN_DIR/<projectName>/README.md`.
- Stage only files changed inside the relevant `brain/<projectName>` directory and root brain README if intentionally updated.
- Never copy, stage, commit, or push an original local file merely because it was read during a session, except for safe candidates automatically selected by `保存完整记忆`. Other material snapshots require the confirmed workflow below.
- A private Git remote is not a reason to weaken secret handling: never archive real passwords, tokens, private keys, `.env` files, or packet captures. Do not reveal excluded file contents in a candidate list.

## Memory Layers

Use a mixed memory model:

- Main memory: `$BRAIN_DIR/<projectName>/<projectName>项目记忆.md`
  - Store current durable facts only.
  - Read this first at the start of future sessions.
  - Update only when long-term facts, rules, environment information, decisions, workflows, or recurring troubleshooting knowledge changed.
- Conversation archives: `$BRAIN_DIR/<projectName>/conversations/YYYY/MM/YYYY-MM-DD-<archiveTopic>.md`
  - Store useful session history and reasoning.
  - Create only for substantive project work.
- Material snapshots: `$BRAIN_DIR/<projectName>/sources/YYYY/MM/YYYY-MM-DD-<archiveTopic>/`
  - Store user-approved, recoverable copies of a small, bounded set of source files used in one session.
  - Create them automatically for all safe candidates during `保存完整记忆`, or after explicit confirmation during `保存记忆并归档资料`; never create them during ordinary `保存记忆`.
- Decisions: `$BRAIN_DIR/<projectName>/decisions/*.md`
  - Optional.
  - Use only for major durable decisions that deserve a standalone record.
- Index: `$BRAIN_DIR/<projectName>/index.md`
  - Optional.
  - Store a short entry map: key decisions, runbooks, latest important archives.
- Runbooks: `$BRAIN_DIR/<projectName>/runbooks/*.md`
  - Optional.
  - Store repeatable operating procedures.
- `bugs.md`, `patterns.md`, `mistakes.md`
  - Optional.
  - Store recurring troubleshooting fixes, successful approaches, and anti-patterns.
- Inbox: `$BRAIN_DIR/<projectName>/inbox.md`
  - Optional scratchpad for candidate memories created by `记录记忆`.
  - Do not treat inbox content as durable truth until `整理记忆` or `保存记忆` promotes it.
- Local SQLite index: `$BRAIN_DIR/.brain-cache/search.sqlite`
  - Generated cache only.
  - Rebuild with `记忆索引` or `scripts/brain-index.sh --rebuild`.
  - Do not stage, commit, manually edit, or treat as source memory.

Substantive project work includes at least one of:

- Reading and summarizing project materials.
- Making or reviewing project files.
- Establishing a durable rule, decision, workflow, or environment fact.
- Troubleshooting a concrete issue and reaching a useful conclusion.
- Producing a current status, handoff, runbook, or next-step plan.

Non-substantive sessions should not be archived:

- Only a load/save trigger with no resulting project work.
- Testing trigger words.
- Casual chat with no project facts.
- A status check that produced no new useful information.

## Read Depth

`加载记忆` should load enough context to resume work without flooding the context window:

1. Always read project `README.md`.
2. Always read the main memory file.
3. Read `index.md`, `bugs.md`, `patterns.md`, and `mistakes.md` if present and reasonably small.
4. Inventory these folders if present:
   - `conversations/`
   - `decisions/`
   - `runbooks/`
5. Read decision files because they are durable by design.
   - If there are many or very large decision files, read the most recent or most relevant ones and list the rest.
6. Read the latest 3 conversation archive files, newest first.
7. List runbook files.
   - Read `runbooks/README.md` if present.
   - Read specific runbooks only when the current task needs them.
8. In the response, state which memory files were loaded and which historical files were only listed.

`加载完整记忆` should load deeper history:

1. Read `README.md`, main memory, decisions, runbook README files, and conversation archives newest first.
2. Continue until all useful memory is loaded or the context would become too large.
3. If there are too many or very large files, stop before exhausting context, summarize the unread inventory, and say which files were not loaded.

## Read / Start Workflow

When the user says `加载记忆` or `加载完整记忆`:

1. Ensure the brain directory exists (`$BRAIN_DIR`, or `~/Documents/brain` by default).
   - If missing, tell the user to clone or initialize their own private brain repository first.
   - If present, run `git pull --ff-only` on the current branch's configured upstream.
   - If no upstream exists, tell the user to configure one with `git push -u <remote> <branch>`.
2. Determine `<projectName>`.
3. If the project directory or main memory file does not exist, do not fail and do not ask for confirmation.
   - Say: `brain 里还没有 <projectName>，本次按新项目处理`
   - Continue the conversation normally.
   - On `保存记忆`, create memory files only if the session produced substantive project work.
4. If present, read:
   - `$BRAIN_DIR/<projectName>/README.md`
   - `$BRAIN_DIR/<projectName>/<projectName>项目记忆.md`
5. Follow the Read Depth rules:
   - `加载记忆`: default depth, including latest 3 conversation archives.
   - `加载完整记忆`: deeper history, bounded by context.
6. Summarize the loaded context briefly and list loaded files.

You may use `scripts/brain-load.sh [--full] <projectName>` as the first pass,
then read any specific files that the current task needs.

## Status Workflow

When the user says `记忆状态`:

1. Ensure the brain directory exists.
2. Determine `<projectName>`.
3. Run `scripts/brain-status.sh <projectName>`.
4. Summarize:
   - project directory/main memory present or missing
   - git branch, remote, clean/dirty state
   - latest conversation files
   - whether saving is currently safe or needs cleanup first

Do not create, edit, commit, or push files during status checks.

## Search Workflow

When the user says `搜索记忆 <关键词>`:

1. Ensure the brain directory exists.
2. Run `scripts/brain-search.sh --project <projectName> <关键词>` when there is a current project; otherwise run `scripts/brain-search.sh <关键词>`.
3. Read the most relevant matched files before drawing conclusions.
4. State which project/file each useful match came from.

Search is allowed across projects. Indexed search ranks current project, main
memory, decisions, runbooks, bugs, and patterns above older conversation
archives. Do not treat a cross-project hit as current-project truth without
saying it came from another project.

## Index Workflow

When the user says `记忆索引` or asks to rebuild the search index:

1. Ensure the brain directory exists.
2. Run `scripts/brain-index.sh --rebuild`.
3. Confirm the indexed Markdown file count.
4. Do not commit `.brain-cache/`; it is excluded locally and can be regenerated.

## Record Workflow

When the user says `记录记忆 <内容>`:

1. Determine `<projectName>`.
2. Use `scripts/brain-record.sh <projectName> <内容>` for a quick candidate note.
3. The script writes to `inbox.md` only and refuses obvious secret-looking content.
4. Do not commit immediately unless the user also asks to `保存记忆`.

Use `记录记忆` for short candidate facts, reminders, or follow-up items. Use
`保存记忆` for full session archival and Git sync.

## Material Snapshot Workflow

When the user says `保存记忆并归档资料`, use a two-phase workflow. The
conversation archive, durable memory updates, and approved material copies are
saved together only after the user confirms the exact files.

### Phase 1: Candidate review — no write or upload

1. Ensure the brain directory exists and run the same read-only preflight as
   `保存记忆`: pull the configured upstream, determine `<projectName>`, decide
   whether the session is substantive, and derive `<shortTopic>`.
2. Build a bounded candidate list from only:
   - regular files actually read during the current session; and
   - regular files whose paths the user explicitly supplied for archival.
   Do not recurse through a directory, infer files from a pasted path alone, or
   add files merely mentioned in an old memory/archive.
3. For each safe candidate, show a numbered list with its absolute local path,
   type, byte size, and modification time. Do not copy it yet.
4. Exclude and report only the count/category (never the content) of files that
   are symlinks, directories, secret-looking by name or scan, or packet/browser
   captures (`.pcap`, `.pcapng`, `.har`). An explicit confirmation must not
   override these exclusions; a user must first redact the material.
5. Files larger than 25 MiB are not ordinary candidates. Report them separately
   and require a separate explicit instruction plus a configured Git LFS or
   other approved backup destination; never enable LFS automatically.
6. Ask the user to reply with exact candidate numbers/paths, `全部安全候选`, or
   `不归档任何资料`.
7. Stop here. Before that explicit reply, do not create or modify brain files,
   copy material, stage, commit, push, or rename the Codex task.

### Phase 2: Confirmed snapshot and save

1. Accept only the files explicitly confirmed by the user. Re-check each file
   is a regular file and repeat the secret/safety scan immediately before copy.
   If it changed after Phase 1, show its new metadata and ask again.
2. Run the normal Save / End Workflow, but before its pre-commit safety check,
   copy each approved file without moving or modifying its local original into:

```text
sources/YYYY/MM/YYYY-MM-DD-<archiveTopic>/files/
```

   Preserve a path relative to the current project when possible. For a file
   outside the project, use a collision-safe filename under `files/external/`.
3. Create `sources/YYYY/MM/YYYY-MM-DD-<archiveTopic>/manifest.md` recording,
   for every copied file: original local path, repository-relative snapshot
   path, byte size, modification time, SHA-256, and source Git revision when
   available. Do not include file content in the manifest.
4. Add an `归档资料` section to the conversation archive linking the snapshot
   paths and manifest. If the user chose `不归档任何资料`, save the memory
   normally and state that no original files were copied.
5. Run `scripts/brain-save-check.sh <projectName>`, stage only the relevant
   project files, then commit and push once. The final response must name the
   exact files copied and the commit SHA.

## Organize Workflow

When the user says `整理记忆`:

1. Ensure the brain directory exists and run `git pull --ff-only` on the current branch's configured upstream.
   - If no upstream exists, tell the user to configure one with `git push -u <remote> <branch>`.
2. Determine `<projectName>`.
3. Review `inbox.md`, recent conversation archives, and the main memory.
4. Promote only durable material:
   - current facts -> main memory
   - major decisions -> `decisions/*.md`
   - repeatable procedures -> `runbooks/*.md`
   - recurring failures/fixes -> `bugs.md`
   - useful defaults -> `patterns.md`
   - anti-patterns -> `mistakes.md`
5. Remove or mark promoted inbox items so they are not promoted twice.
6. Run `scripts/brain-save-check.sh <projectName>`.
7. Commit and push only if useful changes remain and the secret check passes.

## Save / End Workflow

When the user says `保存记忆`:

This ordinary workflow archives memory only. Do not copy original local
materials unless the user used the separate `保存记忆并归档资料` trigger and
completed its explicit confirmation step.

1. Ensure the brain directory exists.
   - If missing, tell the user to clone or initialize their own private brain repository first.
   - If present, run `git pull --ff-only` on the current branch's configured upstream.
   - If no upstream exists, tell the user to configure one with `git push -u <remote> <branch>`.
   - If pull fails because of conflicts, stop and report the conflict.
2. Determine `<projectName>`.
3. Decide whether this session produced substantive project work using the Memory Layers rules.
   - If not substantive, do not create files and do not commit.
   - Final response should say: `本次没有可归档的项目实质内容，未创建 brain 文件，未提交`
   - Stop the save workflow here.
4. Create a human-readable `<shortTopic>` for this session.
   - Base it on the actual project work, not on trigger words such as `加载记忆` or `保存记忆`.
   - Prefer `主要对象 + 动作/问题` in concise Chinese or mixed Chinese/English.
   - Do not include the date or `<projectName>` in `<shortTopic>`.
   - Good examples: `KCloud-S WAF 跳转排查`, `K3Cloud WAF 发布`, `shopify-back 证书链路排查`.
   - If there are several unrelated topics, choose the most durable outcome or use a concise combined topic.
5. Derive save names from the same `<shortTopic>`:
   - Codex task title: `<shortTopic>`
   - Git commit subject: `docs: <shortTopic>`
   - Conversation archive filename: by default, `YYYY-MM-DD-<shortTopic>.md`. Keep the concise Chinese or mixed Chinese/English topic unchanged in the filename; do not translate or transliterate it merely to create an ASCII slug.
   - Use `YYYY-MM-DD-<slugTopic>.md` with a short ASCII kebab-case `<slugTopic>` only when the user explicitly asks for English filenames.
6. If `$BRAIN_DIR/<projectName>` does not exist, create it as a new project memory directory.
7. If `$BRAIN_DIR/<projectName>/README.md` does not exist, create a concise README with:
   - project name
   - main memory file name
   - reminder to exclude unrelated content
   - reminder not to store secrets
8. Create `$BRAIN_DIR/<projectName>/conversations/YYYY/MM` if needed.
9. Write a conversation archive named:

```text
conversations/YYYY/MM/YYYY-MM-DD-<archiveTopic>.md
```

10. Archive content should include:
   - 本次目标
   - 读取过的资料
   - 关键结论
   - 做过的改动
   - 验证结果
   - 当前状态
   - 遗留问题
   - 下次继续前应先读哪些文件
11. If the main memory file does not exist, create it by reading the current project folder and summarizing the durable project facts.
12. If the main memory file exists, update it only if the session produced durable new facts, rules, environment information, deployment changes, important decisions, or recurring troubleshooting knowledge.
13. If the session produced a major standalone decision, create or update an appropriate file under `decisions/`.
14. Before committing, run `scripts/brain-save-check.sh <projectName>` and verify there are no clear-text secrets.
15. Run `git status`. If there are no changes, do not commit, do not rename the task, and say no brain changes were needed.
16. Commit with the subject `docs: <shortTopic>` and push the current branch's configured upstream. Stop and report the setup command pattern `git push -u <remote> <branch>` if no upstream exists.
17. After a successful commit and push, rename the current Codex task to `<shortTopic>` when a thread-title tool is available.
   - In the Codex app, use `codex_app.set_thread_title` and omit `threadId` to target the current task.
   - If no thread-title tool is available, skip renaming and include the suggested title in the final response.
   - Do not rename the task for failed saves, no-op saves, or sessions that did not create/update a conversation archive.
18. Final response must include:
   - Commit SHA
   - Branch pushed
   - Files written or updated
   - Task title, if renamed or suggested

## Complete Save Workflow

When the user says `保存完整记忆` or `保存完整记忆并归档资料`, follow the
Save / End Workflow without asking for attachment confirmation. Before its
pre-commit safety check, perform the automatic attachment and completeness
gate below.

1. Build the bounded candidate list defined in the Material Snapshot Workflow
   from files actually read this session or explicitly supplied by the user.
   Select every safe regular file up to 25 MiB automatically; do not show a
   candidate prompt or wait for a reply.
2. Exclude secret-looking files, captures, symlinks, directories, and files
   over 25 MiB. Do not copy them or ask to override the exclusion; record only
   their safe identity/category and recovery path in the evidence index.
3. Copy each automatically selected file and create its manifest by following
   the Confirmed Snapshot and Save steps 2–5, without the confirmation step.
4. Add these sections to the archive:
   - `证据索引`: every material actually read this session, its path/URL or
     identity, purpose, and modification time/revision/hash when available.
     Label inaccessible, excluded, or sensitive material without exposing its
     content.
   - `操作与变更时间线`: meaningful investigation, configuration, and file
     changes in causal order; include before/after state when known.
   - `决策与依据`: each durable decision, alternatives considered, and the
     evidence supporting it. Mark assumptions and inferences explicitly.
   - `验证与未验证项`: commands, UI checks, test results, expected outcome,
     remaining gaps, risks, and any safe rollback/recovery path.
   - `续办清单`: concrete owner-free next actions plus an ordered list of
     files/archives to read first when resuming.
5. Update the main memory with only durable current facts; add a decision or
   runbook file when the record is large enough to deserve a stable home.
6. Before committing, confirm all material actually read is either in the
   evidence index or explicitly marked excluded; every conclusion has evidence
   or an inference label; every user-approved change has a validation result or
   unresolved status; and no secret, raw chat dump, or unconfirmed source copy
   is present.
7. Link every automatically selected source snapshot from the evidence index.
   For material that cannot be attached, retain its safe
   identity/metadata and the recovery path instead of silently omitting it.
8. In the final response, report the archive path, durable files updated,
   evidence-item count, attachment count, excluded-item count, and any
   verification gaps.

Suggested commit messages:

```text
docs: <shortTopic>
```

## If Project Memory Does Not Exist

If this is the first memory for a project, `加载记忆` should not block. Treat the project as new and continue.

On `保存记忆`, create files only if the session produced substantive project work:

- `$BRAIN_DIR/<projectName>/README.md`
- `$BRAIN_DIR/<projectName>/<projectName>项目记忆.md`
- `$BRAIN_DIR/<projectName>/conversations/YYYY/MM/YYYY-MM-DD-<archiveTopic>.md`
- optional `$BRAIN_DIR/<projectName>/index.md` if it helps future loading

Then commit, push, and rename the Codex task using the Save / End Workflow title rules.

Keep the main memory practical. It should help the next session resume work quickly, not preserve every detail.
