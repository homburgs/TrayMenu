# Launch your scripts from the Windows tray.
## One PowerShell file, no install, plain text config.

[![Latest release](https://img.shields.io/github/v/release/homburgs/TrayMenu)](https://github.com/homburgs/TrayMenu/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/homburgs/TrayMenu/total)](https://github.com/homburgs/TrayMenu/releases)
[![License: MIT](https://img.shields.io/github/license/homburgs/TrayMenu)](LICENSE)
[![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-5391FE)](#voraussetzungen)
[![Platform: Windows](https://img.shields.io/badge/platform-Windows-0078D4)](#voraussetzungen)

German | [English](README.md)

Tray-Icon für Windows, über dessen Menü sich eigene Programme, Skripte, Ordner und URLs per Klick öffnen lassen.

![Demo: Alt+M opens the tray menu, a submenu entry starts a server, and the page loads in the browser](docs/demo.gif)

## Voraussetzungen

- Windows mit PowerShell 5.1 (in Windows enthalten)
- `TrayMenu.ps1` und `TrayMenu.ico` im selben Ordner, beide sind im [Release-ZIP](https://github.com/homburgs/TrayMenu/releases/latest) enthalten

Im Repository ist der Code auf `TrayMenu.ps1` und den Ordner `src` aufgeteilt. Beim Start aus einem Klon müssen beide zusammenbleiben. Alternativ erzeugt `build.ps1` die Version aus einer Datei im Ordner `dist`.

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

„Mit Windows starten“ im Menü startet TrayMenu künftig bei der Windows-Anmeldung. Ein Häkchen zeigt, dass der Autostart aktiv ist, ein erneuter Klick schaltet ihn ab.

Der Eintrag legt die Verknüpfung `TrayMenu` im Autostart-Ordner an (`Win+R`, `shell:startup`) oder löscht sie. Ein beim Start angegebenes `-Language` wird übernommen. Nach dem Verschieben des Skripts den Autostart einmal aus- und wieder einschalten.

Beim Start kann kurz ein Konsolenfenster aufblitzen.

## Bedienung

Links- oder Rechtsklick auf das Icon oder `Alt+M` öffnet das Menü am Icon. Die [Tastenkombination ist änderbar](#tastenkombination). Unter den eigenen Einträgen stehen immer:

| Eintrag | Funktion |
|---------|----------|
| Konfiguration | Öffnet die Konfigurationsdatei in Notepad |
| Neu laden | Übernimmt Änderungen an der Konfiguration sofort |
| Mit Windows starten | Schaltet den [Autostart](#autostart) ein oder aus |
| Beenden | Beendet das Programm |

`Umschalt`+Klick auf einen Eintrag startet die Datei als Administrator. Das gilt für Programme, CMD-Dateien und PowerShell-Skripte, Ordner und URLs öffnen sich normal.

Kein Icon zu sehen? Windows 11 blendet neue Icons oft aus, sie liegen dann hinter dem Pfeil `^` neben der Uhr. Dauerhaft einblenden: Einstellungen → Personalisierung → Taskleiste → Weitere Taskleistensymbole.

## Konfiguration

Datei: `%USERPROFILE%\tray-menu.txt` (UTF-8). Fehlt sie, wird sie beim Start oder bei „Neu laden“ mit Beispieleinträgen angelegt. Änderungen gelten ab dem nächsten Öffnen des Menüs.

```
# Kommentar
@hotkey=Alt+M
Build starten=C:\Scripts\build.cmd
---
Server:
    Server starten=C:\Scripts\start server.cmd
    ---
    Datenbank:
        Backup="%USERPROFILE%\Scripts\backup.cmd" --full
Logs=C:\Logs
Wiki=https://example.com/wiki
```

- `Name=Ziel`: Menüeintrag, der eine Datei, einen Ordner oder eine URL öffnet. Der Name darf kein `=` enthalten.
- `Name:`: Untermenü. Die tiefer eingerückten Zeilen darunter gehören dazu. Untermenüs lassen sich beliebig tief verschachteln.
- `---`: Trennlinie, auch in Untermenüs
- `#` am Zeilenanfang: Kommentar
- `@hotkey=`: [Tastenkombination](#tastenkombination) zum Öffnen des Menüs

Zum Einrücken Leerzeichen oder Tabs verwenden, ein Tab zählt als vier Leerzeichen.

Pfade vollständig angeben, Leerzeichen brauchen keine Anführungszeichen. Bei Programmen im `PATH` genügt der Name: `Editor=notepad.exe`. PowerShell-Skripte (`.ps1`) werden ausgeführt, nicht im Editor geöffnet. Für Argumente den Pfad in Anführungszeichen setzen und die Argumente dahinter: `Name="C:\Scripts\build.cmd" --clean`. Umgebungsvariablen wie `%USERPROFILE%` werden aufgelöst. Jede Datei startet mit ihrem eigenen Ordner als Arbeitsverzeichnis.

Ungültige Zeilen, fehlende Dateien und Startfehler meldet das Programm als Benachrichtigung. Probleme in der Konfiguration erscheinen gesammelt in einer Benachrichtigung, ungültige Zeilen mit Zeilennummer. Lange Benachrichtigungen werden gekürzt.

### Tastenkombination

`@hotkey=` erwartet mindestens eine der Tasten `Ctrl`, `Alt`, `Shift`, `Win` und dazu eine weitere Taste, zum Beispiel `Ctrl+Alt+M` oder `Win+F9`. Ohne diese Zeile gilt `Alt+M`, `@hotkey=none` schaltet die Tastenkombination ab. Eine geänderte Tastenkombination gilt ab dem nächsten Öffnen des Menüs oder nach „Neu laden“.

Die Tastenkombination gilt systemweit, andere Programme empfangen sie dann nicht mehr. Ist sie ungültig oder schon belegt, erscheint eine Benachrichtigung und keine Tastenkombination ist aktiv.

## License

Copyright (c) 2026 S. Homburg. Licensed under the [MIT License](LICENSE).
