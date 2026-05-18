$debugDir = "build\debug-info"
New-Item -ItemType Directory -Force -Path $debugDir | Out-Null

# Read Maps API key from android/local.properties (gitignored - never in source control)
$localPropsPath = "android\local.properties"
$mapsApiKey = ""
if (Test-Path $localPropsPath) {
    $lines = Get-Content $localPropsPath
    foreach ($line in $lines) {
        if ($line -match "^MAPS_API_KEY=(.+)$") {
            $mapsApiKey = $Matches[1].Trim()
        }
    }
}
if ($mapsApiKey -eq "") {
    Write-Host "ERROR: MAPS_API_KEY not found in android\local.properties" -ForegroundColor Red
    exit 1
}

# Kill any leftover Java/Gradle processes that OneDrive may have locked
Write-Host "Clearing previous build artifacts..." -ForegroundColor Yellow
Get-Process java -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Remove-Item -Recurse -Force "build\app\intermediates" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "build\app\outputs"       -ErrorAction SilentlyContinue

Write-Host "Building release APK with obfuscation..." -ForegroundColor Cyan
flutter build apk --release --obfuscate --split-debug-info=$debugDir --dart-define=MAPS_API_KEY=$mapsApiKey

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "Build succeeded!" -ForegroundColor Green
    Write-Host "APK:        build\app\outputs\flutter-apk\app-release.apk"
    Write-Host "Debug info: $debugDir  (keep private - needed to decode crash logs)"
} else {
    Write-Host ""
    Write-Host "Build failed again. Try running the script one more time." -ForegroundColor Red
}
