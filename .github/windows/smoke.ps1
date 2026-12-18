param(
    [Parameter(Mandatory)][string]$AppDir,
    [Parameter(Mandatory)][string]$Fixture,
    [Parameter(Mandatory)][string]$PythonVersion,
    [Parameter(Mandatory)][string]$Version,
    [switch]$Reference,
    [switch]$Installed
)
$ErrorActionPreference = 'Stop'
$work = Join-Path ([IO.Path]::GetTempPath()) "wxGlade smoke $([guid]::NewGuid())"
$project = Join-Path $work 'help-gui.wxg'
$cli = Join-Path $AppDir 'wxglade.exe'
$gui = Join-Path $AppDir 'wxgladew.exe'
$python = Join-Path $AppDir 'python\python.exe'

function Invoke-Bundled([string]$File, [string[]]$Arguments, [switch]$Window) {
    $start = [Diagnostics.ProcessStartInfo]::new($File)
    $start.WorkingDirectory = $AppDir
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = !$Window
    foreach ($arg in $Arguments) { $start.ArgumentList.Add($arg) }
    foreach ($key in @($start.Environment.Keys)) {
        if ($key -match '^(PYTHON|VIRTUAL_ENV|CONDA_|__PYVENV_LAUNCHER__)') { $null = $start.Environment.Remove($key) }
    }
    $start.Environment['PATH'] = "$env:SystemRoot\System32;$env:SystemRoot"
    $start.Environment['WXGLADE_CONFIG_PATH'] = $work
    Write-Host "Running $File $($Arguments[0])"
    $proc = [Diagnostics.Process]::Start($start)
    if ($Window) { return $proc }
    $output = $proc.StandardOutput.ReadToEndAsync()
    if (!$proc.WaitForExit(60000)) { $proc.Kill($true); throw "Timed out running $File $Arguments" }
    if ($Reference -and $proc.ExitCode -eq -1073741819 -and $PythonVersion -eq '3.12.0' -and $File -eq $cli) {
        # Track the original ZIP's known CLI failure separately from installer regressions.
        Write-Warning "SourceForge launcher access violation for $Arguments. Output: $($output.Result)"
        $script:exitErrors += "$($Arguments[0]) $($Arguments[1])"
    } elseif ($proc.ExitCode) { throw "$File $Arguments exited $($proc.ExitCode): $($output.Result)" }
    return $output.Result
}

function Test-Editor {
    # The launcher can delegate the GUI to its bundled pythonw.exe.
    $launcher = Invoke-Bundled $gui @($project) -Window
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $editor = $null
    try {
        do {
            Start-Sleep -Milliseconds 500
            $editor = Get-Process -Name wxgladew,pythonw,python -ErrorAction SilentlyContinue |
                Where-Object { $_.Path -in @($gui, $python, "$AppDir\python\pythonw.exe") -and
                               $_.MainWindowTitle -like "wxGlade:*$project*" } | Select-Object -First 1
            if ($editor) {
                Start-Sleep -Seconds 2
                $editor.Refresh()
                if (!$editor.Responding -or !$editor.CloseMainWindow() -or !$editor.WaitForExit(15000)) {
                    throw 'wxGlade did not respond to a normal close request'
                }
                if (!$launcher.WaitForExit(5000)) { throw 'GUI launcher did not exit after editor close' }
                if ($Reference -and $PythonVersion -eq '3.12.0' -and $launcher.ExitCode -eq -1073741819 -and
                    (!$editor.ExitCode -or $editor.ExitCode -eq -1073741819)) {
                    Write-Warning 'SourceForge GUI launcher reported an access violation after closing the project'
                    $script:exitErrors += 'GUI shutdown'
                } elseif ($editor.ExitCode -or $launcher.ExitCode) {
                    throw "GUI failed (editor $($editor.ExitCode), launcher $($launcher.ExitCode))"
                } else {
                    Write-Host 'Editor opened the project and closed normally'
                }
                return
            }
            if ($launcher.HasExited -and $launcher.ExitCode) { throw "Launcher exited $($launcher.ExitCode)" }
        } while ($timer.Elapsed.TotalSeconds -lt 60)
        throw 'No wxGlade main window showing help-gui.wxg'
    } catch {
        Get-Process -Name wxgladew,pythonw,python -ErrorAction SilentlyContinue |
            Select-Object Path,Id,MainWindowTitle | Format-List | Out-Host
        Get-ChildItem $work -Filter '*.log*' | ForEach-Object { Get-Content $_.FullName -Tail 40 }
        throw
    } finally {
        if (!$launcher.WaitForExit(3000)) { $launcher.Kill($true) }
        if ($editor -and !$editor.HasExited) { $editor.Kill($true) }
    }
}

$script:exitErrors = @()
Write-Host "Testing $AppDir (installed=$Installed, Python $PythonVersion)"
$pins = @'
import platform, struct, sys, win32api
from importlib.metadata import version
assert platform.python_version() == sys.argv[1] and struct.calcsize("P") == 8, sys.version
assert version("wxPython") == "4.2.1", version("wxPython")
assert version("pywin32") == "306", version("pywin32")
'@
$null = Invoke-Bundled $python @('-c', $pins, $PythonVersion)
$reported = Invoke-Bundled $cli @('--version')
if ($reported -notmatch "^wxGlade version $([regex]::Escape($Version))(\s|$)") { throw "Unexpected version: $reported" }

$null = New-Item -ItemType Directory -Path $work
try {
    Copy-Item -LiteralPath $Fixture -Destination $project
    foreach ($lang in @{perl='pl'; python='py'; 'C++'='cpp'}.GetEnumerator()) {
        $out = Join-Path $work "help.$($lang.Value)"
        $null = Invoke-Bundled $cli @('-g', $lang.Key, '-o', $out, $project)
        if ((Get-Content -Raw $out) -notmatch 'Win98HelpFrame') { throw "Missing frame in $out" }
    }
    if ((Get-Content -Raw "$work\help.h") -notmatch 'class Win98HelpFrame') { throw 'Invalid C++ header' }
    $null = Invoke-Bundled $python @('-m', 'py_compile', "$work\help.py")

    # Regeneration must both update the generated block and preserve a hand-written method.
    $perl = "$work\help.pl"
    $manual = 'sub user_code { return 42; }'
    $source = Get-Content -Raw $perl
    if (!$source.Contains('# begin wxGlade: Win98HelpFrame::new')) { throw 'Missing wxGlade markers' }
    $source.Replace('sub new {', "$manual`nsub new {") | Set-Content -NoNewline $perl
    (Get-Content -Raw $project).Replace('Windows Help', 'Updated Help') | Set-Content -NoNewline $project
    $null = Invoke-Bundled $cli @('-g', 'perl', '-o', $perl, $project)
    $result = Get-Content -Raw $perl
    if (!$result.Contains($manual) -or !$result.Contains('Updated Help') -or $result.Contains('Windows Help')) {
        throw 'Perl Keep user code regeneration failed'
    }
    Test-Editor
    if ($Reference) { return ($script:exitErrors | Sort-Object) }
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force
}
