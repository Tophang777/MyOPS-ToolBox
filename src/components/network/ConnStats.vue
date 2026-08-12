<template>
  <div class="module">
    <div class="module-title">网络连接统计</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">当前所有 TCP 连接按状态 / 进程聚合，排查连接数打满、异常外联</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '采集中…' : '🔄 采集统计' }}
        </button>
        <span v-if="refreshedAt" class="check-time">上次采集：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在采集网络连接…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="net-info">
        <span class="net-item">总连接：<b>{{ info.total }}</b></span>
        <span class="net-item">已建立：<b class="num-on">{{ info.estab }}</b></span>
        <span class="net-item">统计时间：<b class="mono">{{ refreshedAt }}</b></span>
      </div>

      <div class="cols">
        <!-- 按状态 -->
        <div class="col">
          <div class="col-title">按连接状态</div>
          <div class="table-wrap sm">
            <table class="dev-table">
              <thead>
                <tr>
                  <th>状态</th>
                  <th style="width: 90px">数量</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="(s, idx) in info.byState" :key="idx">
                  <td>
                    <span class="badge" :class="stateClass(s.state)">
                      {{ stateText(s.state) }}
                    </span>
                  </td>
                  <td class="mono num">{{ s.count }}</td>
                </tr>
                <tr v-if="!info.byState || !info.byState.length">
                  <td colspan="2" class="empty-cell">无数据</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

        <!-- 按进程 -->
        <div class="col">
          <div class="col-title">按进程（Top 30）</div>
          <div class="table-wrap sm">
            <table class="dev-table">
              <thead>
                <tr>
                  <th>进程</th>
                  <th style="width: 70px">PID</th>
                  <th style="width: 90px">连接数</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="(p, idx) in info.byProc" :key="idx">
                  <td class="proc-cell">{{ p.name }}</td>
                  <td class="mono">{{ p.pid }}</td>
                  <td class="mono num">{{ p.count }}</td>
                </tr>
                <tr v-if="!info.byProc || !info.byProc.length">
                  <td colspan="3" class="empty-cell">无数据</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { useAsyncState } from '../../composables/useAsyncState'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.getConnStats(),
  {
    auto: true,
    errorPrefix: '采集'
  }
)

/* TCP 连接状态中英对照（Get-NetTCPConnection 的 State 枚举值） */
const STATE_CN = {
  Closed: '已关闭',
  CloseWait: '等待关闭',
  Closing: '正在关闭',
  DeleteTcb: '删除 TCB',
  Established: '已建立',
  FinWait1: '等待结束 1',
  FinWait2: '等待结束 2',
  LastAck: '最后确认',
  Listen: '监听中',
  SynReceived: '收到 SYN',
  SynSent: '发送 SYN',
  TimeWait: '超时等待',
  Unknown: '未知'
}

/** 状态显示：英文（中文），如 TimeWait（超时等待） */
function stateText(state) {
  const cn = STATE_CN[state]
  return cn ? `${state}（${cn}）` : state
}

function stateClass(state) {
  const s = String(state || '').toLowerCase()
  if (s === 'established') return 'badge-on'
  if (s === 'listen') return 'badge-info'
  if (s === 'timewait' || s === 'time_wait') return 'badge-warn'
  if (s === 'syn_sent') return 'badge-warn'
  return 'badge-off'
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }
.module-title { font-size: 16px; font-weight: 600; margin-bottom: 14px; color: #111827; }
.group { margin-bottom: 12px; flex-shrink: 0; }
.group-label {
  font-size: 12px;
  color: #6b7280;
  margin-bottom: 6px;
  font-weight: 500;
}
.tool-row { display: flex; align-items: center; gap: 12px; }
.check-time { font-size: 12px; color: #9ca3af; }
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
.btn:hover:not(:disabled) { border-color: #2563eb; color: #2563eb; }
.btn.primary { background: #2563eb; border-color: #2563eb; color: #ffffff; }
.btn.primary:hover:not(:disabled) { background: #1d4ed8; }
.btn:disabled { opacity: .5; cursor: not-allowed; }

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
.num { font-weight: 600; color: #111827; }

.state-box {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 14px;
}
.state-text { font-size: 13px; color: #9ca3af; }
.state-text.error { color: #dc2626; }
.spinner {
  width: 32px;
  height: 32px;
  border: 3px solid #e5e7eb;
  border-top-color: #2563eb;
  border-radius: 50%;
  animation: spin .8s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg); } }

.result-wrap { flex: 1; min-height: 0; display: flex; flex-direction: column; }
.cols {
  flex: 1;
  min-height: 0;
  display: grid;
  grid-template-columns: 1fr 1.4fr;
  gap: 14px;
}
.col { display: flex; flex-direction: column; min-height: 0; }
.col-title {
  font-size: 13px;
  font-weight: 600;
  color: #374151;
  margin-bottom: 8px;
}
.table-wrap.sm {
  flex: 1;
  min-height: 0;
  overflow: auto;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  background: #ffffff;
  padding-right: 6px;
}
.dev-table { width: 100%; border-collapse: collapse; font-size: 13px; }
.dev-table th {
  position: sticky;
  top: 0;
  background: #f8fafc;
  color: #6b7280;
  font-weight: 600;
  text-align: left;
  padding: 9px 12px;
  border-bottom: 1px solid #e5e7eb;
  white-space: nowrap;
  z-index: 1;
}
.dev-table td {
  padding: 8px 12px;
  border-bottom: 1px solid #f1f5f9;
  color: #1f2937;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
  max-width: 200px;
}
.dev-table tbody tr:hover { background: #f8fafc; }
.dev-table tbody tr:last-child td { border-bottom: none; }
.proc-cell { font-weight: 500; }
.empty-cell { text-align: center; color: #9ca3af; }
.badge {
  display: inline-block;
  font-size: 11.5px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
  white-space: nowrap;
}
.badge-on { background: #dcfce7; color: #16a34a; }
.badge-info { background: #dbeafe; color: #2563eb; }
.badge-warn { background: #fef3c7; color: #d97706; }
.badge-off { background: #fee2e2; color: #dc2626; }
</style>
