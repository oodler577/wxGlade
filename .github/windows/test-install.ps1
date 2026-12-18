param(
    [Parameter(Mandatory)][ValidateSet('compat','upstream')][string]$Variant,
    [Parameter(Mandatory)][string]$Work
)
$ErrorActionPreference = 'Stop'
$info = Get-Content -Raw "$PSScriptRoot\release.json" | ConvertFrom-Json
$name = 'wxGlade'
$suffix = ''
$runtime = $info.python
if ($Variant -eq 'upstream') {
    $name = 'wxGlade (Upstream)'
    $suffix = '-upstream'
    $runtime = $info.upstream_python
}
$prefix = "wxGlade-$($info.version)-win64"
$installer = Join-Path $PWD "$prefix$suffix-setup.exe"
$installDir = Join-Path $env:LOCALAPPDATA "Programs\$name"
$menu = Join-Path ([Environment]::GetFolderPath('Programs')) "$name.lnk"
$desktop = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) "$name.lnk"
$smoke = @{ Fixture = "$Work\help-gui.wxg"; PythonVersion = $runtime; Version = $info.version; Reference = ($Variant -eq 'upstream') }
$quiet = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-')
function Run-Setup($file, $options) {
    $process = Start-Process -FilePath $file -ArgumentList $options -Wait -PassThru
    if ($process.ExitCode) { throw "Setup failed ($($process.ExitCode)): $file" }
}
function Check-Shortcut($file) {
    if (!(Test-Path -LiteralPath $file)) { throw "Missing $file" }
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut($file)
    if ($link.TargetPath -ne "$installDir\wxgladew.exe" -or $link.WorkingDirectory -ne $installDir) {
        throw "Incorrect target or working directory for $file"
    }
}

# Only use a clean disposable CI user profile.
foreach ($path in $installDir,$menu,$desktop) {
    if (Test-Path -LiteralPath $path) { throw "Pre-existing install: $path" }
}
$portable = "$Work\Portable Test"
if ($Variant -eq 'compat') {
    python -m zipfile -e "$prefix-portable.zip" $portable
    if ($LASTEXITCODE) { throw 'Cannot extract portable ZIP' }
} else {
    $null = New-Item -ItemType Directory -Path $portable
    Copy-Item -LiteralPath "$Work\wxGlade" -Destination "$portable\wxGlade" -Recurse
}
$before = & "$PSScriptRoot\smoke.ps1" -AppDir "$portable\wxGlade" @smoke

Write-Host 'Checking default install and optional desktop shortcut on reinstall'
Run-Setup $installer $quiet
Check-Shortcut $menu
if (Test-Path -LiteralPath $desktop) { throw 'Desktop shortcut must be opt-in' }
Copy-Item $smoke.Fixture "$installDir\user-project.wxg"
Run-Setup $installer ($quiet + '/TASKS=desktopicon')
Check-Shortcut $menu
Check-Shortcut $desktop
# Ensure all shipped files survive the installer without modification.
@'
import hashlib, pathlib, sys
src, dest = map(pathlib.Path, sys.argv[1:])
def digest(p):
    return hashlib.sha256(p.read_bytes()).digest()
for f in src.rglob('*'):
    if f.is_file() and digest(f) != digest(dest / f.relative_to(src)):
        raise RuntimeError(f'Installer changed {f}')
'@ | python - "$Work\wxGlade" $installDir
if ($LASTEXITCODE) { throw 'Installed payload comparison failed' }
$after = & "$PSScriptRoot\smoke.ps1" -AppDir $installDir -Installed @smoke
Write-Host 'Checking uninstall and project preservation'
Run-Setup "$installDir\unins000.exe" $quiet
foreach ($path in $menu,$desktop,"$installDir\wxglade.exe","$installDir\wxgladew.exe","$installDir\python\python.exe") {
    if (Test-Path -LiteralPath $path) { throw "Uninstaller left $path" }
}
if ((Get-FileHash "$installDir\user-project.wxg").Hash -ne (Get-FileHash $smoke.Fixture).Hash) {
    throw 'User project was not preserved'
}

if (($before -join ',') -ne ($after -join ',')) { throw 'Installer changed launcher exit behavior' }
if ($before) {
    $message = "SourceForge reference only. launcher access violations (0xC0000005) before and after install: $($before -join ', ')."
    Write-Host "::warning::$message"
    $message >> $env:GITHUB_STEP_SUMMARY
}
