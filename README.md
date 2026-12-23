# czymf — 创造与魔法私服客户端逆向与后端重建

对 `创造与魔法-123.apk`（3.24GB，包名 `com.hero.sm.privateworld`，versionName 1.0.0885）的静态逆向结果，面向“重建后端服务”的交接仓库。

> 本仓库只保存**分析文档与提取出的文本产物**，不包含 APK 本体、二进制、`node_modules` 或任何凭据。

## 当前结论

- APK 由 **原版 Unity IL2CPP 游戏** + **私服作者注入的客户端层**组成：
  - `org.czymf.privateclient.*`（Java）：`GeneratedConfig`（写死服务器地址/端口/WebPB schema）、`PrivateGateway`（登录认证 HTTP 客户端）、`BootstrapApplication`、`ResourcePreparationActivity` 等 6 个类
  - `libprivatebridge.so` = 内嵌 Frida Gadget；`libprivatebridge.agent.so` = 约 700KB 的 esbuild 打包 JS Agent（`mobile-entry.js`）
  - 6 份 Lua 适配脚本（核心 `local_adapter.lua` 522KB）由 JS Agent 注入游戏 slua 虚拟机
  - `assets/private-client/resources.json`：349 个私服资源 bundle 清单（含 SHA-256）
- **登录/选服层已经完整还原**：认证网关接口、字段校验、区服端口、Web API 路由表、`webPB_GameServerLogin` protobuf 结构。
- **游戏内逻辑（TCP 二进制协议）尚未还原**：APK 内没有作者的服务端代码（`czymfHost/server-next`，服务端版本迭代到 release 147），只有客户端侧的大量兼容补丁与协议线索。
- 作者残留工程名 **czymfHost**，路径 `../czymfHost/server-next-worktrees/login-recovery-r64-20261107/tools/AndroidClient/agent/` 等，详见分析报告。

## 关键地址（编译期写死在 `GeneratedConfig`）

| 项 | 值 |
| --- | --- |
| `SERVER_HOST` | `10.126.126.1` |
| `HTTP_ORIGIN`（认证网关） | `http://10.126.126.1:25200` |
| 区服 1 | 游戏 TCP `25099` / 兼容 HTTP API `http://10.126.126.1:25100` |
| 区服 2 | 游戏 TCP `25199` / 兼容 HTTP API `http://10.126.126.1:25200` |

## 仓库导航

| 路径 | 内容 |
| --- | --- |
| [docs/AGENT_HANDOFF.md](docs/AGENT_HANDOFF.md) | **给下一个 agent 团队的交接说明**：本机环境、已完成、待办、如何验证、坑位 |
| [docs/后端逆向分析报告.md](docs/后端逆向分析报告.md) | 完整分析报告：架构、认证网关契约、Web API 路由、proto schema、Lua/JS 线索 |
| [docs/协议线索与消息号.md](docs/协议线索与消息号.md) | 游戏 TCP 协议相关的 Lua hook、消息号、认证包与后续提取思路 |
| [docs/ROADMAP.md](docs/ROADMAP.md) | 分阶段任务清单（解包 → 最小后端 → 进世界 → 玩法 → 联机） |
| `artifacts/config/` | `embedded_config.json`（JS Agent 58-key 配置）、`WEB_SCHEMA.json`、`webPB_GameServerLogin.proto` |
| `artifacts/javasrc/` | `org.czymf.privateclient` 反编译源码（PrivateGateway 等） |
| `artifacts/lua/` | 6 份内嵌 Lua 适配器原文 |
| `artifacts/js/mobile-entry.own.js` | 从 `libprivatebridge.agent.so` 提取的 JS Agent |
| `artifacts/resources/private-client_resources.json` | 349 个私服资源清单 |
| `tools/analysis/` | 本次分析用到的 Python 提取/探测脚本（路径为当时环境，需按需修改） |

## 快速开始（对下一个团队）

1. 读 [docs/AGENT_HANDOFF.md](docs/AGENT_HANDOFF.md) 了解环境和已完成项。
2. 按 [docs/ROADMAP.md](docs/ROADMAP.md) 从 P0 开始：解包 UnityFS 找原版 Lua/协议定义；同时实现最小认证网关跑通登录。
3. 接口契约直接看 [docs/后端逆向分析报告.md](docs/后端逆向分析报告.md) 第 4、5 节与 `artifacts/config/webPB_GameServerLogin.proto`。

## 免责声明

本项目仅用于学习、研究与互操作性分析；请自行确保对目标软件、数据和服务的使用符合当地法律法规及相关许可。
