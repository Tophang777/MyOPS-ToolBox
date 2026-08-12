/* ============================================================
 * ipc/check/deviceIssues.cjs — 检查工具：设备管理器问题检查卡片
 * 查询所有存在问题的设备（ConfigManagerErrorCode != 0，即设备管理器里的黄色感叹号），
 * 返回：设备名 / 状态 / 问题码 / 类别 / 制造商 / 设备 ID
 * 常见问题码（CM_PROB_*）映射见 PROBLEM_TEXT
 * ============================================================ */
const { ipcMain } = require('electron')
const { runPsScript, loadPsScript } = require('../common.cjs')

const PROBLEM_TEXT = {
  1: '设备未正确配置',
  3: '设备驱动程序已损坏，或系统内存不足',
  9: 'Windows 无法识别此设备',
  10: '设备无法启动',
  12: '找不到可用的资源',
  14: '需要重新启动计算机',
  18: '请重新安装设备驱动程序',
  19: '注册表可能已损坏',
  21: 'Windows 正在移除此设备',
  22: '设备已禁用',
  24: '设备不存在或未正确安装',
  28: '未安装设备驱动程序',
  31: '设备工作不正常',
  32: '此设备的驱动程序服务已禁用',
  33: 'Windows 无法确定此设备的资源需求',
  35: '系统固件没有足够信息',
  37: '驱动程序已返回错误',
  39: '设备驱动程序已损坏',
  40: '无法加载设备驱动程序',
  41: '系统加载驱动程序时出错',
  42: '系统加载驱动程序时出错',
  43: '设备报告问题（可能硬件故障）',
  44: '应用程序或服务已关闭此设备',
  45: '设备未连接到计算机',
  46: 'Windows 无法访问此设备',
  47: 'Windows 无法使用此设备',
  48: '软件已阻止此设备启动',
  52: '无法验证驱动程序的数字签名',
  53: '此设备已保留给 Windows 使用'
}

const PS_DEVICE_ISSUES = loadPsScript('deviceIssues.ps1')

ipcMain.handle('device-issues-check', async () => {
  if (process.platform !== 'win32') {
    return { ok: false, error: '设备问题检查仅支持 Windows 环境' }
  }
  return runPsScript(PS_DEVICE_ISSUES, 20000)
})
