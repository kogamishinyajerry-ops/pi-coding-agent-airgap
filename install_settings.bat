@echo off
chcp 65001 >nul
setlocal

REM ====================================================
REM   Pi Coding Agent 配置推送
REM   把项目级配置拷到 %USERPROFILE%\.pi\agent\
REM   推送内容:
REM     - settings.json   (全局设置: 默认模型 + 权限)
REM     - AGENTS.md       (项目级 context 引导)
REM     - models.json     (自定义 provider / baseUrl)
REM ====================================================

set "TARGET_DIR=%USERPROFILE%\.pi\agent"
set "TARGET_SETTINGS=%TARGET_DIR%\settings.json"
set "TARGET_AGENTS=%TARGET_DIR%\AGENTS.md"
set "TARGET_MODELS=%TARGET_DIR%\models.json"

if not exist "%TARGET_DIR%" (
  mkdir "%TARGET_DIR%"
)

REM ---- 1. 推送 settings.json (全局设置) ----
if exist "%~dp0settings.json" (
  copy /Y "%~dp0settings.json" "%TARGET_SETTINGS%" >nul
  if !ERRORLEVEL! neq 0 (
    echo [ERROR] settings.json 推送失败
    exit /b 1
  )
  echo [OK] settings.json 已写入 %TARGET_SETTINGS%
) else (
  echo [WARN] settings.json 不存在,跳过
)
echo.

REM ---- 2. 推送 AGENTS.md (context 引导) ----
if exist "%~dp0AGENTS.md" (
  copy /Y "%~dp0AGENTS.md" "%TARGET_AGENTS%" >nul
  if !ERRORLEVEL! neq 0 (
    echo [ERROR] AGENTS.md 推送失败
    exit /b 1
  )
  echo [OK] AGENTS.md 已写入 %TARGET_AGENTS%
) else (
  echo [WARN] AGENTS.md 不存在,跳过
)
echo.

REM ---- 3. 推送 models.json (自定义 provider) ----
if exist "%~dp0models.json.example" (
  if not exist "%TARGET_MODELS%" (
    copy /Y "%~dp0models.json.example" "%TARGET_MODELS%" >nul
    echo [OK] models.json 已写入 %TARGET_MODELS% (从 example 复制,需编辑填实际值)
  ) else (
    echo [SKIP] %TARGET_MODELS% 已存在,未覆盖
    echo        如需重置,先删再跑本脚本
  )
) else (
  echo [WARN] models.json.example 不存在,跳过
)
echo.

echo ============================================
echo   推送完成
echo   下次启动 pi 时会自动加载上述配置
echo ============================================
pause
