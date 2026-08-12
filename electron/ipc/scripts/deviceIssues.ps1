[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $devs = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -ne 0 })
  $list = $devs | Select-Object -First 200 | ForEach-Object {
    [pscustomobject]@{
      name = $_.Name
      status = $_.Status
      errorCode = [int]$_.ConfigManagerErrorCode
      className = $_.PNPClass
      manufacturer = $_.Manufacturer
      deviceId = $_.DeviceID
    }
  }
  [pscustomobject]@{ ok=$true; data=[pscustomobject]@{ total=$list.Count; devices=$list } } | ConvertTo-Json -Compress -Depth 4
} catch {
  [pscustomobject]@{ ok=$false; error=$_.Exception.Message } | ConvertTo-Json -Compress
}
