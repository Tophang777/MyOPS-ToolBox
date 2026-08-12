[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  # 1) 找本机主 IPv4（优先有默认路由的网卡）
  $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Select-Object -First 1
  $ipConf = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -ne '127.0.0.1' -and $_.PrefixLength -ge 8 -and $_.PrefixLength -le 30 })
  $primary = $null
  if ($route) { $primary = $ipConf | Where-Object { $_.InterfaceIndex -eq $route.InterfaceIndex } | Select-Object -First 1 }
  if (-not $primary) { $primary = $ipConf | Select-Object -First 1 }
  if (-not $primary) { throw '未找到本机有效的 IPv4 地址' }

  $localIp = $primary.IPAddress
  $prefix = [int]$primary.PrefixLength
  $gateway = if ($route) { [string]$route.NextHop } else { '' }

  # 2) 计算网段与主机列表（上限 1024 个 IP，即 /22 以内；/24 为 254 个）
  $bytes = [System.Net.IPAddress]::Parse($localIp).GetAddressBytes()
  [array]::Reverse($bytes)
  $u = [BitConverter]::ToUInt32($bytes, 0)
  # 掩码计算（防呆版）：纯字符串转 UInt32（'111...000' 按二进制解析），
  # 不用十六进制字面量、不用位位移，任何 PowerShell 版本都不可能产生负数，
  # 彻底杜绝「-256 无法转 UInt32」这类报错
  $mask = [Convert]::ToUInt32(('1' * $prefix).PadRight(32, '0'), 2)
  $hostMask = [Convert]::ToUInt32(('0' * $prefix).PadRight(32, '1'), 2)
  $netU = $u -band $mask
  $bcastU = $netU -bor $hostMask
  $nb = [BitConverter]::GetBytes([uint32]$netU); [array]::Reverse($nb)
  $netStr = [System.Net.IPAddress]::new($nb).ToString()
  $total = [math]::Min([double]($bcastU - $netU - 1), 1024.0)
  $hosts = @()
  for ($i = 1; $i -le $total; $i++) {
    $hb = [BitConverter]::GetBytes([uint32]($netU + $i)); [array]::Reverse($hb)
    $hosts += [System.Net.IPAddress]::new($hb).ToString()
  }

  # 3) .NET Ping 异步并行探测（150ms 超时，全网段并发）
  # 注意：.NET Ping 对象同一实例不能并发 SendPingAsync（会抛「异步调用已在进行中」），
  # 所以每个目标 IP 单独 new 一个 Ping 实例，各自只发一次，互不干扰；
  # 等待全部完成后统一 Dispose 释放资源
  $tasks = @{}
  foreach ($h in $hosts) {
    $tasks[$h] = [pscustomobject]@{
      ip   = $h
      ping = [System.Net.NetworkInformation.Ping]::new()
      task = $null
    }
  }
  foreach ($t in $tasks.Values) { $t.task = $t.ping.SendPingAsync($t.ip, 150) }
  [System.Threading.Tasks.Task]::WaitAll([System.Threading.Tasks.Task[]]@($tasks.Values | ForEach-Object { $_.task }))
  $online = @()
  foreach ($t in $tasks.Values) {
    if ($t.task.Result.Status -eq 'Success') { $online += $t.ip }
    $t.ping.Dispose()
  }

  # 4) ARP 邻居表补充：禁 ping 但可达的设备
  $macMap = @{}
  $neighbors = @(Get-NetNeighbor -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
    $_.State -in @('Reachable','Stale','Permanent','Delay','Probe') -and $_.LinkLayerAddress -and $_.IPAddress -ne $localIp
  })
  foreach ($n in $neighbors) {
    if ($n.IPAddress -match '^(\d{1,3}\.){3}\d{1,3}$' -and -not $macMap.ContainsKey($n.IPAddress)) {
      $macMap[$n.IPAddress] = $n.LinkLayerAddress
    }
  }

  # 5) 合并：ping 在线 = true；仅 ARP 可达 = false
  $all = @{}
  foreach ($h in $online) { $all[$h] = $true }
  foreach ($k in $macMap.Keys) { if (-not $all.ContainsKey($k)) { $all[$k] = $false } }

  # 6) Dns 异步反向解析主机名（每台最多等 1.2s，整体并行）
  $dnsAr = @{}
  foreach ($h in $all.Keys) { $dnsAr[$h] = [System.Net.Dns]::BeginGetHostEntry($h, $null, $null) }
  $names = @{}
  foreach ($h in $all.Keys) {
    $ar = $dnsAr[$h]
    if ($ar.AsyncWaitHandle.WaitOne(1200)) {
      try { $names[$h] = ([System.Net.Dns]::EndGetHostEntry($ar)).HostName } catch { $names[$h] = '' }
    } else { $names[$h] = '' }
  }

  # 7) 输出 JSON
  $devices = @($all.Keys | Sort-Object { [System.Net.IPAddress]::Parse($_) } | ForEach-Object {
    [pscustomobject]@{
      ip = $_
      hostname = $names[$_]
      mac = if ($macMap.ContainsKey($_)) { $macMap[$_] } else { '' }
      online = [bool]$all[$_]
      source = if ($all[$_]) { 'ping' } else { 'arp' }
    }
  })
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      localIp = $localIp
      network = "$netStr/$prefix"
      gateway = $gateway
      scanned = $hosts.Count
      onlineCount = $online.Count
      deviceCount = $devices.Count
      devices = $devices
    }
  } | ConvertTo-Json -Compress -Depth 4
} catch {
  [pscustomobject]@{ ok = $false; error = "扫描失败: $($_.Exception.Message)" } | ConvertTo-Json -Compress
}
