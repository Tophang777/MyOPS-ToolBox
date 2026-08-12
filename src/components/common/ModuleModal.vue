<template>
  <Teleport to="body">
    <Transition name="modal-fade">
      <div v-if="visible" class="modal-mask" @mousedown.self="requestClose">
        <div class="modal-panel">
          <div class="modal-header">
            <span class="modal-title">{{ title }}</span>
            <button class="modal-close" title="关闭" @click="requestClose">✕</button>
          </div>
          <div class="modal-body">
            <slot />
          </div>
        </div>
      </div>
    </Transition>
  </Teleport>
</template>

<script setup>
import { ref, watch, onUnmounted } from 'vue'

const props = defineProps({
  visible: { type: Boolean, default: false },
  title: { type: String, default: '' }
})
const emit = defineEmits(['close'])

/* 关闭动画：先淡出（180ms），动画结束后再通知父级移除 */
const closing = ref(false)
let closeTimer = null

function requestClose() {
  if (closing.value) return
  closing.value = true
  closeTimer = setTimeout(() => {
    closing.value = false
    emit('close')
  }, 180)
}

/* Esc 关闭：仅弹窗可见时监听 */
function onKeydown(e) {
  if (e.key === 'Escape' && props.visible) requestClose()
}

watch(() => props.visible, (v) => {
  if (v) window.addEventListener('keydown', onKeydown)
  else window.removeEventListener('keydown', onKeydown)
})

onUnmounted(() => {
  clearTimeout(closeTimer)
  window.removeEventListener('keydown', onKeydown)
})
</script>

<style scoped>
/* ===== 弹窗遮罩：半透明深色，居中显示 ===== */
.modal-mask {
  position: fixed;
  inset: 0;
  z-index: 1000;
  background: rgba(15, 23, 42, .45);
  display: flex;
  align-items: center;
  justify-content: center;
}

/* ===== 弹窗主体：固定比例，内容撑满不整页滚动 ===== */
.modal-panel {
  width: min(960px, 92vw);
  height: min(720px, 88vh);
  background: #ffffff;
  border-radius: 10px;
  box-shadow: 0 20px 60px rgba(0, 0, 0, .25);
  display: flex;
  flex-direction: column;
  overflow: hidden;
}
.modal-header {
  height: 52px;
  flex-shrink: 0;
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 12px 0 20px;
  border-bottom: 1px solid #eef0f3;
}
.modal-title {
  font-size: 15px;
  font-weight: 600;
  color: #111827;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.modal-close {
  width: 30px;
  height: 30px;
  flex-shrink: 0;
  border: none;
  border-radius: 6px;
  background: transparent;
  color: #9ca3af;
  font-size: 14px;
  cursor: pointer;
  transition: all .15s;
}
.modal-close:hover { background: #f3f4f6; color: #374151; }
.modal-body {
  flex: 1;
  min-height: 0;
  padding: 18px 20px;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

/* 淡入淡出动画 */
.modal-fade-enter-active, .modal-fade-leave-active { transition: opacity .18s ease; }
.modal-fade-enter-from, .modal-fade-leave-to { opacity: 0; }
</style>
