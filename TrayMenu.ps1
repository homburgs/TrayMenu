# Copyright (c) 2026 S. Homburg
# Licensed under the MIT License. See LICENSE file for details.

<#
.SYNOPSIS
    Tray-Icon mit Menue zum Starten konfigurierter CMD-Dateien, Ordner und URLs.

.DESCRIPTION
    Zeigt ein Icon im Infobereich der Taskleiste. Links- oder Rechtsklick oeffnet das Menue,
    ebenso eine systemweite Tastenkombination (Standard: Alt+M).
    Das Skript laeuft, bis im Menue "Beenden" gewaehlt wird.

    Die Eintraege stehen in %USERPROFILE%\tray-menu.txt (UTF-8), eine Angabe pro Zeile:
        Name=Ziel    Menueeintrag, getrennt wird am ersten "=". Ziel ist eine Datei, ein Ordner oder eine URL.
                     Mit Argumenten: Name="Pfad" Argumente. Umgebungsvariablen wie %USERPROFILE% werden aufgeloest.
        Name:        Untermenue, tiefer eingerueckte Zeilen gehoeren dazu (beliebig tief)
        ---          Trennlinie
        # Text       Kommentar
        @hotkey=...  Tastenkombination, z. B. Ctrl+Alt+M, oder none zum Abschalten
    Fehlt die Datei beim Start oder bei "Neu laden", wird sie mit Beispieleintraegen angelegt.
    Aenderungen werden beim naechsten Oeffnen des Menues oder mit "Neu laden" uebernommen.

    Umschalt+Klick auf einen Eintrag startet die Datei als Administrator.

    Laeuft das Programm in der Windows-Sitzung schon, beendet sich ein weiterer Start sofort.

    TrayMenu.ico muss im selben Ordner wie das Skript liegen.

.PARAMETER Language
    Sprache der Oberflaeche: de, en, fr, it oder es.
    Ohne Angabe gilt die Windows-Anzeigesprache, bei nicht unterstuetzter Sprache Englisch.

.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1

.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1 -Language fr
#>

param(
    [ValidateSet('de', 'en', 'fr', 'it', 'es')]
    [string]$Language
)

# Nur eine Instanz pro Windows-Sitzung, der Mutex besteht bis zum Programmende
$isFirstInstance = $false
$instanceMutex = New-Object System.Threading.Mutex($false, 'Local\TrayMenu', [ref]$isFirstInstance)
if (-not $isFirstInstance) {
    $instanceMutex.Dispose()
    return
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$configFile = Join-Path $env:USERPROFILE 'tray-menu.txt'
$defaultHotkey = 'Alt+M'
$autostartLink = Join-Path ([Environment]::GetFolderPath('Startup')) 'TrayMenu.lnk'
# Nur hier ermitteln: in den Dateien unter src zeigen beide Variablen auf src
$appScript = $PSCommandPath
$appFolder = $PSScriptRoot

# build.ps1 ersetzt diese Zeilen fuer das Release durch den Inhalt der Dateien
. "$PSScriptRoot\src\Native.ps1"
. "$PSScriptRoot\src\Translations.ps1"
. "$PSScriptRoot\src\Actions.ps1"
. "$PSScriptRoot\src\Menu.ps1"

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = New-Object System.Drawing.Icon((Join-Path $appFolder 'TrayMenu.ico'), [System.Windows.Forms.SystemInformation]::SmallIconSize)
$notifyIcon.Text = 'CMD-Menu'
$notifyIcon.Visible = $true

# Private Methode: ContextMenuStrip.Show() wuerde sich bei Klick ausserhalb nicht schliessen
$showContextMenu = [System.Windows.Forms.NotifyIcon].GetMethod('ShowContextMenu', [System.Reflection.BindingFlags]'Instance, NonPublic')
# MouseDown, weil das Menue bei Rechtsklick schon vor dem MouseUp-Ereignis offen ist
$notifyIcon.add_MouseDown({ Update-MenuIfConfigChanged })
$notifyIcon.add_MouseUp({
    param($source, $eventArgs)
    if ($eventArgs.Button -eq 'Left') { [void]$showContextMenu.Invoke($source, $null) }
})

$hotkeyWindow = New-Object HotkeyWindow
$hotkeyWindow.add_Pressed({
    Update-MenuIfConfigChanged
    # Ohne bekannte Icon-Position oeffnet das Menue am Mauszeiger
    if (-not [TrayIconMenu]::Show($notifyIcon)) { [void]$showContextMenu.Invoke($notifyIcon, $null) }
})

Update-Menu

# Blockiert, bis "Beenden" Application.Exit() aufruft
[System.Windows.Forms.Application]::Run()
$notifyIcon.Dispose()
$instanceMutex.Dispose()
