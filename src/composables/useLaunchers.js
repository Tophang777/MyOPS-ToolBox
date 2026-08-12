/* =====================================================
 * 直启型工具启动器（composable）
 *
 * 所有「点击直接启动本地脚本/exe」的卡片共用这里的逻辑：
 *   - 域控脚本：openDomainScript（PowerShell 启动，窗口正常显示）
 *   - 外部程序：openExternalTool（spawn 启动，EACCES 自动走系统方式兜底）
 * 统一管理 toast 轻提示，App.vue 直接调用即可。
 * ===================================================== */
import { ref } from 'vue'
import { api } from '../api'

const toastMsg = ref('')
let toastTimer = null

function showToast(msg) {
  toastMsg.value = msg
  clearTimeout(toastTimer)
  toastTimer = setTimeout(() => { toastMsg.value = '' }, 3500)
}

function noApi() {
  showToast('未检测到 Electron 环境，请用 npm run electron:dev 启动')
  return null
}

/* ===== 域控脚本 ===== */

async function launchDomainScript() {
  if (!api) return noApi()
  const res = await api.openDomainScript('add_user')
  showToast(res.ok ? '✅ ADUserAdd 脚本已启动，请在弹出的窗口中操作' : `❌ ${res.error}`)
}

async function launchAccountMgr() {
  if (!api) return noApi()
  const res = await api.openDomainScript('account_mgr')
  showToast(res.ok ? '✅ 账号管理脚本已启动，请在弹出的窗口中操作' : `❌ ${res.error}`)
}

/* ===== 外部程序 ===== */

async function launchWinSCP() {
  if (!api) return noApi()
  const res = await api.openExternalTool('winscp')
  showToast(res.ok ? '✅ WinSCP 已启动，请在弹出的窗口中连接服务器传输文件' : `❌ ${res.error}`)
}

async function launchHDTune() {
  if (!api) return noApi()
  const res = await api.openExternalTool('hdtune')
  showToast(res.ok ? '✅ HD Tune Pro 已启动，请在弹出的窗口中检测硬盘' : `❌ ${res.error}`)
}

async function launchBlueScreenView() {
  if (!api) return noApi()
  const res = await api.openExternalTool('bluescreen')
  showToast(res.ok ? '✅ BlueScreenView 已启动，请在弹出的窗口中检查蓝屏文件' : `❌ ${res.error}`)
}

/** 直启分发：按卡片 id 找对应的启动函数（App.vue 的 openModule 调用） */
async function launchDirect(id) {
  switch (id) {
    case 'domain': return launchDomainScript()
    case 'account-mgr': return launchAccountMgr()
    case 'winscp': return launchWinSCP()
    case 'hdtune': return launchHDTune()
    case 'bluescreen': return launchBlueScreenView()
    default: return null
  }
}

export function useLaunchers() {
  return {
    toastMsg,
    showToast,
    launchDirect,
    launchDomainScript,
    launchAccountMgr,
    launchWinSCP,
    launchHDTune,
    launchBlueScreenView
  }
}
