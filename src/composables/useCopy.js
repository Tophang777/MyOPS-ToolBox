/* =====================================================
 * useCopy — 统一「复制到剪贴板」composable
 *
 * 消除各组件里重复的 textarea + execCommand 样板。
 * 优先用现代 Clipboard API，失败回退 textarea + execCommand。
 *
 * 用法：
 *   const { copy, copyMsg } = useCopy()   // copyMsg 2 秒后自动清空
 *   <button @click="copy('要复制的文本')">复制</button>
 *   <span v-if="copyMsg">{{ copyMsg }}</span>
 * ===================================================== */
import { ref } from 'vue'

export function useCopy() {
  const copyMsg = ref('')
  let timer = null

  /** 复制文本，成功/失败通过 copyMsg 反馈 */
  async function copy(text) {
    const str = String(text ?? '')
    try {
      if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(str)
      } else {
        fallbackCopy(str)
      }
      copyMsg.value = '✅ 已复制'
    } catch {
      try {
        fallbackCopy(str)
        copyMsg.value = '✅ 已复制'
      } catch {
        copyMsg.value = '❌ 复制失败'
      }
    }
    clearTimeout(timer)
    timer = setTimeout(() => { copyMsg.value = '' }, 2000)
  }

  function fallbackCopy(text) {
    const ta = document.createElement('textarea')
    ta.value = text
    ta.style.position = 'fixed'
    ta.style.opacity = '0'
    document.body.appendChild(ta)
    ta.select()
    document.execCommand('copy')
    document.body.removeChild(ta)
  }

  return { copy, copyMsg }
}
