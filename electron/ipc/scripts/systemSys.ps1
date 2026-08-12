[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $os = Get-CimInstance Win32_OperatingSystem
  $cs = Get-CimInstance Win32_ComputerSystem
  $bios = Get-CimInstance Win32_BIOS
  $osverReg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
  $displayVersion = ''
  if ($osverReg.DisplayVersion) { $displayVersion = $osverReg.DisplayVersion }
  elseif ($osverReg.ReleaseId) { $displayVersion = $osverReg.ReleaseId }
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      osName = $os.Caption
      osVersion = $os.Version
      osBuild = $os.BuildNumber
      osDisplayVersion = $displayVersion
      osArch = $os.OSArchitecture
      hostName = $env:COMPUTERNAME
      biosSerial = $bios.SerialNumber
      memTotalGb = [math]::Round($cs.TotalPhysicalMemory/1GB, 2)
      memFreeGb = [math]::Round($os.FreePhysicalMemory/1MB, 2)
    }
  } | ConvertTo-Json -Compress -Depth 3
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
