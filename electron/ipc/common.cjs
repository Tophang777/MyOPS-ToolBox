/* ============================================================
 * ipc/common.js — 公共工具与注册中心
 *
 * 所有 IPC 模块共享的基础设施：
 *   - 工具函数：sanitizeTarget / sanitizePort / killTree
 *   - 路径解析：resolveProjectFile / resolveToolFile / readApiKey
 *   - PowerShell：runPsScript（-EncodedCommand 模式）
 *   - DeepSeek：deepseekChat（20 秒超时）
 *   - 注册中心：networkCommands / externalTools / domainScripts
 *     （各功能卡片文件向这里登记自己的命令/程序，然后由本文件统一注册 handler）
 *   - 共享 IPC handler：run-network-tool / stop-network-tool /
 *     open-domain-script / open-external-tool
 * ============================================================ */
const { app, ipcMain, shell } = require('electron')
const path = require('path')
const fs = require('fs')
const { spawn } = require('child_process')

/* ================= 工具函数 ================= */

/** 校验目标输入，只允许 IP/域名，防止命令注入 */
function sanitizeTarget(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入 IP 地址或域名')
  if (!/^[a-zA-Z0-9._:-]+$/.test(s)) throw new Error('目标格式非法（仅允许 IP/域名）')
  return s
}

/** 校验端口号：纯数字 1-65535 */
function sanitizePort(input) {
  const s = String(input || '').trim()
  if (!s) throw new Error('请输入端口号')
  if (!/^\d+$/.test(s)) throw new Error('端口号格式非法（仅允许数字）')
  const n = Number(s)
  if (n < 1 || n > 65535) throw new Error('端口号范围应为 1-65535')
  return s
}

/** 杀掉整个进程树（Windows 下 cmd 包装需连子进程一起杀） */
function killTree(child) {
  if (process.platform === 'win32' && child.pid) {
    spawn('taskkill', ['/pid', String(child.pid), '/T', '/F'], { windowsHide: true })
  } else {
    child.kill('SIGTERM')
  }
}

/* ================= 路径解析 ================= */

/** 解析项目内文件路径（随项目一起打包，安装后开箱即用）
 * relPath 相对项目根目录，如 'tools/deepseek_api_key.token'
 * - 开发/未打包：<项目根目录>/<relPath>（本文件在 electron/ipc/ 下，向上两级是项目根）
 * - 打包后：<安装目录>/resources/<relPath>（electron-builder extraResources 自动复制，
 *   真实文件，PowerShell 等外部进程可直接访问，无需从 asar 解包）
 */
function resolveProjectFile(relPath) {
  // 打包后优先：安装目录/resources/xxx（extraResources 已把文件复制到这里）
  if (app.isPackaged) {
    const packed = path.join(process.resourcesPath, relPath)
    if (fs.existsSync(packed)) return packed
  }
  // 开发时：项目根目录/xxx（ipc/common.js 的上一级是 electron/，再上一级才是项目根）
  const dev = path.join(__dirname, '..', '..', relPath)
  if (fs.existsSync(dev)) return dev
  return app.isPackaged ? path.join(process.resourcesPath, relPath) : dev
}

/** 解析「点击直接打开」的脚本/exe 路径：统一放在项目根目录的 tools/ 文件夹下
 * ...segments 相对 tools/ 的路径片段，如 'ADUserAdd', 'ADUserAdd.ps1'
 * 实际解析为：开发时 <项目根>/tools/<segments>；打包后 <安装目录>/resources/tools/<segments>
 */
function resolveToolFile(...segments) {
  return resolveProjectFile(path.join('tools', ...segments))
}

/** 自动读取 DeepSeek API Key：文件固定在项目根目录的 tools/ 文件夹下
 * （打包后随 extraResources 复制到 resources/tools/） */
function readApiKey() {
  const p = resolveToolFile('deepseek_api_key.token')
  try {
    if (fs.existsSync(p)) {
      const key = fs.readFileSync(p, 'utf8').trim()
      if (key) return { ok: true, key }
      return { ok: false, error: `API Key 文件为空: ${p}` }
    }
  } catch (e) {
    return { ok: false, error: `读取 API Key 文件失败: ${e.message}` }
  }
  return { ok: false, error: `未找到 API Key 文件: ${p}\n请将 deepseek_api_key.token 放到项目根目录的 tools 文件夹中（打包时自动随程序一起安装）` }
}

/* ================= PowerShell ================= */

/** 读取 scripts/ 目录下的 .ps1 脚本文件（带缓存）
 * fileName 相对 electron/ipc/scripts/，如 'lanScan.ps1'。
 * 脚本独立成文件后：有语法高亮、可单独调试、无需在 JS 模板字符串里转义 */
const psScriptCache = {}
function loadPsScript(fileName) {
  if (!psScriptCache[fileName]) {
    const p = path.join(__dirname, 'scripts', fileName)
    psScriptCache[fileName] = fs.readFileSync(p, 'utf8')
  }
  return psScriptCache[fileName]
}

/** 运行一段 PowerShell 脚本（-EncodedCommand，UTF-16LE Base64），解析其输出的 JSON
 * 脚本约定输出 {ok:true, data:{...}} 或 {ok:false, error:'...'} */
function runPsScript(script, timeoutMs = 15000) {
  return new Promise((resolve) => {
    const encoded = Buffer.from(script, 'utf16le').toString('base64')
    const child = spawn('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', encoded], {
      windowsHide: true
    })
    let out = ''
    let errOut = ''
    child.stdout.on('data', (d) => { out += d.toString('utf8') })
    child.stderr.on('data', (d) => { errOut += d.toString('utf8') })
    const timer = setTimeout(() => {
      killTree(child)
      resolve({ ok: false, error: '采集超时' })
    }, timeoutMs)
    child.on('error', (err) => {
      clearTimeout(timer)
      resolve({ ok: false, error: `启动 PowerShell 失败: ${err.message}` })
    })
    child.on('close', (code) => {
      clearTimeout(timer)
      try {
        const data = JSON.parse(out.replace(/^\uFEFF/, '').trim())
        if (data && data.ok === false) resolve({ ok: false, error: data.error || '采集失败' })
        else resolve({ ok: true, data: (data && data.data) || data })
      } catch (e) {
        resolve({ ok: false, error: `解析失败（退出码 ${code ?? 1}）: ${errOut.trim() || e.message}` })
      }
    })
  })
}

/* ================= DeepSeek ================= */

/** 通用 DeepSeek 对话调用（20 秒超时） */
async function deepseekChat(systemPrompt, question, apiKey) {
  const controller = new AbortController()
  const timer = setTimeout(() => controller.abort(), 20000)
  try {
    const resp = await fetch('https://api.deepseek.com/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${String(apiKey).trim()}`
      },
      body: JSON.stringify({
        model: 'deepseek-chat',
        messages: [
          { role: 'system', content: systemPrompt },
          { role: 'user', content: String(question).trim() }
        ],
        max_tokens: 500,
        temperature: 0.2
      }),
      signal: controller.signal
    })
    const data = await resp.json()
    if (!resp.ok) {
      return { ok: false, error: `DeepSeek 接口错误: ${data?.error?.message || `HTTP ${resp.status}`}` }
    }
    const content = data?.choices?.[0]?.message?.content?.trim()
    return content ? { ok: true, content } : { ok: false, error: 'DeepSeek 返回内容为空' }
  } catch (e) {
    return { ok: false, error: e.name === 'AbortError' ? '请求超时（20 秒）' : `请求异常: ${e.message}` }
  } finally {
    clearTimeout(timer)
  }
}

/* ================= 注册中心 ================= */

/** 网络命令注册表：tool -> (target) => { bin, args }
 * 各功能卡片文件（network/ 下）向这里登记自己的命令构建器 */
const networkCommands = new Map()

function registerNetworkCommand(tool, builder) {
  networkCommands.set(tool, builder)
}

function buildNetworkCommand(tool, target) {
  const builder = networkCommands.get(tool)
  if (!builder) throw new Error('未知工具类型')
  return builder(target)
}

/** 外部工具注册表：action -> exePath（检查工具/网络工具的直启 exe 卡片登记到这里） */
const externalToolPaths = new Map()

function registerExternalTool(action, exePath) {
  externalToolPaths.set(action, exePath)
}

/** 域控脚本注册表：action -> scriptPath（域控工具卡片登记到这里） */
const domainScriptPaths = new Map()

function registerDomainScript(action, scriptPath) {
  domainScriptPaths.set(action, scriptPath)
}

/* ================= 共享 IPC：网络工具（流式输出） =================
 * tool 由各卡片文件注册：ping / ping-t / tracert / netstat / route
 * netstat：target 为空 = 所有端口；非空 = 指定端口号
 */

// 正在运行的网络工具子进程表：tool -> child（同一 tool 同时只有一个在跑，前端 busy 锁保证）
// 持续 Ping（ping-t）需要靠它实现手动停止
const activeNetworkChildren = {}

ipcMain.handle('stop-network-tool', (event, { tool }) => {
  const child = activeNetworkChildren[tool]
  if (!child) return { ok: false, error: `没有正在运行的 ${tool}` }
  // 杀掉整个进程树（Windows 下 cmd 包装需连子进程一起杀）；close 事件会自动推送 network-done
  killTree(child)
  return { ok: true }
})

ipcMain.handle('run-network-tool', (event, { tool, target }) => {
  return new Promise((resolve) => {
    try {
      // 校验与命令构建统一在各卡片注册的 builder 内完成（netstat/route 有各自的校验规则）
      const { bin, args } = buildNetworkCommand(tool, target)
      const isWin = process.platform === 'win32'

      // Windows 用 cmd 包装（chcp 65001 解决中文乱码）；Linux 直接 spawn
      const child = isWin
        ? spawn('cmd.exe', ['/d', '/s', '/c', `chcp 65001 >nul & ${bin} ${args.join(' ')}`], { windowsHide: true })
        : spawn(bin, args, { windowsHide: true })

      // 逐行推送输出到渲染进程
      const push = (chunk) => {
        if (!event.sender.isDestroyed()) {
          event.sender.send('network-output', { tool, line: chunk.toString() })
        }
      }

      child.stdout.on('data', push)
      child.stderr.on('data', push)
      child.on('error', (err) => push(`[错误] ${err.message}`))

      // 超时保护：ping 30s / tracert 120s；持续 Ping（ping-t）不设超时，由用户手动停止
      const timeoutMs = tool === 'tracert' ? 120000 : tool === 'ping-t' ? 0 : 30000
      const timer = timeoutMs > 0 ? setTimeout(() => {
        push('[超时] 命令执行超时，已终止\n')
        killTree(child)
      }, timeoutMs) : null

      // 登记子进程引用（供 stop-network-tool 手动停止持续 Ping）
      activeNetworkChildren[tool] = child

      child.on('close', (code) => {
        if (timer) clearTimeout(timer)
        delete activeNetworkChildren[tool]
        if (!event.sender.isDestroyed()) {
          event.sender.send('network-done', { tool, code: code ?? 1 })
        }
        resolve({ code: code ?? 1 })
      })
    } catch (e) {
      event.sender.send('network-output', { tool, line: `[错误] ${e.message}\n` })
      event.sender.send('network-done', { tool, code: 1 })
      resolve({ code: 1 })
    }
  })
})

/* ================= 共享 IPC：域控脚本直启 =================
 * action 由 domain/ 下各卡片文件注册（add_user / account_mgr） */

ipcMain.handle('open-domain-script', (event, { action }) => {
  return new Promise((resolve) => {
    try {
      const scriptPath = domainScriptPaths.get(action)
      if (!scriptPath) throw new Error(`未知操作: ${action}`)
      if (process.platform !== 'win32') throw new Error('域控脚本仅支持 Windows 环境')
      if (!fs.existsSync(scriptPath)) throw new Error(`脚本文件不存在: ${scriptPath}`)

      // 用 PowerShell 启动脚本；windowsHide: false 让脚本自己的窗口正常显示
      // cwd 设为脚本所在目录，保证脚本内部的相对路径/资源引用正常
      const child = spawn('powershell.exe', [
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', scriptPath
      ], {
        windowsHide: false,
        cwd: path.dirname(scriptPath)
      })

      child.on('error', (err) => {
        resolve({ ok: false, error: `启动失败: ${err.message}` })
      })

      // 进程成功拉起（窗口已弹出）即返回；脚本窗口由脚本自己管理，不等待、不推送输出
      child.on('spawn', () => {
        resolve({ ok: true })
      })
    } catch (e) {
      resolve({ ok: false, error: e.message })
    }
  })
})

/* ================= 共享 IPC：外部工具直启 =================
 * action 由各卡片文件注册（bluescreen / hdtune / winscp） */

ipcMain.handle('open-external-tool', async (event, { action }) => {
  const exePath = externalToolPaths.get(action)
  if (!exePath) return { ok: false, error: `未知操作: ${action}` }
  if (process.platform !== 'win32') return { ok: false, error: '外部工具仅支持 Windows 环境' }
  if (!fs.existsSync(exePath)) return { ok: false, error: `程序文件不存在: ${exePath}` }

  // 方式一：spawn 直接启动（能拿到进程句柄，可设 cwd 到程序目录）
  try {
    await new Promise((resolve, reject) => {
      const child = spawn(exePath, [], {
        windowsHide: false,
        cwd: path.dirname(exePath)
      })
      child.once('error', reject)
      child.once('spawn', () => resolve())   // 进程成功拉起（窗口已弹出）即返回
    })
    return { ok: true }
  } catch (e) {
    // 方式二（兜底）：spawn 报 EACCES/EPERM 等权限类错误时，改用系统 ShellExecuteEx（等同双击运行）：
    // 可自动处理 UAC 提权、绕过 Node spawn 的权限限制、兼容杀毒/占用等拦截场景
    const err = await shell.openPath(exePath)
    if (err) {
      return { ok: false, error: `启动失败: ${e.message}；改用系统方式打开也失败: ${err}` }
    }
    return { ok: true }
  }
})

module.exports = {
  sanitizeTarget,
  sanitizePort,
  killTree,
  resolveProjectFile,
  resolveToolFile,
  readApiKey,
  runPsScript,
  deepseekChat,
  registerNetworkCommand,
  buildNetworkCommand,
  registerExternalTool,
  registerDomainScript,
  loadPsScript
}
