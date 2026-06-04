@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

echo ============================================
echo   Pi Coding Agent 依赖安装
echo   - Node.js (^>=22.19, 必需)
echo   - @earendil-works/pi-coding-agent (npm 全局包)
echo ============================================
echo.

REM ---- 1. 检查 Node.js ----
where node >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [1/3] Node.js 未检测到
  echo       请手动安装 Node.js LTS (^>=22.19): https://nodejs.org/
  echo       或在 nvm 环境下: nvm install 22 ^&^& nvm use 22
  echo.
  echo       本脚本无法在批处理中自动装 Node,需要先装 Node 再继续
  pause
  exit /b 1
) else (
  for /f "tokens=*" %%v in ('node --version') do echo [1/3] [OK] Node: %%v
)
echo.

REM ---- 2. 检查 npm ----
where npm >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [2/3] [FATAL] npm 不在 PATH
  pause
  exit /b 1
) else (
  for /f "tokens=*" %%v in ('npm --version') do echo [2/3] [OK] npm: %%v
)
echo.

REM ---- 3. 全局装 pi ----
where pi >nul 2>nul
if %ERRORLEVEL% neq 0 (
  echo [3/3] 全局安装 @earendil-works/pi-coding-agent...
  echo       (在气隙环境: 可能需要先在能联网的机器 npm pack, 拷 tgz 到内网, 走 npm install -g ./pi-coding-agent-0.78.0.tgz)
  echo.
  npm install -g --ignore-scripts @earendil-works/pi-coding-agent
  if !ERRORLEVEL! neq 0 (
    echo       [FATAL] npm install 失败
    echo                常见原因: 1) 内网无 npm 镜像  2) 防火墙拦 registry.npmjs.org
    echo                解决: 配 .npmrc 指向内网 Nexus / Verdaccio 镜像
    pause
    exit /b 1
  )
  echo       [OK] pi 安装完成
) else (
  for /f "tokens=*" %%v in ('pi --version 2^>nul') do echo [3/3] [OK] 已有 pi: %%v
)
echo.

echo ============================================
echo   依赖安装完成
echo   下一步: 回到本目录运行 setup.bat
echo ============================================
pause
