# ChatGPT 网页与房间交接

用自己的 ChatGPT 账号在网页里讨论。把确认的方案复制到 TeamAgentX 的讨论房间，然后用房间里的 Claude 继续讨论。讨论定稿后，把目标、范围、验收标准和待确认问题发到实现房间，再在房间里选中相应的 Claude Code 或 Codex 助手。

房间内的 `@ChatGPT 网页` 不会触发 ChatGPT 网页会话。网页中的 ChatGPT 自定义应用可以通过 MCP 工具主动读取或发送消息，需要单独建立连接。Tailscale Serve 地址仅供参与设备访问，OpenAI 云端不会通过这个私有地址加入房间。

## 可选 MCP 接入

本仓库的安装脚本提供 TeamAgentX 主机和 Tailscale 接入。ChatGPT 网页的 MCP 服务需单独部署。

1. 运行一个 MCP 服务，通过 TeamAgentX 登录接口和讨论房间消息接口访问自己的房间。只开放所需的读消息和写交接摘要工具。服务端按显式允许的房间 ID 校验每次请求。
2. 在自己的 OpenAI Platform 项目创建安全 MCP 隧道，并关联支持自定义应用的 ChatGPT 工作区。按官方教程运行隧道客户端并连接 MCP 服务，运行密钥只在本机设置。
3. 在 ChatGPT 网页的应用设置中创建自定义应用并选择该隧道，再在网页对话添加这个应用。先在测试房间读一条测试消息，再发送测试交接摘要并在 TeamAgentX 核对。给新房间授权需按第 1 步加入对应的房间 ID。

[OpenAI MCP 隧道](https://developers.openai.com/apps-sdk/deploy/secure-mcp-tunnels)
