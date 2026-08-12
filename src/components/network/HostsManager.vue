<template>
  <div class="module">
    <div class="module-title">hosts 管理</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">查看 / 编辑 hosts 文件（改动前自动备份，保存需管理员权限运行本软件）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '读取中…' : '📖 读取 hosts' }}
        </button>
        <button class="btn" :disabled="saving || !loaded" @click="save()">
          {{ saving ? '保存中…' : '💾 保存' }}
        </button>
        <span v-if="saveMsg" class="save-msg" :class="{ err: saveErr }">{{ saveMsg }}</span>
      </div>
      <div v-if="loaded" class="path-line mono">{{ hostsPath }}</div>
    </div>

    <!-- 编辑区 -->
    <div v-if="loaded" class="edit-wrap">
      <textarea class="editor" v-model="content" spellcheck="false" placeholder="# hosts 文件内容"></textarea>
    </div>

    <!-- 加载中 -->
    <div v-else-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在读取 hosts 文件…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 空状态 -->
    <div v-else class="state-box">
      <div class="state-text">点击「读取 hosts」查看文件内容</div>
    </div>

    <!-- 备份恢复 -->
    <div v-if="loaded && backups.length" class="backup-box">
      <div class="backup-title">📦 历史备份（保存时自动生成）</div>
      <div class="backup-list">
        <div v-for="b in backups" :key="b.name" class="backup-item">
          <span class="mono">{{ b.name }}</span>
          <span class="backup-size">{{ (b.size / 1024).toFixed(1) }} KB</span>
          <button class="btn sm" :disabled="restoring === b.name" @click="restore(b.name)">
            {{ restoring === b.name ? '恢复中…' : '↩ 恢复' }}
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { ref } from 'vue'

const loaded = ref(false)
const loading = ref(false)
const saving = ref(false)
const restoring = ref('')
const error = ref('')
const hostsPath = ref('')
const content = ref('')
const backups = ref([])
const saveMsg = ref('')
const saveErr = ref(false)

async function load() {
  if (loading.value) return
  if (!api) {
    error.value = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
    return
  }
  loading.value = true
  error.value = ''
  saveMsg.value = ''
  try {
    const res = await api.hostsAction('read')
    if (res && res.ok) {
      loaded.value = true
      hostsPath.value = res.data.path
      content.value = res.data.content
      backups.value = res.data.backups || []
    } else {
      error.value = (res && res.error) || '读取失败'
    }
  } catch (e) {
    error.value = `读取异常: ${e.message}`
  } finally {
    loading.value = false
  }
}

async function save() {
  if (saving.value) return
  saving.value = true
  saveMsg.value = ''
  saveErr.value = false
  try {
    const res = await api.hostsAction('write', content.value)
    if (res && res.ok) {
      backups.value = res.data.backups || []
      saveMsg.value = `✅ 已保存，旧内容备份为 ${res.data.backup.split(/[\\/]/).pop()}`
    } else {
      saveErr.value = true
      saveMsg.value = `❌ ${res.error}`
    }
  } catch (e) {
    saveErr.value = true
    saveMsg.value = `❌ 保存异常: ${e.message}`
  } finally {
    saving.value = false
  }
}

async function restore(name) {
  if (restoring.value) return
  restoring.value = name
  saveMsg.value = ''
  saveErr.value = false
  try {
    const res = await api.hostsAction('restore', '', name)
    if (res && res.ok) {
      // 恢复后重新读取显示
      backups.value = res.data.backups || []
      const r2 = await api.hostsAction('read')
      if (r2 && r2.ok) content.value = r2.data.content
      saveMsg.value = `✅ 已从备份恢复: ${name}`
    } else {
      saveErr.value = true
      saveMsg.value = `❌ ${res.error}`
    }
  } catch (e) {
    saveErr.value = true
    saveMsg.value = `❌ 恢复异常: ${e.message}`
  } finally {
    restoring.value = ''
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }

.group { margin-bottom: 12px; flex-shrink: 0; }

.save-msg { font-size: 12px; color: #16a34a; }
.save-msg.err { color: #dc2626; }
.path-line {
  margin-top: 8px;
  font-size: 12px;
  color: #9ca3af;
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

.btn.sm { height: 28px; padding: 0 12px; font-size: 12px; }
.mono { font-family: Consolas, Menlo, monospace; }

.state-box {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 14px;
}


.edit-wrap {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
}
.editor {
  flex: 1;
  min-height: 0;
  width: 100%;
  padding: 12px;
  border: 1px solid #e5e7eb;
  border-radius: 8px;
  font-family: Consolas, Menlo, monospace;
  font-size: 12.5px;
  line-height: 1.7;
  color: #1f2937;
  background: #ffffff;
  outline: none;
  resize: none;
  box-sizing: border-box;
  transition: border-color .15s;
}
.editor:focus { border-color: #2563eb; }

.backup-box {
  flex-shrink: 0;
  margin-top: 10px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px 14px;
  max-height: 140px;
  overflow-y: auto;
}
.backup-title { font-size: 12px; font-weight: 600; color: #374151; margin-bottom: 6px; }
.backup-list { display: flex; flex-direction: column; gap: 4px; }
.backup-item {
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 12.5px;
  color: #1f2937;
}
.backup-size { font-size: 11px; color: #9ca3af; }
</style>
