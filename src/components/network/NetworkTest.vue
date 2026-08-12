<template>
  <div class="module">
    <div class="module-title">连通性测试</div>

    <!-- Ping / Tracert 连通性测试 -->
    <div class="group">
      <div class="group-label">Ping / Tracert 网络连通性测试</div>
      <div class="tool-row">
        <input
          v-model="target"
          class="target-input"
          placeholder="请输入 IP 地址或域名，如 172.16.101.206 或 baidu.com"
          @keyup.enter="run('ping')"
        />
        <!-- Ping 测试：运行中显示「⏹ 停止」按钮，可中途停止 -->
        <button v-if="busy !== 'ping'" class="btn primary" :disabled="!!busy" @click="run('ping')">
          Ping 测试
        </button>
        <button v-else class="btn stop" @click="stopCurrent()">⏹ 停止</button>

        <!-- 持续 Ping：一直 ping 下去，直到点击停止 -->
        <button v-if="busy !== 'ping-t'" class="btn" :disabled="!!busy" @click="run('ping-t')">
          持续 Ping
        </button>
        <button v-else class="btn stop" @click="stopCurrent()">⏹ 停止</button>

        <!-- Tracert 测试：运行中显示「⏹ 停止」按钮，可中途停止 -->
        <button v-if="busy !== 'tracert'" class="btn" :disabled="!!busy" @click="run('tracert')">
          Tracert 测试
        </button>
        <button v-else class="btn stop" @click="stopCurrent()">⏹ 停止</button>
      </div>
    </div>

    <div class="result-box" ref="resultBox">
      <pre class="result-text">{{ result || '等待执行…\n输入目标后点击 Ping 或 Tracert' }}</pre>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, nextTick, onMounted, onUnmounted } from 'vue'

const target = ref('')
const busy = ref('')          // '' = 空闲 | 'ping' | 'ping-t' | 'tracert'
const result = ref('')
const resultBox = ref(null)

let stoppedByUser = false    // 本次运行是否由用户手动停止（用于区分正常结束/超时/手动停止）

let unsubOutput = null
let unsubDone = null

/** 追加原始输出并自动滚动到底部 */
function appendRaw(chunk) {
  result.value += chunk
  nextTick(() => {
    if (resultBox.value) {
      resultBox.value.scrollTop = resultBox.value.scrollHeight
    }
  })
}

// 只注册一次监听（组件挂载时），避免重复执行导致输出叠加
onMounted(() => {
  if (!api) return
  unsubOutput = api.onNetworkOutput(({ line }) => {
    if (busy.value) appendRaw(line)   // 实时追加，原样显示
  })
  unsubDone = api.onNetworkDone(({ code }) => {
    if (busy.value) {
      // 手动停止（Ping/持续 Ping/Tracert 都支持）：非零退出码 + stoppedByUser 标记
      if (stoppedByUser) {
        const name = busy.value === 'ping-t' ? '持续 Ping' : busy.value === 'ping' ? 'Ping' : 'Tracert'
        appendRaw(`\n⏹ ${name}已停止\n`)
      } else if (busy.value === 'ping-t') {
        // 持续 Ping 正常只会因手动停止而结束，单独提示，不显示成报错
        appendRaw('\n⏹ 持续 Ping 已停止\n')
      } else {
        appendRaw('\n' + (code === 0 ? '✅ 执行完成' : '⚠️ 执行结束（非零退出码）') + '\n')
      }
      stoppedByUser = false
      busy.value = ''
    }
  })
})

// 组件销毁时解绑监听，防止泄漏
onUnmounted(() => {
  unsubOutput?.()
  unsubDone?.()
})

async function run(tool) {
  if (busy.value) return                       // 正在执行时忽略重复点击
  if (!api) {
    result.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  if (!target.value.trim()) {
    result.value = '请输入 IP 地址或域名'
    return
  }

  const arg = target.value.trim()
  busy.value = tool
  if (tool === 'ping-t') {
    result.value = `> 持续 Ping ${arg}（一直 ping，点击「⏹ 停止」结束）\n`  // 清空并显示命令头
  } else {
    const name = tool === 'ping' ? 'Ping' : 'Tracert'
    result.value = `> ${name} ${arg}（点击「⏹ 停止」可中途停止）\n`  // 清空并显示命令头
  }
  await api.runNetworkTool(tool, arg)
}

/** 停止当前运行的工具（Ping / 持续 Ping / Tracert 通用）
 * 主进程 killTree 杀进程树，close 事件会推送 network-done 收尾 */
async function stopCurrent() {
  if (!busy.value) return
  const tool = busy.value
  stoppedByUser = true
  if (!api || !api.stopNetworkTool) {
    // 旧版 preload 无停止通道：直接清 busy（进程会在组件销毁/超时后被清理）
    busy.value = ''
    appendRaw('\n⏹ 已停止\n')
    return
  }
  await api.stopNetworkTool(tool)
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.tool-row { display: flex; gap: 10px; }
.target-input {
  flex: 1;
  height: 38px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  padding: 0 12px;
  font-size: 14px;
  outline: none;
  transition: border-color .15s;
}
.target-input:focus { border-color: #2563eb; }
.btn {
  flex-shrink: 0;
  height: 38px;
  padding: 0 20px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #ffffff;
  color: #374151;
  font-size: 14px;
  cursor: pointer;
  transition: all .15s;
}

/* 结果区：铺满剩余空间，内部自动滚动，页面整体不滚动 */
.result-box {
  flex: 1;
  min-height: 0;
  margin-top: 6px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 14px;
  overflow: auto;
}

</style>
