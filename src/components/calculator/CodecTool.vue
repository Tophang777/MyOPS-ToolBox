<template>
  <div class="module">
    <div class="tabs">
      <div class="tab" :class="{ active: tab === 'base64' }" @click="tab = 'base64'">Base64</div>
      <div class="tab" :class="{ active: tab === 'url' }" @click="tab = 'url'">URL 编解码</div>
      <div class="tab" :class="{ active: tab === 'hex' }" @click="tab = 'hex'">Hex ↔ 文本</div>
    </div>

    <div class="tab-body">
      <div class="group">
        <div class="group-label">{{ inputLabel }}</div>
        <textarea v-model="inputText" class="ta" rows="5" :placeholder="inputPlaceholder" @input="autoRun"></textarea>
      </div>

      <div class="tool-row">
        <button class="btn primary" @click="runEncode">编码 / 加密 →</button>
        <button class="btn" @click="runDecode">← 解码 / 解密</button>
        <button class="btn ghost" @click="clearAll">清空</button>
        <span v-if="status" class="status" :class="statusType">{{ status }}</span>
      </div>

      <div class="group" style="margin-top: 14px;">
        <div class="group-label">{{ outputLabel }}</div>
        <textarea v-model="outputText" class="ta" rows="5" readonly placeholder="结果将显示在这里"></textarea>
        <div class="tool-row" style="margin-top: 8px; justify-content: flex-end;">
          <button class="btn" :disabled="!outputText" @click="copyOutput">📋 复制结果</button>
        </div>
      </div>

      <div class="tip-box">
        💡 调试接口 Token、处理配置文件特殊字符、查看日志里的十六进制数据时常用。
        文本编码统一按 UTF-8 处理。
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'

const tab = ref('base64')
const inputText = ref('')
const outputText = ref('')
const status = ref('')
const statusType = ref('')

const inputLabel = computed(() => {
  if (tab.value === 'base64') return '输入文本'
  if (tab.value === 'url') return '输入文本（URL）'
  return '输入文本或十六进制'
})
const inputPlaceholder = computed(() => {
  if (tab.value === 'base64') return '如：Hello 运维工具箱'
  if (tab.value === 'url') return '如：https://example.com/路径?a=1&b=中文'
  return '如：Hello 或 48656C6C6F'
})
const outputLabel = computed(() => {
  if (tab.value === 'base64') return 'Base64 结果'
  if (tab.value === 'url') return 'URL 编解码结果'
  return 'Hex / 文本结果'
})

function autoRun() {
  // 输入变化时清掉旧状态，不自动转换（避免编码/解码方向混乱），仅提示
  outputText.value = ''
  status.value = ''
}

function runEncode() {
  const s = String(inputText.value ?? '')
  if (!s) { setStatus('请先输入内容', 'err'); return }
  try {
    if (tab.value === 'base64') {
      outputText.value = btoa(unescape(encodeURIComponent(s)))
    } else if (tab.value === 'url') {
      outputText.value = encodeURIComponent(s)
    } else {
      outputText.value = Array.from(new TextEncoder().encode(s))
        .map((b) => b.toString(16).padStart(2, '0')).join('').toUpperCase()
    }
    setStatus('✅ 转换完成', 'ok')
  } catch (e) {
    setStatus(`转换失败: ${e.message}`, 'err')
  }
}

function runDecode() {
  const s = String(inputText.value ?? '').trim()
  if (!s) { setStatus('请先输入内容', 'err'); return }
  try {
    if (tab.value === 'base64') {
      const normalized = s.replace(/\s+/g, '')
      outputText.value = decodeURIComponent(escape(atob(normalized)))
    } else if (tab.value === 'url') {
      outputText.value = decodeURIComponent(s)
    } else {
      const hex = s.replace(/\s+/g, '')
      if (!/^[0-9a-fA-F]+$/.test(hex) || hex.length % 2 !== 0) {
        setStatus('十六进制格式非法（需偶数位，可含空格）', 'err')
        return
      }
      const bytes = new Uint8Array(hex.length / 2)
      for (let i = 0; i < bytes.length; i++) {
        bytes[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16)
      }
      outputText.value = new TextDecoder().decode(bytes)
    }
    setStatus('✅ 解码完成', 'ok')
  } catch (e) {
    setStatus(`解码失败: 内容格式不正确（${e.message}）`, 'err')
  }
}

function setStatus(msg, type) {
  status.value = msg
  statusType.value = type
}

function clearAll() {
  inputText.value = ''
  outputText.value = ''
  status.value = ''
}

function copyOutput() {
  if (!outputText.value) return
  navigator.clipboard?.writeText(outputText.value).then(() => {
    setStatus('✅ 已复制', 'ok')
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

.group { margin-bottom: 12px; }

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
  line-height: 1.6;
  box-sizing: border-box;
}
.ta:focus { border-color: #2563eb; }
.ta[readonly] { background: #f8fafc; color: #374151; }

.tool-row { display: flex; gap: 10px; align-items: center; }
.btn {
  height: 36px;
  padding: 0 18px;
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
.btn.ghost:hover:not(:disabled) { color: #dc2626; border-color: #fecaca; }


.status { font-size: 12px; }
.status.ok { color: #16a34a; }
.status.err { color: #dc2626; }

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
