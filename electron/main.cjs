/* ============================================================
 * main.cjs — 运维工具箱主进程入口
 *
 * 架构（2026-08 重构）：主进程按右侧模块拆分到 electron/ipc/ 目录，
 * 各功能卡片独立成文件，由本文件统一 require 加载（模块加载时即完成 IPC 注册）：
 *
 *   electron/ipc/
 *   ├── common.js                  # 公共工具 + 注册中心 + 共享 handler
 *   ├── launchers.js               # 直启型工具统一注册（表驱动：exe/ps1）
 *   ├── window/toolWindow.js       # 功能工具独立窗口（open-tool-window）
 *   ├── network/                   # 网络工具
 *   │   ├── connectivity.js        #   连通性测试（ping / 持续 ping / tracert）
 *   │   ├── portRoute.js           #   端口占用查询 + 路由表查询
 *   │   ├── lanScan.js             #   内网设备扫描
 *   ├── command/
 *   │   └── query.js               # 命令查询（8 种设备 AI 查询）
 *   ├── domain/
 *   │   └── userInfo.js            #   域用户信息查询
 *   ├── home/
 *   │   └── systemInfo.js          # 主页：系统信息查询
 *   ├── check/
 *   │   ├── activation.js          #   系统激活状态
 *   │   ├── healthCheck.js         #   一键健康体检
 *   │   ├── eventLog.js            #   事件日志错误检查
 *   │   ├── deviceIssues.js        #   设备管理器问题检查
 *   │   └── shareFolders.js        #   共享文件夹检查
 *   ├── calculator/
 *   │   ├── passwordMd5.js         #   密码生成器（MD5）
 *   │   └── fileChecksum.js        #   文件校验器（MD5/SHA1/SHA256）
 *   └── scripts/                   # 独立 PowerShell 脚本（*.ps1，由 loadPsScript 读取）
 *
 * 所有 IPC channel 名称保持不变，preload.cjs 与前端组件无需改动。
 * 新增功能卡片：在对应模块目录建一个文件登记/注册，再在本文件加一行 require 即可。
 * ============================================================ */
const { app, BrowserWindow, Menu } = require('electron')
const path = require('path')

// 极简日志：必须最先初始化（包装 ipcMain.handle，自动记录所有 IPC 通道调用）
require('./ipc/logger.cjs').init()

// ① 公共基础设施（注册中心 + 共享 handler：
//    run-network-tool / stop-network-tool / open-domain-script / open-external-tool）
require('./ipc/common.cjs')

// ② 按右侧模块分组加载功能卡片（加载即注册）
// 直启型工具统一注册（exe/ps1 表驱动）
require('./ipc/launchers.cjs')
// 功能工具独立窗口（点击非直启卡片时打开原生窗口）
require('./ipc/window/toolWindow.cjs')
// 网络工具
require('./ipc/network/connectivity.cjs')
require('./ipc/network/portRoute.cjs')
require('./ipc/network/lanScan.cjs')
require('./ipc/network/portProbe.cjs')
require('./ipc/network/dnsQuery.cjs')
require('./ipc/network/httpCheck.cjs')
require('./ipc/network/connStats.cjs')
require('./ipc/network/hostsManager.cjs')
require('./ipc/network/publicIp.cjs')
require('./ipc/network/rdpConnect.cjs')
require('./ipc/network/batchPing.cjs')
// 命令查询
require('./ipc/command/query.cjs')
// 域控工具
require('./ipc/domain/userInfo.cjs')
// 主页
require('./ipc/home/systemInfo.cjs')
// 检查工具
require('./ipc/check/activation.cjs')
require('./ipc/check/healthCheck.cjs')
require('./ipc/check/eventLog.cjs')
require('./ipc/check/deviceIssues.cjs')
require('./ipc/check/shareFolders.cjs')
// 计算工具
require('./ipc/calculator/passwordMd5.cjs')
require('./ipc/calculator/fileChecksum.cjs')

/* ================= 窗口 ================= */

function createWindow() {
  const win = new BrowserWindow({
    width: 1280,
    height: 800,
    minWidth: 1024,
    minHeight: 700,
    title: '运维工具箱',
    webPreferences: {
      preload: path.join(__dirname, 'preload.cjs'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: false
    }
  })

  if (process.env.VITE_DEV_SERVER_URL) {
    win.loadURL(process.env.VITE_DEV_SERVER_URL)
    win.webContents.openDevTools()
  } else {
    win.loadFile(path.join(__dirname, '../dist/index.html'))
  }

  // F12 打开/关闭开发者工具（打包后的 exe 也生效）
  win.webContents.on('before-input-event', (event, input) => {
    if (input.type === 'keyDown' && input.key === 'F12') {
      event.preventDefault()
      win.webContents.toggleDevTools()
    }
  })
}

app.whenReady().then(() => {
  // 移除默认菜单栏（File/Edit/View/Window 等），界面更干净
  Menu.setApplicationMenu(null)
  createWindow()
  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow()
  })
})

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit()
})
