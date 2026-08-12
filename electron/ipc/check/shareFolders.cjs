/* ============================================================
 * ipc/check/shareFolders.cjs — 检查工具：共享文件夹检查卡片
 * 列出本机所有共享文件夹（Win32_Share，全版本 Windows 通用）：
 *   名称 / 路径 / 描述 / 类型 / 是否管理共享（C$、ADMIN$、IPC$ 等隐藏共享）
 * 权限列表用 Get-SmbShareAccess 补充（无模块/无权限时自动跳过）。
 * 返回：{ total, shares: [{ name, path, description, typeText, adminShare, access }] }
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PS_SHARE_FOLDERS = loadPsScript('shareFolders.ps1')

ipcMain.handle('share-folders', async () => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '共享文件夹检查仅支持 Windows 环境' }
  }
  return runPsScript(PS_SHARE_FOLDERS, 20000)
})
