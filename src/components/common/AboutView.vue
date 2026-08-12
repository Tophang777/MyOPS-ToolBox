<template>
  <section class="main-body about-body">
    <div class="about-panel">
      <!-- 左模块：软件基本信息 -->
      <div class="about-card">
        <div class="about-card-title">📋 软件基本信息</div>
        <div class="about-info-grid">
          <div class="about-item">
            <span class="about-label">软件名称</span>
            <span class="about-value">{{ versionText }}</span>
          </div>
          <div class="about-item">
            <span class="about-label">创作人员</span>
            <span class="about-value">运维小子</span>
          </div>
          <div class="about-item">
            <span class="about-label">作者</span>
            <span class="about-value">抖音：运维小子</span>
          </div>
          <div class="about-item">
            <span class="about-label">版本说明</span>
            <span class="about-value">本工具为当前版本的正式版，后续将会持续更新。</span>
          </div>
          <div class="about-item">
            <span class="about-label">功能简介</span>
            <span class="about-value">本软件为基础运维人员提供常用的运维工具集，包含网络工具、命令查询、域控工具、检查工具等常用功能。</span>
          </div>
        </div>
      </div>

      <!-- 右模块：许可说明 -->
      <div class="about-card">
        <div class="about-card-title">📄 许可说明</div>

        <div class="about-sections">
          <div class="about-section-label">☑ 使用范围</div>
          <ul class="about-list">
            <li>个人学习和研究使用</li>
            <li>商业使用需获得作者授权</li>
            <li>在遵守相关法律法规的前提下使用</li>
          </ul>

          <div class="about-section-label">⚠ 使用限制</div>
          <ul class="about-list">
            <li>不得用于任何非法用途</li>
            <li>不得去除或修改软件中的版权信息</li>
            <li>商业使用前请联系作者获取授权</li>
          </ul>

          <div class="about-section-label">📄 免责声明</div>
          <ul class="about-list">
            <li>本软件按“现状”提供，不提供任何明示或暗示的保证</li>
            <li>使用本软件产生的任何后果由使用者自行承担</li>
            <li>作者不对使用本软件造成的任何损失负责</li>
            <li>使用者需自行承担使用本软件的法律责任</li>
          </ul>

          <div class="about-section-label">⚖ 法律提示</div>
          <ul class="about-list">
            <li>严禁反编译、逆向工程、反汇编、破解或绕过本软件授权机制</li>
            <li>严禁篡改、删除或伪造版权信息、授权信息及完整性校验逻辑</li>
            <li>若违反上述条款，作者保留依法追究民事及刑事责任的权利</li>
          </ul>
        </div>
      </div>
    </div>
  </section>
</template>

<script setup>
// 软件关于说明组件：纯展示内容，无交互逻辑
import { APP_VERSION_TEXT } from '../../constants'
const versionText = APP_VERSION_TEXT
</script>

<style scoped>
/* ===== 软件关于面板（左右两个模块自适应并排，一屏放下不出滚动条） ===== */
.about-body { overflow: hidden; }   /* 关于页禁用滚动条，内容全部铺开显示 */
.about-panel {
  height: 100%;                     /* 铺满可用高度，随窗口大小自适应 */
  max-width: 1200px;
  margin: 0 auto;
  display: flex;
  flex-direction: row;              /* 左右并排 */
  align-items: stretch;             /* 两个模块高度一致 */
  gap: 16px;
}
.about-card {
  flex: 1;                          /* 左右各占一半，宽度自适应 */
  min-width: 0;
  display: flex;
  flex-direction: column;           /* 内容纵向分布，撑满卡片高度 */
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  padding: 18px 22px;
}
.about-card-title {
  flex-shrink: 0;
  font-size: 15px;
  font-weight: 600;
  color: #111827;
  padding-bottom: 10px;
  margin-bottom: 12px;
  border-bottom: 1px solid #eef0f3;
}
/* 左模块：基本信息整体垂直居中，视觉均衡 */
.about-info-grid {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 12px;
}
.about-item {
  display: flex;
  gap: 12px;
  font-size: 13px;
  line-height: 1.7;
}
.about-label {
  flex-shrink: 0;
  width: 76px;
  color: #6b7280;
  font-weight: 500;
}
.about-value { color: #1f2937; }
/* 右模块：四个小点均匀分布，铺满整卡 */
.about-sections {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
  justify-content: space-evenly;
}
.about-section-label {
  font-size: 13px;
  font-weight: 600;
  color: #374151;
  margin: 4px 0 5px;
}
.about-section-label:first-of-type { margin-top: 0; }
.about-list {
  margin: 0;
  padding-left: 20px;
  font-size: 13px;
  line-height: 1.8;   /* 收紧行距，保证一屏放下 */
  color: #4b5563;
}
.about-list li { margin: 2px 0; }
/* 极窄窗口（低于最小窗口宽度，一般不会触发）时改为上下排列并允许滚动 */
@media (max-width: 960px) {
  .about-panel { flex-direction: column; }
  .about-body { overflow: auto; }
}
</style>
