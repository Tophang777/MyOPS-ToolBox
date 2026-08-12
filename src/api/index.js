/* =====================================================
 * src/api/index.js — IPC 薄封装（前端唯一出口）
 *
 * 统一收口 window.api 的调用：
 *   - 组件不再直接碰 window.api（避免散落、便于统一维护）
 *   - 非 Electron 环境（纯浏览器调试）自动兜底，返回统一错误
 *   - preload 改名/增删通道时，只改这里一处
 *
 * 用法：import { api } from '../../api'
 *   const res = await api.scanLan()
 *   api.onNetworkOutput(line => ...)   // 返回解绑函数
 * ===================================================== */

const NO_API_MSG = '未检测到 Electron 环境，请用 npm run electron:dev 启动'

/** 非 Electron 环境兜底：invoke 类方法统一返回错误 */
function noApiFallback() {
  return Promise.resolve({ ok: false, error: NO_API_MSG })
}

/** 非 Electron 环境兜底：监听类方法返回空解绑函数 */
function noopUnbind() {
  return () => {}
}

/** 真实 window.api 存在时直接透传；否则全部兜底 */
const w = (typeof window !== 'undefined' && window.api) ? window.api : null

export const api = {
  /* ===== 网络工具 ===== */
  runNetworkTool: (tool, target) => w ? w.runNetworkTool(tool, target) : noApiFallback(),
  stopNetworkTool: (tool) => w ? w.stopNetworkTool(tool) : noApiFallback(),
  onNetworkOutput: (cb) => w ? w.onNetworkOutput(cb) : noopUnbind(),
  onNetworkDone: (cb) => w ? w.onNetworkDone(cb) : noopUnbind(),

  /* ===== 命令查询（DeepSeek） ===== */
  queryLinuxCommand: (question) => w ? w.queryLinuxCommand(question) : noApiFallback(),
  queryCommand: (type, question) => w ? w.queryCommand(type, question) : noApiFallback(),

  /* ===== 域控 / 外部工具 ===== */
  openDomainScript: (action) => w ? w.openDomainScript(action) : noApiFallback(),
  openExternalTool: (action) => w ? w.openExternalTool(action) : noApiFallback(),

  /* ===== 主页系统信息 ===== */
  getSystemInfo: () => w ? w.getSystemInfo() : noApiFallback(),

  /* ===== 检查工具 ===== */
  checkActivation: () => w ? w.checkActivation() : noApiFallback(),
  healthCheck: () => w ? w.healthCheck() : noApiFallback(),
  getEventLogs: () => w ? w.getEventLogs() : noApiFallback(),
  getDeviceIssues: () => w ? w.getDeviceIssues() : noApiFallback(),
  getShareFolders: () => w ? w.getShareFolders() : noApiFallback(),

  /* ===== 计算工具 ===== */
  md5Hash: (text) => w ? w.md5Hash(text) : noApiFallback(),
  checksumFile: (algorithm) => w ? w.checksumFile(algorithm) : noApiFallback(),

  /* ===== 网络工具（高级） ===== */
  scanLan: () => w ? w.scanLan() : noApiFallback(),
  probePort: (host, ports, timeout) => w ? w.probePort(host, ports, timeout) : noApiFallback(),
  queryDns: (domain, server, types) => w ? w.queryDns(domain, server, types) : noApiFallback(),
  checkHttp: (urls) => w ? w.checkHttp(urls) : noApiFallback(),
  getConnStats: () => w ? w.getConnStats() : noApiFallback(),
  hostsAction: (action, content, backupName) => w ? w.hostsAction(action, content, backupName) : noApiFallback(),
  getPublicIp: () => w ? w.getPublicIp() : noApiFallback(),
  rdpConnect: (host, username, port, fullscreen) => w ? w.rdpConnect(host, username, port, fullscreen) : noApiFallback(),
  batchPing: (targets) => w ? w.batchPing(targets) : noApiFallback(),

  /* ===== 域控工具（组件型） ===== */
  queryDomainUser: (username) => w ? w.queryDomainUser(username) : noApiFallback(),

  /* ===== 工具独立窗口 ===== */
  openToolWindow: (id, title, size) => w ? w.openToolWindow(id, title, size) : noApiFallback()
}

export { NO_API_MSG }
