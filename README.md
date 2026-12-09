# Windows 多模型协作房间

将一台 Windows 电脑用作 TeamAgentX 主机，Mac 和其他 Windows 通过 Tailscale 在异地加入。房间历史、助手配置和工作目录存放在主机上。参与设备用浏览器登录房间。

## 1. 在 Windows 主机安装房间

先安装 Windows 版 [Git](https://git-scm.com/download/win) 和 [Node.js LTS](https://nodejs.org/en/download)（22 或 24 LTS）。仓库脚本固定了 [TeamAgentX 版本](https://github.com/dbfu/teamagentx/tree/e289279686f03ae1de9c10a78c78370da1f26f95)，使用 Node.js 原生构建，无需 Docker。

下载或克隆本仓库。在 Windows PowerShell 中进入仓库目录，运行：

```powershell
.\scripts\Install-Room.ps1 -AtLogOn
```

默认装到 `%LOCALAPPDATA%\TeamAgentXRoom`。也可以指定一个尚未创建的目录：

```powershell
.\scripts\Install-Room.ps1 -InstallDir 'F:\TeamAgentXRoom' -AtLogOn
```

`-AtLogOn` 创建当前 Windows 用户的登录启动任务，并立即启动。省略它时，从安装目录运行 `.\Start-Room.ps1`，并保持该窗口开启。安装中断后可选择新目录重试，已有安装目录不会被覆盖。

打开主机的 [本机房间](http://127.0.0.1:17331/)，完成首次注册并保存房间账号。安装目录下的 `data` 包含数据库、上传文件和模型登录状态，应从备份副本恢复，也应排除在版本控制之外。在通电并保持 Windows 用户登录的情况下，主机可继续处理请求。任务计划程序里的 `TeamAgentX-Room` 可以手动启动。

## 2. 创建讨论与实现房间

每个项目创建两间群聊，例如「示例项目 · 方案讨论」和「示例项目 · 实现与审查」。两间房的工作目录都填 **Windows 主机上的实际项目路径**，在各自的群设置里选**手动模式**。

| 房间 | 成员和分工 |
| --- | --- |
| 方案讨论 | Claude 参与方案讨论。ChatGPT 网页可手动转交，或接入可选的私有 MCP 连接。 |
| 实现与审查 | Claude Code 制定框架、拆任务和审查。Codex 实现和运行测试。 |

把跨房间的项目约定、已确认决策和验收要求放进项目目录的 `PROJECT_MEMORY.md`，并在两间房的规则里要求先读取它。另一个项目用另一个工作目录。聊天历史仍各自保存。

[配置 Claude API、Codex API 和 Codex ChatGPT 登录](docs/models.md)

## 3. 给主机开启 Tailscale HTTPS

在主机安装 [Tailscale](https://tailscale.com/download)，登录自己的 Tailscale 网络，确认状态为 Connected。先确认主机本地能打开房间，再在 PowerShell 运行：

```powershell
tailscale serve --bg http://127.0.0.1:17331
tailscale serve status
```

如果尚未启用 HTTPS，命令会给出官方启用链接。打开它，只选 **Enable HTTPS**，取消可选的 **Tailscale Funnel**。设备的证书域名会记录在公开证书透明度日志，房间访问仍受 Tailscale 网络权限及 TeamAgentX 登录控制。

成功后，Serve 会输出一个以 `.ts.net` 结尾的 HTTPS 地址，终端状态应标明 **tailnet only**。无需在路由器上做端口转发。 [Tailscale Serve 文档](https://tailscale.com/kb/1312/serve)

## 4. 让其他电脑异地加入

1. 在 Mac 或 Windows 安装 Tailscale，用同一账号登录，或接受拥有者发出的网络邀请，确认状态为 **Connected**。
2. 在浏览器打开上一步 **Serve 输出的完整 HTTPS 地址**。
3. 用 TeamAgentX 房间账号登录。Tailscale 登录负责网络连通，TeamAgentX 登录负责房间访问。

也可以让一台客户端连手机热点，再打开 HTTPS 地址验证异地访问。Tailscale Personal 有免费额度，以官方页面的适用范围为准。 [Tailscale 定价](https://tailscale.com/pricing)

## 5. 验证与排错

| 现象 | 检查 |
| --- | --- |
| 主机本地页面打不开 | 先检查房间进程和端口 17331。打开 `http://127.0.0.1:17331/health`，应返回 `"status":"ok"`。 |
| 异地浏览器打不开 | 先在客户端确认 Tailscale 已连接，再在主机执行 `tailscale serve status`。试开同一 HTTPS 地址的 `/health`。 |
| 出现 `ERR_CONNECTION_CLOSED`，同时开着 Clash Verge 等系统代理 | 在出错电脑的代理客户端中，把这个房间的完整 `.ts.net` 域名加入系统代理的绕过列表，再刷新页面。 |
| 首页正常，进房后无法收到实时消息 | 在两台设备登入同一测试房间，发送普通测试消息，确认另一台实时显示。浏览器代理还需允许该域名的 WebSocket。 |
| 刚登录 ChatGPT 网页，却不能在房间里 @ChatGPT | 网页插件能读写获准接入的讨论房间。房间内 @ 无法打开 ChatGPT 网页会话。 |


### Mac 同时使用 Clash Verge

1. 保持 Tailscale 已连接，先临时关闭 Clash Verge 的「系统代理」，再刷新。如果仍打不开，再临时关闭「TUN 模式」试一次，确认是哪一层拦了连接。
2. 系统代理导致的问题，可在 Clash Verge 的系统代理绕过列表中加入房间的完整域名。只填主机名，不带 https 或路径。
3. 如果 TUN 也拦截，把示例规则中的域名换成房间的完整主机名，并加在 Clash 配置的代理规则或 MATCH 之前。

   ~~~yaml
   - DOMAIN,room-host.example.ts.net,DIRECT
   ~~~

   如果启用了 Fake IP，仍解析不通时，将同一个主机名加入 fake-ip-filter，再用 macOS 的系统 DNS 解析。先确认 Tailscale 客户端允许使用 Tailscale DNS。

4. 恢复代理后打开房间的 HTTPS 地址，确认能继续登录和收消息。如果临时关代理和 TUN 都无效，再从客户端检查设备是否在线，并在主机运行 tailscale serve status。


### Tailscale 主机改名后

旧的收藏链接可能失效。先在主机打开本机房间，确认服务仍在运行，再执行这两条命令更新 Serve 的房间入口。

~~~powershell
tailscale serve --bg http://127.0.0.1:17331
tailscale serve status
~~~

在其他设备改用 Serve 输出的新 HTTPS 地址。如果使用了 Clash Verge 的域名绕过、DIRECT 或 Fake IP 例外规则，把旧域名替换为新域名。第一次打开可能需要等待新域名的 HTTPS 证书签发。

[可选：用 ChatGPT 网页插件转交方案](docs/chatgpt-web.md)
