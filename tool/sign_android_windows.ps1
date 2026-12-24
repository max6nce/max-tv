$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
    $env:ANDROID_HOME = Join-Path $env:USERPROFILE 'AppData\Local\Android\Sdk'
    $store = Join-Path $env:USERPROFILE 'MaxTV-private\max-tv.p12'
    $cert = [IO.Path]::GetTempFileName()
    try {
        Write-Host "1. Saisis le mot de passe du coffre pour exporter le certificat public."
        & "$env:JAVA_HOME\bin\keytool.exe" '-J-Duser.language=en' '-J-Duser.country=US' -exportcert -alias max-tv -keystore $store -file $cert
        if ($LASTEXITCODE -ne 0 -or (Get-Item -LiteralPath $cert).Length -eq 0) { throw "Echec de l'export du certificat." }
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            $fingerprint = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($cert))).Replace('-', '')
        } finally { $sha.Dispose() }
        Write-Host "2. Saisis de nouveau le mot de passe du coffre pour signer."
        python tool/sign_android.py --keystore $store --alias max-tv --certificate-sha256 $fingerprint
        if ($LASTEXITCODE -ne 0) { throw "Echec de la signature." }
    } finally { [IO.File]::Delete($cert) }
} finally { Pop-Location }
