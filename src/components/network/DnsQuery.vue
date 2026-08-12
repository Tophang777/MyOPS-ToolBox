<template>
  <div class="module">
    <div class="module-title">DNS 解析查询</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">查询域名的 A / AAAA / CNAME / MX / NS / TXT 记录，可指定 DNS 服务器</div>
      <div class="form-row">
        <input class="input domain" v-model="domain" placeholder="域名，如 www.example.com" @keyup.enter="load()" />
        <input class="input server" v-model="server" placeholder="DNS 服务器（留空用系统默认）如 192.168.1.1" @keyup.enter="load()" />
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '查询中…' : '🔍 查询' }}
        </button>
      </div>
      <div class="chk-row">
        <label v-for="t in recordTypes" :key="t" class="chk">
          <input type="checkbox" :value="t" v-model="selectedTypes" />
          {{ t }}
        </label>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在解析 DNS 记录…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="net-info">
        <span class="net-item">域名：<b class="mono">{{ info.domain }}</b></span>
        <span class="net-item">DNS 服务器：<b class="mono">{{ info.server }}</b></span>
      </div>
      <div class="rec-list">
        <div v-for="(r, idx) in info.records" :key="idx" class="rec-card">
          <div class="rec-head">
            <span class="rec-type">{{ r.type }}</span>
            <span v-if="r.error" class="rec-err">{{ r.error }}</span>
            <span v-else class="rec-count">{{ r.values.length }} 条</span>
          </div>
          <ul v-if="r.values && r.values.length" class="rec-values">
            <li v-for="(v, i) in r.values" :key="i" class="mono">{{ v }}</li>
          </ul>
          <div v-else-if="!r.error" class="rec-empty">无记录</div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

const recordTypes = ['A', 'AAAA', 'CNAME', 'MX', 'NS', 'TXT']
const domain = ref('')
const server = ref('')
const selectedTypes = ref([...recordTypes])
const info = ref(null)
const loading = ref(false)
const error = ref('')

async function load() {
  if (loading.value) return
  if (!api) {
    error.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  loading.value = true
  error.value = ''
  info.value = null
  try {
    // 关键：selectedTypes.value 是 Vue 响应式数组（reactive Proxy），Proxy 无法通过
    // Electron IPC 的结构化克隆（会报 An object could not be cloned），必须展开成普通数组再传
    const res = await api.queryDns(domain.value, server.value, [...selectedTypes.value])
    if (res && res.ok) {
      info.value = res.data
    } else {
      error.value = (res && res.error) || '查询失败'
    }
  } catch (e) {
    error.value = `查询异常: ${e.message}`
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.form-row { display: flex; gap: 10px; }
.input {
  height: 38px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  color: #1f2937;
  outline: none;
  transition: border-color .15s;
}
.input:focus { border-color: #2563eb; }
.input.domain { flex: 1.2; min-width: 0; }
.input.server { flex: 1.4; min-width: 0; }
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

.chk-row {
  display: flex;
  gap: 14px;
  margin-top: 10px;
  flex-wrap: wrap;
}
.chk {
  display: flex;
  align-items: center;
  gap: 5px;
  font-size: 13px;
  color: #374151;
  cursor: pointer;
}

.net-info {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 20px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px 16px;
  margin-bottom: 12px;
  font-size: 13px;
  color: #374151;
}
.net-item b { font-weight: 600; color: #111827; }
.mono { font-family: Consolas, Menlo, monospace; font-size: 12.5px; }

.state-box {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 14px;
}


.result-wrap { flex: 1; min-height: 0; display: flex; flex-direction: column; }
.rec-list {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 10px;
  padding-right: 6px;
}
.rec-card {
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  padding: 12px 16px;
}
.rec-head {
  display: flex;
  align-items: center;
  gap: 10px;
  padding-bottom: 8px;
  border-bottom: 1px solid #eef0f3;
}
.rec-type {
  font-size: 13px;
  font-weight: 700;
  color: #2563eb;
  background: #eaf1ff;
  padding: 2px 10px;
  border-radius: 4px;
}
.rec-count { font-size: 12px; color: #9ca3af; }
.rec-err { font-size: 12px; color: #d97706; }
.rec-values {
  margin: 8px 0 0;
  padding-left: 18px;
  font-size: 13px;
  color: #1f2937;
  line-height: 1.9;
}
.rec-values li { word-break: break-all; }
.rec-empty { font-size: 12px; color: #9ca3af; padding-top: 8px; }
</style>
