<template>
  <div class="module">
    <div class="tabs">
      <div class="tab" :class="{ active: tab === 'base' }" @click="tab = 'base'">进制转换</div>
      <div class="tab" :class="{ active: tab === 'mac' }" @click="tab = 'mac'">MAC 格式化</div>
    </div>

    <!-- ============ Tab 1：进制转换 ============ -->
    <div v-if="tab === 'base'" class="tab-body">
      <div class="group">
        <div class="group-label">输入数值（支持任意长度整数，超出 53 位自动用 BigInt 精确计算）</div>
        <div class="tool-row">
          <input
            v-model="inputVal"
            class="ipt"
            placeholder="输入数值，如 FF、255、1010"
            @input="convert"
          />
          <select v-model="inputBase" class="sel" @change="convert">
            <option :value="2">二进制</option>
            <option :value="8">八进制</option>
            <option :value="10">十进制</option>
            <option :value="16">十六进制</option>
          </select>
        </div>
        <div v-if="baseError" class="error-text">⚠ {{ baseError }}</div>
      </div>

      <div class="result-grid">
        <div class="result-row">
          <span class="rk">二进制 (2)</span>
          <span class="rv mono">{{ results.bin || '—' }}</span>
          <button class="copy-btn" @click="copy(results.bin)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">八进制 (8)</span>
          <span class="rv mono">{{ results.oct || '—' }}</span>
          <button class="copy-btn" @click="copy(results.oct)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">十进制 (10)</span>
          <span class="rv mono">{{ results.dec || '—' }}</span>
          <button class="copy-btn" @click="copy(results.dec)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">十六进制 (16)</span>
          <span class="rv mono">{{ results.hex || '—' }}</span>
          <button class="copy-btn" @click="copy(results.hex)">复制</button>
        </div>
      </div>

      <div class="tip-box">
        💡 常见换算：255 → FF → 11111111；Linux 权限 755 → 0b111101101；
        IPv4 的 192.168.1.1 → 十进制长整型 3232235777
      </div>
    </div>

    <!-- ============ Tab 2：MAC 格式化 ============ -->
    <div v-else class="tab-body">
      <div class="group">
        <div class="group-label">输入 MAC 地址（支持 00-1A-2B-3C-4D-5E / 001A2B3C4D5E / 00:1A:2B:3C:4D:5E / 001A.2B3C.4D5E）</div>
        <div class="tool-row">
          <input v-model="macInput" class="ipt" placeholder="如 00-1A-2B-3C-4D-5E" @input="formatMac" />
        </div>
        <div v-if="macError" class="error-text">⚠ {{ macError }}</div>
      </div>

      <div v-if="macOk" class="result-grid">
        <div class="result-row">
          <span class="rk">连字符格式</span>
          <span class="rv mono">{{ macFormats.dash }}</span>
          <button class="copy-btn" @click="copy(macFormats.dash)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">冒号格式</span>
          <span class="rv mono">{{ macFormats.colon }}</span>
          <button class="copy-btn" @click="copy(macFormats.colon)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">紧凑格式</span>
          <span class="rv mono">{{ macFormats.compact }}</span>
          <button class="copy-btn" @click="copy(macFormats.compact)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">点分格式</span>
          <span class="rv mono">{{ macFormats.dot }}</span>
          <button class="copy-btn" @click="copy(macFormats.dot)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">十六进制长整型</span>
          <span class="rv mono">{{ macFormats.hexInt }}</span>
          <button class="copy-btn" @click="copy(macFormats.hexInt)">复制</button>
        </div>
        <div class="result-row">
          <span class="rk">厂商前缀 OUI</span>
          <span class="rv mono">{{ macFormats.oui }}（{{ ouiVendor }}）</span>
          <button class="copy-btn" @click="copy(macFormats.oui)">复制</button>
        </div>
      </div>
      <div v-else class="empty-tip">输入合法的 MAC 地址后自动显示各格式</div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'

const tab = ref('base')

/* ============ 进制转换 ============ */
const inputVal = ref('')
const inputBase = ref(10)
const baseError = ref('')
const results = reactive({ bin: '', oct: '', dec: '', hex: '' })

function convert() {
  const s = String(inputVal.value || '').trim()
  baseError.value = ''
  results.bin = results.oct = results.dec = results.hex = ''
  if (!s) return

  const base = Number(inputBase.value)
  // 校验字符是否属于该进制
  const valid = new RegExp(base === 16 ? '^[0-9a-fA-F]+$' : `^[0-${base - 1}]+$`)
  if (!valid.test(s)) {
    baseError.value = `输入包含非法字符（${base} 进制只允许 ${base === 16 ? '0-9 A-F' : `0-${base - 1}`}）`
    return
  }

  try {
    let big
    if (base === 2) big = BigInt('0b' + s)
    else if (base === 8) big = BigInt('0o' + s)
    else if (base === 10) big = BigInt(s)
    else big = BigInt('0x' + s)
    results.dec = big.toString(10)
    results.hex = big.toString(16).toUpperCase()
    results.oct = big.toString(8)
    results.bin = big.toString(2)
  } catch {
    baseError.value = '数值过大或格式错误'
  }
}

/* ============ MAC 格式化 ============ */
const macInput = ref('')
const macError = ref('')
const macOk = ref(false)
const macFormats = reactive({ dash: '', colon: '', compact: '', dot: '', hexInt: '', oui: '' })
const ouiVendor = ref('')

// 常见 OUI 厂商表（前缀 → 厂商）
const OUI_VENDORS = {
  '00:50:56': 'VMware',
  '00:0C:29': 'VMware',
  '00:05:69': 'VMware',
  '00:15:5D': 'Hyper-V',
  '00:1A:2B': '通用/多厂商',
  'F8:32:E4': 'HUAWEI',
  'E4:43:4B': 'HUAWEI',
  'D4:6A:6A': 'HUAWEI',
  '00:E0:FC': 'HUAWEI',
  '00:25:9E': 'H3C',
  '3C:D9:2B': 'H3C',
  '54:89:98': 'H3C',
  '00:0F:E2': 'H3C',
  '50:E5:49': 'Ruijie (锐捷)',
  '58:69:6C': 'Ruijie (锐捷)',
  'BC:FB:5F': 'Ruijie (锐捷)',
  'B0:FA:EB': 'Ruijie (锐捷)',
  '00:1B:21': 'Intel',
  '3C:7C:3F': 'Intel',
  'F4:8E:38': 'Intel',
  'AC:9E:17': 'TP-LINK',
  '50:C7:BF': 'TP-LINK',
  'E0:63:DA': 'Xiaomi',
  'DC:9B:1C': 'Xiaomi',
  'F0:18:98': 'Xiaomi',
  'A0:36:9F': 'Dell',
  'F8:BC:12': 'Dell',
  '00:15:C5': 'Dell',
  'B4:6B:FC': 'ASUS',
  '2C:F0:5D': 'ASUS'
}

function formatMac() {
  const raw = String(macInput.value || '').replace(/[^0-9a-fA-F]/g, '')
  macError.value = ''
  macOk.value = false
  if (!raw) return
  if (raw.length !== 12) {
    macError.value = `MAC 地址应为 12 位十六进制字符（当前 ${raw.length} 位）`
    return
  }
  const upper = raw.toUpperCase()
  macFormats.dash = upper.match(/.{2}/g).join('-')
  macFormats.colon = upper.match(/.{2}/g).join(':')
  macFormats.compact = upper
  macFormats.dot = `${upper.slice(0, 4)}.${upper.slice(4, 8)}.${upper.slice(8, 12)}`
  macFormats.hexInt = BigInt('0x' + upper).toString(10)
  macFormats.oui = upper.slice(0, 6).match(/.{2}/g).join(':')
  ouiVendor.value = OUI_VENDORS[macFormats.oui] || '未知'
  macOk.value = true
}

/* ============ 复制 ============ */
function copy(text) {
  if (!text) return
  navigator.clipboard?.writeText(String(text)).then(() => {
    // 轻提示：按钮文字瞬变
  }).catch(() => {})
}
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

.tool-row { display: flex; gap: 10px; }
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
}
.error-text { margin-top: 6px; font-size: 12px; color: #dc2626; }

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
.rk { flex-shrink: 0; width: 110px; font-size: 13px; color: #6b7280; font-weight: 500; }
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
.empty-tip {
  padding: 30px 0;
  text-align: center;
  font-size: 13px;
  color: #9ca3af;
}
</style>
