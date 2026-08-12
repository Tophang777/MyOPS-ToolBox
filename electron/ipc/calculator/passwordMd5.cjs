/* ============================================================
 * ipc/calculator/passwordMd5.js — 计算工具：密码生成器卡片（MD5）
 * 功能：输入明文 → 生成 32 位 MD5 哈希
 * 渲染进程无 Node 环境，MD5 计算统一走主进程 crypto（纯计算，无副作用）
 * ============================================================ */
const { ipcMain } = require('electron')
const crypto = require('crypto')

ipcMain.handle('md5-hash', (_e, { text }) => {
  const s = String(text ?? '')
  if (!s) return { ok: false, error: '请输入要加密的内容' }
  return { ok: true, md5: crypto.createHash('md5').update(s, 'utf8').digest('hex') }
})
