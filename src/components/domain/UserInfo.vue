<template>
  <div class="module">
    <div class="module-title">域用户信息查询</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">输入域用户名，查询账号状态 / 所属组 / 密码信息（需在已加入域的环境运行）</div>
      <div class="form-row">
        <input class="input user" v-model="username" placeholder="域用户名，如 zhangsan" @keyup.enter="load()" />
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '查询中…' : '🔍 查询' }}
        </button>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在查询域用户信息…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果：AD 模块模式（结构化） -->
    <div v-else-if="info && info.mode === 'ad'" class="result">
      <!-- 头部状态 -->
      <div class="user-head">
        <div class="user-avatar">{{ avatarText }}</div>
        <div class="user-meta">
          <div class="user-name">{{ info.user.displayName || info.user.samAccountName }}</div>
          <div class="user-sam">{{ info.user.samAccountName }}</div>
        </div>
        <div class="user-badges">
          <span class="badge" :class="info.user.enabled ? 'badge-on' : 'badge-off'">
            {{ info.user.enabled ? '🟢 启用' : '🔴 禁用' }}
          </span>
          <span v-if="info.user.lockedOut" class="badge badge-off">🔒 已锁定</span>
          <span v-if="info.user.passwordExpired" class="badge badge-warn">⏰ 密码已过期</span>
          <span v-if="info.user.passwordNeverExpires" class="badge badge-info">∞ 密码永不过期</span>
        </div>
      </div>

      <!-- 基本信息 -->
      <div class="info-card">
        <div class="info-card-title">账号信息</div>
        <div class="info-list">
          <div class="info-row">
            <span class="k">显示名称</span>
            <span class="v">{{ info.user.displayName || '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">描述</span>
            <span class="v">{{ info.user.description || '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">创建时间</span>
            <span class="v">{{ info.user.created || '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">DN</span>
            <span class="v mono">{{ info.user.distinguishedName || '—' }}</span>
          </div>
        </div>
      </div>

      <!-- 登录 / 密码信息 -->
      <div class="info-card">
        <div class="info-card-title">登录与密码</div>
        <div class="info-list">
          <div class="info-row">
            <span class="k">最后登录</span>
            <span class="v">{{ info.user.lastLogonDate || '从未登录' }}</span>
          </div>
          <div class="info-row">
            <span class="k">密码设置时间</span>
            <span class="v">{{ info.user.passwordLastSet || '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">错误登录次数</span>
            <span class="v">{{ info.user.badLogonCount ?? 0 }}</span>
          </div>
          <div class="info-row">
            <span class="k">最后错误密码</span>
            <span class="v">{{ info.user.lastBadPasswordAttempt || '—' }}</span>
          </div>
        </div>
      </div>

      <!-- 所属组 -->
      <div class="info-card">
        <div class="info-card-title">所属组（{{ info.groups.length }} 个）</div>
        <div v-if="!info.groups.length" class="empty-tip">未加入任何组</div>
        <div v-else class="group-chips">
          <span v-for="g in info.groups" :key="g" class="group-chip">{{ g }}</span>
        </div>
      </div>
    </div>

    <!-- 结果：net user 回退模式（原始文本） -->
    <div v-else-if="info && info.mode === 'net'" class="result">
      <div class="net-tip">⚠ Get-ADUser 不可用，已使用 net user /domain 查询：{{ info.adError || 'AD 模块未安装' }}</div>
      <pre class="net-raw">{{ info.raw }}</pre>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref, computed } from 'vue'

const username = ref('')
const info = ref(null)
const loading = ref(false)
const error = ref('')

const avatarText = computed(() => {
  const name = (info.value && info.value.user && (info.value.user.displayName || info.value.user.samAccountName)) || '?'
  return name.trim().charAt(0).toUpperCase() || '?'
})

async function load() {
  if (loading.value) return
  if (!api) {
    error.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  loading.value = true
  error.value = ''
  info.value = null
  try {
    const res = await api.queryDomainUser(username.value)
    if (res && res.ok) {
      info.value = res.data
    } else {
      error.value = (res && res.error) || '查询失败'
    }
  } catch (e) {
    error.value = `查询异常: ${e.message}`
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.form-row { display: flex; gap: 10px; }
.input {
  flex: 1;
  min-width: 0;
  height: 38px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  color: #1f2937;
  outline: none;
  transition: border-color .15s;
}
.input:focus { border-color: #2563eb; }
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


.state-box {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 14px;
}


/* 结果区：超出自动滚动 */
.result {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding-right: 6px;
}

/* 用户头部 */
.user-head {
  display: flex;
  align-items: center;
  gap: 14px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 10px;
  padding: 14px 18px;
}
.user-avatar {
  width: 46px;
  height: 46px;
  border-radius: 50%;
  background: #e2e8f0;
  color: #374151;
  font-size: 20px;
  font-weight: 700;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
.user-meta { flex: 1; min-width: 0; }
.user-name { font-size: 16px; font-weight: 700; color: #111827; }
.user-sam { font-size: 12px; color: #6b7280; margin-top: 2px; }
.user-badges { display: flex; flex-wrap: wrap; gap: 6px; justify-content: flex-end; }
.badge {
  display: inline-block;
  font-size: 12px;
  font-weight: 600;
  padding: 3px 10px;
  border-radius: 999px;
  white-space: nowrap;
}
.badge-on { background: #dcfce7; color: #16a34a; }
.badge-off { background: #fee2e2; color: #dc2626; }
.badge-warn { background: #fef3c7; color: #d97706; }
.badge-info { background: #e0f2fe; color: #0284c7; }

/* 信息卡 */
.info-card {
  background: #ffffff;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 14px 16px;
}
.info-card-title {
  font-size: 13px;
  font-weight: 600;
  color: #374151;
  padding-bottom: 8px;
  margin-bottom: 10px;
  border-bottom: 1px solid #eef0f3;
}
.info-list { display: flex; flex-direction: column; gap: 8px; }
.info-row {
  display: flex;
  gap: 12px;
  font-size: 13px;
  line-height: 1.6;
}
.k {
  flex-shrink: 0;
  width: 110px;
  color: #6b7280;
  font-weight: 500;
}
.v {
  color: #1f2937;
  word-break: break-all;
}
.mono { font-family: Consolas, Menlo, monospace; font-size: 12.5px; }
.empty-tip { font-size: 13px; color: #9ca3af; }

/* 组 chips */
.group-chips { display: flex; flex-wrap: wrap; gap: 8px; }
.group-chip {
  background: #eef2ff;
  color: #3730a3;
  font-size: 12px;
  font-weight: 500;
  padding: 4px 12px;
  border-radius: 999px;
}

/* net 回退模式 */
.net-tip {
  background: #fffbeb;
  border: 1px solid #fde68a;
  color: #92400e;
  font-size: 12px;
  border-radius: 8px;
  padding: 10px 14px;
}
.net-raw {
  flex: 1;
  min-height: 0;
  overflow: auto;
  background: #0f172a;
  color: #e2e8f0;
  font-family: Consolas, Menlo, "Courier New", monospace;
  font-size: 13px;
  line-height: 1.7;
  border-radius: 8px;
  padding: 14px 16px;
  white-space: pre-wrap;
  word-break: break-all;
  margin: 0;
}
</style>
