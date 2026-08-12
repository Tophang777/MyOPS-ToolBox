<template>
  <div class="module">
    <div class="module-title">一键健康体检</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">对系统关键状态进行体检，一键生成健康报告</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '体检中…' : '开始体检' }}
        </button>
        <span v-if="refreshedAt" class="check-time">上次体检：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在体检：CPU / 内存 / 磁盘 / 服务 / 日志 / 激活…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 体检结果 -->
    <div v-else-if="info" class="result">
      <!-- 总体评级 -->
      <div class="overall" :class="'overall-' + info.overall">
        <div class="overall-icon">{{ overallIcon }}</div>
        <div class="overall-text">
          <div class="overall-title">{{ overallTitle }}</div>
          <div class="overall-sub">
            正常 {{ info.summary.ok }} 项 · 警告 {{ info.summary.warn }} 项 · 异常 {{ info.summary.bad }} 项
          </div>
        </div>
      </div>

      <!-- 各项体检条目 -->
      <div class="hc-list">
        <div v-for="it in info.items" :key="it.key" class="hc-item">
          <span class="hc-badge" :class="'badge-' + it.status">{{ badgeText(it.status) }}</span>
          <span class="hc-name">{{ it.name }}</span>
          <span class="hc-detail">{{ it.detail }}</span>
        </div>
      </div>

      <!-- 磁盘明细（有磁盘时展示） -->
      <div v-if="info.details && info.details.disks && info.details.disks.length" class="detail-block">
        <div class="detail-title">磁盘明细</div>
        <div class="dev-table">
          <table>
            <thead>
              <tr>
                <th>盘符</th>
                <th>总容量</th>
                <th>可用</th>
                <th>使用率</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="d in info.details.disks" :key="d.device">
                <td class="mono">{{ d.device }}</td>
                <td class="mono">{{ d.sizeGb }} GB</td>
                <td class="mono">{{ d.freeGb }} GB</td>
                <td>
                  <span class="hc-badge" :class="d.usedPct >= 90 ? 'badge-bad' : (d.usedPct >= 70 ? 'badge-warn' : 'badge-ok')">{{ d.usedPct }}%</span>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <!-- 异常服务明细（有异常时展示） -->
      <div v-if="info.details && info.details.services && info.details.services.length" class="detail-block">
        <div class="detail-title">未运行的自动启动服务</div>
        <div class="svc-list">
          <div v-for="s in info.details.services" :key="s.name" class="svc-item">
            <span class="svc-name">{{ s.displayName || s.name }}</span>
            <span class="svc-state">{{ s.state }}</span>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { computed } from 'vue'
import { useAsyncState } from '../../composables/useAsyncState'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.healthCheck(),
  {
    auto: true,
    errorPrefix: '体检'
  }
)

const overallIcon = computed(() => {
  if (!info.value) return ''
  if (info.value.overall === 'ok') return '✅'
  if (info.value.overall === 'warn') return '⚠️'
  return '❌'
})
const overallTitle = computed(() => {
  if (!info.value) return ''
  if (info.value.overall === 'ok') return '体检通过'
  if (info.value.overall === 'warn') return '存在警告项'
  return '发现问题项'
})

function badgeText(s) {
  if (s === 'ok') return '正常'
  if (s === 'warn') return '警告'
  return '异常'
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }
.module-title { font-size: 16px; font-weight: 600; margin-bottom: 14px; color: #111827; }
.group { margin-bottom: 12px; flex-shrink: 0; }
.group-label {
  font-size: 12px;
  color: #6b7280;
  margin-bottom: 6px;
  font-weight: 500;
}
.tool-row { display: flex; align-items: center; gap: 12px; }
.check-time { font-size: 12px; color: #9ca3af; }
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
.btn:hover:not(:disabled) { border-color: #2563eb; color: #2563eb; }
.btn.primary { background: #2563eb; border-color: #2563eb; color: #ffffff; }
.btn.primary:hover:not(:disabled) { background: #1d4ed8; }
.btn:disabled { opacity: .5; cursor: not-allowed; }

/* 加载/错误状态：占满剩余空间居中 */
.state-box {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 14px;
}
.state-text { font-size: 13px; color: #9ca3af; }
.state-text.error { color: #dc2626; }
.spinner {
  width: 32px;
  height: 32px;
  border: 3px solid #e5e7eb;
  border-top-color: #2563eb;
  border-radius: 50%;
  animation: spin .8s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg); } }

/* 结果区：超出自动滚动 */
.result {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 14px;
  padding-right: 6px;
}

/* 总体评级 */
.overall {
  display: flex;
  align-items: center;
  gap: 14px;
  border: 1px solid #e2e8f0;
  border-radius: 10px;
  padding: 16px 20px;
}
.overall-ok { background: #f0fdf4; }
.overall-warn { background: #fffbeb; }
.overall-bad { background: #fef2f2; }
.overall-icon { font-size: 34px; line-height: 1; }
.overall-title { font-size: 17px; font-weight: 700; color: #111827; }
.overall-sub { font-size: 12px; color: #6b7280; margin-top: 4px; }

/* 体检条目 */
.hc-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.hc-item {
  display: flex;
  align-items: center;
  gap: 12px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px 14px;
}
.hc-badge {
  flex-shrink: 0;
  font-size: 12px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
}
.badge-ok { background: #dcfce7; color: #16a34a; }
.badge-warn { background: #fef3c7; color: #d97706; }
.badge-bad { background: #fee2e2; color: #dc2626; }
.hc-name {
  flex-shrink: 0;
  width: 130px;
  font-size: 13px;
  font-weight: 600;
  color: #374151;
}
.hc-detail {
  flex: 1;
  min-width: 0;
  font-size: 13px;
  color: #1f2937;
  word-break: break-all;
}

/* 明细块 */
.detail-block {
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 12px 14px;
  background: #ffffff;
}
.detail-title {
  font-size: 13px;
  font-weight: 600;
  color: #374151;
  margin-bottom: 10px;
}
.dev-table { overflow-x: auto; }
.dev-table table {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}
.dev-table th {
  text-align: left;
  padding: 8px 10px;
  background: #f8fafc;
  color: #6b7280;
  font-weight: 500;
  border-bottom: 1px solid #e2e8f0;
  white-space: nowrap;
}
.dev-table td {
  padding: 7px 10px;
  border-bottom: 1px solid #eef0f3;
  color: #1f2937;
}
.dev-table tbody tr:hover { background: #f8fafc; }
.mono { font-family: Consolas, Menlo, "Courier New", monospace; font-size: 12.5px; }
.svc-list { display: flex; flex-direction: column; gap: 6px; }
.svc-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  font-size: 13px;
  padding: 6px 10px;
  background: #f8fafc;
  border-radius: 6px;
}
.svc-name { color: #1f2937; word-break: break-all; }
.svc-state {
  flex-shrink: 0;
  font-size: 12px;
  font-weight: 600;
  color: #d97706;
}
</style>
