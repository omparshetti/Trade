$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$Root = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $Root

function New-DatabasePassword {
    $alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rng.GetBytes($bytes)
    } finally {
        $rng.Dispose()
    }
    $chars = foreach ($b in $bytes) { $alphabet[$b % $alphabet.Length] }
    return -join $chars
}

function Initialize-EnvFile {
    $envFile = Join-Path $Root ".env"
    $example = Join-Path $Root ".env.example"
    if (Test-Path -LiteralPath $envFile) {
        Write-Host ".env already exists; leaving it unchanged."
        return
    }
    if (-not (Test-Path -LiteralPath $example)) {
        throw ".env.example is missing."
    }
    $password = New-DatabasePassword
    $content = [System.IO.File]::ReadAllText($example)
    $updated = [regex]::Replace($content, '(?m)^POSTGRES_PASSWORD=.*$', "POSTGRES_PASSWORD=$password")
    if ($updated -eq $content) {
        throw ".env.example is missing a POSTGRES_PASSWORD line."
    }
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($envFile, $updated, $utf8)
    Write-Host "Created .env and generated a database password."
}

Initialize-EnvFile

docker compose up -d --build
if ($LASTEXITCODE -ne 0) {
    throw "docker compose up failed with exit code $LASTEXITCODE."
}

& (Join-Path $PSScriptRoot "health.ps1")
