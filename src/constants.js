/* =====================================================
 * src/constants.js — 全局常量（版本号等）
 *
 * 版本号只在这里维护一处，App.vue / AboutView.vue 等
 * 统一从这里引用，升级时改一个文件即可。
 * ===================================================== */

/** 软件版本号（与打包配置保持同步） */
export const APP_VERSION = '1.0.0'

/** 软件名称 */
export const APP_NAME = '运维工具箱'

/** 版本展示串，如「运维工具箱（v1.0.0）」 */
export const APP_VERSION_TEXT = `${APP_NAME}（v${APP_VERSION}）`
