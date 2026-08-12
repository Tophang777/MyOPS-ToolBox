/* ============================================================
 * ipc/home/systemInfo.js — 主页：系统信息查询卡片
 * 采集：CPU / 内存 / 磁盘 / 系统版本（25H2）/ 机器序列号 / GPU / 网卡状态
 *
 * 加速方案（进程级并行，等效多线程）：
 *   1. 拆成 4 个独立 PowerShell 脚本并行执行（sys/cpu/disk-gpu/net），
 *      总耗时 ≈ 最慢的那个 + 启动开销（原单脚本顺序执行 10s+，现 2-4s）
 *   2. 网卡弃用 Get-NetIPConfiguration，改用 Get-NetIPAddress /
 *      Get-NetRoute / Get-DnsClientServerAddress 一次性查询（快数倍）
 *   3. 某一部分失败不影响其他部分（原来一个错全盘挂）
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

// 1) 系统：OS / 计算机 / BIOS / 市场版本号（25H2）/ 内存总量
const PS_SYS = loadPsScript('systemSys.ps1')

// 2) CPU
const PS_CPU = loadPsScript('systemCpu.ps1')

// 3) 磁盘 + 显卡（含 4GB+ 显存正确读取）
const PS_DISK_GPU = loadPsScript('systemDiskGpu.ps1')

// 4) 网卡：一次性查询 IP/网关/DNS（不用逐卡 Get-NetIPConfiguration，快数倍）
// 已连接（Up）的网卡排最前面，未连接的排后面；同状态按名称排序
const PS_NET = loadPsScript('systemNet.ps1')

ipcMain.handle('system-info', async () => {
  // 非 Windows：返回 Node 能拿到的部分信息（开发调试用）
  if (process.platform !== 'win32') {
    const os = require('os')
    const total = os.totalmem() / 1024 / 1024 / 1024
    const free = os.freemem() / 1024 / 1024 / 1024
    return {
      ok: true,
      data: {
        osName: `${process.platform} ${process.arch}`,
        osVersion: typeof process.getSystemVersion === 'function' ? process.getSystemVersion() : '',
        osArch: process.arch,
        hostName: os.hostname(),
        cpuName: os.cpus()[0]?.model || '',
        cpuCores: os.cpus().length,
        cpuThreads: os.cpus().length,
        memTotalGb: Math.round(total * 100) / 100,
        memFreeGb: Math.round(free * 100) / 100,
        biosSerial: '',
        osBuild: '',
        osDisplayVersion: '',
        disks: [],
        gpus: [],
        nets: []
      }
    }
  }

  // Windows：4 个脚本并行采集，总耗时 ≈ 最慢的部分（而不是所有部分相加）
  const [sys, cpu, dg, net] = await Promise.all([
    runPsScript(PS_SYS),
    runPsScript(PS_CPU),
    runPsScript(PS_DISK_GPU),
    runPsScript(PS_NET, 20000)   // 网卡部分单独放宽超时（个别机器适配器很多）
  ])

  const data = {
    osName: '', osVersion: '', osBuild: '', osDisplayVersion: '', osArch: '', hostName: '',
    cpuName: '', cpuCores: null, cpuThreads: null,
    memTotalGb: 0, memFreeGb: 0, biosSerial: '',
    disks: [], gpus: [], nets: []
  }
  const errors = []
  if (sys.ok) Object.assign(data, sys.data)
  else errors.push(`系统:${sys.error}`)
  if (cpu.ok) Object.assign(data, cpu.data)
  else errors.push(`CPU:${cpu.error}`)
  if (dg.ok) Object.assign(data, dg.data)
  else errors.push(`磁盘/显卡:${dg.error}`)
  if (net.ok) Object.assign(data, net.data)
  else errors.push(`网卡:${net.error}`)

  // 全部失败才报错；部分失败返回成功数据（对应模块显示「未获取到」），warnings 供排查
  if (errors.length === 4) return { ok: false, error: errors.join('；') }
  return { ok: true, data, warnings: errors }
})
