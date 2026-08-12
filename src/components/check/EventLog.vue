<template>
  <div class="module">
    <div class="module-title">事件日志错误检查</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">最近 24 小时 System + Application 日志中的错误/严重事件</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '查询中…' : '查询错误事件' }}
        </button>
        <span v-if="info" class="check-time">共 {{ info.total }} 条 · 上次查询：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在读取事件日志…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 空结果 -->
    <div v-else-if="info && !info.events.length" class="state-box">
      <div class="state-text">✅ 最近 24 小时没有错误/严重事件</div>
    </div>

    <!-- 事件列表 -->
    <div v-else-if="info" class="evt-list">
      <div v-for="(e, idx) in info.events" :key="idx" class="evt-item">
        <div class="evt-head">
          <span class="evt-badge" :class="e.levelId === 1 ? 'badge-crit' : 'badge-err'">{{ e.level }}</span>
          <span class="evt-time mono">{{ e.time }}</span>
          <span class="evt-log">{{ e.log }}</span>
          <span class="evt-src">{{ e.source }}</span>
          <span class="evt-id mono">ID {{ e.eventId }}</span>
        </div>
        <div class="evt-msg">{{ e.message || '（无描述）' }}</div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { useAsyncState } from '../../composables/useAsyncState'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.getEventLogs(),
  {
    auto: true,
    errorPrefix: '查询'
  }
)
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

/* 加载/错误/空状态：占满剩余空间居中 */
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

/* 事件列表：超出自动滚动 */
.evt-list {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 10px;
  padding-right: 6px;
}
.evt-item {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 12px 14px;
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.evt-head {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
}
.evt-badge {
  flex-shrink: 0;
  font-size: 12px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
}
.badge-crit { background: #fecaca; color: #b91c1c; }
.badge-err { background: #fee2e2; color: #dc2626; }
.evt-time { font-size: 12px; color: #6b7280; }
.evt-log {
  font-size: 12px;
  color: #374151;
  background: #eef0f3;
  padding: 1px 8px;
  border-radius: 4px;
}
.evt-src {
  flex: 1;
  min-width: 0;
  font-size: 12px;
  color: #374151;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.evt-id { font-size: 12px; color: #6b7280; }
.evt-msg {
  font-size: 13px;
  color: #1f2937;
  line-height: 1.6;
  word-break: break-all;
}
.mono { font-family: Consolas, Menlo, "Courier New", monospace; }
</style>
