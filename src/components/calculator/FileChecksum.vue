<template>
  <div class="module">
    <div class="group">
      <div class="group-label">选择校验算法</div>
      <div class="algo-picker">
        <div
          v-for="a in ALGOS"
          :key="a.value"
          class="algo-opt"
          :class="{ active: algo === a.value }"
          @click="algo = a.value"
        >
          {{ a.label }}
        </div>
      </div>
    </div>

    <div class="group">
      <div class="group-label">选择文件（大文件流式计算，不占内存）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="pickFile">
          {{ loading ? '计算中…' : (result ? '🔄 重新选择文件' : '📁 选择文件') }}
        </button>
        <span v-if="loading" class="status">正在计算 {{ algoLabel }}…</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在计算文件校验值，大文件可能需要几秒…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="warn-box">⚠ {{ error }}</div>

    <!-- 结果 -->
    <div v-else-if="result" class="result-box">
      <div class="result-title">✅ 校验结果</div>
      <div class="result-grid">
        <div class="result-row">
          <span class="rk">文件名</span>
          <span class="rv">{{ result.fileName }}</span>
        </div>
        <div class="result-row">
          <span class="rk">文件大小</span>
          <span class="rv">{{ sizeText }}</span>
        </div>
        <div class="result-row">
          <span class="rk">算法</span>
          <span class="rv">{{ algoLabel }}</span>
        </div>
        <div class="result-row hash-row">
          <span class="rk">校验值</span>
          <span class="rv mono">{{ result.hash }}</span>
          <button class="copy-btn" @click="copy(result.hash)">复制</button>
        </div>
      </div>

      <!-- 对比校验 -->
      <div class="group" style="margin-top: 14px;">
        <div class="group-label">🔍 对比校验（粘贴官方/对方提供的哈希值，自动判断是否一致）</div>
        <div class="tool-row">
          <input v-model="expectHash" class="ipt mono" placeholder="粘贴期望的哈希值" @input="compareHash" />
        </div>
        <div v-if="compareResult !== ''" class="cmp-result" :class="compareOk ? 'cmp-ok' : 'cmp-bad'">
          {{ compareResult }}
        </div>
      </div>
    </div>

    <div v-else class="empty-tip">选择文件后自动计算 MD5 / SHA1 / SHA256 校验值，用于验证下载的镜像、驱动、安装包是否完整</div>

    <div class="tip-box">
      💡 常用场景：下载的 ISO 镜像、驱动安装包与官网公布的校验值比对；一致（✅）说明文件完整未被篡改。
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, computed } from 'vue'

const ALGOS = [
  { value: 'md5', label: 'MD5' },
  { value: 'sha1', label: 'SHA1' },
  { value: 'sha256', label: 'SHA256' }
]

const algo = ref('sha256')
const loading = ref(false)
const error = ref('')
const result = ref(null)
const expectHash = ref('')
const compareResult = ref('')
const compareOk = ref(false)

const algoLabel = computed(() => ALGOS.find((a) => a.value === algo.value)?.label || algo.value)

const sizeText = computed(() => {
  if (!result.value) return ''
  const b = result.value.sizeBytes
  if (b < 1024) return `${b} B`
  if (b < 1024 * 1024) return `${(b / 1024).toFixed(2)} KB`
  if (b < 1024 * 1024 * 1024) return `${(b / 1024 / 1024).toFixed(2)} MB`
  return `${(b / 1024 / 1024 / 1024).toFixed(2)} GB`
})

async function pickFile() {
  if (loading.value) return
  if (!api) {
    error.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  loading.value = true
  error.value = ''
  compareResult.value = ''
  try {
    const res = await api.checksumFile(algo.value)
    if (res && res.ok) {
      result.value = res
      compareHash()
    } else if (res && res.canceled) {
      // 用户取消选择，无操作
    } else {
      error.value = (res && res.error) || '校验失败'
    }
  } catch (e) {
    error.value = `校验异常: ${e.message}`
  } finally {
    loading.value = false
  }
}

function compareHash() {
  const exp = String(expectHash.value || '').trim().toLowerCase()
  if (!exp || !result.value) {
    compareResult.value = ''
    return
  }
  compareOk.value = exp === result.value.hash.toLowerCase()
  compareResult.value = compareOk.value
    ? '✅ 校验值一致，文件完整'
    : '❌ 校验值不一致！文件可能损坏或被篡改（注意算法是否选对）'
}

function copy(text) {
  if (text) navigator.clipboard?.writeText(String(text)).catch(() => {})
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; overflow-y: auto; padding-right: 6px; }
.group { margin-bottom: 14px; }


.algo-picker { display: flex; gap: 8px; }
.algo-opt {
  padding: 7px 20px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 600;
  color: #6b7280;
  cursor: pointer;
  background: #fff;
  transition: all .15s;
}
.algo-opt:hover { border-color: #93c5fd; }
.algo-opt.active { border-color: #2563eb; background: #eaf1ff; color: #2563eb; }

.tool-row { display: flex; gap: 10px; align-items: center; }
.btn {
  height: 38px;
  padding: 0 20px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #fff;
  color: #374151;
  font-size: 14px;
  cursor: pointer;
  transition: all .15s;
  flex-shrink: 0;
}

.btn.primary { background: #2563eb; border-color: #2563eb; color: #fff; }

.status { font-size: 12px; color: #2563eb; }

.state-box {
  padding: 40px 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 12px;
}


.warn-box {
  padding: 12px 14px;
  background: #fee2e2;
  border: 1px solid #fecaca;
  border-radius: 8px;
  font-size: 13px;
  color: #b91c1c;
  line-height: 1.7;
}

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
.rk { flex-shrink: 0; width: 70px; font-size: 13px; color: #6b7280; font-weight: 500; }
.rv { flex: 1; font-size: 14px; color: #1f2937; word-break: break-all; }
.mono { font-family: Consolas, "Courier New", monospace; }
.hash-row .rv { font-size: 13px; }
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

.ipt {
  flex: 1;
  height: 38px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  outline: none;
  background: #fff;
  color: #1f2937;
  box-sizing: border-box;
}

.cmp-result { margin-top: 8px; font-size: 13px; font-weight: 600; }
.cmp-ok { color: #16a34a; }
.cmp-bad { color: #dc2626; }

.empty-tip {
  padding: 30px 0;
  text-align: center;
  font-size: 13px;
  color: #9ca3af;
  line-height: 1.8;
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
