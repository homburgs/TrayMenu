# Launch your scripts from the Windows tray.
## One PowerShell file, no install, plain text config.

German | [English](README.md)

Tray-Icon für Windows, über dessen Menü sich eigene CMD-Dateien per Klick starten lassen.

## Voraussetzungen

- Windows mit PowerShell 5.1 (in Windows enthalten)
- `TrayMenu.ps1` und `TrayMenu.ico` im selben Ordner

## Start

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1
```

Das Konsolenfenster bleibt belegt, bis das Programm beendet wird. Mit `-WindowStyle Hidden` vor `-File` läuft es ohne sichtbares Fenster.

Die Oberfläche folgt der Windows-Anzeigesprache: Deutsch, Englisch, Französisch, Italienisch oder Spanisch, bei jeder anderen Sprache Englisch. Zum Festlegen `-Language` mit `de`, `en`, `fr`, `it` oder `es` anhängen:

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1 -Language fr
```

## Autostart

So startet TrayMenu bei der Windows-Anmeldung automatisch:

1. `Win+R` drücken, `shell:startup` eingeben und bestätigen.
2. Im geöffneten Ordner: Rechtsklick → Neu → Verknüpfung.
3. Als Speicherort eintragen, mit dem eigenen Pfad zum Skript:

   ```
   powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Pfad\zu\TrayMenu.ps1"
   ```

4. Die Verknüpfung `TrayMenu` nennen.

Beim Start kann kurz ein Konsolenfenster aufblitzen. Um das zu verringern, in den Eigenschaften der Verknüpfung unter Ausführen „Minimiert“ wählen. Zum Abschalten des Autostarts die Verknüpfung löschen.

## Bedienung

Links- oder Rechtsklick auf das Icon öffnet das Menü. Unter den eigenen Einträgen stehen immer:

| Eintrag | Funktion |
|---------|----------|
| Konfiguration | Öffnet die Konfigurationsdatei in Notepad |
| Neu laden | Übernimmt Änderungen an der Konfiguration |
| Beenden | Beendet das Programm |

Kein Icon zu sehen? Windows 11 blendet neue Icons oft aus, sie liegen dann hinter dem Pfeil `^` neben der Uhr. Dauerhaft einblenden: Einstellungen → Personalisierung → Taskleiste → Weitere Taskleistensymbole.

## Konfiguration

Datei: `%USERPROFILE%\tray-menu.txt` (UTF-8). Fehlt sie, wird sie beim Start mit Beispieleinträgen angelegt.

```
# Kommentar
Build starten=C:\Scripts\build.cmd
---
Server starten=C:\Scripts\start server.cmd
```

- `Name=Pfad`: Menüeintrag. Der Name darf kein `=` enthalten.
- `---`: Trennlinie
- `#` am Zeilenanfang: Kommentar

Pfade vollständig und ohne Anführungszeichen angeben, auch wenn sie Leerzeichen enthalten. Umgebungsvariablen wie `%USERPROFILE%` werden nicht aufgelöst. Jede Datei startet mit ihrem eigenen Ordner als Arbeitsverzeichnis.

Ungültige Zeilen, fehlende Dateien und Startfehler meldet das Programm als Benachrichtigung.

## License

Copyright (c) 2026 S. Homburg. Licensed under the [MIT License](LICENSE).
