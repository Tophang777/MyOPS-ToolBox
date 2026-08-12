[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $items = @()
  $details = [pscustomobject]@{ disks=@(); services=@(); eventsCount=0 }

  # ---------- 1. CPU 使用率（两次采样取平均，多路 CPU 取第一个） ----------
  $c1 = @((Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue).LoadPercentage)[0]
  Start-Sleep -Milliseconds 500
  $c2 = @((Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue).LoadPercentage)[0]
  $cpu = if ($null -ne $c2) { [math]::Round(($c1 + $c2) / 2, 1) } else { 0 }
  if ($cpu -ge 90) { $st='bad' } elseif ($cpu -ge 70) { $st='warn' } else { $st='ok' }
  $items += [pscustomobject]@{ key='cpu'; name='CPU 使用率'; status=$st; detail="$cpu%" }

  # ---------- 2. 内存 ----------
  $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
  $memTotal = [math]::Round($os.TotalVisibleMemorySize/1MB, 2)
  $memFree  = [math]::Round($os.FreePhysicalMemory/1MB, 2)
  $memUsed  = [math]::Round($memTotal - $memFree, 2)
  $memPct   = if ($memTotal -gt 0) { [math]::Round($memUsed/$memTotal*100, 1) } else { 0 }
  if ($memPct -ge 90) { $st='bad' } elseif ($memPct -ge 70) { $st='warn' } else { $st='ok' }
  $items += [pscustomobject]@{ key='memory'; name='内存使用率'; status=$st; detail="$memPct%（已用 $memUsed GB / 共 $memTotal GB）" }

  # ---------- 3. 磁盘空间 ----------
  $disks = @(Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction SilentlyContinue)
  $diskWarn = $false
  foreach ($d in $disks) {
    $sz = [math]::Round($d.Size/1GB, 1)
    $fr = [math]::Round($d.FreeSpace/1GB, 1)
    $up = if ($sz -gt 0) { [math]::Round((1 - $d.FreeSpace/$d.Size)*100, 1) } else { 0 }
    if ($up -ge 90) { $diskWarn = $true }
    $details.disks += [pscustomobject]@{ device=$d.DeviceID; sizeGb=$sz; freeGb=$fr; usedPct=$up }
  }
  $diskSt = if ($diskWarn) { 'bad' } else { 'ok' }
  $diskDetail = "$($disks.Count) 块磁盘"
  if ($diskWarn) { $diskDetail += "，存在使用率超 90% 的磁盘" } else { $diskDetail += "，空间充足" }
  $items += [pscustomobject]@{ key='disk'; name='磁盘空间'; status=$diskSt; detail=$diskDetail }

  # ---------- 4. 系统服务（自动启动但未运行的） ----------
  $svcBad = @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.StartMode -eq 'Auto' -and $_.State -ne 'Running' } | Select-Object -First 10)
  foreach ($s in $svcBad) { $details.services += [pscustomobject]@{ name=$s.Name; displayName=$s.DisplayName; state=$s.State } }
  if ($svcBad.Count -gt 0) { $items += [pscustomobject]@{ key='services'; name='系统服务'; status='warn'; detail="$($svcBad.Count) 个自动启动服务未运行" } }
  else { $items += [pscustomobject]@{ key='services'; name='系统服务'; status='ok'; detail='自动启动服务全部运行正常' } }

  # ---------- 5. 事件日志错误（24h，System + Application） ----------
  $since = (Get-Date).AddHours(-24)
  $evtCount = 0
  foreach ($log in @('System','Application')) {
    try {
      $evtCount += @(Get-WinEvent -FilterHashtable @{ LogName=$log; Level=1,2; StartTime=$since } -MaxEvents 500 -ErrorAction Stop).Count
    } catch {}
  }
  $details.eventsCount = $evtCount
  if ($evtCount -ge 10) { $items += [pscustomobject]@{ key='events'; name='事件日志错误(24h)'; status='bad'; detail="$evtCount 条错误/严重事件" } }
  elseif ($evtCount -gt 0) { $items += [pscustomobject]@{ key='events'; name='事件日志错误(24h)'; status='warn'; detail="$evtCount 条错误/严重事件" } }
  else { $items += [pscustomobject]@{ key='events'; name='事件日志错误(24h)'; status='ok'; detail='24 小时内无错误事件' } }

  # ---------- 6. 系统激活 ----------
  $lic = @(Get-CimInstance SoftwareLicensingProduct -ErrorAction SilentlyContinue | Where-Object { $_.PartialProductKey }) | Select-Object -First 1
  $actDetail = if ($lic -and $lic.LicenseStatus -eq 1) { '已激活' } elseif ($lic) { "未激活（状态码 $($lic.LicenseStatus)）" } else { '未获取到授权信息' }
  $actSt = if ($lic -and $lic.LicenseStatus -eq 1) { 'ok' } else { 'warn' }
  $items += [pscustomobject]@{ key='activation'; name='系统激活'; status=$actSt; detail=$actDetail }

  # ---------- 7. 开机时间 ----------
  $boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue).LastBootUpTime
  if ($boot) {
    $up = (Get-Date) - $boot
    $days = [math]::Floor($up.TotalDays)
    $hours = [math]::Floor($up.Hours)
    $items += [pscustomobject]@{ key='uptime'; name='开机时间'; status='ok'; detail="已运行 $days 天 $hours 小时（$($boot.ToString('yyyy-MM-dd HH:mm:ss')) 开机）" }
  }

  # ---------- 总体评级 ----------
  $badCount = @($items | Where-Object { $_.status -eq 'bad' }).Count
  $warnCount = @($items | Where-Object { $_.status -eq 'warn' }).Count
  $overall = if ($badCount -gt 0) { 'bad' } elseif ($warnCount -gt 0) { 'warn' } else { 'ok' }

  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      overall = $overall
      summary = [pscustomobject]@{ ok = @($items | Where-Object { $_.status -eq 'ok' }).Count; warn = $warnCount; bad = $badCount }
      items = $items
      details = $details
    }
  } | ConvertTo-Json -Compress -Depth 6
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
