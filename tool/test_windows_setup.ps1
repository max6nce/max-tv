param(
    [string]$SetupPath = (Join-Path $PSScriptRoot '..\dist\Max-TV-Setup.exe')
)

$ErrorActionPreference = 'Stop'
$setup = (Resolve-Path -LiteralPath $SetupPath).Path
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{863B4FD3-88FA-4B70-841F-94F352064743}_is1'
$programs = [Environment]::GetFolderPath('Programs')
$shortcut = Join-Path $programs 'Max TV\Max TV.lnk'
if ((Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut)) {
    throw 'Ce profil Windows contient deja une installation de Max TV ou son raccourci.'
}

$work = Join-Path ([IO.Path]::GetTempPath()) ('max-tv-setup-test-' + [Guid]::NewGuid().ToString('N'))
$install = Join-Path $work 'program'
$log = Join-Path $work 'install.log'
$uninstallLog = Join-Path $work 'uninstall.log'
New-Item -ItemType Directory -Path $work | Out-Null
$app = $null
$done = $false

function Invoke-MaxTvInstaller([string]$File, [string[]]$Arguments) {
    $process = Start-Process -FilePath $File -ArgumentList $Arguments -WindowStyle Hidden -PassThru
    try {
        if (!$process.WaitForExit(90000)) {
            $process.Kill()
            $process.WaitForExit()
            throw "Delai depasse pour $File"
        }
        if ($process.ExitCode -ne 0) { throw "$File a renvoye le code $($process.ExitCode)" }
    } finally { $process.Dispose() }
}

function Uninstall-MaxTvTestCopy {
    $entry = Get-ItemProperty -LiteralPath $uninstallKey -ErrorAction SilentlyContinue
    if (!$entry) { return }
    $prefix = [IO.Path]::GetFullPath($install).TrimEnd('\') + '\'
    if ($entry.InstallLocation.TrimEnd('\') -ne $prefix.TrimEnd('\') -or
        $entry.UninstallString -notmatch '^"([^"]+)"$') {
        throw 'Entree de desinstallation inattendue.'
    }
    $uninstaller = Get-Item -LiteralPath $Matches[1]
    if (!$uninstaller.FullName.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or
        $uninstaller.Name -notmatch '^unins[0-9]+\.exe$') {
        throw 'Le desinstallateur ne se trouve pas dans la copie de test.'
    }
    Invoke-MaxTvInstaller $uninstaller.FullName @(
        '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=`"$uninstallLog`"")
    # Inno removes the uninstaller itself from a separate process.
    for ($i = 0; $i -lt 40 -and (Test-Path -LiteralPath $uninstaller.FullName); $i++) {
        Start-Sleep -Milliseconds 250
    }
}

try {
    Invoke-MaxTvInstaller $setup @('/SP-', '/VERYSILENT', '/SUPPRESSMSGBOXES',
        '/NORESTART', "/DIR=`"$install`"", "/LOG=`"$log`"", '/LANG=french', '/TASKS=')
    foreach ($file in @('max_tv.exe', 'flutter_windows.dll', 'libmpv-2.dll',
        'sqlite3mc.dll', 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll',
        'data\app.so', 'data\flutter_assets\NOTICES.Z', 'LICENSE')) {
        if (!(Test-Path -LiteralPath (Join-Path $install $file) -PathType Leaf)) {
            throw "Fichier installe manquant $file"
        }
    }
    $exe = Join-Path $install 'max_tv.exe'
    $registration = Get-ItemProperty -LiteralPath $uninstallKey
    if ($registration.DisplayName -ne 'Max TV' -or
        $registration.InstallLocation.TrimEnd('\') -ne $install) {
        throw 'Entree Windows de desinstallation incorrecte.'
    }
    if (!(Test-Path -LiteralPath $shortcut -PathType Leaf)) {
        throw 'Raccourci du menu Demarrer manquant.'
    }
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($shortcut)
    if ($link.TargetPath -ne $exe -or $link.WorkingDirectory -ne $install) {
        throw 'Le raccourci ne cible pas la copie installee.'
    }
    Write-Output 'Installation, inscription Windows et raccourci verifies.'

    $app = Start-Process -FilePath $exe -WorkingDirectory $install -WindowStyle Hidden -PassThru
    if (!$app.WaitForInputIdle(15000)) { throw 'La fenetre Max TV ne repond pas.' }
    $loaded = @{}
    for ($i = 0; $i -lt 30; $i++) {
        if ($app.HasExited) { throw "Max TV s'est arrete avec le code $($app.ExitCode)." }
        $app.Refresh()
        foreach ($module in $app.Modules) { $loaded[$module.ModuleName] = $module.FileName }
        if ($loaded.ContainsKey('sqlite3mc.dll')) { break }
        Start-Sleep -Milliseconds 500
    }
    foreach ($dll in @('flutter_windows.dll','libmpv-2.dll','sqlite3mc.dll','msvcp140.dll')) {
        if ($loaded[$dll] -ne (Join-Path $install $dll)) {
            throw "Max TV n'a pas charge $dll depuis son repertoire d'installation."
        }
    }
    Write-Output 'Demarrage Release et chargement des DLL locales verifies.'
    $app.Kill()
    $app.WaitForExit()
    Uninstall-MaxTvTestCopy
    if ((Test-Path -LiteralPath $uninstallKey) -or (Test-Path -LiteralPath $shortcut) -or
        (Test-Path -LiteralPath $install)) {
        throw 'Desinstallation incomplete.'
    }
    $done = $true
    Write-Output 'Desinstallation verifiee. Application, raccourci et entree Windows retires.'
} finally {
    if ($app) {
        if (!$app.HasExited) { $app.Kill(); $app.WaitForExit() }
        $app.Dispose()
    }
    if (!$done) { Uninstall-MaxTvTestCopy }
    Write-Output "Journaux locaux du test $work"
}
