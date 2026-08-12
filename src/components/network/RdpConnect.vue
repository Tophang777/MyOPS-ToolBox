<template>
  <div class="module">
    <div class="module-title">远程桌面连接器</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">封装 mstsc：输入 IP 快速连接远程桌面（自动生成 .rdp 配置）</div>
      <div class="form-row">
        <input class="input host" v-model="host" placeholder="目标 IP 或域名，如 192.168.1.10" @keyup.enter="connect()" />
        <input class="input user" v-model="username" placeholder="用户名（可选）如 administrator" @keyup.enter="connect()" />
        <input class="input port" v-model="port" placeholder="端口（默认 3389）" @keyup.enter="connect()" />
      </div>
      <div class="opt-row">
        <label class="chk">
          <input type="checkbox" v-model="fullscreen" />
          全屏连接
        </label>
        <button class="btn primary" :disabled="busy" @click="connect()">
          {{ busy ? '连接中…' : '🖥️ 连接远程桌面' }}
        </button>
        <span v-if="msg" class="msg" :class="{ err: msgErr }">{{ msg }}</span>
      </div>
    </div>

    <!-- 使用说明 -->
    <div class="tips">
      <div class="tips-title">💡 说明</div>
      <ul class="tips-list">
        <li>点击连接后会自动生成临时 .rdp 配置文件并调用 mstsc，等价于手动配置「远程桌面连接」</li>
        <li>未填用户名时，mstsc 会弹出凭据窗口，由你输入账号密码</li>
        <li>填写用户名时建议用「域名\用户名」格式（如 CORP\admin）</li>
        <li>端口非默认 3389 时填写自定义端口（如 3390）</li>
      </ul>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

const host = ref('')
const username = ref('')
const port = ref('')
const fullscreen = ref(false)
const busy = ref(false)
const msg = ref('')
const msgErr = ref(false)

async function connect() {
  if (busy.value) return
  if (!api) {
    msg.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    msgErr.value = true
    return
  }
  busy.value = true
  msg.value = ''
  msgErr.value = false
  try {
    const res = await api.rdpConnect(host.value, username.value, port.value, fullscreen.value)
    if (res && res.ok) {
      msg.value = `✅ 已启动远程桌面，正在连接 ${host.value}…`
    } else {
      msgErr.value = true
      msg.value = `❌ ${(res && res.error) || '启动失败'}`
    }
  } catch (e) {
    msgErr.value = true
    msg.value = `❌ 连接异常: ${e.message}`
  } finally {
    busy.value = false
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 16px; flex-shrink: 0; }

.form-row { display: flex; gap: 10px; }
.input {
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
.input.host { flex: 1.6; min-width: 0; }
.input.user { flex: 1.4; min-width: 0; }
.input.port { flex: 0.7; min-width: 0; }
.opt-row {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-top: 10px;
}
.chk {
  display: flex;
  align-items: center;
  gap: 5px;
  font-size: 13px;
  color: #374151;
  cursor: pointer;
}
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

.msg { font-size: 13px; color: #16a34a; }
.msg.err { color: #dc2626; }

.tips {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 10px;
  padding: 16px 20px;
}
.tips-title { font-size: 13px; font-weight: 600; color: #374151; margin-bottom: 8px; }
.tips-list {
  margin: 0;
  padding-left: 20px;
  font-size: 13px;
  line-height: 2;
  color: #4b5563;
}
</style>
