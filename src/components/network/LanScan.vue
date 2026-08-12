<template>
  <div class="module">
    <div class="module-title">内网设备扫描</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">扫描当前内网中的在线主机设备（IP / 主机名 / MAC）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '扫描中…' : '🔍 开始扫描' }}
        </button>
        <button class="btn" :disabled="!info || !info.devices || !info.devices.length" @click="copyList()">
          📋 复制列表
        </button>
        <span v-if="copyMsg" class="copy-msg">{{ copyMsg }}</span>
        <span v-if="refreshedAt" class="check-time">上次扫描：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 网段信息条 -->
    <div v-if="info" class="net-info">
      <span class="net-item">本机 IP：<b class="mono">{{ info.localIp }}</b></span>
      <span class="net-item">网段：<b class="mono">{{ info.network }}</b></span>
      <span class="net-item">网关：<b class="mono">{{ info.gateway || '—' }}</b></span>
      <span class="net-item">扫描数：<b>{{ info.scanned }}</b></span>
      <span class="net-item">发现设备：<b class="num-on">{{ info.deviceCount }}</b> 台</span>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在扫描内网设备…（并行 Ping 整个网段，约 3-8 秒）</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 空结果 -->
    <div v-else-if="info && (!info.devices || !info.devices.length)" class="state-box">
      <div class="state-text">未发现在线设备</div>
    </div>

    <!-- 结果表格 -->
    <div v-else-if="info && info.devices.length" class="table-wrap">
      <table class="dev-table">
        <thead>
          <tr>
            <th style="width: 140px">IP 地址</th>
            <th>主机名</th>
            <th style="width: 170px">MAC 地址</th>
            <th style="width: 100px">状态</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="d in info.devices" :key="d.ip">
            <td class="mono">{{ d.ip }}</td>
            <td class="host-cell">{{ d.hostname || '—' }}</td>
            <td class="mono">{{ d.mac || '—' }}</td>
            <td>
              <span class="badge" :class="d.online ? 'badge-on' : 'badge-arp'">
                {{ d.online ? '🟢 在线' : '🟡 可达' }}
              </span>
            </td>
          </tr>
        </tbody>
      </table>
      <div class="table-foot">
        🟢 在线 = Ping 响应；🟡 可达 = 未响应 Ping，但 ARP 邻居表中可见（可能禁 Ping 的设备）
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { useAsyncState } from '../../composables/useAsyncState'
import { useCopy } from '../../composables/useCopy'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.scanLan(),
  {
    auto: true,
    errorPrefix: '扫描'
  }
)
const { copy, copyMsg } = useCopy()

function copyList() {
  if (!info.value || !info.value.devices.length) return
  const lines = info.value.devices.map(
    (d) => `${d.ip}\t${d.hostname || ''}\t${d.mac || ''}\t${d.online ? '在线' : '可达'}`
  )
  copy('IP\t主机名\tMAC\t状态\n' + lines.join('\n'))
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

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


/* 网段信息条 */
.net-info {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 20px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px 16px;
  margin-bottom: 12px;
  font-size: 13px;
  color: #374151;
}
.net-item b { font-weight: 600; color: #111827; }
.num-on { color: #2563eb; }
.mono { font-family: Consolas, Menlo, monospace; font-size: 12.5px; }

/* 加载/空/错误状态 */
.state-box {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 14px;
}


/* 结果表格 */
.table-wrap {
  flex: 1;
  min-height: 0;
  overflow: auto;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #ffffff;
  padding-right: 6px;
}
.dev-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 13px;
}
.dev-table th {
  position: sticky;
  top: 0;
  background: #f8fafc;
  color: #6b7280;
  font-weight: 600;
  text-align: left;
  padding: 10px 12px;
  border-bottom: 1px solid #e5e7eb;
  white-space: nowrap;
  z-index: 1;
}
.dev-table td {
  padding: 9px 12px;
  border-bottom: 1px solid #f1f5f9;
  color: #1f2937;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  max-width: 260px;
}
.dev-table tbody tr:hover { background: #f8fafc; }
.dev-table tbody tr:last-child td { border-bottom: none; }
.host-cell { max-width: 220px; }
.badge {
  display: inline-block;
  font-size: 12px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
  white-space: nowrap;
}
.badge-on { background: #dcfce7; color: #16a34a; }
.badge-arp { background: #fef3c7; color: #d97706; }

</style>
