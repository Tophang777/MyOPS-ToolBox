[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $adapters = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -ne 'Not Present' })
  $ips = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue)
  $routes = @(Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue)
  $dnsList = @(Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue)
  $netList = @()
  foreach ($a in $adapters) {
    $i = $a.InterfaceIndex
    $ipv4 = ''
    $ipv4Obj = $ips | Where-Object { $_.InterfaceIndex -eq $i } | Select-Object -First 1
    if ($ipv4Obj) { $ipv4 = $ipv4Obj.IPAddress }
    $gateway = ''
    $gwObj = $routes | Where-Object { $_.InterfaceIndex -eq $i } | Select-Object -First 1
    if ($gwObj) { $gateway = $gwObj.NextHop }
    $dns = ''
    $dnsArr = @($dnsList | Where-Object { $_.InterfaceIndex -eq $i -and $_.ServerAddresses } | Select-Object -First 3 | ForEach-Object { $_.ServerAddresses })
    if ($dnsArr.Count -gt 0) { $dns = ($dnsArr -join ', ') }
    # LinkSpeed 是格式化字符串（如 "1 Gbps"/"100 Mbps"），正则解析成 Mbps
    $speed = 0
    $speedRaw = [string]$a.LinkSpeed
    if ($speedRaw -match '([\d.]+)\s*([KMG]?)bps') {
      $speedNum = [double]$matches[1]
      $speedUnit = $matches[2]
      if ($speedUnit -eq 'K') { $speedNum = $speedNum / 1000 }
      elseif ($speedUnit -eq 'G') { $speedNum = $speedNum * 1000 }
      $speed = [math]::Round($speedNum, 0)
    } elseif ($speedRaw -match '^\d+$') {
      $speed = [math]::Round([double]$speedRaw / 1e6, 0)
    }
    $netList += [pscustomobject]@{
      name = $a.Name
      status = $a.Status
      mac = $a.MacAddress
      speedMbps = $speed
      ipv4 = $ipv4
      gateway = $gateway
      dns = $dns
    }
  }
  # 已连接（Up）的网卡排最前面，未连接的排后面；同状态按名称
  $netList = @($netList | Sort-Object -Property @{Expression={[bool]($_.status -eq 'Up')}; Descending=$true}, name)
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{ nets = $netList }
  } | ConvertTo-Json -Compress -Depth 4
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
