<template>
  <div class="module">
    <div class="module-title">端口通断测试</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">测试远程服务器的 TCP 端口是否放通（防火墙策略验证、排障）</div>
      <div class="form-row">
        <input class="input host" v-model="host" placeholder="IP 或域名，如 192.168.1.10" @keyup.enter="load()" />
        <input class="input ports" v-model="ports" placeholder="端口，多个用逗号分隔，如 22,80,443" @keyup.enter="load()" />
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '探测中…' : '🔍 开始探测' }}
        </button>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在并发探测端口…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="net-info">
        <span class="net-item">目标：<b class="mono">{{ info.host }}</b></span>
        <span class="net-item">探测端口：<b>{{ info.total }}</b> 个</span>
        <span class="net-item">放通：<b class="num-on">{{ info.openCount }}</b> 个</span>
        <span class="net-item">超时：<b>{{ info.timeoutMs }}ms</b></span>
      </div>
      <div class="table-wrap">
        <table class="dev-table">
          <thead>
            <tr>
              <th style="width: 120px">端口</th>
              <th style="width: 130px">状态</th>
              <th>响应耗时</th>
              <th>说明</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in info.results" :key="r.port">
              <td class="mono">{{ r.port }}</td>
              <td>
                <span class="badge" :class="r.open ? 'badge-on' : 'badge-off'">
                  {{ r.open ? '🟢 通' : '🔴 不通' }}
                </span>
              </td>
              <td class="mono">{{ r.open ? r.ms + ' ms' : '—' }}</td>
              <td class="err-cell">{{ r.open ? '端口已放通' : (r.err || '连接被拒绝') }}</td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="table-foot">
        🟢 通 = TCP 连接成功；🔴 不通 = 超时或被拒绝（目标未开该端口 / 防火墙拦截）
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

const host = ref('')
const ports = ref('')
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
    const res = await api.probePort(host.value, ports.value, 3000)
    if (res && res.ok) {
      info.value = res.data
    } else {
      error.value = (res && res.error) || '探测失败'
    }
  } catch (e) {
    error.value = `探测异常: ${e.message}`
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
.input.host { flex: 1.4; min-width: 0; }
.input.ports { flex: 1; min-width: 0; }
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
.err-cell { color: #6b7280; font-size: 12px; }
.badge {
  display: inline-block;
  font-size: 12px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
  white-space: nowrap;
}
.badge-on { background: #dcfce7; color: #16a34a; }
.badge-off { background: #fee2e2; color: #dc2626; }

</style>
