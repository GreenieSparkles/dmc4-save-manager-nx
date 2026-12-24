# 开源交接说明（DMC4 存档管理器）

给“发布工作流”用：把本地已准备好的文件上传到 GitHub 即可。**不要修改 ps1 的编码（必须 UTF-8 with BOM），否则 PowerShell 5.1 会乱码。**

---

## 1. 目标仓库

| 项 | 值 |
|---|---|
| 所有者 | `GreenieSparkles` |
| 建议仓库名 | `dmc4-save-manager-nx` |
| 建议地址 | https://github.com/GreenieSparkles/dmc4-save-manager-nx |
| 可见性 | Public |
| 许可 | MIT（见 LICENSE） |
| 默认分支 | `main` |
| 版本 / tag | `v1.5` |
| GitHub Pages | 不需要（Windows 桌面工具）；可选开启用于说明页 |

**仓库 About 建议：**
- 描述：`DMC4 (devilmc-nx 1.0 / ReXGlue / reNut) Switch 移植版存档管理器：查看槽位、删除槽位（变空槽，绕过无法覆盖存档 bug）、备份/还原。`
- Topics：`switch` `homebrew` `devilmc` `dmc4` `rexglue` `renut` `save-editor`

也可以把本目录整个放进现有仓库 `switch-config-generator` 的 `dmc4-save-manager-nx/` 子目录。

---

## 2. 本地内容（要上传的全部）

```
<本地目录：DMC4存档管理器-开源\>
├─ dmc4_save_manager.bat      双击启动（调用 ps1）
├─ dmc4_save_manager.ps1      PowerShell + WinForms 主程序（UTF-8 BOM）
├─ README.md
├─ CHANGELOG.md
├─ LICENSE                    MIT，版权：Greenie Sparkles（一个没有人看的UP主）
├─ OPEN_SOURCE_HANDOFF.md     本文件
└─ .gitignore
```

**不要提交**：`savegame.txt`、任何 `.nro` / `.nsp` / 压缩包 / 游戏存档 / 备份 ZIP / 调试文件。

---

## 3. 上传步骤

```bash
cd "D:\主机掌机\NSLITE\DMC4存档管理器-开源"
git init -b main
git add .
git commit -m "feat: DMC4 存档管理器 1.5（开源）"
git remote add origin https://github.com/GreenieSparkles/dmc4-save-manager-nx.git
git branch -M main
git push -u origin main
```

或：

```bash
gh repo create GreenieSparkles/dmc4-save-manager-nx --public --source . --remote origin --push
```

Release：

```bash
git tag v1.5
git push origin v1.5
```

Release 附件：可上传 `dmc4_save_manager.bat` 和 `dmc4_save_manager.ps1` 两个文件。

---

## 4. Release 正文建议

```
DMC4 存档管理器 1.5（Windows，PowerShell 原生版）

针对 jetstrike94/devilmc-nx 方案的鬼泣4 Switch 移植版 1.0 的存档管理工具：
- 1.0 版存在存档 bug：游戏内无法覆盖已有存档，只能在空槽新建
- 本工具可把旧槽位删除成空槽，从而继续在空槽存档

功能：
- 查看 16 个槽位（状态/保存时间/偏移）
- 删除所选槽（清空）
- 备份存档 ZIP / 从备份还原
- 撤销修改 / 保存修改（保存前自动备份）
- 内置 说明 / 教程 / 更多信息

用法：解压后双击 dmc4_save_manager.bat；需 Windows PowerShell 5.1（Win10/11 自带）。
注意：修改前请备份；修改时游戏必须退出；之前的复制/改时间功能因会造成存档异常已移除。

原游戏项目：https://github.com/jetstrike94/devilmc-nx
作者：Greenie Sparkles（一个没有人看的UP主）
B站：https://space.bilibili.com/122607497
GitHub：https://github.com/GreenieSparkles
QQ群：1107681958
```

---

## 5. 自检（1.5 已验证）

- PS1 语法检查通过（PowerShell Parser），GUI 可正常启动；
- 自动定位 `F:\switch\devilmc-nx\renut\...\savegame.txt` 并读出 16 个槽位；支持界面切换盘符（默认 F:，配置保存在 %APPDATA%\dmc4_save_manager\config.ini）；
- 用临时副本验证：按正确槽位布局删除后，不会改动下一个槽；
- 未修改真实存档文件。

---

## 6. 公开时需要说明的事项（已写入 README）

- 适用：`jetstrike94/devilmc-nx` 方案的鬼泣4 Switch 移植版 1.0；
- 因 1.0 存档 bug 而开发（只能空槽存档 → 本工具删除旧槽成空槽）；
- 只保留「删除槽位」操作；复制槽位/修改时间已移除（曾导致存档异常：进度名称丢失、无声音）；
- 全部本地操作，不上传数据；
- 不含任何游戏文件；devilmc-nx 版权归 jetstrike94；
- 备份路径：`F:\save-backups\devilmc-nx\`；
- 修改前请备份，修改时关闭游戏。
- 本工具不包含任何游戏文件（不含游戏本体、`.nro`、`.ff`、存档等）。
- 原项目 devilmc-nx 1.0 存在存档问题（无法覆盖已有存档，只能空槽新建）；原项目更新修复后本工具将停止更新。
- 本工具使用 AI 工具辅助开发（DeepSeek-V4.1-Flash）。
