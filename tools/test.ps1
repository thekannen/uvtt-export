# Runs the GDScript tests in stock Godot 3.0.6 (path in $env:GODOT), the
# Godot 3.0 syntax check from a Cartouche checkout (CARTOUCHE_DIR), and
# the release builder's Python tests.
# Exit code 0 only if every test passes, Godot printed no SCRIPT ERROR (an
# error inside a called function doesn't fail the test that called it), and
# the syntax check is clean.
$root = Split-Path -Parent $PSScriptRoot
if (-not $env:GODOT) { Write-Host "Set GODOT to a stock Godot 3.0.6 executable"; exit 2 }
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("uvtt-tests-" + [guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null
$empty = Join-Path $tmp "stdin.txt"
New-Item -ItemType File $empty | Out-Null
$outFile = Join-Path $tmp "out.txt"
$errFile = Join-Path $tmp "err.txt"
# Empty input: a script error must not leave Godot waiting at its debugger prompt.
$proc = Start-Process -FilePath $env:GODOT -NoNewWindow -Wait -PassThru `
    -ArgumentList @("--no-window", "--path", "`"$(Join-Path $root 'tests')`"", "-s", "run_tests.gd") `
    -RedirectStandardInput $empty -RedirectStandardOutput $outFile -RedirectStandardError $errFile
$out = @(Get-Content $outFile) + @(Get-Content $errFile)
$out | Where-Object { $_ -notmatch "^OpenGL" } | ForEach-Object { Write-Host $_ }
$tests = $proc.ExitCode
$scriptErrors = @($out | Where-Object { $_ -match "SCRIPT ERROR" }).Count
if ($scriptErrors -gt 0) { Write-Host "$scriptErrors SCRIPT ERROR line(s): failing the run" }
Remove-Item -Recurse -Force $tmp
# CARTOUCHE_DIR: a Cartouche checkout; default: "cartouche" beside this repository.
$cartouche = if ($env:CARTOUCHE_DIR) { $env:CARTOUCHE_DIR } else { Join-Path $root "..\cartouche" }
$checker = Join-Path $cartouche "tools\check_gdscript.py"
if (-not (Test-Path $checker)) { Write-Host "No $checker`: set CARTOUCHE_DIR to a Cartouche checkout"; exit 2 }
$files = @(Get-ChildItem (Join-Path $root "mod"), (Join-Path $root "tests") -Filter *.gd | ForEach-Object { $_.FullName })
python $checker @files
$check = $LASTEXITCODE
# The release builder's tests.
python -m unittest discover -s (Join-Path $root "tests") -p "test_*.py"
$py = $LASTEXITCODE
if ($tests -ne 0 -or $scriptErrors -gt 0 -or $check -ne 0 -or $py -ne 0) { exit 1 }
exit 0
