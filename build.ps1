# Copyright (c) 2026 S. Homburg
# Licensed under the MIT License. See LICENSE file for details.

<#
.SYNOPSIS
    Fuegt TrayMenu.ps1 und die Dateien unter src zu einer einzigen dist\TrayMenu.ps1 zusammen.

.DESCRIPTION
    Icon und Lizenz werden dazukopiert, der Ordner dist ist damit der Inhalt des Release-ZIPs.
    Laeuft mit Windows PowerShell 5.1 und mit PowerShell 7 (GitHub-Workflow unter Linux).
#>

$ErrorActionPreference = 'Stop'

$dist = Join-Path $PSScriptRoot 'dist'
[void](New-Item -ItemType Directory -Path $dist -Force)

$main = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot 'TrayMenu.ps1'))
$merged = [regex]::Replace($main, '(?m)^\. "\$PSScriptRoot\\src\\([^"\r\n]+)"', {
    param($match)
    $source = Join-Path (Join-Path $PSScriptRoot 'src') $match.Groups[1].Value
    # Leerzeile dahinter trennt die Abschnitte
    [System.IO.File]::ReadAllText($source).TrimEnd() + "`n"
})
if ($merged -match '\\src\\') { throw 'Nicht alle Dateien aus src wurden eingefuegt.' }

# Mit BOM, sonst liest PowerShell 5.1 die Akzente falsch
[System.IO.File]::WriteAllText((Join-Path $dist 'TrayMenu.ps1'), $merged, (New-Object System.Text.UTF8Encoding $true))
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'TrayMenu.ico'), (Join-Path $PSScriptRoot 'LICENSE') -Destination $dist
