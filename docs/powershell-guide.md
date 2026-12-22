# Codex 本机 PowerShell 适配速查

> 适用环境：Windows 11 专业版 21H2，Build 22000.1696，zh-CN  
> 实测日期：2026-12-21  
> 目标：让 Codex 在当前 Windows 环境下少踩 PowerShell 的坑，直接选对 shell 和命令路径。

## 一、结论先行

| 场景 | 推荐做法 | 原因 |
|---|---|---|
| 普通文件、目录、环境变量、简单批处理 | 用 `C:\Windows\System32\cmd.exe` | 稳定、启动快，不受 PowerShell 崩溃影响 |
| 需要 POSIX 管道、文本处理、grep/sed 风格命令 | 用 `D:\software\Git\bin\bash.exe` 执行 `.sh` 脚本 | Git Bash 可用，且能看到 git/node/python/rg/curl/tar/ssh |
| 必须执行 PowerShell 脚本 | 用 Windows PowerShell 5.1：`C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe` | 本机 5.1 可正常启动和执行 |
| 需要调用 PowerShell 7 | **不要调用 Codex 内置 pwsh** | 内置 PowerShell 7.7.0 在本机启动即崩，报 CET 致命错误 |
| 中文文本/中文路径/中文输出 | 用 UTF-8 BOM 的 `.ps1` 文件，或改用 Git Bash + `PYTHONUTF8=1` | Windows PowerShell 命令行参数会破坏非 ASCII 字符 |
| 在 PowerShell 里调用 git/node/python/rg | 使用绝对路径，或先通过 `cmd.exe` 包一层 | Codex 启动的子 PowerShell 可能继承损坏的 `PATHEXT`，裸命令找不到 |
| 远端 Linux 执行 Windows 生成的 `.sh` | 必须 LF 行尾；CRLF 会让每行末尾带 CR |

**一句话记忆：能用 cmd 就用 cmd；要 POSIX 就用 Git Bash；必须 PowerShell 就用系统 5.1 + UTF-8 BOM 脚本；内置 pwsh 直接跳过。**

## 二、这次到底坏在哪

### 1. 内置 PowerShell 7.7.0 在本机必崩

Codex 自带路径：

```text
%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe
```

启动即返回：

```text
Fatal error.
Your Windows doesn't fully support CET. Please install all available Windows updates.
```

- 退出码：`2148734214`（十六进制 `0x80131506`）
- 版本：PowerShell 7.7.0
- 不是脚本语法问题，也不是项目目录问题；连 `pwsh.exe -NoLogo -NoProfile -Command "Write-Output OK"` 都会崩。
- 系统是 Windows 11 21H2 Build 22000.1696，属于较旧分支；这不是普通 PowerShell 脚本能绕过的错误。

### 2. 系统自带的 Windows PowerShell 5.1 是可用的

```text
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe
```

实测版本：`5.1.22000.1335`。

- 直接启动执行 ASCII 命令：正常。
- 执行 `.ps1` 文件：正常。
- 在 Codex 的 Windows sandbox 里执行：正常。
- 通过 `cmd.exe` 调起：正常。

### 3. Codex 的 `shell: powershell.exe` 模式不可靠

在 Codex 的 `exec_command` 里显式把 `shell` 设成 `powershell.exe` 或 Windows PowerShell 绝对路径时，曾出现：

- 直接崩溃退出，退出码 `-2146233082` / `0x80131506`；
- 命令还没执行就输出 CET fatal error。

同样的命令改用 `cmd.exe` 作为工具 shell、或者先写成 `.ps1` 再由 `cmd.exe` 调 Windows PowerShell，则能正常执行。

**建议：Codex 里不要用 `shell: powershell.exe`；默认用 `cmd.exe` 或 Git Bash。**

### 4. PATH / PATHEXT 的坑

在 Codex 直接拉起的 PowerShell 子进程里，曾观察到：

```text
PathEXT=.CPL
```

而正常 cmd 环境里是：

```text
PATHEXT=.COM;.EXE;.BAT;.CMD;.VBS;.VBE;.JS;.JSE;.WSF;.WSH;.MSC
```

结果：

- 直接执行 `git`、`node`、`python`、`rg` 等裸命令时，PowerShell 可能报“无法将 xxx 项识别为 cmdlet”；
- 但用绝对路径 `& 'D:\software\Git\cmd\git.exe' --version` 可以工作；
- 通过 `cmd.exe` 启动 PowerShell 脚本时，脚本里的 `Get-Command git/node/python/rg` 又能找到对应路径。

### 5. 中文/编码的坑

当前系统区域：

- `CurrentCulture` / `CurrentUICulture`：`zh-CN`
- `[Console]::OutputEncoding`：`gb2312`（代码页 936）

实测发现：

- 直接在 PowerShell 命令行参数里传中文，比如 `-Command "Write-Output 中文"`，中文会变成 U+FFFD 替换字符；
- 在脚本文件里使用中文，如果文件保存为 **UTF-8 with BOM**，并且脚本开头设置 UTF-8 输出编码，则中文正常；
- 在 Git Bash 中运行 `PYTHONUTF8=1 python ...` 时，中文输出正常；
- 在 Git Bash 里如果 Python 不加 `PYTHONUTF8=1`，默认 stdout 可能是 GBK，建议统一加。

## 三、本机实测可用性清单

### 可以正常使用

| 工具 | 本机路径 | 实测版本 / 说明 |
|---|---|---|
| Windows PowerShell 5.1 | `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe` | 5.1.22000.1335 |
| Command Prompt | `C:\Windows\System32\cmd.exe` | 正常 |
| Git Bash | `D:\software\Git\bin\bash.exe` | GNU bash 5.2.37 |
| Git | `D:\software\Git\cmd\git.exe` | git 2.53.0.windows.2 |
| Node.js | `D:\software\nodejs\node.exe` | v24.14.1 |
| npm | `D:\software\nodejs\npm.cmd`（用 cmd.exe 调） | 11.11.0 |
| Python | `D:\software\Python\Python314\python.exe` | Python 3.14.4 |
| ripgrep | `%LOCALAPPDATA%\OpenAI\Codex\bin\329a9fcf9b43c92b\rg.exe` | ripgrep 15.2.0 |
| GitHub CLI | `%LOCALAPPDATA%\Programs\GitHub CLI\bin\gh.exe` | gh 2.93.0；需登录 |
| Java | `D:\software\jdk-21.0.10\bin\java.exe` | 21.0.10 |
| Maven | `D:\software\apache-maven-3.9.14\bin\mvn.cmd`（用 cmd.exe 调） | 3.9.14 |
| curl | `C:\Windows\System32\curl.exe` | 7.83.1 |
| tar | `C:\Windows\System32\tar.exe` | bsdtar 3.5.2 |
| SSH | `D:\software\Git\usr\bin\ssh.exe` | OpenSSH 10.2p1 |
| Docker CLI | `%LOCALAPPDATA%\Programs\DockerDesktop\resources\bin\docker.exe` | 29.6.2；CLI 可用 |
| WSL | `C:\Windows\System32\wsl.exe` | WSL 2 存在；只有 docker-desktop 发行版且处于 Stopped |
| Codex sandbox | `codex.exe sandbox ...` | 沙箱内 cmd 与 Windows PowerShell 均可用 |

### 不能用 / 需要额外条件

| 工具或方式 | 实测现象 | 处理建议 |
|---|---|---|
| Codex 内置 `pwsh.exe` | 启动即 CET fatal error，退出码 2148734214 | 不要调用；改用 Windows PowerShell 5.1 或 cmd/Git Bash |
| `exec_command` 的 `shell: "powershell.exe"` | 作为工具 shell 启动时可能直接崩溃 | 改用 `shell: "cmd.exe"`，或写 `.ps1` 由 cmd 调起 |
| Codex 启动的 PowerShell 里的裸 `git/node/python/rg` | 可能因 `PATHEXT` 异常而找不到 | 用绝对路径，或通过 `cmd.exe` 调 PowerShell 脚本 |
| `C:\Windows\System32\OpenSSH\ssh.exe` | 存在，但 `ssh -V` 退出码 255 且无输出 | 改用 Git 自带 `D:\software\Git\usr\bin\ssh.exe` |
| Docker daemon 命令（`docker ps` 等） | CLI 在，但 Docker Desktop 引擎 pipe 未运行 | 先启动 Docker Desktop |
| `gh auth status` | CLI 可用，但未登录 | 执行 `gh auth login` |
| WSL 内 Linux 命令 | 只有 docker-desktop 发行版，且处于 Stopped | 如需要真正 Linux，先安装并启动发行版 |
| 直接在 `-Command` 参数里传中文 | 中文变 U+FFFD | 中文写进 UTF-8 BOM 的 `.ps1` 文件，或改用 Git Bash |

## 四、可直接复制的命令配方

### 0. Codex `exec_command` 必读（2026-12-22 补测）

当工具参数为 `shell: "cmd.exe"` 时，外层已经是 `cmd.exe /c <cmd>`。此时 `cmd` 字符串里的双引号会被转义成字面量 `\"`，不会再充当参数分组符；再套一层 `cmd.exe /d /c "..."` 也会失败。

以下写法在 Codex 工具里会失败：

```text
C:\Windows\System32\cmd.exe /d /c "cd /d C:\path && git status --short"
"%LOCALAPPDATA%\OpenAI\Codex\bin\329a9fcf9b43c92b\rg.exe" -n "a|b" C:\path\file
D:\software\Python\Python314\python.exe -c "import sys; print(sys.version)"
D:\software\Git\bin\bash.exe -lc "pwd && git status"
```

原因分别会是：`'\"...\"' is not recognized`、可执行文件被引号包成非法命令、Python `SyntaxError`、Bash `unexpected EOF while looking for matching`。

以下写法可以稳定执行：简单命令保持无引号；复杂命令写进 `work\task.*` 脚本文件，再用短路径无引号调用。

```text
cd /d C:\path && git status --short && dir /b
%LOCALAPPDATA%\OpenAI\Codex\bin\329a9fcf9b43c92b\rg.exe -n -e a -e b C:\path\file
D:\software\Python\Python314\python.exe work\task.py
D:\software\Git\bin\bash.exe work\task.sh
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File work\task.ps1
```

脚本文件内部可以正常使用引号、管道、正则和 heredoc，因为 cmd 不会解析脚本正文。若脚本发给远端 Linux，必须用 LF：`Path("work/task.sh").write_text(s, encoding="utf-8", newline="\n")`，或传输端 `data.replace(b"\r\n", b"\n")`。远端退出码看 `<<<RESULT_END:N>>>`。`C:\Windows\System32\bash.exe` 是 WSL 存根，会报 `execvpe(/bin/bash)`，不要用它；Git Bash 是 `D:\software\Git\bin\bash.exe`。另外，`rg` 退出码 1 且无输出通常只是“没匹配到”，不是执行失败。

下面的 1-3 节适用于普通终端，或用于编写脚本正文；在 Codex 工具里优先按本节方式调用。

### 1. cmd：最简单最稳

```bat
cd /d C:\path\to\project & dir
```

```bat
where git & where node & where python & where rg
```

### 2. Git Bash：适合文本处理、grep、sed、find 风格

```bat
D:\software\Git\bin\bash.exe -lc "pwd; git --version; node --version; python --version; rg --version"
```

```bat
D:\software\Git\bin\bash.exe -lc "find . -maxdepth 2 -type f | sort | head -50"
```

带中文输出的 Python：

```bat
D:\software\Git\bin\bash.exe -lc "PYTHONUTF8=1 python -c \"import sys; sys.stdout.reconfigure(encoding='utf-8'); print('中文输出正常')\""
```

### 3. Windows PowerShell 5.1：必须跑 PowerShell 时

推荐先写 `.ps1` 文件，文件编码用 **UTF-8 with BOM**，开头加：

```powershell
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
```

然后通过 cmd 启动：

```bat
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File work\task.ps1
```

在 PowerShell 脚本里调用工具，尽量显式写路径：

```powershell
$git    = 'D:\software\Git\cmd\git.exe'
$node   = 'D:\software\nodejs\node.exe'
$python = 'D:\software\Python\Python314\python.exe'
$rg     = "$env:LOCALAPPDATA\OpenAI\Codex\bin\329a9fcf9b43c92b\rg.exe"

& $git --version
& $node --version
& $python --version
& $rg --version
```

### 4. 在 Codex 里调用 PowerShell 的最小安全模板

如果你要让 Codex 执行一段 PowerShell，优先让 Codex 写成脚本文件，再调用：

```text
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File work\task.ps1
```

不要在 Codex 里使用：

```text
shell: powershell.exe
shell: pwsh.exe
```

## 五、常见问题速查

| 现象 | 最可能原因 | 处理 |
|---|---|---|
| `Fatal error. Your Windows doesn't fully support CET...` | 调用了内置 pwsh 7.7.0 | 改用系统 PowerShell 5.1 或 cmd |
| `无法将“git”项识别为 cmdlet` | 子 PowerShell 的 PATH/PATHEXT 异常 | 用绝对路径或经 cmd 调 PowerShell 脚本 |
| 中文变成 `?` / `�` / U+FFFD | 命令行参数编码或控制台 GBK | 用 UTF-8 BOM 的 `.ps1`，或 Git Bash + `PYTHONUTF8=1` |
| `'\"...\"' is not recognized` / `SyntaxError` / Bash `unexpected EOF` | 在 `exec_command` 的 cmd 字符串里用了双引号或嵌套 `cmd /d /c` | 改用无引号简单命令，或把复杂逻辑写入 `work\task.cmd/.sh/.py/.ps1` 再无引号调用 |
| `execvpe(/bin/bash)` / WSL relay 报错 | 调用了 `C:\Windows\System32\bash.exe` | 改用 `D:\software\Git\bin\bash.exe` 执行 `.sh` 脚本 |
| `rg` 退出码 1 且无输出 | 没匹配到内容 | 不是 shell 执行失败；修改模式或确认路径 |
| Linux 输出出现 `+CR` / `120CR` / `fileCR` | `.sh` 是 CRLF 行尾 | 转成 LF 后再发给远端 bash |
| `docker ps` 报 pipe 连接失败 | Docker Desktop 未启动 | 启动 Docker Desktop 后重试 |
| `gh auth status` 报未登录 | 未配置 GitHub CLI 登录 | 执行 `gh auth login` |
| `ssh -V` 退出码 255 且无输出 | 系统 OpenSSH 的异常 | 改用 `D:\software\Git\usr\bin\ssh.exe` |
| `wsl` 里没有可用 Linux | 只安装了 docker-desktop 发行版且停止 | 安装/启动 WSL 发行版 |

## 六、环境变更后的复测

在 Codex 的 `shell: "cmd.exe"` 或普通终端里用无引号命令复测：

```bat
where powershell
where pwsh
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -Command Write-Output PS51_OK
%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe -NoLogo -NoProfile -Command Write-Output PWSH_OK
D:\software\Git\cmd\git.exe --version
D:\software\nodejs\node.exe --version
D:\software\Python\Python314\python.exe --version
```

- `PS51_OK`：系统 Windows PowerShell 正常。
- `PWSH_OK` 不再出现 CET 报错：说明内置 pwsh 可能已修复，可以重新评估。
- 如果 `pwsh` 仍报 CET：继续使用本文的 cmd / Git Bash / PowerShell 5.1 方案。

维护 skill 时只记录复测过的稳定事实，不要写入凭据、token、私有地址或本机敏感信息。
