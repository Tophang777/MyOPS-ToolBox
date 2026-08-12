[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $targets = @(__TARGETS__)
  $rounds = 4
  # 每个目标的统计容器（引用类型，直接改属性）
  $stat = @{}
  foreach ($t in $targets) { $stat[$t] = [pscustomobject]@{ ok = 0; times = @() } }

  # 4 轮并发探测：每轮为每个目标新建独立 Ping 实例，只发一次异步请求
  for ($r = 0; $r -lt $rounds; $r++) {
    $pings = @(); $tasks = @()
    foreach ($t in $targets) {
      $p = New-Object System.Net.NetworkInformation.Ping
      $pings += $p
      $tasks += $p.SendPingAsync($t, 1200)
    }
    try { [System.Threading.Tasks.Task]::WaitAll($tasks) } catch {}
    for ($i = 0; $i -lt $targets.Count; $i++) {
      try {
        if ($tasks[$i].Result.Status -eq 'Success') {
          $st = $stat[$targets[$i]]
          $st.ok = $st.ok + 1
          $st.times += $tasks[$i].Result.RoundtripTime
        }
      } catch {}
      $pings[$i].Dispose()
    }
  }

  $results = @()
  foreach ($t in $targets) {
    $st = $stat[$t]
    $n = $st.times.Count
    $avg = if ($n) { [math]::Round((($st.times | Measure-Object -Average).Average), 1) } else { 0 }
    $min = if ($n) { ($st.times | Measure-Object -Minimum).Minimum } else { 0 }
    $max = if ($n) { ($st.times | Measure-Object -Maximum).Maximum } else { 0 }
    $lost = $rounds - $st.ok
    $results += [pscustomobject]@{
      host     = $t
      sent     = $rounds
      received = $st.ok
      lostPct  = [math]::Round($lost / $rounds * 100)
      avgMs    = $avg
      minMs    = $min
      maxMs    = $max
      ok       = ($st.ok -gt 0)
    }
  }

  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      total   = $targets.Count
      online  = @($results | Where-Object { $_.ok }).Count
      results = $results
    }
  } | ConvertTo-Json -Compress -Depth 5
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
