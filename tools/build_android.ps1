# Builds the Android APK for the Fire tablet.
# Run from the project folder:  powershell -ExecutionPolicy Bypass -File tools\build_android.ps1
# Add -Install to also install it on a tablet plugged in by USB (needs USB debugging on).
# The APK goes to ..\builds\MechBrawler.apk (next to the project folder).
#
# Signing: every build is signed with D:\Workspace\AndroidDev\keystore\mechbrawler-debug.keystore.
# Keep that file (back it up). The tablet only accepts an update signed with the same key;
# with a different key you would have to uninstall first, which deletes the saves.
param([switch]$Install)
$ErrorActionPreference = 'Stop'
$godot = 'D:\Workspace\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$adb = 'D:\Workspace\AndroidDev\sdk\platform-tools\adb.exe'
$project = Split-Path -Parent $PSScriptRoot
$out = Join-Path (Split-Path -Parent $project) 'builds\MechBrawler.apk'
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null

$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = 'D:\Workspace\AndroidDev\keystore\mechbrawler-debug.keystore'
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'androiddebugkey'
# The password lives next to the keystore (outside the project, never in git).
$pwFile = 'D:\Workspace\AndroidDev\keystore\keystore_password.txt'
if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) {
    if (-not (Test-Path $pwFile)) { throw "Missing $pwFile (one line: the keystore password)." }
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = (Get-Content $pwFile -Raw).Trim()
}

if (Test-Path $out) { Remove-Item $out }
& $godot --headless --path $project --export-release "Android" $out
if (-not (Test-Path $out)) { throw 'Export failed: no APK was made. See the messages above.' }
"Built $out ($([math]::Round((Get-Item $out).Length / 1MB, 1)) MB)"

if ($Install) {
    & $adb install -r $out
}
