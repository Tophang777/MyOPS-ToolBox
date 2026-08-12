<template>
  <div class="module">
    <div class="group">
      <div class="group-label">故障开始时间</div>
      <div class="tool-row">
        <input v-model="startTime" type="datetime-local" class="ipt" @change="calc" />
        <button class="btn ghost" @click="setNow('start')">📌 设为当前时间</button>
      </div>
    </div>

    <div class="group">
      <div class="group-label">故障结束时间</div>
      <div class="tool-row">
        <input v-model="endTime" type="datetime-local" class="ipt" @change="calc" />
        <button class="btn ghost" @click="setNow('end')">📌 设为当前时间</button>
      </div>
    </div>

    <div class="group">
      <div class="group-label">故障描述（可选，用于生成报告文本）</div>
      <input v-model="faultDesc" class="ipt" placeholder="如：核心交换机重启导致业务中断" @input="calc" />
    </div>

    <div v-if="warnText" class="warn-box">⚠ {{ warnText }}</div>

    <div v-if="durationText" class="result-box">
      <div class="result-title">⏱ 故障时长</div>
      <div class="big-duration mono">{{ durationText }}</div>
      <div class="sub-duration">共 {{ totalMinutes }} 分钟（{{ totalHours }} 小时）</div>
      <div class="tool-row" style="margin-top: 12px;">
        <button class="btn primary" @click="copyReport">📋 复制故障报告</button>
      </div>
      <pre class="report-preview">{{ reportText }}</pre>
    </div>

    <div class="tip-box">
      💡 支持跨天计算（今天 22:00 → 明天 06:00 自动算 8 小时）。
      报告文本会自动带上开始/结束时间、时长和描述，可直接粘贴到工单。
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'

const startTime = ref('')
const endTime = ref('')
const faultDesc = ref('')
const warnText = ref('')
const durationText = ref('')
const totalMinutes = ref(0)
const totalHours = ref('')
const reportText = ref('')

function setNow(which) {
  const d = new Date()
  d.setSeconds(0, 0)
  const pad = (n) => String(n).padStart(2, '0')
  const val = `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`
  if (which === 'start') startTime.value = val
  else endTime.value = val
  calc()
}

function fmtDur(sec) {
  const d = Math.floor(sec / 86400)
  const h = Math.floor((sec % 86400) / 3600)
  const m = Math.floor((sec % 3600) / 60)
  const s = Math.floor(sec % 60)
  const parts = []
  if (d) parts.push(`${d} 天`)
  if (h) parts.push(`${h} 小时`)
  if (m) parts.push(`${m} 分钟`)
  if (s || !parts.length) parts.push(`${s} 秒`)
  return parts.join(' ')
}

function fmtDateTime(iso) {
  if (!iso) return ''
  const d = new Date(iso)
  const pad = (n) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`
}

function calc() {
  warnText.value = ''
  durationText.value = ''
  reportText.value = ''

  if (!startTime.value || !endTime.value) {
    warnText.value = '请填写开始和结束时间'
    return
  }
  const s = new Date(startTime.value).getTime()
  const e = new Date(endTime.value).getTime()
  if (isNaN(s) || isNaN(e)) {
    warnText.value = '时间格式不正确'
    return
  }
  if (e < s) {
    warnText.value = '结束时间早于开始时间，请检查'
    return
  }
  const sec = (e - s) / 1000
  durationText.value = fmtDur(sec)
  totalMinutes.value = Math.floor(sec / 60)
  totalHours.value = Number((sec / 3600).toFixed(2))

  reportText.value = [
    `【故障时长报告】`,
    `故障描述：${faultDesc.value || '（未填写）'}`,
    `开始时间：${fmtDateTime(startTime.value)}`,
    `结束时间：${fmtDateTime(endTime.value)}`,
    `故障时长：${durationText.value}（${totalMinutes.value} 分钟）`
  ].join('\n')
}

function copyReport() {
  if (!reportText.value) return
  navigator.clipboard?.writeText(reportText.value).then(() => {
    warnText.value = ''
  }).catch(() => {})
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; overflow-y: auto; padding-right: 6px; }
.group { margin-bottom: 14px; }

.tool-row { display: flex; gap: 10px; align-items: center; }
.ipt {
  flex: 1;
  height: 38px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 14px;
  outline: none;
  background: #fff;
  color: #1f2937;
  box-sizing: border-box;
}

.btn {
  height: 34px;
  padding: 0 14px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #fff;
  color: #374151;
  font-size: 13px;
  cursor: pointer;
  transition: all .15s;
  flex-shrink: 0;
}

.btn.primary { background: #2563eb; border-color: #2563eb; color: #fff; }

.btn.ghost { border-color: transparent; color: #2563eb; }

.warn-box {
  margin-bottom: 12px;
  padding: 9px 14px;
  background: #fef3c7;
  border: 1px solid #fde68a;
  border-radius: 8px;
  font-size: 12px;
  color: #92400e;
  line-height: 1.7;
}
.result-box {
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  padding: 14px 16px;
  background: #f8fafc;
}
.result-title { font-size: 14px; font-weight: 600; color: #111827; margin-bottom: 8px; }
.big-duration { font-size: 26px; font-weight: 700; color: #2563eb; }
.sub-duration { margin-top: 4px; font-size: 12px; color: #6b7280; }
.report-preview {
  margin-top: 12px;
  padding: 10px 12px;
  background: #fff;
  border: 1px solid #eef0f3;
  border-radius: 8px;
  font-size: 12px;
  line-height: 1.8;
  color: #374151;
  white-space: pre-wrap;
  font-family: Consolas, "Courier New", monospace;
}
.mono { font-family: Consolas, "Courier New", monospace; }
.tip-box {
  margin-top: 14px;
  padding: 10px 14px;
  background: #fffbeb;
  border: 1px solid #fde68a;
  border-radius: 8px;
  font-size: 12px;
  color: #92400e;
  line-height: 1.8;
}
</style>
