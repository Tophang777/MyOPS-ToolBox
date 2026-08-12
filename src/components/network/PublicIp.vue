<template>
  <div class="module">
    <div class="module-title">公网 IP 查询</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">查询本机出口公网 IP 及归属地（走联网 API）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '查询中…' : '🌐 查询公网 IP' }}
        </button>
        <span v-if="refreshedAt" class="check-time">上次查询：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在查询公网 IP…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="ip-hero">
        <div class="ip-big mono">{{ info.ip }}</div>
        <div class="ip-loc">
          <template v-if="locText">
            📍 {{ locText }}
          </template>
          <template v-else>📍 归属地未知</template>
        </div>
      </div>
      <div class="info-list">
        <div v-if="info.org" class="info-row">
          <span class="k">运营商 / 组织</span>
          <span class="v">{{ info.org }}</span>
        </div>
        <div v-if="info.raw" class="info-row">
          <span class="k">原始信息</span>
          <span class="v">{{ info.raw }}</span>
        </div>
        <div class="info-row">
          <span class="k">数据来源</span>
          <span class="v mono">{{ info.source }}</span>
        </div>
      </div>
      <div class="tip">提示：查询走第三方免费接口（ipinfo.io / ipify.org / myip.ipip.net），仅供参考</div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { computed } from 'vue'
import { useAsyncState } from '../../composables/useAsyncState'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.getPublicIp(),
  {
    auto: true,
    errorPrefix: '查询'
  }
)

/** 归属地文本：中文优先（countryCn/regionCn/cityCn），查不到回退英文原文；相邻重复项（如直辖市）自动去重 */
const locText = computed(() => {
  if (!info.value) return ''
  const d = info.value
  return [...new Set(
    [d.countryCn || d.country, d.regionCn || d.region, d.cityCn || d.city]
      .filter(Boolean)
  )].join(' · ')
})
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
.mono { font-family: Consolas, Menlo, monospace; }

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

.result-wrap { flex: 1; min-height: 0; display: flex; flex-direction: column; gap: 14px; }
.ip-hero {
  background: #eaf1ff;
  border: 1px solid #dbeafe;
  border-radius: 10px;
  padding: 22px;
  text-align: center;
}
.ip-big {
  font-size: 30px;
  font-weight: 700;
  color: #2563eb;
  letter-spacing: 1px;
}
.ip-loc { margin-top: 8px; font-size: 14px; color: #374151; }
.info-list {
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  padding: 14px 18px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.info-row { display: flex; gap: 12px; font-size: 13px; line-height: 1.7; }
.k { flex-shrink: 0; width: 96px; color: #6b7280; font-weight: 500; }
.v { color: #1f2937; word-break: break-all; }
.tip { font-size: 12px; color: #9ca3af; }
</style>
