/* ============================================================
 * ipc/check/eventLog.cjs — 检查工具：事件日志错误检查卡片
 * 拉取最近 24 小时 System + Application 日志中的错误/严重事件，
 * 返回：时间 / 日志 / 级别 / 来源 / EventID / 描述（截断 200 字）
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PS_EVENT_LOG = loadPsScript('eventLog.ps1')

ipcMain.handle('event-log-check', async () => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '事件日志检查仅支持 Windows 环境' }
  }
  return runPsScript(PS_EVENT_LOG, 20000)
})
