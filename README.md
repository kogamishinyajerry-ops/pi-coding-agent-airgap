# Pi Coding Agent 0.78.0 - 内网气隙部署包

> **目标**: Windows + New API 网关 + GLM-5.1-AWQ-4bit 4-bit 量化模型
> **编制**: 2026-06-04 | **适用**: 完全气隙内网环境 (无任何外网通道)
> **前身**: [claude-code-airgap](https://github.com/kogamishinyajerry-ops/claude-code-airgap) (已废弃)

---

## 为什么选 Pi 而不是 Claude Code

本仓库是从 [claude-code-airgap](https://github.com/kogamishinyajerry-ops/claude-code-airgap) 整体切换而来。切换理由 (基于 Pi 0.78.0 实测)：

| 维度 | Claude Code (旧) | Pi Coding Agent (新) |
|------|------------------|---------------------|
| **安装包体积** | 239 MB (单 EXE) | **~30 MB** (npm 全局包) |
| **仓库 git 体积** | ~330 MB (含 2 个 .exe) | **< 50 KB** |
| **系统级依赖** | Git 2.51.2 + VC++ 2015-2022 | **无** (只需 Node ≥22.19) |
| **跨平台** | 单一 win32-x64 | **8 个平台** (win/mac/linux × x64/arm64) |
| **协议层** | 强绑 Anthropic | **15+ provider + 自定义 baseUrl** |
| **离线开关** | 6 个 DISABLE_* 拼凑 | **PI_OFFLINE=1 一行搞定** |
| **MCP** | ✅ 内置 | ❌ 默认无 (可扩展补) |
| **升级方式** | 手动替换 239MB EXE | `npm install -g @xxx/pi-coding-agent@x.y.z` |

**核心收益**: 体积 -80%, 依赖 -90%, 跨平台白送, 配置大幅简化。

**MCP 工作流**: Pi 默认无 MCP, 可通过 `~/.pi/agent/extensions/` 下的 TypeScript 扩展补齐 (本仓库未预置, 后续按需添加)。

---

## 仓库结构

本仓库**只包含脚本/配置/文档, 无任何二进制** —— Pi 通过 `npm install -g` 安装, 安装包本身在 npm registry, 不需要"手动下载 .exe 再放进来"。

```
pi-coding-agent-airgap/
├── README.md                      # 本文件
├── .env.template                  # 环境变量模板 (→ 复制为 .env)
├── .gitignore
├── settings.json                  # Pi 全局设置 (默认 model / defaultMode)
├── AGENTS.md                      # 项目级 context 引导 (Pi 启动时自动加载)
├── models.json.example            # 自定义 provider 配置示例
├── manifest.json                  # Pi 0.78.0 元信息 (16 个纯 JS 依赖)
├── setup.bat                      # 一键安装 (装 Node + 装 pi + 校验)
├── run.bat                        # 启动器 (含 PI_OFFLINE=1 硬编码兜底)
├── 启动.ps1                       # PowerShell 入口 (Win10+PS5.1 编码安全)
├── install_settings.bat           # 推送 settings.json + AGENTS.md
├── install_deps.bat               # 单独装 Node + pi
├── verify_airgap.bat              # 气隙验证 (6 步)
├── uninstall.bat                  # 卸载脚本
├── 校验.bat                       # 仓库文件 SHA256 校验
└── 精修说明-2026-06-04.md         # 本次切换的完整记录
```

---

## 部署步骤 (在内网 Windows 机器上执行)

### 前置: 在 New API 控制台准备

1. 登录 New API 后台 (`http://<newapi-host>:<port>`)
2. **渠道管理** → 新建 GLM-5.1 渠道:
   - 类型: 选 `OpenAI` 或自建 `自定义` 指向本地 GLM-5.1 服务
   - 模型名: `GLM-5.1-AWQ-4bit` (必须与此完全一致)
3. **令牌管理** → 新建 API Key, 绑定上面的渠道
4. 测试联通 (在能访问 New API 的机器上):
   ```bash
   curl -X POST http://<newapi-host>:<port>/v1/messages \
     -H "x-api-key: <your-key>" \
     -H "anthropic-version: 2023-06-01" \
     -H "Content-Type: application/json" \
     -d '{"model":"GLM-5.1-AWQ-4bit","max_tokens":32,"messages":[{"role":"user","content":"hi"}]}'
   ```
   返回非 5xx 即为就绪。

### 1. 装 Node.js (一次性)

Pi 0.78.0 要求 **Node ≥22.19**。

```cmd
REM 方式 A: 官网下载 LTS 安装
REM       https://nodejs.org/ (LTS = 22.x)
REM
REM 方式 B: nvm
nvm install 22
nvm use 22

node --version    REM 期望 v22.19.0 或更高
npm --version
```

**路径不能有中文或空格**, 推荐 Node 装到 `C:\Program Files\nodejs\` (默认)。

### 2. 拉仓库 + 准备 .env

```cmd
git clone https://github.com/kogamishinyajerry-ops/pi-coding-agent-airgap.git
cd pi-coding-agent-airgap

copy .env.template .env
notepad .env
```

填入实际值 (`.env.template` 里的 3 个 `PI_*=1` 已默认开启, 无需改):

```ini
ANTHROPIC_BASE_URL=http://10.x.x.x:3000
ANTHROPIC_API_KEY=sk-xxxxxxxxxxxxxx
ANTHROPIC_MODEL=GLM-5.1-AWQ-4bit
```

### 3. (可选) 自定义 provider 配置

如果 New API 的协议/路径与默认 Anthropic 不一致 (例如走 OpenAI 协议 `/v1/chat/completions`):

```cmd
REM 把示例拷成实际配置
copy models.json.example %USERPROFILE%\.pi\agent\models.json
notepad %USERPROFILE%\.pi\agent\models.json
REM 改 baseUrl / apiKey / models 后保存
```

### 4. 一键部署

```cmd
setup.bat
```

这会:
- 探测 Node 版本 (≥22.19)
- 探测 npm 是否在 PATH
- 全局装 `pi` (如果没装)
- 加载 `.env` 变量
- 探测 New API 可达性 (内网)
- **验证外网已隔离** (尝试访问 registry.npmjs.org, 应失败)
- (可选) 推送 settings.json + AGENTS.md 到 `%USERPROFILE%\.pi\agent\`

### 5. 启动

**方式 A: 命令行 (cmd / PowerShell / Git Bash 都行)**

```cmd
run.bat
```

**方式 B: PowerShell 入口 (Win10 内网环境首选, 解决中文乱码)**

```powershell
Set-ExecutionPolicy -Scope Process Bypass; .\启动.ps1
# 或从 cmd:
powershell -ExecutionPolicy Bypass -File ".\启动.ps1"
```

传参同样支持:

```powershell
powershell -ExecutionPolicy Bypass -File ".\启动.ps1" --help
powershell -ExecutionPolicy Bypass -File ".\启动.ps1" "重构 utils.py"
```

> **为什么用 `启动.ps1` 而非直接 `.\run.bat`**: PowerShell 默认是 GBK 控制台, `run.bat` 里的中文 banner 会在 PS 终端乱码。`启动.ps1` 顶部先 `chcp 65001` + 设 `[Console]::OutputEncoding = UTF8`, 再调 cmd 解释 run.bat。

### 6. 验证气隙隔离 (推荐跑一遍)

```cmd
verify_airgap.bat
```

该脚本会检查 6 项:
1. Node.js (≥22.19)
2. npm
3. pi CLI (在 PATH)
4. 项目配置 (AGENTS.md / settings.json)
5. .env 配置完整性
6. **外网隔离** (HEAD 请求 registry.npmjs.org 应失败)

---

## 工作原理

```
[Pi Coding Agent (Node 进程)]
       │  Anthropic 协议
       │  POST /v1/messages
       ▼
[New API 网关]
       │  内部转换为 OpenAI 协议
       │  POST /v1/chat/completions
       ▼
[GLM-5.1-AWQ-4bit (vLLM / TGI / llama.cpp)]
```

### 环境变量

| 变量 | 作用 | 必填 |
|------|------|------|
| `ANTHROPIC_BASE_URL` | Pi 要打的地址, 指向 New API | ✅ |
| `ANTHROPIC_API_KEY` | New API 的 API Key (Pi 发 `x-api-key` 头) | ✅ |
| `ANTHROPIC_MODEL` | 透传给上游的模型名, 必须与 New API 渠道名一致 | ✅ |
| `PI_OFFLINE=1` | **关闭所有启动网络** (气隙必需) | ✅ |
| `PI_SKIP_VERSION_CHECK=1` | 跳过 pi.dev 版本检查 | ✅ |
| `PI_TELEMETRY=0` | 关闭安装遥测和 provider 归因头 | ✅ |

`run.bat` 强制硬编码这 3 个 `PI_*=1/0`, 即使 `.env` 漏配也不会触网 —— 这就是 Pi 原生设计的优势 (Claude Code 需要 6 个 DISABLE_* 拼凑)。

---

## Pi 扩展 / 技能 (按需添加)

Pi 0.78.0 提供三类扩展能力, 全部在 `%USERPROFILE%\.pi\agent\` 下:

| 类型 | 位置 | 用途 |
|------|------|------|
| Extensions | `extensions/*.ts` | TypeScript 模块, 注册自定义工具/命令/provider/UI |
| Skills | `skills/*/SKILL.md` | 按需能力包, 遵循 Agent Skills 标准 |
| Prompts | `prompts/*.md` | Markdown 提示模板, 通过 `/name` 触发 |

### MCP 桥接示例 (TypeScript 扩展)

如果之前用 Claude Code 的 MCP server (接 GitHub / 数据库等), 需要写 Pi 扩展:

```typescript
// %USERPROFILE%\.pi\agent\extensions\my-mcp.ts
import { Client } from "@modelcontextprotocol/sdk/client/index.js";

export default async function (pi) {
  const client = new Client({ name: "my-mcp", version: "1.0.0" }, { capabilities: {} });
  await client.connect(/* stdio or sse transport */);

  const tools = await client.listTools();
  for (const tool of tools.tools) {
    pi.registerTool({
      name: `mcp_${tool.name}`,
      description: tool.description,
      parameters: tool.inputSchema,
      execute: async (args) => {
        const result = await client.callTool({ name: tool.name, arguments: args });
        return result;
      },
    });
  }
}
```

**当前仓库未预置 MCP 扩展** —— 等用户告诉我具体要接哪些 server 再补。

---

## 故障排查

| 现象 | 原因 | 解决 |
|------|------|------|
| `pi: command not found` | npm 全局 bin 不在 PATH | 重开终端 / 检查 `npm config get prefix` |
| `npm install` 失败 | 内网无 npm 镜像 | 在 `.npmrc` 配内网 Nexus / Verdaccio 镜像 |
| `Node 版本太低` | 系统 Node < 22.19 | `nvm install 22 && nvm use 22` |
| `401 Unauthorized` | API Key 错 / New API 渠道不绑该模型 | 在 New API 控制台核对 Key 和渠道 |
| `404 model not found` | `ANTHROPIC_MODEL` 与 New API 渠道名不一致 | 严格大小写匹配 |
| `connection refused` | New API 不通 | `telnet <newapi-host> <port>` |
| PowerShell 跑 run.bat 中文乱码 | 控制台默认 GBK 编码 | 改用 `启动.ps1` (本仓库自带) |
| PowerShell 拦 启动.ps1 不让跑 | 默认 Restricted 执行策略 | 用 `Set-ExecutionPolicy -Scope Process Bypass` 或 `powershell -ExecutionPolicy Bypass -File ".\启动.ps1"` |
| `pi` 启动时弹版本更新提示 | `PI_SKIP_VERSION_CHECK=1` 没设 | run.bat 已硬编码, 检查 .env |

---

## 升级方法

```bash
# 联网机器打包
npm pack @earendil-works/pi-coding-agent@latest
# 拷 pi-coding-agent-<x.y.z>.tgz 到内网
# 在每台内网机器:
npm install -g --ignore-scripts ./pi-coding-agent-<x.y.z>.tgz
```

更简单 (如果内网有 npm 镜像): `npm install -g @earendil-works/pi-coding-agent@<x.y.z>`。

---

## License

MIT
