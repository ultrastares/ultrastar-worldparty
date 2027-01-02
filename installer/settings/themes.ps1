# Separates the themes of the game from the classic ones (previous versions), which are the
# ones whose name starts with a number: the first ones are included in the installer and
# the others are packed in dist\<Archive>, to be uploaded to the release as an extra file.
# Writes settings\themes_list.nsh with the files to include and the sizes of the archive.
# Called by the installer script at compile time.

param([string]$Archive)

$ErrorActionPreference = 'Stop'
$themes = Join-Path $PSScriptRoot '..\..\game\themes'
$dist = Join-Path $PSScriptRoot '..\dist'
$items = Get-ChildItem -LiteralPath $themes
$old = @($items | Where-Object { $_.Name -match '^[0-9]' })

$lines = @('!macro INSTALL_THEMES', "`tSetOutPath `"`$INSTDIR\themes`"")
foreach ($item in $items | Where-Object { $_.Name -notmatch '^[0-9]' }) {
    $recursive = if ($item.PSIsContainer) { '/r /x .svn /x .gitignore ' } else { '' }
    $lines += "`tFile $recursive`"..\game\themes\$($item.Name)`""
}
$lines += '!macroend'

$target = Join-Path $dist $Archive
if (Test-Path -LiteralPath $target) {
    Remove-Item -LiteralPath $target
}
if ($old.Count -gt 0) {
    $7zip = Join-Path $env:ProgramW6432 '7-Zip\7z.exe'
    if (-not (Test-Path -LiteralPath $7zip)) {
        Write-Output "7-Zip is needed to pack the classic themes: $7zip not found"
        exit 1
    }
    New-Item -ItemType Directory -Force $dist | Out-Null
    Push-Location -LiteralPath $themes
    # the tar.exe of Windows 10 can't open LZMA, neither in the files nor in the headers
    & $7zip a -t7z -m0=Deflate -mhc=off -bso0 -bsp0 $target $old.Name
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) {
        exit $code
    }
    $size = ($old | Get-ChildItem -Recurse -File | Measure-Object Length -Sum).Sum
    $lines += '!define ThemesSize ' + [math]::Ceiling($size / 1KB)
    $lines += '!define ThemesDownloadSize ' + [math]::Ceiling((Get-Item -LiteralPath $target).Length / 1MB)
}

Set-Content -LiteralPath (Join-Path $PSScriptRoot 'themes_list.nsh') -Value $lines -Encoding utf8
