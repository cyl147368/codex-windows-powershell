---
name: codex-windows-powershell
description: Use on Windows when Codex runs shell commands, scripts, Git, Node, Python, or PowerShell tools and the bundled pwsh crashes, PowerShell shell mode is unreliable, PATH/PATHEXT is damaged, or Chinese encoding breaks.
---

# Codex + Windows PowerShell on this host

This skill records a tested Windows shell strategy. It is especially relevant on Windows 11 21H2 build 22000 with Codex's bundled PowerShell 7.7.0.

Last verified: 2026-12-22 (exec_command + cmd quoting behavior).

## Core rules

1. Do not invoke the Codex-bundled `pwsh.exe`. If it fails with exit code `2148734214` (`0x80131506`) and `Fatal error. Your Windows doesn't fully support CET...`, switch immediately to Windows PowerShell 5.1, `cmd.exe`, or Git Bash.
2. Do not set Codex's `exec_command` shell to `powershell.exe` or `pwsh.exe` when it aborts before execution. Use `shell: "cmd.exe"` for simple commands.
3. Use `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe` for PowerShell 5.1.
4. Use `D:\software\Git\bin\bash.exe` when Git Bash is installed and POSIX pipelines are needed. Put pipelines in a `.sh` file instead of passing `-lc "..."` through the Codex `cmd.exe` shell.
5. Call executables by absolute path when a Codex-launched PowerShell child cannot resolve bare commands because `PATHEXT` is damaged.
6. Never pass Chinese or other non-ASCII text as Windows PowerShell command-line arguments. Write non-ASCII text into a UTF-8-with-BOM `.ps1` file, or use Git Bash with `PYTHONUTF8=1`.
7. When calling `exec_command` with `shell: "cmd.exe"`, the runner already wraps the command in `cmd.exe /c`. Do not add another `cmd.exe /d /c`, and do not put double quotes in the `cmd` string: quotes arrive as literal `\"` or `"` and break argument grouping. Put complex commands in a short ASCII-named script file and invoke it unquoted.
8. Never invoke `C:\Windows\System32\bash.exe`; it is the WSL stub and fails with `execvpe(/bin/bash): No such file or directory`.
9. When a `.sh` file generated on Windows is sent to remote Linux via `bash -s`, force LF line endings. CRLF causes `set: +CR`, `head: invalid number of lines: 120CR`, `sed: cant read fileCR`, and paths with trailing CR. Write with `newline="\n"` or normalize `b"\r\n"` to `b"\n"` before sending.
10. Trust the remote marker `<<<RESULT_END:N>>>` over the local Python exit code when a wrapper only streams socket output.

## Why each fallback is needed

- Codex-bundled PowerShell 7.7.0 may abort at startup on older Windows builds. This is a runtime/OS compatibility problem, not a script syntax error.
- `exec_command` with a PowerShell shell is not reliable in this environment: commands that work when spawned directly can abort before producing output.
- A directly launched Windows PowerShell child can inherit an abnormal `PATHEXT` such as `.CPL`, so `git`, `node`, `python`, and `rg` are not found even though they exist on disk.
- Launching PowerShell scripts through `cmd.exe` restored normal path resolution in testing.
- In the Codex `exec_command` runner with `shell: "cmd.exe"`, double quotes are escaped before cmd parses them. `cmd.exe /d /c "echo OK"` fails as `'\"echo OK\"' is not recognized`, `"C:\path\rg.exe"` fails as an executable, and `python -c "code"` arrives with literal quote characters. Unquoted simple commands and script files work.

## Safe recipes

### Critical: exec_command + cmd quoting (verified 2026-12-22)

Bad — nested cmd and quotes inside the tool's `cmd` string:

```text
C:\Windows\System32\cmd.exe /d /c "cd /d C:\path && git status --short"
"C:\...\rg.exe" -n "a|b" C:\path\file
python.exe -c "import x; print(x)"
D:\software\Git\bin\bash.exe -lc "pwd && git status"
```

Good — unquoted simple commands:

```text
cd /d C:\path && git status --short && dir /b
%LOCALAPPDATA%\OpenAI\Codex\bin\329a9fcf9b43c92b\rg.exe -n -e a -e b C:\path\file
D:\software\Python\Python314\python.exe work\task.py
```

Good — put complex commands in a short ASCII-named script file and invoke it unquoted:

```text
D:\software\Git\bin\bash.exe work\task.sh
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File work\task.ps1
```

### PowerShell script

Save the script as UTF-8 with BOM. Put this at the top:

```powershell
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
```

Run it with `shell: "cmd.exe"` and no additional cmd wrapper or quotes:

```text
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File work\task.ps1
```

### cmd for simple commands

```text
cd /d C:\path && git status --short && dir /b
where git
```

### Git Bash for POSIX pipelines

Create `work\task.sh`, then run it unquoted:

```text
D:\software\Git\bin\bash.exe work\task.sh
```

Inside the `.sh` file, normal Bash quoting and pipelines are safe. Set `PYTHONUTF8=1` when Python must print Chinese.

### Absolute paths inside PowerShell

```powershell
$git    = 'D:\software\Git\cmd\git.exe'
$node   = 'D:\software\nodejs\node.exe'
$python = 'D:\software\Python\Python314\python.exe'
$rg     = "$env:LOCALAPPDATA\OpenAI\Codex\bin\329a9fcf9b43c92b\rg.exe"
& $git --version
```

Resolve the actual paths on the host before running; the values above are examples from the tested machine.

## Troubleshooting

- Exit code `2148734214` or `-2146233082`: bundled `pwsh`/CET crash. Switch to Windows PowerShell 5.1, `cmd.exe`, or Git Bash.
- `CommandNotFoundException` for a tool that exists: damaged `PATHEXT`. Use an absolute path or launch through `cmd.exe`.
- `'\"...\"' is not recognized` or broken `-c` / regex arguments: quotes or a nested `cmd /d /c` were used in `exec_command`'s `cmd` string. Move the logic into `work\task.cmd`, `.sh`, `.py`, or `.ps1` and invoke it unquoted.
- `execvpe(/bin/bash)` or WSL relay errors: `C:\Windows\System32\bash.exe` was called. Use `D:\software\Git\bin\bash.exe` with a `.sh` script.
- `rg` exit code 1 with no output usually means "no matches", not a shell failure.
- `?` / U+FFFD in Chinese output: set UTF-8 console encoding, and keep Chinese out of command-line arguments.
- `docker ps` cannot connect to a pipe: start Docker Desktop.
- `gh auth status` says not logged in: run `gh auth login`.
- Windows OpenSSH `ssh.exe` exits 255 with no output: use Git's `ssh.exe` when available.
- `wsl` has no usable distribution: install/start one; `docker-desktop` alone is not a Linux shell.

## Maintenance protocol

This skill is static Markdown and does not evolve in the background. Update it only when a Codex session re-tests a changed environment:

1. Re-run the relevant command at least twice before changing a rule.
2. Record the date, exact command, exit code, and observed output.
3. Update this file and, when present, the companion guide in the same session.
4. Never store credentials, tokens, private endpoints, or personal machine names.
