# Brain Memory

为 Codex 提供由 Git 管理的项目长期记忆。用户通过中文触发词加载、搜索、记录、整理和保存记忆；Markdown 是持久数据源，SQLite 只用于本地可重建搜索索引。

## 先分清两个仓库

| 仓库 | 用途 | 可见性与位置 |
| --- | --- | --- |
| `brain-memory-skill` | 公开的 Skill、脚本和测试 | 安装到 `$CODEX_HOME/skills/brain-memory` |
| `brain` | 你的项目记忆数据 | 建议使用自己选择的私有 Git 仓库，默认检出到 `~/Documents/brain` |

公开 Skill 仓库绝不能包含或嵌套私有 `brain` 数据仓库。二者应使用不同目录、不同 Git 历史；更新或卸载 Skill 不会替你删除私有记忆。

## 前置条件

- 已安装可加载本地 Skill 的 Codex。
- 已安装 Git，并已设置提交身份（`user.name`、`user.email`）。
- 若要跨设备同步，准备一个私有 GitHub、GitLab、Gitee、Gitea 或其他 Git 远程仓库，并配置相应 SSH 密钥。

## 安装公开 Skill

```bash
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
mkdir -p "$CODEX_HOME/skills"
git clone https://github.com/narcotics0507/brain-memory-skill.git "$CODEX_HOME/skills/brain-memory"
```

### 可复用 Fork 模板（二选一）

上面是本项目的实际安装地址。若从自己的 GitHub fork 安装，请不要再运行上面的 clone，而是把 `<owner>` 替换为你的用户名或组织名后使用：

```bash
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
mkdir -p "$CODEX_HOME/skills"
git clone https://github.com/<owner>/brain-memory-skill.git "$CODEX_HOME/skills/brain-memory"
```

安装后新开一个 Codex 任务，使 Skill 重新被发现。这里克隆的是公开代码，不是你的私有记忆数据。

## 初始化私有 brain 仓库

> [!WARNING]
> 以下代码块只适用于全新或空目录。若跳过预检，`printf ... > README.md` 会覆盖已有 `README.md`。目录非空、已有本地数据或已有私有远程仓库时，不要运行本段；请使用下方“已有私有仓库”的 clone 方案，或保留现有仓库并让 `BRAIN_DIR` 指向它。

以下命令先拒绝非空目录，再在默认数据目录创建独立仓库和首个提交：

```bash
(
  set -eu
  brain_dir="$HOME/Documents/brain"
  if [ -e "$brain_dir" ] && [ ! -d "$brain_dir" ]; then
    printf 'Refusing to initialize non-directory path: %s\n' "$brain_dir" >&2
    exit 1
  fi
  if [ -d "$brain_dir" ]; then
    entries="$(ls -A "$brain_dir")"
    if [ -n "$entries" ]; then
      printf 'Refusing to initialize non-empty directory: %s\n' "$brain_dir" >&2
      exit 1
    fi
  fi
  mkdir -p "$brain_dir"
  cd "$brain_dir"
  git init -b main
  printf '# My Brain\n\nPrivate project memory. Never store secrets.\n' > README.md
  git add README.md
  git commit -m "docs: initialize private brain"
)
```

然后在所选平台创建一个空的私有仓库。常见 SSH 地址格式如下：

```text
GitHub: git@github.com:<owner>/brain.git
GitLab: git@gitlab.com:<namespace>/brain.git
Gitee:  git@gitee.com:<namespace>/brain.git
Gitea:  git@<host>:<namespace>/brain.git
```

- 将 `<owner>` 替换为 GitHub 用户名或组织名。
- 将 `<namespace>` 替换为 GitLab/Gitee 的用户、群组或组织路径。
- 将 `<host>` 替换为自建 Gitea 的域名或 SSH 主机名；若服务要求特殊 SSH 端口，请使用它提供的 clone 地址。

例如连接 GitHub 并为当前 `main` 分支设置上游：

```bash
git remote add origin git@github.com:<owner>/brain.git
git push -u origin main
```

远程仓库名、远程名和分支名都可以不同；Skill 只依赖当前分支已配置跟踪上游（tracking upstream），不依赖 `origin` 或 `main`。

### 已有私有仓库

已有私有远程仓库时，选择一个不存在或为空的目标目录直接克隆，不要再次执行 `git init`：

```bash
git clone git@github.com:<owner>/brain.git "$HOME/Documents/brain"
```

把示例地址替换为你的实际私有远程地址。

### 覆盖数据目录

`BRAIN_DIR` 会覆盖默认的 `~/Documents/brain`：

```bash
export BRAIN_DIR="$HOME/Documents/private-brain"
git clone git@gitlab.com:<namespace>/brain.git "$BRAIN_DIR"
```

需要长期生效时，将 `export BRAIN_DIR=...` 加入 shell 配置。该目录必须指向私有数据仓库，不能指向公开 Skill 目录。

## 命令速查

| 对 Codex 说 | 行为 |
| --- | --- |
| `加载记忆` | 加载当前项目的主要记忆、索引和最近 3 份会话归档 |
| `加载完整记忆` | 在上下文容量允许范围内加载更完整的历史 |
| `记忆状态` | 只读检查项目文件、Git 分支/远程/工作区和最近归档；不拉取、不写入 |
| `记忆索引` | 重建本地 SQLite/FTS 搜索索引 |
| `搜索记忆 <关键词>` | 搜索当前项目或整个 brain，并读取相关命中 |
| `记录记忆 <内容>` | 将候选内容写入当前项目 `inbox.md`，不立即提交 |
| `整理记忆` | 把 inbox 和近期材料提炼到长期记忆、决策或 runbook |
| `保存记忆` | 归档有实质内容的会话，通过检查后提交并同步当前分支 |

项目名默认取当前工作区目录名，也可以在请求中明确指定。

## 数据布局

```text
$BRAIN_DIR/
├── README.md
├── .brain-cache/search.sqlite       # 本地生成，不提交
└── <projectName>/
    ├── README.md
    ├── <projectName>项目记忆.md      # 当前长期事实
    ├── inbox.md                      # 候选记忆
    ├── index.md                      # 可选入口索引
    ├── bugs.md / patterns.md / mistakes.md
    ├── decisions/*.md
    ├── runbooks/*.md
    └── conversations/YYYY/MM/YYYY-MM-DD-<topic>.md
```

Markdown 文件是事实来源；`.brain-cache/search.sqlite` 可随时用 `记忆索引` 重建，不应暂存或提交。

## Git 同步行为

- `加载记忆`、`加载完整记忆`、`记忆索引`、`搜索记忆`、`记录记忆`、`整理记忆` 和 `保存记忆` 可能在开始工作前，对当前分支已配置的上游运行 `git pull --ff-only` 进行快进同步。
- `记忆状态` 始终是只读操作：它不会拉取远程内容，也不会创建、编辑、提交或推送文件。
- `保存记忆` 仅在会话有可归档内容且安全检查通过时，以 `docs: <shortTopic>` 提交，并推送到当前分支已配置的上游。
- 没有上游时，先按实际名称运行 `git push -u <remote> <branch>`；可用 `git remote -v`、`git branch --show-current` 和 `git branch -vv` 检查配置。
- 加载、索引、搜索和记录脚本在拉取失败时默认打印警告，并继续使用本地记忆；如需严格模式，设置 `BRAIN_MEMORY_REQUIRE_PULL=1`，拉取失败即停止。`整理记忆` 和 `保存记忆` 遇到拉取冲突时会停止。任何流程都不会强制覆盖 Git 历史。

因此 GitHub、GitLab、Gitee、Gitea 以及任何支持 Git 跟踪分支（tracking branch）的托管服务都可使用。

## 安全边界

Never store secrets. 不要记录密码、令牌、webhook URL、Kubernetes Secret 值、私钥或明文隐私数据；只保留变量名、Secret 名和必要的安全规则。不要保存完整原始聊天、截图 base64 或巨量命令日志。

提交前，`保存记忆` 和 `整理记忆` 会使用 `scripts/brain-save-check.sh` 检查明显敏感内容。检查不能替代人工判断：远程仓库仍应设为私有，并仅授权需要访问的人。

## 验证与维护

在公开 Skill 仓库中运行脚本测试：

```bash
bash tests/test-brain-memory-scripts.sh
```

更新公开 Skill：

```bash
git -C "${CODEX_HOME:-$HOME/.codex}/skills/brain-memory" pull --ff-only
```

卸载前确认目标路径确实是公开 Skill 副本，然后执行：

```bash
rm -rf "${CODEX_HOME:-$HOME/.codex}/skills/brain-memory"
```

这不会删除默认的 `~/Documents/brain` 或 `BRAIN_DIR` 指向的私有仓库；私有数据的备份、访问控制和删除始终由你负责。
