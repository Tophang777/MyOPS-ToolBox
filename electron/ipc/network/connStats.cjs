/* ============================================================
 * network/connStats.cjs — 网络连接统计
 *
 * 当前所有 TCP 连接按「状态」聚合 + 按「进程」聚合。
 * 排查连接数打满（TIME_WAIT 堆积）、疑似挖矿/外联异常很有用。
 * 用 PowerShell Get-NetTCPConnection + Get-Process，一次性采集。
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PS_CONN_STATS = loadPsScript('connStats.ps1')

ipcMain.handle('conn-stats', async () => {
  if (process.platform !== 'win32') return { ok: false, error: '网络连接统计仅支持 Windows 环境' }
  return runPsScript(PS_CONN_STATS, 20000)
})
