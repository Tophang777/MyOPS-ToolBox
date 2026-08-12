<template>
  <!-- 工具窗口模式：独立功能窗口中只渲染对应组件（无侧栏/无搜索/无弹窗） -->
  <div v-if="isToolWindow" class="tool-window">
    <component :is="activeComp" v-bind="activeProps" />
    <div v-if="!activeComp" class="placeholder">
      <div class="placeholder-icon">▣</div>
      <div class="placeholder-title">未知功能</div>
      <div class="placeholder-text">未找到对应的功能组件</div>
    </div>
  </div>

  <!-- 主界面模式 -->
  <div v-else class="app-shell">
    <!-- 左侧：工具汇总（宽度随文本自适应） -->
    <aside class="sidebar" ref="sidebarRef">
      <div class="logo">
        <span class="logo-icon">🛠</span>
        <span class="logo-text" ref="logoTextRef" v-show="!hideLogoText">运维工具箱</span>
      </div>
      <nav class="nav">
        <div
          class="nav-item"
          :class="{ active: currentView === 'home' }"
          @click="openHome()"
        >🏠 主页</div>
        <div
          class="nav-item"
          :class="{ active: currentView === 'tools' && activeGroup === '' }"
          @click="selectGroup('')"
        >全部工具</div>
        <div
          v-for="g in groupNames"
          :key="g"
          class="nav-item"
          :class="{ active: currentView === 'tools' && activeGroup === g }"
          @click="selectGroup(g)"
        >{{ g }}</div>
      </nav>
      <div class="sidebar-footer">
        <div class="about-entry" :class="{ active: currentView === 'about' }" @click="openAbout()">
          <span class="about-icon">ℹ️</span>
          <span class="about-text">关于</span>
        </div>
        <div class="version-text">v{{ version }}</div>
      </div>
    </aside>

    <!-- 右侧：视图区 -->
    <main class="main">
      <header class="main-header">
        <span class="header-title">{{ headerTitle }}</span>
        <!-- 搜索框：仅工具视图显示（主页/关于不参与搜索） -->
        <div v-if="currentView === 'tools'" class="header-search">
          <input
            v-model="searchText"
            class="search-input"
            type="text"
            placeholder="🔍 搜索功能（标题 / 描述 / 分组）"
            @keyup.esc="searchText = ''"
          />
          <button v-if="searchText" class="search-clear" title="清空" @click="searchText = ''">✕</button>
        </div>
      </header>

      <!-- 视图：主页（系统信息） -->
      <component :is="homeViewComp" v-if="currentView === 'home'" />
      <!-- 视图：软件关于 -->
      <component :is="aboutViewComp" v-else-if="currentView === 'about'" />
      <!-- 视图：工具卡片网格 -->
      <section class="main-body" v-else>
        <!-- 搜索无结果提示 -->
        <div v-if="searchText.trim() && !visibleModules.length" class="search-empty">
          <div class="placeholder-icon">🔍</div>
          <div class="placeholder-title">未找到匹配的功能</div>
          <div class="placeholder-text">换个关键词试试，支持按标题、描述、分组搜索</div>
        </div>
        <div v-else class="module-grid">
          <!-- 模块卡片：数量随注册表动态变化，不补占位格 -->
          <div
            v-for="m in visibleModules"
            :key="m.id"
            class="module-card"
            @click="openModule(m)"
          >
            <div class="card-icon">{{ m.icon }}</div>
            <div class="card-title">{{ m.title }}</div>
            <div class="card-desc">{{ m.desc }}</div>
          </div>
        </div>
      </section>
    </main>

    <!-- 轻量提示（直启脚本反馈，非二级窗口） -->
    <Transition name="toast-fade">
      <div v-if="toastMsg" class="toast">{{ toastMsg }}</div>
    </Transition>
  </div>
</template>

<script setup>
import { api } from './api'
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { modules, groupNames, views } from './modules'
import { APP_VERSION } from './constants'
import { useLaunchers } from './composables/useLaunchers'

/* 版本号（统一来自 constants.js） */
const version = APP_VERSION

/* ===== 工具窗口模式 =====
 * 独立功能窗口加载同一份 index.html 并带 ?tool=<id> 参数（主进程 open-tool-window 创建），
 * 检测到参数时本组件只渲染对应的功能组件，不渲染主界面框架。 */
const toolParam = new URLSearchParams(window.location.search).get('tool')
const isToolWindow = !!toolParam

/* 当前功能组件：从注册表按工具 id 取组件 + props（DeviceQuery 类组件带 type 参数） */
const activeComp = computed(() => {
  const m = modules.find(x => x.id === toolParam)
  return m ? (m.comp || null) : null
})
const activeProps = computed(() => {
  const m = modules.find(x => x.id === toolParam)
  return m && m.type ? { type: m.type } : {}
})

/* ===== 视图级组件（主页/关于，来自注册中心的 views，不走卡片网格） ===== */
const homeViewComp = views.home
const aboutViewComp = views.about

/* ===== 直启启动器（含 toast） ===== */
const { toastMsg, showToast, launchDirect } = useLaunchers()

/* ================= 左侧：分组过滤 + 全局搜索 ================= */
const activeGroup = ref('')   // '' = 全部
const showHome = ref(true)    // true = 右侧显示主页；默认 true，启动即显示主页
const showAbout = ref(false)  // true = 右侧显示软件关于说明
const searchText = ref('')    // 全局搜索关键词（仅工具视图，主页/关于不参与）

/* 工具卡片列表：
 * - 搜索词非空：跨全部分组按 标题/描述/分组/id 过滤（忽略当前分组）
 * - 搜索词为空：按当前分组过滤 */
const visibleModules = computed(() => {
  const kw = searchText.value.trim().toLowerCase()
  if (kw) {
    return modules.filter(m =>
      `${m.title || ''} ${m.desc || ''} ${m.group || ''} ${m.id || ''}`.toLowerCase().includes(kw)
    )
  }
  return activeGroup.value ? modules.filter(m => m.group === activeGroup.value) : modules
})

/* 当前视图：'home' | 'about' | 'tools'
 * 导航高亮统一看这个状态：不是 tools 视图时，任何工具分组（含全部工具）都不会高亮 */
const currentView = computed(() => {
  if (showHome.value) return 'home'
  if (showAbout.value) return 'about'
  return 'tools'
})
const headerTitle = computed(() => {
  if (currentView.value === 'home') return '主页'
  if (currentView.value === 'about') return '软件关于'
  const kw = searchText.value.trim()
  if (kw) return `搜索：${kw}（${visibleModules.value.length} 个结果）`
  return activeGroup.value || '全部工具'
})

/* ===== 视图切换（切换视图时清空搜索） ===== */
function openHome() {
  showHome.value = true
  showAbout.value = false
  activeGroup.value = ''
  searchText.value = ''
}
function openAbout() {
  showAbout.value = true
  showHome.value = false
  activeGroup.value = ''
  searchText.value = ''
}
function selectGroup(g) {
  showHome.value = false
  showAbout.value = false
  searchText.value = ''
  activeGroup.value = g
}

/* ================= 左侧：logo 自适应（宽度不够自动隐藏文字） ================= */
const sidebarRef = ref(null)
const logoTextRef = ref(null)
const hideLogoText = ref(false)
let ro = null

function checkLogoFit() {
  const sb = sidebarRef.value
  const lt = logoTextRef.value
  if (!sb || !lt) return
  // logo 完整自然宽度（图标 + 间距 + 文字）超出侧栏可用宽度时，隐藏文字只留图标
  hideLogoText.value = (lt.scrollWidth + 44) > sb.clientWidth
}

onMounted(() => {
  if (isToolWindow) return   // 工具窗口模式无需侧栏自适应
  checkLogoFit()
  if (window.ResizeObserver && sidebarRef.value) {
    ro = new ResizeObserver(checkLogoFit)
    ro.observe(sidebarRef.value)
  }
})
onUnmounted(() => { ro?.disconnect() })

/* ================= 右侧：模块点击（打开独立功能窗口） ================= */
function openModule(m) {
  // 直启型模块：点击直接启动本地程序/脚本，不走独立窗口
  if (m.direct) {
    launchDirect(m.id)
    return
  }
  // 非直启型：在主界面之外打开独立的原生功能窗口（可拖动、脱离主界面、支持多开）
  // 尺寸：优先用注册中心 modules.js 里的 size 字段，未配则主进程用默认 960x720
  if (api && api.openToolWindow) {
    api.openToolWindow(m.id, m.title, m.size)
    return
  }
  showToast('未检测到 Electron 环境，请用 npm run electron:dev 启动')
}
</script>

<style>
/* ===== 共享控件样式（按钮/输入框/状态区等通用类，改这里全局生效） ===== */
@import './styles/common.css';

/* ===== 全局：彻底铺满窗口，无白边、无滚动条 ===== */
* { margin: 0; padding: 0; box-sizing: border-box; }
html, body, #app {
  width: 100%;
  height: 100%;
  margin: 0;
  padding: 0;
  overflow: hidden;          /* 整页禁止滚动 */
}
body {
  font-family: "Segoe UI", "Microsoft YaHei", system-ui, sans-serif;
  background: #f4f6f8;
  color: #1f2937;
  -webkit-font-smoothing: antialiased;
  user-select: none;         /* 工具类软件：禁选文字，更像原生应用（输入框不受影响） */
}
input, textarea { user-select: text; }
</style>

<style scoped>
/* ===== 工具窗口模式：独立功能窗口容器（无主界面框架） ===== */
.tool-window {
  width: 100%;
  height: 100%;
  padding: 18px 20px;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

/* ===== 外层：占满整个窗口 ===== */
.app-shell {
  display: flex;
  width: 100%;
  height: 100%;
  overflow: hidden;
}

/* ===== 左侧：工具汇总（宽度随文本自适应） ===== */
.sidebar {
  flex-shrink: 0;
  width: max-content;        /* 宽度根据内容文本自适应 */
  min-width: 48px;
  max-width: 240px;          /* 上限，防止过宽 */
  background: #ffffff;
  border-right: 1px solid #e5e7eb;
  display: flex;
  flex-direction: column;
  height: 100%;
}
.logo {
  height: 56px;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: center;   /* 随左侧宽度居中 */
  gap: 8px;
  padding: 0 14px;
  font-size: 16px;
  font-weight: 700;
  border-bottom: 1px solid #eef0f3;
  color: #111827;
  white-space: nowrap;
  overflow: hidden;
}
.logo-icon { font-size: 18px; line-height: 1; }
.logo-text { overflow: hidden; }
.nav {
  flex: 1;
  min-height: 0;
  overflow-y: auto;
  padding: 12px 10px;
}
.nav-item {
  padding: 9px 12px;
  border-radius: 6px;
  font-size: 14px;
  color: #374151;
  cursor: pointer;
  margin-bottom: 2px;
  white-space: nowrap;
  transition: all .15s;
}
.nav-item:hover { background: #f3f4f6; }
.nav-item.active {
  background: #eaf1ff;
  color: #2563eb;
  font-weight: 600;
}
.sidebar-footer {
  flex-shrink: 0;
  padding: 10px 12px;
  border-top: 1px solid #eef0f3;
}
.about-entry {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
  padding: 8px 12px;
  border-radius: 6px;
  font-size: 13px;
  color: #374151;
  cursor: pointer;
  white-space: nowrap;
  transition: all .15s;
}
.about-entry:hover { background: #f3f4f6; }
.about-entry.active {
  background: #eaf1ff;
  color: #2563eb;
  font-weight: 600;
}
.version-text {
  margin-top: 6px;
  font-size: 12px;
  color: #9ca3af;
  text-align: center;
}

/* ===== 右侧主内容区 ===== */
.main {
  flex: 1;
  min-width: 0;
  height: 100%;
  display: flex;
  flex-direction: column;
}
.main-header {
  height: 56px;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  padding: 0 24px;
  background: #ffffff;
  border-bottom: 1px solid #e5e7eb;
}
.header-title {
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 15px;
  font-weight: 600;
  color: #111827;
}

/* ===== 标题栏右侧：全局搜索框 ===== */
.header-search {
  position: relative;
  flex-shrink: 0;
  display: flex;
  align-items: center;
}
.search-input {
  width: 240px;
  height: 34px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  padding: 0 30px 0 12px;
  font-size: 13px;
  color: #1f2937;
  background: #ffffff;
  outline: none;
  transition: border-color .15s, box-shadow .15s;
  font-family: "Segoe UI", "Microsoft YaHei", system-ui, sans-serif;
}
.search-input:focus {
  border-color: #2563eb;
  box-shadow: 0 0 0 3px rgba(37, 99, 235, .1);
}
.search-input::placeholder { color: #9ca3af; }
.search-clear {
  position: absolute;
  right: 6px;
  width: 20px;
  height: 20px;
  border: none;
  border-radius: 50%;
  background: #f3f4f6;
  color: #6b7280;
  font-size: 11px;
  line-height: 1;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: all .15s;
}
.search-clear:hover { background: #d1d5db; color: #111827; }

/* ===== 搜索无结果提示 ===== */
.search-empty {
  height: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 10px;
  color: #9ca3af;
}
.main-body {
  flex: 1;
  min-height: 0;
  padding: 20px 24px;
  overflow: auto;
}

/* ===== 模块网格（数量动态：列数随宽度自适应，行数随卡片数量自动增减） ===== */
.module-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  grid-auto-rows: minmax(140px, 180px);
  gap: 16px;
}
.module-card {
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 10px;
  cursor: pointer;
  padding: 20px;
  transition: all .15s;
}
.module-card:hover {
  border-color: #2563eb;
  box-shadow: 0 6px 18px rgba(37, 99, 235, .12);
  transform: translateY(-2px);
}
.card-icon { font-size: 36px; line-height: 1; }
.card-title { font-size: 15px; font-weight: 600; color: #111827; }
.card-desc { font-size: 12px; color: #9ca3af; }

/* ===== 轻量提示（toast） ===== */
.toast {
  position: fixed;
  top: 20px;
  left: 50%;
  transform: translateX(-50%);
  background: #111827;
  color: #ffffff;
  font-size: 13px;
  padding: 10px 18px;
  border-radius: 8px;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.2);
  z-index: 2000;
  max-width: 80vw;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.toast-fade-enter-active, .toast-fade-leave-active { transition: opacity .2s ease, transform .2s ease; }
.toast-fade-enter-from, .toast-fade-leave-to { opacity: 0; transform: translateX(-50%) translateY(-8px); }

/* ===== 未知功能占位 ===== */
.placeholder {
  flex: 1;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  color: #9ca3af;
}
.placeholder-icon { font-size: 48px; margin-bottom: 12px; }
.placeholder-title { font-size: 16px; font-weight: 600; color: #6b7280; margin-bottom: 6px; }
.placeholder-text { font-size: 13px; }
</style>
