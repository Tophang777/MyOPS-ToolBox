# AD域管理工具 - 完整版（添加重复检测功能）

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.DirectoryServices

# 全局变量
$global:ADConnected = $false
$global:CurrentDomain = ""
$global:ADEntry = $null
$global:ValidCredentials = $false
$global:DomainController = $null
$global:BaseDN = $null
$global:AllContainers = @()

# ==================== 创建主窗体 ====================
$form = New-Object System.Windows.Forms.Form
$form.Text = "Active Directory 域管理工具 - ADS接口"
$form.Size = New-Object System.Drawing.Size(1080, 900)
$form.StartPosition = "CenterScreen"
$form.Font = New-Object System.Drawing.Font("微软雅黑", 9)
$form.MinimumSize = New-Object System.Drawing.Size(900, 600)

# ==================== 主面板（带自动滚动） ====================
$mainPanel = New-Object System.Windows.Forms.Panel
$mainPanel.Dock = [System.Windows.Forms.DockStyle]::Fill
$mainPanel.AutoScroll = $true
$mainPanel.AutoScrollMargin = New-Object System.Drawing.Size(0, 10)

# ==================== 内容容器（用于缩放） ====================
$contentContainer = New-Object System.Windows.Forms.Panel
$contentContainer.Location = New-Object System.Drawing.Point(0, 0)
$contentContainer.Size = New-Object System.Drawing.Size(1060, 1800)
$contentContainer.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left

# ==================== 连接配置区域 ====================
$groupBoxConnect = New-Object System.Windows.Forms.GroupBox
$groupBoxConnect.Text = "AD域连接配置"
$groupBoxConnect.Location = New-Object System.Drawing.Point(12, 12)
$groupBoxConnect.Size = New-Object System.Drawing.Size(1030, 140)
$groupBoxConnect.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupBoxConnect.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblDomain = New-Object System.Windows.Forms.Label
$lblDomain.Text = "域名/IP："
$lblDomain.Location = New-Object System.Drawing.Point(20, 30)
$lblDomain.Size = New-Object System.Drawing.Size(60, 25)

$txtDomain = New-Object System.Windows.Forms.TextBox
$txtDomain.Location = New-Object System.Drawing.Point(80, 28)
$txtDomain.Size = New-Object System.Drawing.Size(160, 25)


$lblNetBios = New-Object System.Windows.Forms.Label
$lblNetBios.Text = "NetBIOS："
$lblNetBios.Location = New-Object System.Drawing.Point(270, 30)
$lblNetBios.Size = New-Object System.Drawing.Size(70, 25)

$txtNetBios = New-Object System.Windows.Forms.TextBox
$txtNetBios.Location = New-Object System.Drawing.Point(340, 28)
$txtNetBios.Size = New-Object System.Drawing.Size(150, 25)


$lblUsername = New-Object System.Windows.Forms.Label
$lblUsername.Text = "域账号："
$lblUsername.Location = New-Object System.Drawing.Point(20, 65)
$lblUsername.Size = New-Object System.Drawing.Size(60, 25)

$txtUsername = New-Object System.Windows.Forms.TextBox
$txtUsername.Location = New-Object System.Drawing.Point(80, 63)
$txtUsername.Size = New-Object System.Drawing.Size(160, 25)

$lblPassword = New-Object System.Windows.Forms.Label
$lblPassword.Text = "密码："
$lblPassword.Location = New-Object System.Drawing.Point(270,65)
$lblPassword.Size = New-Object System.Drawing.Size(70, 25)

$txtPassword = New-Object System.Windows.Forms.TextBox
$txtPassword.Location = New-Object System.Drawing.Point(340,63)
$txtPassword.Size = New-Object System.Drawing.Size(150, 25)
$txtPassword.PasswordChar = '*'

$btnConnect = New-Object System.Windows.Forms.Button
$btnConnect.Text = "连接域控"
$btnConnect.Location = New-Object System.Drawing.Point(20, 95)
$btnConnect.Size = New-Object System.Drawing.Size(100, 30)
$btnConnect.BackColor = [System.Drawing.Color]::FromArgb(92, 184, 92)
$btnConnect.ForeColor = [System.Drawing.Color]::White

$btnTest = New-Object System.Windows.Forms.Button
$btnTest.Text = "测试连接"
$btnTest.Location = New-Object System.Drawing.Point(130, 95)
$btnTest.Size = New-Object System.Drawing.Size(100, 30)

$btnLogout = New-Object System.Windows.Forms.Button
$btnLogout.Text = "退出登录"
$btnLogout.Location = New-Object System.Drawing.Point(240, 95)
$btnLogout.Size = New-Object System.Drawing.Size(100, 30)
$btnLogout.BackColor = [System.Drawing.Color]::FromArgb(220, 53, 69)
$btnLogout.ForeColor = [System.Drawing.Color]::White
$btnLogout.Enabled = $false

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "● 未连接"
$lblStatus.Location = New-Object System.Drawing.Point(360, 100)
$lblStatus.Size = New-Object System.Drawing.Size(120, 25)
$lblStatus.ForeColor = [System.Drawing.Color]::Red

$lblHint = New-Object System.Windows.Forms.Label
$lblHint.Text = "提示：域账号只需输入用户名，无需加域名前缀"
$lblHint.Location = New-Object System.Drawing.Point(500, 100)
$lblHint.Size = New-Object System.Drawing.Size(350, 25)
$lblHint.ForeColor = [System.Drawing.Color]::Gray

$groupBoxConnect.Controls.AddRange(@($lblDomain, $txtDomain, $lblNetBios, $txtNetBios,
    $lblUsername, $txtUsername, $lblPassword, $txtPassword,
    $btnConnect, $btnTest, $btnLogout, $lblStatus, $lblHint))

# ==================== TabControl ====================
$tabControl = New-Object System.Windows.Forms.TabControl
$tabControl.Location = New-Object System.Drawing.Point(12, 160)
$tabControl.Size = New-Object System.Drawing.Size(1030, 1600)
$tabControl.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$tabControl.Font = New-Object System.Drawing.Font("微软雅黑", 9)

$tabCreateUser = New-Object System.Windows.Forms.TabPage
$tabCreateUser.Text = "创建用户"
$tabCreateUser.BackColor = [System.Drawing.Color]::White
$tabCreateUser.AutoScroll = $true

$tabManageUser = New-Object System.Windows.Forms.TabPage
$tabManageUser.Text = "用户管理"
$tabManageUser.BackColor = [System.Drawing.Color]::White
$tabManageUser.AutoScroll = $true

$tabGroups = New-Object System.Windows.Forms.TabPage
$tabGroups.Text = "组管理"
$tabGroups.BackColor = [System.Drawing.Color]::White
$tabGroups.AutoScroll = $true

$tabOrg = New-Object System.Windows.Forms.TabPage
$tabOrg.Text = "组织架构"
$tabOrg.BackColor = [System.Drawing.Color]::White
$tabOrg.AutoScroll = $true

# ==================== 创建用户界面 ====================
$panelCreateUser = New-Object System.Windows.Forms.Panel
$panelCreateUser.Dock = [System.Windows.Forms.DockStyle]::Fill
$panelCreateUser.AutoScroll = $true

$groupUserInfo = New-Object System.Windows.Forms.GroupBox
$groupUserInfo.Text = "用户信息"
$groupUserInfo.Location = New-Object System.Drawing.Point(10, 10)
$groupUserInfo.Size = New-Object System.Drawing.Size(990, 230)
$groupUserInfo.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupUserInfo.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblLastName = New-Object System.Windows.Forms.Label
$lblLastName.Text = "姓："
$lblLastName.Location = New-Object System.Drawing.Point(20, 35)
$lblLastName.Size = New-Object System.Drawing.Size(80, 25)

$txtLastName = New-Object System.Windows.Forms.TextBox
$txtLastName.Location = New-Object System.Drawing.Point(100, 33)
$txtLastName.Size = New-Object System.Drawing.Size(200, 25)

$lblFirstName = New-Object System.Windows.Forms.Label
$lblFirstName.Text = "名："
$lblFirstName.Location = New-Object System.Drawing.Point(310, 35)
$lblFirstName.Size = New-Object System.Drawing.Size(80, 25)

$txtFirstName = New-Object System.Windows.Forms.TextBox
$txtFirstName.Location = New-Object System.Drawing.Point(390, 33)
$txtFirstName.Size = New-Object System.Drawing.Size(200, 25)

$lblDisplayName = New-Object System.Windows.Forms.Label
$lblDisplayName.Text = "显示名称："
$lblDisplayName.Location = New-Object System.Drawing.Point(20, 75)
$lblDisplayName.Size = New-Object System.Drawing.Size(80, 25)

$txtDisplayName = New-Object System.Windows.Forms.TextBox
$txtDisplayName.Location = New-Object System.Drawing.Point(100, 73)
$txtDisplayName.Size = New-Object System.Drawing.Size(200, 25)
$txtDisplayName.ReadOnly = $true
$txtDisplayName.BackColor = [System.Drawing.Color]::FromArgb(240, 240, 240)

$lblLoginName = New-Object System.Windows.Forms.Label
$lblLoginName.Text = "登录名："
$lblLoginName.Location = New-Object System.Drawing.Point(20, 110)
$lblLoginName.Size = New-Object System.Drawing.Size(80, 25)

$txtLoginName = New-Object System.Windows.Forms.TextBox
$txtLoginName.Location = New-Object System.Drawing.Point(100, 108)
$txtLoginName.Size = New-Object System.Drawing.Size(200, 25)

$btnCheckLogin = New-Object System.Windows.Forms.Button
$btnCheckLogin.Text = "检测重复"
$btnCheckLogin.Location = New-Object System.Drawing.Point(310, 108)
$btnCheckLogin.Size = New-Object System.Drawing.Size(80, 25)

$lblLoginStatus = New-Object System.Windows.Forms.Label
$lblLoginStatus.Text = ""
$lblLoginStatus.Location = New-Object System.Drawing.Point(400, 113)
$lblLoginStatus.Size = New-Object System.Drawing.Size(200, 25)

$lblLoginFormat = New-Object System.Windows.Forms.Label
$lblLoginFormat.Text = "示例：zhangsan"
$lblLoginFormat.Location = New-Object System.Drawing.Point(100, 135)
$lblLoginFormat.Size = New-Object System.Drawing.Size(300, 20)
$lblLoginFormat.ForeColor = [System.Drawing.Color]::Gray

$lblOrgUnit = New-Object System.Windows.Forms.Label
$lblOrgUnit.Text = "组织架构："
$lblOrgUnit.Location = New-Object System.Drawing.Point(20, 165)
$lblOrgUnit.Size = New-Object System.Drawing.Size(80, 25)

$cmbOrgUnit = New-Object System.Windows.Forms.ComboBox
$cmbOrgUnit.Location = New-Object System.Drawing.Point(100, 163)
$cmbOrgUnit.Size = New-Object System.Drawing.Size(350, 25)
$cmbOrgUnit.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList

$lblInitPwd = New-Object System.Windows.Forms.Label
$lblInitPwd.Text = "初始密码："
$lblInitPwd.Location = New-Object System.Drawing.Point(470, 165)
$lblInitPwd.Size = New-Object System.Drawing.Size(70, 25)

$txtInitPwd = New-Object System.Windows.Forms.TextBox
$txtInitPwd.Location = New-Object System.Drawing.Point(540, 163)
$txtInitPwd.Size = New-Object System.Drawing.Size(150, 25)
$txtInitPwd.Text = "P@ssw0rd123"

$btnGeneratePwd = New-Object System.Windows.Forms.Button
$btnGeneratePwd.Text = "随机生成"
$btnGeneratePwd.Location = New-Object System.Drawing.Point(700, 163)
$btnGeneratePwd.Size = New-Object System.Drawing.Size(80, 25)

$chkChangePwd = New-Object System.Windows.Forms.CheckBox
$chkChangePwd.Text = "用户下次登录必须更改密码"
$chkChangePwd.Location = New-Object System.Drawing.Point(100, 200)
$chkChangePwd.Size = New-Object System.Drawing.Size(200, 25)
$chkChangePwd.Checked = $true

$chkPasswordNeverExpires = New-Object System.Windows.Forms.CheckBox
$chkPasswordNeverExpires.Text = "密码永不过期"
$chkPasswordNeverExpires.Location = New-Object System.Drawing.Point(310, 200)
$chkPasswordNeverExpires.Size = New-Object System.Drawing.Size(120, 25)
$chkPasswordNeverExpires.Checked = $false

$groupUserInfo.Controls.AddRange(@($lblLastName, $txtLastName, $lblFirstName, $txtFirstName,
    $lblDisplayName, $txtDisplayName, 
    $lblLoginName, $txtLoginName, $btnCheckLogin, $lblLoginStatus, $lblLoginFormat,
    $lblOrgUnit, $cmbOrgUnit, $lblInitPwd, $txtInitPwd, $btnGeneratePwd, 
    $chkChangePwd, $chkPasswordNeverExpires))

$groupGroups = New-Object System.Windows.Forms.GroupBox
$groupGroups.Text = "权限组（可多选）"
$groupGroups.Location = New-Object System.Drawing.Point(10, 250)
$groupGroups.Size = New-Object System.Drawing.Size(990, 100)
$groupGroups.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupGroups.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$checkedListGroups = New-Object System.Windows.Forms.CheckedListBox
$checkedListGroups.Location = New-Object System.Drawing.Point(10, 20)
$checkedListGroups.Size = New-Object System.Drawing.Size(960, 70)
$checkedListGroups.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$checkedListGroups.CheckOnClick = $true

$groupGroups.Controls.Add($checkedListGroups)

$btnCreateUser = New-Object System.Windows.Forms.Button
$btnCreateUser.Text = "创建用户"
$btnCreateUser.Location = New-Object System.Drawing.Point(10, 365)
$btnCreateUser.Size = New-Object System.Drawing.Size(120, 40)
$btnCreateUser.BackColor = [System.Drawing.Color]::FromArgb(40, 167, 69)
$btnCreateUser.ForeColor = [System.Drawing.Color]::White
$btnCreateUser.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)
$btnCreateUser.Enabled = $false

# ==================== CSV批量创建区域 ====================
$groupBatchCreate = New-Object System.Windows.Forms.GroupBox
$groupBatchCreate.Text = "CSV批量创建用户"
$groupBatchCreate.Location = New-Object System.Drawing.Point(10, 415)
$groupBatchCreate.Size = New-Object System.Drawing.Size(990, 120)
$groupBatchCreate.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupBatchCreate.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblCsvHint = New-Object System.Windows.Forms.Label
$lblCsvHint.Text = "CSV格式：显示名称,姓,名,登录名,初始密码,OU路径,所属组(多个组用分号分隔)"
$lblCsvHint.Location = New-Object System.Drawing.Point(20, 25)
$lblCsvHint.Size = New-Object System.Drawing.Size(700, 25)
$lblCsvHint.ForeColor = [System.Drawing.Color]::Gray

$lblCsvExample = New-Object System.Windows.Forms.Label
$lblCsvExample.Text = "示例：张三,张,三,zhang.s,P@ssw0rd123,OU=IT,OU=公司（有的没有上一级公司就不需要）,DC=域名,DC=域名后缀,Domain Admins;Domain Users（权限组）"
$lblCsvExample.Location = New-Object System.Drawing.Point(20, 50)
$lblCsvExample.Size = New-Object System.Drawing.Size(800, 25)
$lblCsvExample.ForeColor = [System.Drawing.Color]::DarkBlue
$lblCsvExample.Font = New-Object System.Drawing.Font("微软雅黑", 8)

$txtCsvPath = New-Object System.Windows.Forms.TextBox
$txtCsvPath.Location = New-Object System.Drawing.Point(20, 80)
$txtCsvPath.Size = New-Object System.Drawing.Size(400, 25)
$txtCsvPath.ReadOnly = $true
$txtCsvPath.BackColor = [System.Drawing.Color]::WhiteSmoke

$btnSelectCsv = New-Object System.Windows.Forms.Button
$btnSelectCsv.Text = "选择CSV文件"
$btnSelectCsv.Location = New-Object System.Drawing.Point(430, 80)
$btnSelectCsv.Size = New-Object System.Drawing.Size(100, 25)
$btnSelectCsv.BackColor = [System.Drawing.Color]::FromArgb(23, 162, 184)
$btnSelectCsv.ForeColor = [System.Drawing.Color]::White
$btnSelectCsv.Enabled = $false

$btnBatchImport = New-Object System.Windows.Forms.Button
$btnBatchImport.Text = "导入并创建用户"
$btnBatchImport.Location = New-Object System.Drawing.Point(540, 80)
$btnBatchImport.Size = New-Object System.Drawing.Size(120, 25)
$btnBatchImport.BackColor = [System.Drawing.Color]::FromArgb(40, 167, 69)
$btnBatchImport.ForeColor = [System.Drawing.Color]::White
$btnBatchImport.Enabled = $false

$btnDownloadTemplate = New-Object System.Windows.Forms.Button
$btnDownloadTemplate.Text = "下载模板"
$btnDownloadTemplate.Location = New-Object System.Drawing.Point(670, 80)
$btnDownloadTemplate.Size = New-Object System.Drawing.Size(100, 25)
$btnDownloadTemplate.BackColor = [System.Drawing.Color]::FromArgb(108, 117, 125)
$btnDownloadTemplate.ForeColor = [System.Drawing.Color]::White
$btnDownloadTemplate.Enabled = $true

$groupBatchCreate.Controls.AddRange(@($lblCsvHint, $lblCsvExample, $txtCsvPath, $btnSelectCsv, $btnBatchImport, $btnDownloadTemplate))

$lblCreateLog = New-Object System.Windows.Forms.Label
$lblCreateLog.Text = "操作日志"
$lblCreateLog.Location = New-Object System.Drawing.Point(15, 545)
$lblCreateLog.Size = New-Object System.Drawing.Size(100, 25)

$txtCreateLog = New-Object System.Windows.Forms.TextBox
$txtCreateLog.Location = New-Object System.Drawing.Point(15, 575)
$txtCreateLog.Size = New-Object System.Drawing.Size(985, 220)
$txtCreateLog.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$txtCreateLog.Multiline = $true
$txtCreateLog.ScrollBars = "Vertical"
$txtCreateLog.ReadOnly = $true
$txtCreateLog.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$txtCreateLog.ForeColor = [System.Drawing.Color]::FromArgb(0, 255, 0)
$txtCreateLog.Font = New-Object System.Drawing.Font("Consolas", 9)

$panelCreateUser.Controls.AddRange(@($groupUserInfo, $groupGroups, $btnCreateUser, $groupBatchCreate, $lblCreateLog, $txtCreateLog))
$tabCreateUser.Controls.Add($panelCreateUser)

# ==================== 用户管理界面 ====================
$panelManageUser = New-Object System.Windows.Forms.Panel
$panelManageUser.Dock = [System.Windows.Forms.DockStyle]::Fill
$panelManageUser.AutoScroll = $true

$groupUserList = New-Object System.Windows.Forms.GroupBox
$groupUserList.Text = "用户列表"
$groupUserList.Location = New-Object System.Drawing.Point(10, 10)
$groupUserList.Size = New-Object System.Drawing.Size(990, 300)
$groupUserList.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupUserList.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblSearch = New-Object System.Windows.Forms.Label
$lblSearch.Text = "搜索："
$lblSearch.Location = New-Object System.Drawing.Point(20, 30)
$lblSearch.Size = New-Object System.Drawing.Size(50, 25)

$txtSearch = New-Object System.Windows.Forms.TextBox
$txtSearch.Location = New-Object System.Drawing.Point(70, 28)
$txtSearch.Size = New-Object System.Drawing.Size(200, 25)

$btnSearch = New-Object System.Windows.Forms.Button
$btnSearch.Text = "搜索"
$btnSearch.Location = New-Object System.Drawing.Point(280, 28)
$btnSearch.Size = New-Object System.Drawing.Size(80, 25)
$btnSearch.Enabled = $false

$btnRefreshUsers = New-Object System.Windows.Forms.Button
$btnRefreshUsers.Text = "刷新列表"
$btnRefreshUsers.Location = New-Object System.Drawing.Point(370, 28)
$btnRefreshUsers.Size = New-Object System.Drawing.Size(80, 25)
$btnRefreshUsers.Enabled = $false

$lblUserCount = New-Object System.Windows.Forms.Label
$lblUserCount.Text = "共 0 个用户"
$lblUserCount.Location = New-Object System.Drawing.Point(460, 33)
$lblUserCount.Size = New-Object System.Drawing.Size(150, 25)

$listUsers = New-Object System.Windows.Forms.ListView
$listUsers.Location = New-Object System.Drawing.Point(20, 65)
$listUsers.Size = New-Object System.Drawing.Size(950, 220)
$listUsers.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$listUsers.View = [System.Windows.Forms.View]::Details
$listUsers.FullRowSelect = $true
$listUsers.MultiSelect = $false

$colName = New-Object System.Windows.Forms.ColumnHeader
$colName.Text = "显示名称"
$colName.Width = 200

$colLogin = New-Object System.Windows.Forms.ColumnHeader
$colLogin.Text = "登录名"
$colLogin.Width = 200

$colStatus = New-Object System.Windows.Forms.ColumnHeader
$colStatus.Text = "状态"
$colStatus.Width = 100

$colOU = New-Object System.Windows.Forms.ColumnHeader
$colOU.Text = "OU路径"
$colOU.Width = 400

$listUsers.Columns.AddRange(@($colName, $colLogin, $colStatus, $colOU))

$groupUserList.Controls.AddRange(@($lblSearch, $txtSearch, $btnSearch, $btnRefreshUsers, $lblUserCount, $listUsers))

$groupUserActions = New-Object System.Windows.Forms.GroupBox
$groupUserActions.Text = "用户操作"
$groupUserActions.Location = New-Object System.Drawing.Point(10, 320)
$groupUserActions.Size = New-Object System.Drawing.Size(990, 100)
$groupUserActions.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupUserActions.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblSelectedUser = New-Object System.Windows.Forms.Label
$lblSelectedUser.Text = "当前选中：无"
$lblSelectedUser.Location = New-Object System.Drawing.Point(20, 30)
$lblSelectedUser.Size = New-Object System.Drawing.Size(300, 25)

$btnDisableUser = New-Object System.Windows.Forms.Button
$btnDisableUser.Text = "禁用用户"
$btnDisableUser.Location = New-Object System.Drawing.Point(20, 60)
$btnDisableUser.Size = New-Object System.Drawing.Size(100, 30)
$btnDisableUser.BackColor = [System.Drawing.Color]::FromArgb(255, 193, 7)
$btnDisableUser.ForeColor = [System.Drawing.Color]::Black
$btnDisableUser.Enabled = $false

$btnEnableUser = New-Object System.Windows.Forms.Button
$btnEnableUser.Text = "启用用户"
$btnEnableUser.Location = New-Object System.Drawing.Point(130, 60)
$btnEnableUser.Size = New-Object System.Drawing.Size(100, 30)
$btnEnableUser.BackColor = [System.Drawing.Color]::FromArgb(40, 167, 69)
$btnEnableUser.ForeColor = [System.Drawing.Color]::White
$btnEnableUser.Enabled = $false

$btnDeleteUser = New-Object System.Windows.Forms.Button
$btnDeleteUser.Text = "删除用户"
$btnDeleteUser.Location = New-Object System.Drawing.Point(240, 60)
$btnDeleteUser.Size = New-Object System.Drawing.Size(100, 30)
$btnDeleteUser.BackColor = [System.Drawing.Color]::FromArgb(220, 53, 69)
$btnDeleteUser.ForeColor = [System.Drawing.Color]::White
$btnDeleteUser.Enabled = $false

$btnResetPassword = New-Object System.Windows.Forms.Button
$btnResetPassword.Text = "重置密码"
$btnResetPassword.Location = New-Object System.Drawing.Point(350, 60)
$btnResetPassword.Size = New-Object System.Drawing.Size(100, 30)
$btnResetPassword.BackColor = [System.Drawing.Color]::FromArgb(23, 162, 184)
$btnResetPassword.ForeColor = [System.Drawing.Color]::White
$btnResetPassword.Enabled = $false

$lblActionStatus = New-Object System.Windows.Forms.Label
$lblActionStatus.Text = ""
$lblActionStatus.Location = New-Object System.Drawing.Point(460, 65)
$lblActionStatus.Size = New-Object System.Drawing.Size(400, 25)

$groupUserActions.Controls.AddRange(@($lblSelectedUser, $btnDisableUser, $btnEnableUser, $btnDeleteUser, $btnResetPassword, $lblActionStatus))

$lblManageLog = New-Object System.Windows.Forms.Label
$lblManageLog.Text = "操作日志"
$lblManageLog.Location = New-Object System.Drawing.Point(15, 435)
$lblManageLog.Size = New-Object System.Drawing.Size(100, 25)

$txtManageLog = New-Object System.Windows.Forms.TextBox
$txtManageLog.Location = New-Object System.Drawing.Point(15, 465)
$txtManageLog.Size = New-Object System.Drawing.Size(985, 250)
$txtManageLog.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$txtManageLog.Multiline = $true
$txtManageLog.ScrollBars = "Vertical"
$txtManageLog.ReadOnly = $true
$txtManageLog.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$txtManageLog.ForeColor = [System.Drawing.Color]::FromArgb(0, 255, 0)
$txtManageLog.Font = New-Object System.Drawing.Font("Consolas", 9)

$panelManageUser.Controls.AddRange(@($groupUserList, $groupUserActions, $lblManageLog, $txtManageLog))
$tabManageUser.Controls.Add($panelManageUser)

# ==================== 组管理界面 ====================
$panelGroups = New-Object System.Windows.Forms.Panel
$panelGroups.Dock = [System.Windows.Forms.DockStyle]::Fill
$panelGroups.AutoScroll = $true

# 创建组区域
$groupCreateGroup = New-Object System.Windows.Forms.GroupBox
$groupCreateGroup.Text = "创建新组"
$groupCreateGroup.Location = New-Object System.Drawing.Point(10, 10)
$groupCreateGroup.Size = New-Object System.Drawing.Size(990, 150)
$groupCreateGroup.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupCreateGroup.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblGroupName = New-Object System.Windows.Forms.Label
$lblGroupName.Text = "组名称："
$lblGroupName.Location = New-Object System.Drawing.Point(20, 35)
$lblGroupName.Size = New-Object System.Drawing.Size(70, 25)

$txtGroupName = New-Object System.Windows.Forms.TextBox
$txtGroupName.Location = New-Object System.Drawing.Point(90, 33)
$txtGroupName.Size = New-Object System.Drawing.Size(200, 25)

$lblGroupScope = New-Object System.Windows.Forms.Label
$lblGroupScope.Text = "组作用域："
$lblGroupScope.Location = New-Object System.Drawing.Point(310, 35)
$lblGroupScope.Size = New-Object System.Drawing.Size(70, 25)

$cmbGroupScope = New-Object System.Windows.Forms.ComboBox
$cmbGroupScope.Location = New-Object System.Drawing.Point(380, 33)
$cmbGroupScope.Size = New-Object System.Drawing.Size(120, 25)
$cmbGroupScope.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbGroupScope.Items.AddRange(@("DomainLocal", "Global", "Universal"))
$cmbGroupScope.SelectedIndex = 1

$lblGroupType = New-Object System.Windows.Forms.Label
$lblGroupType.Text = "组类型："
$lblGroupType.Location = New-Object System.Drawing.Point(520, 35)
$lblGroupType.Size = New-Object System.Drawing.Size(60, 25)

$cmbGroupType = New-Object System.Windows.Forms.ComboBox
$cmbGroupType.Location = New-Object System.Drawing.Point(580, 33)
$cmbGroupType.Size = New-Object System.Drawing.Size(100, 25)
$cmbGroupType.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbGroupType.Items.AddRange(@("Security", "Distribution"))
$cmbGroupType.SelectedIndex = 0

$lblGroupContainer = New-Object System.Windows.Forms.Label
$lblGroupContainer.Text = "创建位置："
$lblGroupContainer.Location = New-Object System.Drawing.Point(20, 75)
$lblGroupContainer.Size = New-Object System.Drawing.Size(70, 25)

$cmbGroupContainer = New-Object System.Windows.Forms.ComboBox
$cmbGroupContainer.Location = New-Object System.Drawing.Point(90, 73)
$cmbGroupContainer.Size = New-Object System.Drawing.Size(300, 25)
$cmbGroupContainer.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbGroupContainer.Items.Clear()
$cmbGroupContainer.Items.Add("-- 根目录 (默认) --")
$cmbGroupContainer.Enabled = $false

$btnRefreshContainers = New-Object System.Windows.Forms.Button
$btnRefreshContainers.Text = "刷新容器"
$btnRefreshContainers.Location = New-Object System.Drawing.Point(400, 73)
$btnRefreshContainers.Size = New-Object System.Drawing.Size(80, 25)
$btnRefreshContainers.Enabled = $false

$lblGroupDesc = New-Object System.Windows.Forms.Label
$lblGroupDesc.Text = "描述："
$lblGroupDesc.Location = New-Object System.Drawing.Point(20, 110)
$lblGroupDesc.Size = New-Object System.Drawing.Size(70, 25)

$txtGroupDesc = New-Object System.Windows.Forms.TextBox
$txtGroupDesc.Location = New-Object System.Drawing.Point(90, 108)
$txtGroupDesc.Size = New-Object System.Drawing.Size(400, 25)

$btnCreateGroup = New-Object System.Windows.Forms.Button
$btnCreateGroup.Text = "创建组"
$btnCreateGroup.Location = New-Object System.Drawing.Point(520, 108)
$btnCreateGroup.Size = New-Object System.Drawing.Size(100, 30)
$btnCreateGroup.BackColor = [System.Drawing.Color]::FromArgb(40, 167, 69)
$btnCreateGroup.ForeColor = [System.Drawing.Color]::White
$btnCreateGroup.Enabled = $false

$groupCreateGroup.Controls.AddRange(@($lblGroupName, $txtGroupName, 
    $lblGroupScope, $cmbGroupScope, $lblGroupType, $cmbGroupType,
    $lblGroupContainer, $cmbGroupContainer, $btnRefreshContainers,
    $lblGroupDesc, $txtGroupDesc, $btnCreateGroup))

# 将用户添加到组区域
$groupAddToGroup = New-Object System.Windows.Forms.GroupBox
$groupAddToGroup.Text = "将用户添加到组（可多选用户和组）"
$groupAddToGroup.Location = New-Object System.Drawing.Point(10, 170)
$groupAddToGroup.Size = New-Object System.Drawing.Size(990, 300)
$groupAddToGroup.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupAddToGroup.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblSelectOU = New-Object System.Windows.Forms.Label
$lblSelectOU.Text = "选择部门(OU)："
$lblSelectOU.Location = New-Object System.Drawing.Point(20, 30)
$lblSelectOU.Size = New-Object System.Drawing.Size(100, 25)

$cmbSelectOU = New-Object System.Windows.Forms.ComboBox
$cmbSelectOU.Location = New-Object System.Drawing.Point(120, 28)
$cmbSelectOU.Size = New-Object System.Drawing.Size(250, 25)
$cmbSelectOU.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbSelectOU.Enabled = $false

$btnLoadUsersByOU = New-Object System.Windows.Forms.Button
$btnLoadUsersByOU.Text = "加载用户"
$btnLoadUsersByOU.Location = New-Object System.Drawing.Point(380, 28)
$btnLoadUsersByOU.Size = New-Object System.Drawing.Size(80, 25)
$btnLoadUsersByOU.BackColor = [System.Drawing.Color]::FromArgb(23, 162, 184)
$btnLoadUsersByOU.ForeColor = [System.Drawing.Color]::White
$btnLoadUsersByOU.Enabled = $false

$lblUserSearchAdd = New-Object System.Windows.Forms.Label
$lblUserSearchAdd.Text = "搜索用户："
$lblUserSearchAdd.Location = New-Object System.Drawing.Point(480, 30)
$lblUserSearchAdd.Size = New-Object System.Drawing.Size(70, 25)

$txtUserSearchAdd = New-Object System.Windows.Forms.TextBox
$txtUserSearchAdd.Location = New-Object System.Drawing.Point(550, 28)
$txtUserSearchAdd.Size = New-Object System.Drawing.Size(150, 25)

$btnUserSearchAdd = New-Object System.Windows.Forms.Button
$btnUserSearchAdd.Text = "搜索"
$btnUserSearchAdd.Location = New-Object System.Drawing.Point(710, 28)
$btnUserSearchAdd.Size = New-Object System.Drawing.Size(60, 25)
$btnUserSearchAdd.Enabled = $false

$btnRefreshUsersListAdd = New-Object System.Windows.Forms.Button
$btnRefreshUsersListAdd.Text = "刷新全部"
$btnRefreshUsersListAdd.Location = New-Object System.Drawing.Point(780, 28)
$btnRefreshUsersListAdd.Size = New-Object System.Drawing.Size(80, 25)
$btnRefreshUsersListAdd.Enabled = $false

$lblUserList = New-Object System.Windows.Forms.Label
$lblUserList.Text = "用户列表（可多选）："
$lblUserList.Location = New-Object System.Drawing.Point(20, 65)
$lblUserList.Size = New-Object System.Drawing.Size(150, 25)

$checkedListUsers = New-Object System.Windows.Forms.CheckedListBox
$checkedListUsers.Location = New-Object System.Drawing.Point(20, 95)
$checkedListUsers.Size = New-Object System.Drawing.Size(450, 160)
$checkedListUsers.CheckOnClick = $true

$lblSelectGroups = New-Object System.Windows.Forms.Label
$lblSelectGroups.Text = "选择组（可多选）："
$lblSelectGroups.Location = New-Object System.Drawing.Point(500, 65)
$lblSelectGroups.Size = New-Object System.Drawing.Size(140, 25)

$lblGroupSearchAdd = New-Object System.Windows.Forms.Label
$lblGroupSearchAdd.Text = "搜索组："
$lblGroupSearchAdd.Location = New-Object System.Drawing.Point(500, 95)
$lblGroupSearchAdd.Size = New-Object System.Drawing.Size(60, 25)

$txtGroupSearchAdd = New-Object System.Windows.Forms.TextBox
$txtGroupSearchAdd.Location = New-Object System.Drawing.Point(560, 93)
$txtGroupSearchAdd.Size = New-Object System.Drawing.Size(200, 25)

$btnGroupSearchAdd = New-Object System.Windows.Forms.Button
$btnGroupSearchAdd.Text = "搜索"
$btnGroupSearchAdd.Location = New-Object System.Drawing.Point(770, 93)
$btnGroupSearchAdd.Size = New-Object System.Drawing.Size(60, 25)
$btnGroupSearchAdd.Enabled = $false

$btnRefreshGroupsListAdd = New-Object System.Windows.Forms.Button
$btnRefreshGroupsListAdd.Text = "刷新全部"
$btnRefreshGroupsListAdd.Location = New-Object System.Drawing.Point(840, 93)
$btnRefreshGroupsListAdd.Size = New-Object System.Drawing.Size(80, 25)
$btnRefreshGroupsListAdd.Enabled = $false

$lblGroupList = New-Object System.Windows.Forms.Label
$lblGroupList.Text = "组列表："
$lblGroupList.Location = New-Object System.Drawing.Point(500, 130)
$lblGroupList.Size = New-Object System.Drawing.Size(60, 25)

$checkedListGroupsAdd = New-Object System.Windows.Forms.CheckedListBox
$checkedListGroupsAdd.Location = New-Object System.Drawing.Point(500, 155)
$checkedListGroupsAdd.Size = New-Object System.Drawing.Size(470, 100)
$checkedListGroupsAdd.CheckOnClick = $true

$btnAddToGroup = New-Object System.Windows.Forms.Button
$btnAddToGroup.Text = "将选中用户添加到选中组"
$btnAddToGroup.Location = New-Object System.Drawing.Point(350, 265)
$btnAddToGroup.Size = New-Object System.Drawing.Size(300, 35)
$btnAddToGroup.BackColor = [System.Drawing.Color]::FromArgb(23, 162, 184)
$btnAddToGroup.ForeColor = [System.Drawing.Color]::White
$btnAddToGroup.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)
$btnAddToGroup.Enabled = $false

$lblAddStatus = New-Object System.Windows.Forms.Label
$lblAddStatus.Text = ""
$lblAddStatus.Location = New-Object System.Drawing.Point(20, 270)
$lblAddStatus.Size = New-Object System.Drawing.Size(300, 25)
$lblAddStatus.ForeColor = [System.Drawing.Color]::Gray

$groupAddToGroup.Controls.AddRange(@($lblSelectOU, $cmbSelectOU, $btnLoadUsersByOU,
    $lblUserSearchAdd, $txtUserSearchAdd, $btnUserSearchAdd, $btnRefreshUsersListAdd,
    $lblUserList, $checkedListUsers, $lblSelectGroups, 
    $lblGroupSearchAdd, $txtGroupSearchAdd, $btnGroupSearchAdd, $btnRefreshGroupsListAdd,
    $lblGroupList, $checkedListGroupsAdd, $btnAddToGroup, $lblAddStatus))

# 从组中移除用户区域
$groupRemoveFromGroup = New-Object System.Windows.Forms.GroupBox
$groupRemoveFromGroup.Text = "从组中移除用户（选择组后勾选要移除的用户）"
$groupRemoveFromGroup.Location = New-Object System.Drawing.Point(10, 480)
$groupRemoveFromGroup.Size = New-Object System.Drawing.Size(990, 280)
$groupRemoveFromGroup.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupRemoveFromGroup.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblSelectGroup = New-Object System.Windows.Forms.Label
$lblSelectGroup.Text = "选择组："
$lblSelectGroup.Location = New-Object System.Drawing.Point(20, 30)
$lblSelectGroup.Size = New-Object System.Drawing.Size(60, 25)

$cmbGroupsToRemove = New-Object System.Windows.Forms.ComboBox
$cmbGroupsToRemove.Location = New-Object System.Drawing.Point(80, 28)
$cmbGroupsToRemove.Size = New-Object System.Drawing.Size(300, 25)
$cmbGroupsToRemove.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbGroupsToRemove.Enabled = $false

$btnRefreshGroupsRemove = New-Object System.Windows.Forms.Button
$btnRefreshGroupsRemove.Text = "刷新组列表"
$btnRefreshGroupsRemove.Location = New-Object System.Drawing.Point(390, 28)
$btnRefreshGroupsRemove.Size = New-Object System.Drawing.Size(100, 25)
$btnRefreshGroupsRemove.Enabled = $false

$btnLoadGroupMembers = New-Object System.Windows.Forms.Button
$btnLoadGroupMembers.Text = "加载组成员"
$btnLoadGroupMembers.Location = New-Object System.Drawing.Point(500, 28)
$btnLoadGroupMembers.Size = New-Object System.Drawing.Size(100, 25)
$btnLoadGroupMembers.BackColor = [System.Drawing.Color]::FromArgb(23, 162, 184)
$btnLoadGroupMembers.ForeColor = [System.Drawing.Color]::White
$btnLoadGroupMembers.Enabled = $false

$lblGroupMembers = New-Object System.Windows.Forms.Label
$lblGroupMembers.Text = "组成员（勾选要移除的用户）："
$lblGroupMembers.Location = New-Object System.Drawing.Point(20, 65)
$lblGroupMembers.Size = New-Object System.Drawing.Size(250, 25)

$checkedListGroupMembers = New-Object System.Windows.Forms.CheckedListBox
$checkedListGroupMembers.Location = New-Object System.Drawing.Point(20, 95)
$checkedListGroupMembers.Size = New-Object System.Drawing.Size(950, 140)
$checkedListGroupMembers.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$checkedListGroupMembers.CheckOnClick = $true
$checkedListGroupMembers.Enabled = $false

$btnRemoveFromGroup = New-Object System.Windows.Forms.Button
$btnRemoveFromGroup.Text = "移除选中的组成员"
$btnRemoveFromGroup.Location = New-Object System.Drawing.Point(350, 245)
$btnRemoveFromGroup.Size = New-Object System.Drawing.Size(300, 35)
$btnRemoveFromGroup.BackColor = [System.Drawing.Color]::FromArgb(220, 53, 69)
$btnRemoveFromGroup.ForeColor = [System.Drawing.Color]::White
$btnRemoveFromGroup.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)
$btnRemoveFromGroup.Enabled = $false

$lblRemoveStatus = New-Object System.Windows.Forms.Label
$lblRemoveStatus.Text = ""
$lblRemoveStatus.Location = New-Object System.Drawing.Point(20, 250)
$lblRemoveStatus.Size = New-Object System.Drawing.Size(300, 25)
$lblRemoveStatus.ForeColor = [System.Drawing.Color]::Gray

$groupRemoveFromGroup.Controls.AddRange(@($lblSelectGroup, $cmbGroupsToRemove, $btnRefreshGroupsRemove, $btnLoadGroupMembers,
    $lblGroupMembers, $checkedListGroupMembers, $btnRemoveFromGroup, $lblRemoveStatus))

$lblGroupLog = New-Object System.Windows.Forms.Label
$lblGroupLog.Text = "操作日志"
$lblGroupLog.Location = New-Object System.Drawing.Point(15, 775)
$lblGroupLog.Size = New-Object System.Drawing.Size(100, 25)

$txtGroupLog = New-Object System.Windows.Forms.TextBox
$txtGroupLog.Location = New-Object System.Drawing.Point(15, 800)
$txtGroupLog.Size = New-Object System.Drawing.Size(985, 200)
$txtGroupLog.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$txtGroupLog.Multiline = $true
$txtGroupLog.ScrollBars = "Vertical"
$txtGroupLog.ReadOnly = $true
$txtGroupLog.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$txtGroupLog.ForeColor = [System.Drawing.Color]::FromArgb(0, 255, 0)
$txtGroupLog.Font = New-Object System.Drawing.Font("Consolas", 9)

$panelGroups.Controls.AddRange(@($groupCreateGroup, $groupAddToGroup, $groupRemoveFromGroup, $lblGroupLog, $txtGroupLog))
$tabGroups.Controls.Add($panelGroups)

# ==================== 组织架构界面 ====================
$panelOrg = New-Object System.Windows.Forms.Panel
$panelOrg.Dock = [System.Windows.Forms.DockStyle]::Fill
$panelOrg.AutoScroll = $true

$groupOUInfo = New-Object System.Windows.Forms.GroupBox
$groupOUInfo.Text = "组织单元管理"
$groupOUInfo.Location = New-Object System.Drawing.Point(10, 10)
$groupOUInfo.Size = New-Object System.Drawing.Size(990, 150)
$groupOUInfo.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$groupOUInfo.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)

$lblOUName = New-Object System.Windows.Forms.Label
$lblOUName.Text = "OU名称："
$lblOUName.Location = New-Object System.Drawing.Point(20, 35)
$lblOUName.Size = New-Object System.Drawing.Size(70, 25)

$txtOUName = New-Object System.Windows.Forms.TextBox
$txtOUName.Location = New-Object System.Drawing.Point(100, 33)
$txtOUName.Size = New-Object System.Drawing.Size(200, 25)

$lblOUPath = New-Object System.Windows.Forms.Label
$lblOUPath.Text = "父级路径："
$lblOUPath.Location = New-Object System.Drawing.Point(310, 35)
$lblOUPath.Size = New-Object System.Drawing.Size(70, 25)

$txtOUPath = New-Object System.Windows.Forms.TextBox
$txtOUPath.Location = New-Object System.Drawing.Point(380, 33)
$txtOUPath.Size = New-Object System.Drawing.Size(400, 25)
$txtOUPath.Text = "OU=(组织架构，可以参考现有OU),DC=域名r,DC=域名后缀"

$btnCreateOU = New-Object System.Windows.Forms.Button
$btnCreateOU.Text = "创建OU"
$btnCreateOU.Location = New-Object System.Drawing.Point(800, 33)
$btnCreateOU.Size = New-Object System.Drawing.Size(80, 30)
$btnCreateOU.BackColor = [System.Drawing.Color]::FromArgb(40, 167, 69)
$btnCreateOU.ForeColor = [System.Drawing.Color]::White
$btnCreateOU.Enabled = $false

$lblOULog = New-Object System.Windows.Forms.Label
$lblOULog.Text = "现有OU列表："
$lblOULog.Location = New-Object System.Drawing.Point(20, 80)
$lblOULog.Size = New-Object System.Drawing.Size(70, 50)

$lstOU = New-Object System.Windows.Forms.ListBox
$lstOU.Location = New-Object System.Drawing.Point(100, 78)
$lstOU.Size = New-Object System.Drawing.Size(770, 60)
$lstOU.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right

$btnRefreshOU = New-Object System.Windows.Forms.Button
$btnRefreshOU.Text = "刷新列表"
$btnRefreshOU.Location = New-Object System.Drawing.Point(880, 95)
$btnRefreshOU.Size = New-Object System.Drawing.Size(80, 30)
$btnRefreshOU.Enabled = $false

$groupOUInfo.Controls.AddRange(@($lblOUName, $txtOUName, $lblOUPath, $txtOUPath, $btnCreateOU, 
    $lblOULog, $lstOU, $btnRefreshOU))

$lblOUListLog = New-Object System.Windows.Forms.Label
$lblOUListLog.Text = "操作日志"
$lblOUListLog.Location = New-Object System.Drawing.Point(15, 175)
$lblOUListLog.Size = New-Object System.Drawing.Size(100, 25)

$txtOULog = New-Object System.Windows.Forms.TextBox
$txtOULog.Location = New-Object System.Drawing.Point(15, 200)
$txtOULog.Size = New-Object System.Drawing.Size(985, 600)
$txtOULog.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$txtOULog.Multiline = $true
$txtOULog.ScrollBars = "Vertical"
$txtOULog.ReadOnly = $true
$txtOULog.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
$txtOULog.ForeColor = [System.Drawing.Color]::FromArgb(0, 255, 0)
$txtOULog.Font = New-Object System.Drawing.Font("Consolas", 9)

$panelOrg.Controls.AddRange(@($groupOUInfo, $lblOUListLog, $txtOULog))
$tabOrg.Controls.Add($panelOrg)

$tabControl.Controls.AddRange(@($tabCreateUser, $tabManageUser, $tabGroups, $tabOrg))

# 将控件添加到主面板
$contentContainer.Controls.AddRange(@($groupBoxConnect, $tabControl))
$mainPanel.Controls.Add($contentContainer)
$form.Controls.Add($mainPanel)

# ==================== 窗体缩放事件 ====================
$form.Add_Resize({
    $contentContainer.Width = $mainPanel.ClientSize.Width - 20
    if ($contentContainer.Width -lt 900) { $contentContainer.Width = 900 }
    $newWidth = $contentContainer.Width - 30
    if ($newWidth -gt 0) {
        $groupBoxConnect.Width = $newWidth
        $tabControl.Width = $newWidth
    }
})

# ==================== 全局用户和组数据存储 ====================
$global:AllUsers = @()
$global:AllGroups = @()
$global:AllGroupsForRemove = @()
$global:UsersByContainer = @{}
$global:AllContainers = @()

# ==================== 更新显示名称函数 ====================
function Update-DisplayName {
    $lastName = $txtLastName.Text.Trim()
    $firstName = $txtFirstName.Text.Trim()
    
    if ($lastName -and $firstName) {
        $txtDisplayName.Text = "$lastName$firstName"
    } elseif ($lastName) {
        $txtDisplayName.Text = $lastName
    } elseif ($firstName) {
        $txtDisplayName.Text = $firstName
    } else {
        $txtDisplayName.Text = ""
    }
}

# ==================== 下载CSV模板函数 ====================
function Download-CSVTemplates {
    $saveDialog = New-Object System.Windows.Forms.SaveFileDialog
    $saveDialog.Title = "保存CSV模板"
    $saveDialog.Filter = "CSV文件 (*.csv)|*.csv"
    $saveDialog.FileName = "AD_User_Template.csv"
    
    if ($saveDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $templateContent = @'
"显示名称","姓","名","登录名","初始密码","OU路径","所属组(多个组用分号分隔)"
"张三","张","三","zhang.s","P@ssw0rd123","OU=IT,OU=上级（公司名称）,DC=域名,DC=域名后缀","Domain Admins;Domain Users"
"李四","李","四","li.s","P@ssw0rd123","OU=财务部,OU=上级（公司名称）,DC=域名,DC=域名后缀","Domain Users"
"王五","王","五","wang.w","P@ssw0rd123","OU=财务部,OU=上级（公司名称）,DC=域名,DC=域名后缀","Domain Users"
'@
        [System.IO.File]::WriteAllText($saveDialog.FileName, $templateContent, [System.Text.Encoding]::UTF8)
        Write-CreateLog "CSV模板已下载到: $($saveDialog.FileName)"
        [System.Windows.Forms.MessageBox]::Show("CSV模板已下载成功！`n路径: $($saveDialog.FileName)", "下载成功", "OK", "Information")
    }
}

# ==================== 检查组是否存在函数 ====================
function Check-GroupExists {
    param([string]$GroupName)
    if (-not $global:ValidCredentials) { return $false }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=group)(sAMAccountName=$GroupName))"
        $searcher.SearchScope = "Subtree"
        $result = $searcher.FindOne()
        $searcher.Dispose()
        return ($result -ne $null)
    } catch { return $false }
}

# ==================== CSV批量创建函数 ====================
function Import-CSVUsers {
    if (-not $global:ValidCredentials) {
        Write-CreateLog "请先连接AD域"
        return
    }
    
    if ([string]::IsNullOrWhiteSpace($txtCsvPath.Text)) {
        Write-CreateLog "请先选择CSV文件"
        [System.Windows.Forms.MessageBox]::Show("请先选择CSV文件", "提示", "OK", "Warning")
        return
    }
    
    if (-not (Test-Path $txtCsvPath.Text)) {
        Write-CreateLog "CSV文件不存在: $($txtCsvPath.Text)"
        [System.Windows.Forms.MessageBox]::Show("CSV文件不存在，请重新选择", "错误", "OK", "Error")
        return
    }
    
    try {
        $csvData = Import-Csv -Path $txtCsvPath.Text -Encoding UTF8
        Write-CreateLog "开始批量导入用户，共 $($csvData.Count) 条记录"
        
        $successCount = 0
        $failCount = 0
        $skipCount = 0
        $skipList = @()
        
        foreach ($row in $csvData) {
            # 获取字段值
            $displayName = $row.显示名称
            $lastName = $row.姓
            $firstName = $row.名
            $loginName = $row.登录名
            $password = $row.初始密码
            $ouPath = $row.OU路径
            $groupsStr = $row.所属组
            
            # 兼容旧格式
            if ([string]::IsNullOrWhiteSpace($groupsStr) -and $row.组) {
                $groupsStr = $row.组
            }
            
            # 验证必填字段
            if ([string]::IsNullOrWhiteSpace($displayName)) {
                Write-CreateLog "跳过：显示名称为空"
                $failCount++
                continue
            }
            
            if ([string]::IsNullOrWhiteSpace($loginName)) {
                Write-CreateLog "跳过：用户 $displayName 登录名为空"
                $failCount++
                continue
            }
            
            # 检查用户是否已存在 - 如果存在则跳过
            if (Check-UserExists -LoginName $loginName) {
                Write-CreateLog "跳过：用户 $loginName 已存在，跳过创建"
                $skipCount++
                $skipList += "$displayName ($loginName)"
                continue
            }
            
            if ([string]::IsNullOrWhiteSpace($password)) {
                $password = "P@ssw0rd123"
                Write-CreateLog "用户 $displayName 未指定密码，使用默认密码"
            }
            
            try {
                # 确定容器路径
                if ([string]::IsNullOrWhiteSpace($ouPath)) {
                    $containerEntry = Get-DirectoryEntryWithCredentials
                    Write-CreateLog "使用默认容器创建用户: $displayName"
                } else {
                    $containerEntry = Get-DirectoryEntryWithCredentials -Path $ouPath
                    if (-not $containerEntry) {
                        Write-CreateLog "创建用户 $displayName：无法连接到OU路径 $ouPath，尝试使用默认容器"
                        $containerEntry = Get-DirectoryEntryWithCredentials
                    }
                }
                
                if (-not $containerEntry) {
                    Write-CreateLog "创建用户 $displayName 失败：无法获取容器入口"
                    $failCount++
                    continue
                }
                
                # 创建用户
                $userEntry = $containerEntry.Children.Add("CN=$displayName", "user")
                $userEntry.Properties["sAMAccountName"].Value = $loginName
                $userEntry.Properties["userPrincipalName"].Value = "$loginName@$($txtDomain.Text)"
                $userEntry.Properties["displayName"].Value = $displayName
                $userEntry.Properties["name"].Value = $displayName
                
                # 设置姓和名
                if ($lastName) {
                    $userEntry.Properties["sn"].Value = $lastName
                }
                if ($firstName) {
                    $userEntry.Properties["givenName"].Value = $firstName
                }
                
                $userEntry.CommitChanges()
                
                # 设置密码
                $userEntry.Invoke("SetPassword", $password)
                $userEntry.Properties["userAccountControl"].Value = 512
                $userEntry.CommitChanges()
                
                Write-CreateLog "成功创建用户: $displayName ($loginName)"
                $successCount++
                
                # 添加到组
                if (-not [string]::IsNullOrWhiteSpace($groupsStr)) {
                    $groups = $groupsStr -split ';'
                    foreach ($groupName in $groups) {
                        $groupName = $groupName.Trim()
                        if (-not [string]::IsNullOrWhiteSpace($groupName)) {
                            if (AddUserToGroupInternal -LoginName $loginName -GroupName $groupName) {
                                Write-CreateLog "  已将用户 $displayName 添加到组: $groupName"
                            } else {
                                Write-CreateLog "  添加用户 $displayName 到组 $groupName 失败"
                            }
                        }
                    }
                }
                
            } catch {
                $errorMsg = $_.Exception.Message
                Write-CreateLog "创建用户 $displayName 失败: $errorMsg"
                $failCount++
            }
        }
        
        Write-CreateLog "批量导入完成！成功: $successCount, 失败: $failCount, 跳过(已存在): $skipCount"
        if ($skipList.Count -gt 0) {
            Write-CreateLog "跳过的用户列表:"
            foreach ($skipUser in $skipList) {
                Write-CreateLog "  - $skipUser"
            }
        }
        [System.Windows.Forms.MessageBox]::Show("批量导入完成！`n成功: $successCount`n失败: $failCount`n跳过(已存在): $skipCount", "导入结果", "OK", "Information")
        
        # 刷新数据
        Load-AllUsers
        Load-AllUsersForGroup
        Load-AllGroupsForGroup
        Load-AllGroupsForRemove
        
    } catch {
        Write-CreateLog "读取CSV文件失败: $($_.Exception.Message)"
        [System.Windows.Forms.MessageBox]::Show("读取CSV文件失败: $($_.Exception.Message)", "错误", "OK", "Error")
    }
}

function Select-CSVFile {
    $openFileDialog = New-Object System.Windows.Forms.OpenFileDialog
    $openFileDialog.Title = "选择CSV文件"
    $openFileDialog.Filter = "CSV文件 (*.csv)|*.csv|所有文件 (*.*)|*.*"
    $openFileDialog.FilterIndex = 1
    
    if ($openFileDialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtCsvPath.Text = $openFileDialog.FileName
        Write-CreateLog "已选择CSV文件: $($openFileDialog.FileName)"
    }
}

# ==================== 辅助函数 ====================

function Set-ADButtonsEnabled {
    param([bool]$Enabled)
    
    $btnCreateUser.Enabled = $Enabled
    $btnCheckLogin.Enabled = $Enabled
    $btnSelectCsv.Enabled = $Enabled
    $btnBatchImport.Enabled = $Enabled
    
    $btnSearch.Enabled = $Enabled
    $btnRefreshUsers.Enabled = $Enabled
    $btnDisableUser.Enabled = $Enabled
    $btnEnableUser.Enabled = $Enabled
    $btnDeleteUser.Enabled = $Enabled
    $btnResetPassword.Enabled = $Enabled
    
    $btnCreateGroup.Enabled = $Enabled
    $btnRefreshContainers.Enabled = $Enabled
    $cmbGroupContainer.Enabled = $Enabled
    
    $cmbSelectOU.Enabled = $Enabled
    $btnLoadUsersByOU.Enabled = $Enabled
    $btnUserSearchAdd.Enabled = $Enabled
    $btnRefreshUsersListAdd.Enabled = $Enabled
    $btnGroupSearchAdd.Enabled = $Enabled
    $btnRefreshGroupsListAdd.Enabled = $Enabled
    $btnAddToGroup.Enabled = $Enabled
    
    $cmbGroupsToRemove.Enabled = $Enabled
    $btnRefreshGroupsRemove.Enabled = $Enabled
    $btnLoadGroupMembers.Enabled = $Enabled
    $checkedListGroupMembers.Enabled = $Enabled
    $btnRemoveFromGroup.Enabled = $Enabled
    
    $btnCreateOU.Enabled = $Enabled
    $btnRefreshOU.Enabled = $Enabled
    
    $txtLastName.Enabled = $Enabled
    $txtFirstName.Enabled = $Enabled
    $txtLoginName.Enabled = $Enabled
    $txtGroupName.Enabled = $Enabled
    $txtGroupDesc.Enabled = $Enabled
    $txtOUName.Enabled = $Enabled
    $cmbOrgUnit.Enabled = $Enabled
    $checkedListGroups.Enabled = $Enabled
}

function Clear-AllData {
    $txtLastName.Clear()
    $txtFirstName.Clear()
    $txtDisplayName.Clear()
    $txtLoginName.Clear()
    $txtInitPwd.Text = "P@ssw0rd123"
    $chkChangePwd.Checked = $true
    $chkPasswordNeverExpires.Checked = $false
    $lblLoginStatus.Text = ""
    $txtCsvPath.Clear()
    
    $listUsers.Items.Clear()
    $lblUserCount.Text = "共 0 个用户"
    $lblSelectedUser.Text = "当前选中：无"
    $lblActionStatus.Text = ""
    $txtSearch.Clear()
    
    $txtGroupName.Clear()
    $txtGroupDesc.Clear()
    $cmbGroupScope.SelectedIndex = 1
    $cmbGroupType.SelectedIndex = 0
    $cmbGroupContainer.Items.Clear()
    $cmbGroupContainer.Items.Add("-- 根目录 (默认) --")
    $checkedListUsers.Items.Clear()
    $checkedListGroupsAdd.Items.Clear()
    $txtUserSearchAdd.Clear()
    $txtGroupSearchAdd.Clear()
    $lblAddStatus.Text = ""
    
    $cmbGroupsToRemove.Items.Clear()
    $checkedListGroupMembers.Items.Clear()
    $lblRemoveStatus.Text = ""
    
    $txtOUName.Clear()
    $cmbOrgUnit.Items.Clear()
    $lstOU.Items.Clear()
    $cmbSelectOU.Items.Clear()
    
    $checkedListGroups.Items.Clear()
    
    $txtCreateLog.Clear()
    $txtManageLog.Clear()
    $txtGroupLog.Clear()
    $txtOULog.Clear()
    
    $global:AllUsers = @()
    $global:AllGroups = @()
    $global:AllGroupsForRemove = @()
    $global:UsersByContainer = @{}
    $global:AllContainers = @()
}

function Write-CreateLog { param([string]$Message); $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"; $txtCreateLog.AppendText("[$timestamp] $Message`r`n"); $txtCreateLog.SelectionStart = $txtCreateLog.TextLength; $txtCreateLog.ScrollToCaret() }
function Write-ManageLog { param([string]$Message); $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"; $txtManageLog.AppendText("[$timestamp] $Message`r`n"); $txtManageLog.SelectionStart = $txtManageLog.TextLength; $txtManageLog.ScrollToCaret() }
function Write-GroupLog { param([string]$Message); $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"; $txtGroupLog.AppendText("[$timestamp] $Message`r`n"); $txtGroupLog.SelectionStart = $txtGroupLog.TextLength; $txtGroupLog.ScrollToCaret() }
function Write-OULog { param([string]$Message); $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"; $txtOULog.AppendText("[$timestamp] $Message`r`n"); $txtOULog.SelectionStart = $txtOULog.TextLength; $txtOULog.ScrollToCaret() }

# ========= 获取域控服务器 =========
function Get-DomainController {
    param($Domain)
    try {
        $domainContext = New-Object System.DirectoryServices.ActiveDirectory.DirectoryContext("Domain", $Domain)
        $domainObj = [System.DirectoryServices.ActiveDirectory.Domain]::GetDomain($domainContext)
        return $domainObj.FindDomainController().Name
    } catch {
        return $Domain
    }
}

function Test-ADConnectivity {
    try { 
        $entry = New-Object System.DirectoryServices.DirectoryEntry("LDAP://$($txtDomain.Text)"); 
        $null = $entry.distinguishedName; 
        return $true 
    }
    catch { return $false }
}

function Connect-ADDomain {
    $domain = $txtDomain.Text.Trim()
    $username = $txtUsername.Text.Trim()
    $password = $txtPassword.Text
    
    if ([string]::IsNullOrWhiteSpace($username)) {
        [System.Windows.Forms.MessageBox]::Show("请输入域账号", "提示", "OK", "Warning")
        return $false
    }
    
    if ([string]::IsNullOrWhiteSpace($password)) {
        [System.Windows.Forms.MessageBox]::Show("请输入密码", "提示", "OK", "Warning")
        return $false
    }
    
    Write-CreateLog "正在连接域控..."
    $lblStatus.Text = "正在连接域控..."
    $form.Refresh()
    
    try {
        $dc = Get-DomainController -Domain $domain
        $global:DomainController = $dc
        $ldapPath = "LDAP://$dc"
        
        Write-CreateLog "连接到域控服务器: $dc"
        
        $directoryEntry = New-Object System.DirectoryServices.DirectoryEntry($ldapPath, "$domain\$username", $password)
        
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($directoryEntry)
        $searcher.Filter = "(&(objectClass=domain))"
        $result = $searcher.FindOne()
        
        if ($result -eq $null) {
            throw "无法连接到域控"
        }
        
        $global:ADEntry = $directoryEntry
        $global:ADConnected = $true
        $global:ValidCredentials = $true
        $global:CurrentDomain = $domain
        
        $lblStatus.Text = "● 已连接"
        $lblStatus.ForeColor = [System.Drawing.Color]::Green
        $btnConnect.BackColor = [System.Drawing.Color]::FromArgb(40, 167, 69)
        $btnLogout.Enabled = $true
        
        Set-ADButtonsEnabled -Enabled $true
        
        Write-CreateLog "正在获取组织架构..."
        $form.Refresh()
        Load-OrgUnits
        Load-AllContainersForFilter
        Load-AllContainersForCreate
        
        Write-CreateLog "正在获取权限组..."
        $form.Refresh()
        Load-Groups
        Load-AllUsers
        Load-AllGroupsForGroup
        Load-AllGroupsForRemove
        
        Write-CreateLog "成功连接到域: $domain (域控服务器: $dc)"
        Write-ManageLog "成功连接到域: $domain (域控服务器: $dc)"
        
        [System.Windows.Forms.MessageBox]::Show("连接成功！`n域: $domain`n域控服务器: $dc", "连接成功", "OK", "Information")
        return $true
        
    } catch {
        $global:ADConnected = $false
        $global:ValidCredentials = $false
        $lblStatus.Text = "● 连接失败"
        $lblStatus.ForeColor = [System.Drawing.Color]::Red
        $btnConnect.BackColor = [System.Drawing.Color]::FromArgb(92, 184, 92)
        $btnLogout.Enabled = $false
        
        Set-ADButtonsEnabled -Enabled $false
        
        Write-CreateLog "连接失败: $($_.Exception.Message)"
        [System.Windows.Forms.MessageBox]::Show("连接失败！`n$($_.Exception.Message)", "连接失败", "OK", "Error")
        return $false
    }
}

function Get-DirectoryEntryWithCredentials {
    param([string]$Path = $null)
    if (-not $global:ValidCredentials) { return $null }
    try {
        $domain = $txtDomain.Text.Trim()
        $username = $txtUsername.Text.Trim()
        $password = $txtPassword.Text
        $dc = $global:DomainController
        
        if ($Path -and ($Path -like "LDAP://*")) {
            $entry = New-Object System.DirectoryServices.DirectoryEntry($Path, "$domain\$username", $password)
        } elseif ($Path) {
            $entry = New-Object System.DirectoryServices.DirectoryEntry("LDAP://$dc/$Path", "$domain\$username", $password)
        } else {
            $ldapPath = "LDAP://$dc"
            $entry = New-Object System.DirectoryServices.DirectoryEntry($ldapPath, "$domain\$username", $password)
        }
        return $entry
    } catch { 
        return $null 
    }
}

function Logout-AD {
    $result = [System.Windows.Forms.MessageBox]::Show("确定要退出登录吗？`n`n退出后将清空所有已加载的数据。", "确认退出", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
    if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
        $global:ADConnected = $false
        $global:CurrentDomain = ""
        $global:ADEntry = $null
        $global:ValidCredentials = $false
        $global:DomainController = $null
        
        $lblStatus.Text = "● 未连接"
        $lblStatus.ForeColor = [System.Drawing.Color]::Red
        $btnConnect.BackColor = [System.Drawing.Color]::FromArgb(92, 184, 92)
        $btnLogout.Enabled = $false
        
        Set-ADButtonsEnabled -Enabled $false
        Clear-AllData
        
        Write-CreateLog "已退出登录，所有数据已清空"
        Write-ManageLog "已退出登录"
        [System.Windows.Forms.MessageBox]::Show("已成功退出登录！", "退出成功", "OK", "Information")
    }
}

function Load-OrgUnits {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(objectClass=organizationalUnit)"
        $searcher.PropertiesToLoad.Add("distinguishedName")
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $cmbOrgUnit.Items.Clear()
        $lstOU.Items.Clear()
        
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $ouDN = $result.Properties["distinguishedName"][0]
            $cmbOrgUnit.Items.Add($ouDN)
            $lstOU.Items.Add($ouDN)
        }
        $searcher.Dispose()
        if ($cmbOrgUnit.Items.Count -gt 0) { $cmbOrgUnit.SelectedIndex = 0 }
        Write-OULog "已加载 $($results.Count) 个组织单元"
    } catch { 
        Write-OULog "加载组织单元失败: $($_.Exception.Message)"
    }
}

# 加载所有容器用于部门筛选
function Load-AllContainersForFilter {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(|(objectClass=container)(objectClass=organizationalUnit))"
        $searcher.PropertiesToLoad.Add("distinguishedName")
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $global:AllContainers = @()
        $cmbSelectOU.Items.Clear()
        $cmbSelectOU.Items.Add("-- 全部用户 --")
        
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $dn = $result.Properties["distinguishedName"][0]
            $name = $result.Properties["name"][0]
            
            if ($dn -match "^DC=") {
                continue
            }
            
            if ($dn -match "CN=([^,]+)") {
                $displayName = $matches[1]
            } elseif ($dn -match "OU=([^,]+)") {
                $displayName = $matches[1]
            } else {
                $displayName = $name
            }
            
            $global:AllContainers += @{ DN = $dn; Name = $displayName }
            $cmbSelectOU.Items.Add($displayName)
        }
        $searcher.Dispose()
        
        $sortedItems = @()
        for ($i = 1; $i -lt $cmbSelectOU.Items.Count; $i++) {
            $sortedItems += $cmbSelectOU.Items[$i]
        }
        $sortedItems = $sortedItems | Sort-Object
        $cmbSelectOU.Items.Clear()
        $cmbSelectOU.Items.Add("-- 全部用户 --")
        foreach ($item in $sortedItems) {
            $cmbSelectOU.Items.Add($item)
        }
        
        if ($cmbSelectOU.Items.Count -gt 0) { $cmbSelectOU.SelectedIndex = 0 }
        Write-GroupLog "已加载 $($global:AllContainers.Count) 个容器用于筛选"
    } catch { 
        Write-GroupLog "加载容器失败: $($_.Exception.Message)"
    }
}

# 加载所有容器用于组创建位置选择
function Load-AllContainersForCreate {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(|(objectClass=container)(objectClass=organizationalUnit))"
        $searcher.PropertiesToLoad.Add("distinguishedName")
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $containerList = @()
        $cmbGroupContainer.Items.Clear()
        $cmbGroupContainer.Items.Add("-- 根目录 (默认) --")
        
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $dn = $result.Properties["distinguishedName"][0]
            $name = $result.Properties["name"][0]
            
            if ($dn -match "^DC=") {
                continue
            }
            
            if ($dn -match "CN=([^,]+)") {
                $displayName = $matches[1]
            } elseif ($dn -match "OU=([^,]+)") {
                $displayName = $matches[1]
            } else {
                $displayName = $name
            }
            
            $containerList += @{ DN = $dn; Name = $displayName }
            $cmbGroupContainer.Items.Add($displayName)
        }
        $searcher.Dispose()
        
        $sortedItems = @()
        for ($i = 1; $i -lt $cmbGroupContainer.Items.Count; $i++) {
            $sortedItems += $cmbGroupContainer.Items[$i]
        }
        $sortedItems = $sortedItems | Sort-Object
        $cmbGroupContainer.Items.Clear()
        $cmbGroupContainer.Items.Add("-- 根目录 (默认) --")
        foreach ($item in $sortedItems) {
            $cmbGroupContainer.Items.Add($item)
        }
        
        if ($cmbGroupContainer.Items.Count -gt 0) { $cmbGroupContainer.SelectedIndex = 0 }
        Write-GroupLog "已加载 $($containerList.Count) 个容器用于创建组"
    } catch { 
        Write-GroupLog "加载容器失败: $($_.Exception.Message)"
    }
}

function Load-UsersBySelectedContainer {
    if (-not $global:ValidCredentials) { Write-GroupLog "请先连接AD域"; return }
    
    $selectedContainerName = $cmbSelectOU.SelectedItem.ToString()
    $checkedListUsers.Items.Clear()
    
    if ($selectedContainerName -eq "-- 全部用户 --") {
        Load-AllUsersForGroup
        return
    }
    
    $targetContainer = $global:AllContainers | Where-Object { $_.Name -eq $selectedContainerName } | Select-Object -First 1
    if (-not $targetContainer) {
        Write-GroupLog "未找到对应的容器"
        return
    }
    
    Write-GroupLog "正在加载容器 [$selectedContainerName] 中的用户..."
    
    try {
        $entry = Get-DirectoryEntryWithCredentials -Path $targetContainer.DN
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(objectCategory=person))"
        $searcher.PropertiesToLoad.AddRange(@("displayName", "sAMAccountName"))
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $results = $searcher.FindAll()
        $count = 0
        foreach ($result in $results) {
            $displayName = $result.Properties["displayName"]
            $loginName = $result.Properties["sAMAccountName"]
            $loginNameStr = if ($loginName) { $loginName[0] } else { "" }
            if ($loginNameStr -eq "Administrator" -or $loginNameStr -eq "Guest" -or $loginNameStr -like "*$") { continue }
            $displayNameStr = if ($displayName -and $displayName[0]) { $displayName[0] } else { $loginNameStr }
            $checkedListUsers.Items.Add("$displayNameStr ($loginNameStr)", $false)
            $count++
        }
        $searcher.Dispose()
        Write-GroupLog "容器 [$selectedContainerName] 中共有 $count 个用户"
        $lblAddStatus.Text = "找到 $count 个用户"
    } catch {
        Write-GroupLog "加载容器用户失败: $($_.Exception.Message)"
        $lblAddStatus.Text = "加载失败"
    }
}

function Load-Groups {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=group)(groupType:1.2.840.113556.1.4.803:=2147483648))"
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $checkedListGroups.Items.Clear()
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $groupName = $result.Properties["name"][0]
            $checkedListGroups.Items.Add($groupName)
        }
        $searcher.Dispose()
        Write-CreateLog "已加载 $($results.Count) 个安全组"
    } catch { 
        Write-CreateLog "加载组失败: $($_.Exception.Message)"
    }
}

function Load-AllGroupsForRemove {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=group))"
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $global:AllGroupsForRemove = @()
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $groupName = $result.Properties["name"][0]
            if ($groupName -notin @("DnsAdmins", "DnsUpdateProxy", "Schema Admins", "Enterprise Admins", "Cert Publishers")) {
                $global:AllGroupsForRemove += $groupName
            }
        }
        $searcher.Dispose()
        $cmbGroupsToRemove.Items.Clear()
        foreach ($group in ($global:AllGroupsForRemove | Sort-Object)) {
            $cmbGroupsToRemove.Items.Add($group)
        }
        if ($cmbGroupsToRemove.Items.Count -gt 0) {
            $cmbGroupsToRemove.SelectedIndex = 0
        }
        Write-GroupLog "已加载 $($global:AllGroupsForRemove.Count) 个组（移除区域）"
    } catch { 
        Write-GroupLog "加载组失败: $($_.Exception.Message)"
    }
}

function LoadGroupMembers {
    if (-not $global:ValidCredentials) { Write-GroupLog "请先连接AD域"; return }
    if ($cmbGroupsToRemove.SelectedItem -eq $null) { Write-GroupLog "请选择一个组"; return }
    
    $groupName = $cmbGroupsToRemove.SelectedItem.ToString()
    Write-GroupLog "正在加载组 [$groupName] 的成员..."
    
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=group)(name=$groupName))"
        $searcher.PropertiesToLoad.Add("member")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        $result = $searcher.FindOne()
        
        $checkedListGroupMembers.Items.Clear()
        
        if ($result -and $result.Properties["member"]) {
            $memberDNs = $result.Properties["member"]
            Write-GroupLog "找到 $($memberDNs.Count) 个成员DN"
            
            foreach ($memberDN in $memberDNs) {
                try {
                    $memberEntry = Get-DirectoryEntryWithCredentials -Path $memberDN
                    if ($memberEntry) {
                        $objectClass = $memberEntry.Properties["objectClass"].Value
                        if ($objectClass -contains "user") {
                            $displayName = $memberEntry.Properties["displayName"].Value
                            $samAccountName = $memberEntry.Properties["sAMAccountName"].Value
                            if (-not $displayName) { $displayName = $samAccountName }
                            $checkedListGroupMembers.Items.Add("$displayName ($samAccountName)", $false)
                        }
                    }
                } catch { }
            }
            Write-GroupLog "组 [$groupName] 共有 $($checkedListGroupMembers.Items.Count) 个用户成员"
            $lblRemoveStatus.Text = "共 $($checkedListGroupMembers.Items.Count) 个成员"
        } else {
            Write-GroupLog "组 [$groupName] 没有成员"
            $lblRemoveStatus.Text = "该组没有成员"
        }
        $searcher.Dispose()
    } catch {
        Write-GroupLog "加载组成员失败: $($_.Exception.Message)"
        $lblRemoveStatus.Text = "加载失败"
    }
}

function RemoveSelectedUsersFromGroup {
    if (-not $global:ValidCredentials) { Write-GroupLog "请先连接AD域"; $lblRemoveStatus.Text = "请先连接AD域"; return }
    if ($cmbGroupsToRemove.SelectedItem -eq $null) { Write-GroupLog "请选择一个组"; $lblRemoveStatus.Text = "请选择一个组"; return }
    
    $groupName = $cmbGroupsToRemove.SelectedItem.ToString()
    
    $selectedUsers = @()
    for ($i = 0; $i -lt $checkedListGroupMembers.Items.Count; $i++) {
        if ($checkedListGroupMembers.GetItemChecked($i)) {
            $itemText = $checkedListGroupMembers.Items[$i]
            if ($itemText -match "\((.+)\)") {
                $selectedUsers += $matches[1]
            } else {
                $selectedUsers += $itemText
            }
        }
    }
    
    if ($selectedUsers.Count -eq 0) {
        Write-GroupLog "请至少选择一个要移除的用户"
        $lblRemoveStatus.Text = "请至少选择一个用户"
        return
    }
    
    $result = [System.Windows.Forms.MessageBox]::Show(
        "确定要从组 [$groupName] 中移除选中的 $($selectedUsers.Count) 个用户吗？",
        "确认移除",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning
    )
    
    if ($result -eq [System.Windows.Forms.DialogResult]::No) {
        Write-GroupLog "移除操作已取消"
        return
    }
    
    $successCount = 0
    $failCount = 0
    
    foreach ($loginName in $selectedUsers) {
        if (RemoveUserFromGroupInternal -LoginName $loginName -GroupName $groupName) {
            Write-GroupLog "成功将用户 $loginName 从组 $groupName 中移除"
            $successCount++
        } else {
            Write-GroupLog "移除用户 $loginName 从组 $groupName 失败"
            $failCount++
        }
    }
    
    $lblRemoveStatus.Text = "移除完成：成功 $successCount，失败 $failCount"
    Write-GroupLog "移除完成：成功 $successCount，失败 $failCount"
    LoadGroupMembers
}

function Load-AllUsersForGroup {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(objectCategory=person))"
        $searcher.PropertiesToLoad.AddRange(@("displayName", "sAMAccountName"))
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $checkedListUsers.Items.Clear()
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $displayName = $result.Properties["displayName"]
            $loginName = $result.Properties["sAMAccountName"]
            $loginNameStr = if ($loginName) { $loginName[0] } else { "" }
            if ($loginNameStr -eq "Administrator" -or $loginNameStr -eq "Guest" -or $loginNameStr -like "*$") { continue }
            $displayNameStr = if ($displayName -and $displayName[0]) { $displayName[0] } else { $loginNameStr }
            $checkedListUsers.Items.Add("$displayNameStr ($loginNameStr)", $false)
        }
        $searcher.Dispose()
        Write-GroupLog "已加载 $($checkedListUsers.Items.Count) 个用户"
    } catch { 
        Write-GroupLog "加载用户失败: $($_.Exception.Message)"
    }
}

function Load-AllGroupsForGroup {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=group)(groupType:1.2.840.113556.1.4.803:=2147483648))"
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $global:AllGroups = @()
        $checkedListGroupsAdd.Items.Clear()
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $groupName = $result.Properties["name"][0]
            $global:AllGroups += $groupName
            $checkedListGroupsAdd.Items.Add($groupName, $false)
        }
        $searcher.Dispose()
        Write-GroupLog "已加载 $($global:AllGroups.Count) 个组"
    } catch { 
        Write-GroupLog "加载组失败: $($_.Exception.Message)"
    }
}

function Search-UsersInGroupAdd {
    $searchText = $txtUserSearchAdd.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($searchText)) {
        Load-UsersBySelectedContainer
        return
    }
    
    $checkedListUsers.Items.Clear()
    
    if ($cmbSelectOU.SelectedItem.ToString() -eq "-- 全部用户 --") {
        try {
            $entry = Get-DirectoryEntryWithCredentials
            $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
            $searcher.Filter = "(&(objectClass=user)(objectCategory=person)(|(displayName=*$searchText*)(sAMAccountName=*$searchText*)))"
            $searcher.PropertiesToLoad.AddRange(@("displayName", "sAMAccountName"))
            $searcher.PageSize = 1000
            $searcher.SearchScope = "Subtree"
            
            $results = $searcher.FindAll()
            foreach ($result in $results) {
                $displayName = $result.Properties["displayName"]
                $loginName = $result.Properties["sAMAccountName"]
                $loginNameStr = if ($loginName) { $loginName[0] } else { "" }
                if ($loginNameStr -eq "Administrator" -or $loginNameStr -eq "Guest" -or $loginNameStr -like "*$") { continue }
                $displayNameStr = if ($displayName -and $displayName[0]) { $displayName[0] } else { $loginNameStr }
                $checkedListUsers.Items.Add("$displayNameStr ($loginNameStr)", $false)
            }
            $searcher.Dispose()
            Write-GroupLog "搜索完成，找到 $($checkedListUsers.Items.Count) 个用户"
        } catch {
            Write-GroupLog "搜索用户失败: $($_.Exception.Message)"
        }
    } else {
        $selectedContainerName = $cmbSelectOU.SelectedItem.ToString()
        $targetContainer = $global:AllContainers | Where-Object { $_.Name -eq $selectedContainerName } | Select-Object -First 1
        if ($targetContainer) {
            try {
                $entry = Get-DirectoryEntryWithCredentials -Path $targetContainer.DN
                $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
                $searcher.Filter = "(&(objectClass=user)(objectCategory=person)(|(displayName=*$searchText*)(sAMAccountName=*$searchText*)))"
                $searcher.PropertiesToLoad.AddRange(@("displayName", "sAMAccountName"))
                $searcher.PageSize = 1000
                $searcher.SearchScope = "Subtree"
                
                $results = $searcher.FindAll()
                foreach ($result in $results) {
                    $displayName = $result.Properties["displayName"]
                    $loginName = $result.Properties["sAMAccountName"]
                    $loginNameStr = if ($loginName) { $loginName[0] } else { "" }
                    if ($loginNameStr -eq "Administrator" -or $loginNameStr -eq "Guest" -or $loginNameStr -like "*$") { continue }
                    $displayNameStr = if ($displayName -and $displayName[0]) { $displayName[0] } else { $loginNameStr }
                    $checkedListUsers.Items.Add("$displayNameStr ($loginNameStr)", $false)
                }
                $searcher.Dispose()
                Write-GroupLog "搜索完成，找到 $($checkedListUsers.Items.Count) 个用户"
            } catch {
                Write-GroupLog "搜索用户失败: $($_.Exception.Message)"
            }
        }
    }
    $lblAddStatus.Text = "找到 $($checkedListUsers.Items.Count) 个用户"
}

function Search-GroupsInGroupAdd {
    $searchText = $txtGroupSearchAdd.Text.Trim()
    $checkedListGroupsAdd.Items.Clear()
    
    $filteredGroups = $global:AllGroups
    if (-not [string]::IsNullOrWhiteSpace($searchText)) {
        $filteredGroups = $global:AllGroups | Where-Object { $_ -like "*$searchText*" }
    }
    foreach ($group in $filteredGroups) {
        $checkedListGroupsAdd.Items.Add($group, $false)
    }
    $lblAddStatus.Text = "找到 $($checkedListGroupsAdd.Items.Count) 个组"
}

function Load-AllUsers {
    if (-not $global:ValidCredentials) { return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(objectCategory=person))"
        $searcher.PropertiesToLoad.AddRange(@("displayName", "sAMAccountName", "userAccountControl", "distinguishedName"))
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $listUsers.Items.Clear(); $count = 0
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $displayName = $result.Properties["displayName"]; $loginName = $result.Properties["sAMAccountName"]
            $userControl = $result.Properties["userAccountControl"]; $dn = $result.Properties["distinguishedName"]
            $displayNameStr = if ($displayName -and $displayName[0]) { $displayName[0] } else { $loginName[0] }
            $loginNameStr = if ($loginName) { $loginName[0] } else { "" }
            if ($loginNameStr -eq "Administrator" -or $loginNameStr -eq "Guest" -or $loginNameStr -like "*$") { continue }
            $isDisabled = ($userControl[0] -band 2) -eq 2; $statusStr = if ($isDisabled) { "已禁用" } else { "已启用" }
            $item = New-Object System.Windows.Forms.ListViewItem($displayNameStr)
            $item.SubItems.Add($loginNameStr); $item.SubItems.Add($statusStr)
            $ouPath = ""; if ($dn -and $dn[0]) { $dnStr = $dn[0]; $ouMatch = [regex]::Match($dnStr, "OU=[^,]+"); if ($ouMatch.Success) { $ouPath = $ouMatch.Value } }
            $item.SubItems.Add($ouPath)
            $item.Tag = @{ DN = if ($dn) { $dn[0] } else { "" }; LoginName = $loginNameStr; IsDisabled = $isDisabled; DisplayName = $displayNameStr }
            $listUsers.Items.Add($item); $count++
        }
        $searcher.Dispose(); $lblUserCount.Text = "共 $count 个用户"; Write-ManageLog "已加载 $count 个用户"
    } catch { 
        Write-ManageLog "加载用户失败: $($_.Exception.Message)"
    }
}

function Search-Users {
    if (-not $global:ValidCredentials) { Write-ManageLog "请先连接AD域"; return }
    $searchText = $txtSearch.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($searchText)) { Load-AllUsers; return }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(objectCategory=person)(|(displayName=*$searchText*)(sAMAccountName=*$searchText*)))"
        $searcher.PropertiesToLoad.AddRange(@("displayName", "sAMAccountName", "userAccountControl", "distinguishedName"))
        $searcher.PageSize = 1000
        $searcher.SearchScope = "Subtree"
        
        $listUsers.Items.Clear(); $count = 0
        $results = $searcher.FindAll()
        foreach ($result in $results) {
            $displayName = $result.Properties["displayName"]; $loginName = $result.Properties["sAMAccountName"]
            $userControl = $result.Properties["userAccountControl"]; $dn = $result.Properties["distinguishedName"]
            $displayNameStr = if ($displayName -and $displayName[0]) { $displayName[0] } else { $loginName[0] }
            $loginNameStr = if ($loginName) { $loginName[0] } else { "" }
            if ($loginNameStr -eq "Administrator" -or $loginNameStr -eq "Guest" -or $loginNameStr -like "*$") { continue }
            $isDisabled = ($userControl[0] -band 2) -eq 2; $statusStr = if ($isDisabled) { "已禁用" } else { "已启用" }
            $item = New-Object System.Windows.Forms.ListViewItem($displayNameStr)
            $item.SubItems.Add($loginNameStr); $item.SubItems.Add($statusStr)
            $ouPath = ""; if ($dn -and $dn[0]) { $dnStr = $dn[0]; $ouMatch = [regex]::Match($dnStr, "OU=[^,]+"); if ($ouMatch.Success) { $ouPath = $ouMatch.Value } }
            $item.SubItems.Add($ouPath)
            $item.Tag = @{ DN = if ($dn) { $dn[0] } else { "" }; LoginName = $loginNameStr; IsDisabled = $isDisabled; DisplayName = $displayNameStr }
            $listUsers.Items.Add($item); $count++
        }
        $searcher.Dispose(); $lblUserCount.Text = "找到 $count 个用户"; Write-ManageLog "搜索完成，找到 $count 个用户"
    } catch { 
        Write-ManageLog "搜索失败: $($_.Exception.Message)"
    }
}

function Check-UserExists {
    param([string]$LoginName)
    if (-not $global:ValidCredentials) { return $false }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(sAMAccountName=$LoginName))"
        $searcher.SearchScope = "Subtree"
        $result = $searcher.FindOne(); $searcher.Dispose()
        return ($result -ne $null)
    } catch { return $false }
}

function Generate-RandomPassword {
    $upper = "ABCDEFGHJKLMNPQRSTUVWXYZ"
    $lower = "abcdefghijkmnpqrstuvwxyz"
    $number = "23456789"
    $special = "!@#$%"
    
    $password = ""
    $password += $upper[(Get-Random -Maximum $upper.Length)]
    $password += $lower[(Get-Random -Maximum $lower.Length)]
    $password += $number[(Get-Random -Maximum $number.Length)]
    
    $allChars = $upper + $lower + $number + $special
    for ($i = 3; $i -lt 12; $i++) {
        $password += $allChars[(Get-Random -Maximum $allChars.Length)]
    }
    
    return -join ($password.ToCharArray() | Get-Random -Count $password.Length)
}

function Add-UsersToMultipleGroups {
    if (-not $global:ValidCredentials) { Write-GroupLog "请先连接AD域"; $lblAddStatus.Text = "请先连接AD域"; return }
    
    $selectedUsers = @()
    for ($i = 0; $i -lt $checkedListUsers.Items.Count; $i++) {
        if ($checkedListUsers.GetItemChecked($i)) {
            $itemText = $checkedListUsers.Items[$i]
            if ($itemText -match "\((.+)\)") { $selectedUsers += $matches[1] }
            else { $selectedUsers += $itemText }
        }
    }
    
    $selectedGroups = @()
    for ($i = 0; $i -lt $checkedListGroupsAdd.Items.Count; $i++) {
        if ($checkedListGroupsAdd.GetItemChecked($i)) {
            $selectedGroups += $checkedListGroupsAdd.Items[$i]
        }
    }
    
    if ($selectedUsers.Count -eq 0) { Write-GroupLog "请至少选择一个用户"; $lblAddStatus.Text = "请至少选择一个用户"; return }
    if ($selectedGroups.Count -eq 0) { Write-GroupLog "请至少选择一个组"; $lblAddStatus.Text = "请至少选择一个组"; return }
    
    $totalSuccess = 0; $totalFail = 0
    
    foreach ($loginName in $selectedUsers) {
        foreach ($groupName in $selectedGroups) {
            if (AddUserToGroupInternal -LoginName $loginName -GroupName $groupName) {
                Write-GroupLog "成功将用户 $loginName 添加到组: $groupName"
                $totalSuccess++
            } else {
                Write-GroupLog "添加用户 $loginName 到组 $groupName 失败"
                $totalFail++
            }
        }
    }
    
    $lblAddStatus.Text = "添加完成：成功 $totalSuccess 次，失败 $totalFail 次"
    Write-GroupLog "批量添加完成：成功 $totalSuccess，失败 $totalFail"
}

function AddUserToGroupInternal {
    param([string]$LoginName, [string]$GroupName)
    if (-not $global:ValidCredentials) { return $false }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(sAMAccountName=$LoginName))"
        $searcher.SearchScope = "Subtree"
        $userResult = $searcher.FindOne()
        
        $searcher.Filter = "(&(objectClass=group)(name=$GroupName))"
        $groupResult = $searcher.FindOne()
        
        if ($userResult -and $groupResult) {
            $groupEntry = $groupResult.GetDirectoryEntry()
            $groupEntry.Properties["member"].Add($userResult.Properties["distinguishedName"][0])
            $groupEntry.CommitChanges()
            return $true
        }
        return $false
    } catch { return $false }
}

function RemoveUserFromGroupInternal {
    param([string]$LoginName, [string]$GroupName)
    if (-not $global:ValidCredentials) { return $false }
    try {
        $entry = Get-DirectoryEntryWithCredentials
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=user)(sAMAccountName=$LoginName))"
        $searcher.SearchScope = "Subtree"
        $userResult = $searcher.FindOne()
        
        $searcher.Filter = "(&(objectClass=group)(name=$GroupName))"
        $groupResult = $searcher.FindOne()
        
        if ($userResult -and $groupResult) {
            $groupEntry = $groupResult.GetDirectoryEntry()
            $groupEntry.Properties["member"].Remove($userResult.Properties["distinguishedName"][0])
            $groupEntry.CommitChanges()
            return $true
        }
        return $false
    } catch { return $false }
}

# 创建组函数（添加重复检测）
function Create-ADGroup {
    if (-not $global:ValidCredentials) { Write-GroupLog "请先连接AD域"; return }
    $groupName = $txtGroupName.Text.Trim()
    if (-not $groupName) { Write-GroupLog "请输入组名称"; return }
    
    # 检查组是否已存在
    if (Check-GroupExists -GroupName $groupName) {
        Write-GroupLog "创建组失败：组名称 [$groupName] 已存在，请使用其他名称"
        [System.Windows.Forms.MessageBox]::Show("创建组失败！`n`n组名称 [$groupName] 已存在于AD中，请使用其他名称。", "组已存在", "OK", "Error")
        return
    }
    
    $groupScope = $cmbGroupScope.SelectedItem
    $groupType = $cmbGroupType.SelectedItem
    $description = $txtGroupDesc.Text
    $selectedContainer = $cmbGroupContainer.SelectedItem
    
    try {
        if ($selectedContainer -and $selectedContainer -ne "-- 根目录 (默认) --") {
            $targetContainer = $global:AllContainers | Where-Object { $_.Name -eq $selectedContainer } | Select-Object -First 1
            if ($targetContainer) {
                $entry = Get-DirectoryEntryWithCredentials -Path $targetContainer.DN
                Write-GroupLog "在容器 $selectedContainer 中创建组"
            } else {
                $entry = Get-DirectoryEntryWithCredentials
                Write-GroupLog "使用默认容器创建组"
            }
        } else {
            $entry = Get-DirectoryEntryWithCredentials
            Write-GroupLog "在根目录下创建组"
        }
        
        $groupEntry = $entry.Children.Add("CN=$groupName", "group")
        $groupEntry.Properties["sAMAccountName"].Value = $groupName
        if ($description) { 
            $groupEntry.Properties["description"].Value = $description 
        }
        
        if ($groupType -eq "Security") {
            $groupTypeValue = -2147483648
        } else {
            $groupTypeValue = 1
        }
        
        if ($groupScope -eq "Global") { 
            $groupTypeValue = $groupTypeValue + 2
        } elseif ($groupScope -eq "Universal") { 
            $groupTypeValue = $groupTypeValue + 8
        } else { 
            $groupTypeValue = $groupTypeValue + 4
        }
        
        $groupEntry.Properties["groupType"].Value = $groupTypeValue
        $groupEntry.CommitChanges()
        
        Write-GroupLog "组 $groupName 创建成功！(类型: $groupType, 作用域: $groupScope)"
        [System.Windows.Forms.MessageBox]::Show("组创建成功！`n`n组名称: $groupName`n类型: $groupType`n作用域: $groupScope", "创建成功", "OK", "Information")
        
        $txtGroupName.Clear()
        $txtGroupDesc.Clear()
        
        Load-Groups
        Load-AllGroupsForGroup
        Load-AllGroupsForRemove
        Load-AllContainersForCreate
        
    } catch { 
        $errorMsg = $_.Exception.Message
        Write-GroupLog "创建组失败: $errorMsg"
        [System.Windows.Forms.MessageBox]::Show("创建组失败: $errorMsg", "错误", "OK", "Error")
    }
}

# 重置用户密码函数
function Reset-UserPassword {
    if (-not $global:ValidCredentials) { Write-ManageLog "请先连接AD域"; return }
    if ($listUsers.SelectedItems.Count -eq 0) { Write-ManageLog "请先选择要重置密码的用户"; return }
    
    $selectedItem = $listUsers.SelectedItems[0]; $userData = $selectedItem.Tag
    $displayName = $selectedItem.Text; $loginName = $userData.LoginName
    $userDN = $userData.DN
    
    $protectedAccounts = @("Administrator", "Guest", "krbtgt", "DefaultAccount", "HelpAssistant", "SUPPORT_388945a0")
    if ($loginName -in $protectedAccounts) {
        Write-ManageLog "无法重置系统保护账户的密码: $loginName"
        [System.Windows.Forms.MessageBox]::Show("无法重置系统保护账户 [$displayName] ($loginName) 的密码", "操作失败", "OK", "Error")
        return
    }
    
    $dialogResult = [System.Windows.Forms.MessageBox]::Show(
        "请选择密码设置方式：`n`n是 - 自动生成随机密码`n否 - 手动输入密码`n取消 - 取消操作",
        "重置密码",
        [System.Windows.Forms.MessageBoxButtons]::YesNoCancel,
        [System.Windows.Forms.MessageBoxIcon]::Question
    )
    
    $newPassword = ""
    
    if ($dialogResult -eq [System.Windows.Forms.DialogResult]::Yes) {
        $newPassword = Generate-RandomPassword
        Write-ManageLog "已自动生成随机密码"
    } elseif ($dialogResult -eq [System.Windows.Forms.DialogResult]::No) {
        Add-Type -AssemblyName Microsoft.VisualBasic
        $newPassword = [Microsoft.VisualBasic.Interaction]::InputBox(
            "请输入新密码：`n`n密码必须符合域密码策略要求",
            "手动输入密码",
            ""
        )
        if ([string]::IsNullOrWhiteSpace($newPassword)) {
            Write-ManageLog "密码输入为空，操作已取消"
            [System.Windows.Forms.MessageBox]::Show("密码为空，操作已取消", "提示", "OK", "Warning")
            return
        }
        
        if ($newPassword.Length -lt 7 -or $newPassword -notmatch '[A-Z]' -or $newPassword -notmatch '[a-z]' -or $newPassword -notmatch '[0-9]') {
            Write-ManageLog "密码不符合复杂度要求"
            [System.Windows.Forms.MessageBox]::Show("密码不符合复杂度要求：至少7位，包含大小写字母和数字", "密码错误", "OK", "Error")
            return
        }
    } else {
        Write-ManageLog "重置密码操作已取消"
        return
    }
    
    $confirmResult = [System.Windows.Forms.MessageBox]::Show(
        "确定要重置用户 [$displayName] ($loginName) 的密码吗？",
        "确认重置密码",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning
    )
    
    if ($confirmResult -ne [System.Windows.Forms.DialogResult]::Yes) {
        Write-ManageLog "重置密码操作已取消"
        return
    }
    
    Write-ManageLog "正在重置用户 $displayName ($loginName) 的密码..."
    
    try {
        $userEntry = Get-DirectoryEntryWithCredentials -Path $userDN
        $userEntry.Invoke("SetPassword", $newPassword)
        $userEntry.CommitChanges()
        
        $userControl = $userEntry.Properties["userAccountControl"].Value
        if (($userControl -band 2) -eq 2) {
            Write-ManageLog "用户当前为禁用状态，密码已重置但账户仍为禁用"
        } else {
            $userEntry.Properties["userAccountControl"].Value = $userControl -band (-bnot 2)
            $userEntry.CommitChanges()
        }
        
        Write-ManageLog "用户 $displayName ($loginName) 密码重置成功！"
        $lblActionStatus.Text = "密码已重置"
        
        # 创建带复制按钮的自定义消息框
        $resultForm = New-Object System.Windows.Forms.Form
        $resultForm.Text = "密码重置成功"
        $resultForm.Size = New-Object System.Drawing.Size(450, 200)
        $resultForm.StartPosition = "CenterParent"
        $resultForm.FormBorderStyle = "FixedDialog"
        $resultForm.MaximizeBox = $false
        $resultForm.MinimizeBox = $false
        
        $lblUserInfo = New-Object System.Windows.Forms.Label
        $lblUserInfo.Text = "用户: $displayName ($loginName)"
        $lblUserInfo.Location = New-Object System.Drawing.Point(20, 20)
        $lblUserInfo.Size = New-Object System.Drawing.Size(400, 25)
        $lblUserInfo.Font = New-Object System.Drawing.Font("微软雅黑", 9, [System.Drawing.FontStyle]::Bold)
        $resultForm.Controls.Add($lblUserInfo)
        
        $lblPassword = New-Object System.Windows.Forms.Label
        $lblPassword.Text = "新密码:"
        $lblPassword.Location = New-Object System.Drawing.Point(20, 55)
        $lblPassword.Size = New-Object System.Drawing.Size(60, 25)
        $resultForm.Controls.Add($lblPassword)
        
        $txtResultPassword = New-Object System.Windows.Forms.TextBox
        $txtResultPassword.Text = $newPassword
        $txtResultPassword.Location = New-Object System.Drawing.Point(80, 53)
        $txtResultPassword.Size = New-Object System.Drawing.Size(250, 25)
        $txtResultPassword.ReadOnly = $true
        $resultForm.Controls.Add($txtResultPassword)
        
        $btnCopyPassword = New-Object System.Windows.Forms.Button
        $btnCopyPassword.Text = "复制密码"
        $btnCopyPassword.Location = New-Object System.Drawing.Point(340, 53)
        $btnCopyPassword.Size = New-Object System.Drawing.Size(80, 25)
        $btnCopyPassword.BackColor = [System.Drawing.Color]::FromArgb(23, 162, 184)
        $btnCopyPassword.ForeColor = [System.Drawing.Color]::White
        $resultForm.Controls.Add($btnCopyPassword)
        
        $lblHint = New-Object System.Windows.Forms.Label
        $lblHint.Text = "请妥善保管新密码，此密码不会再次显示。"
        $lblHint.Location = New-Object System.Drawing.Point(20, 90)
        $lblHint.Size = New-Object System.Drawing.Size(400, 25)
        $lblHint.ForeColor = [System.Drawing.Color]::Gray
        $lblHint.Font = New-Object System.Drawing.Font("微软雅黑", 8)
        $resultForm.Controls.Add($lblHint)
        
        $btnOK = New-Object System.Windows.Forms.Button
        $btnOK.Text = "确定"
        $btnOK.Location = New-Object System.Drawing.Point(170, 125)
        $btnOK.Size = New-Object System.Drawing.Size(100, 30)
        $btnOK.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $resultForm.Controls.Add($btnOK)
        
        $btnCopyPassword.Add_Click({
            [System.Windows.Forms.Clipboard]::SetText($txtResultPassword.Text)
            $lblHint.Text = "密码已复制到剪贴板！"
            $lblHint.ForeColor = [System.Drawing.Color]::Green
        })
        
        $resultForm.ShowDialog()
        
    } catch {
        $errorMsg = $_.Exception.Message
        Write-ManageLog "重置密码失败: $errorMsg"
        $lblActionStatus.Text = "重置失败"
        [System.Windows.Forms.MessageBox]::Show("重置密码失败: $errorMsg", "错误", "OK", "Error")
    }
}


# 创建用户函数（修复密码选项）
function Create-ADUser {
    if (-not $global:ValidCredentials) { Write-CreateLog "请先连接AD域"; return }
    $lastName = $txtLastName.Text.Trim()
    $firstName = $txtFirstName.Text.Trim()
    $displayName = $txtDisplayName.Text.Trim()
    $loginName = $txtLoginName.Text.Trim()
    $password = $txtInitPwd.Text
    $ouDN = $cmbOrgUnit.SelectedItem
    $mustChangePwd = $chkChangePwd.Checked
    $passwordNeverExpires = $chkPasswordNeverExpires.Checked
    
    if (-not $displayName) { Write-CreateLog "请输入姓或名以生成显示名称"; return }
    if (-not $loginName) { Write-CreateLog "请输入登录名"; return }
    
    if (Check-UserExists -LoginName $loginName) {
        Write-CreateLog "登录名 $loginName 已存在，请修改后重试"
        $lblLoginStatus.Text = "✗ 已存在，请修改"
        $lblLoginStatus.ForeColor = [System.Drawing.Color]::Red
        return
    }
    
    $lblLoginStatus.Text = "✓ 可用"
    $lblLoginStatus.ForeColor = [System.Drawing.Color]::Green
    
    try {
        if ($ouDN) {
            $containerEntry = Get-DirectoryEntryWithCredentials -Path $ouDN
        } else {
            $containerEntry = Get-DirectoryEntryWithCredentials
        }
        
        if (-not $containerEntry) { throw "无法获取容器入口" }
        
        $userEntry = $containerEntry.Children.Add("CN=$displayName", "user")
        $userEntry.Properties["sAMAccountName"].Value = $loginName
        $userEntry.Properties["userPrincipalName"].Value = "$loginName@$($txtDomain.Text)"
        $userEntry.Properties["displayName"].Value = $displayName
        $userEntry.Properties["name"].Value = $displayName
        
        if ($lastName) { $userEntry.Properties["sn"].Value = $lastName }
        if ($firstName) { $userEntry.Properties["givenName"].Value = $firstName }
        
        $userEntry.CommitChanges()
        
        # 设置密码
        $userEntry.Invoke("SetPassword", $password)
        
        # 设置 userAccountControl
        # 512 = 启用 (NORMAL_ACCOUNT)
        # 65536 = 密码永不过期 (DONT_EXPIRE_PASSWORD)
        $userControlValue = 512  # 默认启用
        
        if ($passwordNeverExpires) {
            $userControlValue = $userControlValue + 65536
        }
        
        $userEntry.Properties["userAccountControl"].Value = $userControlValue
        $userEntry.CommitChanges()
        
        # 设置"用户下次登录必须更改密码"：通过设置 pwdLastSet = 0 实现
        if ($mustChangePwd) {
            $userEntry.Properties["pwdLastSet"].Value = 0
            $userEntry.CommitChanges()
            Write-CreateLog "已设置用户下次登录必须更改密码"
        }
        
        foreach ($groupName in $checkedListGroups.CheckedItems) {
            AddUserToGroupInternal -LoginName $loginName -GroupName $groupName
            Write-CreateLog "已将用户 $displayName 添加到组: $groupName"
        }
        
        # 记录最终状态
        $statusMsg = "用户创建成功！显示名: $displayName, 登录名: $loginName@$($txtDomain.Text)"
        if ($mustChangePwd) {
            $statusMsg += " (下次登录需更改密码)"
        }
        if ($passwordNeverExpires) {
            $statusMsg += " (密码永不过期)"
        }
        Write-CreateLog $statusMsg
        
        $txtLastName.Clear(); $txtFirstName.Clear(); $txtDisplayName.Clear(); $txtLoginName.Clear(); $lblLoginStatus.Text = ""
        Load-AllUsers; Load-AllUsersForGroup
        
    } catch { 
        Write-CreateLog "创建用户失败: $($_.Exception.Message)"
    }
}



function Disable-SelectedUser {
    if (-not $global:ValidCredentials) { Write-ManageLog "请先连接AD域"; return }
    if ($listUsers.SelectedItems.Count -eq 0) { Write-ManageLog "请先选择要禁用的用户"; return }
    $selectedItem = $listUsers.SelectedItems[0]; $userData = $selectedItem.Tag
    $displayName = $selectedItem.Text; $loginName = $userData.LoginName
    if ($userData.IsDisabled) { Write-ManageLog "用户 $displayName ($loginName) 已经是禁用状态"; return }
    $result = [System.Windows.Forms.MessageBox]::Show("确定要禁用用户 [$displayName] ($loginName) 吗？", "确认禁用", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Warning)
    if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
        try {
            $userEntry = Get-DirectoryEntryWithCredentials -Path $($userData.DN)
            $userControl = $userEntry.Properties["userAccountControl"].Value
            $userEntry.Properties["userAccountControl"].Value = $userControl -bor 2
            $userEntry.CommitChanges()
            Write-ManageLog "用户 $displayName ($loginName) 已禁用"; $lblActionStatus.Text = "用户已禁用"
            Load-AllUsers; Load-AllUsersForGroup
        } catch { 
            Write-ManageLog "禁用用户失败: $($_.Exception.Message)"; $lblActionStatus.Text = "禁用失败" 
        }
    }
}

function Enable-SelectedUser {
    if (-not $global:ValidCredentials) { Write-ManageLog "请先连接AD域"; return }
    if ($listUsers.SelectedItems.Count -eq 0) { Write-ManageLog "请先选择要启用的用户"; return }
    $selectedItem = $listUsers.SelectedItems[0]; $userData = $selectedItem.Tag
    $displayName = $selectedItem.Text; $loginName = $userData.LoginName
    if (-not $userData.IsDisabled) { Write-ManageLog "用户 $displayName ($loginName) 已经是启用状态"; return }
    $result = [System.Windows.Forms.MessageBox]::Show("确定要启用用户 [$displayName] ($loginName) 吗？", "确认启用", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Question)
    if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
        try {
            $userEntry = Get-DirectoryEntryWithCredentials -Path $($userData.DN)
            $userControl = $userEntry.Properties["userAccountControl"].Value
            $userEntry.Properties["userAccountControl"].Value = $userControl -band (-bnot 2)
            $userEntry.CommitChanges()
            Write-ManageLog "用户 $displayName ($loginName) 已启用"; $lblActionStatus.Text = "用户已启用"
            Load-AllUsers; Load-AllUsersForGroup
        } catch { 
            Write-ManageLog "启用用户失败: $($_.Exception.Message)"; $lblActionStatus.Text = "启用失败" 
        }
    }
}


function Delete-SelectedUser {
    if (-not $global:ValidCredentials) { Write-ManageLog "请先连接AD域"; return }
    if ($listUsers.SelectedItems.Count -eq 0) { Write-ManageLog "请先选择要删除的用户"; return }
    
    $selectedItem = $listUsers.SelectedItems[0]; $userData = $selectedItem.Tag
    $displayName = $selectedItem.Text; $loginName = $userData.LoginName
    $userDN = $userData.DN
    
    $protectedAccounts = @("Administrator", "Guest", "krbtgt", "DefaultAccount", "HelpAssistant", "SUPPORT_388945a0")
    if ($loginName -in $protectedAccounts) {
        Write-ManageLog "无法删除系统保护账户: $loginName"
        [System.Windows.Forms.MessageBox]::Show("无法删除系统保护账户 [$displayName] ($loginName)", "删除失败", "OK", "Error")
        return
    }
    
    $result1 = [System.Windows.Forms.MessageBox]::Show("警告：即将删除用户 [$displayName] ($loginName)`n`n此操作不可恢复！", "第一次确认", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Error)
    if ($result1 -ne [System.Windows.Forms.DialogResult]::Yes) { Write-ManageLog "用户删除已取消"; return }
    
    $result2 = [System.Windows.Forms.MessageBox]::Show("再次确认：真的要删除用户 [$displayName] ($loginName) 吗？", "第二次确认", [System.Windows.Forms.MessageBoxButtons]::YesNo, [System.Windows.Forms.MessageBoxIcon]::Error)
    if ($result2 -ne [System.Windows.Forms.DialogResult]::Yes) { Write-ManageLog "用户删除已取消"; return }
    
    Add-Type -AssemblyName Microsoft.VisualBasic
    $confirmName = [Microsoft.VisualBasic.Interaction]::InputBox("请输入用户登录名 [$loginName] 以确认删除：", "第三次确认", "")
    if ($confirmName -ne $loginName) { 
        Write-ManageLog "用户删除已取消：输入的用户名不匹配"
        [System.Windows.Forms.MessageBox]::Show("输入的用户名不匹配，删除已取消", "取消删除", "OK", "Warning")
        return 
    }
    
    Write-ManageLog "正在删除用户: $displayName ($loginName)"
    Write-ManageLog "用户DN: $userDN"
    
    $domain = $txtDomain.Text.Trim()
    $username = $txtUsername.Text.Trim()
    $password = $txtPassword.Text
    $dc = $global:DomainController
    
    # 方法1：直接删除（不移除保护）
    try {
        Write-ManageLog "尝试方法1: 直接删除..."
        $fullLdapPath = "LDAP://$dc/$userDN"
        $entry = New-Object System.DirectoryServices.DirectoryEntry($fullLdapPath, "$domain\$username", $password)
        $entry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        $entry.DeleteTree()
        $entry.CommitChanges()
        Write-ManageLog "用户 $displayName ($loginName) 已永久删除"
        $lblActionStatus.Text = "用户已删除"
        Load-AllUsers
        Load-AllUsersForGroup
        [System.Windows.Forms.MessageBox]::Show("用户 [$displayName] 已成功删除", "删除完成", "OK", "Information")
        return
    } catch {
        Write-ManageLog "方法1失败: $($_.Exception.Message)"
    }
    
    # 方法2：移除保护后删除
    try {
        Write-ManageLog "尝试方法2: 移除保护后删除..."
        $fullLdapPath = "LDAP://$dc/$userDN"
        $entry = New-Object System.DirectoryServices.DirectoryEntry($fullLdapPath, "$domain\$username", $password)
        $entry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        
        try {
            $entry.Properties["ProtectedFromAccidentalDeletion"].Value = $false
            $entry.CommitChanges()
            Write-ManageLog "已移除防止意外删除保护"
            Start-Sleep -Milliseconds 500
        } catch { Write-ManageLog "移除保护失败或无需移除" }
        
        $entry.DeleteTree()
        $entry.CommitChanges()
        Write-ManageLog "用户 $displayName ($loginName) 已永久删除"
        $lblActionStatus.Text = "用户已删除"
        Load-AllUsers
        Load-AllUsersForGroup
        [System.Windows.Forms.MessageBox]::Show("用户 [$displayName] 已成功删除", "删除完成", "OK", "Information")
        return
    } catch {
        Write-ManageLog "方法2失败: $($_.Exception.Message)"
    }
    
    # 方法3：先禁用再删除
    try {
        Write-ManageLog "尝试方法3: 先禁用再删除..."
        $fullLdapPath = "LDAP://$dc/$userDN"
        $entry = New-Object System.DirectoryServices.DirectoryEntry($fullLdapPath, "$domain\$username", $password)
        $entry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        
        $userControl = $entry.Properties["userAccountControl"].Value
        if (($userControl -band 2) -ne 2) {
            $entry.Properties["userAccountControl"].Value = $userControl -bor 2
            $entry.CommitChanges()
            Write-ManageLog "用户已禁用"
            Start-Sleep -Seconds 1
        }
        
        try {
            $entry.Properties["ProtectedFromAccidentalDeletion"].Value = $false
            $entry.CommitChanges()
        } catch { }
        
        $entry.DeleteTree()
        $entry.CommitChanges()
        Write-ManageLog "用户 $displayName ($loginName) 已永久删除"
        $lblActionStatus.Text = "用户已删除"
        Load-AllUsers
        Load-AllUsersForGroup
        [System.Windows.Forms.MessageBox]::Show("用户 [$displayName] 已成功删除", "删除完成", "OK", "Information")
        return
    } catch {
        Write-ManageLog "方法3失败: $($_.Exception.Message)"
    }
    
    # 方法4：使用ADSI删除
    try {
        Write-ManageLog "尝试方法4: 使用ADSI删除..."
        $adsPath = "LDAP://$userDN"
        $entry = New-Object System.DirectoryServices.DirectoryEntry($adsPath, "$domain\$username", $password)
        $entry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        $entry.DeleteTree()
        $entry.CommitChanges()
        Write-ManageLog "用户 $displayName ($loginName) 已永久删除"
        $lblActionStatus.Text = "用户已删除"
        Load-AllUsers
        Load-AllUsersForGroup
        [System.Windows.Forms.MessageBox]::Show("用户 [$displayName] 已成功删除", "删除完成", "OK", "Information")
        return
    } catch {
        Write-ManageLog "方法4失败: $($_.Exception.Message)"
    }
    
    # 方法5：移除组成员资格后再删除
    try {
        Write-ManageLog "尝试方法5: 移除组成员资格后再删除..."
        $fullLdapPath = "LDAP://$dc/$userDN"
        $entry = New-Object System.DirectoryServices.DirectoryEntry($fullLdapPath, "$domain\$username", $password)
        $entry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        
        # 获取用户所属的所有组
        $searcher = New-Object System.DirectoryServices.DirectorySearcher($entry)
        $searcher.Filter = "(&(objectClass=group)(member=$userDN))"
        $searcher.PropertiesToLoad.Add("distinguishedName")
        $searcher.PropertiesToLoad.Add("name")
        $searcher.PageSize = 1000
        $groups = $searcher.FindAll()
        
        Write-ManageLog "找到 $($groups.Count) 个组，正在移除成员资格..."
        foreach ($group in $groups) {
            $groupDN = $group.Properties["distinguishedName"][0]
            $groupName = $group.Properties["name"][0]
            try {
                $groupEntry = New-Object System.DirectoryServices.DirectoryEntry("LDAP://$dc/$groupDN", "$domain\$username", $password)
                $groupEntry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
                $groupEntry.Properties["member"].Remove($userDN)
                $groupEntry.CommitChanges()
                Write-ManageLog "已从组 $groupName 中移除"
            } catch {
                Write-ManageLog "从组 $groupName 移除失败: $($_.Exception.Message)"
            }
        }
        $searcher.Dispose()
        
        Start-Sleep -Seconds 2
        
        # 移除保护
        try {
            $entry.Properties["ProtectedFromAccidentalDeletion"].Value = $false
            $entry.CommitChanges()
        } catch { }
        
        $entry.DeleteTree()
        $entry.CommitChanges()
        Write-ManageLog "用户 $displayName ($loginName) 已永久删除"
        $lblActionStatus.Text = "用户已删除"
        Load-AllUsers
        Load-AllUsersForGroup
        [System.Windows.Forms.MessageBox]::Show("用户 [$displayName] 已成功删除", "删除完成", "OK", "Information")
        return
    } catch {
        Write-ManageLog "方法5失败: $($_.Exception.Message)"
    }
    
    # 方法6：使用MoveHere移动到废品容器
    try {
        Write-ManageLog "尝试方法6: 移动到废品容器..."
        $fullLdapPath = "LDAP://$dc/$userDN"
        $entry = New-Object System.DirectoryServices.DirectoryEntry($fullLdapPath, "$domain\$username", $password)
        $entry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        
        # 获取父容器
        $parentDN = $userDN -replace 'CN=[^,]+,', ''
        $parentPath = "LDAP://$dc/$parentDN"
        $parentEntry = New-Object System.DirectoryServices.DirectoryEntry($parentPath, "$domain\$username", $password)
        $parentEntry.AuthenticationType = [System.DirectoryServices.AuthenticationTypes]::Secure
        
        # 移动到废品（实际上MoveHere不能直接移到废品，这里尝试重命名）
        $newName = "CN=Deleted_$displayName"
        $entry.Rename($newName)
        $entry.CommitChanges()
        
        Write-ManageLog "用户 $displayName ($loginName) 已重命名"
        $lblActionStatus.Text = "用户已重命名"
        Load-AllUsers
        Load-AllUsersForGroup
        [System.Windows.Forms.MessageBox]::Show("用户 [$displayName] 已重命名（请手动删除）", "操作完成", "OK", "Information")
        return
    } catch {
        Write-ManageLog "方法6失败: $($_.Exception.Message)"
    }
    
    # 所有方法都失败
    Write-ManageLog "所有删除方法都失败，用户 $displayName ($loginName) 无法删除"
    $lblActionStatus.Text = "删除失败"
    [System.Windows.Forms.MessageBox]::Show(
        "删除用户失败！`n`n用户: $displayName ($loginName)`n`n可能的原因：`n1. 当前账号权限不足`n2. 该用户被其他服务使用`n3. 该用户有特殊保护属性`n`n建议：`n1. 使用域管理员账号登录`n2. 在AD用户和计算机中手动删除",
        "删除失败",
        "OK",
        "Error"
    )
}



function Create-ADOU {
    if (-not $global:ValidCredentials) { Write-OULog "请先连接AD域"; return }
    $ouName = $txtOUName.Text.Trim(); $parentPath = $txtOUPath.Text.Trim()
    if (-not $ouName) { Write-OULog "请输入OU名称"; return }
    try {
        $parentEntry = if ($parentPath) { 
            Get-DirectoryEntryWithCredentials -Path $parentPath 
        } else { 
            Get-DirectoryEntryWithCredentials 
        }
        if (-not $parentEntry) { throw "无法获取父级容器" }
        
        $ouEntry = $parentEntry.Children.Add("OU=$ouName", "organizationalUnit")
        $ouEntry.CommitChanges()
        Write-OULog "成功创建OU: $ouName"
        $txtOUName.Clear()
        Load-OrgUnits
        Load-AllContainersForFilter
        Load-AllContainersForCreate
    } catch { 
        Write-OULog "创建OU失败: $($_.Exception.Message)"
    }
}

function Check-LoginNameDuplicate {
    if (-not $global:ValidCredentials) { $lblLoginStatus.Text = "请先连接AD域"; $lblLoginStatus.ForeColor = [System.Drawing.Color]::Orange; return }
    $loginName = $txtLoginName.Text.Trim()
    if (-not $loginName) { $lblLoginStatus.Text = ""; return }
    if (Check-UserExists -LoginName $loginName) { 
        $lblLoginStatus.Text = "✗ 已存在，请修改"
        $lblLoginStatus.ForeColor = [System.Drawing.Color]::Red
    } else { 
        $lblLoginStatus.Text = "✓ 可用"
        $lblLoginStatus.ForeColor = [System.Drawing.Color]::Green
    }
}

function UpdateSelectedUserDisplay {
    if ($listUsers.SelectedItems.Count -gt 0) {
        $selectedItem = $listUsers.SelectedItems[0]; $userData = $selectedItem.Tag
        $statusText = if ($userData.IsDisabled) { "（已禁用）" } else { "（已启用）" }
        $lblSelectedUser.Text = "当前选中：$($selectedItem.Text) / $($userData.LoginName) $statusText"; $lblActionStatus.Text = ""
    } else { $lblSelectedUser.Text = "当前选中：无" }
}

# 事件绑定
$btnConnect.Add_Click({ Connect-ADDomain })
$btnLogout.Add_Click({ Logout-AD })
$btnTest.Add_Click({
    if (Test-ADConnectivity) { [System.Windows.Forms.MessageBox]::Show("AD域网络连通性正常！", "测试结果", "OK", "Information") }
    else { [System.Windows.Forms.MessageBox]::Show("无法连接到AD域，请检查网络和域名！", "测试结果", "OK", "Error") }
})
$btnGeneratePwd.Add_Click({ $txtInitPwd.Text = Generate-RandomPassword; Write-CreateLog "已生成随机密码" })
$btnCheckLogin.Add_Click({ Check-LoginNameDuplicate })
$btnCreateUser.Add_Click({ Create-ADUser })
$btnSelectCsv.Add_Click({ Select-CSVFile })
$btnBatchImport.Add_Click({ Import-CSVUsers })
$btnDownloadTemplate.Add_Click({ Download-CSVTemplates })
$btnCreateGroup.Add_Click({ Create-ADGroup })
$btnRefreshContainers.Add_Click({ Load-AllContainersForCreate })
$btnAddToGroup.Add_Click({ Add-UsersToMultipleGroups })
$btnCreateOU.Add_Click({ Create-ADOU })
$btnRefreshOU.Add_Click({ Load-OrgUnits })
$btnRefreshUsers.Add_Click({ Load-AllUsers })
$btnSearch.Add_Click({ Search-Users })
$btnDisableUser.Add_Click({ Disable-SelectedUser })
$btnEnableUser.Add_Click({ Enable-SelectedUser })
$btnDeleteUser.Add_Click({ Delete-SelectedUser })
$btnResetPassword.Add_Click({ Reset-UserPassword })

$btnLoadUsersByOU.Add_Click({ Load-UsersBySelectedContainer })
$btnUserSearchAdd.Add_Click({ Search-UsersInGroupAdd })
$btnRefreshUsersListAdd.Add_Click({ Load-AllUsersForGroup; $lblAddStatus.Text = "" })
$btnGroupSearchAdd.Add_Click({ Search-GroupsInGroupAdd })
$btnRefreshGroupsListAdd.Add_Click({ Load-AllGroupsForGroup })

$btnRefreshGroupsRemove.Add_Click({ Load-AllGroupsForRemove })
$btnLoadGroupMembers.Add_Click({ LoadGroupMembers })
$btnRemoveFromGroup.Add_Click({ RemoveSelectedUsersFromGroup })
$cmbGroupsToRemove.Add_SelectedIndexChanged({ if ($cmbGroupsToRemove.SelectedItem) { $checkedListGroupMembers.Items.Clear(); $lblRemoveStatus.Text = "请点击【加载组成员】" } })

$listUsers.Add_SelectedIndexChanged({ UpdateSelectedUserDisplay })
$txtLoginName.Add_TextChanged({ Check-LoginNameDuplicate })
$txtSearch.Add_KeyPress({ if ($_.KeyChar -eq [char]13) { Search-Users } })
$txtUserSearchAdd.Add_KeyPress({ if ($_.KeyChar -eq [char]13) { Search-UsersInGroupAdd } })
$txtGroupSearchAdd.Add_KeyPress({ if ($_.KeyChar -eq [char]13) { Search-GroupsInGroupAdd } })

$txtLastName.Add_TextChanged({ Update-DisplayName })
$txtFirstName.Add_TextChanged({ Update-DisplayName })

Write-CreateLog "AD域管理工具已启动"
Write-CreateLog "请先输入正确的域账号和密码，然后点击【连接域控】"

$form.ShowDialog() | Out-Null