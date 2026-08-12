/* ============================================================
 * ipc/check/healthCheck.cjs — 检查工具：一键健康体检卡片
 * 采集系统关键状态并汇总评级：
 *   CPU / 内存 / 磁盘空间 / 系统服务 / 事件日志错误(24h) / 激活状态 / 开机时间
 * 返回：总体评级(ok/warn/bad) + 各项状态 + 明细（磁盘列表/异常服务/错误事件数）
 * 状态分级：ok(正常) / warn(警告) / bad(异常)
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PS_HEALTH_CHECK = loadPsScript('healthCheck.ps1')

ipcMain.handle('health-check', async () => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '健康体检仅支持 Windows 环境' }
  }
  return runPsScript(PS_HEALTH_CHECK, 30000)
})
