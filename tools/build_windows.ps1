# Builds the Windows PC version of the game (one .exe, full screen at the monitor's
# own resolution, e.g. 4K).
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File tools\build_windows.ps1
# Add -Run to start it straight after building.
# The game goes to ..\builds\MechBrawler.exe (next to the project folder).
# Saves are in %APPDATA%\Godot\app_userdata\Mech Brawler\ (the same ones F5 in the editor uses).
# Needs the Godot 4.7.2 Windows export templates (Godot editor: Editor > Manage Export Templates).
param([switch]$Run)
$ErrorActionPreference = 'Stop'
$godot = 'D:\Workspace\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$project = Split-Path -Parent $PSScriptRoot
$out = Join-Path (Split-Path -Parent $project) 'builds\MechBrawler.exe'
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null

if (Test-Path $out) { Remove-Item $out }
& $godot --headless --path $project --export-release "Windows Desktop" $out
if (-not (Test-Path $out)) { throw 'Export failed: no .exe was made. See the messages above.' }
"Built $out ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"

if ($Run) {
    Start-Process $out
}
