param(
  [string]$ProjectId = ""
)

$ErrorActionPreference = "Stop"
if (Test-Path "C:\src\flutter\bin") {
  $env:Path = "C:\src\flutter\bin;$env:Path"
}

$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$webOut = Join-Path $repoRoot "build\web"
if (Test-Path $webOut) {
  Write-Host "=== Step 1: Removing old build/web output ==="
  Remove-Item -LiteralPath $webOut -Recurse -Force
}

Write-Host "=== Step 2: Building clean Flutter Web (release, no legacy SW) ==="
flutter build web --release --pwa-strategy=none
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "=== Step 3: Stamping build version & cache-busting query params ==="
$stampOut = python (Join-Path $repoRoot "scripts\stamp_web_build.py") --build-dir $webOut 2>&1 | Out-String
Write-Host $stampOut.Trim()
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($stampOut -notmatch "STAMPED_BUILD_ID=([^\s]+)") {
  Write-Error "Could not parse STAMPED_BUILD_ID from stamp_web_build.py output."
  exit 1
}
$buildId = $Matches[1]

$apks = Get-ChildItem -Recurse $webOut -Include *.apk,*.aab -ErrorAction SilentlyContinue
if ($apks.Count -gt 0) {
  Write-Error "Unexpected APK/AAB found in build/web; aborting deploy."
  exit 2
}
Write-Host "WEB_APK_COUNT=0"

Write-Host "=== Step 4: Deploying web app to Google Firebase Hosting ==="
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

Write-Host "=== Step 5: Verifying live noor_build.json matches $buildId ==="
$liveJsonRaw = curl.exe -sfL "https://noor-quran-eg.web.app/noor_build.json?t=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"
if ($LASTEXITCODE -ne 0 -or -not $liveJsonRaw) {
  Write-Error "Failed to fetch live noor_build.json after deploy."
  exit 1
}
$liveJson = $liveJsonRaw | ConvertFrom-Json
if ($liveJson.buildId -ne $buildId) {
  Write-Error "Live buildId mismatch! Expected $buildId, got $($liveJson.buildId)"
  exit 1
}
Write-Host "LIVE_BUILD_VERIFIED=$($liveJson.buildId)"
Write-Host "=== DONE! Noor Web App ($buildId) is live on https://noor-quran-eg.web.app ==="
