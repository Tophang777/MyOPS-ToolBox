/* ============================================================
 * ipc/domain/userInfo.cjs — 域控工具：域用户信息查询卡片
 * 输入域用户名，查询账号状态 / 所属组 / 密码信息：
 *   优先 Get-ADUser（AD 模块可用时，返回结构化字段 + 所属组列表）；
 *   模块不可用或查询失败时，回退 net user <name> /domain 原始文本。
 * 返回 mode='ad'：{ user: {...}, groups: [...] }
 *       mode='net'：{ raw: '...' }（附带 adError 说明回退原因）
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

// 脚本模板：占位符 __USERNAME__ 由下方 buildUserInfoScript 安全替换
// （username 已校验仅 [a-zA-Z0-9._-]，替换不会引入注入）
const PS_USER_INFO = loadPsScript('userInfo.ps1')

/** 构建域用户查询的 PowerShell 脚本 */
function buildUserInfoScript(username) {
  return PS_USER_INFO.replace('__USERNAME__', username)
}

ipcMain.handle('domain-user-info', async (event, { username }) => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '域用户信息查询仅支持 Windows 环境' }
  }
  const name = String(username || '').trim()
  if (!name) return { ok: false, error: '请输入要查询的域用户名' }
  if (!/^[a-zA-Z0-9._-]+$/.test(name)) {
    return { ok: false, error: '用户名格式非法（仅允许字母/数字/._-）' }
  }
  return runPsScript(buildUserInfoScript(name), 25000)
})
