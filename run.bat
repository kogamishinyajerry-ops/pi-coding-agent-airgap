@echo off
chcp 65001 >nul
REM ====================================================
REM   Pi Coding Agent air-gap launcher
REM   - load .env
REM   - force air-gap isolation envs
REM   - launch pi CLI
REM ====================================================
setlocal EnableDelayedExpansion

REM ---- 1. 加载 .env (用 findstr 找具体行,避免 for /f + delims== 空值覆盖 bug) ----
if not exist "%~dp0.env" (
  echo [ERROR] .env 不存在,请先从 .env.template 复制并填写
  echo         copy .env.template .env ^&^& notepad .env
  exit /b 1
)

REM 优先用 findstr + for /f 精确切 (只切 KEY=value 中的 value, 避免空值覆盖)
for %%K in (ANTHROPIC_BASE_URL ANTHROPIC_API_KEY ANTHROPIC_MODEL) do (
  for /f "tokens=2 delims==" %%V in ('findstr /b /c:"%%K=" "%~dp0.env" 2^>nul') do (
    if not "%%V"=="" set "%%K=%%V"
  )
)

REM ---- 2. key env check (WARN, not FATAL) ----
REM    fail-late: let pi/claude report its own API errors
REM    placeholder envs so CLI can start and show real error
REM    ZH: 关键变量检查, 缺字段时给占位值, 让 CLI 启动后报真实 API 错
if "!ANTHROPIC_BASE_URL!"=="" (
  echo [WARN] ANTHROPIC_BASE_URL 未设置, 注入占位值 http://invalid-host
  echo         用户实际启动后会看到真实的 network/API 错误, 而不是黑屏
  set "ANTHROPIC_BASE_URL=http://invalid-host"
)
if "!ANTHROPIC_API_KEY!"=="" (
  echo [WARN] ANTHROPIC_API_KEY 未设置, 注入占位值 sk-placeholder
  set "ANTHROPIC_API_KEY=sk-placeholder"
)
if "!ANTHROPIC_MODEL!"=="" (
  echo [WARN] ANTHROPIC_MODEL 未设置, 注入占位值 claude-sonnet-4-5
  set "ANTHROPIC_MODEL=claude-sonnet-4-5"
)

REM ---- 3. 强制气隙隔离 (Pi 原生开关,硬编码兜底) ----
set PI_OFFLINE=1
set PI_SKIP_VERSION_CHECK=1
set PI_TELEMETRY=0

REM ---- 4. 检查 pi 是否在 PATH (WARN 而非 FATAL) ----
where pi >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [WARN] 'pi' 不在 PATH, 试一下系统 'claude' (兼容老用户)
  where claude >nul 2>nul
  if !ERRORLEVEL! neq 0 (
    echo [ERROR] 'pi' 和 'claude' 都不在 PATH. 请先跑 setup.bat 装包
    echo         或在 PowerShell: npm install -g @earendil-works/pi-coding-agent
    exit /b 1
  ) else (
    echo [INFO] 用 'claude' (Claude Code 2.1.x 兼容)
  )
)

REM ---- 5. 启动 Pi Coding Agent (或 Claude Code 兼容) ----
echo [INFO] Coding Agent 启动
echo [INFO] 目标: !ANTHROPIC_BASE_URL!  模型: !ANTHROPIC_MODEL!
echo [INFO] 气隙开关: PI_OFFLINE=!PI_OFFLINE!  PI_SKIP_VERSION_CHECK=!PI_SKIP_VERSION_CHECK!  PI_TELEMETRY=!PI_TELEMETRY!
echo.

REM 优先用 pi, 退回 claude (兼容老用户)
where pi >nul 2>nul
if !ERRORLEVEL! equ 0 (
  pi %*
) else (
  claude %*
)
