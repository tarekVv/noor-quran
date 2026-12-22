param(
  [string]$ProjectId = ""
)

$ErrorActionPreference = "Stop"
if (Test-Path "C:\src\flutter\bin") {
  $env:Path = "C:\src\flutter\bin;$env:Path"
}

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

Write-Host "=== Step 1: Building lightweight Flutter Web (release) ==="
flutter build web --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$webApk = Join-Path $repoRoot "build\web\noor-app.apk"
if (Test-Path $webApk) {
  Write-Host "=== Removing APK from build/web (APK is hosted on GitHub Releases) ==="
  Remove-Item -LiteralPath $webApk -Force
}

Write-Host "=== Step 2: Deploying web app to Google Firebase Hosting ==="
$savedGac = $env:GOOGLE_APPLICATION_CREDENTIALS
$loginOut = ""
try {
  $env:GOOGLE_APPLICATION_CREDENTIALS = $null
  $loginOut = npx -y firebase-tools@latest login:list --non-interactive 2>&1 | Out-String
} catch {
  $loginOut = ""
}

try {
  if ($loginOut -match "Logged in as") {
    $env:GOOGLE_APPLICATION_CREDENTIALS = $null
  } else {
    $env:GOOGLE_APPLICATION_CREDENTIALS = $savedGac
  }

  if ($ProjectId) {
    npx -y firebase-tools@latest deploy --only hosting --project $ProjectId --non-interactive
  } else {
    npx -y firebase-tools@latest deploy --only hosting --non-interactive
  }
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  $env:GOOGLE_APPLICATION_CREDENTIALS = $savedGac
}

Write-Host "=== DONE! Lightweight Noor Web App is live on Google Firebase Hosting ==="
