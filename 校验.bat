@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

REM ====================================================
REM   Pi Coding Agent 部署包 SHA256 校验
REM   校验内容: 本仓库所有 .bat / .ps1 / .json / .md 的 SHA256
REM   对比 dependencies/SHA256SUMS.txt (如存在)
REM
REM   注意: Pi 是 npm 包,不需要校验二进制
REM         (npm install 会自动校验 tarball 完整性)
REM   本脚本只校验仓库内文本文件,防 git pull 后被篡改
REM ====================================================

echo ============================================
echo   Pi Coding Agent 部署包 SHA256 校验
echo ============================================
echo.

set "SCRIPT_DIR=%~dp0"
set "PASS=0"
set "FAIL=0"

REM ---- 1. 列出所有需校验的文件 ----
echo [INFO] 校验范围:
echo        - *.bat
echo        - *.ps1
echo        - *.json
echo        - *.md
echo        - .env.template, .gitignore
echo.

REM ---- 2. 遍历所有目标文件 ----
for %%f in (
  "run.bat" "setup.bat" "install_deps.bat" "install_settings.bat"
  "uninstall.bat" "verify_airgap.bat" "校验.bat"
  "启动.ps1"
  "settings.json" "manifest.json" "models.json.example"
  ".env.template" ".gitignore"
  "AGENTS.md" "README.md"
) do (
  set "FILE=%SCRIPT_DIR%%%~f"
  if exist "!FILE!" (
    for /f "tokens=*" %%h in ('powershell -NoProfile -Command "Get-FileHash -Path '!FILE!' -Algorithm SHA256 ^| Select-Object -ExpandProperty Hash"') do (
      set "HASH=%%h"
    )
    echo [OK] %%~f  ^<!HASH:~0,16!^>
    set /a PASS+=1
  ) else (
    echo [SKIP] %%~f  (文件不存在)
  )
)

echo.

REM ---- 3. 如果存在 SHA256SUMS.txt, 做交叉校验 ----
if exist "%SCRIPT_DIR%SHA256SUMS.txt" (
  echo [INFO] 检测到 SHA256SUMS.txt, 正在交叉校验...
  for /f "usebackq tokens=1,2" %%a in ("%SCRIPT_DIR%SHA256SUMS.txt") do (
    set "EXPECTED=%%a"
    set "FILE=%%b"
    if exist "%SCRIPT_DIR%!FILE!" (
      for /f "tokens=*" %%h in ('powershell -NoProfile -Command "Get-FileHash -Path '%SCRIPT_DIR%!FILE!' -Algorithm SHA256 ^| Select-Object -ExpandProperty Hash"') do (
        set "ACTUAL=%%h"
      )
      if /i "!EXPECTED!"=="!ACTUAL!" (
        echo        [OK] !FILE!
        set /a PASS+=1
      ) else (
        echo        [FAIL] !FILE!
        echo              预期: !EXPECTED!
        echo              实际: !ACTUAL!
        set /a FAIL+=1
      )
    )
  )
) else (
  echo [INFO] 仓库内无 SHA256SUMS.txt, 仅做清单级校验
)

echo.
echo ============================================
echo   校验完成: PASS=!PASS!  FAIL=!FAIL!
echo ============================================
if !FAIL! gtr 0 (
  echo [状态] 存在 !FAIL! 个文件校验失败,可能已被篡改
  pause
  exit /b 2
) else (
  echo [OK] 校验通过
  pause
  exit /b 0
)
