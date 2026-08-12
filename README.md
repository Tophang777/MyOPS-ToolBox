# 🛠 运维工具箱

一款面向**桌面运维工程师**的 Windows 工具箱：网络排障、AI 命令查询、常用计算、域控管理、系统检查一站式搞定。

基于 **Electron + Vite + Vue 3** 构建，功能以卡片形式按分组组织，点击卡片弹出**独立原生窗口**，可拖动、可脱离主界面、支持多开。

> 当前版本：v1.0.0（版本号统一维护在 `src/constants.js`）

---

## ✨ 功能总览

左侧导航：**🏠 主页**（系统信息一览）+ 5 大功能分组，共 **41 张功能卡片**。

### 🏠 主页（启动默认显示）

一键采集并展示本机系统信息：

| 模块 | 内容 |
|---|---|
| 系统信息 | 系统名称 / 市场版本号（25H2）/ Build / 架构 / 主机名 / 机器序列号 |
| CPU | 型号 / 物理核心 / 逻辑线程 |
| 内存 | 总容量 / 已使用 / 可用（含使用率进度条） |
| GPU | 显卡型号 / 显存 / 驱动版本 / 驱动日期（多显卡逐块列出） |
| 网卡状态 | 网卡名 / 连接状态 / IP / 网关 / DNS / MAC / 连接速度（已连接的排前面） |
| 磁盘 | 各分区容量 / 可用空间（含使用率进度条） |

> 采集采用 **4 进程并行 PowerShell**（系统 / CPU / 磁盘+GPU / 网卡），约 2-4 秒出结果；每个模块独立容错，单块失败不影响其他。

### 🌐 网络工具（13 张）

| 卡片 | 说明 |
|---|---|
| 连通性测试 | Ping / 持续 Ping / Tracert，运行中可一键停止 |
| 批量 Ping 列表 | 多目标（每行一个）并发探测，延迟/丢包率表格化 |
| 端口占用查询 | 查询本机端口占用（全部 / 指定端口） |
| 路由表查询 | 查看本机当前路由表 |
| 内网设备扫描 | 自动定位网段，并行 Ping + ARP 补充，3-8 秒出设备清单 |
| 端口通断测试 | TCP 探测远程端口（支持一次多个），测防火墙放行 |
| DNS 解析查询 | A/AAAA/CNAME/MX/NS/TXT，可指定 DNS 服务器 |
| HTTP 站点检测 | 状态码 / 耗时 / 重定向链 / Server 头 |
| 网络连接统计 | TCP 连接按状态 / 进程聚合（中英双语状态） |
| hosts 管理 | 查看/编辑，保存前自动备份、可恢复 |
| 公网 IP 查询 | 出口 IP + 归属地（中文显示） |
| 远程桌面连接器 | 生成 .rdp 一键 mstsc 连接 |
| Linux 文件传输 | 直启 WinSCP |

### 💻 命令查询（8 张）

基于 **DeepSeek AI** 的自然语言命令生成，覆盖 8 种环境：

- Linux / Windows
- 华为交换机 / 华为路由器（VRP）
- 思科交换机 / 思科路由器（IOS）
- 锐捷交换机 / 锐捷路由器（RGOS）

API Key 自动读取 `tools/deepseek_api_key.token`，无需手动输入。
自行创建在该路径创建deepseek_api_key.token，并将deepseek的API放到该路径中。

### 🧮 计算工具（10 张）

| 卡片 | 说明 |
|---|---|
| IP 计算器 | 基础计算 / 子网划分 / VLAN 规划 |
| 密码生成器 | 随机密码（强度评级）+ MD5 密码 |
| 时间戳计算器 | 时间 ↔ 时间戳互转，一键当前时间 |
| 进制转换器 | 2/8/10/16 进制大数互转 + MAC 地址格式化 |
| 单位换算器 | 存储 / 带宽 / 时间换算 + 下载时间估算 |
| 编解码工具 | Base64 / URL / Hex 编解码 |
| RAID 容量计算器 | RAID 0/1/5/6/10 容量规划与容错 |
| 路由汇总计算器 | 多网段最优汇总路由 |
| 故障时长计算器 | 故障时长统计 + 报告生成 |
| 文件校验器 | MD5 / SHA1 / SHA256（弹窗选文件 + 官方哈希比对） |

### 🏢 域控工具（3 张）

| 卡片 | 说明 |
|---|---|
| 创建域账号 | 直启本地 ADUserAdd.ps1 |
| 账号管理 | 直启本地 AD.ps1 |
| 域用户信息查询 | 账号状态 / 所属组 / 密码信息（AD 不可用时自动回退 net user） |

### 🔍 检查工具（7 张）

| 卡片 | 说明 |
|---|---|
| 一键健康体检 | 7 项关键状态汇总评级（CPU/内存/磁盘/服务/日志/激活/开机时间） |
| 事件日志错误检查 | 最近 24h 错误/严重事件 |
| 设备管理器问题检查 | 黄色感叹号设备 + 28 个问题码中文映射 |
| 系统激活状态 | 激活状态 / 密钥后 5 位 / 宽限期 |
| 共享文件夹检查 | 本机共享列表与权限，管理共享自动识别 |
| 蓝屏文件检查 | 直启 BlueScreenView |
| 硬盘检测 | 直启 HD Tune Pro |

---

## 🛠 技术栈

| 层 | 技术 |
|---|---|
| 框架 | Electron + Vite + Vue 3（`<script setup>`） |
| 后端 | Node.js（CommonJS / `.cjs`），IPC 按模块拆分 |
| PowerShell | 采集/检查类功能走 `-EncodedCommand`（UTF-16LE Base64），脚本独立为 `.ps1` 文件 |
| AI | DeepSeek API（`deepseek-chat`，温度 0.2，20s 超时） |
| 安全 | contextIsolation + 白名单校验 + spawn 数组传参 + 进程树杀除 |

---

## 📁 目录结构

```
运维工具箱/
├── electron/
│   ├── main.cjs                 # 主进程入口（窗口 / 生命周期 / 统一加载）
│   ├── preload.cjs              # contextBridge 桥接（27 个 API）
│   └── ipc/
│       ├── common.cjs           # 公共工具 + 注册中心 + 共享 handler
│       ├── launchers.cjs        # 直启型工具统一注册（exe/ps1 表驱动）
│       ├── logger.cjs           # IPC 日志（console + userData/logs/ipc.log）
│       ├── window/toolWindow.cjs  # 功能工具独立窗口
│       ├── network/             # 网络工具（12 个模块）
│       ├── command/             # AI 命令查询
│       ├── domain/              # 域控工具
│       ├── home/                # 主页系统信息
│       ├── check/               # 检查工具（5 个模块）
│       ├── calculator/          # 计算工具（2 个主进程模块）
│       └── scripts/             # 独立 PowerShell 脚本（13 个 .ps1）
├── src/
│   ├── App.vue                  # 界面框架（布局 / 视图 / 搜索 / 窗口调度）
│   ├── modules.js               # 模块注册中心（卡片元数据 + 组件引用）
│   ├── api/index.js             # IPC 薄封装（前端唯一出口）
│   ├── constants.js             # 版本号统一管理
│   ├── composables/             # useAsyncState / useCopy / useLaunchers
│   ├── styles/common.css        # 共享控件样式（24 个通用类）
│   └── components/              # 按模块分组的 Vue 组件
│       ├── common/ home/ network/ command/ calculator/ domain/ check/
├── tools/                       # 外部资源（脚本 / exe / token）
│   ├── deepseek_api_key.token
│   ├── ADUserAdd/               # ADUserAdd.ps1、AD.ps1
│   ├── BlueScreenview/          # BlueScreenView.exe
│   ├── WinSCP/                  # WinSCP.exe
│   └── HDTunePro2.exe
└── docs/UI_DESIGN_SPEC.md       # UI 设计规范（回滚基准）
```

---

## 🚀 快速开始

### 环境要求

- Node.js ≥ 18
- Windows 10/11（大部分功能依赖 PowerShell 5.1+ 与系统命令）

### 安装与开发

```bash
# 1. 安装依赖
npm install

# 2. 准备 tools/ 目录（见下方「环境准备」）

# 3. 启动开发模式（自动打开 DevTools）
npm run electron:dev
```

### 环境准备

确保项目根目录的 `tools/` 下有：

```
tools/
├── deepseek_api_key.token     # DeepSeek API Key（命令查询功能必需）
├── ADUserAdd/
│   ├── ADUserAdd.ps1          # 创建域账号脚本（域控功能）
│   └── AD.ps1                 # 账号管理脚本
├── BlueScreenview/BlueScreenView.exe
├── WinSCP/WinSCP.exe
└── HDTunePro2.exe
```

> 缺少某个外部程序时，对应卡片点击会提示错误，其余功能不受影响。

---

## 🪟 使用说明

- **主页**：启动默认显示系统信息，右上角「🔄 刷新」重新采集
- **搜索**：工具视图顶部搜索框，按标题/描述/分组/ID 全局过滤卡片（主页/关于除外）
- **独立窗口**：点击功能卡片弹出独立原生窗口——可拖动、可脱离主界面、可多开；同一功能重复点击 = 聚焦已打开窗口
- **直启型卡片**：创建域账号 / 账号管理 / WinSCP / 蓝屏检查 / 硬盘检测——点击直接启动本地程序，反馈走顶部 toast
- **F12**：随时开关开发者工具（打包后也生效）
- **快捷键**：弹窗内 Esc 关闭

---

## 📦 打包（electron-builder）

```bash
npm install -D electron-builder
npm run dist
```

`package.json` 关键配置：

```json
{
  "build": {
    "files": ["dist/**/*", "electron/**/*"],
    "extraResources": [{ "from": "tools", "to": "tools" }],
    "win": { "target": [{ "target": "nsis", "arch": ["x64"] }] }
  }
}
```

- `vite.config.js` 需设置 `base: './'`（打包后 file:// 加载）
- 所有外部文件（脚本/exe/token）经 `extraResources` 复制到 `resources/tools/`，主进程 `resolveToolFile` 自动适配开发/打包两种模式
- 输出目录：`release/`（安装包 + `win-unpacked/` 免安装版）

---

## 🧱 架构说明

### 后端（Electron 主进程）

- **模块化拆分**：`main.cjs`（120 行）只负责窗口与统一加载，功能按「右侧模块 → 卡片」拆成独立 `.cjs` 文件，加载即注册 IPC
- **注册中心**：网络工具 / 外部工具 / 域控脚本走 `common.cjs` 的注册表，新增卡片只需「建文件 + 登记」
- **直启表驱动**：`launchers.cjs` 用一张表管理所有直启 exe/ps1，加直启工具 = 加一行
- **PowerShell 独立脚本**：所有 PS 脚本在 `ipc/scripts/`，JS 侧 `loadPsScript()` 读取，动态脚本用 `__占位符__` 安全替换，彻底告别转义地狱
- **极简日志**：`logger.cjs` 自动记录所有 IPC 调用（channel + ok/fail + 耗时），输出到 `userData/logs/ipc.log`（1MB 自动轮转）

### 前端（Vue 3）

- **注册中心**：`modules.js` 是卡片唯一权威源（元数据 + 组件 + 窗口尺寸），`App.vue` 用 `<component :is>` 动态渲染
- **API 薄封装**：`src/api/index.js` 统一收口 26 个 IPC 方法 + 2 个监听器，非 Electron 环境自动兜底
- **Composables**：`useAsyncState`（统一 loading/error/刷新时间）、`useCopy`（统一复制）、`useLaunchers`（直启分发 + toast）
- **版本统一**：`constants.js` 单点维护，App.vue / AboutView 共同引用

### 安全设计

- `contextIsolation: true`、`nodeIntegration: false`、无远程模块
- 所有用户输入过白名单校验（IP/域名正则、工具类型枚举、脚本 action 枚举）
- PowerShell 一律 `-EncodedCommand` 传参，外部程序 `spawn` 数组传参（无 shell 拼接）
- 超时进程树杀除（`killTree`），流式输出按发起窗口分发不串台

---

## 🧾 日志

| 项目 | 说明 |
|---|---|
| 路径 | `C:\Users\<用户名>\AppData\Roaming\<应用名>\logs\ipc.log` |
| 内容 | 每个 IPC 通道的 `[时间] [INFO/ERROR] [通道名] ok/fail 耗时ms` |
| 轮转 | 超 1MB 自动保存为 `ipc.log.old` |

---

## 📄 文档

- `docs/UI_DESIGN_SPEC.md` — UI 设计规范（当前 V1 蓝色主题的权威基准，重构/回滚对照用）

---

## 🔧 常见问题

**Q：命令查询提示找不到 API Key？**
确保 `tools/deepseek_api_key.token` 存在且内容为有效的 DeepSeek API Key（单行、无换行）。

**Q：主页系统信息采集失败？**
检查 PowerShell 是否可用（`powershell.exe -Command "Get-CimInstance Win32_OperatingSystem"`）；采集脚本本身带独立容错，单模块失败只影响对应卡片。

**Q：DNS 查询报「An object could not be cloned」？**
这是 Vue 响应式 Proxy 数组过 IPC 的经典坑——`queryDns` 的 types 参数在 preload 层已统一转普通数组兜底，若仍复现请确认本地 preload.cjs 为最新版。

**Q：内网扫描报 UInt32 转换错误？**
掩码计算已改用纯字符串转数字的防呆写法（无十六进制字面量、无位位移），任何 PowerShell 版本都不可能产生负数；若仍复现请确认 main.cjs / lanScan.ps1 为最新版。

---

## 📜 License

内部工具，仅限授权环境使用。
