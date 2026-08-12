<template>
  <div class="module">
    <div class="group">
      <div class="group-label">输入需要汇总的网段（每行一个，格式：网络地址/前缀，如 172.16.0.0/24）</div>
      <textarea v-model="inputText" class="ta" rows="7" placeholder="172.16.0.0/24&#10;172.16.1.0/24&#10;172.16.2.0/24&#10;172.16.3.0/24" @input="parse"></textarea>
      <div class="tool-row" style="margin-top: 8px;">
        <button class="btn primary" @click="parse">计算汇总</button>
        <button class="btn ghost" @click="loadExample">示例</button>
        <span v-if="parseError" class="status err">⚠ {{ parseError }}</span>
      </div>
    </div>

    <div v-if="summary" class="result-box">
      <div class="result-title">🧮 汇总结果</div>
      <div class="result-grid">
        <div class="result-row">
          <span class="rk">汇总路由</span>
          <span class="rv strong mono">{{ summary.network }}/{{ summary.prefix }}</span>
          <button class="copy-btn" @click="copy(`${summary.network}/${summary.prefix}`)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">子网掩码</span>
          <span class="rv mono">{{ summary.mask }}</span>
          <button class="copy-btn" @click="copy(summary.mask)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">反掩码</span>
          <span class="rv mono">{{ summary.wildcard }}</span>
          <button class="copy-btn" @click="copy(summary.wildcard)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">包含地址</span>
          <span class="rv mono">{{ summary.addrCountText }}</span>
        </div>
        <div class="result-row">
          <span class="rk">输入网段</span>
          <span class="rv">{{ summary.inputCount }} 个</span>
        </div>
      </div>
      <div v-if="summary.extraNote" class="warn-box">⚠ {{ summary.extraNote }}</div>
      <div v-if="summary.okNote" class="ok-box">✅ {{ summary.okNote }}</div>
    </div>

    <div class="tip-box">
      💡 配核心交换机/路由器汇总路由时，先输入各子网，一键算出最优汇总。
      若汇总范围比输入网段大（包含未列出的子网），会给出黄色提示。
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'

const inputText = ref('')
const parseError = ref('')
const summary = ref(null)

/** 解析 IPv4 字符串为 32 位无符号整数 */
function ipToInt(ip) {
  const parts = String(ip).split('.').map(Number)
  if (parts.length !== 4 || parts.some((p) => isNaN(p) || p < 0 || p > 255)) return null
  return ((parts[0] << 24) | (parts[1] << 16) | (parts[2] << 8) | parts[3]) >>> 0
}

function intToIp(v) {
  return [
    (v >>> 24) & 255,
    (v >>> 16) & 255,
    (v >>> 8) & 255,
    v & 255
  ].join('.')
}

/** 掩码位数 → 掩码（整数） */
function prefixToMask(prefix) {
  if (prefix <= 0) return 0
  return (0xFFFFFFFF << (32 - prefix)) >>> 0
}

function parse() {
  parseError.value = ''
  summary.value = null

  const lines = String(inputText.value || '')
    .split('\n')
    .map((l) => l.trim())
    .filter(Boolean)

  if (!lines.length) {
    parseError.value = '请先输入网段'
    return
  }

  const nets = []
  for (const line of lines) {
    const m = line.match(/^(\d{1,3}(?:\.\d{1,3}){3})\s*\/\s*(\d{1,2})$/)
    if (!m) {
      parseError.value = `格式错误: ${line}（应为 网络地址/前缀，如 172.16.0.0/24）`
      return
    }
    const prefix = Number(m[2])
    if (prefix < 0 || prefix > 32) {
      parseError.value = `前缀长度非法: ${line}`
      return
    }
    const ip = ipToInt(m[1])
    if (ip === null) {
      parseError.value = `IP 地址非法: ${line}`
      return
    }
    const network = (ip & prefixToMask(prefix)) >>> 0
    nets.push({ ip, prefix, network })
  }

  // 计算公共前缀长度：从最高位开始逐位比较所有网络地址
  let common = 32
  const first = nets[0].network
  for (const n of nets) {
    let bits = 0
    while (bits < 32) {
      const mask = (0x80000000 >>> bits) >>> 0
      if ((first & mask) === (n.network & mask)) bits++
      else break
    }
    if (bits < common) common = bits
  }

  // 汇总前缀：公共前缀长度 与 最粗输入前缀 取较小值
  // （若某个输入本身是大网段如 /16，汇总不能比它更细）
  const minInputPrefix = Math.min(...nets.map((n) => n.prefix))
  const sumPrefix = Math.min(common, minInputPrefix)

  const sumMask = prefixToMask(sumPrefix)
  const sumNetwork = (first & sumMask) >>> 0

  // 判断是否包含未列出的子网
  const maxInputPrefix = Math.max(...nets.map((n) => n.prefix)) // 输入中最细子网
  const requiredBlock = 1 << (32 - maxInputPrefix)
  const sumBlock = 1 << (32 - sumPrefix)
  const coveredCount = Math.floor(sumBlock / requiredBlock)
  const listedCount = new Set(
    nets.map((n) => Math.floor(n.network / requiredBlock))
  ).size

  let extraNote = ''
  let okNote = ''
  if (sumPrefix < maxInputPrefix) {
    extraNote = `汇总范围 ${intToIp(sumNetwork)}/${sumPrefix} 可容纳 ${coveredCount} 个 /${maxInputPrefix} 子网，但只列出了 ${listedCount} 个，会包含 ${coveredCount - listedCount} 个未列出的子网地址。如非本意，请检查输入是否完整。`
  } else if (listedCount === coveredCount) {
    okNote = '精确汇总，不包含多余地址'
  } else {
    extraNote = '输入网段有重叠，请检查'
  }

  const addrCount = 1 << (32 - sumPrefix)
  summary.value = {
    network: intToIp(sumNetwork),
    prefix: sumPrefix,
    mask: intToIp(sumMask),
    wildcard: intToIp((~sumMask) >>> 0),
    addrCountText: addrCount >= 65536 ? `${(addrCount / 65536).toFixed(2)} × 65536` : `${addrCount} 个`,
    inputCount: nets.length,
    extraNote,
    okNote
  }
}

function loadExample() {
  inputText.value = '172.16.0.0/24\n172.16.1.0/24\n172.16.2.0/24\n172.16.3.0/24'
  parse()
}

function copy(text) {
  if (text) navigator.clipboard?.writeText(String(text)).catch(() => {})
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; overflow-y: auto; padding-right: 6px; }
.group { margin-bottom: 14px; }

.ta {
  width: 100%;
  padding: 10px 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  font-family: Consolas, "Courier New", monospace;
  outline: none;
  background: #fff;
  color: #1f2937;
  resize: vertical;
  line-height: 1.7;
  box-sizing: border-box;
}
.ta:focus { border-color: #2563eb; }
.tool-row { display: flex; gap: 10px; align-items: center; }
.btn {
  height: 34px;
  padding: 0 16px;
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

.btn.ghost { border-color: transparent; color: #9ca3af; }
.status { font-size: 12px; color: #dc2626; }

.result-box {
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  padding: 14px 16px;
  background: #f8fafc;
}
.result-title { font-size: 14px; font-weight: 600; color: #111827; margin-bottom: 10px; }
.result-grid { display: flex; flex-direction: column; gap: 8px; }
.result-row {
  display: flex;
  align-items: center;
  gap: 12px;
  background: #fff;
  border: 1px solid #eef0f3;
  border-radius: 8px;
  padding: 10px 14px;
}
.rk { flex-shrink: 0; width: 90px; font-size: 13px; color: #6b7280; font-weight: 500; }
.rv { flex: 1; font-size: 14px; color: #1f2937; word-break: break-all; }
.rv.strong { font-weight: 700; color: #2563eb; font-size: 15px; }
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
.warn-box {
  margin-top: 10px;
  padding: 9px 14px;
  background: #fef3c7;
  border: 1px solid #fde68a;
  border-radius: 8px;
  font-size: 12px;
  color: #92400e;
  line-height: 1.7;
}
.ok-box {
  margin-top: 10px;
  padding: 9px 14px;
  background: #dcfce7;
  border: 1px solid #bbf7d0;
  border-radius: 8px;
  font-size: 12px;
  color: #15803d;
  line-height: 1.7;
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
