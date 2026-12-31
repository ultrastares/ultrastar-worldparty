# Writes settings\version_short.nsh with VersionShort: major.minor, plus the patch
# only when it isn't 0 (same rule as USWPVersionStr in src/base/UConfig.pas).
# Called by variables.nsh at compile time.

$version = (Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\..\VERSION') -TotalCount 1).Trim()
$core = $version.Split('-')[0]
$parts = $core.Split('.')

$short = $parts[0] + '.' + $parts[1]
if ($parts.Count -gt 2 -and $parts[2] -ne '0') {
    $short = $short + '.' + $parts[2]
}

Set-Content -LiteralPath (Join-Path $PSScriptRoot 'version_short.nsh') -Value ('!define VersionShort "' + $short + '"') -Encoding ascii
