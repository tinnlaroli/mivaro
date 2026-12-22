# Corre las pruebas y crea el instalador para teléfonos arm64.
# Llama a Gradle directo porque la app no tiene código en C: así no hace falta instalar el NDK (varios GB).
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
flutter pub get
flutter test --no-pub
if ($LASTEXITCODE) { exit $LASTEXITCODE }

# Evita el error "Unable to establish loopback connection" de Java en Windows.
$antes = $env:JAVA_TOOL_OPTIONS
$env:JAVA_TOOL_OPTIONS = '-Djdk.net.unixdomain.tmpdir=C:\Users\Public'
$ndk = '28.2.13676358' # la versión que pide Flutter en FlutterExtension.kt
try {
    Set-Location android
    .\gradlew.bat :app:testDebugUnitTest :app:assembleRelease '-Ptarget-platform=android-arm64' `
        "-Pflutter.androidSdkRoot=$env:ANDROID_HOME" "-Pflutter.installedNdkVersions=$ndk" --console=plain
    $codigo = $LASTEXITCODE
} finally {
    Set-Location $PSScriptRoot
    $env:JAVA_TOOL_OPTIONS = $antes
}
if ($codigo) { exit $codigo }
Get-Item build\app\outputs\flutter-apk\app-release.apk
