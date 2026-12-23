$ErrorActionPreference = 'Stop'

$backendRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$runDirectory = Join-Path $backendRoot '.local-run'
$pidFile = Join-Path $runDirectory 'backend.pid'
$serverFile = Join-Path $backendRoot 'src\server.js'

if (-not (Test-Path $pidFile)) {
    Write-Output 'No backend process is managed by the local start script.'
    exit 0
}

$backendProcessId = [int](Get-Content $pidFile -Raw)
$process = Get-CimInstance Win32_Process -Filter "ProcessId = $backendProcessId"
if (-not $process -or $process.CommandLine -notlike "*$serverFile*") {
    Remove-Item -Path $pidFile
    throw 'The saved PID is not the backend process; it was not stopped.'
}

Stop-Process -Id $backendProcessId
Remove-Item -Path $pidFile
Write-Output "Stopped backend process $backendProcessId."
