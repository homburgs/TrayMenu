# Copyright (c) 2026 S. Homburg
# Licensed under the MIT License. See LICENSE file for details.

<#
.SYNOPSIS
    Tray-Icon mit Menue zum Starten konfigurierter CMD-Dateien.

.DESCRIPTION
    Zeigt ein Icon im Infobereich der Taskleiste. Links- oder Rechtsklick oeffnet das Menue.
    Das Skript laeuft, bis im Menue "Beenden" gewaehlt wird.

    Die Eintraege stehen in %USERPROFILE%\tray-menu.txt (UTF-8), eine Angabe pro Zeile:
        Name=Pfad    Menueeintrag, getrennt wird am ersten "="
        ---          Trennlinie
        # Text       Kommentar
    Fehlt die Datei, wird sie mit Beispieleintraegen angelegt.
    Aenderungen werden erst mit "Neu laden" uebernommen.

    TrayMenu.ico muss im selben Ordner wie das Skript liegen.

.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$configFile = Join-Path $env:USERPROFILE 'tray-menu.txt'

# Legt die Konfigurationsdatei mit Beispieleintraegen an, falls sie fehlt.
function New-ConfigFileIfMissing {
    if (Test-Path -LiteralPath $configFile) { return }

    @(
        '# Format: Name=Pfad zur CMD-Datei'
        '# Trennlinie: ---'
        'Build starten=C:\Scripts\build.cmd'
        '---'
        'Server starten=C:\Scripts\start server.cmd'
    ) | Set-Content -LiteralPath $configFile -Encoding UTF8
}

# Zeigt einen Fehler als Benachrichtigung am Tray-Icon. $notifyIcon muss bereits existieren.
function Show-ErrorMessage($message) {
    $notifyIcon.ShowBalloonTip(5000, 'CMD-Menu', $message, 'Error')
}

# Startet die Datei in ihrem eigenen Ordner als Arbeitsverzeichnis, ohne auf ihr Ende zu warten.
function Start-CmdFile($path) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Show-ErrorMessage "Datei nicht gefunden: $path"
        return
    }
    try {
        Start-Process -FilePath $path -WorkingDirectory (Split-Path -Parent $path) -ErrorAction Stop
    } catch {
        Show-ErrorMessage "Start fehlgeschlagen: $($_.Exception.Message)"
    }
}

# Fuegt dem Menue den Eintrag fuer eine (bereits getrimmte) Konfigurationszeile hinzu.
# Leerzeilen und Kommentare werden uebersprungen, ungueltige Zeilen gemeldet.
function Add-ConfiguredItem($menu, $line) {
    if ($line -eq '' -or $line.StartsWith('#')) { return }

    if ($line -eq '---') {
        [void]$menu.Items.Add('-')
        return
    }

    $name, $path = $line.Split('=', 2)
    if (-not $path) {
        Show-ErrorMessage "Ungueltige Zeile: $line"
        return
    }

    $item = $menu.Items.Add($name.Trim())
    # Pfad am Eintrag ablegen: $path existiert beim spaeteren Klick nicht mehr
    $item.Tag = $path.Trim()
    $item.add_Click({ param($source) Start-CmdFile $source.Tag })
}

# Baut das Menue komplett neu aus der Konfiguration auf, beim Start und bei "Neu laden".
function Update-Menu {
    $menu = New-Object System.Windows.Forms.ContextMenuStrip

    foreach ($line in Get-Content -LiteralPath $configFile -Encoding UTF8) {
        Add-ConfiguredItem $menu $line.Trim()
    }

    [void]$menu.Items.Add('-')
    $menu.Items.Add('Konfiguration').add_Click({ Start-Process notepad.exe "`"$configFile`"" })
    $menu.Items.Add('Neu laden').add_Click({ Update-Menu })
    $menu.Items.Add('Beenden').add_Click({ [System.Windows.Forms.Application]::Exit() })

    $notifyIcon.ContextMenuStrip = $menu
}

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = New-Object System.Drawing.Icon((Join-Path $PSScriptRoot 'TrayMenu.ico'), [System.Windows.Forms.SystemInformation]::SmallIconSize)
$notifyIcon.Text = 'CMD-Menu'
$notifyIcon.Visible = $true

# Private Methode: ContextMenuStrip.Show() wuerde sich bei Klick ausserhalb nicht schliessen
$showContextMenu = [System.Windows.Forms.NotifyIcon].GetMethod('ShowContextMenu', [System.Reflection.BindingFlags]'Instance, NonPublic')
$notifyIcon.add_MouseUp({
    param($source, $eventArgs)
    if ($eventArgs.Button -eq 'Left') { [void]$showContextMenu.Invoke($source, $null) }
})

New-ConfigFileIfMissing
Update-Menu

# Blockiert, bis "Beenden" Application.Exit() aufruft
[System.Windows.Forms.Application]::Run()
$notifyIcon.Dispose()
