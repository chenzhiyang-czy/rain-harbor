# PowerShell 7. Run from the repository root on a Windows x64 build machine.
$ErrorActionPreference = 'Stop'
$base = 'https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable'
$tools = "$PWD/checks/windows"
New-Item -ItemType Directory -Force "$tools/templates", "$PWD/build/windows/x64" | Out-Null

function Get-VerifiedGodotFile($suffix, $sha) {
    $path = "$tools/$suffix"
    if (!(Test-Path $path)) {
        curl.exe --fail --location --silent --show-error --retry 3 "${base}_$suffix" --output $path
        if ($LASTEXITCODE) { throw "Download failed: $suffix" }
    }
    if ((Get-FileHash -Algorithm SHA256 $path).Hash -ne $sha) { throw "SHA256 mismatch: $suffix" }
}

Get-VerifiedGodotFile 'win64.exe.zip' 'a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001'
Expand-Archive "$tools/win64.exe.zip" -DestinationPath "$tools/editor" -Force
$engine = (Get-ChildItem "$tools/editor" -Recurse -Filter '*console.exe' | Select-Object -First 1).FullName
if (!$engine) { throw "Godot console executable missing" }
function Invoke-GodotChecked([string[]]$arguments) {
    & $engine --headless --path game @arguments
    if ($LASTEXITCODE) { throw "Godot failed: $arguments" }
}
Invoke-GodotChecked @('--import')
foreach ($test in 'home_check','bridge_check','high_pass_check','menu_check','preferences_check','run_save_check') {
    Invoke-GodotChecked @('--script',"res://tests/$test.gd")
}
Get-VerifiedGodotFile 'export_templates.tpz' 'b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78'
tar.exe -xf "$tools/export_templates.tpz" -C $tools templates/windows_release_x86_64.exe templates/windows_debug_x86_64.exe
if ($LASTEXITCODE) { throw "Template extraction failed" }
$exe = "$PWD/build/windows/x64/BorrowedShadows.exe"
Invoke-GodotChecked @('--export-release','Windows x64',$exe)
if (!(Test-Path "$PWD/build/windows/x64/BorrowedShadows.pck")) { throw 'PCK missing' }
$log = "$tools/smoke.log"
$proc = Start-Process -FilePath $exe -ArgumentList "--headless --verbose --log-file `"$log`" --quit-after 120" -PassThru -Wait
if ($proc.ExitCode -ne 0 -or !(Test-Path $log)) { throw "Startup failed: $($proc.ExitCode)" }
$content = Get-Content $log -Raw
if ($content -match 'SCRIPT ERROR|Failed to load|Parse Error' -or $content -notmatch 'home/main') {
    Write-Output $content
    throw "Main menu failed to load"
}
Write-Output "PASS: Windows x64 release startup"
