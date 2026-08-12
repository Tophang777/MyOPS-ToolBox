/* ============================================================
 * ipc/network/connectivity.js — 网络工具：连通性测试卡片
 * 功能：Ping（4 次）/ 持续 Ping（-t，可手动停止）/ Tracert
 * 向注册中心登记 3 个网络命令构建器（共享 handler 见 ipc/common.js）
 * ============================================================ */
const { registerNetworkCommand, sanitizeTarget } = require('../common.cjs')

// Ping：4 次，强制 IPv4（避免域名同时有 AAAA 记录时默认走 IPv6）
registerNetworkCommand('ping', (target) => {
  const isWin = process.platform === 'win32'
  const t = sanitizeTarget(target)
  const args = isWin ? ['-n', '4', '-w', '2000', '-4', t] : ['-c', '4', '-4', t]
  return { bin: 'ping', args }
})

// 持续 Ping：一直 ping 下去，直到用户手动停止
// Windows 用 -t（无限 ping）；Linux 不传 -c 即为无限 ping
registerNetworkCommand('ping-t', (target) => {
  const isWin = process.platform === 'win32'
  const t = sanitizeTarget(target)
  const args = isWin ? ['-t', '-w', '2000', '-4', t] : ['-4', t]
  return { bin: 'ping', args }
})

// Tracert：15 跳，强制 IPv4
registerNetworkCommand('tracert', (target) => {
  const isWin = process.platform === 'win32'
  const t = sanitizeTarget(target)
  const args = isWin ? ['-d', '-h', '15', '-4', t] : ['-m', '15', '-4', t]
  return { bin: isWin ? 'tracert' : 'traceroute', args }
})
