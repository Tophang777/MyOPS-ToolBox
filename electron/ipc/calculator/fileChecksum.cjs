/* ============================================================
 * ipc/calculator/fileChecksum.js — 计算工具：文件校验器卡片
 * 功能：主进程弹文件选择框 → 流式计算 MD5 / SHA1 / SHA256（大文件不占内存）
 *       → 返回文件名/大小/哈希
 * 渲染进程不接触任意路径，只拿结果，安全
 * ============================================================ */
const { ipcMain, BrowserWindow, dialog } = require('electron')
const path = require('path')
const fs = require('fs')
const crypto = require('crypto')

ipcMain.handle('file-checksum', async (event, { algorithm }) => {
  const algo = String(algorithm || 'sha256').toLowerCase()
  if (!['md5', 'sha1', 'sha256'].includes(algo)) return { ok: false, error: `不支持的算法: ${algo}` }

  const win = BrowserWindow.fromWebContents(event.sender)
  const res = await dialog.showOpenDialog(win, {
    title: '选择要校验的文件',
    properties: ['openFile'],
    filters: [{ name: '所有文件', extensions: ['*'] }]
  })
  if (res.canceled || !res.filePaths.length) return { ok: false, canceled: true }

  const filePath = res.filePaths[0]
  try {
    const stat = await fs.promises.stat(filePath)
    const hash = crypto.createHash(algo)
    await new Promise((resolve, reject) => {
      const stream = fs.createReadStream(filePath)
      stream.on('data', (chunk) => hash.update(chunk))
      stream.on('end', resolve)
      stream.on('error', reject)
    })
    return {
      ok: true,
      filePath,
      fileName: path.basename(filePath),
      algorithm: algo,
      hash: hash.digest('hex'),
      sizeBytes: stat.size
    }
  } catch (e) {
    return { ok: false, error: `校验失败: ${e.message}` }
  }
})
