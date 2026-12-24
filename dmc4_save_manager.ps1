# DMC4 (devilmc-nx) save manager - Windows PowerShell + WinForms (bilingual zh/en)
# 直接读写 savegame.txt，不依赖浏览器。

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$script:TRBASE = 0x3740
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
$script:uiLang = 'zh'

if (Test-Path -LiteralPath $script:cfgFile) {
  try {
    foreach ($ln in Get-Content -LiteralPath $script:cfgFile -ErrorAction SilentlyContinue) {
      if ($ln -match '^\s*drive\s*=\s*([A-Za-z]):?\s*$') { $script:saveDrive = $Matches[1].ToUpper() + ':' }
      elseif ($ln -match '^\s*language\s*=\s*(zh|en)\s*$') { $script:uiLang = $Matches[1].ToLower() }
    }
  } catch {}
}

# ================= 语言表（zh / en） =================
$script:LangZhText = @'
# DMC4 存档管理器 1.5 文本表（简体中文）
# 翻译说明：
# 1. 复制本文件为 dmc4_lang_en.txt
# 2. 只翻译每个 [key] 下面的内容，[key] 本身不要改
# 3. 保留占位符 {0} {1} {2} {3} {4}（顺序可调）
# 4. 一个 key 下面可以有多行（如 help.text / tutorial.text），原样翻译即可
# 5. 以 # 开头的行是注释，不会显示

[ui.windowTitle]
DMC4 存档管理器 1.6（devilmc-nx / reNut）

[ui.title]
DMC4 存档管理器

[ui.subtitle]
鬼泣4 Switch 移植版 1.0（原游戏项目：jetstrike94/devilmc-nx） · 作者：一个没有人看的UP主（Greenie Sparkles）

[ui.language]
语言：

[ui.groupFile]
存档文件

[ui.groupSlots]
存档槽位（1–16）

[ui.lblFileNotLoaded]
尚未载入存档

[ui.lblFileStatus]
文件：{0}　（{1} 字节）　已用 {2} / {3} 槽　{4}

[ui.modified]
【已修改，未保存】

[ui.unmodified]
【未修改】

[ui.warn]
提示：修改前先备份（备份存档(ZIP)）；游戏要先退出；保存时会自动再备份一次。
本工具只保留「删除存档（清空槽位）」；复制/改时间功能因之前会导致存档异常，已移除。

[ui.btnOpen]
打开存档…

[ui.btnReload]
重新载入

[ui.btnBackup]
备份存档(ZIP)

[ui.btnRestore]
从备份还原…

[ui.lblDrive]
存档盘符（可手输）：

[ui.btnScan]
扫描并载入

[ui.driveHint]
找不到存档时可切换/输入盘符后重新扫描（默认 F:）

[ui.colSlot]
槽

[ui.colStatus]
状态

[ui.colLocal]
保存时间（本地 UTC+8）

[ui.colUtc]
保存时间（UTC）

[ui.colNonZero]
非零字节

[ui.colOffset]
偏移

[ui.btnClear]
删除所选槽（清空）

[ui.btnUndo]
撤销所有修改

[ui.btnSave]
保存修改

[ui.btnHelp]
说明

[ui.btnTutorial]
教程

[ui.btnMore]
更多信息

[ui.statusReady]
就绪

[ui.btnOk]
确定

[ui.btnCancel]
取消

[ui.btnClose]
关闭

[ui.statusSlotEmpty]
空

[ui.statusSlotBad]
异常(缺头部)

[ui.statusSlotUsed]
有存档

[ui.msgBadDrive]
请输入盘符，例如 F: 或 G:\（也可以从下拉列表中选择）。

[ui.msgNoSaveOnDrive]
在 {0} 下没有找到 devilmc-nx 的 savegame.txt。

[ui.msgSelectSlot]
请先在列表里选中一个槽位。

[ui.ofdSaveTitle]
选择 savegame.txt

[ui.ofdSaveFilter]
savegame.txt|savegame.txt|所有文件|*.*

[ui.ofdRestoreTitle]
选择 savegame.txt 或备份 ZIP

[ui.ofdRestoreFilter]
备份/存档 (savegame.txt; *.zip)|savegame.txt;*.zip|所有文件|*.*

[ui.statusLoaded]
已载入：{0}

[ui.statusNoChanges]
没有需要保存的修改

[ui.statusAutoBackup]
保存前已自动备份：{0}

[ui.statusWritten]
已写回：{0}

[ui.statusBackupDone]
已备份：{0}

[ui.statusRestoredMem]
已从备份载入到内存（{0}），点“保存修改”写回。

[ui.statusUndone]
已撤销修改

[ui.statusDeleted]
已删除 {0} 号槽（尚未写入文件，点“保存修改”）

[ui.statusAutoLoadFail]
自动载入失败：{0}

[ui.statusNotFound]
未在 {0} 找到 switch\devilmc-nx\renut\...\savegame.txt；可切换盘符后点「扫描并载入」，或点「打开存档…」。

[ui.msgLoadFail]
载入失败：{0}

[ui.msgBackupFail]
备份失败：{0}

[ui.msgRestoreFail]
还原失败：{0}

[ui.msgSaveFail]
保存失败：{0}

[ui.msgZipNoSave]
ZIP 里没有 savegame.txt

[ui.msgOpenFirst]
请先打开存档文件确定目标位置

[ui.msgLoadFirst]
请先载入存档

[ui.confirmUndo]
撤销所有修改，恢复到上次载入/保存的内容？

[ui.confirmUndoTitle]
撤销

[ui.confirmDelete]
删除 {0} 号槽？该槽会变成空槽（整条 0xFE8 记录清零）。

[ui.confirmDeleteTitle]
删除存档

[ui.confirmSave]
写回原文件？游戏必须已退出。保存前会自动备份一次。

[ui.confirmSaveTitle]
保存修改

[ui.msgSlotAlreadyEmpty]
这个槽已经是空的。

[ui.moreInfoTitle]
更多信息

[ui.linkProject]
原游戏项目：

[ui.linkBili]
我的 B 站主页：

[ui.linkGitHub]
我的 GitHub 主页：

[ui.linkQQ]
我的 QQ 群：

[ui.qqGroupText]
1107681958（第二代掌机主机游戏机广场舞AI八卦搬史考学考研考编综合学习病友群）

[help.text]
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

[tutorial.text]
【使用教程】

原游戏项目：https://github.com/jetstrike94/devilmc-nx

1. 先退出游戏。
2. 建议先备份：点“备份存档(ZIP)”，备份保存在 F:\save-backups\devilmc-nx\。
3. 工具默认会自动定位存档：
   F:\switch\devilmc-nx\renut\<用户>\434307DF\00000001\DevilMayCry4\savegame.txt
   找不到就点“打开存档…”，或切换盘符后点“扫描并载入”。
4. 列表里的 1–16 是 16 个存档槽，状态可能是：
   有存档 / 空 / 异常(缺头部)
5. 选中一个槽，点“删除所选槽（清空）”——该槽会变成空槽。
   这一步用来绕过 1.0 版“无法覆盖存档”的 bug：空槽才能新建存档。
6. 点“保存修改”写回原文件；保存前会自动备份一次。
7. 读档异常时，用“从备份还原…”恢复（.zip 或 savegame.txt 均可）。
8. 工具只做“删除槽位”这一种修改；之前的复制/改时间功能已移除。

提示：修改时游戏必须退出。出问题先用备份还原。
'@
$script:LangEnText = @'
DMC4 Save Manager 1.5 Text Table (English)
Translation instructions:
1. Copy this file to dmc4_lang_en.txt
2. Only translate the content under each [key]; do not change [key] itself
3. Keep placeholders {0} {1} {2} {3} {4} (order may be adjusted)
4. A key can have multiple lines (e.g. help.text / tutorial.text); translate as-is
5. Lines starting with # are comments and will not be displayed
[ui.windowTitle]
DMC4 Save Manager 1.6 (devilmc-nx / reNut)

[ui.title]
DMC4 Save Manager

[ui.subtitle]
Devil May Cry 4 Switch Port 1.0 (original game project: jetstrike94/devilmc-nx) · Author: An Unwatched UP Host (Greenie Sparkles)

[ui.language]
Language:

[ui.groupFile]
Save File

[ui.groupSlots]
Save Slots (1–16)

[ui.lblFileNotLoaded]
No save file loaded

[ui.lblFileStatus]
File: {0} ({1} bytes) Used {2} / {3} slots {4}

[ui.modified]
[Modified, unsaved]

[ui.unmodified]
[Unmodified]

[ui.warn]
Tip: Back up before modifying (Backup Save (ZIP)); exit the game first; a backup will be made automatically again when saving.
This tool only keeps "Delete Save (Clear Slot)"; copy/edit-time functions were removed because they previously caused save corruption.

[ui.btnOpen]
Open Save…

[ui.btnReload]
Reload

[ui.btnBackup]
Backup Save (ZIP)

[ui.btnRestore]
Restore from Backup…

[ui.lblDrive]
Save Drive (manual input allowed):

[ui.btnScan]
Scan and Load

[ui.driveHint]
If the save cannot be found, switch/enter the drive letter and scan again (default F:)

[ui.colSlot]
Slot

[ui.colStatus]
Status

[ui.colLocal]
Save Time (Local UTC+8)

[ui.colUtc]
Save Time (UTC)

[ui.colNonZero]
Non-zero Bytes

[ui.colOffset]
Offset

[ui.btnClear]
Delete Selected Slot (Clear)

[ui.btnUndo]
Undo All Changes

[ui.btnSave]
Save Changes

[ui.btnHelp]
Help

[ui.btnTutorial]
Tutorial

[ui.btnMore]
More Info

[ui.statusReady]
Ready

[ui.btnOk]
OK

[ui.btnCancel]
Cancel

[ui.btnClose]
Close

[ui.statusSlotEmpty]
Empty

[ui.statusSlotBad]
Abnormal (missing header)

[ui.statusSlotUsed]
Has Save

[ui.msgBadDrive]
Please enter a drive letter, e.g. F: or G:\ (you can also select from the drop-down list).

[ui.msgNoSaveOnDrive]
No devilmc-nx savegame.txt was found under {0}.

[ui.msgSelectSlot]
Please select a slot in the list first.

[ui.ofdSaveTitle]
Select savegame.txt

[ui.ofdSaveFilter]
savegame.txt|savegame.txt|All Files|.

[ui.ofdRestoreTitle]
Select savegame.txt or backup ZIP

[ui.ofdRestoreFilter]
Backup/Save (savegame.txt; .zip)|savegame.txt;.zip|All Files|.

[ui.statusLoaded]
Loaded: {0}

[ui.statusNoChanges]
No changes to save

[ui.statusAutoBackup]
Automatically backed up before saving: {0}

[ui.statusWritten]
Written back: {0}

[ui.statusBackupDone]
Backed up: {0}

[ui.statusRestoredMem]
Loaded from backup into memory ({0}); click "Save Changes" to write back.

[ui.statusUndone]
Changes undone

[ui.statusDeleted]
Deleted slot {0} (not written to file yet; click "Save Changes")

[ui.statusAutoLoadFail]
Auto-load failed: {0}

[ui.statusNotFound]
Could not find switch\devilmc-nx\renut...\savegame.txt under {0}; switch the drive and click "Scan and Load", or click "Open Save…".

[ui.msgLoadFail]
Load failed: {0}

[ui.msgBackupFail]
Backup failed: {0}

[ui.msgRestoreFail]
Restore failed: {0}

[ui.msgSaveFail]
Save failed: {0}

[ui.msgZipNoSave]
The ZIP does not contain savegame.txt

[ui.msgOpenFirst]
Please open a save file first to determine the target location

[ui.msgLoadFirst]
Please load a save first

[ui.confirmUndo]
Undo all changes and restore to the content last loaded/saved?

[ui.confirmUndoTitle]
Undo

[ui.confirmDelete]
Delete slot {0}? This slot will become empty (the entire 0xFE8 record will be zeroed).

[ui.confirmDeleteTitle]
Delete Save

[ui.confirmSave]
Write back to the original file? The game must be closed. A backup will be made automatically before saving.

[ui.confirmSaveTitle]
Save Changes

[ui.msgSlotAlreadyEmpty]
This slot is already empty.

[ui.moreInfoTitle]
More Info

[ui.linkProject]
Original game project:

[ui.linkBili]
My Bilibili homepage:

[ui.linkGitHub]
My GitHub homepage:

[ui.linkQQ]
My QQ group:

[ui.qqGroupText]
1107681958 (2nd-gen handheld/console games, square dancing, AI gossip, history memes, school/exam prep, postgraduate/civil service exam prep, comprehensive study, patient support group)

[help.text]
[Help]

Original game project: https://github.com/jetstrike94/devilmc-nx (Devil May Cry 4 Switch Port 1.0)
The Chinese integrated package resources for this project are provided by me (An Unwatched UP Host).
Because this 1.0 version has a save bug, this tool was developed.

Features of this tool:

View 16 save slots (status, save time, offset)

Delete saves (clear the selected slot into an empty slot)

Back up saves (ZIP) and restore from backup

Undo changes / save changes

Note: The original 1.0 cannot overwrite existing saves and can only create new saves in empty slots; after deleting an old slot into an empty slot, you can continue saving in the empty slot.
Note: Copy-slot and edit-time functions were removed because they previously caused save corruption.

Dangerous operation warning: Back up before modifying; the game must be closed while modifying; if the game displays abnormalities, restore from backup.

[tutorial.text]
[Tutorial]

Original game project: https://github.com/jetstrike94/devilmc-nx

Exit the game first.

It is recommended to back up first: click "Backup Save (ZIP)"; backups are saved in F:\save-backups\devilmc-nx.

The tool automatically locates the save by default:
F:\switch\devilmc-nx\renut<user>\434307DF\00000001\DevilMayCry4\savegame.txt
If it cannot be found, click "Open Save…", or switch the drive and click "Scan and Load".

1–16 in the list are the 16 save slots; the status may be:
Has Save / Empty / Abnormal (missing header)

Select a slot and click "Delete Selected Slot (Clear)" — the slot will become empty.
This step is used to work around the 1.0 "cannot overwrite saves" bug: only empty slots can create new saves.

Click "Save Changes" to write back to the original file; a backup will be made automatically before saving.

If loading is abnormal, use "Restore from Backup…" to recover (either .zip or savegame.txt works).

The tool only makes one kind of modification: "delete slot"; the previous copy/edit-time functions have been removed.

Tip: The game must be closed while modifying. If there is a problem, restore from backup first.
'@

function Parse-LangText([string]$text) {
  $map = @{}
  $cur = $null
  $buf = New-Object System.Collections.Generic.List[string]
  foreach ($line in ([string]$text -split "`r?`n")) {
    if ($line -match '^\[((?:ui\.[A-Za-z0-9_]+)|help\.text|tutorial\.text)\]\s*$') {
      if ($cur) { $map[$cur] = ($buf -join "`r`n").Trim() }
      $cur = $Matches[1]; $buf.Clear()
    } elseif ($cur -ne $null) {
      if ($line -match '^\s*#') { continue }
      $buf.Add($line)
    }
  }
  if ($cur) { $map[$cur] = ($buf -join "`r`n").Trim() }
  return $map
}
$script:Lang = @{
  zh = Parse-LangText $script:LangZhText
  en = Parse-LangText $script:LangEnText
}
function T([string]$key) {
  $l = $script:uiLang
  if ($script:Lang.ContainsKey($l) -and $script:Lang[$l].ContainsKey($key)) { return [string]$script:Lang[$l][$key] }
  if ($script:Lang.ContainsKey('zh') -and $script:Lang['zh'].ContainsKey($key)) { return [string]$script:Lang['zh'][$key] }
  return $key
}
function Save-Config {
  try {
    if (-not (Test-Path -LiteralPath $script:cfgDir)) { New-Item -ItemType Directory -Path $script:cfgDir -Force | Out-Null }
    $cfgText = 'drive=' + $script:saveDrive + "`r`nlanguage=" + $script:uiLang + "`r`n"
    [System.IO.File]::WriteAllText($script:cfgFile, $cfgText, [System.Text.Encoding]::ASCII)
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
  $o = $script:TRBASE + $i * $script:REC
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
  if (-not $t) { return @{ Local = '-'; Utc = '-' } }
  try {
    $utc = [datetime]::new([int]$t.Year, [int]$t.Month, [int]$t.Day, [int]$t.Hour, [int]$t.Minute, [int]$t.Second, [DateTimeKind]::Utc)
    $local = $utc.AddHours(8)
    return @{
      Local = $local.ToString('yyyy/MM/dd HH:mm:ss') + '.' + ([int]$t.Ms).ToString('000')
      Utc   = $utc.ToString('yyyy/MM/dd HH:mm:ss') + '.' + ([int]$t.Ms).ToString('000')
    }
  } catch { return @{ Local = '-'; Utc = '-' } }
}

function Set-Status([string]$s) { if ($script:lblStatus) { $script:lblStatus.Text = $s } }
function Is-Modified {
  if (-not $script:cur -or -not $script:orig) { return $false }
  if ($script:cur.Length -ne $script:orig.Length) { return $true }
  for ($i = 0; $i -lt $script:cur.Length; $i++) { if ($script:cur[$i] -ne $script:orig[$i]) { return $true } }
  return $false
}
function Update-List {
  if (-not $script:cur) { return }
  $script:lv.BeginUpdate()
  $script:lv.Items.Clear()
  for ($i = 0; $i -lt $script:COUNT; $i++) {
    $info = Get-SlotInfo $script:cur $i
    if (-not $info) { continue }
    $fmt = Format-SlotTime $info.Time
    $item = New-Object System.Windows.Forms.ListViewItem(($i + 1).ToString())
    $st = if ($info.Empty) { T 'ui.statusSlotEmpty' } elseif ($info.Bad) { T 'ui.statusSlotBad' } else { T 'ui.statusSlotUsed' }
    [void]$item.SubItems.Add($st)
    [void]$item.SubItems.Add($(if ($info.Empty) { '-' } else { $fmt.Local }))
    [void]$item.SubItems.Add($(if ($info.Empty) { '-' } else { $fmt.Utc }))
    [void]$item.SubItems.Add($info.NonZero.ToString())
    [void]$item.SubItems.Add(('0x{0:X}' -f $info.Offset))
    $item.Tag = $i
    [void]$script:lv.Items.Add($item)
  }
  $script:lv.EndUpdate()
  $used = 0
  for ($i = 0; $i -lt $script:COUNT; $i++) { $x = Get-SlotInfo $script:cur $i; if ($x -and -not $x.Empty) { $used++ } }
  $modText = if (Is-Modified) { T 'ui.modified' } else { T 'ui.unmodified' }
  $script:lblFile.Text = ((T 'ui.lblFileStatus') -f $script:path, $script:cur.Length, $used, $script:COUNT, $modText)
}
function Backup-Save {
  if (-not (Test-Path -LiteralPath $script:backupRoot)) { New-Item -ItemType Directory -Path $script:backupRoot -Force | Out-Null }
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $zip = Join-Path $script:backupRoot ("dmc4-save_$stamp.zip")
  $tmp = Join-Path $env:TEMP ("dmc4bk_" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tmp -Force | Out-Null
  Copy-Item -LiteralPath $script:path -Destination (Join-Path $tmp 'savegame.txt') -Force
  $saveDir = Split-Path -Parent $script:path
  $slotDir = Split-Path -Parent $saveDir
  $titleDir = Split-Path -Parent $slotDir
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
  Set-Status ((T 'ui.statusLoaded') -f $p)
}
function Save-SaveFile {
  if (-not $script:path) { return }
  if (-not (Is-Modified)) { Set-Status (T 'ui.statusNoChanges'); return }
  if (-not $script:backedUp) {
    $zip = Backup-Save
    $script:backedUp = $true
    Set-Status ((T 'ui.statusAutoBackup') -f $zip)
  }
  [System.IO.File]::WriteAllBytes($script:path, $script:cur)
  $script:orig = [byte[]]$script:cur.Clone()
  Update-List
  Set-Status ((T 'ui.statusWritten') -f $script:path)
}
function Get-SelectedSlot {
  if ($script:lv.SelectedItems.Count -lt 1) { [System.Windows.Forms.MessageBox]::Show((T 'ui.msgSelectSlot'), (T 'ui.title')) | Out-Null; return -1 }
  return [int]$script:lv.SelectedItems[0].Tag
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
  $ok.Text = (T 'ui.btnClose'); $ok.Location = New-Object System.Drawing.Point(680, 514); $ok.Size = New-Object System.Drawing.Size(88, 30)
  $ok.DialogResult = 'OK'; $f.AcceptButton = $ok; $f.CancelButton = $ok
  $f.Controls.Add($ok)
  [void]$f.ShowDialog()
  $f.Dispose()
}
function Show-MoreInfoDialog {
  $f = New-Object System.Windows.Forms.Form
  $f.Text = (T 'ui.moreInfoTitle')
  $f.ClientSize = New-Object System.Drawing.Size(720, 280)
  $f.StartPosition = 'CenterParent'
  $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
  $labs = @(
    @((T 'ui.linkProject'), 'https://github.com/jetstrike94/devilmc-nx'),
    @((T 'ui.linkBili'), 'https://space.bilibili.com/122607497'),
    @((T 'ui.linkGitHub'), 'https://github.com/GreenieSparkles')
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
  $lq.Text = (T 'ui.linkQQ'); $lq.AutoSize = $true; $lq.Location = New-Object System.Drawing.Point(16, $y)
  $f.Controls.Add($lq)
  $lq2 = New-Object System.Windows.Forms.Label
  $lq2.Text = (T 'ui.qqGroupText')
  $lq2.AutoSize = $false; $lq2.Size = New-Object System.Drawing.Size(540, 40)
  $lq2.Location = New-Object System.Drawing.Point(150, $y)
  $f.Controls.Add($lq2)
  $ok = New-Object System.Windows.Forms.Button
  $ok.Text = (T 'ui.btnClose'); $ok.Location = New-Object System.Drawing.Point(620, 236); $ok.Size = New-Object System.Drawing.Size(84, 28)
  $ok.DialogResult = 'OK'; $f.AcceptButton = $ok; $f.CancelButton = $ok
  $f.Controls.Add($ok)
  [void]$f.ShowDialog()
  $f.Dispose()
}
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

# ---------------- UI ----------------
$form = New-Object System.Windows.Forms.Form
$form.Text = (T 'ui.windowTitle')
$form.ClientSize = New-Object System.Drawing.Size(1000, 640)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9.5)
$form.BackColor = [System.Drawing.Color]::FromArgb(244, 247, 252)
$form.MaximizeBox = $false
$form.FormBorderStyle = 'FixedSingle'

$header = New-Object System.Windows.Forms.Panel
$header.Location = New-Object System.Drawing.Point(0, 0)
$header.Size = New-Object System.Drawing.Size(1000, 64)
$header.BackColor = [System.Drawing.Color]::FromArgb(31, 58, 95)
$form.Controls.Add($header)
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = (T 'ui.title')
$lblTitle.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 15, [System.Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = [System.Drawing.Color]::White
$lblTitle.AutoSize = $true
$lblTitle.Location = New-Object System.Drawing.Point(16, 6)
$header.Controls.Add($lblTitle)
$lblSub = New-Object System.Windows.Forms.Label
$lblSub.Text = (T 'ui.subtitle')
$lblSub.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
$lblSub.ForeColor = [System.Drawing.Color]::FromArgb(205, 220, 240)
$lblSub.AutoSize = $false
$lblSub.Size = New-Object System.Drawing.Size(960, 22)
$lblSub.Location = New-Object System.Drawing.Point(18, 36)
$header.Controls.Add($lblSub)

$grpFile = New-Object System.Windows.Forms.GroupBox
$grpFile.Text = (T 'ui.groupFile')
$grpFile.Location = New-Object System.Drawing.Point(14, 72)
$grpFile.Size = New-Object System.Drawing.Size(972, 176)
$grpFile.BackColor = $form.BackColor
$form.Controls.Add($grpFile)

$script:lblFile = New-Object System.Windows.Forms.Label
$script:lblFile.Location = New-Object System.Drawing.Point(12, 22)
$script:lblFile.Size = New-Object System.Drawing.Size(946, 22)
$script:lblFile.Text = (T 'ui.lblFileNotLoaded')
$grpFile.Controls.Add($script:lblFile)

$script:lblWarn = New-Object System.Windows.Forms.Label
$script:lblWarn.Location = New-Object System.Drawing.Point(12, 46)
$script:lblWarn.Size = New-Object System.Drawing.Size(946, 38)
$script:lblWarn.AutoSize = $false
$script:lblWarn.ForeColor = [System.Drawing.Color]::FromArgb(170, 80, 0)
$script:lblWarn.Text = (T 'ui.warn')
$grpFile.Controls.Add($script:lblWarn)

$btnOpen = New-FlatButton (T 'ui.btnOpen') 12 88 90 26 '#E4EBF5' '#1F2A44'
$btnReload = New-FlatButton (T 'ui.btnReload') 108 88 80 26 '#E4EBF5' '#1F2A44'
$btnBackup = New-FlatButton (T 'ui.btnBackup') 194 88 120 26 '#E4EBF5' '#1F2A44'
$btnRestore = New-FlatButton (T 'ui.btnRestore') 320 88 120 26 '#E4EBF5' '#1F2A44'
$grpFile.Controls.AddRange(@($btnOpen, $btnReload, $btnBackup, $btnRestore))

$lblDrive = New-Object System.Windows.Forms.Label
$lblDrive.Text = (T 'ui.lblDrive'); $lblDrive.AutoSize = $true
$lblDrive.Location = New-Object System.Drawing.Point(12, 124)
$grpFile.Controls.Add($lblDrive)
$cbDrive = New-Object System.Windows.Forms.ComboBox
$cbDrive.Location = New-Object System.Drawing.Point(196, 120)
$cbDrive.Size = New-Object System.Drawing.Size(80, 26)
$cbDrive.DropDownStyle = 'DropDown'
$cbDrive.MaxDropDownItems = 12
$grpFile.Controls.Add($cbDrive)
$btnScan = New-FlatButton (T 'ui.btnScan') 284 120 110 26 '#2E5FA3' '#FFFFFF'
$grpFile.Controls.Add($btnScan)
$lblDriveHint = New-Object System.Windows.Forms.Label
$lblDriveHint.Text = (T 'ui.driveHint')
$lblDriveHint.AutoSize = $true
$lblDriveHint.ForeColor = [System.Drawing.Color]::FromArgb(110, 120, 140)
$lblDriveHint.Location = New-Object System.Drawing.Point(400, 124)
$grpFile.Controls.Add($lblDriveHint)
$lblLang = New-Object System.Windows.Forms.Label
$lblLang.Text = (T 'ui.language'); $lblLang.AutoSize = $true
$lblLang.Location = New-Object System.Drawing.Point(770, 124)
$grpFile.Controls.Add($lblLang)
$cbLang = New-Object System.Windows.Forms.ComboBox
$cbLang.Location = New-Object System.Drawing.Point(820, 120)
$cbLang.Size = New-Object System.Drawing.Size(96, 26)
$cbLang.DropDownStyle = 'DropDownList'
[void]$cbLang.Items.Add('简体中文')
[void]$cbLang.Items.Add('English')
$cbLang.SelectedIndex = $(if ($script:uiLang -eq 'en') { 1 } else { 0 })
$grpFile.Controls.Add($cbLang)

$grpSlots = New-Object System.Windows.Forms.GroupBox
$grpSlots.Text = (T 'ui.groupSlots')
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
foreach ($col in @(@((T 'ui.colSlot'), 44), @((T 'ui.colStatus'), 110), @((T 'ui.colLocal'), 190), @((T 'ui.colUtc'), 190), @((T 'ui.colNonZero'), 80), @((T 'ui.colOffset'), 90))) {
  $c = New-Object System.Windows.Forms.ColumnHeader
  $c.Text = $col[0]; $c.Width = $col[1]
  [void]$script:lv.Columns.Add($c)
}
$grpSlots.Controls.Add($script:lv)

$btnClear = New-FlatButton (T 'ui.btnClear') 14 542 160 32 '#B03A2E' '#FFFFFF'
$btnUndo = New-FlatButton (T 'ui.btnUndo') 182 542 110 32 '#E4EBF5' '#1F2A44'
$btnSave = New-FlatButton (T 'ui.btnSave') 300 542 100 32 '#2E5FA3' '#FFFFFF'
$btnHelp = New-FlatButton (T 'ui.btnHelp') 700 542 78 32 '#E4EBF5' '#1F2A44'
$btnTutorial = New-FlatButton (T 'ui.btnTutorial') 786 542 78 32 '#E4EBF5' '#1F2A44'
$btnMore = New-FlatButton (T 'ui.btnMore') 872 542 104 32 '#6B7C93' '#FFFFFF'
$form.Controls.AddRange(@($btnClear, $btnUndo, $btnSave, $btnHelp, $btnTutorial, $btnMore))

$script:lblStatus = New-Object System.Windows.Forms.Label
$script:lblStatus.Location = New-Object System.Drawing.Point(16, 584)
$script:lblStatus.Size = New-Object System.Drawing.Size(968, 44)
$script:lblStatus.Text = (T 'ui.statusReady')
$script:lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(60, 72, 96)
$form.Controls.Add($script:lblStatus)

function Apply-Language {
  $form.Text = (T 'ui.windowTitle')
  $lblTitle.Text = (T 'ui.title')
  $lblSub.Text = (T 'ui.subtitle')
  $grpFile.Text = (T 'ui.groupFile')
  $grpSlots.Text = (T 'ui.groupSlots')
  $script:lblWarn.Text = (T 'ui.warn')
  $btnOpen.Text = (T 'ui.btnOpen')
  $btnReload.Text = (T 'ui.btnReload')
  $btnBackup.Text = (T 'ui.btnBackup')
  $btnRestore.Text = (T 'ui.btnRestore')
  $lblDrive.Text = (T 'ui.lblDrive')
  $btnScan.Text = (T 'ui.btnScan')
  $lblDriveHint.Text = (T 'ui.driveHint')
  $lblLang.Text = (T 'ui.language')
  $btnClear.Text = (T 'ui.btnClear')
  $btnUndo.Text = (T 'ui.btnUndo')
  $btnSave.Text = (T 'ui.btnSave')
  $btnHelp.Text = (T 'ui.btnHelp')
  $btnTutorial.Text = (T 'ui.btnTutorial')
  $btnMore.Text = (T 'ui.btnMore')
  $heads = @('ui.colSlot','ui.colStatus','ui.colLocal','ui.colUtc','ui.colNonZero','ui.colOffset')
  for ($i = 0; $i -lt $heads.Count; $i++) { $script:lv.Columns[$i].Text = (T $heads[$i]) }
  if ($script:cur) { Update-List } else { $script:lblFile.Text = (T 'ui.lblFileNotLoaded') }
  Set-Status (T 'ui.statusReady')
}

# ---------------- events ----------------
$btnOpen.Add_Click({
  $ofd = New-Object System.Windows.Forms.OpenFileDialog
  $ofd.Filter = (T 'ui.ofdSaveFilter')
  $ofd.Title = (T 'ui.ofdSaveTitle')
  if ($script:path) { $ofd.InitialDirectory = Split-Path -Parent $script:path }
  if ($ofd.ShowDialog() -eq 'OK') {
    try { Load-SavePath $ofd.FileName }
    catch { [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgLoadFail') -f $_.Exception.Message), (T 'ui.title')) | Out-Null }
  }
})
$btnReload.Add_Click({ if ($script:path) { try { Load-SavePath $script:path } catch { [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgLoadFail') -f $_.Exception.Message), (T 'ui.title')) | Out-Null } } })
$cbDrive.Add_TextChanged({
  $d = Normalize-Drive $cbDrive.Text
  if ($d) { $script:saveDrive = $d; Save-Config }
})
$cbLang.Add_SelectedIndexChanged({
  $newLang = if ($cbLang.SelectedIndex -eq 1) { 'en' } else { 'zh' }
  if ($newLang -ne $script:uiLang) {
    $script:uiLang = $newLang
    Save-Config
    Apply-Language
  }
})
$btnScan.Add_Click({
  $d = Normalize-Drive $cbDrive.Text
  if (-not $d) {
    [System.Windows.Forms.MessageBox]::Show((T 'ui.msgBadDrive'), (T 'ui.title')) | Out-Null
    return
  }
  $script:saveDrive = $d
  $cbDrive.Text = $d
  Save-Config
  $f = Find-SaveOnDrive $script:saveDrive
  if ($f) {
    try { Load-SavePath $f } catch { [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgLoadFail') -f $_.Exception.Message), (T 'ui.title')) | Out-Null }
  } else {
    [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgNoSaveOnDrive') -f $script:saveDrive), (T 'ui.title')) | Out-Null
  }
})
$btnBackup.Add_Click({
  if (-not $script:path) { [System.Windows.Forms.MessageBox]::Show((T 'ui.msgLoadFirst'), (T 'ui.title')) | Out-Null; return }
  try { $z = Backup-Save; Set-Status ((T 'ui.statusBackupDone') -f $z) } catch { [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgBackupFail') -f $_.Exception.Message), (T 'ui.title')) | Out-Null }
})
$btnRestore.Add_Click({
  $ofd = New-Object System.Windows.Forms.OpenFileDialog
  $ofd.Filter = (T 'ui.ofdRestoreFilter')
  $ofd.Title = (T 'ui.ofdRestoreTitle')
  if (Test-Path -LiteralPath $script:backupRoot) { $ofd.InitialDirectory = $script:backupRoot }
  if ($ofd.ShowDialog() -eq 'OK') {
    try {
      $f = $ofd.FileName
      if ([System.IO.Path]::GetExtension($f).ToLower() -eq '.zip') {
        $tmp = Join-Path $env:TEMP ('dmc4rs_' + [guid]::NewGuid().ToString('N'))
        Expand-Archive -LiteralPath $f -DestinationPath $tmp -Force
        $g = Get-ChildItem -LiteralPath $tmp -Recurse -Filter 'savegame.txt' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $g) { throw (T 'ui.msgZipNoSave') }
        $bytes = [System.IO.File]::ReadAllBytes($g.FullName)
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
      } else {
        $bytes = [System.IO.File]::ReadAllBytes($f)
      }
      if (-not $script:path) { throw (T 'ui.msgOpenFirst') }
      $script:cur = [byte[]]$bytes.Clone()
      Update-List
      Set-Status ((T 'ui.statusRestoredMem') -f $f)
    } catch { [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgRestoreFail') -f $_.Exception.Message), (T 'ui.title')) | Out-Null }
  }
})
$btnHelp.Add_Click({ Show-TextDialog (T 'ui.btnHelp') (T 'help.text') })
$btnTutorial.Add_Click({ Show-TextDialog (T 'ui.btnTutorial') (T 'tutorial.text') })
$btnMore.Add_Click({ Show-MoreInfoDialog })
$btnUndo.Add_Click({
  if (-not $script:orig) { return }
  if ([System.Windows.Forms.MessageBox]::Show((T 'ui.confirmUndo'), (T 'ui.confirmUndoTitle'), 'YesNo', 'Question') -eq 'Yes') {
    $script:cur = [byte[]]$script:orig.Clone()
    Update-List
    Set-Status (T 'ui.statusUndone')
  }
})
$btnClear.Add_Click({
  $i = Get-SelectedSlot; if ($i -lt 0) { return }
  $info = Get-SlotInfo $script:cur $i
  if ($info.Empty) { [System.Windows.Forms.MessageBox]::Show((T 'ui.msgSlotAlreadyEmpty'), (T 'ui.title')) | Out-Null; return }
  if ([System.Windows.Forms.MessageBox]::Show(((T 'ui.confirmDelete') -f ($i + 1)), (T 'ui.confirmDeleteTitle'), 'YesNo', 'Warning') -eq 'Yes') {
    $s = $script:TRBASE + $i * $script:REC
    $e = [Math]::Min($s + $script:REC, $script:cur.Length)
    for ($k = $s; $k -lt $e; $k++) { $script:cur[$k] = 0 }
    Update-List
    Set-Status ((T 'ui.statusDeleted') -f ($i + 1))
  }
})
$btnSave.Add_Click({
  if (-not $script:path) { [System.Windows.Forms.MessageBox]::Show((T 'ui.msgLoadFirst'), (T 'ui.title')) | Out-Null; return }
  if (-not (Is-Modified)) { Set-Status (T 'ui.statusNoChanges'); return }
  if ([System.Windows.Forms.MessageBox]::Show((T 'ui.confirmSave'), (T 'ui.confirmSaveTitle'), 'YesNo', 'Question') -ne 'Yes') { return }
  try { Save-SaveFile } catch { [System.Windows.Forms.MessageBox]::Show(((T 'ui.msgSaveFail') -f $_.Exception.Message), (T 'ui.title')) | Out-Null }
})

# ---------------- 启动：自动寻找存档（盘符可配置，默认 F:） ----------------
$drives = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^[A-Za-z]$' } | ForEach-Object { $_.Name.ToUpper() + ':' })
if ($drives.Count -eq 0) { $drives = @('F:') }
if ($drives -notcontains $script:saveDrive) { $drives += $script:saveDrive }
$cbDrive.Items.Clear()
foreach ($d in $drives) { [void]$cbDrive.Items.Add($d) }
$cbDrive.Text = $script:saveDrive
$auto = Find-SaveOnDrive $script:saveDrive
if ($auto) {
  try { Load-SavePath $auto } catch { Set-Status ((T 'ui.statusAutoLoadFail') -f $_.Exception.Message) }
} else {
  Set-Status ((T 'ui.statusNotFound') -f $script:saveDrive)
}

[void]$form.ShowDialog()
