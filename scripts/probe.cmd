@echo off
setlocal EnableExtensions

echo == Codex Windows Shell Probe ==
echo OS:
ver
echo.

set "PS51=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "PWSH=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe"
set "GITBASH=D:\software\Git\bin\bash.exe"

echo [1/6] Windows PowerShell 5.1
if exist "%PS51%" (
  "%PS51%" -NoLogo -NoProfile -Command "Write-Output PS51_OK" 2>&1
) else (
  echo MISSING: %PS51%
)

echo [2/6] Codex bundled pwsh
if exist "%PWSH%" (
  "%PWSH%" -NoLogo -NoProfile -Command "Write-Output PWSH_OK" 2>&1
  if errorlevel 1 echo PWSH_FAILED
) else (
  echo NOT_FOUND: %PWSH%
)

echo [3/6] Git Bash
if exist "%GITBASH%" (
  "%GITBASH%" -lc "git --version; node --version; python --version" 2>&1
) else (
  echo NOT_FOUND: %GITBASH%
)

echo [4/6] Tool lookup in cmd
where git 2>&1
where node 2>&1
where python 2>&1
where rg 2>&1

echo [5/6] Docker CLI and daemon
where docker 2>&1
docker ps --format "{{.Names}}" 2>&1

echo [6/6] GitHub CLI
where gh 2>&1
gh --version 2>&1

echo.
echo Probe finished. Read the output above before choosing a shell.
exit /b 0
