---
name: windows-powershell-safe
description: Use on Windows whenever Claude Code runs shell commands, PowerShell, Git Bash, Python, Node, Git, or scripts, especially when pwsh crashes, PATH lookup fails, quoting breaks, or Chinese text becomes garbled.
---

# Windows PowerShell Safe

Practical shell rules for this Windows 11 host. The most important distinction: use Git Bash for normal shell work, and use Windows PowerShell 5.1 only when Windows-specific functionality is required.

## Decision tree

1. **Normal shell commands, pipelines, text processing:** use the Bash tool (Git Bash).
2. **Simple Windows-native file, environment, or process commands:** `cmd.exe` is stable too.
3. **WMI, registry, services, COM, Windows APIs:** write a `.ps1` file and run it with Windows PowerShell 5.1.
4. **PowerShell 7 (`pwsh.exe`):** avoid it on this host if it aborts with the CET error.

## Critical rules

- When a `.sh` file generated on Windows is sent to remote Linux via `bash -s`, force LF line endings. CRLF produces `set: +CR`, `head: invalid number of lines: 120CR`, and `sed: cant read fileCR`. Trust the remote marker `<<<RESULT_END:N>>>` over the local Python exit code.
1. Do not call PowerShell 7 if it fails at startup with:

   ```text
   Fatal error. Your Windows doesn't fully support CET. Please install all available Windows updates.
   ```

   Exit code `2148734214` (`0x80131506`) means the runtime/OS combination is unstable. Fall back to Windows PowerShell 5.1 or Git Bash.

2. For PowerShell scripts, use the system binary:

   ```text
   C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe
   ```

   Invoke it with:

   ```bash
   "/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe" \
     -NoLogo -NoProfile -ExecutionPolicy Bypass -File "C:/path/to/script.ps1"
   ```

3. Do not pass Chinese or other non-ASCII text as PowerShell command-line arguments. Put non-ASCII content inside a UTF-8-with-BOM `.ps1` file, and start the script with:

   ```powershell
   [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
   [Console]::InputEncoding  = [System.Text.Encoding]::UTF8
   ```

4. In Git Bash, set `PYTHONUTF8=1` when Python may print or read Chinese:

   ```bash
   PYTHONUTF8=1 python script.py
   ```

5. If a Windows PowerShell child cannot resolve `git`, `node`, `python`, or `rg`, its `PATHEXT` may be damaged. Use absolute paths or invoke the tool from Git Bash / `cmd.exe` instead.

6. Do not use PowerShell operators (`$env:`, `Get-ChildItem`, `;`) in the Bash tool, and do not use POSIX syntax (`&&`, `|`, single quotes) inside PowerShell. Pick one shell and stay in its syntax.

## Tested on this host

Works:

- Git Bash: `D:\software\Git\bin\bash.exe`
- `cmd.exe`: `C:\Windows\System32\cmd.exe`
- Windows PowerShell 5.1: `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe`
- Git, Node.js, npm, Python 3.14, ripgrep, GitHub CLI, Java 21, Maven, curl, tar
- Git's SSH: `D:\software\Git\usr\bin\ssh.exe`
- Docker CLI (daemon must be started separately)

Avoid or needs setup:

- PowerShell 7.7.0 bundled in the Codex runtime: CET startup crash
- Windows OpenSSH `C:\Windows\System32\OpenSSH\ssh.exe`: exit 255 with no output; use Git's SSH
- Docker daemon commands: Docker Desktop engine must be running
- WSL Linux commands: only the stopped `docker-desktop` distribution is present
- Bare tool names in a restricted PowerShell child: use absolute paths

## Useful examples

### Git Bash (preferred)

```bash
pwd
git status --short
python --version
rg --files
```

### Git Bash paths

Windows `C:\work\app` is `/c/work/app`; `D:\software` is `/d/software`. Quote paths with spaces.

### Run a Windows PowerShell script

```bash
"/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe" \
  -NoLogo -NoProfile -ExecutionPolicy Bypass \
  -File "C:/path/to/task.ps1"
```

### Check whether PowerShell 7 has recovered

```bash
"/c/Users/<user>/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe" \
  -NoLogo -NoProfile -Command "Write-Output PWSH_OK"
```

Only return to PowerShell 7 after this succeeds and the result is reproducible.

## Maintenance protocol

This skill is static Markdown and does not evolve in the background. Update it only after re-testing a changed environment:

1. Run the relevant command at least twice.
2. Record the date, exact command, exit code, and observed output.
3. Update this file and the companion guide in the same session.
4. Never store credentials, tokens, private endpoints, or personal machine names.
