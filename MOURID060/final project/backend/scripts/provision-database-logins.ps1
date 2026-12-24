$ErrorActionPreference = 'Stop'

$bootstrapPassword = [Environment]::GetEnvironmentVariable('DB_PASSWORD', 'User')
if ([string]::IsNullOrWhiteSpace($bootstrapPassword)) {
    throw 'Set the existing PostgreSQL bootstrap DB_PASSWORD in the Windows user environment first.'
}

$status = docker exec university-facility-db psql -X -U university_admin -d postgres -Atc `
    "SELECT rolname || '=' || (rolpassword IS NOT NULL)::text FROM pg_authid WHERE rolname IN ('university_app', 'university_db_admin') ORDER BY rolname;"
if ($LASTEXITCODE -ne 0) { throw 'Could not inspect backend database login configuration.' }
if (($status -join "`n") -notmatch 'university_app=false' -or
    ($status -join "`n") -notmatch 'university_db_admin=false') {
    throw 'A backend database role already has a password. Refusing to rotate existing credentials; configure the matching environment variables instead.'
}

function New-Secret {
    $bytes = New-Object byte[] 48
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

$appPassword = New-Secret
$adminPassword = New-Secret
$sql = "ALTER ROLE university_app PASSWORD '$appPassword';`nALTER ROLE university_db_admin PASSWORD '$adminPassword';"
$sql | docker exec -i university-facility-db psql -X -U university_admin -d postgres -v ON_ERROR_STOP=1 | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Could not provision backend database login passwords.' }

[Environment]::SetEnvironmentVariable('DB_APP_PASSWORD', $appPassword, 'User')
[Environment]::SetEnvironmentVariable('DB_ADMIN_PASSWORD', $adminPassword, 'User')
$env:DB_APP_PASSWORD = $appPassword
$env:DB_ADMIN_PASSWORD = $adminPassword
$env:DB_PASSWORD = $bootstrapPassword

Write-Output 'Provisioned passwords for university_app and university_db_admin in the Windows user environment. Secret values were not displayed.'
