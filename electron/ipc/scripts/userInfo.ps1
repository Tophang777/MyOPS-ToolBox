[Console]::OutputEncoding=[System.Text.Encoding]::UTF8
try {
  $u = '__USERNAME__'
  $adError = ''
  # 尝试 AD 模块结构化查询
  try {
    $null = Get-Command Get-ADUser -ErrorAction Stop
    $user = Get-ADUser -Identity $u -Properties * -ErrorAction Stop
    $groups = @($user.MemberOf | ForEach-Object {
      try { (Get-ADGroup -Identity $_ -ErrorAction Stop).Name } catch { ($_ -split ',')[0] -replace '^CN=','' }
    } | Sort-Object)
    [pscustomobject]@{
      ok = $true
      data = [pscustomobject]@{
        mode = 'ad'
        user = [pscustomobject]@{
          samAccountName      = $user.SamAccountName
          displayName         = $user.DisplayName
          description         = $user.Description
          enabled             = [bool]$user.Enabled
          lockedOut           = [bool]$user.LockedOut
          lastLogonDate       = if ($user.LastLogonDate) { $user.LastLogonDate.ToString('yyyy-MM-dd HH:mm:ss') } else { '' }
          passwordLastSet     = if ($user.PasswordLastSet) { $user.PasswordLastSet.ToString('yyyy-MM-dd HH:mm:ss') } else { '' }
          passwordExpired     = [bool]$user.PasswordExpired
          passwordNeverExpires = [bool]$user.PasswordNeverExpires
          badLogonCount       = $user.BadLogonCount
          lastBadPasswordAttempt = if ($user.LastBadPasswordAttempt) { $user.LastBadPasswordAttempt.ToString('yyyy-MM-dd HH:mm:ss') } else { '' }
          created             = if ($user.Created) { $user.Created.ToString('yyyy-MM-dd HH:mm:ss') } else { '' }
          distinguishedName   = $user.DistinguishedName
        }
        groups = $groups
      }
    } | ConvertTo-Json -Compress -Depth 5
    return
  } catch {
    $adError = $_.Exception.Message
  }

  # 回退：net user /domain 原始文本（任何加入域的机器都可用）
  $raw = (& net user $u /domain 2>&1 | Out-String)
  [pscustomobject]@{
    ok = $true
    data = [pscustomobject]@{
      mode = 'net'
      raw  = $raw
      adError = $adError
    }
  } | ConvertTo-Json -Compress -Depth 3
} catch {
  [pscustomobject]@{ ok = $false; error = $_.Exception.Message } | ConvertTo-Json -Compress
}
