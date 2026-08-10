[CmdletBinding()]
param(
    [string]$UserDataRoot = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Paradox Interactive\Hearts of Iron IV'),
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$modRoot = Join-Path $UserDataRoot 'mod'
$targetMod = Join-Path $modRoot 'iron_secretary'
$targetDescriptor = Join-Path $modRoot 'iron_secretary.mod'
$resolvedModRoot = [System.IO.Path]::GetFullPath($modRoot)
$resolvedTarget = [System.IO.Path]::GetFullPath($targetMod)

if (-not $resolvedTarget.StartsWith($resolvedModRoot + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe uninstall target: $resolvedTarget"
}

if (-not $Force) {
    $answer = Read-Host 'Remove Iron Secretary from the HOI4 mod folder? Type YES to continue'
    if ($answer -cne 'YES') {
        Write-Host 'Cancelled. Nothing was removed.'
        exit 0
    }
}

if (Test-Path -LiteralPath $targetMod) { Remove-Item -LiteralPath $targetMod -Recurse -Force }
if (Test-Path -LiteralPath $targetDescriptor) { Remove-Item -LiteralPath $targetDescriptor -Force }

Write-Host 'Iron Secretary removed. Timestamped installer backups were preserved.' -ForegroundColor Green

