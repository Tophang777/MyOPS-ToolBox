# -*- coding: utf-8 -*-
# 建议将此脚本保存为 ANSI 或 UTF-8 with BOM 编码，避免中文乱码

# 创建AD用户管理工具 - 增强版（支持单个/批量创建、CSV批量导入、拼音全拼转换、多选组、OU显示名称、过滤系统组）
# 隐藏PowerShell控制台窗口
if ($host.Name -eq "ConsoleHost") {
    try {
        $hwnd = (Get-Process -Id $pid).MainWindowHandle
        $null = Add-Type -MemberDefinition @'
            [DllImport("user32.dll")]
            public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
'@ -Name "Win32API" -Namespace "Win32" -PassThru
        $null = [Win32.Win32API]::ShowWindow($hwnd, 0)
    }
    catch { Write-Host "无法隐藏控制台窗口" }
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.DirectoryServices

# ========= 拼音转换组件加载 =========
$pinYinDllPath = Join-Path $PSScriptRoot "ChnCharInfo.dll"
$usePinYinLib = $false

if (Test-Path $pinYinDllPath) {
    try {
        Add-Type -Path $pinYinDllPath
        $usePinYinLib = $true
    }
    catch {
        $usePinYinLib = $false
    }
}

# 创建主窗体
$form = New-Object System.Windows.Forms.Form
$form.Text = "Active Directory 用户管理工具 - 支持单个/批量/CSV创建"
$form.Size = New-Object System.Drawing.Size(720, 880)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false

# 创建标签和输入框
$yOffset = 20
$labelWidth = 100
$fieldWidth = 320
$fieldHeight = 25
$spacing = 40

# 域名
$lblDomain = New-Object System.Windows.Forms.Label
$lblDomain.Text = "域名:"
$lblDomain.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblDomain.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblDomain)

$txtDomain = New-Object System.Windows.Forms.TextBox
$txtDomain.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtDomain.Size = New-Object System.Drawing.Size($fieldWidth, $fieldHeight)
$txtDomain.Text = "contoso.com"
$form.Controls.Add($txtDomain)

# 域账号
$yOffset += $spacing
$lblUsername = New-Object System.Windows.Forms.Label
$lblUsername.Text = "域账号:"
$lblUsername.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblUsername.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblUsername)

$txtUsername = New-Object System.Windows.Forms.TextBox
$txtUsername.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtUsername.Size = New-Object System.Drawing.Size($fieldWidth, $fieldHeight)
$form.Controls.Add($txtUsername)

# 密码
$yOffset += $spacing
$lblPassword = New-Object System.Windows.Forms.Label
$lblPassword.Text = "密码:"
$lblPassword.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblPassword.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblPassword)

$txtPassword = New-Object System.Windows.Forms.TextBox
$txtPassword.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtPassword.Size = New-Object System.Drawing.Size($fieldWidth, $fieldHeight)
$txtPassword.PasswordChar = '*'
$form.Controls.Add($txtPassword)

# 用户名字
$yOffset += $spacing
$lblFullName = New-Object System.Windows.Forms.Label
$lblFullName.Text = "用户名字:"
$lblFullName.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblFullName.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblFullName)

$txtFullName = New-Object System.Windows.Forms.TextBox
$txtFullName.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtFullName.Size = New-Object System.Drawing.Size($fieldWidth, 60)
$txtFullName.Multiline = $true
$txtFullName.Enabled = $true
$form.Controls.Add($txtFullName)

# 提示标签
$hintYOffset = $yOffset + 65
$lblFullNameHint = New-Object System.Windows.Forms.Label
$lblFullNameHint.Text = "单个用户直接输入姓名；多个用户请用中文逗号分隔，例如: 张三，李四，王五`n姓名字段：第一个字为姓，其余为名（例如：张三四 -> 姓:张，名:三四）"
$lblFullNameHint.Location = New-Object System.Drawing.Point(130, $hintYOffset)
$lblFullNameHint.Size = New-Object System.Drawing.Size(540, 35)
$lblFullNameHint.ForeColor = "Gray"
$lblFullNameHint.Font = New-Object System.Drawing.Font("微软雅黑", 8)
$form.Controls.Add($lblFullNameHint)

# 调整后续控件的起始位置
$yOffset += 115

# CSV文件上传区域
$csvGroupBox = New-Object System.Windows.Forms.GroupBox
$csvGroupBox.Text = "CSV批量导入（可选）"
$csvGroupBox.Location = New-Object System.Drawing.Point(20, $yOffset)
$csvGroupBox.Size = New-Object System.Drawing.Size(660, 90)
$csvGroupBox.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($csvGroupBox)

$txtCSVPath = New-Object System.Windows.Forms.TextBox
$txtCSVPath.Location = New-Object System.Drawing.Point(15, 40)
$txtCSVPath.Size = New-Object System.Drawing.Size(450, 25)
$txtCSVPath.ReadOnly = $true
$txtCSVPath.BackColor = "White"
$csvGroupBox.Controls.Add($txtCSVPath)

$btnSelectCSV = New-Object System.Windows.Forms.Button
$btnSelectCSV.Text = "选择CSV文件"
$btnSelectCSV.Size = New-Object System.Drawing.Size(100, 25)
$btnSelectCSV.Location = New-Object System.Drawing.Point(480, 40)
$csvGroupBox.Controls.Add($btnSelectCSV)

$btnClearCSV = New-Object System.Windows.Forms.Button
$btnClearCSV.Text = "清除"
$btnClearCSV.Size = New-Object System.Drawing.Size(60, 25)
$btnClearCSV.Location = New-Object System.Drawing.Point(580, 40)
$csvGroupBox.Controls.Add($btnClearCSV)

$yOffset += 105

# 账号前缀
$lblPrefix = New-Object System.Windows.Forms.Label
$lblPrefix.Text = "账号前缀:"
$lblPrefix.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblPrefix.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblPrefix)

$txtPrefix = New-Object System.Windows.Forms.TextBox
$txtPrefix.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtPrefix.Size = New-Object System.Drawing.Size($fieldWidth, $fieldHeight)
$txtPrefix.Text = ""
$form.Controls.Add($txtPrefix)

$lblPrefixHint = New-Object System.Windows.Forms.Label
$lblPrefixHint.Text = "选填，将添加到拼音账号前面（仅手动模式有效）"
$lblPrefixHint.Location = New-Object System.Drawing.Point(460, $yOffset)
$lblPrefixHint.Size = New-Object System.Drawing.Size(220, 20)
$lblPrefixHint.ForeColor = "Gray"
$lblPrefixHint.Font = New-Object System.Drawing.Font("微软雅黑", 8)
$form.Controls.Add($lblPrefixHint)

# 登录名预览
$yOffset += $spacing
$lblSamAccountName = New-Object System.Windows.Forms.Label
$lblSamAccountName.Text = "登录名预览:"
$lblSamAccountName.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblSamAccountName.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblSamAccountName)

$txtSamAccountName = New-Object System.Windows.Forms.TextBox
$txtSamAccountName.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtSamAccountName.Size = New-Object System.Drawing.Size($fieldWidth, $fieldHeight)
$txtSamAccountName.ReadOnly = $true
$txtSamAccountName.BackColor = "LightGray"
$form.Controls.Add($txtSamAccountName)

# 转换拼音按钮
$btnConvertPinyin = New-Object System.Windows.Forms.Button
$btnConvertPinyin.Text = "转换预览"
$btnConvertPinyin.Size = New-Object System.Drawing.Size(80, 25)
$btnConvertPinyin.Location = New-Object System.Drawing.Point((130 + $fieldWidth + 5), $yOffset)
$form.Controls.Add($btnConvertPinyin)

# 状态提示标签
$lblPinyinStatus = New-Object System.Windows.Forms.Label
$lblPinyinStatus.Text = ""
$lblPinyinStatus.Size = New-Object System.Drawing.Size(150, 25)
$lblPinyinStatus.Location = New-Object System.Drawing.Point((130 + $fieldWidth + 5 + 85), $yOffset)
$lblPinyinStatus.ForeColor = "Blue"
$form.Controls.Add($lblPinyinStatus)

# 组织架构下拉框
$yOffset += $spacing
$lblOU = New-Object System.Windows.Forms.Label
$lblOU.Text = "组织架构:"
$lblOU.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblOU.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblOU)

$cmbOU = New-Object System.Windows.Forms.ComboBox
$cmbOU.Location = New-Object System.Drawing.Point(130, $yOffset)
$cmbOU.Size = New-Object System.Drawing.Size(($fieldWidth + 90), $fieldHeight)
$cmbOU.DropDownStyle = "DropDownList"
$form.Controls.Add($cmbOU)

# 权限组多选列表
$yOffset += $spacing
$lblGroup = New-Object System.Windows.Forms.Label
$lblGroup.Text = "权限组(可多选):"
$lblGroup.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblGroup.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblGroup)

$chklstGroups = New-Object System.Windows.Forms.CheckedListBox
$chklstGroups.Location = New-Object System.Drawing.Point(130, $yOffset)
$chklstGroups.Size = New-Object System.Drawing.Size(($fieldWidth + 90), 100)
$chklstGroups.CheckOnClick = $true
$chklstGroups.ScrollAlwaysVisible = $true
$form.Controls.Add($chklstGroups)

# 初始密码
$yOffset += 120
$lblInitPassword = New-Object System.Windows.Forms.Label
$lblInitPassword.Text = "初始密码:"
$lblInitPassword.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblInitPassword.Size = New-Object System.Drawing.Size($labelWidth, $fieldHeight)
$form.Controls.Add($lblInitPassword)

$txtInitPassword = New-Object System.Windows.Forms.TextBox
$txtInitPassword.Location = New-Object System.Drawing.Point(130, $yOffset)
$txtInitPassword.Size = New-Object System.Drawing.Size($fieldWidth, $fieldHeight)
$txtInitPassword.PasswordChar = '*'
$form.Controls.Add($txtInitPassword)

# 连接域控按钮
$yOffset += $spacing
$btnConnect = New-Object System.Windows.Forms.Button
$btnConnect.Text = "连接域控"
$btnConnect.Location = New-Object System.Drawing.Point(130, $yOffset)
$btnConnect.Size = New-Object System.Drawing.Size(140, 30)
$form.Controls.Add($btnConnect)

# 创建账号按钮
$btnCreate = New-Object System.Windows.Forms.Button
$btnCreate.Text = "创建账号"
$btnCreate.Location = New-Object System.Drawing.Point(290, $yOffset)
$btnCreate.Size = New-Object System.Drawing.Size(140, 30)
$btnCreate.Enabled = $false
$form.Controls.Add($btnCreate)

# 状态标签
$yOffset += 50
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "就绪"
$lblStatus.Location = New-Object System.Drawing.Point(20, $yOffset)
$lblStatus.Size = New-Object System.Drawing.Size(660, 60)
$lblStatus.ForeColor = "Blue"
$form.Controls.Add($lblStatus)

# 进度条
$yOffset += 70
$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Location = New-Object System.Drawing.Point(20, $yOffset)
$progressBar.Size = New-Object System.Drawing.Size(660, 20)
$progressBar.Style = "Continuous"
$progressBar.Visible = $false
$form.Controls.Add($progressBar)

# 全局变量
$script:ADConnection = $null
$script:IsConnected = $false
$script:OUMap = @{}
$script:GroupList = @()
$script:CSVData = $null
$script:IsCSVMode = $false

# ========= 辅助函数：从中文名提取姓和名 =========
function Split-ChineseName {
    param([string]$fullName)
    
    if ([string]::IsNullOrWhiteSpace($fullName)) {
        return @{ LastName = ""; FirstName = "" }
    }
    
    $fullName = $fullName.Trim()
    
    # 如果是英文名，整个作为名
    if ($fullName -match '^[a-zA-Z\s]+$') {
        return @{ LastName = ""; FirstName = $fullName }
    }
    
    # 中文名处理：第一个字为姓，其余为名
    $chars = $fullName.ToCharArray()
    if ($chars.Count -ge 1) {
        $lastName = $chars[0].ToString()
        $firstName = ""
        if ($chars.Count -gt 1) {
            $firstName = ($chars[1..($chars.Count-1)] -join "")
        }
        return @{ LastName = $lastName; FirstName = $firstName }
    }
    
    return @{ LastName = ""; FirstName = $fullName }
}

# ========= 拼音转换核心函数 =========
function Get-FullPinyinFromChinese {
    param([string]$chineseText)
    if ([string]::IsNullOrWhiteSpace($chineseText)) { return "" }
    
    $result = ""
    foreach ($char in $chineseText.ToCharArray()) {
        if ($char -match '[\u4e00-\u9fa5]') {
            if ($usePinYinLib) {
                try {
                    $chineseCharObj = New-Object Microsoft.International.Converters.PinYinConverter.ChineseChar($char)
                    $pinyins = $chineseCharObj.Pinyins
                    if ($pinyins -and $pinyins.Count -gt 0) {
                        $fullPinyin = $pinyins[0] -replace '\d+$', ''
                        $result += $fullPinyin.ToLower()
                    }
                    else {
                        $result += "x"
                    }
                }
                catch {
                    $result += "x"
                }
            }
            else {
                $result += "u"
            }
        }
        elseif ($char -match '[a-zA-Z]') {
            $result += $char.ToLower()
        }
    }
    if ([string]::IsNullOrEmpty($result)) { $result = "user" }
    return $result
}

# 生成完整登录名
function Get-FullSamAccountName {
    param([string]$chineseName)
    $pinyin = Get-FullPinyinFromChinese -chineseText $chineseName
    $prefix = $txtPrefix.Text.Trim()
    if (-not [string]::IsNullOrEmpty($prefix)) {
        return "$prefix$pinyin"
    }
    return $pinyin
}

# 预览转换
$btnConvertPinyin.Add_Click({
    if (-not $script:IsConnected) {
        [System.Windows.Forms.MessageBox]::Show("请先连接域控系统", "提示", "OK", "Warning")
        return
    }
    $fullName = $txtFullName.Text.Trim()
    if ([string]::IsNullOrEmpty($fullName)) {
        [System.Windows.Forms.MessageBox]::Show("请先填写用户名字", "提示", "OK", "Warning")
        return
    }
    
    $firstUser = ($fullName -split '，')[0].Trim()
    $previewName = Get-FullSamAccountName -chineseName $firstUser
    $txtSamAccountName.Text = $previewName
    
    if (Test-ADUserExists -SamAccountName $previewName) {
        $lblPinyinStatus.Text = "用户名已存在，请修改前缀"
        $lblPinyinStatus.ForeColor = "Red"
    }
    else {
        $lblPinyinStatus.Text = "用户名可用"
        $lblPinyinStatus.ForeColor = "Green"
    }
})

# 当修改前缀时自动更新预览
$txtPrefix.Add_TextChanged({
    $fullName = $txtFullName.Text.Trim()
    if (-not [string]::IsNullOrEmpty($fullName) -and $script:IsConnected -and -not $script:IsCSVMode) {
        $firstUser = ($fullName -split '，')[0].Trim()
        $previewName = Get-FullSamAccountName -chineseName $firstUser
        $txtSamAccountName.Text = $previewName
        if (Test-ADUserExists -SamAccountName $previewName) {
            $lblPinyinStatus.Text = "用户名已存在，请修改前缀"
            $lblPinyinStatus.ForeColor = "Red"
        }
        else {
            $lblPinyinStatus.Text = "用户名可用"
            $lblPinyinStatus.ForeColor = "Green"
        }
    }
})

# CSV文件选择
$btnSelectCSV.Add_Click({
    $openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
    $openFileDialog.Title = "选择CSV文件"
    $openFileDialog.Filter = "CSV文件 (*.csv)|*.csv|所有文件 (*.*)|*.*"
    $openFileDialog.InitialDirectory = [Environment]::GetFolderPath("Desktop")
    
    if ($openFileDialog.ShowDialog() -eq "OK") {
        $csvFile = $openFileDialog.FileName
        $txtCSVPath.Text = $csvFile
        
        try {
            # 读取CSV文件
            $script:CSVData = Import-Csv -Path $csvFile -Encoding UTF8
            
            if ($script:CSVData.Count -eq 0) {
                throw "CSV文件为空"
            }
            
            # 检查必要的列
            $requiredColumns = @("Name", "SamAccountName", "OU", "Groups", "Password")
            $csvColumns = $script:CSVData[0].PSObject.Properties.Name
            
            $missingColumns = $requiredColumns | Where-Object { $csvColumns -notcontains $_ }
            if ($missingColumns.Count -gt 0) {
                $result = [System.Windows.Forms.MessageBox]::Show(
                    "CSV文件缺少以下必需列: $($missingColumns -join ', ')`n`n是否仍要继续使用？`n（注意：缺少的列将使用默认值或跳过）",
                    "警告", "YesNo", "Warning"
                )
                if ($result -eq "No") {
                    $script:CSVData = $null
                    $txtCSVPath.Text = ""
                    return
                }
            }
            
            $script:IsCSVMode = $true
            $txtFullName.Enabled = $false
            $txtFullName.Text = "CSV模式已启用，将使用CSV文件中的数据"
            $txtFullName.ForeColor = "Gray"
            $cmbOU.Enabled = $false
            $chklstGroups.Enabled = $false
            $txtInitPassword.Enabled = $false
            $txtPrefix.Enabled = $false
            $btnConvertPinyin.Enabled = $false
            
            $lblStatus.Text = "CSV文件已加载，共 $($script:CSVData.Count) 条记录"
            $lblStatus.ForeColor = "Green"
            
            [System.Windows.Forms.MessageBox]::Show(
                "CSV文件加载成功！`n`n记录数: $($script:CSVData.Count)`n`n点击「创建账号」将根据CSV文件批量创建用户。",
                "成功", "OK", "Information"
            )
        }
        catch {
            [System.Windows.Forms.MessageBox]::Show("加载CSV文件失败: $($_.Exception.Message)", "错误", "OK", "Error")
            $script:CSVData = $null
            $txtCSVPath.Text = ""
            $script:IsCSVMode = $false
        }
    }
})

# 清除CSV
$btnClearCSV.Add_Click({
    $script:CSVData = $null
    $txtCSVPath.Text = ""
    $script:IsCSVMode = $false
    $txtFullName.Enabled = $true
    $txtFullName.Text = ""
    $txtFullName.ForeColor = "Black"
    $cmbOU.Enabled = $true
    $chklstGroups.Enabled = $true
    $txtInitPassword.Enabled = $true
    $txtPrefix.Enabled = $true
    $btnConvertPinyin.Enabled = $true
    $lblStatus.Text = "已退出CSV模式"
    $lblStatus.ForeColor = "Blue"
})

# 获取所有组织单元
function Get-ADOrganizationalUnits {
    $ous = @()
    $script:OUMap = @{}
    
    $systemOUKeywords = @(
        "Builtin", "Computers", "Domain Controllers", "ForeignSecurityPrincipals", 
        "LostAndFound", "Managed Service Accounts", "NTDS Quotas", "Program Data", 
        "System", "Users", "Microsoft Exchange", "Microsoft Exchange Security Groups",
        "TAPI", "Infrastructure", "Keys", "DnsAdmins", "DnsUpdateProxy"
    )
    
    try {
        $rootEntry = $script:ADConnection.DirectoryEntry
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($rootEntry)
        $searcher.Filter = "(&(objectClass=organizationalUnit))"
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $ouDN = $result.Properties["distinguishedname"][0]
            $ouName = $result.Properties["name"][0]
            
            $isSystemOU = $false
            foreach ($keyword in $systemOUKeywords) {
                if ($ouName -eq $keyword -or $ouDN -like "*CN=$keyword,*" -or $ouDN -like "*OU=$keyword,*") {
                    $isSystemOU = $true
                    break
                }
            }
            
            if ($ouDN -like "*OU=Domain Controllers,*") {
                $isSystemOU = $true
            }
            
            if (-not $isSystemOU) {
                $ous += $ouName
                $script:OUMap[$ouName] = $ouDN
            }
        }
        $ous = $ous | Sort-Object
    } catch { }
    return $ous
}

# 获取安全组
function Get-ADSecurityGroups {
    $groups = @()
    
    $systemGroups = @(
        "Domain Admins", "Domain Users", "Domain Computers", "Domain Guests",
        "Enterprise Admins", "Schema Admins", "Administrators", "Users", "Guests",
        "Print Operators", "Backup Operators", "Replicator", "Remote Desktop Users",
        "Network Configuration Operators", "Performance Monitor Users", "Performance Log Users",
        "Distributed COM Users", "IIS_IUSRS", "Cryptographic Operators", "Event Log Readers",
        "Certificate Service DCOM Access", "RDS Remote Access Servers", "RDS Endpoint Servers",
        "RDS Management Servers", "Hyper-V Administrators", "Access Control Assistance Operators",
        "System Managed Accounts Group", "Cloneable Domain Controllers", "Domain Controllers",
        "Cert Publishers", "Enterprise Read-only Domain Controllers", "Read-only Domain Controllers",
        "Group Policy Creator Owners", "Denied RODC Password Replication Group",
        "Allowed RODC Password Replication Group", "Pre-Windows 2000 Compatible Access",
        "Windows Authorization Access Group", "Terminal Server License Servers",
        "DHCP Administrators", "DHCP Users", "DnsAdmins", "DnsUpdateProxy"
    )
    
    try {
        $rootEntry = $script:ADConnection.DirectoryEntry
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($rootEntry)
        $searcher.Filter = "(&(objectClass=group)(groupType:1.2.840.113556.1.4.803:=2147483648))"
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $groupName = $result.Properties["name"][0]
            $groupDN = $result.Properties["distinguishedname"][0]
            $isSystem = $false
            
            if ($systemGroups -contains $groupName) { $isSystem = $true }
            if ($groupDN -like "*CN=Builtin,*") { $isSystem = $true }
            
            if ($groupDN -like "*CN=Users,*" -and $groupName -in @("Domain Users", "Domain Guests", "Users", "Guests")) { 
                $isSystem = $true 
            }
            
            if ($groupName -eq "Domain Controllers") { $isSystem = $true }
            
            if (-not $isSystem) { 
                $groups += $groupName 
            }
        }
        $groups = $groups | Sort-Object
    } catch { }
    return $groups
}

# 连接域控
function Connect-DomainController {
    $domain = $txtDomain.Text.Trim()
    $username = $txtUsername.Text.Trim()
    $password = $txtPassword.Text
    if ([string]::IsNullOrEmpty($domain) -or [string]::IsNullOrEmpty($username) -or [string]::IsNullOrEmpty($password)) {
        [System.Windows.Forms.MessageBox]::Show("请填写完整的域名、域账号和密码", "提示", "OK", "Warning")
        return $false
    }
    try {
        $lblStatus.Text = "正在连接域控..."
        $lblStatus.ForeColor = "Orange"
        $form.Refresh()
        $dc = Get-DomainController -Domain $domain
        $ldapPath = "LDAP://$dc"
        $directoryEntry = New-Object System.DirectoryServices.DirectoryEntry($ldapPath, "$domain\$username", $password)
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($directoryEntry)
        $searcher.Filter = "(&(objectClass=domain))"
        $result = $searcher.FindOne()
        if ($result -eq $null) { throw "无法连接到域控" }
        $script:ADConnection = @{
            DirectoryEntry = $directoryEntry
            Domain = $domain
            DC = $dc
            Username = $username
            Password = $password
        }
        $lblStatus.Text = "正在获取组织架构..."
        $form.Refresh()
        $progressBar.Visible = $true
        $progressBar.Value = 20
        $ous = Get-ADOrganizationalUnits
        $cmbOU.Items.Clear()
        $cmbOU.Items.Add("")
        foreach ($ou in $ous) { $cmbOU.Items.Add($ou) }
        if ($cmbOU.Items.Count -gt 0) { $cmbOU.SelectedIndex = 0 }
        $progressBar.Value = 60
        $lblStatus.Text = "正在获取权限组..."
        $form.Refresh()
        $groups = Get-ADSecurityGroups
        $chklstGroups.Items.Clear()
        foreach ($group in $groups) { $chklstGroups.Items.Add($group) }
        $script:GroupList = $groups
        $progressBar.Value = 100
        Start-Sleep -Milliseconds 500
        $progressBar.Visible = $false
        $progressBar.Value = 0
        $script:IsConnected = $true
        $lblStatus.Text = "已成功连接到域控: $domain (服务器: $dc)"
        $lblStatus.ForeColor = "Green"
        $btnCreate.Enabled = $true
        [System.Windows.Forms.MessageBox]::Show("连接成功！`n域控服务器: $dc", "提示", "OK", "Information")
        return $true
    } catch {
        $lblStatus.Text = "连接失败: $($_.Exception.Message)"
        $lblStatus.ForeColor = "Red"
        $script:IsConnected = $false
        $btnCreate.Enabled = $false
        $progressBar.Visible = $false
        [System.Windows.Forms.MessageBox]::Show("连接失败: $($_.Exception.Message)", "错误", "OK", "Error")
        return $false
    }
}

function Get-DomainController {
    param($Domain)
    try {
        $domainContext = New-Object System.DirectoryServices.ActiveDirectory.DirectoryContext("Domain", $Domain)
        $domainObj = [System.DirectoryServices.ActiveDirectory.Domain]::GetDomain($domainContext)
        return $domainObj.FindDomainController().Name
    } catch { return $Domain }
}

function Test-ADUserExists {
    param($SamAccountName)
    try {
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($script:ADConnection.DirectoryEntry)
        $searcher.Filter = "(&(objectClass=user)(sAMAccountName=$SamAccountName))"
        return ($searcher.FindOne() -ne $null)
    } catch { return $false }
}

# 创建AD用户
function Create-ADUser {
    param($SamAccountName, $FullName, $LastName, $FirstName, $Password, $OU)
    
    try {
        if ($OU) {
            $parentPath = "LDAP://$($script:ADConnection.DC)/$OU"
        } else {
            $parentPath = "LDAP://$($script:ADConnection.DC)/CN=Users,$($script:ADConnection.DirectoryEntry.distinguishedName)"
        }
        
        $parentEntry = New-Object System.DirectoryServices.DirectoryEntry($parentPath, "$($script:ADConnection.Domain)\$($script:ADConnection.Username)", $script:ADConnection.Password)
        
        # 使用中文名作为CN
        $cn = $FullName
        $newUser = $parentEntry.Create("user", "CN=$cn")
        
        $newUser.Put("sAMAccountName", $SamAccountName)
        $newUser.Put("userPrincipalName", "$SamAccountName@$($script:ADConnection.Domain)")
        $newUser.Put("displayName", $FullName)
        $newUser.Put("name", $FullName)
        
        if (-not [string]::IsNullOrEmpty($LastName)) {
            $newUser.Put("sn", $LastName)
        }
        if (-not [string]::IsNullOrEmpty($FirstName)) {
            $newUser.Put("givenName", $FirstName)
        }
        
        $newUser.CommitChanges()
        
        $newUser.SetPassword($Password)
        $newUser.CommitChanges()
        
        Start-Sleep -Seconds 1
        
        $newUser.Properties["userAccountControl"].Value = 512
        $newUser.CommitChanges()
        
        $newUser.Properties["userAccountControl"].Value = 66048
        $newUser.CommitChanges()
        
        $newUser.RefreshCache()
        return $newUser.distinguishedName.ToString()
        
    } catch {
        throw "创建用户失败: $($_.Exception.Message)"
    }
}

function Add-UserToGroups {
    param($UserDN, $GroupNames)
    foreach ($groupName in $GroupNames) {
        if ([string]::IsNullOrWhiteSpace($groupName)) { continue }
        try {
            Add-UserToGroup -UserDN $UserDN -GroupName $groupName
        }
        catch { }
    }
}

function Add-UserToGroup {
    param($UserDN, $GroupName)
    try {
        $userLdapPath = "LDAP://$($script:ADConnection.DC)/$UserDN"
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($script:ADConnection.DirectoryEntry)
        $searcher.Filter = "(&(objectClass=group)(name=$GroupName))"
        $result = $searcher.FindOne()
        if (-not $result) { throw "未找到组: $GroupName" }
        $groupEntry = New-Object System.DirectoryServices.DirectoryEntry($result.Path, "$($script:ADConnection.Domain)\$($script:ADConnection.Username)", $script:ADConnection.Password)
        $groupEntry.Invoke("Add", $userLdapPath)
        $groupEntry.CommitChanges()
    } catch { throw "添加到组 $GroupName 失败: $_" }
}

# 解析OU路径
function Resolve-OUPath {
    param($OUName)
    if ([string]::IsNullOrWhiteSpace($OUName)) { return "" }
    
    # 如果已经是DN格式，直接返回
    if ($OUName -match "^OU=.+,DC=") {
        return $OUName
    }
    
    # 否则从映射中查找
    if ($script:OUMap.ContainsKey($OUName)) {
        return $script:OUMap[$OUName]
    }
    
    return ""
}

# 创建单个用户
function Create-SingleUserAccount {
    param($FullName, $SamAccountName, $LastName, $FirstName, $Password, $OU, $Groups)
    
    try {
        $userDN = Create-ADUser -SamAccountName $SamAccountName -FullName $FullName -LastName $LastName -FirstName $FirstName -Password $Password -OU $OU
        
        Start-Sleep -Seconds 2
        
        if ($Groups.Count -gt 0) {
            Add-UserToGroups -UserDN $userDN -GroupNames $Groups
        }
        
        return @{
            Success = $true
            Message = "用户创建成功！`n用户名: $SamAccountName`n姓名: $FullName`n姓: $LastName`n名: $FirstName`n初始密码: $Password"
            SamAccountName = $SamAccountName
        }
    }
    catch {
        return @{
            Success = $false
            Message = "创建失败: $($_.Exception.Message)"
            SamAccountName = $SamAccountName
        }
    }
}

# 从CSV创建用户
function Create-UsersFromCSV {
    param($CSVData)
    
    $successCount = 0
    $failedUsers = @()
    $createdUsers = @()
    
    $progressBar.Visible = $true
    $progressBar.Maximum = $CSVData.Count
    $progressBar.Value = 0
    
    for ($i = 0; $i -lt $CSVData.Count; $i++) {
        $row = $CSVData[$i]
        $lblStatus.Text = "正在创建用户 ($($i+1)/$($CSVData.Count)): $($row.Name)"
        $form.Refresh()
        
        try {
            # 获取CSV字段
            $fullName = $row.Name
            $samAccountName = $row.SamAccountName
            $ouName = $row.OU
            $groupsStr = $row.Groups
            $password = $row.Password
            
            # 验证必需字段
            if ([string]::IsNullOrWhiteSpace($fullName)) {
                $failedUsers += "第 $($i+1) 行: 姓名为空"
                $progressBar.Value = $i + 1
                continue
            }
            
            if ([string]::IsNullOrWhiteSpace($samAccountName)) {
                $failedUsers += "$fullName (SamAccountName为空)"
                $progressBar.Value = $i + 1
                continue
            }
            
            if ([string]::IsNullOrWhiteSpace($password)) {
                $failedUsers += "$fullName (密码为空)"
                $progressBar.Value = $i + 1
                continue
            }
            
            # 检查用户是否已存在
            if (Test-ADUserExists -SamAccountName $samAccountName) {
                $failedUsers += "$fullName (用户名 $samAccountName 已存在)"
                $progressBar.Value = $i + 1
                continue
            }
            
            # 解析OU
            $ouDN = Resolve-OUPath -OUName $ouName
            
            # 解析分组（支持分号或逗号分隔）
            $groups = @()
            if (-not [string]::IsNullOrWhiteSpace($groupsStr)) {
                $groups = $groupsStr -split '[;,]' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
            }
            
            # 分割姓和名
            $nameParts = Split-ChineseName -fullName $fullName
            $lastName = $nameParts.LastName
            $firstName = $nameParts.FirstName
            
            # 创建用户
            $userDN = Create-ADUser -SamAccountName $samAccountName -FullName $fullName -LastName $lastName -FirstName $firstName -Password $password -OU $ouDN
            
            Start-Sleep -Seconds 2
            
            # 添加到组
            if ($groups.Count -gt 0) {
                $lblStatus.Text = "正在添加用户到组 ($($i+1)/$($CSVData.Count)): $fullName"
                $form.Refresh()
                Add-UserToGroups -UserDN $userDN -GroupNames $groups
            }
            
            $successCount++
            $createdUsers += "$fullName -> $samAccountName (OU: $ouName, 组: $groupsStr)"
        }
        catch {
            $errorMsg = $_.Exception.Message
            $failedUsers += "$($row.Name) ($errorMsg)"
        }
        
        $progressBar.Value = $i + 1
    }
    
    $progressBar.Visible = $false
    $progressBar.Value = 0
    
    return @{
        SuccessCount = $successCount
        FailedUsers = $failedUsers
        CreatedUsers = $createdUsers
    }
}

# 批量创建用户（手动逗号分隔）
function Create-BatchUserAccounts {
    param($UserNames, $Password, $OU, $Groups)
    
    $successCount = 0
    $failedUsers = @()
    $createdUsers = @()
    
    $progressBar.Visible = $true
    $progressBar.Maximum = $UserNames.Count
    $progressBar.Value = 0
    
    for ($i = 0; $i -lt $UserNames.Count; $i++) {
        $fullName = $UserNames[$i]
        $lblStatus.Text = "正在创建用户 ($($i+1)/$($UserNames.Count)): $fullName"
        $form.Refresh()
        
        $samAccountName = Get-FullSamAccountName -chineseName $fullName
        
        if (Test-ADUserExists -SamAccountName $samAccountName) {
            $failedUsers += "$fullName (用户名 $samAccountName 已存在)"
            $progressBar.Value = $i + 1
            continue
        }
        
        $nameParts = Split-ChineseName -fullName $fullName
        $lastName = $nameParts.LastName
        $firstName = $nameParts.FirstName
        
        try {
            $userDN = Create-ADUser -SamAccountName $samAccountName -FullName $fullName -LastName $lastName -FirstName $firstName -Password $Password -OU $OU
            
            Start-Sleep -Seconds 2
            
            if ($Groups.Count -gt 0) {
                $lblStatus.Text = "正在添加用户到组 ($($i+1)/$($UserNames.Count)): $fullName"
                $form.Refresh()
                Add-UserToGroups -UserDN $userDN -GroupNames $Groups
            }
            
            $successCount++
            $createdUsers += "$fullName -> $samAccountName"
        }
        catch {
            $errorMsg = $_.Exception.Message
            $failedUsers += "$fullName ($errorMsg)"
        }
        
        $progressBar.Value = $i + 1
    }
    
    $progressBar.Visible = $false
    $progressBar.Value = 0
    
    return @{
        SuccessCount = $successCount
        FailedUsers = $failedUsers
        CreatedUsers = $createdUsers
    }
}

# 主创建函数
function Create-UserAccount {
    if (-not $script:IsConnected) {
        [System.Windows.Forms.MessageBox]::Show("请先连接域控系统", "提示", "OK", "Warning")
        return
    }
    
    # CSV模式
    if ($script:IsCSVMode -and $script:CSVData -ne $null) {
        $lblStatus.Text = "正在从CSV批量创建用户..."
        $lblStatus.ForeColor = "Orange"
        $form.Refresh()
        
        $result = Create-UsersFromCSV -CSVData $script:CSVData
        
        $resultMessage = "CSV批量创建完成！`n`n成功创建: $($result.SuccessCount) 个账号`n失败: $($result.FailedUsers.Count) 个`n`n"
        
        if ($result.CreatedUsers.Count -gt 0) {
            $resultMessage += "成功创建的账号：`n"
            $resultMessage += ($result.CreatedUsers -join "`n")
        }
        
        if ($result.FailedUsers.Count -gt 0) {
            $resultMessage += "`n`n失败的账号：`n"
            $resultMessage += ($result.FailedUsers -join "`n")
        }
        
        $lblStatus.Text = "CSV批量创建完成！成功: $($result.SuccessCount), 失败: $($result.FailedUsers.Count)"
        $lblStatus.ForeColor = if ($result.FailedUsers.Count -eq 0) { "Green" } else { "Orange" }
        
        [System.Windows.Forms.MessageBox]::Show($resultMessage, "CSV批量创建结果", "OK", "Information")
        
        # 不清空CSV，保留以便重新创建
        return
    }
    
    # 手动模式
    $fullNameInput = $txtFullName.Text.Trim()
    $initPassword = $txtInitPassword.Text
    $ouName = $cmbOU.SelectedItem
    
    if ([string]::IsNullOrEmpty($fullNameInput)) {
        [System.Windows.Forms.MessageBox]::Show("请填写用户名字", "提示", "OK", "Warning")
        return
    }
    
    if ([string]::IsNullOrEmpty($initPassword)) {
        [System.Windows.Forms.MessageBox]::Show("请设置初始密码", "提示", "OK", "Warning")
        return
    }
    
    if ($initPassword.Length -lt 7) {
        if ([System.Windows.Forms.MessageBox]::Show("密码长度少于7个字符，可能不符合域密码策略。是否继续？", "警告", "YesNo", "Warning") -eq "No") {
            return
        }
    }
    
    $ouDN = ""
    if (![string]::IsNullOrEmpty($ouName) -and $ouName -ne "") {
        $ouDN = $script:OUMap[$ouName]
        if ([string]::IsNullOrEmpty($ouDN)) {
            [System.Windows.Forms.MessageBox]::Show("请重新选择组织架构", "错误", "OK", "Warning")
            return
        }
    }
    
    $selectedGroups = @()
    foreach ($item in $chklstGroups.CheckedItems) {
        $selectedGroups += $item.ToString()
    }
    
    if ($fullNameInput.Contains("，")) {
        $userNames = $fullNameInput -split '，' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
        
        if ($userNames.Count -eq 0) {
            [System.Windows.Forms.MessageBox]::Show("请填写有效的用户名字", "提示", "OK", "Warning")
            return
        }
        
        $lblStatus.Text = "正在批量创建用户..."
        $lblStatus.ForeColor = "Orange"
        $form.Refresh()
        
        $result = Create-BatchUserAccounts -UserNames $userNames -Password $initPassword -OU $ouDN -Groups $selectedGroups
        
        $resultMessage = "批量创建完成！`n`n成功创建: $($result.SuccessCount) 个账号`n失败: $($result.FailedUsers.Count) 个`n`n"
        
        if ($result.CreatedUsers.Count -gt 0) {
            $resultMessage += "成功创建的账号：`n"
            $resultMessage += ($result.CreatedUsers -join "`n")
        }
        
        if ($result.FailedUsers.Count -gt 0) {
            $resultMessage += "`n`n失败的账号：`n"
            $resultMessage += ($result.FailedUsers -join "`n")
        }
        
        $lblStatus.Text = "批量创建完成！成功: $($result.SuccessCount), 失败: $($result.FailedUsers.Count)"
        $lblStatus.ForeColor = if ($result.FailedUsers.Count -eq 0) { "Green" } else { "Orange" }
        
        [System.Windows.Forms.MessageBox]::Show($resultMessage, "批量创建结果", "OK", "Information")
        
        $txtFullName.Clear()
        $txtSamAccountName.Clear()
        $lblPinyinStatus.Text = ""
    }
    else {
        $fullName = $fullNameInput
        
        $samAccountName = Get-FullSamAccountName -chineseName $fullName
        
        if (Test-ADUserExists -SamAccountName $samAccountName) {
            [System.Windows.Forms.MessageBox]::Show("用户名 '$samAccountName' 已存在，请修改账号前缀或使用其他姓名", "提示", "OK", "Warning")
            return
        }
        
        $nameParts = Split-ChineseName -fullName $fullName
        $lastName = $nameParts.LastName
        $firstName = $nameParts.FirstName
        
        $lblStatus.Text = "正在创建用户: $fullName ..."
        $lblStatus.ForeColor = "Orange"
        $form.Refresh()
        
        $result = Create-SingleUserAccount -FullName $fullName -SamAccountName $samAccountName -LastName $lastName -FirstName $firstName -Password $initPassword -OU $ouDN -Groups $selectedGroups
        
        if ($result.Success) {
            $lblStatus.Text = "用户创建成功！用户名: $samAccountName"
            $lblStatus.ForeColor = "Green"
            [System.Windows.Forms.MessageBox]::Show($result.Message, "成功", "OK", "Information")
            
            $txtFullName.Clear()
            $txtSamAccountName.Clear()
            $lblPinyinStatus.Text = ""
        }
        else {
            $lblStatus.Text = $result.Message
            $lblStatus.ForeColor = "Red"
            [System.Windows.Forms.MessageBox]::Show($result.Message, "错误", "OK", "Error")
        }
    }
}

# 绑定事件
$btnConnect.Add_Click({ Connect-DomainController })
$btnCreate.Add_Click({ Create-UserAccount })

$form.Add_Shown({ $form.Activate() })
[void]$form.ShowDialog()