/* ============================================================
 * network/httpCheck.cjs — HTTP 站点检测
 *
 * 输入 URL（支持多个，每行一个），检测：
 *   状态码 / 响应耗时 / 最终跳转地址 / Content-Type / 服务器头
 * 用 Node http/https 手动实现（不走全局 fetch），
 * 可以拿到完整重定向链和真实响应时间。
 * 超时 10 秒/站点，最多跟随 5 次重定向。
 * ============================================================ */
const { ipcMain } = require('electron')
const http = require('http')
const https = require('https')

/** 规范化 URL：没写协议默认补 https:// */
function normalizeUrl(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入 URL，如 https://www.example.com')
  if (!/^https?:\/\//i.test(s)) return 'https://' + s
  return s
}

/** 校验 URL：只允许 http/https */
function validateUrl(url) {
  let u
  try {
    u = new URL(url)
  } catch {
    throw new Error(`URL 格式非法: ${url}`)
  }
  if (u.protocol !== 'http:' && u.protocol !== 'https:') throw new Error(`仅支持 http/https: ${url}`)
  return u
}

/** 检测单个 URL：返回状态码/耗时/重定向链/响应头 */
function checkOne(url, timeoutMs) {
  return new Promise((resolve) => {
    const start = Date.now()
    const chain = []        // 重定向链
    const hopLimit = 5
    let hops = 0
    let current = url
    let done = false

    const finish = (result) => {
      if (done) return
      done = true
      resolve(result)
    }

    const request = () => {
      let u
      try {
        u = validateUrl(current)
      } catch (e) {
        return finish({ url, ok: false, error: e.message, chain })
      }
      const mod = u.protocol === 'https:' ? https : http
      const req = mod.get(u, { timeout: timeoutMs }, (res) => {
        const status = res.statusCode || 0
        // 3xx 重定向：记录后继续
        if (status >= 300 && status < 400 && res.headers.location && hops < hopLimit) {
          chain.push({ url: current, status })
          hops++
          current = new URL(res.headers.location, current).toString()
          res.resume() // 释放连接
          request()
          return
        }
        // 最终响应：读少量 body 确认可达
        const headers = {
          server: res.headers.server || '',
          'content-type': res.headers['content-type'] || '',
          'content-length': res.headers['content-length'] || ''
        }
        res.resume()
        finish({
          url,
          ok: true,
          status,
          ms: Date.now() - start,
          finalUrl: current,
          chain,
          headers
        })
      })
      req.on('timeout', () => {
        req.destroy()
        finish({ url, ok: false, error: '请求超时', ms: Date.now() - start, chain })
      })
      req.on('error', (e) => {
        finish({ url, ok: false, error: e.code || e.message, ms: Date.now() - start, chain })
      })
    }

    request()
  })
}

ipcMain.handle('http-check', async (_e, { urls, timeout = 10000 }) => {
  try {
    const rawList = String(urls || '').split(/\n|,/).map(x => x.trim()).filter(Boolean)
    if (!rawList.length) throw new Error('请输入至少一个 URL（多个每行一个）')
    if (rawList.length > 10) throw new Error('一次最多检测 10 个站点')
    const t = Number(timeout) > 0 ? Number(timeout) : 10000
    const list = rawList.map(normalizeUrl)
    const results = await Promise.all(list.map(u => checkOne(u, t)))
    const okCount = results.filter(r => r.ok && r.status >= 200 && r.status < 400).length
    return {
      ok: true,
      data: { total: results.length, okCount, results }
    }
  } catch (e) {
    return { ok: false, error: e.message }
  }
})
