# =====================================================================
# run_all.ps1 - rebuild scholarship_db from scratch
#
# Usage (PowerShell):
#   $env:MYSQL_PWD = "<root password>"
#   .\run_all.ps1
# or:
#   .\run_all.ps1 -Password "<root password>"
#
# Optional: -MysqlDir "C:\Program Files\MySQL\MySQL Server 8.0\bin"
# =====================================================================
param(
  [string]$MysqlDir = "C:\Program Files\MySQL\MySQL Server 8.0\bin",
  [string]$Password = $env:MYSQL_PWD
)

$ErrorActionPreference = "Stop"
if (-not $Password) { Write-Error "Set MYSQL_PWD or pass -Password." }
$env:MYSQL_PWD = $Password
$mysql = Join-Path $MysqlDir "mysql.exe"
if (-not (Test-Path $mysql)) { Write-Error "mysql.exe not found in $MysqlDir" }

$sqlCount = 0
& $mysql -u root -e "SET GLOBAL log_bin_trust_function_creators = 1;" 2>$null

$files = @(
  "sql\01_schema.sql",
  "sql\02_indexes.sql",
  "sql\03_seed_reference.sql",
  "sql\04_seed_operational.sql",
  "sql\05_views_functions.sql",
  "sql\06_procedures.sql",
  "sql\07_triggers.sql",
  "sql\08_security_roles.sql",
  "sql\09_injection_demo.sql"
)

foreach ($file in $files) {
  $path = Join-Path $PSScriptRoot $file
  Write-Host ("==> running {0}" -f $file)
  Get-Content -Raw -Encoding UTF8 $path | & $mysql -u root --default-character-set=utf8mb4
  if ($LASTEXITCODE -ne 0) { throw "Failed while running $file" }
  $sqlCount++
}

Write-Host "==> verifying (sql\99_verify.sql)"
Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot "sql\99_verify.sql") |
  & $mysql -u root --default-character-set=utf8mb4 --table
if ($LASTEXITCODE -ne 0) { throw "Verification failed" }

Write-Host ""
Write-Host ("Done: scholarship_db rebuilt from scratch ({0} SQL scripts)." -f $sqlCount)
Write-Host "Demo logins are listed in README.md."
