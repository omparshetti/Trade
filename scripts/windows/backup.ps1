param(
    [string]$OutputPath
)

$ErrorActionPreference = "Stop"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $Root

if (-not $OutputPath) {
    $directory = Join-Path $Root "data\backups"
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $OutputPath = Join-Path $directory ("equitydesk-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".dump")
}

docker compose exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc --no-owner --no-acl -f /tmp/equitydesk.dump'
if ($LASTEXITCODE -ne 0) {
    throw "pg_dump failed with exit code $LASTEXITCODE."
}

docker compose cp "postgres:/tmp/equitydesk.dump" $OutputPath
if ($LASTEXITCODE -ne 0) {
    throw "Could not copy the database dump to $OutputPath."
}

docker compose exec -T postgres rm -f /tmp/equitydesk.dump
if ($LASTEXITCODE -ne 0) {
    throw "Could not remove the temporary dump inside the database container."
}

Write-Host "Wrote $OutputPath"
