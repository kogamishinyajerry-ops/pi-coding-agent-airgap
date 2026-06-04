@echo off
chcp 65001 >nul

echo ============================================
echo   Pi Coding Agent 卸载脚本
echo ============================================
echo.

set /p CONFIRM="确认卸载 Pi Coding Agent? (y/N): "
if /i not "%CONFIRM%"=="y" (
  echo 已取消
  exit /b 0
)

REM ---- 1. 防御: pi 不在 PATH 时 (例如只删了脚本) 不报错 ----
where pi >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [WARN] 'pi' 不在 PATH,无需通过 npm 卸载
  echo        如需手动清理,删除: %USERPROFILE%\.pi\
  echo        残留 npm 全局包: npm uninstall -g @earendil-works/pi-coding-agent
  exit /b 0
)

REM ---- 2. 卸载 npm 全局包 ----
echo [INFO] 卸载 @earendil-works/pi-coding-agent...
call npm uninstall -g @earendil-works/pi-coding-agent
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" (
  echo.
  echo [OK] 已卸载 npm 全局包
  echo.
  echo 如需删除本地配置:
  echo     rmdir /s /q %USERPROFILE%\.pi\
  echo.
  echo 如需清理 settings.json / AGENTS.md:
  echo     del %USERPROFILE%\.pi\agent\settings.json
  echo     del %USERPROFILE%\.pi\agent\AGENTS.md
) else (
  echo [WARN] 卸载返回码: %RC%
)
pause
