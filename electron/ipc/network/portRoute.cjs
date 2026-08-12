/* ============================================================
 * ipc/network/portRoute.js — 网络工具：端口占用查询 + 路由表查询卡片
 * 功能：
 *   - netstat：查询所有端口占用 / 指定端口占用（仅 Windows）
 *   - route：查询本机路由表（仅 Windows）
 * 向注册中心登记 2 个网络命令构建器（共享 handler 见 ipc/common.js）
 * ============================================================ */
const { registerNetworkCommand, sanitizePort } = require('../common.cjs')

// 端口占用查询：target 为空 = 所有端口；非空 = 指定端口
// 指定端口用 findstr 精确匹配「端口号 + 空格」，避免误匹配 80801 等相似端口
registerNetworkCommand('netstat', (target) => {
  if (process.platform !== 'win32') throw new Error('端口占用查询仅支持 Windows 环境')
  const args = target
    ? ['-ano', '|', 'findstr', `":${sanitizePort(target)} "`]
    : ['-ano']
  return { bin: 'netstat', args }
})

// 路由表查询：完整路由表（含 IPv6 条目）
registerNetworkCommand('route', () => {
  if (process.platform !== 'win32') throw new Error('路由表查询仅支持 Windows 环境')
  return { bin: 'route', args: ['print'] }
})
