# Agent 交接说明（AGENT_HANDOFF）

> 给接手本项目的下一个 agent 团队。先读本文，再读 `docs/后端逆向分析报告.md`。

## 1. 目标

为一个“创造与魔法”私服客户端重做后端：

- **已完成**：客户端注入层（Java/Frida/JS/Lua）静态逆向；登录认证网关契约；兼容 Web API 路由表；`webPB_GameServerLogin` protobuf schema；作者残留工程信息。
- **待完成**：游戏内 TCP 二进制协议还原 + 游戏服务端实现（详见 `docs/ROADMAP.md`）。

## 2. 当前机器环境（截至交接时）

> 本仓库不含 APK 和工具，以下路径只在本机有效；换机器需重新准备。

| 项 | 位置 / 状态 |
| --- | --- |
| 目标 APK | `E:\创造与魔法\创造与魔法-123.apk`（3,243,879,780 字节；SHA-256 `4b1abb2b431533dbfe26823a3a67294a521916903315e803a9bd3ae3411cdbce`） |
| 逆向分析产物 | `E:\创造与魔法\逆向分析结果\`（本仓库 docs/artifacts 的来源） |
| REA（源码构建） | `E:\创造与魔法\rea\`，版本 7.1.0；统一入口 `E:\创造与魔法\rea.cmd`（自动注入 Node/JDK/Ghidra/JADX/Apktool 环境变量） |
| 便携工具 | `E:\创造与魔法\.tools\`：`node-v24.24.0-win-x64`、`jdk-25`（Temurin 25.0.5.1）、`ghidra_12.2_PUBLIC`、`android\jadx-headless-mcp-0.8.0-all.jar`、`android\apktool\`（3.0.3）、`android\frida\frida-server-17.31.1-android-x86_64` |
| WSL | Ubuntu-24.04（用户 `xivzy`，无 sudo 密码；工具装在 `~/.local`）：Linux Node 24.24.0、JDK 25、Ghidra 12.2、REA 7.2.0（`~/.local/npm-global/bin/rea`）。用于分析 ELF `.so`（Windows Ghidra 不支持 ELF） |
| 模拟器 | MuMu Player 12（`E:\mumu`），设备 `emulator-5554` / `127.0.0.1:16384`；型号 NCO-AL00（HUAWEI），Android 12（SDK 32），x86_64（含 arm64-v8a/armeabi-v7a 翻译），`su` 可用（root） |
| 模拟器内 frida-server | `/data/local/tmp/frida-server-17.31.1`（root 运行中，重启模拟器后需重新拉起） |
| 模拟器内游戏 | 已安装 `com.hero.sm.privateworld`（用户手动安装） |
| adb | **用 MuMu 自带的 `E:\mumu\MuMu Player 12\shell\adb.exe`（36.0.0）**；不要用 `C:\platform-tools\adb.exe`（37.0.0），两者抢 5037 端口会导致 daemon 互相杀、设备 offline |

### 常用命令（PowerShell）

```powershell
# 启动 adb 并连接模拟器（每个新 shell 里 adb daemon 会被环境清理，需同一命令内完成连接+操作）
$adb = 'E:\mumu\MuMu Player 12\shell\adb.exe'
& $adb start-server
& $adb connect 127.0.0.1:16384
& $adb devices -l

# 拉起 frida-server（模拟器重启后）
& $adb -s 127.0.0.1:16384 shell "su -c 'setsid /data/local/tmp/frida-server-17.31.1 -D >/data/local/tmp/frida17.log 2>&1 < /dev/null &'"

# 用 REA 做 Android 静态分析
& 'E:\创造与魔法\rea.cmd' inspect-android-class 'E:\创造与魔法\创造与魔法-123.apk' 'org.czymf.privateclient.PrivateGateway' --detail complete --json
& 'E:\创造与魔法\rea.cmd' inspect-android-method 'E:\创造与魔法\创造与魔法-123.apk' 'org.czymf.privateclient.PrivateGateway' 'connect' --detail complete --json
```

注意事项：
- 每次 Shell 调用结束会清理后台 `adb` daemon；多步 adb 操作要串在同一条命令里（或自己保持一个持久终端）。
- REA 的 `inspect-android-*` 每次会复制 3.24GB APK 到临时目录并启动 JADX，单次约 20s，批量调用请控制次数或考虑直接驱动 `jadx-headless-mcp-0.8.0-all.jar`。
- `gh` CLI 未安装；GitHub 凭据来自环境变量 `GH_TOKEN`（属于 `xivzy0124`，勿写入仓库或文件）。本仓库 `origin` 为 `https://github.com/xivzy0124/czymf.git`（public）。

## 3. 已确认的关键事实（详见分析报告）

### 3.1 客户端注入层
- `BootstrapApplication.onCreate` → `PrivateGateway.install(this)` → `System.loadLibrary("privatebridge")` → `super.onCreate()`。
- `libprivatebridge.so` 是 Frida Gadget（三 ABI）；`libprivatebridge.config.so` 内容：`{"interaction":{"type":"script","path":"libprivatebridge.agent.so"},"runtime":"qjs"}`。
- `libprivatebridge.agent.so` 内含 `mobile-entry.js`（700KB）+ 58-key 配置 + 6 份 Lua + 349 个资源校验表（`MOBILE_RESOURCE_CACHE`）。
- Java 侧（`org.czymf.privateclient`）：`BootstrapApplication`、`PrivateGateway`、`GeneratedConfig`、`ResourcePreparationActivity`、`BootDiagnostics`、`ResourceDiagnostics`。
- `GeneratedConfig` 只有 4 个静态字段：`SERVER_HOST=10.126.126.1`、`HTTP_ORIGIN=http://10.126.126.1:25200`、`GAME_PORT=25099`、`WEB_SCHEMA`（8 个消息的 protobuf 描述）。

### 3.2 认证网关（`http://10.126.126.1:25200`，全部 POST JSON）
- `/auth/login`、`/auth/register`：`{account, password, confirm_password}` → `{session(必须 64 字符), account}`
- `/auth/logout`：Bearer session
- `/auth/servers`：Bearer → `{servers:[{id, name, status:"online", notice?}]}`（≤32）
- `/auth/connect`：Bearer `{server_id:1|2}` → 必须返回：
  - 顶层：`webpb_base64`、`serverIP=10.126.126.1`、`port`（1→25099，2→25199）、`server_id`、`http_api_url`（1→`http://10.126.126.1:25100`，2→`http://10.126.126.1:25200`）、`server_name`、`account`、`uid`、`session_token`（可选）、`resource_cooldowns`（可选）
  - `webpb_base64`（`webPB_GameServerLogin`）：`status=1`、`serverIP`、`port`、`serverTime`、`password`、`buildingServers`（≥1，`buildingserver` 必须等于 `http_api_url` 去尾斜杠）
- 错误文案提示 “请检查 Tailscale 与服务器状态”。

### 3.3 兼容 Web API（`http_api_url` 上）
- 自动附加查询参数 `compatSession=<session_token>`、`compatServerKey=<join_token，可空>`；`/api/playerbuild*` 加 `localHomeNonce`；`/api/Shop_BuyGoods` 加 `localPaymentNonce`。
- 白名单 19 条：`versionchecknew`、`accountcoinsinfo`、`payapilogin/index`、`rolecoinsinfo`、`shop_goodslist`、`shop_newui_goodslist`、`shop_goodsgroup`、`shop_buygoods`、`putimageaudit/post`、`checkpicturestatus`、`checkuploadauth`、`playerbuild`、`playerbuild/get|create|update|delete|adddraw|getdraw`、`dungeonhallserverinfo`。
- 另外：`/api/private-pictures/file/<server>_<submit>_<pic>.png`、`/api/world-editor-policy`（`WORLD1|<0/1>` 文本行格式）、`/api/values`（客户端本地拦截）。

### 3.4 游戏 TCP 协议线索
- 连接：`IronU.SocketConnect(gameHost, gamePort, 0)`，参数由 `transport` 事件设置；`SetServerTimePass(serverTime, password)`。
- 认证包：`oldsend(4, {accountname=account, uid=uid, password=password})`。
- Lua 适配层 hook 的 `g_MsgHandle`：`3, 5, 7, 24, 29, 104, 185, 203, 206, 327, 351, 375, 376, 427, 438, 617`；注释提到 `ID290 → ID2`、`ID6/7/43`、`101/125/351`、`486`、`553`、`402`、`1030/1031` 等。
- `local_adapter.lua`（522KB，38 个 `A.*` 函数）是最重要的“客户端期望服务端行为”说明书，覆盖战斗/宠物/坐骑/交易/部落/家园/成就/烹饪/背包等。

### 3.5 逆向难点
- `global-metadata.dat` 文件头为 `HTPX`（非标准 `0xFAB11BAF`），被加密/保护；`libil2cpp.so` 字符串被剥/加密（无 `il2cpp_init`、`IronU` 等明文）。
- `assets/bundleassets/`（6318 个 UnityFS，Unity 2018.4.30f1，LZ4）可能包含原版 Lua 脚本/数据表；`resources.json` 列出的 349 个是私服客户端专用资源（全部存在于 `assets/bundleassets/`）。
- `ResourcePreparationActivity` 读的是 `assets/private-resources/<id>`，但本 APK 没有该目录（只有 `bundleassets/<id>`），可能是旧逻辑/未触发。

## 4. 已完成的验证

- `rea doctor`：Windows 侧 ghidra/jadx ok、apktool 3.0.3 ok；WSL 侧 ghidra/jadx ok。
- `inspect-android-package` 成功解析 APK（~18s）：包名/版本/SDK 与上一致；`classes7.dex` 中确认 `org.czymf.privateclient.*` 6 个类。
- `inspect-android-class` / `inspect-android-method` 反编译了 `GeneratedConfig`、`PrivateGateway`（install/connect/post/showServers/poll/enqueue/decode/reply/report/resourceEvent/getDataRoot/bootStage/getStatus/lambda$enqueue$0）、`ResourcePreparationActivity`、`BootstrapApplication`。
- 从 `libprivatebridge.agent.so` 提取并校验了完整 JS Agent（esbuild bundle）和 6 份 Lua（`sha256` 与 `embedded_config.json` 记录一致）。
- Frida：`E:\创造与魔法\rea.cmd list-frida-devices` 可看到模拟器设备；frida-server 17.31.1 已推送并运行（与 REA 的 frida 17.31.1 绑定匹配）。

## 5. 注意事项 / 坑

1. **adb 版本冲突**：只用 MuMu 的 adb；别用 platform-tools 37.0.0，否则 daemon 反复被杀、设备 offline。
2. **shell 清理后台进程**：每次命令结束 adb daemon 被杀；frida-server 在模拟器内由 init 托管，跨命令存活。
3. **`cmd /c` 被工具安全策略拦截**：PowerShell 里直接调用 `.cmd`/`.exe` 即可（`& 'E:\创造与魔法\rea.cmd' ...`），不要用 `cmd /c`。
4. **APK 太大**：任何全量复制/上传都要注意（3.24GB）；不要把它提交进 Git。REA 某些命令有 512MiB 输入上限（如 `inspect-apk-signature` 会被固定拒绝）。
5. **`E:\创造与魔法\rea.cmd`** 已自动设置 `JAVA_HOME` / `GHIDRA_INSTALL_DIR` / `REA_JADX_MCP_JAR` / `REA_APKTOOL_COMMAND`，并从脚本所在目录的相对路径取 Node/REA；移动目录后仍可用。
6. ** repo 是 public**：不要提交任何 token、账号密码、个人隐私信息；`GH_TOKEN` 只在环境变量里。
7. 本仓库的 `tools/analysis/*.py` 是从临时分析目录直接拷贝的脚本，内部硬编码了 `C:\Users\Administrator\AppData\Local\Temp\rea-apk-analysis` 等路径，仅作参考，复用前请改路径。

## 6. 相关文档索引

- 完整契约与证据：`docs/后端逆向分析报告.md`
- 协议线索与消息号：`docs/协议线索与消息号.md`
- 任务清单：`docs/ROADMAP.md`
- 原始数据：`artifacts/`（config / javasrc / lua / js / resources）
