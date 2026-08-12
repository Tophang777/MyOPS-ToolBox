/* ============================================================
 * ipc/command/query.js — 命令查询模块（8 种类型）
 * 功能：Linux / 华为交换机 / 华为路由器 / Windows / 思科交换机 /
 *       思科路由器 / 锐捷交换机 / 锐捷路由器 的 AI 命令查询（DeepSeek）
 * API Key 自动读取 tools/deepseek_api_key.token，无需前端传入
 * ============================================================ */
const { ipcMain } = require('electron')
const { deepseekChat, readApiKey } = require('../common.cjs')

// 命令类型白名单：渲染进程只能按 type 名选择，system prompt 按设备类型定制，防止注入
const COMMAND_TYPES = {
  linux: {
    label: 'Linux',
    system: '你是 Linux 命令专家。用户给出需求描述，你只返回最合适的 Linux 命令。严格按以下格式输出：第一行是命令本身；第二行是一句简短说明。不要 markdown 代码块，不要多余解释。'
  },
  'huawei-switch': {
    label: '华为交换机',
    system: '你是华为交换机（VRP 操作系统）命令专家。用户给出需求描述，你只返回最合适的华为交换机命令。严格按以下格式输出：第一行起按执行顺序列出命令（涉及视图切换时逐行列出完整命令，如先 system-view 再进入对应视图）；最后一行以「说明：」开头给出简短说明。不要 markdown 代码块，不要多余解释。'
  },
  'huawei-router': {
    label: '华为路由器',
    system: '你是华为路由器（VRP 操作系统）命令专家。用户给出需求描述，你只返回最合适的华为路由器命令。严格按以下格式输出：第一行起按执行顺序列出命令（涉及视图切换时逐行列出完整命令，如先 system-view 再进入对应视图）；最后一行以「说明：」开头给出简短说明。不要 markdown 代码块，不要多余解释。'
  },
  windows: {
    label: 'Windows',
    system: '你是 Windows 系统命令专家（cmd / PowerShell）。用户给出需求描述，你只返回最合适的 Windows 命令。严格按以下格式输出：第一行是命令本身；第二行是一句简短说明。如果命令需要管理员权限，在说明末尾注明「需要管理员权限」。不要 markdown 代码块，不要多余解释。'
  },
  'cisco-switch': {
    label: '思科交换机',
    system: '你是思科交换机（IOS 操作系统）命令专家。用户给出需求描述，你只返回最合适的思科交换机命令。严格按以下格式输出：第一行起按执行顺序列出命令（涉及视图切换时逐行列出完整命令，如先 enable 再进入全局配置模式）；最后一行以「说明：」开头给出简短说明。不要 markdown 代码块，不要多余解释。'
  },
  'cisco-router': {
    label: '思科路由器',
    system: '你是思科路由器（IOS 操作系统）命令专家。用户给出需求描述，你只返回最合适的思科路由器命令。严格按以下格式输出：第一行起按执行顺序列出命令（涉及视图切换时逐行列出完整命令，如先 enable 再进入全局配置模式）；最后一行以「说明：」开头给出简短说明。不要 markdown 代码块，不要多余解释。'
  },
  'ruijie-switch': {
    label: '锐捷交换机',
    system: '你是锐捷交换机（RGOS 操作系统）命令专家。用户给出需求描述，你只返回最合适的锐捷交换机命令。严格按以下格式输出：第一行起按执行顺序列出命令（涉及视图切换时逐行列出完整命令，如先 enable 再进入全局配置模式）；最后一行以「说明：」开头给出简短说明。不要 markdown 代码块，不要多余解释。'
  },
  'ruijie-router': {
    label: '锐捷路由器',
    system: '你是锐捷路由器（RGOS 操作系统）命令专家。用户给出需求描述，你只返回最合适的锐捷路由器命令。严格按以下格式输出：第一行起按执行顺序列出命令（涉及视图切换时逐行列出完整命令，如先 enable 再进入全局配置模式）；最后一行以「说明：」开头给出简短说明。不要 markdown 代码块，不要多余解释。'
  }
}

// 原 Linux 查询（API Key 自动读取，无需前端传入）
ipcMain.handle('linux-query', async (_e, { question }) => {
  if (!String(question || '').trim()) return { ok: false, error: '请输入需求描述' }
  const k = readApiKey()
  if (!k.ok) return k
  return deepseekChat(COMMAND_TYPES.linux.system, question, k.key)
})

// 多类型命令查询：type 见 COMMAND_TYPES 白名单（API Key 自动读取）
ipcMain.handle('command-query', async (_e, { type, question }) => {
  const t = COMMAND_TYPES[type]
  if (!t) return { ok: false, error: `未知查询类型: ${type}` }
  if (!String(question || '').trim()) return { ok: false, error: '请输入需求描述' }
  const k = readApiKey()
  if (!k.ok) return k
  return deepseekChat(t.system, question, k.key)
})
