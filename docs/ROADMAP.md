# 路线图与任务拆分（ROADMAP）

> 供下一个 agent 团队按优先级推进。每一步建议产出可复查的文档/代码提交。

## P0：资源解包与协议资料搜集（静态，先做）

- [ ] 安装 UnityPy（或使用 AssetStudio）解包 UnityFS：
  - 先解 `artifacts/resources/private-client_resources.json` 列出的 **349 个** 私服专用 bundle
  - 再抽样/全量扫描其余 `assets/bundleassets/*`（共 6318 个，3.19GB）
- [ ] 在解出的 TextAsset / Lua / JSON 中搜索：`g_MsgHandle`、`oldsend`、`IronU`、`NetSocket`、`MsgHandle`、`SendMsg`、`OnRecv`、`SocketConnect`
- [ ] 输出：原版 Lua 脚本 + 配置表存放位置说明；作者私服改过的 bundle 清单与差异
- [ ] 检查 `assets/bin/Data/data.unity3d`（37MB UnityFS）与 `assets/bin/Data/sharedassets0.resource`

## P1：最小本地后端（认证网关 + 兼容 Web API）

按 `docs/后端逆向分析报告.md` 第 4、5 节实现（建议 Node.js 或 Python FastAPI/Flask）：

- [ ] `POST /auth/register`、`/auth/login`（session 64 字符）、`/auth/logout`、`/auth/servers`、`/auth/connect`
  - `webpb_base64` 用 `artifacts/config/webPB_GameServerLogin.proto` 生成；必须满足端口/IP/`http_api_url`/`buildingServers` 校验
- [ ] 兼容 Web API 白名单 19 条路由的最小实现（先 `/api/versionchecknew`、`/api/world-editor-policy`、`/api/playerbuild*`、shop 等）
- [ ] `/api/private-pictures/file/<server>_<submit>_<pic>.png`
- [ ] 让模拟器能访问 `10.126.126.1`：
  - 方案 A：模拟器内 root `iptables -t nat -A OUTPUT -d 10.126.126.1 -j DNAT --to-destination 10.0.2.2`（配合宿主机监听端口；`10.0.2.2` 是模拟器看到的宿主机）
  - 方案 B：`adb reverse tcp:25200 tcp:25200` 等 + 重定向
  - 方案 C：Windows 给回环网卡加 `10.126.126.1` 别名（需管理员）或 Tailscale 网络
- [ ] 联调验收：模拟器里启动游戏 → 注册/登录 → 看到区服列表 → 点区服 → 客户端 `SocketConnect` 指向 `10.126.126.1:25099`

## P2：运行时提取协议（Frida）

- [ ] 确认 frida-server 在跑、`rea.cmd list-frida-devices` 能看到模拟器
- [ ] dump 解密后的 `global-metadata.dat`：在进程内存搜索 `FA B1 1B AF`（版本字段在 +4）
- [ ] hook slua / Lua 加载函数，dump 原版明文 Lua 脚本
- [ ] hook `IronU.NetSocket` / `MsgMgr` / `g_MsgHandle` 的收发，记录：消息号、长度、hex、时间顺序
- [ ] 整理协议表到 `docs/`（消息号 → 方向 → 字段 → 期望响应）

## P3：“进入世界”最小游戏服（TCP）

- [ ] 监听 `25099`（区服 1）
- [ ] 实现握手：`oldsend(4,{accountname,uid,password})` → 响应；`ID290` 授权 → `ID2` 登录；角色列表/创建（`ID3` 等）；初始化队列（`ID6`/`ID7`/`ID43`）；心跳
- [ ] 依据 Lua 适配层注释（`HandleInitMsg`、`g_MsgHandle`、`TryConnectFunc` 等）逐项对齐等待中的 ACK
- [ ] 验收：客户端完成登录并进入场景（能看到角色/世界，无崩溃/断线）

## P4：基础单机玩法

- [ ] 背包/物品、采集与冷却（`errorid/tid/verification/cdtime`、402 扩展）
- [ ] 家园/建筑（`/api/playerbuild*`、`/api/values` 本地拦截逻辑）
- [ ] 商店（`/api/shop_*`、`/api/accountcoinsinfo`/`rolecoinsinfo`）、烹饪、成就
- [ ] 宠物/坐骑基础（参考 `local_adapter.lua` 中 pet/mount hook）

## P5：多人联机与完整玩法（长期）

- [ ] AOI/实体同步、其他玩家、聊天、交易/市场、部落
- [ ] 战斗（技能 101/125/351/553 等）、宠物生命周期、坐骑
- [ ] 反作弊/风控（NetHTProtect 等第三方 SDK 与私服逻辑的交互）
- [ ] 性能与稳定性测试

## 风险与依赖

- `global-metadata.dat` 被加密（`HTPX` 头）、`libil2cpp.so` 字符串被剥；纯静态 IL2CPP dump 不可用，需运行时内存 dump / 脱壳。
- 游戏 TCP 协议体量很大，完整联机是长期工程；建议先以 P3（进世界）为里程碑验证路线，再决定是否投入 P4/P5。
- 模拟器的 adb/frida 环境易被重置（见 `AGENT_HANDOFF.md` 的注意事项）。
