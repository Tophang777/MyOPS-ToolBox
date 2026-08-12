/* ============================================================
 * ipc/window/toolWindow.cjs — 功能工具独立窗口
 *
 * 点击功能卡片（非直启型）后，在主界面之外打开一个独立的
 * Electron 原生窗口加载对应功能组件：
 *   - 可自由拖动、缩放，完全脱离主界面（任务栏独立图标）
 *   - 支持同时打开多个功能窗口，互不干扰（流式输出按 sender 分发）
 *   - 同一功能重复点击 = 聚焦已打开的窗口，不重复创建
 *
 * 渲染原理：子窗口加载同一份 index.html，带 ?tool=<id> 参数；
 * App.vue 检测到该参数时进入「工具窗口模式」，只渲染对应组件。
 * ============================================================ */
const { app, ipcMain, BrowserWindow } = require('electron')
const path = require('path')

/**
 * 窗口尺寸：优先用渲染进程注册中心（modules.js）传来的 size 字段，
 * 未传或非法时回退默认值。尺寸只做范围校验，不维护本地白名单表——
 * 卡片尺寸的权威来源是前端 modules.js（改尺寸只动一处）。
 */
const DEFAULT_SIZE = { width: 960, height: 720 }
const MIN_SIZE = { width: 620, height: 480 }
const MAX_SIZE = { width: 2400, height: 1800 }

function sanitizeSize(size) {
  if (!size || typeof size !== 'object') return null
  const w = Number(size.width)
  const h = Number(size.height)
  if (!Number.isFinite(w) || !Number.isFinite(h)) return null
  if (w < MIN_SIZE.width || h < MIN_SIZE.height) return null
  if (w > MAX_SIZE.width || h > MAX_SIZE.height) return null
  return { width: Math.round(w), height: Math.round(h) }
}

/** 已打开的工具窗口表：id -> BrowserWindow */
const toolWindows = new Map()

ipcMain.handle('open-tool-window', (event, { id, title, size }) => {
  // 校验：id 只允许小写字母/数字/连字符，title 限制长度
  const toolId = String(id || '')
  if (!/^[a-z0-9-]+$/.test(toolId)) return { ok: false, error: '无效的工具标识' }
  const winTitle = String(title || '').trim().slice(0, 60) || '功能窗口'

  // 已打开：聚焦该窗口，不重复创建
  const existing = toolWindows.get(toolId)
  if (existing && !existing.isDestroyed()) {
    if (existing.isMinimized()) existing.restore()
    existing.focus()
    return { ok: true, focused: true }
  }

  // 尺寸：注册中心传入优先，非法/缺省回退默认
  const winSize = sanitizeSize(size) || DEFAULT_SIZE
  const win = new BrowserWindow({
    width: winSize.width,
    height: winSize.height,
    minWidth: MIN_SIZE.width,
    minHeight: MIN_SIZE.height,
    title: winTitle,
    autoHideMenuBar: true,
    // 不设 parent：完全脱离主界面，可独立拖动、独立最小化
    webPreferences: {
      preload: path.join(__dirname, '..', '..', 'preload.cjs'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: false
    }
  })

  toolWindows.set(toolId, win)
  win.on('closed', () => toolWindows.delete(toolId))

  // 固定窗口标题（页面 <title> 不会覆盖它）
  win.on('page-title-updated', (e) => e.preventDefault())

  // F12 开发者工具（和主窗口一致）
  win.webContents.on('before-input-event', (e, input) => {
    if (input.type === 'keyDown' && input.key === 'F12') {
      e.preventDefault()
      win.webContents.toggleDevTools()
    }
  })

  // 加载：开发模式用 dev server URL + ?tool=；打包模式 loadFile + query
  if (process.env.VITE_DEV_SERVER_URL) {
    const base = process.env.VITE_DEV_SERVER_URL.replace(/\/$/, '')
    win.loadURL(`${base}?tool=${toolId}`)
  } else {
    win.loadFile(path.join(__dirname, '..', '..', '..', 'dist', 'index.html'), {
      query: { tool: toolId }
    })
  }

  return { ok: true }
})

module.exports = {}
