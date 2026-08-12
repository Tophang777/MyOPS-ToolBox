<template>
  <div class="module">
    <div class="tabs">
      <div class="tab" :class="{ active: tab === 'storage' }" @click="switchTab('storage')">存储容量</div>
      <div class="tab" :class="{ active: tab === 'bandwidth' }" @click="switchTab('bandwidth')">带宽换算</div>
      <div class="tab" :class="{ active: tab === 'time' }" @click="switchTab('time')">时间换算</div>
    </div>

    <!-- ============ 存储容量 ============ -->
    <div v-if="tab === 'storage'" class="tab-body">
      <div class="group">
        <div class="group-label">输入数值 + 选择单位，自动换算全部单位</div>
        <div class="tool-row">
          <input v-model.number="storeVal" type="number" class="ipt" placeholder="输入数值" @input="calcStorage" />
          <select v-model="storeUnit" class="sel" @change="calcStorage">
            <option v-for="u in STORE_UNITS" :key="u" :value="u">{{ u }}</option>
          </select>
        </div>
      </div>
      <div class="result-grid">
        <div v-for="u in STORE_UNITS" :key="u" class="result-row">
          <span class="rk">{{ u }}</span>
          <span class="rv mono">{{ storeResults[u] ?? '—' }}</span>
          <button class="copy-btn" @click="copy(storeResults[u])">复制</button>
        </div>
      </div>
      <div class="tip-box">
        💡 按 1KB = 1024B 计算（存储行业惯例）。换算关系：1 TB = 1024 GB = 1,048,576 MB
      </div>
    </div>

    <!-- ============ 带宽换算 ============ -->
    <div v-else-if="tab === 'bandwidth'" class="tab-body">
      <div class="group">
        <div class="group-label">带宽数值 + 单位 → 换算（注意 bit 和 Byte 差 8 倍）</div>
        <div class="tool-row">
          <input v-model.number="bwVal" type="number" class="ipt" placeholder="输入带宽数值" @input="calcBandwidth" />
          <select v-model="bwUnit" class="sel" @change="calcBandwidth">
            <option v-for="u in BW_UNITS" :key="u" :value="u">{{ u }}</option>
          </select>
        </div>
      </div>
      <div class="result-grid">
        <div v-for="u in BW_UNITS" :key="u" class="result-row">
          <span class="rk">{{ u }}</span>
          <span class="rv mono">{{ bwResults[u] ?? '—' }}</span>
          <button class="copy-btn" @click="copy(bwResults[u])">复制</button>
        </div>
      </div>

      <!-- 下载时间估算 -->
      <div class="group" style="margin-top: 16px;">
        <div class="group-label">📥 下载时间估算（文件大小 + 带宽 → 需要多久）</div>
        <div class="tool-row">
          <input v-model.number="fileVal" type="number" class="ipt" placeholder="文件大小" @input="calcDownload" />
          <select v-model="fileUnit" class="sel" @change="calcDownload">
            <option v-for="u in STORE_UNITS" :key="u" :value="u">{{ u }}</option>
          </select>
          <span class="sep">/</span>
          <input v-model.number="speedVal" type="number" class="ipt" placeholder="带宽" @input="calcDownload" />
          <select v-model="speedUnit" class="sel" @change="calcDownload">
            <option v-for="u in BW_UNITS" :key="u" :value="u">{{ u }}</option>
          </select>
        </div>
        <div v-if="downloadText" class="dl-result">⏱ {{ downloadText }}</div>
      </div>
    </div>

    <!-- ============ 时间换算 ============ -->
    <div v-else class="tab-body">
      <div class="group">
        <div class="group-label">输入数值 + 选择单位，自动换算</div>
        <div class="tool-row">
          <input v-model.number="timeVal" type="number" class="ipt" placeholder="输入时间数值" @input="calcTime" />
          <select v-model="timeUnit" class="sel" @change="calcTime">
            <option v-for="u in TIME_UNITS" :key="u" :value="u">{{ u }}</option>
          </select>
        </div>
      </div>
      <div class="result-grid">
        <div v-for="u in TIME_UNITS" :key="u" class="result-row">
          <span class="rk">{{ u }}</span>
          <span class="rv mono">{{ timeResults[u] ?? '—' }}</span>
          <button class="copy-btn" @click="copy(timeResults[u])">复制</button>
        </div>
      </div>
      <div class="tip-box">
        💡 1 天 = 24 小时 = 1440 分钟 = 86400 秒；小数结果保留 4 位
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'

const tab = ref('storage')

const STORE_UNITS = ['B', 'KB', 'MB', 'GB', 'TB', 'PB']
const BW_UNITS = ['bps', 'Kbps', 'Mbps', 'Gbps', 'B/s', 'KB/s', 'MB/s', 'GB/s']
const TIME_UNITS = ['秒', '分钟', '小时', '天', '周']

/* ---------- 存储容量 ---------- */
const storeVal = ref(1)
const storeUnit = ref('GB')
const storeResults = reactive({})
const STORE_BASE = { B: 0, KB: 1, MB: 2, GB: 3, TB: 4, PB: 5 } // 以 B 为 2^0

function calcStorage() {
  const v = Number(storeVal.value)
  if (!v && v !== 0) return clearResults(storeResults)
  const bytes = v * Math.pow(1024, STORE_BASE[storeUnit.value])
  for (const u of STORE_UNITS) {
    storeResults[u] = fmt(bytes / Math.pow(1024, STORE_BASE[u]))
  }
}

/* ---------- 带宽 ---------- */
const bwVal = ref(100)
const bwUnit = ref('Mbps')
const bwResults = reactive({})
// 统一换算为 bps：bps 单位 ×1000 进制；B/s 单位 ×8（Byte→bit）
const BW_TO_BPS = { bps: 1, Kbps: 1e3, Mbps: 1e6, Gbps: 1e9, 'B/s': 8, 'KB/s': 8e3, 'MB/s': 8e6, 'GB/s': 8e9 }

function calcBandwidth() {
  const v = Number(bwVal.value)
  if (!v && v !== 0) return clearResults(bwResults)
  const bps = v * BW_TO_BPS[bwUnit.value]
  for (const u of BW_UNITS) {
    bwResults[u] = fmt(bps / BW_TO_BPS[u])
  }
}

/* ---------- 时间 ---------- */
const timeVal = ref(1)
const timeUnit = ref('小时')
const timeResults = reactive({})
const TIME_TO_SEC = { 秒: 1, 分钟: 60, 小时: 3600, 天: 86400, 周: 604800 }

function calcTime() {
  const v = Number(timeVal.value)
  if (!v && v !== 0) return clearResults(timeResults)
  const sec = v * TIME_TO_SEC[timeUnit.value]
  timeResults['秒'] = fmt(sec)
  timeResults['分钟'] = fmt(sec / 60)
  timeResults['小时'] = fmt(sec / 3600)
  timeResults['天'] = fmt(sec / 86400)
  timeResults['周'] = fmt(sec / 604800)
}

/* ---------- 下载时间估算 ---------- */
const fileVal = ref(5)
const fileUnit = ref('GB')
const speedVal = ref(100)
const speedUnit = ref('Mbps')
const downloadText = ref('')

function calcDownload() {
  const f = Number(fileVal.value)
  const s = Number(speedVal.value)
  if (!f || !s) { downloadText.value = ''; return }
  const bytes = f * Math.pow(1024, STORE_BASE[fileUnit.value])
  const bps = s * BW_TO_BPS[speedUnit.value]
  const sec = (bytes * 8) / bps
  if (!isFinite(sec) || sec < 0) { downloadText.value = ''; return }
  downloadText.value = formatDuration(sec)
}

function formatDuration(sec) {
  if (sec < 1) return `约 ${Math.round(sec * 1000)} 毫秒`
  if (sec < 60) return `约 ${fmt(sec)} 秒`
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

/* ---------- 工具 ---------- */
function fmt(n) {
  if (n === null || n === undefined || !isFinite(n)) return '—'
  if (n >= 1e12) return n.toExponential(4)
  if (Math.abs(n) >= 1000) return Number(n.toPrecision(6)).toString()
  return Number(n.toFixed(4)).toString()
}
function clearResults(obj) {
  for (const k of Object.keys(obj)) obj[k] = ''
}
function copy(text) {
  if (text) navigator.clipboard?.writeText(String(text)).catch(() => {})
}
function switchTab(t) { tab.value = t }
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }
.tabs { display: flex; gap: 8px; margin-bottom: 14px; flex-shrink: 0; }
.tab {
  padding: 6px 16px;
  border-radius: 6px;
  font-size: 13px;
  color: #6b7280;
  cursor: pointer;
  background: #f3f4f6;
  transition: all .15s;
}
.tab.active { background: #eaf1ff; color: #2563eb; font-weight: 600; }
.tab-body { flex: 1; min-height: 0; overflow-y: auto; padding-right: 6px; }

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
}

.sel {
  height: 38px;
  padding: 0 10px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  background: #fff;
  color: #374151;
  outline: none;
  flex-shrink: 0;
}
.sep { flex-shrink: 0; color: #9ca3af; font-size: 14px; }

.result-grid { display: flex; flex-direction: column; gap: 8px; }
.result-row {
  display: flex;
  align-items: center;
  gap: 12px;
  background: #f8fafc;
  border: 1px solid #eef0f3;
  border-radius: 8px;
  padding: 10px 14px;
}
.rk { flex-shrink: 0; width: 90px; font-size: 13px; color: #6b7280; font-weight: 500; }
.rv { flex: 1; font-size: 14px; color: #111827; word-break: break-all; }
.mono { font-family: Consolas, "Courier New", monospace; }
.copy-btn {
  flex-shrink: 0;
  height: 28px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 5px;
  background: #fff;
  color: #6b7280;
  font-size: 12px;
  cursor: pointer;
  transition: all .15s;
}
.copy-btn:hover { border-color: #2563eb; color: #2563eb; }

.dl-result {
  margin-top: 10px;
  padding: 10px 14px;
  background: #eaf1ff;
  border-radius: 8px;
  font-size: 14px;
  font-weight: 600;
  color: #1d4ed8;
}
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
