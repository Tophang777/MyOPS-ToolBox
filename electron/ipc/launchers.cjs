/* ============================================================
 * ipc/launchers.cjs — 直启型工具统一注册（表驱动）
 *
 * 合并原 5 个样板文件（bluescreen / hdtune / linuxTransfer /
 * createUser / accountMgr），全部用一张表登记，共享 handler
 * 见 common.cjs（open-external-tool / open-domain-script）。
 *
 * 新增直启工具只需在此表加一行：
 *   - exe：{ kind: 'exe', path: resolveToolFile(...) } → open-external-tool
 *   - ps1：{ kind: 'ps1', path: resolveToolFile(...) } → open-domain-script
 * ============================================================ */
const { registerExternalTool, registerDomainScript, resolveToolFile } = require('./common.cjs')

/* ===== 外部程序（exe，经 open-external-tool 启动） ===== */
const EXTERNAL_LAUNCHERS = {
  bluescreen: resolveToolFile('BlueScreenview', 'BlueScreenView.exe'),  // 检查工具：蓝屏文件检查
  hdtune:     resolveToolFile('HDTunePro2.exe'),                        // 检查工具：硬盘检测
  winscp:     resolveToolFile('WinSCP', 'WinSCP.exe')                   // 网络工具：Linux 文件传输
}
for (const [action, exePath] of Object.entries(EXTERNAL_LAUNCHERS)) {
  registerExternalTool(action, exePath)
}

/* ===== 域控脚本（ps1，经 open-domain-script 启动，脚本自带窗口） ===== */
const DOMAIN_LAUNCHERS = {
  add_user:    resolveToolFile('ADUserAdd', 'ADUserAdd.ps1'),  // 域控工具：创建域账号
  account_mgr: resolveToolFile('ADUserAdd', 'AD.ps1')          // 域控工具：账号管理
}
for (const [action, scriptPath] of Object.entries(DOMAIN_LAUNCHERS)) {
  registerDomainScript(action, scriptPath)
}
