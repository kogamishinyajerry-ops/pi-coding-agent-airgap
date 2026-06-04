# 启动.ps1 - Pi Coding Agent 气隙部署 PowerShell 入口
# 适用: Windows 10 + PowerShell 5.1 (默认配置,无任何依赖)
#
# 用法 1 (在 PowerShell 中):
#     Set-ExecutionPolicy -Scope Process Bypass; .\启动.ps1
# 用法 2 (命令行):
#     powershell -ExecutionPolicy Bypass -File ".\启动.ps1"
# 用法 3 (传参):
#     powershell -ExecutionPolicy Bypass -File ".\启动.ps1" --help
#     powershell -ExecutionPolicy Bypass -File ".\启动.ps1" "重构 utils.py"
#
# 设计原则:
#   1. 第一件事切 UTF-8 (避免中文乱码)
#   2. 第二件事切到脚本所在目录 (不依赖 cd)
#   3. 第三件事调用命令行解释器解释 run.bat (命令行解释器对 .bat 路径处理最稳)
#   4. 退出码透传给调用方

#Requires -Version 5.1

# ---- 1. 强制 UTF-8 (必须在写中文之前) ----
try { chcp 65001 | Out-Null } catch {}
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { $OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

# ---- 2. 切到脚本所在目录 (用 $PSScriptRoot,不依赖 cd) ----
$ScriptDir = $PSScriptRoot
if ([string]::IsNullOrEmpty($ScriptDir)) {
    $ScriptDir = Split-Path -Parent -Path $MyInvocation.MyCommand.Definition
}
if ([string]::IsNullOrEmpty($ScriptDir)) {
    $ScriptDir = (Get-Location).Path
}
Set-Location -LiteralPath $ScriptDir

# ---- 3. 健康检查 (给清晰的错误信息,而不是黑屏一闪) ----
# Read-Host 在非交互式下 (管道/重定向/计划任务) 抛 PSInvalidOperationException
# 用 [Environment]::UserInteractive 守护, 非交互模式直接 exit
$PauseIfInteractive = {
    if ([Environment]::UserInteractive) {
        try { $null = Read-Host '按 Enter 退出' } catch { }
    }
}

# .env 不存在: 这是结构性问题 (脚本就没法加载 env), 阻断并提示
if (-not (Test-Path -LiteralPath (Join-Path $ScriptDir '.env'))) {
    Write-Host '[ERROR] .env 不存在' -ForegroundColor Red
    Write-Host '        Copy-Item .env.template .env; notepad .env'
    & $PauseIfInteractive
    exit 1
}
# run.bat 不存在: 脚本没意义, 阻断
if (-not (Test-Path -LiteralPath (Join-Path $ScriptDir 'run.bat'))) {
    Write-Host '[ERROR] run.bat 不存在,启动中止' -ForegroundColor Red
    & $PauseIfInteractive
    exit 1
}
# 检查 pi/claude 是否在 PATH (WARN 而非 FATAL)
# 设计原则: CLI 进程找不到是 CLI 自己的事, 不在外层脚本替代报错
$piCmd = Get-Command pi -ErrorAction SilentlyContinue
$claudeCmd = Get-Command claude -ErrorAction SilentlyContinue
if (-not $piCmd -and -not $claudeCmd) {
    Write-Host '[ERROR] pi 和 claude 都不在 PATH' -ForegroundColor Red
    Write-Host '        请先跑 setup.bat 装包, 或在命令行:'
    Write-Host '        npm install -g @earendil-works/pi-coding-agent'
    & $PauseIfInteractive
    exit 1
}
if ($piCmd) {
    Write-Host ('[INFO] 目标 CLI: pi (路径: ' + $piCmd.Source + ')')
} elseif ($claudeCmd) {
    Write-Host ('[INFO] 目标 CLI: claude (路径: ' + $claudeCmd.Source + ')')
}

# ---- 4. 转发参数给 run.bat (用 Start-Process 数组形式,避免转义问题) ----
$cmdArgs = @('/d', '/c', 'run.bat') + $args
Write-Host ''
Write-Host '[INFO] 正在启动 Coding Agent ...'
if ($piCmd) {
    Write-Host ('[INFO] 目标 CLI: pi (路径: ' + $piCmd.Source + ')')
} elseif ($claudeCmd) {
    Write-Host ('[INFO] 目标 CLI: claude (路径: ' + $claudeCmd.Source + ')')
}
Write-Host ('[INFO] 工作目录: ' + $ScriptDir)
Write-Host ''

# 显式调用命令行解释器解释 .bat, -Wait 等 run.bat 退出, -PassThru 拿退出码
$proc = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" `
    -ArgumentList $cmdArgs `
    -WorkingDirectory $ScriptDir `
    -NoNewWindow -Wait -PassThru

exit $proc.ExitCode
