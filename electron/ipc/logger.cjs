/* ============================================================
 * ipc/logger.cjs — 主进程极简日志
 *
 * 用途：
 *   - 自动记录所有 IPC 调用（channel + 耗时 + 成功/失败），排障不用再猜
 *   - 手动记录关键业务事件（脚本启动 / 外部工具打开等）
 *
 * 使用：
 *   main.cjs 顶部：require('./ipc/logger.cjs').init()   ← 必须在 require 各 IPC 模块之前
 *   任意模块：const { log, error } = require('../common.cjs') 之外的独立引用
 *             const logger = require('../logger.cjs')
 *
 * 输出：console + <userData>/logs/ipc.log（超过 1MB 自动轮转为 ipc.log.old）
 * ============================================================ */
const { app, ipcMain } = require('electron')
const fs = require('fs')
const path = require('path')

const MAX_LOG_SIZE = 1024 * 1024 // 1MB

let logFile = ''

function now() {
  const d = new Date()
  const p = (n) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ` +
    `${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())}.${String(d.getMilliseconds()).padStart(3, '0')}`
}

function ensureFile() {
  if (logFile) return
  try {
    const logDir = path.join(app.getPath('userData'), 'logs')
    fs.mkdirSync(logDir, { recursive: true })
    logFile = path.join(logDir, 'ipc.log')
  } catch {
    logFile = '' // 拿不到 userData 就只打 console
  }
}

function rotateIfNeeded() {
  try {
    const st = fs.statSync(logFile)
    if (st.size > MAX_LOG_SIZE) fs.renameSync(logFile, logFile + '.old')
  } catch { /* 文件不存在或不可写，忽略 */ }
}

function write(line) {
  ensureFile()
  if (!logFile) return
  try {
    rotateIfNeeded()
    fs.appendFileSync(logFile, line + '\n', 'utf8')
  } catch { /* 写失败只影响日志，不影响业务 */ }
}

/** 手动记录一行普通日志 */
function log(channel, detail) {
  const line = `[${now()}] [INFO ] [${channel}] ${detail}`
  console.log(line)
  write(line)
}

/** 手动记录一行错误日志 */
function error(channel, err) {
  const msg = err && err.message ? err.message : String(err)
  const line = `[${now()}] [ERROR] [${channel}] ${msg}`
  console.error(line)
  write(line)
}

/**
 * 初始化：包装 ipcMain.handle，所有 IPC 通道自动记录（channel + ok/fail + 耗时）。
 * ⚠️ 必须在 require 各 IPC 模块之前调用，否则先注册的 handler 不会被包装。
 */
function init() {
  const origHandle = ipcMain.handle.bind(ipcMain)
  ipcMain.handle = (channel, fn) => {
    return origHandle(channel, async (event, ...args) => {
      const t0 = Date.now()
      try {
        const result = await fn(event, ...args)
        const ms = Date.now() - t0
        const status = result && result.ok === false ? 'fail' : 'ok'
        log(channel, `${status} ${ms}ms`)
        return result
      } catch (e) {
        error(channel, e)
        throw e
      }
    })
  }
  log('logger', 'IPC 日志已启用（所有通道自动记录）')
}

module.exports = { init, log, error }
