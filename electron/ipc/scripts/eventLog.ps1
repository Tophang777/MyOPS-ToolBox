[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $since = (Get-Date).AddHours(-24)
  $all = @()
  foreach ($log in @('System','Application')) {
    try {
      $all += Get-WinEvent -FilterHashtable @{ LogName=$log; Level=1,2; StartTime=$since } -MaxEvents 300 -ErrorAction Stop
    } catch {}
  }
  $list = $all | Sort-Object TimeCreated -Descending | Select-Object -First 300 | ForEach-Object {
    $msg = $_.Message
    if ($msg -and $msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + '…' }
    $lv = if ($_.Level -eq 1) { '严重' } else { '错误' }
    [pscustomobject]@{
      time = $_.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss')
      log = $_.LogName
      level = $lv
      levelId = [int]$_.Level
      source = $_.ProviderName
      eventId = $_.Id
      message = $msg
    }
  }
  [pscustomobject]@{ ok=$true; data=[pscustomobject]@{ total=$list.Count; events=$list } } | ConvertTo-Json -Compress -Depth 4
} catch {
  [pscustomobject]@{ ok=$false; error=$_.Exception.Message } | ConvertTo-Json -Compress
}
