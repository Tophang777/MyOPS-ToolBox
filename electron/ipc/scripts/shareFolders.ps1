[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $shares = @(Get-CimInstance Win32_Share -ErrorAction SilentlyContinue)
  $list = @()
  foreach ($s in $shares) {
    $typeText = switch ($s.Type) {
      0 { '磁盘共享' }
      1 { '打印机共享' }
      2 { '设备共享' }
      3 { 'IPC 管理' }
      2147483648 { '磁盘管理' }
      default { "类型 $($s.Type)" }
    }
    # 管理共享：盘符加 $（C$/D$…）、ADMIN$、IPC$、PRINT$ 等默认隐藏共享
    $isAdmin = ($s.Name -match '^[A-Za-z]\$$') -or ($s.Name -in @('ADMIN$','IPC$','PRINT$','FAX$'))
    $access = @()
    try {
      $acc = @(Get-SmbShareAccess -Name $s.Name -ErrorAction Stop)
      foreach ($a in $acc) {
        $access += [pscustomobject]@{ account = $a.AccountName; right = $a.AccessRight }
      }
    } catch {}
    $list += [pscustomobject]@{
      name        = $s.Name
      path        = $s.Path
      description = $s.Description
      typeText    = $typeText
      adminShare  = $isAdmin
      access      = $access
    }
  }
  # 普通共享排前面，管理共享沉底
  $list = @($list | Sort-Object { $_.adminShare }, { $_.name })

  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      total      = $list.Count
      adminCount = @($list | Where-Object { $_.adminShare }).Count
      shares     = $list
    }
  } | ConvertTo-Json -Compress -Depth 5
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
