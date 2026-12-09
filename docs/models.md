# 模型与凭据

在 TeamAgentX 的 **更多 → 模型管理 → 新增模型** 填写 **API URL**、**API Key** 和模型 ID。用各自模型供应商支持的协议和模型。密钥只放在服务器上的应用表单或本机凭据输入窗口，不要放进仓库、共享项目记忆或公开截图。

| 成员 | 配置 |
| --- | --- |
| Claude 讨论 | 使用支持 Anthropic 协议的供应商条目，绑定给讨论助手。 |
| Claude Code 规划和审查 | 创建 Claude Code 助手，绑定支持 Claude Code 调用的 Anthropic 供应商。可以与讨论助手选择不同模型。 |
| Codex 执行，用 API | 创建支持 Codex 的 OpenAI 协议供应商条目，再绑定给 Codex 助手。API URL、协议和模型 ID 以该供应商文档为准。 |
| Codex 执行，用 ChatGPT 账号 | 使用 Codex CLI 的 ChatGPT 登录，并在 TeamAgentX 的 Codex 助手选择本地默认配置。 |

可以从你自己的配置工具（如 CC Switch）查看供应商的 Base URL、模型 ID 和凭据，复制到 TeamAgentX 对应条目。TeamAgentX 不需要访问 CC Switch 的数据目录。

## 在隔离服务器中给 Codex 登录

这个部署脚本给服务器使用独立的 `data\profile`。已经在 Windows 用户自己的 Codex 中登录，并不意味着 TeamAgentX 的助手也已经登录。

1. 先创建 Codex 助手，并在助手界面取得该助手的 ID。
2. 在新的 Windows PowerShell 窗口中执行以下命令，把第一行改成实际的安装路径，把占位符换成该助手 ID。

```powershell
$install = Join-Path $env:LOCALAPPDATA 'TeamAgentXRoom'
$env:CODEX_HOME = Join-Path $install 'data/profile/.teamagentx/acp-config/<助手ID>/codex'
New-Item $env:CODEX_HOME -ItemType Directory -Force | Out-Null
Remove-Item Env:OPENAI_API_KEY,Env:OPENAI_BASE_URL -ErrorAction SilentlyContinue
codex -c 'cli_auth_credentials_store="file"' login
codex login status
```

在浏览器完成 ChatGPT 授权。随后在 TeamAgentX 设置 Codex 助手：使用 ChatGPT 登录时清空供应商绑定，使用 API 时绑定自己的 API 条目。分别在新建的测试房间 @Codex 发小任务，确认实际执行和返回结果。额度和可用模型取决于账号及供应商。 [Codex 身份验证](https://developers.openai.com/codex/auth)

第一轮验收可以在一个空的测试目录进行：让 Claude Code 提供实现计划，让 Codex 创建小文件并跑验证命令，最后请 Claude Code 查看实际改动和测试结果。
