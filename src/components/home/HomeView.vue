<template>
  <section class="main-body home-body">
    <div class="home-top">
      <div class="home-title">🖥️ 系统信息</div>
      <div class="home-actions">
        <span v-if="loading" class="home-status loading">正在采集…</span>
        <span v-else-if="error" class="home-status error">⚠ {{ error }}</span>
        <span v-else-if="info" class="home-status">最后刷新：{{ refreshedAt }}</span>
        <button class="btn" :disabled="loading" @click="load()">🔄 刷新</button>
      </div>
    </div>

    <!-- 首次加载：正中间显示采集提示（数据出来后自动消失） -->
    <div v-if="loading && !info" class="home-loading">
      <div class="loader-ring"></div>
      <div class="loader-text">正在采集系统信息…</div>
      <div class="loader-sub">正在读取 CPU / 内存 / 磁盘 / GPU 信息，请稍候</div>
    </div>

    <div v-else-if="info" class="home-grid">
      <!-- 系统信息 -->
      <div class="info-card">
        <div class="info-card-title">🖥️ 系统信息</div>
        <div class="info-list">
          <div class="info-row">
            <span class="k">系统名称</span>
            <span class="v">{{ info.osName || '未获取到' }}</span>
          </div>
          <div class="info-row">
            <span class="k">系统版本号</span>
            <span class="v">{{ info.osDisplayVersion || info.osVersion || '未获取到' }}</span>
          </div>
          <div class="info-row" v-if="info.osBuild">
            <span class="k">系统 Build</span>
            <span class="v">{{ info.osBuild }}</span>
          </div>
          <div class="info-row">
            <span class="k">系统架构</span>
            <span class="v">{{ info.osArch || '未获取到' }}</span>
          </div>
          <div class="info-row">
            <span class="k">主机名</span>
            <span class="v">{{ info.hostName || '未获取到' }}</span>
          </div>
          <div class="info-row">
            <span class="k">机器序列号</span>
            <span class="v">{{ info.biosSerial || '未获取到' }}</span>
          </div>
        </div>
      </div>

      <!-- CPU -->
      <div class="info-card">
        <div class="info-card-title">🧠 CPU</div>
        <div class="info-list">
          <div class="info-row">
            <span class="k">型号</span>
            <span class="v">{{ info.cpuName || '未获取到' }}</span>
          </div>
          <div class="info-row">
            <span class="k">物理核心</span>
            <span class="v">{{ info.cpuCores ?? '未获取到' }}</span>
          </div>
          <div class="info-row">
            <span class="k">逻辑线程</span>
            <span class="v">{{ info.cpuThreads ?? '未获取到' }}</span>
          </div>
        </div>
      </div>

      <!-- 内存 -->
      <div class="info-card">
        <div class="info-card-title">💾 内存</div>
        <div class="info-list">
          <div class="info-row">
            <span class="k">总容量</span>
            <span class="v">{{ info.memTotalGb }} GB</span>
          </div>
          <div class="info-row">
            <span class="k">已使用</span>
            <span class="v">{{ usedMemGb }} GB（{{ memUsedPct }}%）</span>
          </div>
          <div class="info-row">
            <span class="k">可用</span>
            <span class="v">{{ info.memFreeGb }} GB</span>
          </div>
        </div>
        <div class="bar">
          <div
            class="bar-fill"
            :class="barClass(memUsedPct)"
            :style="{ width: memUsedPct + '%' }"
          ></div>
        </div>
        <div class="bar-caption">内存使用率 {{ memUsedPct }}%</div>
      </div>

      <!-- GPU -->
      <div class="info-card">
        <div class="info-card-title">🎮 GPU</div>
        <div v-if="!info.gpus || !info.gpus.length" class="empty-tip">未检测到显卡</div>
        <div v-else class="gpu-list">
          <div v-for="(g, idx) in info.gpus" :key="idx" class="gpu-item">
            <div class="gpu-head">
              <span class="gpu-name">{{ g.name || '未知型号' }}</span>
              <span class="gpu-vram">显存 {{ g.vramGb }} GB</span>
            </div>
            <div class="info-row">
              <span class="k">驱动版本</span>
              <span class="v">{{ g.driverVersion || '未获取到' }}</span>
            </div>
            <div class="info-row">
              <span class="k">驱动日期</span>
              <span class="v">{{ g.driverDate || '未获取到' }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- 网卡状态 -->
      <div class="info-card">
        <div class="info-card-title">🌐 网卡状态</div>
        <div v-if="!info.nets || !info.nets.length" class="empty-tip">未检测到网卡</div>
        <div v-else class="net-list">
          <div v-for="(n, idx) in info.nets" :key="idx" class="net-item">
            <div class="net-head">
              <span class="net-name">{{ n.name || '未知网卡' }}</span>
              <span class="net-status" :class="netStatusClass(n.status)">{{ netStatusText(n.status) }}</span>
            </div>
            <div class="info-row">
              <span class="k">IP 地址</span>
              <span class="v">{{ n.ipv4 || '未分配' }}</span>
            </div>
            <div class="info-row" v-if="n.ipv4">
              <span class="k">网关</span>
              <span class="v">{{ n.gateway || '未获取到' }}</span>
            </div>
            <div class="info-row" v-if="n.ipv4">
              <span class="k">DNS</span>
              <span class="v">{{ n.dns || '未获取到' }}</span>
            </div>
            <div class="info-row">
              <span class="k">MAC</span>
              <span class="v">{{ n.mac || '未获取到' }}</span>
            </div>
            <div class="info-row" v-if="n.speedMbps > 0">
              <span class="k">连接速度</span>
              <span class="v">{{ speedText(n.speedMbps) }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- 磁盘 -->
      <div class="info-card">
        <div class="info-card-title">💿 磁盘</div>
        <div v-if="!info.disks || !info.disks.length" class="empty-tip">未检测到磁盘</div>
        <div v-else class="disk-list">
          <div v-for="d in info.disks" :key="d.device" class="disk-item">
            <div class="disk-head">
              <span class="disk-name">{{ d.device }}</span>
              <span class="disk-cap">
                {{ d.sizeGb }} GB · 可用 {{ d.freeGb }} GB（{{ diskUsedPct(d) }}%）
              </span>
            </div>
            <div class="bar">
              <div
                class="bar-fill"
                :class="barClass(diskUsedPct(d))"
                :style="{ width: diskUsedPct(d) + '%' }"
              ></div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <div v-else-if="!loading && !error" class="empty-state">点击「刷新」采集本机系统信息</div>
  </section>
</template>

<script setup>
import { api } from './../../api'
import { ref, computed, onMounted } from 'vue'

const info = ref(null)
const loading = ref(false)
const error = ref('')
const refreshedAt = ref('')

const usedMemGb = computed(() =>
  info.value ? Math.round((info.value.memTotalGb - info.value.memFreeGb) * 100) / 100 : 0
)
const memUsedPct = computed(() =>
  info.value && info.value.memTotalGb > 0
    ? Math.round((1 - info.value.memFreeGb / info.value.memTotalGb) * 100)
    : 0
)

function diskUsedPct(d) {
  if (!d.sizeGb || d.sizeGb <= 0) return 0
  return Math.round((1 - d.freeGb / d.sizeGb) * 100)
}

/* ===== 网卡状态辅助 ===== */
function netStatusText(s) {
  if (s === 'Up') return '已连接'
  if (s === 'Disconnected') return '未连接'
  if (s === 'Down') return '已禁用'
  return s || '未知'
}

function netStatusClass(s) {
  return s === 'Up' ? 'net-up' : 'net-down'
}

function speedText(mbps) {
  if (!mbps || mbps <= 0) return ''
  return mbps >= 1000 ? `${(mbps / 1000).toFixed(1)} Gbps` : `${mbps} Mbps`
}

function barClass(pct) {
  if (pct >= 90) return 'bar-danger'
  if (pct >= 70) return 'bar-warn'
  return ''
}

async function load() {
  if (!api) {
    error.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  loading.value = true
  error.value = ''
  try {
    const res = await api.getSystemInfo()
    if (res && res.ok) {
      info.value = res.data
      refreshedAt.value = new Date().toLocaleTimeString()
    } else {
      error.value = (res && res.error) || '采集失败'
    }
  } catch (e) {
    error.value = `采集异常: ${e.message}`
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>

<style scoped>
/* ===== 主页：系统信息一览 ===== */
.home-body {
  overflow: auto;
  display: flex;            /* 纵向布局，让加载提示能铺满剩余空间居中 */
  flex-direction: column;
}

/* 正中间加载提示（首次采集时显示） */
.home-loading {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 12px;
  padding-bottom: 60px;     /* 视觉上略微上移，抵消顶部标题栏，更居中 */
}
.loader-ring {
  width: 46px;
  height: 46px;
  border: 4px solid #e5e7eb;
  border-top-color: #2563eb;
  border-radius: 50%;
  animation: loader-spin .8s linear infinite;
}
@keyframes loader-spin {
  to { transform: rotate(360deg); }
}
.loader-text {
  font-size: 15px;
  font-weight: 600;
  color: #111827;
}
.loader-sub {
  font-size: 12px;
  color: #9ca3af;
}
.home-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 16px;
}
.home-title {
  font-size: 16px;
  font-weight: 600;
  color: #111827;
}
.home-actions {
  display: flex;
  align-items: center;
  gap: 12px;
}
.home-status {
  font-size: 12px;
  color: #6b7280;
}
.home-status.loading { color: #2563eb; font-weight: 500; }
.home-status.error { color: #dc2626; font-weight: 600; }
.btn {
  flex-shrink: 0;
  height: 34px;
  padding: 0 16px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #ffffff;
  color: #374151;
  font-size: 13px;
  cursor: pointer;
  transition: all .15s;
}


/* 信息卡片网格：随宽度自适应；所有卡片固定等高（300px），内容超出的卡片内部单独滚动 */
.home-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(300px, 1fr));
  grid-auto-rows: 300px;            /* 固定行高：所有卡片高度一致 */
  gap: 16px;
}
.info-card {
  height: 100%;                     /* 撑满固定行高 */
  min-height: 0;
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  padding: 18px 20px;
  display: flex;
  flex-direction: column;
  gap: 12px;
  overflow: hidden;                 /* 超出部分不撑破卡片，交给内容区滚动 */
}
.info-card-title {
  flex-shrink: 0;                   /* 标题固定，不随内容滚动 */
  font-size: 14px;
  font-weight: 600;
  color: #111827;
  padding-bottom: 10px;
  border-bottom: 1px solid #eef0f3;
}
/* 内容区：占满剩余空间，超出时卡片内部出现滚动条（各卡片独立） */
.info-list, .gpu-list, .net-list, .disk-list {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 9px;
  padding-right: 4px;               /* 给滚动条留点空间，文字不贴边 */
}

/* 信息行 */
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

/* GPU 列表 */
.gpu-item { display: flex; flex-direction: column; gap: 6px; }
.gpu-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  font-size: 13px;
}
.gpu-name { font-weight: 600; color: #111827; word-break: break-all; }
.gpu-vram { flex-shrink: 0; font-size: 12px; color: #2563eb; font-weight: 600; }

/* 网卡列表 */
.net-item { display: flex; flex-direction: column; gap: 5px; }
.net-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  font-size: 13px;
}
.net-name { font-weight: 600; color: #111827; word-break: break-all; }
/* 状态徽章：已连接绿 / 未连接红 */
.net-status {
  flex-shrink: 0;
  font-size: 11px;
  font-weight: 600;
  padding: 2px 10px;
  border-radius: 999px;
}
.net-status.net-up { background: #dcfce7; color: #16a34a; }
.net-status.net-down { background: #fee2e2; color: #dc2626; }

/* 磁盘列表 */
.disk-item { display: flex; flex-direction: column; gap: 6px; }
.disk-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  font-size: 13px;
}
.disk-name { font-weight: 600; color: #111827; }
.disk-cap { font-size: 12px; color: #6b7280; }

/* 使用率进度条：蓝色，≥70% 黄、≥90% 红 */
.bar {
  height: 8px;
  background: #eef0f3;
  border-radius: 4px;
  overflow: hidden;
}
.bar-fill {
  height: 100%;
  background: #2563eb;
  border-radius: 4px;
  transition: width .3s ease;
}
.bar-fill.bar-warn { background: #f59e0b; }
.bar-fill.bar-danger { background: #dc2626; }
.bar-caption {
  font-size: 11px;
  color: #9ca3af;
}

/* 空状态提示 */
.empty-tip {
  flex: 1;
  min-height: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 13px;
  color: #9ca3af;
  padding: 20px 0;
  text-align: center;
}
.empty-state {
  margin-top: 60px;
  text-align: center;
  font-size: 13px;
  color: #9ca3af;
}

/* 卡片内部滚动条：半隐藏（默认极淡，悬停/滚动时变明显） */
.info-list::-webkit-scrollbar, .gpu-list::-webkit-scrollbar,
.net-list::-webkit-scrollbar, .disk-list::-webkit-scrollbar {
  width: 6px;
}
.info-list::-webkit-scrollbar-thumb, .gpu-list::-webkit-scrollbar-thumb,
.net-list::-webkit-scrollbar-thumb, .disk-list::-webkit-scrollbar-thumb {
  background: rgba(0, 0, 0, .12);
  border-radius: 3px;
  transition: background .2s ease;
}
.info-list:hover::-webkit-scrollbar-thumb, .gpu-list:hover::-webkit-scrollbar-thumb,
.net-list:hover::-webkit-scrollbar-thumb, .disk-list:hover::-webkit-scrollbar-thumb,
.info-list::-webkit-scrollbar-thumb:hover, .gpu-list::-webkit-scrollbar-thumb:hover,
.net-list::-webkit-scrollbar-thumb:hover, .disk-list::-webkit-scrollbar-thumb:hover {
  background: rgba(0, 0, 0, .38);
}
.info-list::-webkit-scrollbar-track, .gpu-list::-webkit-scrollbar-track,
.net-list::-webkit-scrollbar-track, .disk-list::-webkit-scrollbar-track {
  background: transparent;
}
</style>
