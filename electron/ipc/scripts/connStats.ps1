$conns = @(Get-NetTCPConnection -ErrorAction SilentlyContinue)
$byState = @($conns | Group-Object State | Sort-Object Count -Descending | ForEach-Object {
  [pscustomobject]@{ state = $_.Name; count = $_.Count }
})
$byProc = @($conns | Where-Object { $_.OwningProcess -gt 0 } | Group-Object OwningProcess | Sort-Object Count -Descending | Select-Object -First 30 | ForEach-Object {
  $p = Get-Process -Id $_.Name -ErrorAction SilentlyContinue
  [pscustomobject]@{ pid = $_.Name; name = if ($p) { $p.ProcessName } else { '未知' }; count = $_.Count }
})
$estab = ($conns | Where-Object { $_.State -eq 'Established' }).Count
[pscustomobject]@{
  total   = $conns.Count
  estab   = $estab
  byState = $byState
  byProc  = $byProc
} | ConvertTo-Json -Compress -Depth 4
