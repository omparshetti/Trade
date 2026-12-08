$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Assert-Http {
    param([string]$Url)
    $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 20
    if ($response.StatusCode -lt 200 -or $response.StatusCode -ge 300) {
        throw "$Url returned HTTP $($response.StatusCode)."
    }
    Write-Host "$Url $($response.StatusCode)"
    Write-Host $response.Content
    return $response
}

$api = Assert-Http "http://127.0.0.1:8080/api/v1/health"
$research = Assert-Http "http://127.0.0.1:8090/health"
Assert-Http "http://127.0.0.1:5173/" | Out-Null

$apiJson = $api.Content | ConvertFrom-Json
$researchJson = $research.Content | ConvertFrom-Json
if ($apiJson.status -ne "up" -or $apiJson.database -ne "up") {
    throw "API health check did not report the API and database as up."
}
if (-not $apiJson.mode) {
    throw "API health check did not report the current mode."
}
if ($researchJson.status -ne "up") {
    throw "Research health check did not report up."
}

Write-Host "Health checks passed. Mode: $($apiJson.mode)"
