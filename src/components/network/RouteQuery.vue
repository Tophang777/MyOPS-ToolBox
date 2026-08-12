<template>
  <div class="module">
    <div class="module-title">路由表查询</div>

    <!-- 路由表查询 -->
    <div class="group">
      <div class="group-label">查询本机当前路由表（Windows）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="!!busy" @click="run()">
          {{ busy === 'route' ? '查询中…' : '查询路由表' }}
        </button>
      </div>
    </div>

    <div class="result-box" ref="resultBox">
      <pre class="result-text">{{ result || '等待执行…\n点击「查询路由表」查看本机路由信息' }}</pre>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, nextTick, onMounted, onUnmounted } from 'vue'

const busy = ref('')          // '' = 空闲 | 'route'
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

  busy.value = 'route'
  result.value = '> 查询路由表\n'              // 清空并显示命令头
  await api.runNetworkTool('route', '')
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.tool-row { display: flex; gap: 10px; }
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
