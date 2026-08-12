/* ============================================================
 * ipc/network/batchPing.cjs — 网络工具：批量 Ping 列表卡片
 * 输入多行目标（每行一个 IP/域名），并发探测每个目标的连通性：
 *   每轮对全部目标各发 1 次 ICMP（每个目标独立 Ping 实例，避免
 *   .NET Ping 对象「异步调用已在进行中」的限制），共 4 轮，
 *   统计 丢包率 / 平均 / 最小 / 最大延迟。
 * 返回：{ total, online, results: [{ host, sent, received, lostPct, avgMs, minMs, maxMs, ok }] }
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript, sanitizeTarget } = require('../common.cjs')

const MAX_TARGETS = 50

// 脚本模板：占位符 __TARGETS__ 由下方 buildBatchPingScript 安全替换
// （targets 已通过 sanitizeTarget 校验，仅 [a-zA-Z0-9._:-]）
const PS_BATCH_PING = loadPsScript('batchPing.ps1')

/** 构建批量 Ping 的 PowerShell 脚本
 * targets 已校验，以单引号字面量数组替换占位符 */
function buildBatchPingScript(targets) {
  const list = targets.map(t => `'${t}'`).join(', ')
  return PS_BATCH_PING.replace('__TARGETS__', list)
}

ipcMain.handle('batch-ping', async (event, { targets }) => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '批量 Ping 仅支持 Windows 环境' }
  }
  try {
    // 输入：多行文本（每行一个 IP/域名），逐行清洗去重
    const lines = String(targets || '')
      .split(/\r?\n/)
      .map(s => s.trim())
      .filter(Boolean)
    if (!lines.length) return { ok: false, error: '请输入至少一个 IP 或域名（每行一个）' }
    if (lines.length > MAX_TARGETS) return { ok: false, error: `最多支持 ${MAX_TARGETS} 个目标，当前 ${lines.length} 个` }

    // 逐个校验格式（非法字符直接拒绝，防注入）
    const list = [...new Set(lines.map(sanitizeTarget))]
    return runPsScript(buildBatchPingScript(list), 30000)
  } catch (e) {
    return { ok: false, error: e.message }
  }
})
