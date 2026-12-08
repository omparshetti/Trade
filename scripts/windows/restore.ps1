param(
    [Parameter(Mandatory = $true)]
    [string]$InputPath
)

$ErrorActionPreference = "Stop"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $Root

if (-not (Test-Path -LiteralPath $InputPath)) {
    throw "Backup file not found: $InputPath"
}
$resolved = (Resolve-Path -LiteralPath $InputPath).Path

docker compose stop api
if ($LASTEXITCODE -ne 0) {
    throw "Could not stop the API before restore."
}

try {
    docker compose cp $resolved "postgres:/tmp/equitydesk.restore.dump"
    if ($LASTEXITCODE -ne 0) {
        throw "Could not copy the backup into the database container."
    }

    docker compose exec -T postgres sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists --no-owner --no-acl --exit-on-error /tmp/equitydesk.restore.dump'
    if ($LASTEXITCODE -ne 0) {
        throw "pg_restore failed with exit code $LASTEXITCODE."
    }

    docker compose exec -T postgres rm -f /tmp/equitydesk.restore.dump
    if ($LASTEXITCODE -ne 0) {
        throw "Could not remove the temporary dump inside the database container."
    }
} finally {
    docker compose start api
    if ($LASTEXITCODE -ne 0) {
        throw "Restore finished, but the API did not start."
    }
}

Write-Host "Restored $resolved"
