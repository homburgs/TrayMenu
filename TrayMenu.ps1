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

# HotkeyWindow: unsichtbares Fenster, das die systemweite Tastenkombination (WM_HOTKEY) empfaengt
# TrayIconMenu: oeffnet das Menue am Tray-Icon statt am Mauszeiger
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class HotkeyWindow : NativeWindow {
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr hWnd, int id, uint modifiers, uint key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    public event EventHandler Pressed;
    public HotkeyWindow() { CreateHandle(new CreateParams()); }
    public bool Register(uint modifiers, uint key) { return RegisterHotKey(Handle, 1, modifiers, key); }
    public void Unregister() { UnregisterHotKey(Handle, 1); }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0312 && Pressed != null) { Pressed(this, EventArgs.Empty); }
        base.WndProc(ref m);
    }
}

public static class TrayIconMenu {
    struct IconId { public int Size; public IntPtr Window; public int Id; public Guid Guid; }
    struct Rect { public int Left, Top, Right, Bottom; }

    [DllImport("shell32.dll")] static extern int Shell_NotifyIconGetRect(ref IconId id, out Rect rect);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr hWnd);

    // Wie NotifyIcon.ShowContextMenu, nur mit der Icon-Mitte als Position. false: Position unbekannt.
    public static bool Show(NotifyIcon icon) {
        const BindingFlags flags = BindingFlags.Instance | BindingFlags.NonPublic;
        var window = (NativeWindow)typeof(NotifyIcon).GetField("window", flags).GetValue(icon);
        var id = new IconId { Window = window.Handle, Id = (int)typeof(NotifyIcon).GetField("id", flags).GetValue(icon) };
        id.Size = Marshal.SizeOf(id);
        Rect rect;
        if (Shell_NotifyIconGetRect(ref id, out rect) != 0) { return false; }

        SetForegroundWindow(window.Handle);
        typeof(ContextMenuStrip).GetMethod("ShowInTaskbar", flags).Invoke(icon.ContextMenuStrip,
            new object[] { (rect.Left + rect.Right) / 2, (rect.Top + rect.Bottom) / 2 });
        return true;
    }
}
'@

$configFile = Join-Path $env:USERPROFILE 'tray-menu.txt'
$defaultHotkey = 'Alt+M'
$autostartLink = Join-Path ([Environment]::GetFolderPath('Startup')) 'TrayMenu.lnk'

# Diese Datei muss UTF-8 mit BOM bleiben, sonst liest PowerShell 5.1 die Akzente falsch
$translations = @{
    de = @{
        Configuration   = 'Konfiguration'
        Reload          = 'Neu laden'
        Autostart       = 'Mit Windows starten'
        AutostartFailed = 'Autostart nicht änderbar: {0}'
        Exit            = 'Beenden'
        FileNotFound    = 'Datei nicht gefunden: {0}'
        StartFailed     = 'Start fehlgeschlagen: {0}'
        InvalidLine     = 'Ungültige Zeile {0}: {1}'
        InvalidHotkey   = 'Ungültige Tastenkombination: {0}'
        HotkeyInUse     = 'Tastenkombination bereits belegt: {0}'
        SampleFormat    = 'Format: Name=Datei, Ordner oder URL, mit Argumenten: Name="Datei" Argumente'
        SampleSubmenu   = 'Untermenü: Name: (zugehörige Zeilen darunter einrücken)'
        SampleSeparator = 'Trennlinie: ---'
        SampleHotkey    = 'Tastenkombination zum Öffnen des Menüs (none = aus):'
        SampleBuild     = 'Build starten'
        SampleServer    = 'Server starten'
        SampleMenu      = 'Server'
    }
    en = @{
        Configuration   = 'Configuration'
        Reload          = 'Reload'
        Autostart       = 'Start with Windows'
        AutostartFailed = 'Could not change autostart: {0}'
        Exit            = 'Exit'
        FileNotFound    = 'File not found: {0}'
        StartFailed     = 'Launch failed: {0}'
        InvalidLine     = 'Invalid line {0}: {1}'
        InvalidHotkey   = 'Invalid keyboard shortcut: {0}'
        HotkeyInUse     = 'Keyboard shortcut already in use: {0}'
        SampleFormat    = 'Format: Name=File, folder or URL, with arguments: Name="File" arguments'
        SampleSubmenu   = 'Submenu: Name: (indent its lines below)'
        SampleSeparator = 'Separator: ---'
        SampleHotkey    = 'Keyboard shortcut that opens the menu (none = off):'
        SampleBuild     = 'Start build'
        SampleServer    = 'Start server'
        SampleMenu      = 'Server'
    }
    fr = @{
        Configuration   = 'Configuration'
        Reload          = 'Recharger'
        Autostart       = 'Lancer au démarrage de Windows'
        AutostartFailed = 'Impossible de modifier le démarrage automatique : {0}'
        Exit            = 'Quitter'
        FileNotFound    = 'Fichier introuvable : {0}'
        StartFailed     = 'Échec du démarrage : {0}'
        InvalidLine     = 'Ligne {0} non valide : {1}'
        InvalidHotkey   = 'Raccourci clavier non valide : {0}'
        HotkeyInUse     = 'Raccourci clavier déjà utilisé : {0}'
        SampleFormat    = 'Format : Nom=Fichier, dossier ou URL, avec arguments : Nom="Fichier" arguments'
        SampleSubmenu   = 'Sous-menu : Nom: (indenter ses lignes en dessous)'
        SampleSeparator = 'Séparateur : ---'
        SampleHotkey    = 'Raccourci clavier pour ouvrir le menu (none = désactivé) :'
        SampleBuild     = 'Lancer le build'
        SampleServer    = 'Démarrer le serveur'
        SampleMenu      = 'Serveur'
    }
    it = @{
        Configuration   = 'Configurazione'
        Reload          = 'Ricarica'
        Autostart       = 'Avvia con Windows'
        AutostartFailed = 'Impossibile modificare l''avvio automatico: {0}'
        Exit            = 'Esci'
        FileNotFound    = 'File non trovato: {0}'
        StartFailed     = 'Avvio non riuscito: {0}'
        InvalidLine     = 'Riga {0} non valida: {1}'
        InvalidHotkey   = 'Scelta rapida non valida: {0}'
        HotkeyInUse     = 'Scelta rapida già in uso: {0}'
        SampleFormat    = 'Formato: Nome=File, cartella o URL, con argomenti: Nome="File" argomenti'
        SampleSubmenu   = 'Sottomenu: Nome: (far rientrare le righe sottostanti)'
        SampleSeparator = 'Separatore: ---'
        SampleHotkey    = 'Scelta rapida da tastiera per aprire il menu (none = disattivata):'
        SampleBuild     = 'Avvia build'
        SampleServer    = 'Avvia server'
        SampleMenu      = 'Server'
    }
    es = @{
        Configuration   = 'Configuración'
        Reload          = 'Recargar'
        Autostart       = 'Iniciar con Windows'
        AutostartFailed = 'No se pudo cambiar el inicio automático: {0}'
        Exit            = 'Salir'
        FileNotFound    = 'Archivo no encontrado: {0}'
        StartFailed     = 'Error al iniciar: {0}'
        InvalidLine     = 'Línea {0} no válida: {1}'
        InvalidHotkey   = 'Atajo de teclado no válido: {0}'
        HotkeyInUse     = 'Atajo de teclado ya en uso: {0}'
        SampleFormat    = 'Formato: Nombre=Archivo, carpeta o URL, con argumentos: Nombre="Archivo" argumentos'
        SampleSubmenu   = 'Submenú: Nombre: (sangrar sus líneas debajo)'
        SampleSeparator = 'Separador: ---'
        SampleHotkey    = 'Atajo de teclado para abrir el menú (none = desactivado):'
        SampleBuild     = 'Iniciar build'
        SampleServer    = 'Iniciar servidor'
        SampleMenu      = 'Servidor'
    }
}

$text = $translations[$(if ($Language) { $Language } else { (Get-UICulture).TwoLetterISOLanguageName })]
if (-not $text) { $text = $translations['en'] }

# Legt die Konfigurationsdatei mit Beispieleintraegen an, falls sie fehlt.
function New-ConfigFileIfMissing {
    if (Test-Path -LiteralPath $configFile) { return }

    @(
        "# $($text.SampleFormat)"
        "# $($text.SampleSubmenu)"
        "# $($text.SampleSeparator)"
        "# $($text.SampleHotkey)"
        "@hotkey=$defaultHotkey"
        "$($text.SampleBuild)=C:\Scripts\build.cmd"
        '---'
        "$($text.SampleMenu):"
        "    $($text.SampleServer)=C:\Scripts\start server.cmd"
    ) | Set-Content -LiteralPath $configFile -Encoding UTF8
}

# Zeigt einen Fehler als Benachrichtigung am Tray-Icon. $notifyIcon muss bereits existieren.
function Show-ErrorMessage($message) {
    # Windows zeigt hoechstens 255 Zeichen an
    if ($message.Length -gt 255) { $message = $message.Substring(0, 252) + '...' }
    $notifyIcon.ShowBalloonTip(5000, 'CMD-Menu', $message, 'Error')
}

# Oeffnet eine Datei, einen Ordner oder eine URL, ohne auf das Ende zu warten. Argumente nur bei "Pfad" Argumente.
# Dateien starten in ihrem eigenen Ordner, mit $asAdmin nach UAC-Abfrage. Ordner und URLs ignorieren $asAdmin.
function Start-Target($target, $asAdmin) {
    $path, $arguments = if ($target -match '^"([^"]+)"\s*(.*)$') { $Matches[1], $Matches[2] } else { $target, '' }
    $path = [Environment]::ExpandEnvironmentVariables($path)
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.UseShellExecute = $true

    if ($path -match '^[a-z][a-z0-9+.-]+://') {
        $startInfo.FileName = $path
    } elseif (Test-Path -LiteralPath $path -PathType Container) {
        # Mit "\" am Ende, sonst koennte Windows statt "Tools" eine "Tools.cmd" daneben starten
        $startInfo.FileName = $path.TrimEnd('\') + '\'
    } elseif (Test-Path -LiteralPath $path -PathType Leaf) {
        $startInfo.FileName = $path
        $startInfo.Arguments = [Environment]::ExpandEnvironmentVariables($arguments)
        $startInfo.WorkingDirectory = Split-Path -Parent $path
        if ($asAdmin) {
            $startInfo.Verb = 'runas'
            # Mit Adminrechten kann das Arbeitsverzeichnis verloren gehen, daher wechselt cmd selbst dorthin
            if ($path -match '\.(cmd|bat)$') {
                $startInfo.FileName = $env:ComSpec
                $startInfo.Arguments = '/s /c "pushd "{0}" && "{1}" {2}"' -f $startInfo.WorkingDirectory, $path, $startInfo.Arguments
            }
        }
    } else {
        Show-ErrorMessage ($text.FileNotFound -f $path)
        return
    }

    try {
        [void][System.Diagnostics.Process]::Start($startInfo)
    } catch {
        $cause = $_.Exception.GetBaseException()
        # 1223: UAC-Abfrage vom Benutzer abgelehnt
        if ($cause.NativeErrorCode -ne 1223) { Show-ErrorMessage ($text.StartFailed -f $cause.Message) }
    }
}

# Schaltet den Autostart um: legt die Verknuepfung im Autostart-Ordner an oder loescht sie.
function Switch-Autostart {
    try {
        if (Test-Path -LiteralPath $autostartLink) {
            Remove-Item -LiteralPath $autostartLink -ErrorAction Stop
            return
        }
        $link = (New-Object -ComObject WScript.Shell -ErrorAction Stop).CreateShortcut($autostartLink)
        $link.TargetPath = Join-Path $PSHOME 'powershell.exe'
        $link.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""
        if ($Language) { $link.Arguments += " -Language $Language" }
        $link.WorkingDirectory = $PSScriptRoot
        $link.IconLocation = Join-Path $PSScriptRoot 'TrayMenu.ico'
        $link.WindowStyle = 7 # minimiert, damit kein Konsolenfenster aufblitzt
        $link.Save()
    } catch {
        Show-ErrorMessage ($text.AutostartFailed -f $_.Exception.Message)
    }
}

# Ersetzt die systemweite Tastenkombination, z. B. "Ctrl+Alt+M". "none" schaltet sie ab.
# Fehler kommen in die Liste $problems.
function Set-Hotkey($hotkey, $problems) {
    $hotkeyWindow.Unregister()
    if ($hotkey -eq 'none') { return }

    $modifierValues = @{ Alt = 1; Ctrl = 2; Shift = 4; Win = 8 }
    $parts = @($hotkey.Split('+') | ForEach-Object { $_.Trim() })
    $modifiers = 0
    $valid = $parts.Count -gt 1
    foreach ($part in $parts | Select-Object -SkipLast 1) {
        if ($modifierValues.ContainsKey($part)) { $modifiers = $modifiers -bor $modifierValues[$part] } else { $valid = $false }
    }

    # Ziffern heissen im Keys-Enum D0 bis D9, "1" allein waere dort die linke Maustaste
    $keyName = $parts[-1] -replace '^(\d)$', 'D$1'
    $key = [int]([Enum]::GetNames([System.Windows.Forms.Keys]) | Where-Object { $_ -eq $keyName } | ForEach-Object { [System.Windows.Forms.Keys]$_ })
    # Werte ueber 254 sind keine Tasten, sondern Modifier wie Keys.Alt
    if (-not $valid -or $key -lt 1 -or $key -gt 254) {
        $problems.Add(($text.InvalidHotkey -f $hotkey))
        return
    }

    # 0x4000 (MOD_NOREPEAT): Gedrueckthalten loest nur einmal aus
    if (-not $hotkeyWindow.Register($modifiers -bor 0x4000, $key)) {
        $problems.Add(($text.HotkeyInUse -f $hotkey))
    }
}

# Fuegt den Eintrag fuer eine (bereits getrimmte) Konfigurationszeile hinzu, ungueltige Zeilen kommen in die Liste $problems.
# $parent ist das Menue oder Untermenue. Gibt nur bei "Name:" etwas zurueck: das neue Untermenue.
function Add-ConfiguredItem($parent, $line, $lineNumber, $problems) {
    if ($line -eq '---') {
        [void]$parent.Items.Add('-')
        return
    }

    # "&" verdoppeln, einzeln wuerde es den naechsten Buchstaben zur Zugriffstaste machen und verschwinden
    if ($line -match '^([^=]*[^=\s])\s*:$') {
        return $parent.Items.Add($Matches[1].Replace('&', '&&')).DropDown
    }

    $name, $path = $line.Split('=', 2)
    if (-not $path) {
        $problems.Add(($text.InvalidLine -f $lineNumber, $line))
        return
    }

    $item = $parent.Items.Add($name.Trim().Replace('&', '&&'))
    # Ziel am Eintrag ablegen: $path existiert beim spaeteren Klick nicht mehr
    $item.Tag = $path.Trim()
    $item.add_Click({
        param($source)
        Start-Target $source.Tag ([System.Windows.Forms.Control]::ModifierKeys -band [System.Windows.Forms.Keys]::Shift)
    })
}

# Baut das Menue komplett neu aus der Konfiguration auf, beim Start, bei "Neu laden" und nach Aenderungen.
function Update-Menu {
    New-ConfigFileIfMissing
    $script:configTime = [System.IO.File]::GetLastWriteTimeUtc($configFile)

    $menu = New-Object System.Windows.Forms.ContextMenuStrip

    $hotkey = $defaultHotkey
    # Gesammelt gemeldet, denn eine neue Benachrichtigung verdraengt die vorige
    $problems = New-Object System.Collections.Generic.List[string]
    $lineNumber = 0

    # Offene Ebenen, die innerste zuoberst. Das Menue selbst (-1) wird nie geschlossen.
    $levels = New-Object System.Collections.Stack
    $levels.Push(@{ Indent = -1; Menu = $menu })

    foreach ($rawLine in Get-Content -LiteralPath $configFile -Encoding UTF8) {
        $lineNumber++
        $line = $rawLine.Trim()
        # Vor der Einrueckung pruefen: Leerzeilen und Kommentare schliessen kein Untermenue
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        if ($line -match '^@hotkey\s*=(.*)$') { $hotkey = $Matches[1].Trim(); continue }

        $expanded = $rawLine.Replace("`t", '    ')
        $indent = $expanded.Length - $expanded.TrimStart().Length
        while ($indent -le $levels.Peek().Indent) { [void]$levels.Pop() }

        $submenu = Add-ConfiguredItem $levels.Peek().Menu $line $lineNumber $problems
        if ($null -ne $submenu) { $levels.Push(@{ Indent = $indent; Menu = $submenu }) }
    }

    [void]$menu.Items.Add('-')
    $menu.Items.Add($text.Configuration).add_Click({ Start-Process notepad.exe "`"$configFile`"" })
    $menu.Items.Add($text.Reload).add_Click({ Update-Menu })
    $autostartItem = $menu.Items.Add($text.Autostart)
    $autostartItem.Checked = Test-Path -LiteralPath $autostartLink
    $autostartItem.add_Click({
        param($source)
        Switch-Autostart
        $source.Checked = Test-Path -LiteralPath $autostartLink
    })
    $menu.Items.Add($text.Exit).add_Click({ [System.Windows.Forms.Application]::Exit() })

    $oldMenu = $notifyIcon.ContextMenuStrip
    $notifyIcon.ContextMenuStrip = $menu
    if ($oldMenu -and $oldMenu.IsHandleCreated) {
        # Erst nach dem laufenden Klick freigeben, "Neu laden" ist selbst ein Eintrag des alten Menues
        [void]$oldMenu.BeginInvoke([Action[object]]{ param($closedMenu) $closedMenu.Dispose() }, $oldMenu)
    } elseif ($oldMenu) {
        $oldMenu.Dispose()
    }
    Set-Hotkey $hotkey $problems
    if ($problems.Count -gt 0) { Show-ErrorMessage ($problems -join "`n") }
}

# Vor jedem Oeffnen des Menues aufrufen. Eine geloeschte Datei hat ein anderes Datum und wird neu angelegt.
function Update-MenuIfConfigChanged {
    if ([System.IO.File]::GetLastWriteTimeUtc($configFile) -ne $configTime) { Update-Menu }
}

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = New-Object System.Drawing.Icon((Join-Path $PSScriptRoot 'TrayMenu.ico'), [System.Windows.Forms.SystemInformation]::SmallIconSize)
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
