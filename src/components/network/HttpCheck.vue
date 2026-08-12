<template>
  <div class="module">
    <div class="module-title">HTTP 站点检测</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">检测站点连通性：状态码 / 响应耗时 / 重定向链 / 服务器信息（最多 10 个，每行一个）</div>
      <textarea class="input urls" v-model="urls" rows="3" placeholder="https://www.example.com&#10;http://192.168.1.10:8080" @keydown.ctrl.enter.prevent="load()"></textarea>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '检测中…' : '🔍 开始检测' }}
        </button>
        <span class="check-time">Ctrl + Enter 快速检测</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在检测站点…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="net-info">
        <span class="net-item">检测站点：<b>{{ info.total }}</b> 个</span>
        <span class="net-item">正常（2xx/3xx）：<b class="num-on">{{ info.okCount }}</b> 个</span>
      </div>
      <div class="table-wrap">
        <table class="dev-table">
          <thead>
            <tr>
              <th style="width: 110px">状态码</th>
              <th style="width: 100px">耗时</th>
              <th>站点</th>
              <th>最终地址 / 说明</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(r, idx) in info.results" :key="idx">
              <td>
                <span class="badge" :class="statusClass(r)">
                  {{ r.ok && r.status ? r.status : '—' }}
                </span>
              </td>
              <td class="mono">{{ r.ms != null ? r.ms + ' ms' : '—' }}</td>
              <td class="url-cell">{{ r.url }}</td>
              <td class="err-cell">
                <template v-if="r.ok">
                  {{ r.finalUrl !== r.url ? '→ ' + r.finalUrl : '正常响应' }}
                  <span v-if="r.headers && r.headers.server">（{{ r.headers.server }}）</span>
                </template>
                <template v-else>{{ r.error }}</template>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="table-foot">
        状态码 2xx/3xx = 正常；4xx/5xx = 服务可达但返回错误；无状态码 = 连接失败/超时
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

const urls = ref('')
const info = ref(null)
const loading = ref(false)
const error = ref('')

function statusClass(r) {
  if (!r.ok || !r.status) return 'badge-off'
  if (r.status >= 200 && r.status < 400) return 'badge-on'
  if (r.status >= 400 && r.status < 500) return 'badge-warn'
  return 'badge-off'
}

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
    const res = await api.checkHttp(urls.value)
    if (res && res.ok) {
      info.value = res.data
    } else {
      error.value = (res && res.error) || '检测失败'
    }
  } catch (e) {
    error.value = `检测异常: ${e.message}`
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.input {
  width: 100%;
  padding: 10px 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  font-family: Consolas, Menlo, monospace;
  color: #1f2937;
  outline: none;
  resize: vertical;
  box-sizing: border-box;
  transition: border-color .15s;
}
.input:focus { border-color: #2563eb; }
.tool-row { display: flex; align-items: center; gap: 12px; margin-top: 10px; }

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
.num-on { color: #2563eb; }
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
.table-wrap {
  flex: 1;
  min-height: 0;
  overflow: auto;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #ffffff;
  padding-right: 6px;
}
.dev-table { width: 100%; border-collapse: collapse; font-size: 13px; }
.dev-table th {
  position: sticky;
  top: 0;
  background: #f8fafc;
  color: #6b7280;
  font-weight: 600;
  text-align: left;
  padding: 10px 12px;
  border-bottom: 1px solid #e5e7eb;
  white-space: nowrap;
  z-index: 1;
}
.dev-table td {
  padding: 9px 12px;
  border-bottom: 1px solid #f1f5f9;
  color: #1f2937;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  max-width: 260px;
}
.dev-table tbody tr:hover { background: #f8fafc; }
.dev-table tbody tr:last-child td { border-bottom: none; }
.url-cell { max-width: 260px; }
.err-cell { color: #6b7280; font-size: 12px; max-width: 300px; }
.badge {
  display: inline-block;
  font-size: 12px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
  white-space: nowrap;
}
.badge-on { background: #dcfce7; color: #16a34a; }
.badge-warn { background: #fef3c7; color: #d97706; }
.badge-off { background: #fee2e2; color: #dc2626; }

</style>
