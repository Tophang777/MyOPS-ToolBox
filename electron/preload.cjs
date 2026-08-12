const { contextBridge, ipcRenderer } = require('electron')

contextBridge.exposeInMainWorld('api', {
  // 网络工具：tool = 'ping' | 'ping-t' | 'tracert' | 'netstat' | 'route'（netstat 的 target 传端口号，空字符串 = 所有端口；route 不传）
  runNetworkTool: (tool, target) => ipcRenderer.invoke('run-network-tool', { tool, target }),

  // 停止正在运行的网络工具（主要用于手动停止持续 Ping）
  stopNetworkTool: (tool) => ipcRenderer.invoke('stop-network-tool', { tool }),

  // 流式输出监听（返回解绑函数，组件销毁时调用，防止重复监听）
  onNetworkOutput: (callback) => {
    const handler = (_e, data) => callback(data)
    ipcRenderer.on('network-output', handler)
    return () => ipcRenderer.removeListener('network-output', handler)
  },
  onNetworkDone: (callback) => {
    const handler = (_e, data) => callback(data)
    ipcRenderer.on('network-done', handler)
    return () => ipcRenderer.removeListener('network-done', handler)
  },

  // Linux 命令查询（DeepSeek，API Key 由主进程自动读取本地文件）
  queryLinuxCommand: (question) => ipcRenderer.invoke('linux-query', { question }),

  // 命令查询（DeepSeek）：type = 'linux' | 'huawei-switch' | 'huawei-router'（API Key 自动读取）
  queryCommand: (type, question) => ipcRenderer.invoke('command-query', { type, question }),

  // 域控工具：打开本地 PowerShell 脚本（脚本自带窗口，无需传参）
  openDomainScript: (action) => ipcRenderer.invoke('open-domain-script', { action }),

  // 外部工具：启动项目内自带的外部程序（exe），如蓝屏文件检查
  openExternalTool: (action) => ipcRenderer.invoke('open-external-tool', { action }),

  // 系统信息（主页）：采集 CPU/内存/磁盘/系统版本/机器序列号
  getSystemInfo: () => ipcRenderer.invoke('system-info'),

  // 系统激活状态检查（检查工具）
  checkActivation: () => ipcRenderer.invoke('check-activation'),

  // 一键健康体检（检查工具）：CPU/内存/磁盘/服务/日志/激活汇总评级
  healthCheck: () => ipcRenderer.invoke('health-check'),

  // 事件日志错误检查（检查工具）：最近 24h 错误/严重事件
  getEventLogs: () => ipcRenderer.invoke('event-log-check'),

  // 设备管理器问题检查（检查工具）：黄色感叹号设备列表
  getDeviceIssues: () => ipcRenderer.invoke('device-issues-check'),

  // 计算工具：MD5 哈希（主进程 crypto 计算）
  md5Hash: (text) => ipcRenderer.invoke('md5-hash', { text }),

  // 内网设备扫描：扫描当前内网在线主机（IP/主机名/MAC）
  scanLan: () => ipcRenderer.invoke('lan-scan'),

  // 文件校验器：主进程弹文件选择框并计算 MD5/SHA1/SHA256
  checksumFile: (algorithm) => ipcRenderer.invoke('file-checksum', { algorithm }),

  // 端口通断测试（TCP 探测）：host + ports（逗号分隔多个）
  probePort: (host, ports, timeout) => ipcRenderer.invoke('port-probe', { host, ports, timeout }),

  // DNS 解析查询：domain + server（可选指定 DNS 服务器）+ types（可选记录类型数组）
  // 注意：types 若传 Vue 响应式数组（Proxy）会导致 IPC 克隆失败，这里统一转成普通字符串数组兜底
  queryDns: (domain, server, types) => ipcRenderer.invoke('dns-query', {
    domain,
    server,
    types: Array.isArray(types) ? types.map(t => String(t)) : types
  }),

  // HTTP 站点检测：urls（多行文本）
  checkHttp: (urls) => ipcRenderer.invoke('http-check', { urls }),

  // 网络连接统计：按状态/进程聚合当前 TCP 连接
  getConnStats: () => ipcRenderer.invoke('conn-stats'),

  // hosts 管理：action = read | write | restore | list-backups
  hostsAction: (action, content, backupName) => ipcRenderer.invoke('hosts-action', { action, content, backupName }),

  // 公网 IP 查询
  getPublicIp: () => ipcRenderer.invoke('public-ip'),

  // 远程桌面连接：host + username + port + fullscreen
  rdpConnect: (host, username, port, fullscreen) => ipcRenderer.invoke('rdp-connect', { host, username, port, fullscreen }),

  // 功能工具独立窗口：点击非直启卡片时在主界面外打开对应功能窗口（可拖动、脱离主界面、支持多开）
  // size 可选：{ width, height }，由前端注册中心 modules.js 提供，缺省用默认 960x720
  openToolWindow: (id, title, size) => ipcRenderer.invoke('open-tool-window', { id, title, size }),

  // 批量 Ping 列表：targets（多行文本，每行一个 IP/域名）
  batchPing: (targets) => ipcRenderer.invoke('batch-ping', { targets }),

  // 共享文件夹检查：列出本机所有共享及权限
  getShareFolders: () => ipcRenderer.invoke('share-folders'),

  // 域用户信息查询：username（域用户名）
  queryDomainUser: (username) => ipcRenderer.invoke('domain-user-info', { username })
})
