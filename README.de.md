# Launch your scripts from the Windows tray.
## One PowerShell file, no install, plain text config.

German | [English](README.md)

Tray-Icon für Windows, über dessen Menü sich eigene CMD-Dateien per Klick starten lassen.

![Demo: Alt+M opens the tray menu, a submenu entry starts a server, and the page loads in the browser](docs/demo.gif)

## Voraussetzungen

- Windows mit PowerShell 5.1 (in Windows enthalten)
- `TrayMenu.ps1` und `TrayMenu.ico` im selben Ordner

## Start

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1
```

Das Konsolenfenster bleibt belegt, bis das Programm beendet wird. Mit `-WindowStyle Hidden` vor `-File` läuft es ohne sichtbares Fenster.

TrayMenu läuft nur einmal pro Windows-Sitzung, ein weiterer Start bewirkt nichts.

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

Links- oder Rechtsklick auf das Icon oder `Alt+M` öffnet das Menü am Icon. Die [Tastenkombination ist änderbar](#tastenkombination). Unter den eigenen Einträgen stehen immer:

| Eintrag | Funktion |
|---------|----------|
| Konfiguration | Öffnet die Konfigurationsdatei in Notepad |
| Neu laden | Übernimmt Änderungen an der Konfiguration |
| Beenden | Beendet das Programm |

Kein Icon zu sehen? Windows 11 blendet neue Icons oft aus, sie liegen dann hinter dem Pfeil `^` neben der Uhr. Dauerhaft einblenden: Einstellungen → Personalisierung → Taskleiste → Weitere Taskleistensymbole.

## Konfiguration

Datei: `%USERPROFILE%\tray-menu.txt` (UTF-8). Fehlt sie, wird sie beim Start oder bei „Neu laden“ mit Beispieleinträgen angelegt.

```
# Kommentar
@hotkey=Alt+M
Build starten=C:\Scripts\build.cmd
---
Server:
    Server starten=C:\Scripts\start server.cmd
    ---
    Datenbank:
        Backup=C:\Scripts\backup.cmd
```

- `Name=Pfad`: Menüeintrag. Der Name darf kein `=` enthalten.
- `Name:`: Untermenü. Die tiefer eingerückten Zeilen darunter gehören dazu. Untermenüs lassen sich beliebig tief verschachteln.
- `---`: Trennlinie, auch in Untermenüs
- `#` am Zeilenanfang: Kommentar
- `@hotkey=`: [Tastenkombination](#tastenkombination) zum Öffnen des Menüs

Zum Einrücken Leerzeichen oder Tabs verwenden, ein Tab zählt als vier Leerzeichen.

Pfade vollständig und ohne Anführungszeichen angeben, auch wenn sie Leerzeichen enthalten. Umgebungsvariablen wie `%USERPROFILE%` werden nicht aufgelöst. Jede Datei startet mit ihrem eigenen Ordner als Arbeitsverzeichnis.

Ungültige Zeilen, fehlende Dateien und Startfehler meldet das Programm als Benachrichtigung. Probleme in der Konfiguration erscheinen gesammelt in einer Benachrichtigung, ungültige Zeilen mit Zeilennummer. Lange Benachrichtigungen werden gekürzt.

### Tastenkombination

`@hotkey=` erwartet mindestens eine der Tasten `Ctrl`, `Alt`, `Shift`, `Win` und dazu eine weitere Taste, zum Beispiel `Ctrl+Alt+M` oder `Win+F9`. Ohne diese Zeile gilt `Alt+M`, `@hotkey=none` schaltet die Tastenkombination ab. Änderungen gelten nach „Neu laden“.

Die Tastenkombination gilt systemweit, andere Programme empfangen sie dann nicht mehr. Ist sie ungültig oder schon belegt, erscheint eine Benachrichtigung und keine Tastenkombination ist aktiv.

## License

Copyright (c) 2026 S. Homburg. Licensed under the [MIT License](LICENSE).
