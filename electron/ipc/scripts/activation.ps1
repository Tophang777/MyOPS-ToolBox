[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $lics = @(Get-CimInstance SoftwareLicensingProduct -ErrorAction SilentlyContinue | Where-Object { $_.PartialProductKey })
  $list = @()
  foreach ($l in $lics) {
    $st = [int]$l.LicenseStatus
    $stText = switch ($st) {
      0 { '未授权' }
      1 { '已激活' }
      2 { 'OOB 宽限期' }
      3 { 'OOT 宽限期' }
      4 { '非正版宽限期' }
      5 { '通知模式' }
      6 { '扩展宽限期' }
      default { '未知状态' }
    }
    $list += [pscustomobject]@{
      name = $l.Name
      status = $st
      statusText = $stText
      productKey = $l.PartialProductKey
      graceDays = $l.GracePeriodRemaining
      installId = $l.InstallationID
    }
  }
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{ licenses = $list }
  } | ConvertTo-Json -Compress -Depth 4
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
