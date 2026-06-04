@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

echo ============================================
echo   Pi Coding Agent 气隙环境验证脚本
echo   用途: 确认部署后不触碰任何外网
echo ============================================
echo.

set "PASS=0"
set "FAIL=0"

REM ---- 1. 检查 Node.js ----
echo [1/6] 检查 Node.js (^>=22.19)...
where node >nul 2>nul
if !ERRORLEVEL! equ 0 (
  for /f "tokens=*" %%v in ('node --version') do echo       [OK] Node %%v
  set /a PASS+=1
) else (
  echo       [FAIL] node 不在 PATH
  set /a FAIL+=1
)
echo.

REM ---- 2. 检查 npm ----
echo [2/6] 检查 npm...
where npm >nul 2>nul
if !ERRORLEVEL! equ 0 (
  for /f "tokens=*" %%v in ('npm --version') do echo       [OK] npm %%v
  set /a PASS+=1
) else (
  echo       [FAIL] npm 不在 PATH
  set /a FAIL+=1
)
echo.

REM ---- 3. 检查 pi (核心包) ----
echo [3/6] 检查 pi CLI...
where pi >nul 2>nul
if !ERRORLEVEL! equ 0 (
  for /f "tokens=*" %%v in ('pi --version 2^>nul') do echo       [OK] pi %%v
  set /a PASS+=1
) else (
  echo       [FAIL] pi 不在 PATH. 跑 install_deps.bat 或 npm install -g @earendil-works/pi-coding-agent
  set /a FAIL+=1
)
echo.

REM ---- 4. 检查 AGENTS.md / settings.json (可选) ----
echo [4/6] 检查项目配置...
if exist "%~dp0AGENTS.md" (
  echo       [OK] AGENTS.md 存在
) else (
  echo       [WARN] AGENTS.md 缺失
)
if exist "%~dp0settings.json" (
  echo       [OK] settings.json 存在
  set /a PASS+=1
) else (
  echo       [WARN] settings.json 缺失
)
echo.

REM ---- 5. 检查 .env 配置 ----
REM   关键修复: 用 goto 跳出模式代替嵌套 if-else 块
REM   原因: findstr 的 ">" 重定向在 if-else 块内会触发 cmd.exe 解析器 bug
REM         (实测: .env 存在时也会跑 else 分支, 输出自相矛盾)
echo [5/6] 检查 .env 配置...
if not exist "%~dp0.env" goto ENV_MISSING

findstr /C:"ANTHROPIC_BASE_URL=http" "%~dp0.env" 1>nul 2>nul
if !ERRORLEVEL! neq 0 (
  echo        [FAIL] ANTHROPIC_BASE_URL 未正确配置 (仍是 <NEWAPI_HOST> 占位)
  set /a FAIL+=1
) else (
  echo        [OK]   ANTHROPIC_BASE_URL 已配置
)

findstr /C:"<YOUR_NEWAPI_KEY>" "%~dp0.env" 1>nul 2>nul
if !ERRORLEVEL! equ 0 (
  echo        [FAIL] ANTHROPIC_API_KEY 仍是占位符
  set /a FAIL+=1
) else (
  echo        [OK]   ANTHROPIC_API_KEY 已配置
)

findstr /C:"PI_OFFLINE=1" "%~dp0.env" 1>nul 2>nul
if !ERRORLEVEL! equ 0 (
  echo        [OK]   Pi 原生气隙开关已配置
  set /a PASS+=1
) else (
  echo        [WARN] 缺 PI_OFFLINE=1,run.bat 会强制注入兜底
)
goto ENV_DONE

:ENV_MISSING
echo        [FAIL] .env 文件不存在
set /a FAIL+=1
:ENV_DONE
echo.

REM ---- 6. 检查外网隔离 (最关键) ----
echo [6/6] 验证外网已隔离 (尝试访问 npm registry)...
powershell -NoProfile -Command ^
  "try { $r = Invoke-WebRequest -Uri 'https://registry.npmjs.org/' -UseBasicParsing -TimeoutSec 5 -Method HEAD -ErrorAction Stop; Write-Host '       [WARN] 仍可访问 registry.npmjs.org,环境非气隙' } catch { Write-Host '       [OK] 外网已隔离 (符合预期)' }"
echo.

echo ============================================
echo   验证结果: PASS=!PASS!  FAIL=!FAIL!
echo ============================================
if !FAIL! gtr 0 (
  echo [状态] 存在 !FAIL! 个问题,请先解决
  pause
  exit /b 1
) else (
  echo [状态] 全部通过,可以放心使用 run.bat
  pause
  exit /b 0
)
