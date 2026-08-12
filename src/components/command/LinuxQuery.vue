<template>
  <div class="module">
    <div class="module-title">Linux 命令查询</div>
    <div class="tool-row">
      <input
        v-model="question"
        class="target-input"
        placeholder="描述你的需求，如：查看磁盘使用率、统计日志行数"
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
      <pre class="result-text">{{ result || '输入需求后点击「查询命令」，将返回最合适的 Linux 命令' }}</pre>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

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
  const res = await api.queryLinuxCommand(question.value.trim())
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
