[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $cpu = @(Get-CimInstance Win32_Processor)[0]
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      cpuName = if ($cpu.Name) { $cpu.Name } else { '未知型号' }
      cpuCores = $cpu.NumberOfCores
      cpuThreads = $cpu.NumberOfLogicalProcessors
    }
  } | ConvertTo-Json -Compress -Depth 3
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
