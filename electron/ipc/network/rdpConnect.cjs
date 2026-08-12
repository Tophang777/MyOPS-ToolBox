/* ============================================================
 * network/rdpConnect.cjs — Windows 远程桌面连接器
 *
 * 封装 mstsc：输入 IP + 用户名（可选）一键连接。
 * 生成临时 .rdp 文件（支持自定义端口、全屏、分辨率），
 * 再调用 mstsc 打开，等价于手动配置远程桌面连接。
 * ============================================================ */
const { ipcMain } = require('electron')
const fs = require('fs')
const os = require('os')
const path = require('path')
const { spawn } = require('child_process')

/** 校验主机：IP 或域名 */
function sanitizeHost(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入 IP 地址或域名')
  if (!/^[a-zA-Z0-9._:-]+$/.test(s)) throw new Error('目标格式非法（仅允许 IP/域名）')
  return s
}

function sanitizePort(input) {
  const s = String(input || '').trim()
  if (!s) return 3389
  if (!/^\d+$/.test(s)) throw new Error('端口格式非法（仅允许数字）')
  const n = Number(s)
  if (n < 1 || n > 65535) throw new Error('端口范围应为 1-65535')
  return n
}

ipcMain.handle('rdp-connect', (event, { host, username, port, fullscreen }) => {
  return new Promise((resolve) => {
    try {
      if (process.platform !== 'win32') throw new Error('远程桌面连接仅支持 Windows 环境')
      const h = sanitizeHost(host)
      const p = sanitizePort(port)
      const user = String(username || '').trim()

      // 生成 .rdp 临时文件
      const lines = []
      lines.push(`full address:s:${h}:${p}`)
      lines.push(`prompt for credentials:i:1`)
      if (user) lines.push(`username:s:${user}`)
      lines.push(`screen mode id:i:${fullscreen ? 2 : 1}`)
      if (!fullscreen) {
        lines.push('desktopwidth:i:1280')
        lines.push('desktopheight:i:800')
      }
      lines.push('audiomode:i:0')
      lines.push('redirectclipboard:i:1')
      lines.push('autoreconnection enabled:i:1')

      const rdpFile = path.join(os.tmpdir(), `ops-rdp-${Date.now()}.rdp`)
      fs.writeFileSync(rdpFile, lines.join('\r\n') + '\r\n', 'utf8')

      // mstsc 打开（不等待，窗口由 mstsc 管理）
      const child = spawn('mstsc.exe', [rdpFile], { windowsHide: false })
      child.on('error', (err) => {
        resolve({ ok: false, error: `启动 mstsc 失败: ${err.message}` })
      })
      child.on('spawn', () => {
        resolve({ ok: true, data: { rdpFile } })
      })
    } catch (e) {
      resolve({ ok: false, error: e.message })
    }
  })
})
