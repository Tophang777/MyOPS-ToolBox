<template>
  <div class="module">
    <div class="module-title">{{ meta.title }}</div>
    <div class="tool-row">
      <input
        v-model="question"
        class="target-input"
        :placeholder="meta.placeholder"
        @keyup.enter="query"
      />
      <button class="btn primary" :disabled="loading" @click="query">
        {{ loading ? '查询中…' : '查询命令' }}
      </button>
    </div>
    <div class="tool-row hint-row">
      <span class="key-hint">🔑 API Key 自动读取项目根目录的 deepseek_api_key.token</span>
    </div>
    <div class="result-box">
      <pre class="result-text">{{ result || meta.hint }}</pre>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, computed } from 'vue'

/* ===== 设备类型元数据：type = 'huawei-switch' | 'huawei-router' | 'windows' | 'cisco-switch' | 'cisco-router' | 'ruijie-switch' | 'ruijie-router' =====
 * 以后想加新设备（如华为防火墙、思科），在这里加一项即可
 */
const DEVICE_META = {
  'huawei-switch': {
    title: '华为交换机命令查询',
    placeholder: '描述你的需求，如：查看端口状态、配置 VLAN、查看 MAC 表',
    hint: '输入需求后点击「查询命令」，将返回最合适的华为交换机命令'
  },
  'huawei-router': {
    title: '华为路由器命令查询',
    placeholder: '描述你的需求，如：配置静态路由、查看路由表、配置接口 IP',
    hint: '输入需求后点击「查询命令」，将返回最合适的华为路由器命令'
  },
  windows: {
    title: 'Windows 命令查询',
    placeholder: '描述你的需求，如：查看端口占用、查看开机启动项、批量重命名文件',
    hint: '输入需求后点击「查询命令」，将返回最合适的 Windows 命令'
  },
  'cisco-switch': {
    title: '思科交换机命令查询',
    placeholder: '描述你的需求，如：查看端口状态、配置 VLAN、查看 MAC 地址表',
    hint: '输入需求后点击「查询命令」，将返回最合适的思科交换机命令'
  },
  'cisco-router': {
    title: '思科路由器命令查询',
    placeholder: '描述你的需求，如：配置静态路由、查看路由表、配置接口 IP',
    hint: '输入需求后点击「查询命令」，将返回最合适的思科路由器命令'
  },
  'ruijie-switch': {
    title: '锐捷交换机命令查询',
    placeholder: '描述你的需求，如：查看端口状态、配置 VLAN、查看 MAC 地址表',
    hint: '输入需求后点击「查询命令」，将返回最合适的锐捷交换机命令'
  },
  'ruijie-router': {
    title: '锐捷路由器命令查询',
    placeholder: '描述你的需求，如：配置静态路由、查看路由表、配置接口 IP',
    hint: '输入需求后点击「查询命令」，将返回最合适的锐捷路由器命令'
  }
}

const props = defineProps({
  type: { type: String, required: true }
})

const meta = computed(() => DEVICE_META[props.type] || DEVICE_META['huawei-switch'])

const question = ref('')
const loading = ref(false)
const result = ref('')

async function query() {
  if (!question.value.trim()) {
    result.value = '请输入需求描述'
    return
  }
  if (!api) {
    result.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  loading.value = true
  result.value = '正在查询…'
  const res = await api.queryCommand(props.type, question.value.trim())
  result.value = res.ok ? res.content : `❌ ${res.error}`
  loading.value = false
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; }
.module-title { font-size: 16px; font-weight: 600; margin-bottom: 16px; color: #111827; }
.tool-row { display: flex; gap: 10px; }
.key-row { margin-top: 10px; }
.hint-row { margin-top: 10px; }
.key-hint {
  font-size: 12px;
  color: #6b7280;
  background: #f8fafc;
  border: 1px dashed #d1d5db;
  border-radius: 6px;
  padding: 8px 12px;
  line-height: 1.6;
}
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

.result-box {
  flex: 1;
  min-height: 0;
  margin-top: 14px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 14px;
  overflow: auto;
}

</style>
