/* ============================================================
 * network/portProbe.cjs — 端口通断测试（TCP 探测）
 *
 * 测远程服务器的 TCP 端口是否放通（防火墙策略验证、服务器排障）。
 * 用 Node 原生 net 模块并发探测，比 PowerShell Test-NetConnection 快得多。
 * 支持一次填多个端口（逗号分隔），输出每个端口的通断 + 响应耗时。
 * ============================================================ */
const { ipcMain } = require('electron')
const net = require('net')

/** 校验主机：IP 或域名 */
function sanitizeHost(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入 IP 地址或域名')
  if (!/^[a-zA-Z0-9._:-]+$/.test(s)) throw new Error('目标格式非法（仅允许 IP/域名）')
  return s
}

/** 解析端口列表："22,80,443" -> [22, 80, 443]（去重，最多 20 个） */
function parsePorts(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入端口号（多个用逗号分隔，如 22,80,443）')
  const list = s.split(/[,，\s]+/).map(x => x.trim()).filter(Boolean)
  if (!list.length) throw new Error('请输入端口号')
  const ports = []
  for (const item of list) {
    if (!/^\d+$/.test(item)) throw new Error(`端口格式非法: ${item}`)
    const n = Number(item)
    if (n < 1 || n > 65535) throw new Error(`端口范围应为 1-65535: ${item}`)
    if (!ports.includes(n)) ports.push(n)
  }
  if (ports.length > 20) throw new Error('一次最多探测 20 个端口')
  return ports
}

/** 探测单个端口：返回 { port, open, ms, err } */
function probePort(host, port, timeoutMs) {
  return new Promise((resolve) => {
    const start = Date.now()
    const sock = new net.Socket()
    let done = false
    const finish = (open, err) => {
      if (done) return
      done = true
      resolve({ port, open, ms: Date.now() - start, err })
      sock.destroy()
    }
    sock.setTimeout(timeoutMs)
    sock.once('connect', () => finish(true))
    sock.once('timeout', () => finish(false, '连接超时'))
    sock.once('error', (e) => finish(false, e.code || e.message))
    sock.connect(port, host)
  })
}

ipcMain.handle('port-probe', async (_e, { host, ports, timeout = 3000 }) => {
  try {
    const h = sanitizeHost(host)
    const portList = parsePorts(ports)
    const t = Number(timeout) > 0 ? Number(timeout) : 3000
    // 并发探测所有端口
    const results = await Promise.all(portList.map(p => probePort(h, p, t)))
    const openCount = results.filter(r => r.open).length
    return {
      ok: true,
      data: {
        host: h,
        timeoutMs: t,
        total: results.length,
        openCount,
        results
      }
    }
  } catch (e) {
    return { ok: false, error: e.message }
  }
})
