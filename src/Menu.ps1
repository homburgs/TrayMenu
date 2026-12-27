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
