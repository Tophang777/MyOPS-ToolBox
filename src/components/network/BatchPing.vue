<template>
  <div class="module">
    <div class="module-title">批量 Ping 列表</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">每行一个 IP 或域名（最多 50 个），并发探测连通性与丢包率</div>
      <div class="target-box">
        <textarea
          class="target-input"
          v-model="targets"
          placeholder="例如：&#10;192.168.1.1&#10;192.168.1.10&#10;www.baidu.com&#10;10.10.10.2"
          :disabled="loading"
        ></textarea>
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '探测中…' : '🚀 批量 Ping' }}
        </button>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在并发探测（每目标 4 次，最多约 5 秒）…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="net-info">
        <span class="net-item">目标：<b>{{ info.total }}</b> 个</span>
        <span class="net-item">在线：<b class="num-on">{{ info.online }}</b> 个</span>
        <span class="net-item">离线：<b class="num-off">{{ info.total - info.online }}</b> 个</span>
        <span class="net-item">每次探测 <b>4</b> 包</span>
        <button class="btn mini" @click="copyResult()">📋 复制结果</button>
      </div>
      <div class="table-wrap">
        <table class="dev-table">
          <thead>
            <tr>
              <th style="width: 30%">目标</th>
              <th style="width: 100px">状态</th>
              <th style="width: 80px">丢包率</th>
              <th style="width: 90px">平均</th>
              <th style="width: 80px">最小</th>
              <th>最大</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="r in info.results" :key="r.host">
              <td class="mono">{{ r.host }}</td>
              <td>
                <span class="badge" :class="r.ok ? 'badge-on' : 'badge-off'">
                  {{ r.ok ? '🟢 在线' : '🔴 离线' }}
                </span>
              </td>
              <td class="mono" :class="r.lostPct > 0 ? 'txt-warn' : ''">{{ r.lostPct }}%</td>
              <td class="mono">{{ r.ok ? r.avgMs + ' ms' : '—' }}</td>
              <td class="mono">{{ r.ok ? r.minMs + ' ms' : '—' }}</td>
              <td class="mono">{{ r.ok ? r.maxMs + ' ms' : '—' }}</td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="table-foot">
        🟢 在线 = 至少 1 个包响应；丢包率 > 0 表示有丢包（黄色提醒）；全部超时为离线
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

const targets = ref('')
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
    const res = await api.batchPing(targets.value)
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

function copyResult() {
  if (!info.value) return
  const lines = info.value.results.map(r => {
    const st = r.ok ? '在线' : '离线'
    const avg = r.ok ? r.avgMs + 'ms' : '-'
    return `${r.host}\t${st}\t丢包 ${r.lostPct}%\t平均 ${avg}`
  })
  const text = ['目标\t状态\t丢包率\t平均延迟', ...lines].join('\n')
  const ta = document.createElement('textarea')
  ta.value = text
  document.body.appendChild(ta)
  ta.select()
  document.execCommand('copy')
  document.body.removeChild(ta)
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.target-box { display: flex; gap: 10px; align-items: stretch; }
.target-input {
  flex: 1;
  min-width: 0;
  height: 88px;
  padding: 10px 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-family: Consolas, Menlo, monospace;
  font-size: 13px;
  color: #1f2937;
  resize: none;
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

.btn.mini {
  height: 28px;
  padding: 0 12px;
  font-size: 12px;
  border-radius: 6px;
}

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
.net-info {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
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
.num-on { color: #16a34a; }
.num-off { color: #dc2626; }
.mono { font-family: Consolas, Menlo, monospace; font-size: 12.5px; }
.txt-warn { color: #d97706; font-weight: 600; }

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
