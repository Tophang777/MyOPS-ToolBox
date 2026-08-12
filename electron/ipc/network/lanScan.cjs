/* ============================================================
 * ipc/network/lanScan.js — 网络工具：内网设备扫描卡片
 * 原理：找到本机主 IPv4 → 计算网段内全部主机 IP → .NET Ping 异步并行探测
 *       （150ms 超时）→ Get-NetNeighbor 补充「禁 ping 但 ARP 可达」的设备
 *       → Dns 异步反向解析主机名
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PS_LAN_SCAN = loadPsScript('lanScan.ps1')

ipcMain.handle('lan-scan', async () => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '内网设备扫描仅支持 Windows 环境' }
  }
  return runPsScript(PS_LAN_SCAN, 25000)
})
