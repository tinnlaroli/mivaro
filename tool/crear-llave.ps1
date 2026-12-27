# Crea la llave con la que se firman los instaladores y la guarda como secreto en el entorno "publicar" de GitHub.
# Se corre una sola vez. La llave queda en tu carpeta de usuario, fuera del repo, y la contraseña nunca se muestra.
$ErrorActionPreference = 'Stop'
$repo = 'tinnlaroli/mivaro'
$carpeta = Join-Path $HOME 'mivaro-llave'
$llave = Join-Path $carpeta 'mivaro.jks'
$datos = Join-Path $carpeta 'clave.txt'
$proyecto = Split-Path $PSScriptRoot

gh auth status *> $null
if ($LASTEXITCODE) { throw 'Primero inicia sesión en GitHub: gh auth login' }

# Sin este entorno, la llave quedaría al alcance de cualquier flujo del repo.
gh api "repos/$repo/environments/publicar" *> $null
if ($LASTEXITCODE) { throw 'Falta el entorno "publicar" en GitHub, con tu aprobación obligatoria. Los pasos están en docs/publicar.md' }

if (Test-Path $llave) {
    Write-Host "Ya existe $llave. Se usa esa: con otra, las actualizaciones no se podrían instalar encima."
    $clave = (Get-Content $datos -Raw).Trim()
} else {
    $keytool = @("$env:JAVA_HOME\bin\keytool.exe", "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe") |
        Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $keytool) { $keytool = (Get-Command keytool -ErrorAction SilentlyContinue).Source }
    if (-not $keytool) { throw 'No encontré keytool, que viene con Java.' }
    New-Item -ItemType Directory -Force $carpeta | Out-Null
    $clave = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
    Set-Content $datos $clave
    $env:MIVARO_CLAVE = $clave
    try {
        # Avisos de keytool van por la salida de error; lo que cuenta es el código.
        & $keytool -genkeypair -keystore $llave -alias mivaro -keyalg RSA -keysize 4096 -validity 20000 -storetype PKCS12 `
            -dname 'CN=MiVaro' -storepass:env MIVARO_CLAVE -keypass:env MIVARO_CLAVE
        if ($LASTEXITCODE) { throw 'keytool no pudo crear la llave' }
    } finally { Remove-Item Env:MIVARO_CLAVE }
}

[Convert]::ToBase64String([IO.File]::ReadAllBytes($llave)) | gh secret set LLAVE_BASE64 --repo $repo --env publicar
if ($LASTEXITCODE) { throw 'No se pudo guardar la llave en GitHub' }
$clave | gh secret set LLAVE_CLAVE --repo $repo --env publicar
if ($LASTEXITCODE) { throw 'No se pudo guardar la contraseña en GitHub' }

# Para que lo compilado aquí también se pueda instalar encima de lo publicado. Git ignora este archivo.
Set-Content (Join-Path $proyecto 'android\key.properties') "archivo=$($llave -replace '\\', '/')`nclave=$clave"

Write-Host "Listo. Guarda una copia de la carpeta $carpeta en un lugar seguro: si se pierde, nadie podrá actualizar sin desinstalar."
