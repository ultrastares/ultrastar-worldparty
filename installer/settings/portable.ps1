# Packs the portable version in dist\<Archive>, with the same files as the installer: only the
# ones listed here, because the game folder can also have the songs, scores and settings of the
# developer. The classic themes, whose name starts with a number, are not included.
# Called by the installer script at compile time, it can also be executed alone without parameters.

param([string]$Archive)

$ErrorActionPreference = 'Stop'
$game = Join-Path $PSScriptRoot '..\..\game'
$dist = Join-Path $PSScriptRoot '..\dist'
$7zip = Join-Path $env:ProgramW6432 '7-Zip\7z.exe'
if (-not (Test-Path -LiteralPath $7zip)) {
    Write-Output "7-Zip is needed to pack the portable version: $7zip not found"
    exit 1
}

if (-not $Archive) {
    & (Join-Path $PSScriptRoot 'version.ps1')
    $version = [regex]::Match((Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'version_short.nsh')), '"(.+)"').Groups[1].Value
    $Archive = "WorldParty $version portable.7z"
}

$items = @('avatars', 'covers', 'fonts', 'languages', 'licenses', 'plugins', 'resources', 'soundfonts', 'sounds', 'visuals')
$items += 'Readme.txt', 'WorldParty.exe', 'WorldPartyDebug.exe'
$items += (Get-ChildItem -LiteralPath $game -Filter '*.dll').Name
$items += (Get-ChildItem -LiteralPath (Join-Path $game 'webs') -Filter '*.dll').Name | ForEach-Object { "webs\$_" }
$items += (Get-ChildItem -LiteralPath (Join-Path $game 'themes') | Where-Object { $_.Name -notmatch '^[0-9]' }).Name | ForEach-Object { "themes\$_" }

New-Item -ItemType Directory -Force $dist | Out-Null
$target = Join-Path (Resolve-Path -LiteralPath $dist).ProviderPath $Archive
if (Test-Path -LiteralPath $target) {
    Remove-Item -LiteralPath $target
}
Push-Location -LiteralPath $game
& $7zip a -t7z -mx=9 -bso0 -bsp0 '-xr!.svn' '-xr!.gitignore' $target $items
$code = $LASTEXITCODE
Pop-Location
if ($code -eq 0) {
    # everything inside a folder, to not mix the files with others when extracting
    $folder = 'WorldParty' # short because some files of visuals are near the maximum path length of Windows
    $names = $items | ForEach-Object { $_.Split('\')[0] } | Select-Object -Unique | ForEach-Object { $_; "$folder\$_" }
    & $7zip rn -bso0 -bsp0 $target $names
    $code = $LASTEXITCODE
}
exit $code
