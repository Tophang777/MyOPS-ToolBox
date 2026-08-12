<template>
  <div class="module">
    <div class="module-title">时间戳计算器</div>

    <div class="tab-body">
      <!-- ========== 当前时间 ========== -->
      <div class="group">
        <div class="group-label">当前时间</div>
        <div class="form-row">
          <div class="now-box">
            <div class="now-time">{{ nowText }}</div>
            <div class="now-ts">
              秒：<span class="mono">{{ nowSec }}</span>
              &nbsp;·&nbsp;
              毫秒：<span class="mono">{{ nowMs }}</span>
            </div>
          </div>
          <button class="btn" @click="copy(nowSec)">复制秒</button>
          <button class="btn" @click="copy(nowMs)">复制毫秒</button>
          <button class="btn primary" @click="refreshNow()">刷新当前时间</button>
        </div>
      </div>

      <!-- ========== 时间 → 时间戳 ========== -->
      <div class="group">
        <div class="group-label">时间 → 时间戳（选择日期时间）</div>
        <div class="form-row">
          <input v-model="dtLocal" type="datetime-local" class="ipt" />
          <button class="btn primary" @click="timeToTs()">转换</button>
          <button class="btn" :disabled="!tsOutSec" @click="copy(tsOutSec)">复制秒</button>
          <button class="btn" :disabled="!tsOutMs" @click="copy(tsOutMs)">复制毫秒</button>
        </div>
        <div v-if="tsOutSec !== null" class="res-line">
          秒：<span class="mono">{{ tsOutSec }}</span>　毫秒：<span class="mono">{{ tsOutMs }}</span>
        </div>
        <div v-if="tsError" class="err">{{ tsError }}</div>
      </div>

      <!-- ========== 时间戳 → 时间 ========== -->
      <div class="group">
        <div class="group-label">时间戳 → 时间（支持秒或毫秒，自动识别）</div>
        <div class="form-row">
          <input v-model.trim="tsInput" class="ipt" placeholder="输入时间戳，如 1700000000 或 1700000000000" @keyup.enter="tsToTime()" />
          <button class="btn primary" @click="tsToTime()">转换</button>
          <button class="btn" :disabled="!timeOut" @click="copy(timeOut)">复制时间</button>
        </div>
        <div v-if="timeOut" class="res-line">
          北京时间：<span class="mono">{{ timeOut }}</span>
        </div>
        <div v-if="timeError" class="err">{{ timeError }}</div>
      </div>

      <div class="tip">💡 10 位为秒级时间戳，13 位为毫秒级时间戳，本工具自动识别；转换结果按本地时区显示。</div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, onUnmounted } from 'vue'

/* ================= 当前时间 ================= */
const nowText = ref('')
const nowSec = ref('')
const nowMs = ref('')
let timer = null

function refreshNow() {
  const d = new Date()
  nowText.value = d.toLocaleString('zh-CN', { hour12: false })
  nowSec.value = String(Math.floor(d.getTime() / 1000))
  nowMs.value = String(d.getTime())
}

onMounted(() => {
  refreshNow()
  timer = setInterval(refreshNow, 1000)
})
onUnmounted(() => clearInterval(timer))

/* ================= 时间 → 时间戳 ================= */
const dtLocal = ref('')
const tsOutSec = ref(null)
const tsOutMs = ref(null)
const tsError = ref('')

function timeToTs() {
  tsError.value = ''
  tsOutSec.value = null
  tsOutMs.value = null
  if (!dtLocal.value) {
    tsError.value = '⚠ 请先选择日期时间'
    return
  }
  const ms = new Date(dtLocal.value).getTime()
  if (isNaN(ms)) {
    tsError.value = '⚠ 时间格式无效'
    return
  }
  tsOutSec.value = String(Math.floor(ms / 1000))
  tsOutMs.value = String(ms)
}

/* ================= 时间戳 → 时间 ================= */
const tsInput = ref('')
const timeOut = ref('')
const timeError = ref('')

function tsToTime() {
  timeError.value = ''
  timeOut.value = ''
  const s = tsInput.value.trim()
  if (!s) {
    timeError.value = '⚠ 请输入时间戳'
    return
  }
  if (!/^\d{10,13}$/.test(s)) {
    timeError.value = '⚠ 时间戳应为 10 位（秒）或 13 位（毫秒）纯数字'
    return
  }
  const ms = s.length === 13 ? Number(s) : Number(s) * 1000
  const d = new Date(ms)
  if (isNaN(d.getTime())) {
    timeError.value = '⚠ 时间戳超出有效范围'
    return
  }
  timeOut.value = d.toLocaleString('zh-CN', { hour12: false })
}

/* ================= 复制 ================= */
async function copy(text) {
  if (!text) return
  try {
    await navigator.clipboard.writeText(String(text))
  } catch {
    timeError.value = '复制失败，请手动选中复制'
    setTimeout(() => { timeError.value = '' }, 2000)
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }


.tab-body { flex: 1; min-height: 0; overflow-y: auto; display: flex; flex-direction: column; gap: 18px; padding-right: 6px; }

.group { display: flex; flex-direction: column; gap: 8px; }
.group-label { font-size: 12px; color: #6b7280; font-weight: 500; }
.form-row { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }

.now-box {
  flex: 1;
  min-width: 240px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px 14px;
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.now-time { font-size: 20px; font-weight: 700; color: #111827; font-variant-numeric: tabular-nums; }
.now-ts { font-size: 12px; color: #6b7280; }

.ipt {
  flex: 1;
  min-width: 220px;
  height: 36px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  color: #1f2937;
  background: #ffffff;
  outline: none;
  transition: border-color .15s;
}


.btn {
  flex-shrink: 0;
  height: 36px;
  padding: 0 16px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #ffffff;
  color: #374151;
  font-size: 13px;
  cursor: pointer;
  transition: all .15s;
}


.res-line {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px 14px;
  font-size: 13px;
  color: #374151;
  word-break: break-all;
}
.mono { font-family: Consolas, "Courier New", monospace; color: #2563eb; font-weight: 600; }
.res-line .mono { font-size: 14px; }

.err { font-size: 13px; color: #dc2626; }
.tip {
  font-size: 12px;
  color: #9ca3af;
  line-height: 1.7;
  background: #f8fafc;
  border: 1px solid #eef0f3;
  border-radius: 8px;
  padding: 10px 14px;
}
</style>
