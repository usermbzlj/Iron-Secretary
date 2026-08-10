[CmdletBinding()]
param(
    [string]$UserDataRoot = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Paradox Interactive\Hearts of Iron IV')
)

$ErrorActionPreference = 'Stop'
$packageRoot = $PSScriptRoot
$sourceMod = Join-Path $packageRoot 'iron_secretary'
$sourceDescriptor = Join-Path $packageRoot 'iron_secretary.mod'
$modRoot = Join-Path $UserDataRoot 'mod'
$targetMod = Join-Path $modRoot 'iron_secretary'
$targetDescriptor = Join-Path $modRoot 'iron_secretary.mod'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$stage = Join-Path $modRoot "iron_secretary.installing-$stamp"
$backupMod = Join-Path $modRoot "iron_secretary.backup-$stamp"
$backupDescriptor = Join-Path $modRoot "iron_secretary.mod.backup-$stamp"

if (-not (Test-Path -LiteralPath $sourceMod -PathType Container)) { throw "Package is missing: $sourceMod" }
if (-not (Test-Path -LiteralPath $sourceDescriptor -PathType Leaf)) { throw "Package is missing: $sourceDescriptor" }

$resolvedModRoot = [System.IO.Path]::GetFullPath($modRoot)
$resolvedTarget = [System.IO.Path]::GetFullPath($targetMod)
if (-not $resolvedTarget.StartsWith($resolvedModRoot + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe install target: $resolvedTarget"
}

New-Item -ItemType Directory -Path $modRoot -Force | Out-Null
Copy-Item -LiteralPath $sourceMod -Destination $stage -Recurse -Force

try {
    if (Test-Path -LiteralPath $targetMod) {
        Move-Item -LiteralPath $targetMod -Destination $backupMod
        Write-Host "Previous mod moved to: $backupMod"
    }
    Move-Item -LiteralPath $stage -Destination $targetMod

    if (Test-Path -LiteralPath $targetDescriptor) {
        Copy-Item -LiteralPath $targetDescriptor -Destination $backupDescriptor -Force
        Write-Host "Previous descriptor backed up to: $backupDescriptor"
    }
    Copy-Item -LiteralPath $sourceDescriptor -Destination $targetDescriptor -Force
}
catch {
    if ((-not (Test-Path -LiteralPath $targetMod)) -and (Test-Path -LiteralPath $backupMod)) {
        Move-Item -LiteralPath $backupMod -Destination $targetMod
    }
    throw
}

Write-Host ''
Write-Host 'Iron Secretary 2.1.0 installed successfully.' -ForegroundColor Green
Write-Host "Mod folder: $targetMod"
Write-Host 'Open Paradox Launcher and add "Iron Secretary" to the active playset.'
