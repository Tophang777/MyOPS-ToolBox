/* ============================================================
 * network/dnsQuery.cjs — DNS 解析查询
 *
 * 输入域名，查询 A / AAAA / CNAME / MX / NS / TXT 记录。
 * 支持指定 DNS 服务器（内网 DNS 排障刚需：查解析结果对不对、走的是不是内网 DNS）。
 * 用 dns.promises.Resolver 实例，可独立设置服务器，不影响全局 DNS 配置。
 *
 * 【绝对防御】IPC 返回值只允许纯 JSON（string/number/boolean/null/数组/纯对象）：
 *   - TXT 记录部分 Node 版本返回 Buffer 数组（Buffer 不能过 IPC 结构化克隆），已显式转字符串
 *   - 返回前对整体做 toCloneSafe 递归清洗，任何残留对象都会被转成纯 JSON，
 *     物理上不可能再出现「An object could not be cloned.」
 * ============================================================ */
const { ipcMain } = require('electron')
const dns = require('dns')

/** 校验域名：只允许域名/主机名格式 */
function sanitizeDomain(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入域名，如 www.example.com')
  if (!/^[a-zA-Z0-9]([a-zA-Z0-9.-]*[a-zA-Z0-9])?$/.test(s)) throw new Error('域名格式非法')
  if (s.length > 253) throw new Error('域名过长')
  return s
}

/** 校验 DNS 服务器（可选）：IP 或 IP:端口 */
function sanitizeServer(input) {
  const s = String(input || '').trim()
  if (!s) return null
  if (!/^[a-zA-Z0-9.:]+$/.test(s)) throw new Error('DNS 服务器格式非法（IP 或 IP:端口）')
  return s
}

/* ===== 递归清洗：把任意值转成 IPC 可克隆的纯 JSON =====
 * 覆盖：Buffer / Date / Error / BigInt / 函数 / Symbol / 嵌套数组对象
 * 任何未知对象类型最终都 String() 兜底，绝不返回不可克隆的东西 */
function toCloneSafe(value, depth = 0) {
  if (depth > 8) return String(value)
  if (value === null) return null
  if (value === undefined) return ''
  const t = typeof value
  if (t === 'string' || t === 'number' || t === 'boolean') return value
  if (t === 'bigint') return value.toString()
  if (t === 'function' || t === 'symbol') return String(value)
  if (Buffer.isBuffer(value)) return value.toString('utf8')
  if (Array.isArray(value)) return value.map(v => toCloneSafe(v, depth + 1))
  if (t === 'object') {
    if (value instanceof Date) return value.toISOString()
    if (value instanceof Error) return value.message || String(value)
    const out = {}
    for (const k of Object.keys(value)) {
      out[k] = toCloneSafe(value[k], depth + 1)
    }
    return out
  }
  return String(value)
}

// 支持的记录类型（PTR 反查需要反向域名格式，暂不提供，界面不展示）
const RECORD_TYPES = ['A', 'AAAA', 'CNAME', 'MX', 'NS', 'TXT']

ipcMain.handle('dns-query', async (_e, { domain, server, types }) => {
  try {
    const d = sanitizeDomain(domain)
    const srv = sanitizeServer(server)

    // 创建独立 Resolver：指定服务器时只影响本次查询
    const resolver = new dns.promises.Resolver()
    if (srv) resolver.setServers([srv])

    // 要查询的记录类型（默认全部）
    let want = RECORD_TYPES
    if (types && Array.isArray(types) && types.length) {
      want = RECORD_TYPES.filter(t => types.includes(t))
    }

    const records = []
    for (const type of want) {
      try {
        let values
        if (type === 'A') {
          values = await resolver.resolve4(d)
        } else if (type === 'AAAA') {
          values = await resolver.resolve6(d)
        } else if (type === 'MX') {
          values = await resolver.resolveMx(d)
        } else if (type === 'TXT') {
          values = await resolver.resolveTxt(d)
        } else {
          values = await resolver.resolve(d, type)
        }

        // 统一转成「展示用字符串数组」——只存纯字符串，杜绝一切克隆风险
        let lines
        if (type === 'MX') {
          lines = values.map(mx => `${String(mx.exchange)}（优先级 ${String(mx.priority)}）`)
        } else if (type === 'TXT') {
          lines = values.map(arr => arr.map(b => Buffer.isBuffer(b) ? b.toString('utf8') : String(b)).join(' '))
        } else {
          lines = values.map(v => Buffer.isBuffer(v) ? v.toString('utf8') : String(v))
        }
        records.push({ type, values: lines })
      } catch (e) {
        // 该类型无记录或查询失败：跳过（NXDOMAIN 等），不算整体失败
        if (e.code !== 'ENODATA' && e.code !== 'ENOTFOUND' && e.code !== 'ENOENT') {
          records.push({ type, values: [], error: String(e.code || e.message) })
        }
      }
    }

    // 最终防线：整体清洗后返回——只可能含纯 JSON，绝无克隆失败
    return {
      ok: true,
      data: toCloneSafe({ domain: d, server: srv || '系统默认', records })
    }
  } catch (e) {
    return { ok: false, error: String((e && e.message) || e) }
  }
})
