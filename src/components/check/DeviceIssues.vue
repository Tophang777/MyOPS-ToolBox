<template>
  <div class="module">
    <div class="module-title">设备管理器问题检查</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">检查存在问题的设备（设备管理器中的黄色感叹号）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '检查中…' : '检查问题设备' }}
        </button>
        <span v-if="info" class="check-time">发现 {{ info.total }} 个问题设备 · 上次检查：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在读取设备信息…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 空结果：全部正常 -->
    <div v-else-if="info && !info.devices.length" class="state-box">
      <div class="ok-icon">✅</div>
      <div class="state-text">未发现问题设备，所有设备运行正常</div>
    </div>

    <!-- 问题设备列表 -->
    <div v-else-if="info" class="dev-list">
      <div v-for="(d, idx) in info.devices" :key="idx" class="dev-item">
        <div class="dev-head">
          <span class="dev-badge badge-err">⚠ 问题</span>
          <span class="dev-name">{{ d.name || '（未知设备）' }}</span>
        </div>
        <div class="dev-rows">
          <div class="info-row">
            <span class="k">问题描述</span>
            <span class="v">{{ problemText(d.errorCode) }}</span>
          </div>
          <div class="info-row">
            <span class="k">状态</span>
            <span class="v">{{ d.status || '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">类别</span>
            <span class="v">{{ d.className || '—' }}</span>
          </div>
          <div class="info-row">
            <span class="k">制造商</span>
            <span class="v">{{ d.manufacturer || '—' }}</span>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { useAsyncState } from '../../composables/useAsyncState'

/** 常见问题码（CM_PROB_*）描述映射，与主进程保持一致 */
const PROBLEM_TEXT = {
  1: '设备未正确配置',
  3: '设备驱动程序已损坏，或系统内存不足',
  9: 'Windows 无法识别此设备',
  10: '设备无法启动',
  12: '找不到可用的资源',
  14: '需要重新启动计算机',
  18: '请重新安装设备驱动程序',
  19: '注册表可能已损坏',
  21: 'Windows 正在移除此设备',
  22: '设备已禁用',
  24: '设备不存在或未正确安装',
  28: '未安装设备驱动程序',
  31: '设备工作不正常',
  32: '此设备的驱动程序服务已禁用',
  33: 'Windows 无法确定此设备的资源需求',
  35: '系统固件没有足够信息',
  37: '驱动程序已返回错误',
  39: '设备驱动程序已损坏',
  40: '无法加载设备驱动程序',
  41: '系统加载驱动程序时出错',
  42: '系统加载驱动程序时出错',
  43: '设备报告问题（可能硬件故障）',
  44: '应用程序或服务已关闭此设备',
  45: '设备未连接到计算机',
  46: 'Windows 无法访问此设备',
  47: 'Windows 无法使用此设备',
  48: '软件已阻止此设备启动',
  52: '无法验证驱动程序的数字签名',
  53: '此设备已保留给 Windows 使用'
}

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.getDeviceIssues(),
  {
    auto: true,
    errorPrefix: '检查'
  }
)

function problemText(code) {
  return PROBLEM_TEXT[code] || `问题代码 ${code}`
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

/* 加载/错误/空状态：占满剩余空间居中 */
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
.ok-icon { font-size: 40px; }
.spinner {
  width: 32px;
  height: 32px;
  border: 3px solid #e5e7eb;
  border-top-color: #2563eb;
  border-radius: 50%;
  animation: spin .8s linear infinite;
}
@keyframes spin { to { transform: rotate(360deg); } }

/* 问题设备列表：超出自动滚动 */
.dev-list {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 10px;
  padding-right: 6px;
}
.dev-item {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 12px 14px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.dev-head {
  display: flex;
  align-items: center;
  gap: 10px;
  padding-bottom: 10px;
  border-bottom: 1px solid #eef0f3;
}
.dev-badge {
  flex-shrink: 0;
  font-size: 12px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
}
.badge-err { background: #fee2e2; color: #dc2626; }
.dev-name {
  font-size: 14px;
  font-weight: 600;
  color: #111827;
  word-break: break-all;
}
.dev-rows { display: flex; flex-direction: column; gap: 7px; }
.info-row {
  display: flex;
  gap: 12px;
  font-size: 13px;
  line-height: 1.6;
}
.k {
  flex-shrink: 0;
  width: 84px;
  color: #6b7280;
  font-weight: 500;
}
.v {
  color: #1f2937;
  word-break: break-all;
}
</style>
