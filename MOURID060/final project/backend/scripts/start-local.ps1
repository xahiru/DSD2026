$ErrorActionPreference = 'Stop'

$backendRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$runDirectory = Join-Path $backendRoot '.local-run'
$pidFile = Join-Path $runDirectory 'backend.pid'
$stdoutFile = Join-Path $runDirectory 'backend.stdout.log'
$stderrFile = Join-Path $runDirectory 'backend.stderr.log'
$serverFile = Join-Path $backendRoot 'src\server.js'
$healthUrl = 'http://127.0.0.1:3000/health'

& (Join-Path $PSScriptRoot 'initialize-local-secrets.ps1')

try {
    $health = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
    if ($health.data.status -eq 'ok' -and $health.data.database -eq 'connected') {
        Write-Output "Backend is already healthy at http://127.0.0.1:3000 (PID not managed by this script)."
        exit 0
    }
} catch {
    # No healthy server is listening yet; continue with startup.
}

New-Item -ItemType Directory -Path $runDirectory -Force | Out-Null
$process = Start-Process -FilePath 'node' `
    -ArgumentList ('"{0}"' -f $serverFile) `
    -WorkingDirectory $backendRoot `
    -RedirectStandardOutput $stdoutFile `
    -RedirectStandardError $stderrFile `
    -WindowStyle Hidden `
    -PassThru
Set-Content -Path $pidFile -Value $process.Id -NoNewline

for ($attempt = 0; $attempt -lt 24; $attempt++) {
    Start-Sleep -Milliseconds 250
    $process.Refresh()
    if ($process.HasExited) {
        Remove-Item -Path $pidFile -ErrorAction SilentlyContinue
        $details = if (Test-Path $stderrFile) {
            (Get-Content $stderrFile -Tail 10) -join [Environment]::NewLine
        } else {
            'No startup log was produced.'
        }
        throw "Backend exited during startup. $details"
    }

    try {
        $health = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 1
        if ($health.data.status -eq 'ok' -and $health.data.database -eq 'connected') {
            Write-Output "Backend started: http://127.0.0.1:3000 (PID $($process.Id)); database connected."
            exit 0
        }
    } catch {
        # Keep polling while the server initializes.
    }
}

throw "Backend process $($process.Id) is still starting but did not become healthy within 6 seconds. Logs: $stdoutFile and $stderrFile"
