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
        $link.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$appScript`""
        if ($Language) { $link.Arguments += " -Language $Language" }
        $link.WorkingDirectory = $appFolder
        $link.IconLocation = Join-Path $appFolder 'TrayMenu.ico'
        $link.WindowStyle = 7 # minimiert, damit kein Konsolenfenster aufblitzt
        $link.Save()
    } catch {
        Show-ErrorMessage ($text.AutostartFailed -f $_.Exception.Message)
    }
}
