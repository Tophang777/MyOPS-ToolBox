/* ============================================================
 * ipc/check/activation.js — 检查工具：系统激活状态卡片
 * 查询 SoftwareLicensingProduct（有产品密钥的授权条目，通常第一项是 Windows），
 * 返回：产品名称 / 激活状态（LicenseStatus）/ 密钥后 5 位 / 宽限期剩余天数 / 安装 ID
 * LicenseStatus 映射：0=未授权 1=已激活 2=OOB宽限期 3=OOT宽限期
 *                     4=非正版宽限期 5=通知模式 6=扩展宽限期
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PS_ACTIVATION = loadPsScript('activation.ps1')

ipcMain.handle('check-activation', async () => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '激活状态检查仅支持 Windows 环境' }
  }
  return runPsScript(PS_ACTIVATION, 20000)
})
