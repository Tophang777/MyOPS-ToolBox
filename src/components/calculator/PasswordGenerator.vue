<template>
  <div class="module">
    <div class="module-title">密码生成器</div>

    <!-- Tab 切换 -->
    <div class="tabs">
      <div
        class="tab"
        :class="{ active: tab === 'random' }"
        @click="tab = 'random'"
      >随机密码</div>
      <div
        class="tab"
        :class="{ active: tab === 'md5' }"
        @click="tab = 'md5'"
      >MD5 密码</div>
    </div>

    <!-- ========== 随机密码 ========== -->
    <div v-if="tab === 'random'" class="tab-body">
      <div class="group">
        <div class="group-label">密码长度</div>
        <div class="form-row">
          <input v-model.number="length" type="number" class="ipt cidr" min="4" max="64" />
          <button class="btn primary" @click="generate()">生成密码</button>
          <button class="btn" :disabled="!randomPwd" @click="copy(randomPwd)">复制</button>
        </div>
      </div>

      <div class="group">
        <div class="group-label">字符集</div>
        <div class="checks">
          <label class="check"><input v-model="useUpper" type="checkbox" /> 大写字母 A-Z</label>
          <label class="check"><input v-model="useLower" type="checkbox" /> 小写字母 a-z</label>
          <label class="check"><input v-model="useDigit" type="checkbox" /> 数字 0-9</label>
          <label class="check"><input v-model="useSymbol" type="checkbox" /> 特殊符号 !@#$%</label>
          <label class="check"><input v-model="noAmbiguous" type="checkbox" /> 排除易混淆字符</label>
        </div>
      </div>

      <div v-if="randomPwd" class="pwd-box">
        <div class="pwd-text">{{ randomPwd }}</div>
        <div class="pwd-meta">强度：<span :class="strengthClass">{{ strengthText }}</span></div>
      </div>
      <div v-if="randomError" class="err">{{ randomError }}</div>

      <!-- 历史记录 -->
      <div v-if="history.length" class="group">
        <div class="group-label">生成历史（点击复制）</div>
        <div class="hist-list">
          <div
            v-for="(h, i) in history"
            :key="i"
            class="hist-item"
            @click="copy(h)"
          >{{ h }}</div>
        </div>
        <button class="btn small" @click="history = []">清空历史</button>
      </div>
    </div>

    <!-- ========== MD5 密码 ========== -->
    <div v-if="tab === 'md5'" class="tab-body">
      <div class="group">
        <div class="group-label">输入要加密的明文（密码 / 任意文本）</div>
        <div class="form-row">
          <input v-model.trim="md5Input" class="ipt" placeholder="输入明文内容" @keyup.enter="calcMd5()" />
          <button class="btn primary" :disabled="md5Loading" @click="calcMd5()">
            {{ md5Loading ? '计算中…' : '生成 MD5' }}
          </button>
          <button class="btn" :disabled="!md5Result" @click="copy(md5Result)">复制</button>
        </div>
      </div>

      <div v-if="md5Result" class="pwd-box">
        <div class="pwd-label">MD5（32 位小写十六进制）</div>
        <div class="pwd-text mono">{{ md5Result }}</div>
      </div>
      <div v-if="md5Error" class="err">{{ md5Error }}</div>

      <div class="tip">💡 MD5 为单向哈希，同一输入永远得到同一结果，适合做口令指纹、文件校验；请勿用于可逆的密码存储场景。</div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, computed } from 'vue'

const tab = ref('random')

/* ================= 随机密码 ================= */
const length = ref(16)
const useUpper = ref(true)
const useLower = ref(true)
const useDigit = ref(true)
const useSymbol = ref(true)
const noAmbiguous = ref(true)
const randomPwd = ref('')
const randomError = ref('')
const history = ref([])

const SETS = {
  upper: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ',
  lower: 'abcdefghijklmnopqrstuvwxyz',
  digit: '0123456789',
  symbol: '!@#$%^&*()-_=+[]{};:,.<>?'
}
const AMBIGUOUS = '0O1lI|`\'"'

function generate() {
  randomError.value = ''
  const len = Math.max(4, Math.min(64, Number(length.value) || 16))
  let pool = ''
  if (useUpper.value) pool += SETS.upper
  if (useLower.value) pool += SETS.lower
  if (useDigit.value) pool += SETS.digit
  if (useSymbol.value) pool += SETS.symbol
  if (!pool) {
    randomError.value = '⚠ 请至少勾选一种字符集'
    return
  }
  if (noAmbiguous.value) {
    pool = [...pool].filter((c) => !AMBIGUOUS.includes(c)).join('')
    if (!pool) pool = 'abcdefghijklmnopqrstuvwxyz123456789'
  }
  // 用 crypto.getRandomValues 生成真随机
  const arr = new Uint32Array(len)
  crypto.getRandomValues(arr)
  let pwd = ''
  for (let i = 0; i < len; i++) {
    pwd += pool[arr[i] % pool.length]
  }
  // 保证每种勾选的字符集至少出现一次
  const required = []
  if (useUpper.value) required.push(SETS.upper)
  if (useLower.value) required.push(SETS.lower)
  if (useDigit.value) required.push(SETS.digit)
  if (useSymbol.value) required.push(SETS.symbol)
  for (const set of required) {
    if (![...set].some((c) => pwd.includes(c))) {
      const idx = arr[Math.floor(Math.random() * len)] % len
      const ch = set[arr[Math.floor(Math.random() * set.length)] % set.length]
      pwd = pwd.slice(0, idx) + ch + pwd.slice(idx + 1)
    }
  }
  randomPwd.value = pwd
  history.value.unshift(pwd)
  if (history.value.length > 20) history.value.pop()
}

const strengthText = computed(() => {
  const len = randomPwd.value.length
  const variety = [useUpper.value, useLower.value, useDigit.value, useSymbol.value].filter(Boolean).length
  const score = len * variety
  if (score >= 60) return '强'
  if (score >= 30) return '中'
  return '弱'
})
const strengthClass = computed(() => {
  const s = strengthText.value
  return s === '强' ? 'st-strong' : s === '中' ? 'st-mid' : 'st-weak'
})

/* ================= MD5 密码 ================= */
const md5Input = ref('')
const md5Result = ref('')
const md5Error = ref('')
const md5Loading = ref(false)

async function calcMd5() {
  md5Error.value = ''
  md5Result.value = ''
  if (!md5Input.value) {
    md5Error.value = '⚠ 请输入要加密的内容'
    return
  }
  if (!api) {
    md5Error.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  md5Loading.value = true
  try {
    const res = await api.md5Hash(md5Input.value)
    if (res && res.ok) {
      md5Result.value = res.md5
    } else {
      md5Error.value = `⚠ ${(res && res.error) || '计算失败'}`
    }
  } catch (e) {
    md5Error.value = `⚠ 计算异常: ${e.message}`
  } finally {
    md5Loading.value = false
  }
}

/* ================= 复制 ================= */
async function copy(text) {
  if (!text) return
  try {
    await navigator.clipboard.writeText(text)
  } catch {
    // 降级：选中提示
    randomError.value = '复制失败，请手动选中复制'
    setTimeout(() => { randomError.value = '' }, 2000)
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }


.tabs { display: flex; gap: 6px; margin-bottom: 16px; flex-shrink: 0; }
.tab {
  padding: 7px 18px;
  border-radius: 6px;
  font-size: 13px;
  color: #374151;
  background: #f3f4f6;
  cursor: pointer;
  transition: all .15s;
  border: 1px solid transparent;
}
.tab:hover { background: #e5e7eb; }
.tab.active { background: #2563eb; color: #ffffff; font-weight: 600; }

.tab-body { flex: 1; min-height: 0; overflow-y: auto; display: flex; flex-direction: column; gap: 16px; padding-right: 6px; }

.group { display: flex; flex-direction: column; gap: 8px; }
.group-label { font-size: 12px; color: #6b7280; font-weight: 500; }
.form-row { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.ipt {
  flex: 1;
  min-width: 160px;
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

.ipt.cidr { flex: 0 0 90px; min-width: 90px; }
.btn {
  flex-shrink: 0;
  height: 36px;
  padding: 0 20px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #ffffff;
  color: #374151;
  font-size: 13px;
  cursor: pointer;
  transition: all .15s;
}

.btn.small { height: 28px; padding: 0 12px; font-size: 12px; align-self: flex-start; }

.checks { display: flex; flex-wrap: wrap; gap: 10px 18px; }
.check {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 13px;
  color: #374151;
  cursor: pointer;
  user-select: none;
}
.check input { accent-color: #2563eb; cursor: pointer; }

.pwd-box {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 14px 16px;
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.pwd-label { font-size: 12px; color: #6b7280; }
.pwd-text {
  font-size: 17px;
  font-weight: 600;
  color: #111827;
  word-break: break-all;
  letter-spacing: .5px;
  font-family: Consolas, "Courier New", monospace;
}
.pwd-text.mono { font-size: 15px; }
.pwd-meta { font-size: 12px; color: #6b7280; }
.st-strong { color: #16a34a; font-weight: 600; }
.st-mid { color: #d97706; font-weight: 600; }
.st-weak { color: #dc2626; font-weight: 600; }

.hist-list { display: flex; flex-direction: column; gap: 6px; }
.hist-item {
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 6px;
  padding: 8px 12px;
  font-size: 13px;
  font-family: Consolas, "Courier New", monospace;
  color: #374151;
  cursor: pointer;
  transition: all .15s;
  word-break: break-all;
}
.hist-item:hover { border-color: #2563eb; color: #2563eb; }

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
