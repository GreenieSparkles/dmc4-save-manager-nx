# DMC4 (devilmc-nx) 存档管理器 - Windows PowerShell + WinForms 版
# 直接读写 savegame.txt，不依赖浏览器。

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:TRBASE = 0x3740   # 槽位记录起点（trailer 在开头，0xC0 字节；后面 0xF28 字节数据）
$script:TRLEN = 0xC0
$script:REC  = 0xFE8
$script:COUNT = 16
$script:EXPECTED = 79312

$script:path = $null
$script:orig = $null
$script:cur = $null
$script:backedUp = $false
$script:backupRoot = 'F:\save-backups\devilmc-nx'
$script:cfgDir = Join-Path $env:APPDATA 'dmc4_save_manager'
$script:cfgFile = Join-Path $script:cfgDir 'config.ini'
$script:saveDrive = 'F:'
if (Test-Path -LiteralPath $script:cfgFile) {
  try {
    foreach ($ln in Get-Content -LiteralPath $script:cfgFile -ErrorAction SilentlyContinue) {
      if ($ln -match '^\s*drive\s*=\s*([A-Za-z]):?\s*$') { $script:saveDrive = $Matches[1].ToUpper() + ':' }
    }
  } catch {}
}
function Save-Config {
  try {
    if (-not (Test-Path -LiteralPath $script:cfgDir)) { New-Item -ItemType Directory -Path $script:cfgDir -Force | Out-Null }
    [System.IO.File]::WriteAllText($script:cfgFile, 'drive=' + $script:saveDrive, [System.Text.Encoding]::ASCII)
  } catch {}
}
function Normalize-Drive([string]$txt) {
  $s = ([string]$txt).Trim().TrimEnd('\').TrimEnd('/').Trim()
  if ($s -match '^[A-Za-z]$') { $s = $s.ToUpper() + ':' }
  elseif ($s -match '^[A-Za-z]:$') { $s = $s.ToUpper() }
  else { return $null }
  return $s
}
function Find-SaveOnDrive([string]$drv) {
  $d = ([string]$drv).Trim().TrimEnd('\')
  if ($d -notmatch '^[A-Za-z]:$') { return $null }
  $root = $d + '\switch\devilmc-nx\renut'
  if (-not (Test-Path -LiteralPath $root)) { return $null }
  $f = Get-ChildItem -LiteralPath $root -Recurse -Filter 'savegame.txt' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match '434307DF' } | Select-Object -First 1
  if ($f) { return $f.FullName }
  return $null
}

function Get-SlotInfo([byte[]]$b, [int]$i) {
  $o = $script:TRBASE + $i * $script:REC     # trailer（时间/统计）在最前，后面是数据
  $da = $o + $script:TRLEN
  $de = [Math]::Min($da + 0xF28, $b.Length)
  $nz = 0
  if ($de -gt $da) { for ($k = $da; $k -lt $de; $k++) { if ($b[$k] -ne 0) { $nz++ } } }
  $t = $null
  $to = $o
  if ($to + 16 -le $b.Length) {
    try {
      $t = [pscustomobject]@{
        Year = ([int]$b[$to] -shl 8) -bor [int]$b[$to+1]
        Month = ([int]$b[$to+2] -shl 8) -bor [int]$b[$to+3]
        Weekday = ([int]$b[$to+4] -shl 8) -bor [int]$b[$to+5]
        Day = ([int]$b[$to+6] -shl 8) -bor [int]$b[$to+7]
        Hour = ([int]$b[$to+8] -shl 8) -bor [int]$b[$to+9]
        Minute = ([int]$b[$to+10] -shl 8) -bor [int]$b[$to+11]
        Second = ([int]$b[$to+12] -shl 8) -bor [int]$b[$to+13]
        Ms = ([int]$b[$to+14] -shl 8) -bor [int]$b[$to+15]
      }
    } catch { $t = $null }
  }
  $bad = ($nz -gt 0) -and (-not $t -or $t.Year -lt 2000)
  [pscustomobject]@{ Offset = $o; NonZero = $nz; Empty = ($nz -eq 0); Bad = $bad; Time = $t }
}

function Format-SlotTime($t) {
  if (-not $t) { return @{ Local = '—'; Utc = '—' } }
  try {
    $utc = [datetime]::new([int]$t.Year, [int]$t.Month, [int]$t.Day, [int]$t.Hour, [int]$t.Minute, [int]$t.Second, [DateTimeKind]::Utc)
    $local = $utc.AddHours(8)
    return @{
      Local = $local.ToString('yyyy/MM/dd HH:mm:ss') + '.' + ([int]$t.Ms).ToString('000')
      Utc   = $utc.ToString('yyyy/MM/dd HH:mm:ss') + '.' + ([int]$t.Ms).ToString('000')
    }
  } catch { return @{ Local = '—'; Utc = '—' } }
}

function Set-Status([string]$s) { $script:lblStatus.Text = $s }
function Is-Modified {
  if (-not $script:cur -or -not $script:orig) { return $false }
  if ($script:cur.Length -ne $script:orig.Length) { return $true }
  for ($i = 0; $i -lt $script:cur.Length; $i++) { if ($script:cur[$i] -ne $script:orig[$i]) { return $true } }
  return $false
}
function Update-List {
  $script:lv.BeginUpdate()
  $script:lv.Items.Clear()
  for ($i = 0; $i -lt $script:COUNT; $i++) {
    $info = Get-SlotInfo $script:cur $i
    if (-not $info) { continue }
    $fmt = Format-SlotTime $info.Time
    $item = New-Object System.Windows.Forms.ListViewItem(($i + 1).ToString())
    $st = if ($info.Empty) { '空' } elseif ($info.Bad) { '异常(缺头部)' } else { '有存档' }
    [void]$item.SubItems.Add($st)
    [void]$item.SubItems.Add($(if ($info.Empty) { '—' } else { $fmt.Local }))
    [void]$item.SubItems.Add($(if ($info.Empty) { '—' } else { $fmt.Utc }))
    [void]$item.SubItems.Add($info.NonZero.ToString())
    [void]$item.SubItems.Add(('0x{0:X}' -f $info.Offset))
    $item.Tag = $i
    [void]$script:lv.Items.Add($item)
  }
  $script:lv.EndUpdate()
  $used = 0
  for ($i = 0; $i -lt $script:COUNT; $i++) { $x = Get-SlotInfo $script:cur $i; if ($x -and -not $x.Empty) { $used++ } }
  $mod = Is-Modified
  $script:lblFile.Text = '文件：' + $script:path + '　（' + $script:cur.Length + ' 字节）　已用 ' + $used + ' / ' + $script:COUNT + ' 槽　' + $(if ($mod) { '【已修改，未保存】' } else { '【未修改】' })
}
function Backup-Save {
  if (-not (Test-Path -LiteralPath $script:backupRoot)) { New-Item -ItemType Directory -Path $script:backupRoot -Force | Out-Null }
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $zip = Join-Path $script:backupRoot ("dmc4-save_$stamp.zip")
  $tmp = Join-Path $env:TEMP ("dmc4bk_" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tmp -Force | Out-Null
  Copy-Item -LiteralPath $script:path -Destination (Join-Path $tmp 'savegame.txt') -Force
  $saveDir = Split-Path -Parent $script:path          # ...\DevilMayCry4
  $slotDir = Split-Path -Parent $saveDir              # ...\00000001
  $titleDir = Split-Path -Parent $slotDir             # ...\434307DF
  $hdr = Join-Path $titleDir ('Headers\' + (Split-Path -Leaf $slotDir) + '\' + (Split-Path -Leaf $saveDir) + '.header')
  if (Test-Path -LiteralPath $hdr) { Copy-Item -LiteralPath $hdr -Destination (Join-Path $tmp (Split-Path -Leaf $hdr)) -Force }
  Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip -Force
  Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
  return $zip
}
function Load-SavePath([string]$p) {
  $bytes = [System.IO.File]::ReadAllBytes($p)
  $script:path = $p
  $script:orig = [byte[]]$bytes.Clone()
  $script:cur = [byte[]]$bytes.Clone()
  $script:backedUp = $false
  Update-List
  Set-Status ('已载入：' + $p)
}
function Save-SaveFile {
  if (-not $script:path) { return }
  if (-not (Is-Modified)) { Set-Status '没有需要保存的修改'; return }
  if (-not $script:backedUp) {
    $zip = Backup-Save
    $script:backedUp = $true
    Set-Status ('保存前已自动备份：' + $zip)
  }
  [System.IO.File]::WriteAllBytes($script:path, $script:cur)
  $script:orig = [byte[]]$script:cur.Clone()
  Update-List
  Set-Status ('已写回：' + $script:path)
}
function Get-SelectedSlot {
  if ($script:lv.SelectedItems.Count -lt 1) { [System.Windows.Forms.MessageBox]::Show('请先在列表里选中一个槽位。', 'DMC4 存档管理器') | Out-Null; return -1 }
  return [int]$script:lv.SelectedItems[0].Tag
}
function Show-InputBox([string]$title, [string]$prompt, [string]$default) {
  $f = New-Object System.Windows.Forms.Form
  $f.Text = $title; $f.ClientSize = New-Object System.Drawing.Size(420, 130); $f.StartPosition = 'CenterParent'
  $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
  $l = New-Object System.Windows.Forms.Label; $l.Text = $prompt; $l.Location = New-Object System.Drawing.Point(12, 12); $l.AutoSize = $true; $f.Controls.Add($l)
  $tb = New-Object System.Windows.Forms.TextBox; $tb.Location = New-Object System.Drawing.Point(12, 36); $tb.Width = 396; $tb.Text = $default; $f.Controls.Add($tb)
  $ok = New-Object System.Windows.Forms.Button; $ok.Text = '确定'; $ok.Location = New-Object System.Drawing.Point(240, 80); $ok.DialogResult = 'OK'; $f.AcceptButton = $ok; $f.Controls.Add($ok)
  $ca = New-Object System.Windows.Forms.Button; $ca.Text = '取消'; $ca.Location = New-Object System.Drawing.Point(328, 80); $ca.DialogResult = 'Cancel'; $f.CancelButton = $ca; $f.Controls.Add($ca)
  $r = $f.ShowDialog()
  $v = $tb.Text
  $f.Dispose()
  if ($r -eq 'OK') { return $v } else { return $null }
}

function New-LinkLabel([string]$text, [string]$url, [int]$x, [int]$y) {
  $ll = New-Object System.Windows.Forms.LinkLabel
  $ll.Text = $text; $ll.AutoSize = $true
  $ll.Location = New-Object System.Drawing.Point($x, $y)
  [void]$ll.Links.Add(0, $text.Length, $url)
  $ll.Add_LinkClicked({ param($s, $e); try { [System.Diagnostics.Process]::Start([string]$e.Link.LinkData) | Out-Null } catch {} })
  return $ll
}
function Show-TextDialog([string]$title, [string]$text) {
  $f = New-Object System.Windows.Forms.Form
  $f.Text = $title
  $f.ClientSize = New-Object System.Drawing.Size(780, 560)
  $f.StartPosition = 'CenterParent'
  $f.MinimizeBox = $false
  $tb = New-Object System.Windows.Forms.TextBox
  $tb.Multiline = $true; $tb.ReadOnly = $true; $tb.ScrollBars = 'Vertical'
  $tb.Location = New-Object System.Drawing.Point(12, 12)
  $tb.Size = New-Object System.Drawing.Size(756, 490)
  $tb.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 10)
  $text = ([string]$text) -replace "`r`n", "`n" -replace "`n", "`r`n"
  $tb.Text = $text
  $f.Controls.Add($tb)
  $ok = New-Object System.Windows.Forms.Button
  $ok.Text = '关闭'; $ok.Location = New-Object System.Drawing.Point(680, 514); $ok.Size = New-Object System.Drawing.Size(88, 30)
  $ok.DialogResult = 'OK'; $f.AcceptButton = $ok; $f.CancelButton = $ok
  $f.Controls.Add($ok)
  [void]$f.ShowDialog()
  $f.Dispose()
}
function Show-MoreInfoDialog {
  $f = New-Object System.Windows.Forms.Form
  $f.Text = '更多信息'
  $f.ClientSize = New-Object System.Drawing.Size(720, 280)
  $f.StartPosition = 'CenterParent'
  $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
  $labs = @(
    @('原游戏项目：', 'https://github.com/jetstrike94/devilmc-nx'),
    @('我的 B 站主页：', 'https://space.bilibili.com/122607497'),
    @('我的 GitHub 主页：', 'https://github.com/GreenieSparkles')
  )
  $y = 20
  foreach ($it in $labs) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $it[0]; $l.AutoSize = $true; $l.Location = New-Object System.Drawing.Point(16, $y)
    $f.Controls.Add($l)
    $ll = New-LinkLabel $it[1] $it[1] 150 $y
    $f.Controls.Add($ll)
    $y += 40
  }
  $lq = New-Object System.Windows.Forms.Label
  $lq.Text = '我的 QQ 群：'; $lq.AutoSize = $true; $lq.Location = New-Object System.Drawing.Point(16, $y)
  $f.Controls.Add($lq)
  $lq2 = New-Object System.Windows.Forms.Label
  $lq2.Text = '1107681958（第二代掌机主机游戏机广场舞AI八卦搬史考学考研考编综合学习病友群）'
  $lq2.AutoSize = $false; $lq2.Size = New-Object System.Drawing.Size(540, 40)
  $lq2.Location = New-Object System.Drawing.Point(150, $y)
  $f.Controls.Add($lq2)
  $ok = New-Object System.Windows.Forms.Button
  $ok.Text = '关闭'; $ok.Location = New-Object System.Drawing.Point(620, 236); $ok.Size = New-Object System.Drawing.Size(84, 28)
  $ok.DialogResult = 'OK'; $f.AcceptButton = $ok; $f.CancelButton = $ok
  $f.Controls.Add($ok)
  [void]$f.ShowDialog()
  $f.Dispose()
}

$script:helpText = @'
【说明】

原游戏项目：https://github.com/jetstrike94/devilmc-nx （鬼泣4 Switch 移植版 1.0）
该项目中文整合包资源由我（一个没有人看的UP主）提供。
由于该 1.0 版本有存档 bug，因此开发此工具。

本工具的功能：
- 查看 16 个存档槽位（状态、保存时间、偏移）
- 删除存档（把所选槽位清空成空槽）
- 备份存档（ZIP）与从备份还原
- 撤销修改 / 保存修改

说明：原版 1.0 无法覆盖已有存档，只能在空槽新建；把旧槽删除成空槽后，就可以继续在空槽存档。
注意：复制槽位、修改时间功能因之前会导致存档异常，已移除。

危险操作提醒：修改前请先备份；修改时游戏必须退出；若游戏显示异常，用备份还原。

本工具不包含任何游戏文件（不含游戏本体、游戏存档等）。
原项目 devilmc-nx 1.0 存在存档问题（游戏内无法覆盖已有存档，只能在空槽新建）。
本工具将在原项目更新并修复存档问题后停止更新，届时请使用原项目。
本工具使用 AI 工具辅助开发（DeepSeek-V4.1-Flash）。
'@

$script:tutorialText = @'
【使用教程】

原游戏项目：https://github.com/jetstrike94/devilmc-nx

1. 先退出游戏。
2. 建议先备份：点“备份存档(ZIP)”，备份保存在 F:\save-backups\devilmc-nx\。
3. 工具默认会自动定位存档：
   F:\switch\devilmc-nx\renut\<用户>\434307DF\00000001\DevilMayCry4\savegame.txt
   找不到就点“打开存档…”。
4. 列表里的 1–16 是 16 个存档槽，状态可能是：
   有存档 / 空 / 异常(缺头部)
5. 选中一个槽，点“删除所选槽（清空）”——该槽会变成空槽。
   这一步用来绕过 1.0 版“无法覆盖存档”的 bug：空槽才能新建存档。
6. 点“保存修改”写回原文件；保存前会自动备份一次。
7. 读档异常时，用“从备份还原…”恢复（.zip 或 savegame.txt 均可）。
8. 工具只做“删除槽位”这一种修改；之前的复制/改时间功能已移除。

提示：修改时游戏必须退出。出问题先用备份还原。
'@

# ---------------- UI ----------------
function New-FlatButton([string]$text, [int]$x, [int]$y, [int]$w, [int]$h, [string]$bg, [string]$fg) {
  $b = New-Object System.Windows.Forms.Button
  $b.Text = $text
  $b.Location = New-Object System.Drawing.Point($x, $y)
  $b.Size = New-Object System.Drawing.Size($w, $h)
  $b.FlatStyle = 'Flat'
  $b.FlatAppearance.BorderSize = 0
  $b.BackColor = [System.Drawing.ColorTranslator]::FromHtml($bg)
  $b.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($fg)
  $b.Cursor = [System.Windows.Forms.Cursors]::Hand
  return $b
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'DMC4 存档管理器 1.5（devilmc-nx / reNut）'
$form.ClientSize = New-Object System.Drawing.Size(1000, 640)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9.5)
$form.BackColor = [System.Drawing.Color]::FromArgb(244, 247, 252)
$form.MaximizeBox = $false
$form.FormBorderStyle = 'FixedSingle'

# 顶部标题栏
$header = New-Object System.Windows.Forms.Panel
$header.Location = New-Object System.Drawing.Point(0, 0)
$header.Size = New-Object System.Drawing.Size(1000, 64)
$header.BackColor = [System.Drawing.Color]::FromArgb(31, 58, 95)
$form.Controls.Add($header)
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = 'DMC4 存档管理器'
$lblTitle.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 15, [System.Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = [System.Drawing.Color]::White
$lblTitle.AutoSize = $true
$lblTitle.Location = New-Object System.Drawing.Point(16, 6)
$header.Controls.Add($lblTitle)
$lblSub = New-Object System.Windows.Forms.Label
$lblSub.Text = '鬼泣4 Switch 移植版 1.0（原游戏项目：jetstrike94/devilmc-nx） · 作者：一个没有人看的UP主（Greenie Sparkles）'
$lblSub.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
$lblSub.ForeColor = [System.Drawing.Color]::FromArgb(205, 220, 240)
$lblSub.AutoSize = $false
$lblSub.Size = New-Object System.Drawing.Size(960, 22)
$lblSub.Location = New-Object System.Drawing.Point(18, 36)
$header.Controls.Add($lblSub)

# 存档文件区
$grpFile = New-Object System.Windows.Forms.GroupBox
$grpFile.Text = '存档文件'
$grpFile.Location = New-Object System.Drawing.Point(14, 72)
$grpFile.Size = New-Object System.Drawing.Size(972, 176)
$grpFile.BackColor = $form.BackColor
$form.Controls.Add($grpFile)

$script:lblFile = New-Object System.Windows.Forms.Label
$script:lblFile.Location = New-Object System.Drawing.Point(12, 22)
$script:lblFile.Size = New-Object System.Drawing.Size(946, 22)
$script:lblFile.Text = '尚未载入存档'
$grpFile.Controls.Add($script:lblFile)

$script:lblWarn = New-Object System.Windows.Forms.Label
$script:lblWarn.Location = New-Object System.Drawing.Point(12, 46)
$script:lblWarn.Size = New-Object System.Drawing.Size(946, 38)
$script:lblWarn.AutoSize = $false
$script:lblWarn.ForeColor = [System.Drawing.Color]::FromArgb(170, 80, 0)
$script:lblWarn.Text = "提示：修改前先备份（备份存档(ZIP)）；游戏要先退出；保存时会自动再备份一次。`r`n本工具只保留「删除存档（清空槽位）」；复制/改时间功能因之前会导致存档异常，已移除。"
$grpFile.Controls.Add($script:lblWarn)

$btnOpen = New-FlatButton '打开存档…' 12 88 90 26 '#E4EBF5' '#1F2A44'
$btnReload = New-FlatButton '重新载入' 108 88 80 26 '#E4EBF5' '#1F2A44'
$btnBackup = New-FlatButton '备份存档(ZIP)' 194 88 110 26 '#E4EBF5' '#1F2A44'
$btnRestore = New-FlatButton '从备份还原…' 310 88 110 26 '#E4EBF5' '#1F2A44'
$grpFile.Controls.AddRange(@($btnOpen, $btnReload, $btnBackup, $btnRestore))

$lblDrive = New-Object System.Windows.Forms.Label
$lblDrive.Text = '存档盘符（可手输）：'; $lblDrive.AutoSize = $true
$lblDrive.Location = New-Object System.Drawing.Point(12, 124)
$grpFile.Controls.Add($lblDrive)
$cbDrive = New-Object System.Windows.Forms.ComboBox
$cbDrive.Location = New-Object System.Drawing.Point(168, 120)
$cbDrive.Size = New-Object System.Drawing.Size(80, 26)
$cbDrive.DropDownStyle = 'DropDown'
$cbDrive.MaxDropDownItems = 12
$grpFile.Controls.Add($cbDrive)
$btnScan = New-FlatButton '扫描并载入' 254 120 100 26 '#2E5FA3' '#FFFFFF'
$grpFile.Controls.Add($btnScan)
$lblDriveHint = New-Object System.Windows.Forms.Label
$lblDriveHint.Text = '找不到存档时可切换/输入盘符后重新扫描（默认 F:）'
$lblDriveHint.AutoSize = $true
$lblDriveHint.ForeColor = [System.Drawing.Color]::FromArgb(110, 120, 140)
$lblDriveHint.Location = New-Object System.Drawing.Point(368, 124)
$grpFile.Controls.Add($lblDriveHint)

# 槽位区
$grpSlots = New-Object System.Windows.Forms.GroupBox
$grpSlots.Text = '存档槽位（1–16）'
$grpSlots.Location = New-Object System.Drawing.Point(14, 254)
$grpSlots.Size = New-Object System.Drawing.Size(972, 280)
$grpSlots.BackColor = $form.BackColor
$form.Controls.Add($grpSlots)

$script:lv = New-Object System.Windows.Forms.ListView
$script:lv.Location = New-Object System.Drawing.Point(12, 24)
$script:lv.Size = New-Object System.Drawing.Size(946, 232)
$script:lv.View = 'Details'
$script:lv.FullRowSelect = $true
$script:lv.GridLines = $true
$script:lv.MultiSelect = $false
$script:lv.HideSelection = $false
$script:lv.BorderStyle = 'FixedSingle'
$script:lv.BackColor = [System.Drawing.Color]::White
$script:lv.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9.5)
foreach ($col in @(@('槽', 44), @('状态', 110), @('保存时间（本地 UTC+8）', 190), @('保存时间（UTC）', 190), @('非零字节', 80), @('偏移', 90))) {
  $c = New-Object System.Windows.Forms.ColumnHeader
  $c.Text = $col[0]; $c.Width = $col[1]
  [void]$script:lv.Columns.Add($c)
}
$grpSlots.Controls.Add($script:lv)

# 底部操作按钮
$btnClear = New-FlatButton '删除所选槽（清空）' 14 542 160 32 '#B03A2E' '#FFFFFF'
$btnUndo = New-FlatButton '撤销所有修改' 182 542 110 32 '#E4EBF5' '#1F2A44'
$btnSave = New-FlatButton '保存修改' 300 542 100 32 '#2E5FA3' '#FFFFFF'
$btnHelp = New-FlatButton '说明' 700 542 78 32 '#E4EBF5' '#1F2A44'
$btnTutorial = New-FlatButton '教程' 786 542 78 32 '#E4EBF5' '#1F2A44'
$btnMore = New-FlatButton '更多信息' 872 542 104 32 '#6B7C93' '#FFFFFF'
$form.Controls.AddRange(@($btnClear, $btnUndo, $btnSave, $btnHelp, $btnTutorial, $btnMore))

$script:lblStatus = New-Object System.Windows.Forms.Label
$script:lblStatus.Location = New-Object System.Drawing.Point(16, 584)
$script:lblStatus.Size = New-Object System.Drawing.Size(968, 44)
$script:lblStatus.Text = '就绪'
$script:lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(60, 72, 96)
$form.Controls.Add($script:lblStatus)

# ---------------- events ----------------
$btnOpen.Add_Click({
  $ofd = New-Object System.Windows.Forms.OpenFileDialog
  $ofd.Filter = 'savegame.txt|savegame.txt|所有文件|*.*'
  $ofd.Title = '选择 savegame.txt'
  if ($script:path) { $ofd.InitialDirectory = Split-Path -Parent $script:path }
  if ($ofd.ShowDialog() -eq 'OK') {
    try { Load-SavePath $ofd.FileName }
    catch { [System.Windows.Forms.MessageBox]::Show('载入失败：' + $_.Exception.Message) | Out-Null }
  }
})
$btnReload.Add_Click({ if ($script:path) { try { Load-SavePath $script:path } catch { [System.Windows.Forms.MessageBox]::Show('载入失败：' + $_.Exception.Message) | Out-Null } } })
$cbDrive.Add_TextChanged({
  $d = Normalize-Drive $cbDrive.Text
  if ($d) { $script:saveDrive = $d; Save-Config }
})
$btnScan.Add_Click({
  $d = Normalize-Drive $cbDrive.Text
  if (-not $d) {
    [System.Windows.Forms.MessageBox]::Show('请输入盘符，例如 F: 或 G:\（也可以从下拉列表中选择）。') | Out-Null
    return
  }
  $script:saveDrive = $d
  $cbDrive.Text = $d
  Save-Config
  $f = Find-SaveOnDrive $script:saveDrive
  if ($f) {
    try { Load-SavePath $f } catch { [System.Windows.Forms.MessageBox]::Show('载入失败：' + $_.Exception.Message) | Out-Null }
  } else {
    [System.Windows.Forms.MessageBox]::Show(('在 ' + $script:saveDrive + ' 下没有找到 devilmc-nx 的 savegame.txt。')) | Out-Null
  }
})
$btnBackup.Add_Click({
  if (-not $script:path) { [System.Windows.Forms.MessageBox]::Show('请先载入存档') | Out-Null; return }
  try { $z = Backup-Save; Set-Status ('已备份：' + $z) } catch { [System.Windows.Forms.MessageBox]::Show('备份失败：' + $_.Exception.Message) | Out-Null }
})
$btnRestore.Add_Click({
  $ofd = New-Object System.Windows.Forms.OpenFileDialog
  $ofd.Filter = '备份/存档 (savegame.txt; *.zip)|savegame.txt;*.zip|所有文件|*.*'
  $ofd.Title = '选择 savegame.txt 或备份 ZIP'
  if (Test-Path -LiteralPath $script:backupRoot) { $ofd.InitialDirectory = $script:backupRoot }
  if ($ofd.ShowDialog() -eq 'OK') {
    try {
      $f = $ofd.FileName
      if ([System.IO.Path]::GetExtension($f).ToLower() -eq '.zip') {
        $tmp = Join-Path $env:TEMP ('dmc4rs_' + [guid]::NewGuid().ToString('N'))
        Expand-Archive -LiteralPath $f -DestinationPath $tmp -Force
        $g = Get-ChildItem -LiteralPath $tmp -Recurse -Filter 'savegame.txt' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $g) { throw 'ZIP 里没有 savegame.txt' }
        $bytes = [System.IO.File]::ReadAllBytes($g.FullName)
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
      } else {
        $bytes = [System.IO.File]::ReadAllBytes($f)
      }
      if (-not $script:path) { throw '请先打开存档文件确定目标位置' }
      $script:cur = [byte[]]$bytes.Clone()
      Update-List
      Set-Status ('已从备份载入到内存（' + $f + '），点“保存修改”写回。')
    } catch { [System.Windows.Forms.MessageBox]::Show('还原失败：' + $_.Exception.Message) | Out-Null }
  }
})
$btnHelp.Add_Click({ Show-TextDialog '说明' $script:helpText })
$btnTutorial.Add_Click({ Show-TextDialog '教程' $script:tutorialText })
$btnMore.Add_Click({ Show-MoreInfoDialog })
$btnUndo.Add_Click({
  if (-not $script:orig) { return }
  if ([System.Windows.Forms.MessageBox]::Show('撤销所有修改，恢复到上次载入/保存的内容？', '撤销', 'YesNo', 'Question') -eq 'Yes') {
    $script:cur = [byte[]]$script:orig.Clone()
    Update-List
    Set-Status '已撤销修改'
  }
})
$btnClear.Add_Click({
  $i = Get-SelectedSlot; if ($i -lt 0) { return }
  $info = Get-SlotInfo $script:cur $i
  if ($info.Empty) { [System.Windows.Forms.MessageBox]::Show('这个槽已经是空的。') | Out-Null; return }
  if ([System.Windows.Forms.MessageBox]::Show(('删除 ' + ($i + 1) + ' 号槽？该槽会变成空槽（整条 0xFE8 记录清零）。'), '删除存档', 'YesNo', 'Warning') -eq 'Yes') {
    $s = $script:TRBASE + $i * $script:REC
    $e = [Math]::Min($s + $script:REC, $script:cur.Length)
    for ($k = $s; $k -lt $e; $k++) { $script:cur[$k] = 0 }
    Update-List
    Set-Status ('已删除 ' + ($i + 1) + ' 号槽（尚未写入文件，点“保存修改”）')
  }
})
$btnSave.Add_Click({
  if (-not $script:path) { [System.Windows.Forms.MessageBox]::Show('请先载入存档') | Out-Null; return }
  if (-not (Is-Modified)) { Set-Status '没有需要保存的修改'; return }
  if ([System.Windows.Forms.MessageBox]::Show('写回原文件？游戏必须已退出。保存前会自动备份一次。', '保存修改', 'YesNo', 'Question') -ne 'Yes') { return }
  try { Save-SaveFile } catch { [System.Windows.Forms.MessageBox]::Show('保存失败：' + $_.Exception.Message) | Out-Null }
})

# ---------------- 启动：自动寻找存档（盘符可配置，默认 F:） ----------------
$drives = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[A-Za-z]$' } | ForEach-Object { $_.Name.ToUpper() + ':' })
if ($drives.Count -eq 0) { $drives = @('F:') }
if ($drives -notcontains $script:saveDrive) { $drives += $script:saveDrive }
$cbDrive.Items.Clear()
foreach ($d in $drives) { [void]$cbDrive.Items.Add($d) }
$cbDrive.SelectedItem = $script:saveDrive
if ($cbDrive.SelectedItem -eq $null) { $cbDrive.SelectedIndex = 0; $script:saveDrive = [string]$cbDrive.SelectedItem }
$cbDrive.Text = $script:saveDrive
$auto = Find-SaveOnDrive $script:saveDrive
if ($auto) {
  try { Load-SavePath $auto } catch { Set-Status ('自动载入失败：' + $_.Exception.Message) }
} else {
  Set-Status ('未在 ' + $script:saveDrive + ' 找到 switch\devilmc-nx\renut\...\savegame.txt；可切换盘符后点「扫描并载入」，或点「打开存档…」。')
}

[void]$form.ShowDialog()
