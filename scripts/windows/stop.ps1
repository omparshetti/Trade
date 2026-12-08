$ErrorActionPreference = "Stop"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $Root

docker compose stop
if ($LASTEXITCODE -ne 0) {
    throw "docker compose stop failed with exit code $LASTEXITCODE."
}

Write-Host "Stopped postgres, api, research, and web. The pgdata and model-artifacts volumes were kept."
