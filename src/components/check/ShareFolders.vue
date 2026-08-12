<template>
  <div class="module">
    <div class="module-title">共享文件夹检查</div>

    <!-- 操作区 -->
    <div class="group">
      <div class="group-label">列出本机所有共享文件夹及权限，排查是否有不该开放的共享（安全自查）</div>
      <div class="tool-row">
        <button class="btn primary" :disabled="loading" @click="load()">
          {{ loading ? '检查中…' : '🔄 重新检查' }}
        </button>
        <span v-if="refreshedAt" class="check-time">上次检查：{{ refreshedAt }}</span>
      </div>
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="state-box">
      <div class="spinner"></div>
      <div class="state-text">正在枚举共享文件夹…</div>
    </div>

    <!-- 错误 -->
    <div v-else-if="error" class="state-box">
      <div class="state-text error">⚠ {{ error }}</div>
    </div>

    <!-- 结果 -->
    <div v-else-if="info" class="result-wrap">
      <div class="net-info">
        <span class="net-item">共享总数：<b>{{ info.total }}</b></span>
        <span class="net-item">管理共享（默认隐藏）：<b class="txt-warn">{{ info.adminCount }}</b> 个</span>
        <span class="net-item">普通共享：<b>{{ info.total - info.adminCount }}</b> 个</span>
      </div>

      <div v-if="!info.shares.length" class="empty-box">未检测到共享文件夹</div>

      <div v-else class="table-wrap">
        <table class="dev-table">
          <thead>
            <tr>
              <th style="width: 110px">共享名</th>
              <th style="width: 110px">类型</th>
              <th style="width: 40%">路径</th>
              <th>描述 / 权限</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="s in info.shares" :key="s.name">
              <td>
                <span class="share-name">{{ s.name }}</span>
                <span v-if="s.adminShare" class="tag-admin">管理共享</span>
              </td>
              <td class="mono">{{ s.typeText }}</td>
              <td class="mono">{{ s.path || '—' }}</td>
              <td class="desc-cell">
                <span class="share-desc">{{ s.description || '—' }}</span>
                <span v-if="s.access && s.access.length" class="share-access">
                  <span v-for="(a, i) in s.access" :key="i" class="access-tag">{{ a.account }} · {{ a.right }}</span>
                </span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div class="table-foot">
        ⚠️ 管理共享（C$、ADMIN$、IPC$ 等）为 Windows 默认隐藏共享，正常存在；重点排查多余的普通共享
      </div>
    </div>
  </div>
</template>

<script setup>
import { api } from './../../api'
import { useAsyncState } from '../../composables/useAsyncState'

const { data: info, loading, error, refreshedAt, run: load } = useAsyncState(
  () => api.getShareFolders(),
  {
    auto: true,
    errorPrefix: '检查'
  }
)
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
.txt-warn { color: #d97706; font-weight: 600; }
.mono { font-family: Consolas, Menlo, monospace; font-size: 12.5px; }
.empty-box {
  flex: 1;
  min-height: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 13px;
  color: #9ca3af;
}

.table-wrap {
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
  max-width: 320px;
}
.dev-table tbody tr:hover { background: #f8fafc; }
.dev-table tbody tr:last-child td { border-bottom: none; }
.share-name { font-weight: 600; color: #111827; }
.tag-admin {
  display: inline-block;
  margin-left: 6px;
  font-size: 11px;
  font-weight: 600;
  color: #d97706;
  background: #fef3c7;
  border-radius: 999px;
  padding: 1px 8px;
}
.desc-cell { white-space: normal; }
.share-desc { color: #374151; }
.share-access {
  display: block;
  margin-top: 4px;
  font-size: 12px;
  color: #6b7280;
}
.access-tag {
  display: inline-block;
  background: #f1f5f9;
  border-radius: 4px;
  padding: 1px 8px;
  margin: 2px 6px 0 0;
}
.table-foot {
  position: sticky;
  bottom: 0;
  background: #f8fafc;
  border-top: 1px solid #e5e7eb;
  font-size: 12px;
  color: #9ca3af;
  padding: 8px 12px;
}
</style>
