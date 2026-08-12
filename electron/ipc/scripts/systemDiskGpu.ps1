[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $disk = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3')
  $gpus = @(Get-CimInstance Win32_VideoController)
  $gpuClass = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
  $gpuList = @()
  $gpuIdx = 0
  foreach ($g in $gpus) {
    $gpuName = $g.Name
    $mem = 0
    try {
      $subKey = $gpuClass + '\' + $gpuIdx.ToString('D4')
      $sub = Get-ItemProperty -Path $subKey -ErrorAction Stop
      $qw = $sub.'HardwareInformation.qwMemorySize'
      if ($qw) { $mem = [double]$qw }
    } catch {}
    if (-not $mem) { try { $mem = [double]$g.AdapterRAM } catch {} }
    if ($mem -lt 0) { $mem = 0 }
    $dDate = ''
    if ($g.DriverDate) { try { $dDate = [Management.ManagementDateTimeConverter]::ToDateTime($g.DriverDate).ToString('yyyy-MM-dd') } catch {} }
    $gpuList += [pscustomobject]@{ name = $gpuName; vramGb = [math]::Round($mem/1GB, 2); driverVersion = $g.DriverVersion; driverDate = $dDate }
    $gpuIdx++
  }
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      disks = @($disk | ForEach-Object { [pscustomobject]@{ device = $_.DeviceID; sizeGb = [math]::Round($_.Size/1GB, 2); freeGb = [math]::Round($_.FreeSpace/1GB, 2) } })
      gpus = $gpuList
    }
  } | ConvertTo-Json -Compress -Depth 4
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
