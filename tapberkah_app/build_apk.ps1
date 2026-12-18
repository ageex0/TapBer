$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "Flutter SDK belum terpasang di PATH. Pasang Flutter SDK terlebih dahulu atau gunakan GitHub Actions (.github/workflows/build-apk.yml)." -ForegroundColor Yellow
    exit 1
}

Push-Location $PSScriptRoot
try {
    $manifestBackup = Join-Path $env:TEMP "TapBerkah_AndroidManifest.xml"
    Copy-Item "android\app\src\main\AndroidManifest.xml" $manifestBackup -Force

    if (-not (Test-Path "android\app\build.gradle") -and -not (Test-Path "android\app\build.gradle.kts")) {
        flutter create . --platforms=android --project-name tapberkah_app --org com.fmatour.tapber
    }

    Copy-Item $manifestBackup "android\app\src\main\AndroidManifest.xml" -Force
    if (Test-Path "test\widget_test.dart") { Remove-Item "test\widget_test.dart" -Force }
    flutter pub get
    flutter analyze --no-fatal-infos
    flutter build apk --release

    Write-Host "Build sukses! APK tersedia di: tapberkah_app\build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Green
} finally {
    Pop-Location
}
