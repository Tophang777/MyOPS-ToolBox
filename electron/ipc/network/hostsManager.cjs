/* ============================================================
 * network/hostsManager.cjs — hosts 文件管理
 *
 * 查看 / 编辑 Windows hosts 文件，改动前自动备份，支持一键恢复。
 * 写文件需要管理员权限：软件以管理员身份运行时才能保存成功，
 * 否则返回明确的权限提示。
 * ============================================================ */
const { ipcMain, dialog } = require('electron')
const fs = require('fs')
const path = require('path')
const os = require('os')

/** hosts 文件路径：Windows 系统目录 */
function hostsPath() {
  return path.join(process.env.WINDIR || 'C:\\Windows', 'System32', 'drivers', 'etc', 'hosts')
}

/** 备份目录：用户目录/.ops-toolbox/hosts-backup/ */
function backupDir() {
  return path.join(os.homedir(), '.ops-toolbox', 'hosts-backup')
}

function ensureBackupDir() {
  const dir = backupDir()
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true })
  return dir
}

/** 生成备份文件名：hosts.20260806-153000.bak */
function backupName() {
  const d = new Date()
  const pad = (n) => String(n).padStart(2, '0')
  return `hosts.${d.getFullYear()}${pad(d.getMonth() + 1)}${pad(d.getDate())}-${pad(d.getHours())}${pad(d.getMinutes())}${pad(d.getSeconds())}.bak`
}

function readHosts() {
  const p = hostsPath()
  if (!fs.existsSync(p)) throw new Error(`hosts 文件不存在: ${p}`)
  return { path: p, content: fs.readFileSync(p, 'utf8') }
}

function listBackups() {
  const dir = backupDir()
  if (!fs.existsSync(dir)) return []
  return fs.readdirSync(dir)
    .filter(f => f.endsWith('.bak'))
    .sort()
    .reverse()
    .map(f => ({ name: f, path: path.join(dir, f), size: fs.statSync(path.join(dir, f)).size }))
}

ipcMain.handle('hosts-action', async (event, { action, content, backupName: restoreName }) => {
  try {
    switch (action) {
      case 'read': {
        const data = readHosts()
        return { ok: true, data: { path: data.path, content: data.content, backups: listBackups() } }
      }
      case 'write': {
        if (process.platform !== 'win32') return { ok: false, error: 'hosts 管理仅支持 Windows 环境' }
        // 保存前自动备份
        const dir = ensureBackupDir()
        const bak = path.join(dir, backupName())
        const data = readHosts()
        fs.writeFileSync(bak, data.content, 'utf8')
        // 写入新内容
        const p = hostsPath()
        fs.writeFileSync(p, String(content || '').replace(/\r\n/g, '\n'), 'utf8')
        return { ok: true, data: { backup: bak, backups: listBackups() } }
      }
      case 'restore': {
        const dir = backupDir()
        const src = path.join(dir, String(restoreName || ''))
        if (!src.startsWith(dir) || !fs.existsSync(src)) throw new Error(`备份文件不存在: ${restoreName}`)
        const p = hostsPath()
        fs.writeFileSync(p, fs.readFileSync(src, 'utf8'), 'utf8')
        return { ok: true, data: { restored: restoreName, backups: listBackups() } }
      }
      case 'list-backups':
        return { ok: true, data: { backups: listBackups() } }
      default:
        throw new Error(`未知操作: ${action}`)
    }
  } catch (e) {
    // 权限类错误给出明确提示
    if (e && (e.code === 'EACCES' || e.code === 'EPERM' || /denied/i.test(e.message))) {
      return {
        ok: false,
        error: `保存失败：没有写入权限。请以「管理员身份」运行本软件后重试。\n（详细：${e.message}）`
      }
    }
    return { ok: false, error: e.message }
  }
})
