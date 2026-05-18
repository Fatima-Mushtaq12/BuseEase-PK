# BusEasePK — Release APK builder
# Always run this instead of bare 'flutter build apk --release'
# --obfuscate  : renames Dart classes/functions to gibberish so the app can't be read if decompiled
# --split-debug-info : saves the decode key locally so crash logs still make sense

$debugDir = "build\debug-info"
New-Item -ItemType Directory -Force -Path $debugDir | Out-Null

Write-Host "Building release APK with obfuscation..." -ForegroundColor Cyan
flutter build apk --release --obfuscate --split-debug-info=$debugDir

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "Build succeeded!" -ForegroundColor Green
    Write-Host "APK:        build\app\outputs\flutter-apk\app-release.apk"
    Write-Host "Debug info: $debugDir  (keep this private — needed to decode crash logs)"
} else {
    Write-Host "Build failed. Kill any Java processes and try again:" -ForegroundColor Red
    Write-Host '  Get-Process java | Stop-Process -Force'
    Write-Host '  Remove-Item -Recurse -Force build\app\intermediates, build\app\outputs'
}
