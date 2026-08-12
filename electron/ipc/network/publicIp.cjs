/* ============================================================
 * network/publicIp.cjs — 公网 IP 查询
 *
 * 走联网 API 查出口公网 IP 和归属地。
 * 多个免费 API 兜底，按顺序尝试，返回第一个成功的：
 *   1. ipinfo.io（含城市/地区/运营商）
 *   2. api.ipify.org（纯 IP）
 *   3. myip.ipip.net（国内可达，含归属地文本）
 * 每个请求 8 秒超时。
 * ============================================================ */
const { ipcMain } = require('electron')
const https = require('https')

/* ===== 地点中英映射：ipinfo.io 返回英文城市/地区/国家代码，这里转成中文显示 ===== */

// 国家代码 → 中文
const COUNTRY_CN = {
  CN: '中国', US: '美国', JP: '日本', KR: '韩国', KP: '朝鲜', SG: '新加坡', HK: '中国香港',
  TW: '中国台湾', MO: '中国澳门', GB: '英国', DE: '德国', FR: '法国', RU: '俄罗斯',
  CA: '加拿大', AU: '澳大利亚', IN: '印度', NL: '荷兰', SE: '瑞典', CH: '瑞士', IT: '意大利',
  ES: '西班牙', BR: '巴西', AE: '阿联酋', SA: '沙特阿拉伯', TH: '泰国', VN: '越南',
  MY: '马来西亚', ID: '印度尼西亚', PH: '菲律宾', NZ: '新西兰', IE: '爱尔兰', FI: '芬兰',
  NO: '挪威', DK: '丹麦', BE: '比利时', AT: '奥地利', PL: '波兰', UA: '乌克兰', TR: '土耳其',
  IL: '以色列', EG: '埃及', ZA: '南非', MX: '墨西哥', AR: '阿根廷', CL: '智利', RO: '罗马尼亚',
  CZ: '捷克', PT: '葡萄牙', GR: '希腊', HU: '匈牙利', SK: '斯洛伐克', HR: '克罗地亚',
  BG: '保加利亚', RS: '塞尔维亚', LT: '立陶宛', LV: '拉脱维亚', EE: '爱沙尼亚', IS: '冰岛',
  LU: '卢森堡', MT: '马耳他', CY: '塞浦路斯', PA: '巴拿马', KZ: '哈萨克斯坦', UZ: '乌兹别克斯坦',
  PK: '巴基斯坦', BD: '孟加拉国', LK: '斯里兰卡', NP: '尼泊尔', MM: '缅甸', KH: '柬埔寨',
  LA: '老挝', BN: '文莱', PG: '巴布亚新几内亚', FJ: '斐济', MC: '摩纳哥', AD: '安道尔',
  LI: '列支敦士登', SM: '圣马力诺', VA: '梵蒂冈', GI: '直布罗陀', FO: '法罗群岛'
}

// 常见英文城市/地区 → 中文（ipinfo 的 city/region 字段）
const LOC_CN = {
  // 中国主要城市
  Beijing: '北京', Shanghai: '上海', Guangzhou: '广州', Shenzhen: '深圳', Hangzhou: '杭州',
  Chengdu: '成都', Wuhan: '武汉', 'Xi\'an': '西安', Xian: '西安', Nanjing: '南京', Tianjin: '天津',
  Chongqing: '重庆', Suzhou: '苏州', Qingdao: '青岛', Dalian: '大连', Kunming: '昆明',
  Xiamen: '厦门', Fuzhou: '福州', Changsha: '长沙', Zhengzhou: '郑州', Jinan: '济南',
  Harbin: '哈尔滨', Shenyang: '沈阳', Hefei: '合肥', Nanchang: '南昌', Guiyang: '贵阳',
  Nanning: '南宁', Shijiazhuang: '石家庄', Taiyuan: '太原', Urumqi: '乌鲁木齐',
  Lanzhou: '兰州', Hohhot: '呼和浩特', Ningbo: '宁波', Wuxi: '无锡', Foshan: '佛山',
  Dongguan: '东莞', Zhuhai: '珠海', Zhongshan: '中山', Haikou: '海口', Sanya: '三亚',
  Lhasa: '拉萨', Yinchuan: '银川', Xining: '西宁', Changchun: '长春', Nantong: '南通',
  Xuzhou: '徐州', Luoyang: '洛阳', Tangshan: '唐山', Handan: '邯郸', Baoding: '保定',
  Weihai: '威海', Yantai: '烟台', Zibo: '淄博', Jinhua: '金华', Wenzhou: '温州',
  Taizhou: '台州', Jiaxing: '嘉兴', Shaoxing: '绍兴', Yangzhou: '扬州', Zhenjiang: '镇江',
  Changzhou: '常州', Quanzhou: '泉州', Zhangzhou: '漳州', Putian: '莆田', Huizhou: '惠州',
  Jiangmen: '江门', Zhanjiang: '湛江', Maoming: '茂名', Shantou: '汕头', Jieyang: '揭阳',
  Guilin: '桂林', Liuzhou: '柳州', Beihai: '北海', Mianyang: '绵阳', Deyang: '德阳',
  Yibin: '宜宾', Luzhou: '泸州', Zigong: '自贡', Nanchong: '南充', Xiangyang: '襄阳',
  Yichang: '宜昌', Jingzhou: '荆州', Yueyang: '岳阳', Zhuzhou: '株洲', Xiangtan: '湘潭',
  Hengyang: '衡阳', Shaoguan: '韶关', Zhaoqing: '肇庆', Chaozhou: '潮州', Meizhou: '梅州',
  Qinhuangdao: '秦皇岛', Zhangjiakou: '张家口', Chengde: '承德', Langfang: '廊坊', Cangzhou: '沧州',
  Anyang: '安阳', Xinxiang: '新乡', Jiaozuo: '焦作', Nanyang: '南阳', Shangqiu: '商丘',
  Kaifeng: '开封', Pingdingshan: '平顶山', Bengbu: '蚌埠', Wuhu: '芜湖', 'Ma\'anshan': '马鞍山',
  Huainan: '淮南', Fuyang: '阜阳', Ganzhou: '赣州', Jiujiang: '九江', Shangrao: '上饶',
  Jingdezhen: '景德镇', Yichun: '宜春', Jian: '吉安', Pingxiang: '萍乡', XinYu: '新余',
  Qiqihar: '齐齐哈尔', Daqing: '大庆', Mudanjiang: '牡丹江', Jiamusi: '佳木斯', Anshan: '鞍山',
  Fushun: '抚顺', Benxi: '本溪', Dandong: '丹东', Jinzhou: '锦州', Yingkou: '营口', Panjin: '盘锦',
  Huludao: '葫芦岛', Changzhi: '长治', Datong: '大同', Jincheng: '晋城', Linfen: '临汾',
  Yuncheng: '运城', Weinan: '渭南', Baoji: '宝鸡', Xianyang: '咸阳', Hanzhong: '汉中',
  Yulin: '榆林', 'Yan\'an': '延安', Tongchuan: '铜川', Tianshui: '天水', Jiuquan: '酒泉',
  Zhangye: '张掖', Wuwei: '武威', Baiyin: '白银', Pingliang: '平凉', Qingyang: '庆阳',
  Dali: '大理', Yuxi: '玉溪', Qujing: '曲靖', Zhaotong: '昭通', 'Pu\'er': '普洱', Lincang: '临沧',
  Baoshan: '保山', Wenshan: '文山', Chuxiong: '楚雄', Honghe: '红河', Xishuangbanna: '西双版纳',
  Dehong: '德宏', Nujiang: '怒江', Diqing: '迪庆', Akesu: '阿克苏', Kashi: '喀什',
  Hotan: '和田', Bortala: '博尔塔拉', Bayingolin: '巴音郭楞', Changji: '昌吉', Ili: '伊犁',
  Tacheng: '塔城', Altay: '阿勒泰', Hami: '哈密', Turpan: '吐鲁番', Kezilesu: '克孜勒苏',
  'Hong Kong': '香港', Macau: '澳门', Taiwan: '台湾',
  // 中国省级地区（ipinfo region 字段）
  Guangdong: '广东省', Zhejiang: '浙江省', Jiangsu: '江苏省', Sichuan: '四川省', Hubei: '湖北省',
  Shaanxi: '陕西省', Shandong: '山东省', Fujian: '福建省', Hunan: '湖南省', Henan: '河南省',
  Liaoning: '辽宁省', Jilin: '吉林省', Heilongjiang: '黑龙江省', Hebei: '河北省', Shanxi: '山西省',
  Anhui: '安徽省', Jiangxi: '江西省', Guangxi: '广西壮族自治区', Guizhou: '贵州省',
  Yunnan: '云南省', Gansu: '甘肃省', Ningxia: '宁夏回族自治区', Qinghai: '青海省',
  Xinjiang: '新疆维吾尔自治区', Tibet: '西藏自治区', "Inner Mongolia": '内蒙古自治区',
  Hainan: '海南省',
  // 国际大城市
  Tokyo: '东京', Osaka: '大阪', Kyoto: '京都', Seoul: '首尔', Singapore: '新加坡',
  "New York": '纽约', "Los Angeles": '洛杉矶', "San Francisco": '旧金山', Chicago: '芝加哥',
  Houston: '休斯敦', Seattle: '西雅图', Boston: '波士顿', Washington: '华盛顿', Miami: '迈阿密',
  London: '伦敦', Paris: '巴黎', Berlin: '柏林', Munich: '慕尼黑', Frankfurt: '法兰克福',
  Amsterdam: '阿姆斯特丹', Brussels: '布鲁塞尔', Zurich: '苏黎世', Geneva: '日内瓦',
  Vienna: '维也纳', Prague: '布拉格', Warsaw: '华沙', Moscow: '莫斯科', "Saint Petersburg": '圣彼得堡',
  Sydney: '悉尼', Melbourne: '墨尔本', Brisbane: '布里斯班', Perth: '珀斯', Adelaide: '阿德莱德',
  Toronto: '多伦多', Vancouver: '温哥华', Montreal: '蒙特利尔', Ottawa: '渥太华',
  Dubai: '迪拜', 'Abu Dhabi': '阿布扎比', Bangkok: '曼谷', 'Kuala Lumpur': '吉隆坡',
  Jakarta: '雅加达', Manila: '马尼拉', Hanoi: '河内', "Ho Chi Minh City": '胡志明市',
  Mumbai: '孟买', "New Delhi": '新德里', Bangalore: '班加罗尔', Istanbul: '伊斯坦布尔',
  Cairo: '开罗', Johannesburg: '约翰内斯堡', "Mexico City": '墨西哥城', "Sao Paulo": '圣保罗',
  "Buenos Aires": '布宜诺斯艾利斯', Madrid: '马德里', Barcelona: '巴塞罗那', Rome: '罗马',
  Milan: '米兰', Lisbon: '里斯本', Athens: '雅典', Helsinki: '赫尔辛基', Stockholm: '斯德哥尔摩',
  Oslo: '奥斯陆', Copenhagen: '哥本哈根', Dublin: '都柏林', Auckland: '奥克兰'
}

/** 英文地点转中文：查不到返回原文 */
function locToCn(name) {
  if (!name) return ''
  return LOC_CN[name] || name
}

/** 国家代码转中文：查不到返回原代码 */
function countryToCn(code) {
  if (!code) return ''
  return COUNTRY_CN[code] || code
}

function httpsGet(url, timeoutMs) {
  return new Promise((resolve) => {
    const req = https.get(url, { timeout: timeoutMs }, (res) => {
      let body = ''
      res.setEncoding('utf8')
      res.on('data', (d) => { body += d })
      res.on('end', () => resolve({ ok: true, status: res.statusCode, body }))
    })
    req.on('timeout', () => { req.destroy(); resolve({ ok: false, error: '超时' }) })
    req.on('error', (e) => resolve({ ok: false, error: e.code || e.message }))
  })
}

/** 尝试所有 API，返回第一个成功的公网信息 */
async function fetchPublicIp() {
  // 1. ipinfo.io：JSON，字段全
  let r = await httpsGet('https://ipinfo.io/json', 8000)
  if (r.ok && r.status === 200 && r.body) {
    try {
      const j = JSON.parse(r.body)
      if (j.ip) {
        return {
          ip: j.ip,
          city: j.city || '',
          region: j.region || '',
          country: j.country || '',
          org: j.org || '',
          // 中文地点：优先显示中文，查不到保留英文原文
          cityCn: locToCn(j.city),
          regionCn: locToCn(j.region),
          countryCn: countryToCn(j.country),
          source: 'ipinfo.io'
        }
      }
    } catch { /* 解析失败继续下一个 */ }
  }

  // 2. api.ipify.org：纯 IP JSON
  r = await httpsGet('https://api.ipify.org?format=json', 8000)
  if (r.ok && r.status === 200 && r.body) {
    try {
      const j = JSON.parse(r.body)
      if (j.ip) return { ip: j.ip, source: 'ipify.org' }
    } catch { /* 继续 */ }
  }

  // 3. myip.ipip.net：国内可达，文本格式
  r = await httpsGet('https://myip.ipip.net', 8000)
  if (r.ok && r.status === 200 && r.body) {
    const m = r.body.match(/(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})/)
    if (m) return { ip: m[1], raw: r.body.trim().slice(0, 200), source: 'myip.ipip.net' }
  }

  throw new Error('所有公网 IP 查询接口均失败（请检查网络连接）')
}

ipcMain.handle('public-ip', async () => {
  try {
    const data = await fetchPublicIp()
    return { ok: true, data }
  } catch (e) {
    return { ok: false, error: e.message }
  }
})
