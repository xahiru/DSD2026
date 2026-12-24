param(
    [ValidatePattern('^university_backend_test_[A-Za-z0-9_]{1,48}$')]
    [string]$Database = 'university_backend_test_local'
)

$ErrorActionPreference = 'Stop'
$container = 'university-facility-db'
$created = $false

$exists = docker exec $container psql -X -U university_admin -d postgres -Atc `
    "SELECT 1 FROM pg_database WHERE datname='$Database';"
if ($LASTEXITCODE -ne 0) { throw 'Could not inspect PostgreSQL databases.' }
if ($exists) { throw "Database $Database already exists; refusing to overwrite it." }

docker exec $container psql -X -U university_admin -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE $Database;"
if ($LASTEXITCODE -ne 0) { throw 'Could not create the isolated test database.' }
$created = $true

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$scripts = @(
    'database\schema.sql',
    'database\constraints.sql',
    'database\security\actor_identity.sql',
    'database\functions.sql',
    'database\triggers.sql',
    'database\indexes.sql',
    'database\seed.sql',
    'database\security\roles.sql',
    'database\security\privileges.sql'
)

try {
    foreach ($relativePath in $scripts) {
        $path = Join-Path $root $relativePath
        $content = [System.IO.File]::ReadAllText($path)
        $content | docker exec -i $container psql -X -U university_admin -d $Database -v ON_ERROR_STOP=1 -f -
        if ($LASTEXITCODE -ne 0) { throw "Database initialization failed at $relativePath." }
    }

    & (Join-Path $root 'database\security\provision_actor_key.ps1') -Database $Database
    if ($LASTEXITCODE -ne 0) { throw 'Could not provision the isolated test actor key.' }
    Write-Output "Created isolated PostgreSQL test database $Database."
} catch {
    if ($created) {
        docker exec $container psql -X -U university_admin -d postgres -v ON_ERROR_STOP=1 `
            -c "DROP DATABASE IF EXISTS $Database WITH (FORCE);" | Out-Null
    }
    throw
}
