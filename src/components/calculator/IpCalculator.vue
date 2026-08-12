<template>
  <div class="module">
    <div class="module-title">IP 计算器</div>

    <!-- Tab 切换 -->
    <div class="tabs">
      <div
        class="tab"
        :class="{ active: tab === 'base' }"
        @click="tab = 'base'"
      >基础计算</div>
      <div
        class="tab"
        :class="{ active: tab === 'subnet' }"
        @click="tab = 'subnet'"
      >子网划分</div>
      <div
        class="tab"
        :class="{ active: tab === 'vlan' }"
        @click="tab = 'vlan'"
      >VLAN 规划</div>
    </div>

    <!-- ========== 基础计算 ========== -->
    <div v-if="tab === 'base'" class="tab-body">
      <div class="form-row">
        <input v-model.trim="baseIp" class="ipt" placeholder="IP 地址，如 192.168.1.1" />
        <input v-model.trim="baseCidr" class="ipt cidr" placeholder="掩码，如 24" />
        <button class="btn primary" @click="calcBase()">计算</button>
      </div>
      <div v-if="baseResult" class="result-grid">
        <div class="res-item"><span class="k">IP 地址</span><span class="v">{{ baseResult.ip }}</span></div>
        <div class="res-item"><span class="k">子网掩码</span><span class="v">{{ baseResult.mask }}</span></div>
        <div class="res-item"><span class="k">反掩码</span><span class="v">{{ baseResult.wildcard }}</span></div>
        <div class="res-item"><span class="k">网络地址</span><span class="v">{{ baseResult.network }}</span></div>
        <div class="res-item"><span class="k">广播地址</span><span class="v">{{ baseResult.broadcast }}</span></div>
        <div class="res-item"><span class="k">可用主机数</span><span class="v">{{ baseResult.hosts }}</span></div>
        <div class="res-item span2"><span class="k">可用 IP 范围</span><span class="v">{{ baseResult.range }}</span></div>
      </div>
      <div v-if="baseError" class="err">{{ baseError }}</div>
    </div>

    <!-- ========== 子网划分 ========== -->
    <div v-if="tab === 'subnet'" class="tab-body">
      <div class="form-row">
        <input v-model.trim="subNet" class="ipt" placeholder="网段，如 192.168.1.0/24" />
        <input v-model.trim="subCount" class="ipt cidr" placeholder="划分数量，如 4" />
        <button class="btn primary" @click="calcSubnet()">划分</button>
      </div>
      <div v-if="subResult" class="table-wrap">
        <table class="tbl">
          <thead>
            <tr><th>#</th><th>子网</th><th>网络地址</th><th>广播地址</th><th>可用 IP 范围</th><th>主机数</th></tr>
          </thead>
          <tbody>
            <tr v-for="(s, i) in subResult" :key="i">
              <td>{{ i + 1 }}</td>
              <td>{{ s.cidr }}</td>
              <td>{{ s.network }}</td>
              <td>{{ s.broadcast }}</td>
              <td>{{ s.range }}</td>
              <td>{{ s.hosts }}</td>
            </tr>
          </tbody>
        </table>
      </div>
      <div v-if="subError" class="err">{{ subError }}</div>
    </div>

    <!-- ========== VLAN 规划 ========== -->
    <div v-if="tab === 'vlan'" class="tab-body">
      <div class="form-row">
        <input v-model.trim="vlanNet" class="ipt" placeholder="总网段，如 172.16.0.0/16" />
        <input v-model.trim="vlanCount" class="ipt cidr" placeholder="VLAN 数，如 8" />
        <input v-model.trim="vlanStartId" class="ipt cidr" placeholder="起始 VLAN ID，如 10" />
        <button class="btn primary" @click="calcVlan()">规划</button>
      </div>
      <div class="form-row hint">按 2 的幂次均匀切分，每个 VLAN 分配一个子网，VLAN ID 从起始值递增</div>
      <div v-if="vlanResult" class="table-wrap">
        <table class="tbl">
          <thead>
            <tr><th>VLAN ID</th><th>子网</th><th>网络地址</th><th>广播地址</th><th>可用 IP 范围</th><th>主机数</th></tr>
          </thead>
          <tbody>
            <tr v-for="(s, i) in vlanResult" :key="i">
              <td>{{ s.vlanId }}</td>
              <td>{{ s.cidr }}</td>
              <td>{{ s.network }}</td>
              <td>{{ s.broadcast }}</td>
              <td>{{ s.range }}</td>
              <td>{{ s.hosts }}</td>
            </tr>
          </tbody>
        </table>
      </div>
      <div v-if="vlanError" class="err">{{ vlanError }}</div>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'

const tab = ref('base')

/* ================= IP 工具函数 ================= */
function ipToInt(ip) {
  const parts = String(ip).trim().split('.')
  if (parts.length !== 4) throw new Error('IP 格式错误')
  let n = 0
  for (const p of parts) {
    const v = Number(p)
    if (!/^\d+$/.test(p) || v < 0 || v > 255) throw new Error('IP 段必须在 0-255 之间')
    n = (n << 8) | v
  }
  return n >>> 0
}
function intToIp(n) {
  return [(n >>> 24) & 255, (n >>> 16) & 255, (n >>> 8) & 255, n & 255].join('.')
}
function maskFromCidr(cidr) {
  const c = Number(cidr)
  if (!/^\d+$/.test(String(cidr)) || c < 0 || c > 32) throw new Error('掩码必须在 0-32 之间')
  return c === 0 ? 0 : ((0xffffffff << (32 - c)) >>> 0)
}
function parseNet(str) {
  const m = String(str).trim().match(/^(\d+\.\d+\.\d+\.\d+)\/(\d{1,2})$/)
  if (!m) throw new Error('网段格式应为 IP/掩码，如 192.168.1.0/24')
  const ip = ipToInt(m[1])
  const cidr = Number(m[2])
  if (cidr > 32) throw new Error('掩码必须在 0-32 之间')
  return { ip, cidr, mask: maskFromCidr(cidr) }
}
function subnetInfo(ip, cidr) {
  const mask = maskFromCidr(cidr)
  const network = (ip & mask) >>> 0
  const broadcast = (network | (~mask >>> 0)) >>> 0
  const hosts = cidr >= 31 ? (cidr === 31 ? 2 : 1) : Math.pow(2, 32 - cidr) - 2
  const first = cidr >= 31 ? network : network + 1
  const last = cidr >= 31 ? broadcast : broadcast - 1
  return {
    network: intToIp(network),
    broadcast: intToIp(broadcast),
    hosts,
    range: `${intToIp(first)} ~ ${intToIp(last)}`,
    cidr: `${intToIp(network)}/${cidr}`
  }
}
function splitByCount(baseNet, count) {
  const n = Number(count)
  if (!/^\d+$/.test(String(count)) || n < 2) throw new Error('划分数量必须 ≥ 2')
  // 数量必须是 2 的幂
  if ((n & (n - 1)) !== 0) throw new Error('划分数量必须是 2 的幂（2/4/8/16…）')
  const newCidr = baseNet.cidr + Math.log2(n)
  if (newCidr > 30) throw new Error('划分后掩码超过 /30，无法再分')
  const step = Math.pow(2, 32 - newCidr)
  const list = []
  for (let i = 0; i < n; i++) {
    const net = (baseNet.ip & maskFromCidr(newCidr)) + i * step
    list.push(subnetInfo(net >>> 0, newCidr))
  }
  return list
}

/* ================= 基础计算 ================= */
const baseIp = ref('192.168.1.1')
const baseCidr = ref('24')
const baseResult = ref(null)
const baseError = ref('')

function calcBase() {
  baseError.value = ''
  baseResult.value = null
  try {
    const ip = ipToInt(baseIp.value)
    const cidr = Number(baseCidr.value)
    if (!/^\d+$/.test(String(baseCidr.value)) || cidr > 32) throw new Error('掩码必须在 0-32 之间')
    const mask = maskFromCidr(cidr)
    const info = subnetInfo(ip, cidr)
    baseResult.value = {
      ip: intToIp(ip),
      mask: intToIp(mask),
      wildcard: intToIp((~mask) >>> 0),
      network: info.network,
      broadcast: info.broadcast,
      hosts: info.hosts,
      range: info.range
    }
  } catch (e) {
    baseError.value = `⚠ ${e.message}`
  }
}

/* ================= 子网划分 ================= */
const subNet = ref('192.168.1.0/24')
const subCount = ref('4')
const subResult = ref(null)
const subError = ref('')

function calcSubnet() {
  subError.value = ''
  subResult.value = null
  try {
    const base = parseNet(subNet.value)
    subResult.value = splitByCount(base, subCount.value)
  } catch (e) {
    subError.value = `⚠ ${e.message}`
  }
}

/* ================= VLAN 规划 ================= */
const vlanNet = ref('172.16.0.0/16')
const vlanCount = ref('8')
const vlanStartId = ref('10')
const vlanResult = ref(null)
const vlanError = ref('')

function calcVlan() {
  vlanError.value = ''
  vlanResult.value = null
  try {
    const base = parseNet(vlanNet.value)
    const list = splitByCount(base, vlanCount.value)
    let start = Number(vlanStartId.value)
    if (!/^\d+$/.test(String(vlanStartId.value))) start = 10
    vlanResult.value = list.map((s, i) => ({ vlanId: start + i, ...s }))
  } catch (e) {
    vlanError.value = `⚠ ${e.message}`
  }
}
</script>

<style scoped>
.module { height: 100%; display: flex; flex-direction: column; min-height: 0; }


/* Tab */
.tabs { display: flex; gap: 6px; margin-bottom: 16px; flex-shrink: 0; }
.tab {
  padding: 7px 18px;
  border-radius: 6px;
  font-size: 13px;
  color: #374151;
  background: #f3f4f6;
  cursor: pointer;
  transition: all .15s;
  border: 1px solid transparent;
}
.tab:hover { background: #e5e7eb; }
.tab.active { background: #2563eb; color: #ffffff; font-weight: 600; }

.tab-body { flex: 1; min-height: 0; overflow-y: auto; display: flex; flex-direction: column; gap: 14px; padding-right: 6px; }

.form-row { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.form-row.hint { font-size: 12px; color: #9ca3af; }
.ipt {
  flex: 1;
  min-width: 160px;
  height: 36px;
  padding: 0 12px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  font-size: 13px;
  color: #1f2937;
  background: #ffffff;
  outline: none;
  transition: border-color .15s;
}

.ipt.cidr { flex: 0 0 110px; min-width: 110px; }
.btn {
  flex-shrink: 0;
  height: 36px;
  padding: 0 20px;
  border: 1px solid #d1d5db;
  border-radius: 6px;
  background: #ffffff;
  color: #374151;
  font-size: 13px;
  cursor: pointer;
  transition: all .15s;
}
.btn:hover { border-color: #2563eb; color: #2563eb; }

.btn.primary:hover { background: #1d4ed8; }

/* 基础计算结果 */
.result-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 14px 16px;
}
.res-item { display: flex; gap: 10px; font-size: 13px; line-height: 1.7; }
.res-item.span2 { grid-column: span 2; }
.k { flex-shrink: 0; color: #6b7280; font-weight: 500; min-width: 76px; }
.v { color: #1f2937; word-break: break-all; }

/* 表格 */
.table-wrap {
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-radius: 8px;
  padding: 10px;
  overflow: auto;
}
.tbl { width: 100%; border-collapse: collapse; font-size: 12.5px; }
.tbl th, .tbl td { padding: 8px 10px; text-align: left; border-bottom: 1px solid #eef0f3; white-space: nowrap; }
.tbl th { color: #6b7280; font-weight: 600; background: #f1f5f9; position: sticky; top: 0; }
.tbl tr:last-child td { border-bottom: none; }
.tbl td:first-child { font-weight: 600; color: #2563eb; }

.err { font-size: 13px; color: #dc2626; }
</style>
