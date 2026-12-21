# Windows Codex shell policy

Before running shell commands on this Windows machine, use the `codex-windows-powershell` skill.

- Never invoke the Codex-bundled `pwsh.exe` if it crashes with the CET fatal error.
- Prefer `cmd.exe` for simple commands, Git Bash for POSIX pipelines, and Windows PowerShell 5.1 invoked through `cmd.exe` with `-NoProfile -ExecutionPolicy Bypass -File <script.ps1>` for PowerShell work.
- Do not pass Chinese or other non-ASCII text as Windows PowerShell command-line arguments. Use a UTF-8-with-BOM `.ps1` file, or Git Bash with `PYTHONUTF8=1`.
- Use absolute tool paths when a Codex-launched PowerShell child cannot resolve bare commands because of `PATHEXT`.
- After a Windows, PowerShell, Codex, or toolchain update changes a verified behavior, update the `codex-windows-powershell` skill in the same session.
- Do not modify the PowerShell profile, system/user environment variables, registry, or `config.toml` unless the user explicitly asks.
