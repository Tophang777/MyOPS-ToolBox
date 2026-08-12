<template>
  <div class="module">
    <div class="module-title">端口占用查询</div>

    <!-- 端口占用查询（所有端口 / 指定端口） -->
    <div class="group">
      <div class="group-label">查询本机端口占用（Windows）</div>
      <div class="tool-row">
        <select v-model="portMode" class="select-input" :disabled="!!busy">
          <option value="all">所有端口</option>
          <option value="specific">指定端口</option>
        </select>
        <input
          v-model="port"
          class="target-input"
          :class="{ 'input-disabled': portMode === 'all' }"
          :disabled="portMode === 'all' || !!busy"
          placeholder="端口号，如 8080"
          @keyup.enter="run()"
        />
        <button class="btn primary" :disabled="!!busy" @click="run()">
          {{ busy === 'netstat' ? '查询中…' : '查询端口占用' }}
        </button>
      </div>
    </div>

    <div class="result-box" ref="resultBox">
      <pre class="result-text">{{ result || '等待执行…\n选择「所有端口」或输入端口号后点击查询' }}</pre>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, nextTick, onMounted, onUnmounted } from 'vue'

const portMode = ref('all')   // 'all' = 所有端口 | 'specific' = 指定端口
const port = ref('')
const busy = ref('')          // '' = 空闲 | 'netstat'
const result = ref('')
const resultBox = ref(null)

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
      appendRaw('\n' + (code === 0 ? '✅ 执行完成' : '⚠️ 执行结束（非零退出码）') + '\n')
      busy.value = ''
    }
  })
})

// 组件销毁时解绑监听，防止泄漏
onUnmounted(() => {
  unsubOutput?.()
  unsubDone?.()
})

async function run() {
  if (busy.value) return                       // 正在执行时忽略重复点击
  if (!api) {
    result.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }

  // 整理参数 + 命令头提示
  let arg = ''
  let head = ''
  if (portMode.value === 'specific') {
    const p = port.value.trim()
    if (!p) {
      result.value = '请输入要查询的端口号'
      return
    }
    if (!/^\d+$/.test(p)) {
      result.value = '端口号格式非法（仅允许数字）'
      return
    }
    if (Number(p) < 1 || Number(p) > 65535) {
      result.value = '端口号范围应为 1-65535'
      return
    }
    arg = p
    head = `> 查询端口占用：${p}`
  } else {
    head = '> 查询所有端口占用'
  }

  busy.value = 'netstat'
  result.value = head + '\n'                   // 清空并显示命令头
  await api.runNetworkTool('netstat', arg)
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
.input-disabled { background: #f3f4f6; color: #9ca3af; }
.select-input {
  flex-shrink: 0;
  height: 38px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  padding: 0 10px;
  font-size: 14px;
  outline: none;
  background: #ffffff;
  color: #374151;
  cursor: pointer;
}
.select-input:focus { border-color: #2563eb; }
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
