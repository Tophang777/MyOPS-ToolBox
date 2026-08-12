<template>
  <div class="module">
    <div class="module-title">系统激活状态</div>

    <!-- 检查按钮 -->
    <div class="group">
      <div class="group-label">检查当前 Windows 系统的激活状态</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '检查中…' : '检查激活状态' }}
        </button>
        <span v-if="refreshedAt" class="check-time">上次检查：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在检查激活状态…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 空结果 -->
    <div v-else-if="info && (!info.licenses || !info.licenses.length)" class="state-box">
      <div class="state-text">未检测到 Windows 激活信息</div>
    </div>

    <!-- 结果列表 -->
    <div v-else-if="info" class="lic-list">
      <div v-for="(l, idx) in info.licenses" :key="idx" class="lic-card">
        <div class="lic-head">
          <span class="lic-name">{{ l.name || '未知产品' }}</span>
          <span class="lic-badge" :class="badgeClass(l.status)">{{ l.statusText }}</span>
        </div>
        <div class="lic-rows">
          <div class="info-row">
            <span class="k">产品密钥</span>
            <span class="v">{{ l.productKey ? '*****-' + l.productKey : '未获取到' }}</span>
          </div>
          <div class="info-row">
            <span class="k">宽限期剩余</span>
            <span class="v">{{ l.graceDays >= 0 ? l.graceDays + ' 天' : '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">安装 ID</span>
            <span class="v">{{ l.installId || '未获取到' }}</span>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { useAsyncState } from '../../composables/useAsyncState'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.checkActivation(),
  {
    auto: true,
    errorPrefix: '检查'
  }
)

/** 激活状态徽章配色：1=已激活(绿) 0=未授权(红) 其余宽限期/通知(橙) */
function badgeClass(status) {
  if (status === 1) return 'badge-ok'
  if (status === 0) return 'badge-bad'
  return 'badge-warn'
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

/* 加载/空/错误状态：占满剩余空间居中 */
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

/* 旋转加载圆环 */
.spinner {
  width: 32px;
  height: 32px;
  border: 3px solid #e5e7eb;
  border-top-color: #2563eb;
  border-radius: 50%;
  animation: spin .8s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg); } }

/* 授权产品卡片列表：超出自动滚动 */
.lic-list {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding-right: 6px;
}
.lic-card {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 14px 16px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.lic-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  padding-bottom: 10px;
  border-bottom: 1px solid #eef0f3;
}
.lic-name {
  font-size: 14px;
  font-weight: 600;
  color: #111827;
  word-break: break-all;
}
.lic-badge {
  flex-shrink: 0;
  font-size: 12px;
  font-weight: 600;
  padding: 3px 10px;
  border-radius: 999px;
}
.badge-ok { background: #dcfce7; color: #16a34a; }
.badge-bad { background: #fee2e2; color: #dc2626; }
.badge-warn { background: #fef3c7; color: #d97706; }
.lic-rows { display: flex; flex-direction: column; gap: 7px; }
.info-row {
  display: flex;
  gap: 12px;
  font-size: 13px;
  line-height: 1.6;
}
.k {
  flex-shrink: 0;
  width: 84px;
  color: #6b7280;
  font-weight: 500;
}
.v {
  color: #1f2937;
  word-break: break-all;
}
</style>
