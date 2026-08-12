<template>
  <div class="module">
    <div class="group">
      <div class="group-label">RAID 级别</div>
      <div class="raid-picker">
        <div
          v-for="l in RAID_LEVELS"
          :key="l.level"
          class="raid-opt"
          :class="{ active: level === l.level }"
          @click="level = l.level"
        >
          <div class="raid-name">RAID {{ l.level }}</div>
          <div class="raid-desc">{{ l.desc }}</div>
        </div>
      </div>
    </div>

    <div class="group">
      <div class="group-label">磁盘数量（RAID10 需偶数）</div>
      <input v-model.number="diskCount" type="number" min="1" max="64" class="ipt" @input="calc" />
    </div>

    <div class="group">
      <div class="group-label">单盘容量</div>
      <div class="tool-row">
        <input v-model.number="diskSize" type="number" min="0" class="ipt" placeholder="单盘容量" @input="calc" />
        <select v-model="sizeUnit" class="sel" @change="calc">
          <option value="GB">GB</option>
          <option value="TB">TB</option>
        </select>
      </div>
    </div>

    <div v-if="warnText" class="warn-box">⚠ {{ warnText }}</div>

    <div class="result-grid">
      <div class="result-row">
        <span class="rk">有效容量</span>
        <span class="rv strong">{{ usableText || '—' }}</span>
      </div>
      <div class="result-row">
        <span class="rk">冗余/容错</span>
        <span class="rv">{{ toleranceText || '—' }}</span>
      </div>
      <div class="result-row">
        <span class="rk">最少盘数</span>
        <span class="rv">{{ minDisksText || '—' }}</span>
      </div>
      <div class="result-row">
        <span class="rk">磁盘利用率</span>
        <span class="rv">{{ usagePctText || '—' }}</span>
      </div>
      <div class="result-row">
        <span class="rk">总原始容量</span>
        <span class="rv">{{ rawText || '—' }}</span>
      </div>
    </div>

    <div class="tip-box">
      💡 RAID 0：条带，速度快无冗余；RAID 1：镜像，坏 1 块不丢；RAID 5：分布式奇偶校验，坏 1 块；
      RAID 6：双重校验，坏 2 块；RAID 10：镜像+条带，性能和冗余兼顾
    </div>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'

const RAID_LEVELS = [
  { level: '0', desc: '条带，无冗余' },
  { level: '1', desc: '镜像，1 块容错' },
  { level: '5', desc: '分布式校验，1 块容错' },
  { level: '6', desc: '双重校验，2 块容错' },
  { level: '10', desc: '镜像 + 条带' }
]

const level = ref('5')
const diskCount = ref(4)
const diskSize = ref(2)
const sizeUnit = ref('TB')

const usableText = ref('')
const toleranceText = ref('')
const minDisksText = ref('')
const usagePctText = ref('')
const rawText = ref('')
const warnText = ref('')

function fmtSize(v) {
  if (v <= 0) return '0'
  if (v >= 1024) return `${Number((v / 1024).toFixed(2))} TB`
  return `${Number(v.toFixed(2))} GB`
}

function calc() {
  const n = Math.floor(Number(diskCount.value) || 0)
  const size = Number(diskSize.value) || 0
  const unit = sizeUnit.value === 'TB' ? 1024 : 1 // 统一到 GB
  const singleGb = size * unit

  warnText.value = ''
  usableText.value = toleranceText.value = minDisksText.value = usagePctText.value = rawText.value = ''

  if (n <= 0 || singleGb <= 0) {
    warnText.value = '请填写磁盘数量和单盘容量'
    return
  }

  const rawGb = n * singleGb
  let usableGb = 0
  let tolerance = 0
  let minDisks = 2

  switch (level.value) {
    case '0':
      usableGb = rawGb
      tolerance = 0
      minDisks = 2
      break
    case '1':
      usableGb = singleGb
      tolerance = n >= 2 ? 1 : 0
      minDisks = 2
      break
    case '5':
      usableGb = (n - 1) * singleGb
      tolerance = 1
      minDisks = 3
      break
    case '6':
      usableGb = (n - 2) * singleGb
      tolerance = 2
      minDisks = 4
      break
    case '10':
      usableGb = Math.floor(n / 2) * singleGb
      tolerance = n >= 4 ? 1 : 0
      minDisks = 4
      break
  }

  if (n < minDisks) {
    warnText.value = `⚠ RAID ${level.value} 最少需要 ${minDisks} 块磁盘，当前只有 ${n} 块（计算结果仅供参考）`
  }
  if (level.value === '10' && n % 2 !== 0) {
    warnText.value = (warnText.value ? warnText.value + '；' : '') + '⚠ RAID 10 磁盘数量应为偶数（当前为奇数，按向下取整计算）'
  }

  usableText.value = fmtSize(usableGb)
  toleranceText.value = tolerance === 0 ? '无容错（任意一块损坏即数据丢失）' : `可同时损坏 ${tolerance} 块磁盘`
  minDisksText.value = `${minDisks} 块`
  usagePctText.value = rawGb > 0 ? `${Math.round((usableGb / rawGb) * 100)}%` : '—'
  rawText.value = fmtSize(rawGb)
}

// 初始计算一次
calc()
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; overflow-y: auto; padding-right: 6px; }
.group { margin-bottom: 14px; }


.raid-picker { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 8px; }
.raid-opt {
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  padding: 10px 12px;
  cursor: pointer;
  transition: all .15s;
  background: #fff;
}
.raid-opt:hover { border-color: #93c5fd; }
.raid-opt.active { border-color: #2563eb; background: #eaf1ff; }
.raid-name { font-size: 14px; font-weight: 700; color: #111827; }
.raid-desc { font-size: 11px; color: #6b7280; margin-top: 3px; }

.ipt {
  width: 100%;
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

.tool-row { display: flex; gap: 10px; }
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

.result-grid { display: flex; flex-direction: column; gap: 8px; }
.result-row {
  display: flex;
  align-items: center;
  gap: 12px;
  background: #f8fafc;
  border: 1px solid #eef0f3;
  border-radius: 8px;
  padding: 12px 14px;
}
.rk { flex-shrink: 0; width: 100px; font-size: 13px; color: #6b7280; font-weight: 500; }
.rv { flex: 1; font-size: 14px; color: #1f2937; }
.rv.strong { font-size: 16px; font-weight: 700; color: #2563eb; }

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
