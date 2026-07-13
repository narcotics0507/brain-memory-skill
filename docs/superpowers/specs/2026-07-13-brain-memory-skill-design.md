# Brain Memory Skill 开源设计

## 目标

将本机的 `brain-memory` Codex skill 发布为独立、公开、可安装的 GitHub 仓库 `brain-memory-skill`，采用 MIT 许可证。仓库只发布通用的 skill 定义、脚本、测试和使用文档；绝不发布任何用户的 brain 记忆内容、本机配置或凭据。

## 发布范围

包含：

- `SKILL.md`：Brain Memory 的触发词、工作流、安全规则和 Git-backed memory 模型。
- `scripts/`：状态、加载、索引、搜索、记录和保存前安全检查脚本。
- `tests/`：使用临时目录的脚本集成测试。
- `agents/openai.yaml`：Codex skill 的界面元数据。
- `README.md`：安装、创建私有 brain 数据仓库、GitHub/GitLab/Gitee/Gitea 远端配置、命令速查和安全说明。
- `LICENSE`：MIT License。
- `.gitignore`：忽略本地缓存、Python 缓存、macOS 元数据和测试临时文件。
- `.github/workflows/test.yml`：在 Ubuntu 上执行脚本测试。

明确排除：

- `~/Documents/brain` 或任何项目记忆、会话归档、SQLite 索引。
- SSH 私钥、GitHub Token、环境变量文件、Git 认证文件和本机绝对路径。

## 仓库结构

```text
brain-memory-skill/
├── .github/workflows/test.yml
├── agents/openai.yaml
├── scripts/
├── tests/
├── .gitignore
├── LICENSE
├── README.md
└── SKILL.md
```

仓库根目录就是可安装的 skill 目录。用户可以将该仓库克隆为 `$CODEX_HOME/skills/brain-memory`，无需再移动内部子目录。

## 必要的公开化修订

保留现有中文工作流与脚本行为。只作以下兼容性修订：

1. 将保存流程中的“推送到 `master`”改成“推送当前分支的已配置 upstream（通常为 `main`）”，并在未配置 upstream 时明确提示用户先设置远端。
2. 在 README 中说明私有 brain 数据仓库和公开 skill 仓库是两个不同仓库。
3. README 提供完整的私有数据仓库初始化流程：创建仓库、`git init`、首次提交、添加 `origin`、设置 upstream，以及 SSH/HTTPS 两种远端 URL 示例。
4. README 明确给出 GitHub、GitLab、Gitee 和自托管 Gitea 的远端 URL 示例，并说明 skill 使用标准 Git，不绑定任何代码托管服务。
5. 添加 MIT 许可、安装说明、测试说明和贡献说明。
6. 生成并校验 `agents/openai.yaml`，使 Codex 可以正常发现和展示 skill。

## 验证标准

在提交和发布前完成：

1. 运行现有 `tests/test-brain-memory-scripts.sh`。
2. 运行 skill 格式校验器 `quick_validate.py`。
3. 搜索待发布文件，确认没有真实 Token、密码、私钥、用户路径或项目记忆。
4. 审核 `git diff --cached`，确认仅包含设计中列出的公开文件。
5. 在 GitHub Actions 中执行同一测试脚本，保证后续修改可持续验证。

## 发布流程

1. 在当前工作区创建 `brain-memory-skill` 子目录并初始化 `main` 分支。
2. 复制并清理源 skill，补齐开源元数据与 CI。
3. 验证通过后提交首个提交：`feat: open-source brain memory skill`。
4. 使用已登录的 GitHub 账户创建公开仓库 `brain-memory-skill`，添加 `origin` 并推送 `main`。
5. 返回 GitHub URL、提交 SHA、验证结果和安装命令。

## 非目标

- 不迁移或公开任何真实 brain 知识库。
- 不创建 GitLab 仓库。
- 首版不发布到第三方 marketplace、不引入遥测、不依赖云服务。
