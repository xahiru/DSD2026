$ErrorActionPreference = 'Stop'

$required = @(
    'DB_PASSWORD',
    'UNIVERSITY_ACTOR_HMAC_KEY',
    'DB_APP_PASSWORD',
    'DB_ADMIN_PASSWORD'
)
foreach ($name in $required) {
    $value = [Environment]::GetEnvironmentVariable($name, 'User')
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "The Windows user environment is missing $name. Configure database login secrets first."
    }
    Set-Item -Path "Env:$name" -Value $value
}

$jwtSecret = [Environment]::GetEnvironmentVariable('JWT_SECRET', 'User')
if ([string]::IsNullOrWhiteSpace($jwtSecret)) {
    $bytes = New-Object byte[] 48
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $jwtSecret = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    [Environment]::SetEnvironmentVariable('JWT_SECRET', $jwtSecret, 'User')
}
$env:JWT_SECRET = $jwtSecret
$env:NODE_ENV = 'development'
$env:DB_HOST = '127.0.0.1'
$env:DB_PORT = '5433'
$env:DB_NAME = 'university_smart_facility'
$env:DB_APP_USER = 'university_app'
$env:DB_ADMIN_USER = 'university_db_admin'
$env:PORT = '3000'
$env:CORS_ORIGINS = 'http://localhost:5500,http://127.0.0.1:5500,http://localhost:5173,http://127.0.0.1:5173'

Write-Output 'Backend secrets loaded from the Windows user environment. JWT_SECRET was generated if missing; no secret values were displayed.'
