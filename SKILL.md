---
name: codex-windows-powershell
description: Use on Windows when Codex runs shell commands, scripts, Git, Node, Python, or PowerShell tools and the bundled pwsh crashes, PowerShell shell mode is unreliable, PATH/PATHEXT is damaged, or Chinese encoding breaks.
---

# Codex + Windows PowerShell on this host

This skill records a tested Windows shell strategy. It is especially relevant on Windows 11 21H2 build 22000 with Codex's bundled PowerShell 7.7.0.

## Core rules

1. Do not invoke the Codex-bundled `pwsh.exe`. If it fails with exit code `2148734214` (`0x80131506`) and `Fatal error. Your Windows doesn't fully support CET...`, switch immediately to Windows PowerShell 5.1, `cmd.exe`, or Git Bash.
2. Do not set Codex's `exec_command` shell to `powershell.exe` or `pwsh.exe` when it aborts before execution. Use `shell: "cmd.exe"` for simple commands.
3. Use `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe` for PowerShell 5.1.
4. Use `D:\software\Git\bin\bash.exe -lc '...'` when Git Bash is installed and POSIX pipelines are needed.
5. Call executables by absolute path when a Codex-launched PowerShell child cannot resolve bare commands because `PATHEXT` is damaged.
6. Never pass Chinese or other non-ASCII text as Windows PowerShell command-line arguments. Write non-ASCII text into a UTF-8-with-BOM `.ps1` file, or use Git Bash with `PYTHONUTF8=1`.

## Why each fallback is needed

- Codex-bundled PowerShell 7.7.0 may abort at startup on older Windows builds. This is a runtime/OS compatibility problem, not a script syntax error.
- `exec_command` with a PowerShell shell is not reliable in this environment: commands that work when spawned directly can abort before producing output.
- A directly launched Windows PowerShell child can inherit an abnormal `PATHEXT` such as `.CPL`, so `git`, `node`, `python`, and `rg` are not found even though they exist on disk.
- Launching PowerShell scripts through `cmd.exe` restored normal path resolution in testing.

## Safe recipes

### PowerShell script

Save the script as UTF-8 with BOM. Put this at the top:

```powershell
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
```

Run it through `cmd.exe`:

```bat
C:\Windows\System32\cmd.exe /d /c "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File C:\path\to\script.ps1"
```

### cmd for simple commands

```bat
C:\Windows\System32\cmd.exe /d /c "echo hello & dir & where git & where node"
```

### Git Bash for POSIX pipelines

```bash
D:\software\Git\bin\bash.exe -lc 'pwd; git status --short; python --version; rg --files | head'
```

Use `PYTHONUTF8=1` when Python must print Chinese:

```bash
D:\software\Git\bin\bash.exe -lc 'PYTHONUTF8=1 python -c "print(\"中文输出\")"'
```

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
