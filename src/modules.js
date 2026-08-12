/* =====================================================
 * 模块注册中心（前端）
 *
 * 所有功能卡片在这里统一登记：卡片元数据（分组/图标/标题/描述）+ 组件引用。
 * App.vue 只从这里取数据，不再关心组件从哪个文件来。
 *
 * 新增一个功能卡片的流程：
 *   1. 组件放到对应分组的文件夹（如 components/network/xxx.vue）
 *   2. 在这里 import 一行 + modules 数组加一行
 *   3. App.vue 不用改（弹窗用 <component :is> 动态渲染）
 * 直启型卡片（direct: true）：点击直接启动本地脚本/exe，没有弹窗组件，
 *   comp 留空即可，分发逻辑见 App.vue。
 * ===================================================== */
import HomeView from './components/home/HomeView.vue'
import AboutView from './components/common/AboutView.vue'

// 网络工具
import NetworkTest from './components/network/NetworkTest.vue'
import PortQuery from './components/network/PortQuery.vue'
import RouteQuery from './components/network/RouteQuery.vue'
import LanScan from './components/network/LanScan.vue'
import PortProbe from './components/network/PortProbe.vue'
import DnsQuery from './components/network/DnsQuery.vue'
import HttpCheck from './components/network/HttpCheck.vue'
import ConnStats from './components/network/ConnStats.vue'
import HostsManager from './components/network/HostsManager.vue'
import PublicIp from './components/network/PublicIp.vue'
import RdpConnect from './components/network/RdpConnect.vue'
import BatchPing from './components/network/BatchPing.vue'

// 命令查询
import LinuxQuery from './components/command/LinuxQuery.vue'
import DeviceQuery from './components/command/DeviceQuery.vue'

// 计算工具
import IpCalculator from './components/calculator/IpCalculator.vue'
import PasswordGenerator from './components/calculator/PasswordGenerator.vue'
import TimestampCalculator from './components/calculator/TimestampCalculator.vue'
import BaseConverter from './components/calculator/BaseConverter.vue'
import UnitConverter from './components/calculator/UnitConverter.vue'
import CodecTool from './components/calculator/CodecTool.vue'
import RaidCalculator from './components/calculator/RaidCalculator.vue'
import RouteSummarizer from './components/calculator/RouteSummarizer.vue'
import DowntimeCalculator from './components/calculator/DowntimeCalculator.vue'
import FileChecksum from './components/calculator/FileChecksum.vue'

// 域控工具（组件型）
import UserInfo from './components/domain/UserInfo.vue'

// 检查工具
import ActivationCheck from './components/check/ActivationCheck.vue'
import HealthCheck from './components/check/HealthCheck.vue'
import EventLog from './components/check/EventLog.vue'
import DeviceIssues from './components/check/DeviceIssues.vue'
import ShareFolders from './components/check/ShareFolders.vue'

/* ================= 视图级组件（主页 / 关于） =================
 * 不走卡片网格：由左侧导航（主页 / 底部关于）直接切换视图，
 * 因此不登记进 modules 数组，避免出现在「全部工具」网格里。
 */
export const views = {
  home: HomeView,
  about: AboutView
}

/* ================= 模块注册表 =================
 * id：卡片唯一标识（也是弹窗动态组件的 key）
 * group：所属分组（对应左侧汇总项）
 * comp：组件引用；direct 型卡片为 null
 * direct：true = 点击直接启动本地脚本/exe，不弹二级窗口
 */
export const modules = [
  // ---- 网络工具 ----
  { id: 'net-test',   group: '网络工具', icon: '📡', title: '连通性测试',        desc: 'Ping / Tracert 连通性测试', comp: NetworkTest },
  { id: 'batch-ping', group: '网络工具', icon: '🏓', title: '批量 Ping 列表',      desc: '多目标批量延迟/丢包检测', comp: BatchPing },
  { id: 'port-query', group: '网络工具', icon: '🔌', title: '端口占用查询',      desc: '查询本机端口占用情况', comp: PortQuery },
  { id: 'route-query', group: '网络工具', icon: '🗺️', title: '路由表查询',       desc: '查询本机当前路由表', comp: RouteQuery },
  { id: 'lan-scan',   group: '网络工具', icon: '🖧', title: '内网设备扫描',      desc: '扫描当前内网在线设备', comp: LanScan, size: { width: 960, height: 720 } },
  { id: 'port-probe', group: '网络工具', icon: '🧪', title: '端口通断测试',      desc: 'TCP 端口连通性探测', comp: PortProbe },
  { id: 'dns-query',  group: '网络工具', icon: '🔎', title: 'DNS 解析查询',      desc: '查询 A/MX/NS 等记录，可指定 DNS', comp: DnsQuery },
  { id: 'http-check', group: '网络工具', icon: '🌐', title: 'HTTP 站点检测',     desc: '状态码 / 耗时 / 跳转检测', comp: HttpCheck },
  { id: 'conn-stats', group: '网络工具', icon: '📊', title: '网络连接统计',      desc: 'TCP 连接按状态/进程聚合', comp: ConnStats, size: { width: 960, height: 720 } },
  { id: 'hosts-mgr',  group: '网络工具', icon: '📝', title: 'hosts 管理',        desc: '查看/编辑 hosts，自动备份', comp: HostsManager },
  { id: 'public-ip',  group: '网络工具', icon: '🌍', title: '公网 IP 查询',      desc: '查询出口公网 IP 和归属地', comp: PublicIp },
  { id: 'rdp-conn',   group: '网络工具', icon: '🖥️', title: '远程桌面连接器',    desc: 'mstsc 一键远程桌面', comp: RdpConnect },
  { id: 'winscp',     group: '网络工具', icon: '📤', title: 'Linux 文件传输',    desc: '启动 WinSCP 传输文件', direct: true },

  // ---- 命令查询 ----
  { id: 'linux',          group: '命令查询', icon: '💻', title: 'Linux 命令查询',     desc: 'AI 生成 Linux 命令', comp: LinuxQuery },
  { id: 'huawei-switch',  group: '命令查询', icon: '🔀', title: '华为交换机命令查询', desc: 'VRP 交换机命令查询', comp: DeviceQuery, type: 'huawei-switch' },
  { id: 'huawei-router',  group: '命令查询', icon: '📡', title: '华为路由器命令查询', desc: 'VRP 路由器命令查询', comp: DeviceQuery, type: 'huawei-router' },
  { id: 'windows-query',  group: '命令查询', icon: '🖥️', title: 'Windows 命令查询', desc: 'AI 生成 Windows 命令', comp: DeviceQuery, type: 'windows' },
  { id: 'cisco-switch',   group: '命令查询', icon: '🌐', title: '思科交换机命令查询', desc: 'IOS 交换机命令查询', comp: DeviceQuery, type: 'cisco-switch' },
  { id: 'cisco-router',   group: '命令查询', icon: '🌐', title: '思科路由器命令查询', desc: 'IOS 路由器命令查询', comp: DeviceQuery, type: 'cisco-router' },
  { id: 'ruijie-switch',  group: '命令查询', icon: '🔀', title: '锐捷交换机命令查询', desc: 'RGOS 交换机命令查询', comp: DeviceQuery, type: 'ruijie-switch' },
  { id: 'ruijie-router',  group: '命令查询', icon: '📡', title: '锐捷路由器命令查询', desc: 'RGOS 路由器命令查询', comp: DeviceQuery, type: 'ruijie-router' },

  // ---- 计算工具 ----
  { id: 'ip-calc',    group: '计算工具', icon: '🧮', title: 'IP 计算器',         desc: '子网划分 / VLAN 规划', comp: IpCalculator },
  { id: 'pwd-gen',    group: '计算工具', icon: '🔐', title: '密码生成器',        desc: '随机密码 / MD5 密码', comp: PasswordGenerator },
  { id: 'ts-calc',    group: '计算工具', icon: '⏱️', title: '时间戳计算器',      desc: '时间与时间戳互转', comp: TimestampCalculator },
  { id: 'base-conv',  group: '计算工具', icon: '🔢', title: '进制转换器',        desc: '2/8/10/16 进制互转 / MAC 格式化', comp: BaseConverter },
  { id: 'unit-conv',  group: '计算工具', icon: '📐', title: '单位换算器',        desc: '存储 / 带宽 / 时间换算', comp: UnitConverter },
  { id: 'codec',      group: '计算工具', icon: '🔤', title: '编解码工具',        desc: 'Base64 / URL / Hex 编解码', comp: CodecTool },
  { id: 'raid-calc',  group: '计算工具', icon: '💾', title: 'RAID 容量计算器',   desc: 'RAID 0/1/5/6/10 容量规划', comp: RaidCalculator },
  { id: 'route-sum',  group: '计算工具', icon: '🧭', title: '路由汇总计算器',    desc: '多网段最优汇总路由', comp: RouteSummarizer },
  { id: 'downtime',   group: '计算工具', icon: '🕐', title: '故障时长计算器',    desc: '故障时长统计 / 报告生成', comp: DowntimeCalculator },
  { id: 'file-sum',   group: '计算工具', icon: '🛡️', title: '文件校验器',        desc: 'MD5 / SHA1 / SHA256 校验', comp: FileChecksum },

  // ---- 域控工具 ----
  { id: 'domain',     group: '域控工具', icon: '🏢', title: '创建域账号',       desc: '启动本地 ADUserAdd 脚本', direct: true },
  { id: 'account-mgr', group: '域控工具', icon: '👤', title: '账号管理',        desc: '启动本地 AD 账号管理脚本', direct: true },
  { id: 'user-info',  group: '域控工具', icon: '🔍', title: '域用户信息查询',   desc: '查账号状态/所属组/密码信息', comp: UserInfo },

  // ---- 检查工具 ----
  { id: 'bluescreen', group: '检查工具', icon: '💾', title: '蓝屏文件检查',      desc: '启动 BlueScreenView 检查蓝屏文件', direct: true },
  { id: 'hdtune',     group: '检查工具', icon: '💽', title: '硬盘检测',          desc: '启动 HD Tune Pro 检测硬盘', direct: true },
  { id: 'activation', group: '检查工具', icon: '🔑', title: '系统激活状态',      desc: '检查当前系统激活状态', comp: ActivationCheck },
  { id: 'health-check', group: '检查工具', icon: '🩺', title: '一键健康体检',    desc: '系统关键状态体检报告', comp: HealthCheck, size: { width: 980, height: 760 } },
  { id: 'event-log',   group: '检查工具', icon: '📋', title: '事件日志错误检查', desc: '24h 错误/严重事件排查', comp: EventLog, size: { width: 980, height: 760 } },
  { id: 'device-issues', group: '检查工具', icon: '⚠️', title: '设备管理器问题检查', desc: '黄色感叹号设备排查', comp: DeviceIssues, size: { width: 960, height: 720 } },
  { id: 'share-folders', group: '检查工具', icon: '📁', title: '共享文件夹检查', desc: '本机共享列表与权限', comp: ShareFolders }
]

/** 所有分组的名称（左侧汇总项，保持注册表出现顺序） */
export const groupNames = [...new Set(modules.map(m => m.group).filter(Boolean))]
