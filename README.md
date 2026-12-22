# Codex / Claude Windows PowerShell Survival Kit

一套给 Codex 和 Claude Code 在 Windows 上使用的 PowerShell 排障与命令速查，重点解决：

- Codex 自带 `pwsh.exe` 在当前 Windows 版本上启动即崩；
- Codex 直接使用 `powershell.exe` 作为 shell 时不稳定；
- PowerShell 子进程继承异常 `PATHEXT`，导致 `git`、`node`、`python` 等裸命令找不到；
- 中文文本通过 PowerShell 命令行参数时乱码；
- Codex `exec_command` 的 `cmd.exe` 模式里，双引号会被转义成字面量 `\"`，嵌套 `cmd /d /c`、`python -c "..."`、`rg "a|b"` 会失败；
- 误用 `C:\Windows\System32\bash.exe` 会落到 WSL 存根并报 `execvpe(/bin/bash)`；
- Windows 生成的 CRLF `.sh` 发给远端 Linux `bash -s` 后每行末尾带 CR，导致 `set: +CR`、`head: invalid number of lines: 120CR` 等连锁失败；
- 内置 OpenSSH、Docker daemon、GitHub CLI 登录等常见环境问题。

本次实测环境：

- Windows 11 专业版 21H2，Build `22000.1696`
- 系统自带 Windows PowerShell `5.1.22000.1335`
- Codex 自带 PowerShell `7.7.0`

## 结论

| 场景 | 推荐 |
|---|---|
| 普通文件、目录、环境变量、批处理 | `cmd.exe` |
| POSIX 管道、文本处理、grep/sed 风格命令 | Git Bash |
| 必须执行 PowerShell | Windows PowerShell 5.1 + `.ps1` 脚本 |
| PowerShell 7 | 避免调用 Codex 自带 `pwsh.exe` |
| 中文输入输出 | UTF-8 BOM 的 `.ps1`，或 Git Bash + `PYTHONUTF8=1` |
| 在 PowerShell 里调用工具 | 绝对路径，或先经 `cmd.exe` 调起 |

内置 `pwsh.exe` 的典型故障：

```text
Fatal error.
Your Windows doesn't fully support CET. Please install all available Windows updates.
```

退出码：`2148734214` (`0x80131506`)。

## 快速使用

### Codex

### 1. 安装 skill

把本仓库的 [`SKILL.md`](./SKILL.md) 复制到：

```text
%USERPROFILE%\.codex\skills\codex-windows-powershell\SKILL.md
```

如果希望每个项目、每次新会话都强制参考它，把 [`AGENTS.example.md`](./AGENTS.example.md) 的内容复制到：

```text
%USERPROFILE%\.codex\AGENTS.md
```

### Claude Code

把 Claude 兼容版 skill 复制到：

```text
%USERPROFILE%\.claude\skills\windows-powershell-safe\SKILL.md
```

文件在仓库中的位置：

```text
claude-code\windows-powershell-safe\SKILL.md
```

Claude Code 在 Windows 上通常使用 Git Bash，因此日常命令优先用 POSIX 语法；只有 WMI、注册表、服务、COM 等 Windows 专属任务才需要转 Windows PowerShell 5.1。

### 运行环境探针

```bat
scripts\probe.cmd
```

### 通过 cmd 调 Windows PowerShell 5.1

普通终端里可以：

```bat
scripts\run_ps.cmd -File work\task.ps1
```

也可以直接执行脚本文件：

```text
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File work\task.ps1
```

如果在 Codex 工具里已经用了 `shell: "cmd.exe"`，不要再套一层 `cmd.exe /d /c "..."`，也不要在 `cmd` 字符串里放双引号；把复杂命令写进 `work\task.cmd` / `.sh` / `.py` / `.ps1`，再用无引号的短路径调用。

完整说明见 [`docs/powershell-guide.md`](./docs/powershell-guide.md)。

## 最小避坑规则

1. 不要把 Codex 的 `shell` 参数设为 `powershell.exe` 或 `pwsh.exe`。
2. 不要直接调用 Codex 缓存目录里的 `pwsh.exe`。
3. 需要 PowerShell 时，用系统路径：

   ```text
   C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe
   ```

4. 中文内容放进 UTF-8 BOM 的 `.ps1` 文件，不要直接塞进 PowerShell 命令行参数。
5. 在 PowerShell 里调用第三方工具时，优先使用绝对路径。
6. `exec_command` + `shell: "cmd.exe"` 时，工具本身已经包了一层 `cmd /c`；不要写双引号、不要再套 `cmd /d /c`。复杂逻辑写成 `work\task.*` 脚本文件，无引号调用。
7. 不要用 `C:\Windows\System32\bash.exe`；Git Bash 的路径是 `D:\software\Git\bin\bash.exe`。
8. `rg` 退出码为 1 且没有输出通常只是“没匹配到”，不是 shell 执行失败。

## 许可

本仓库未附带许可证；如需再分发或商用，请先确认使用条款。
