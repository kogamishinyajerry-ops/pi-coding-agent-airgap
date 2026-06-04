@echo off
REM ====================================================
REM   Pi Coding Agent 气隙启动器
REM   - 加载 .env 配置
REM   - 强制注入气隙隔离变量 (即使 .env 没设也保证安全)
REM   - 启动 pi CLI
REM ====================================================
chcp 65001 >nul
setlocal EnableDelayedExpansion

REM ---- 1. 加载 .env ----
if not exist "%~dp0.env" (
  echo [ERROR] .env 不存在,请先从 .env.template 复制并填写
  echo         copy .env.template .env ^&^& notepad .env
  exit /b 1
)

for /f "usebackq eol=# tokens=1,* delims==" %%a in ("%~dp0.env") do (
  set "LINE=%%a"
  if not "!LINE!"=="" set "%%a=%%b"
)

REM ---- 2. 关键变量检查 ----
if "!ANTHROPIC_BASE_URL!"=="" (
  echo [ERROR] ANTHROPIC_BASE_URL 未设置
  exit /b 1
)
if "!ANTHROPIC_API_KEY!"=="" (
  echo [ERROR] ANTHROPIC_API_KEY 未设置
  exit /b 1
)
if "!ANTHROPIC_MODEL!"=="" (
  echo [ERROR] ANTHROPIC_MODEL 未设置
  exit /b 1
)

REM ---- 3. 强制气隙隔离 (Pi 原生开关,硬编码兜底) ----
set PI_OFFLINE=1
set PI_SKIP_VERSION_CHECK=1
set PI_TELEMETRY=0

REM ---- 4. 检查 pi 是否在 PATH ----
where pi >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [ERROR] 'pi' 不在 PATH. 请先跑 setup.bat 装包
  echo         或在 PowerShell: npm install -g @earendil-works/pi-coding-agent
  exit /b 1
)

REM ---- 5. 启动 Pi Coding Agent ----
echo [INFO] Pi Coding Agent 启动
echo [INFO] 目标: !ANTHROPIC_BASE_URL!  模型: !ANTHROPIC_MODEL!
echo [INFO] 气隙开关: PI_OFFLINE=!PI_OFFLINE!  PI_SKIP_VERSION_CHECK=!PI_SKIP_VERSION_CHECK!  PI_TELEMETRY=!PI_TELEMETRY!
echo.

pi %*
