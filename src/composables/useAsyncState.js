/* =====================================================
 * useAsyncState — 统一「异步采集/查询」状态机 composable
 *
 * 消除 20+ 个组件里重复的样板：
 *   const info = ref(null); const loading = ref(false);
 *   const error = ref(''); const refreshedAt = ref('');
 *   async function load() { ... loading=true ... finally loading=false }
 *
 * 用法：
 *   const { data, loading, error, refreshedAt, run, isError } =
 *     useAsyncState(async () => api.scanLan(), {
 *       auto: true,            // 挂载后自动执行一次（默认 false）
 *       initial: null,         // data 初始值
 *       errorPrefix: '扫描',   // 错误文案前缀：「扫描失败/扫描异常」
 *       noApiMsg: '未检测到 Electron 环境，请用 npm run electron:dev 启动'
 *     })
 *   // 模板里 data / loading / error / refreshedAt 直接可用；按钮 @click="run"
 * ===================================================== */
import { ref, onMounted } from 'vue'
import { api } from '../api'

export function useAsyncState(fn, options = {}) {
  const {
    auto = false,
    initial = null,
    errorPrefix = '操作',
    noApiMsg = '未检测到 Electron 环境，请用 npm run electron:dev 启动'
  } = options

  const data = ref(initial)
  const loading = ref(false)
  const error = ref('')
  const refreshedAt = ref('')
  const isError = ref(false)

  /** 手动触发执行；重复点击时忽略（busy 锁） */
  async function run(...args) {
    if (loading.value) return
    if (!api) {
      error.value = noApiMsg
      isError.value = true
      return
    }
    loading.value = true
    error.value = ''
    isError.value = false
    try {
      const res = await fn(...args)
      if (res && res.ok) {
        data.value = res.data
        refreshedAt.value = new Date().toLocaleTimeString()
        return res.data
      } else {
        error.value = (res && res.error) || `${errorPrefix}失败`
        isError.value = true
        return null
      }
    } catch (e) {
      error.value = `${errorPrefix}异常: ${e.message}`
      isError.value = true
      return null
    } finally {
      loading.value = false
    }
  }

  if (auto) onMounted(() => run())

  return { data, loading, error, refreshedAt, isError, run }
}
