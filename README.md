# DMC4 存档管理器（devilmc-nx）

适用于 **[jetstrike94/devilmc-nx](https://github.com/jetstrike94/devilmc-nx)**（原游戏项目）的《鬼泣 4》Switch 移植版 **1.0** 的 Windows 存档管理工具。
该项目中文整合包资源由我（**一个没有人看的UP主**）提供。由于该 1.0 版本存在存档 bug（游戏内无法覆盖已有存档、只能在空槽新建），因此开发了此工具：**把旧槽位删除成空槽，就可以继续在空槽存档**。

> **说明**  
> - **原项目 devilmc-nx 1.0 存在存档问题**：游戏内**无法覆盖已有存档，只能在空槽新建**；本工具把旧槽位删除成空槽，从而继续在空槽存档。  
> - **本工具不包含任何游戏文件**（不含游戏本体、`.nro`、`.ff`、游戏存档等），只处理你自己电脑上的 `savegame.txt`。  
> - **本工具将在原项目（devilmc-nx）更新并修复存档问题后停止更新**，届时请直接使用原项目。  
> - 本工具使用 AI 工具辅助开发（DeepSeek-V4.1-Flash）。

> 当前版本：**1.6** ｜ Windows PowerShell + WinForms，无需安装、不依赖浏览器。

---

## 功能

- 查看 16 个存档槽位：状态（有存档 / 空 / 异常(缺头部)）、保存时间（本地 UTC+8 与 UTC）、非零字节、偏移
- **删除所选槽（清空）**：把该槽位整条 0xFE8 记录清零 → 变成空槽
- **备份存档（ZIP）**：保存到 `F:\save-backups\devilmc-nx\`（包含 `savegame.txt` 和 `.header`）
- **从备份还原…**：支持 `.zip` 或 `savegame.txt`
- **撤销所有修改** / **保存修改**（保存前自动备份一次）
- 自动定位默认存档路径（默认 `F:`，可下拉选择或手动输入盘符并记住）；找不到时可手动选择 `savegame.txt`
- 内置 **说明 / 教程 / 更多信息** 窗口
- 界面优化：标题栏、分组布局、配色按钮、状态栏
- **简体中文 / English 双语切换**（界面里的 Language 选择，选择会记住）

## 使用（教程）

1. **先退出游戏**。
2. 建议先点「备份存档(ZIP)」，备份保存在 `F:\save-backups\devilmc-nx\`。
3. 双击 `dmc4_save_manager.bat` 启动；工具会自动定位（默认 `F:`）：
   `F:\switch\devilmc-nx\renut\<用户>\434307DF\00000001\DevilMayCry4\savegame.txt`
   如果存档不在 F 盘：在界面「存档盘符」里选择一个盘符，或直接手动输入（如 `G:`、`G:\`），再点「扫描并载入」。
4. 列表里 1–16 是 16 个存档槽。
5. 选中一个槽，点「删除所选槽（清空）」——该槽变成空槽。
6. 点「保存修改」写回 `savegame.txt`（保存前会自动备份一次）。
7. 读档异常时，用「从备份还原…」恢复。
8. 修改时游戏必须退出；出问题先用备份还原。

## 技术说明（存档结构）

`devilmc-nx` 的 `savegame.txt`：

- 大小：79,312 字节（0x135D0）
- 16 个槽位，每个槽位 0xFE8 字节，从 **0x3740** 开始，步长 0xFE8
- 每个槽位：**前 0xC0 字节是头部**（时间、进度名、统计等），**后 0xF28 字节是存档数据**
  - 保存时间在槽位头部起始处：8 个 big-endian u16，依次为 年/月/星期/日/时/分/秒/毫秒（文件里按 UTC 存）
- 空槽 = 数据区全 0

**注意：** 早期版本曾提供「复制槽位」「修改时间」功能，但会造成存档异常（进度名称丢失、无声音），已移除（见 CHANGELOG）。当前只保留删除（清空）功能。

## 文件

```
dmc4_save_manager.bat   双击启动
dmc4_save_manager.ps1   PowerShell 主程序（含双语文本，UTF-8 BOM）
README.md
CHANGELOG.md
LICENSE
OPEN_SOURCE_HANDOFF.md  开源发布交接说明
```

## 环境要求

- Windows 10/11（自带 Windows PowerShell 5.1）
- 无需安装任何东西；不需要联网
- 全部操作在本机完成，不上传任何数据

## 已知限制

- 只支持 `devilmc-nx` 1.0 的 `savegame.txt`（其他游戏/版本布局可能不同）
- 只保留「删除槽位」操作；不提供复制槽位、修改时间（曾导致存档异常）
- 空槽的判定为「数据区全为 0」；数据存在但头部全 0 的槽会显示“异常(缺头部)”
- 备份路径固定为 `F:\save-backups\devilmc-nx\`

## 作者与链接

- 原游戏项目：<https://github.com/jetstrike94/devilmc-nx>
- AI 辅助开发：DeepSeek-V4.1-Flash（<https://github.com/deepseek-ai>）
- 我的 B 站主页：<https://space.bilibili.com/122607497>
- 我的 GitHub 主页：<https://github.com/GreenieSparkles>
- 我的 QQ 群：1107681958（第二代掌机主机游戏机广场舞AI八卦搬史考学考研考编综合学习病友群）

## 许可

[MIT License](LICENSE) © 2026 Greenie Sparkles（一个没有人看的UP主）

本工具不含任何游戏文件；`devilmc-nx` 项目的版权归其作者 jetstrike94 所有。
