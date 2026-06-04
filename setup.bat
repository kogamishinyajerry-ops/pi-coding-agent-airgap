@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

echo ============================================
echo   Pi Coding Agent 0.78.0 内网气隙部署
echo   Target: Windows + New API (气隙隔离)
echo ============================================
echo.

REM ---- 0. 探测 Node.js (Pi 必需) ----
where node >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [FATAL] Node.js 未安装,Pi 依赖 Node ^>=22.19
  echo         请到 https://nodejs.org/ 下载 LTS 版本安装
  echo         或在 nvm 环境下: nvm install 22 ^&^& nvm use 22
  pause
  exit /b 1
)
for /f "tokens=*" %%v in ('node --version') do echo [INFO] Node 版本: %%v
node -e "const v=process.versions.node.split('.'); const n=parseInt(v[0]); const m=parseInt(v[1]); if(n<22 || (n===22 && m<19)) { console.log('[FATAL] Node '+process.versions.node+' < 22.19, 请升级'); process.exit(1); } else { console.log('[INFO] Node 版本满足 ^>=22.19'); }"
if !ERRORLEVEL! neq 0 (
  pause
  exit /b 1
)
echo.

REM ---- 1. 探测 npm ----
where npm >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [FATAL] npm 不在 PATH (装 Node.js 时一般会带)
  pause
  exit /b 1
)
for /f "tokens=*" %%v in ('npm --version') do echo [INFO] npm 版本: %%v
echo.

REM ---- 2. 探测 pi (核心包) ----
where pi >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [INFO] pi 不在 PATH,开始全局安装...
  echo        (内网环境可能需要先配置 npm 镜像,见 README.md §故障排查)
  echo.
  REM --ignore-scripts 防止依赖装时跑 lifecycle 脚本 (安全 + 兼容 air-gap)
  npm install -g --ignore-scripts @earendil-works/pi-coding-agent
  if !ERRORLEVEL! neq 0 (
    echo [FATAL] npm install 失败
    pause
    exit /b 1
  )
  echo [OK] pi 安装完成
  echo.
) else (
  for /f "tokens=*" %%v in ('pi --version 2^>nul') do echo [INFO] 已有 pi: %%v
  echo.
)

REM ---- 3. 校验 .env ----
if not exist "%~dp0.env" (
  echo [WARN] .env 不存在,自动从 .env.template 复制
  copy /Y "%~dp0.env.template" "%~dp0.env" >nul
  echo       请编辑 %~dp0.env 填入 ANTHROPIC_API_KEY 等实际值
  echo.
  set /p CONTINUE="按 Y 继续(使用占位符),其他键退出: "
  if /i not "!CONTINUE!"=="Y" exit /b 2
) else (
  echo [INFO] 加载 .env ...
  for /f "usebackq eol=# tokens=1,* delims==" %%a in ("%~dp0.env") do (
    set "LINE=%%a"
    if not "!LINE!"=="" set "%%a=%%b"
  )
)

REM ---- 4. 关键变量检查 ----
if "!ANTHROPIC_BASE_URL!"=="" (
  echo [FATAL] ANTHROPIC_BASE_URL 未设置
  pause
  exit /b 3
)
if "!ANTHROPIC_API_KEY!"=="" (
  echo [FATAL] ANTHROPIC_API_KEY 未设置
  pause
  exit /b 3
)
if "!ANTHROPIC_MODEL!"=="" (
  echo [FATAL] ANTHROPIC_MODEL 未设置
  pause
  exit /b 3
)

echo [INFO] 目标 New API: !ANTHROPIC_BASE_URL!
echo [INFO] 模型:         !ANTHROPIC_MODEL!
echo [INFO] 气隙模式:     PI_OFFLINE=!PI_OFFLINE! (硬编码兜底)
echo.

REM ---- 5. 探测 New API 可达性 (内网) ----
echo [INFO] 探测 New API 连通性 (内网)...
powershell -NoProfile -Command ^
  "try { $r = Invoke-WebRequest -Uri '!ANTHROPIC_BASE_URL!' -UseBasicParsing -TimeoutSec 5 -Method HEAD -ErrorAction Stop; Write-Host '  [OK] HTTP ' $r.StatusCode } catch { Write-Host '  [WARN] 无法直接探测 (正常,HEAD 可能被拒). 继续' }"
echo.

REM ---- 6. 验证外网已隔离 ----
echo [INFO] 验证外网已隔离...
powershell -NoProfile -Command ^
  "try { $r = Invoke-WebRequest -Uri 'https://registry.npmjs.org/' -UseBasicParsing -TimeoutSec 3 -Method HEAD -ErrorAction Stop; Write-Host '  [WARN] 仍可访问外网,气隙不彻底' } catch { Write-Host '  [OK] 外网不可达,符合气隙部署预期' }"
echo.

REM ---- 7. 推送 AGENTS.md / settings.json (可选) ----
echo [INFO] 关于 AGENTS.md 推送 (项目级 context 引导):
echo        run.bat 不依赖此步骤,但推送后 pi 启动时会自动加载项目约定
echo.
set /p DO_INSTALL="是否推送 settings 到 %USERPROFILE%\.pi\agent\ ? (y/N): "
if /i "!DO_INSTALL!"=="Y" (
  call "%~dp0install_settings.bat"
) else (
  echo [SKIP] 已跳过,直接用 run.bat 即可
)

echo.
echo ============================================
echo   部署完成
echo.
echo   启动:  run.bat              (日常用)
echo   配置:  install_settings.bat (推送 settings.json + AGENTS.md)
echo   卸载:  uninstall.bat
echo   校验:  verify_airgap.bat
echo.
echo   注意: 当前是气隙模式,不会触碰外网
echo         run.bat 已硬编码 PI_OFFLINE=1 等 3 个原生开关
echo ============================================
pause
