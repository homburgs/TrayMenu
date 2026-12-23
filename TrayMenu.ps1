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

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$configFile = Join-Path $env:USERPROFILE 'tray-menu.txt'

# Diese Datei muss UTF-8 mit BOM bleiben, sonst liest PowerShell 5.1 die Akzente falsch
$translations = @{
    de = @{
        Configuration   = 'Konfiguration'
        Reload          = 'Neu laden'
        Exit            = 'Beenden'
        FileNotFound    = 'Datei nicht gefunden: {0}'
        StartFailed     = 'Start fehlgeschlagen: {0}'
        InvalidLine     = 'Ungültige Zeile: {0}'
        SampleFormat    = 'Format: Name=Pfad zur CMD-Datei'
        SampleSeparator = 'Trennlinie: ---'
        SampleBuild     = 'Build starten'
        SampleServer    = 'Server starten'
    }
    en = @{
        Configuration   = 'Configuration'
        Reload          = 'Reload'
        Exit            = 'Exit'
        FileNotFound    = 'File not found: {0}'
        StartFailed     = 'Launch failed: {0}'
        InvalidLine     = 'Invalid line: {0}'
        SampleFormat    = 'Format: Name=Path to the CMD file'
        SampleSeparator = 'Separator: ---'
        SampleBuild     = 'Start build'
        SampleServer    = 'Start server'
    }
    fr = @{
        Configuration   = 'Configuration'
        Reload          = 'Recharger'
        Exit            = 'Quitter'
        FileNotFound    = 'Fichier introuvable : {0}'
        StartFailed     = 'Échec du démarrage : {0}'
        InvalidLine     = 'Ligne non valide : {0}'
        SampleFormat    = 'Format : Nom=Chemin du fichier CMD'
        SampleSeparator = 'Séparateur : ---'
        SampleBuild     = 'Lancer le build'
        SampleServer    = 'Démarrer le serveur'
    }
    it = @{
        Configuration   = 'Configurazione'
        Reload          = 'Ricarica'
        Exit            = 'Esci'
        FileNotFound    = 'File non trovato: {0}'
        StartFailed     = 'Avvio non riuscito: {0}'
        InvalidLine     = 'Riga non valida: {0}'
        SampleFormat    = 'Formato: Nome=Percorso del file CMD'
        SampleSeparator = 'Separatore: ---'
        SampleBuild     = 'Avvia build'
        SampleServer    = 'Avvia server'
    }
    es = @{
        Configuration   = 'Configuración'
        Reload          = 'Recargar'
        Exit            = 'Salir'
        FileNotFound    = 'Archivo no encontrado: {0}'
        StartFailed     = 'Error al iniciar: {0}'
        InvalidLine     = 'Línea no válida: {0}'
        SampleFormat    = 'Formato: Nombre=Ruta del archivo CMD'
        SampleSeparator = 'Separador: ---'
        SampleBuild     = 'Iniciar build'
        SampleServer    = 'Iniciar servidor'
    }
}

$text = $translations[$(if ($Language) { $Language } else { (Get-UICulture).TwoLetterISOLanguageName })]
if (-not $text) { $text = $translations['en'] }

# Legt die Konfigurationsdatei mit Beispieleintraegen an, falls sie fehlt.
function New-ConfigFileIfMissing {
    if (Test-Path -LiteralPath $configFile) { return }

    @(
        "# $($text.SampleFormat)"
        "# $($text.SampleSeparator)"
        "$($text.SampleBuild)=C:\Scripts\build.cmd"
        '---'
        "$($text.SampleServer)=C:\Scripts\start server.cmd"
    ) | Set-Content -LiteralPath $configFile -Encoding UTF8
}

# Zeigt einen Fehler als Benachrichtigung am Tray-Icon. $notifyIcon muss bereits existieren.
function Show-ErrorMessage($message) {
    $notifyIcon.ShowBalloonTip(5000, 'CMD-Menu', $message, 'Error')
}

# Startet die Datei in ihrem eigenen Ordner als Arbeitsverzeichnis, ohne auf ihr Ende zu warten.
function Start-CmdFile($path) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Show-ErrorMessage ($text.FileNotFound -f $path)
        return
    }
    try {
        Start-Process -FilePath $path -WorkingDirectory (Split-Path -Parent $path) -ErrorAction Stop
    } catch {
        Show-ErrorMessage ($text.StartFailed -f $_.Exception.Message)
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
        Show-ErrorMessage ($text.InvalidLine -f $line)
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
    $menu.Items.Add($text.Configuration).add_Click({ Start-Process notepad.exe "`"$configFile`"" })
    $menu.Items.Add($text.Reload).add_Click({ Update-Menu })
    $menu.Items.Add($text.Exit).add_Click({ [System.Windows.Forms.Application]::Exit() })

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
