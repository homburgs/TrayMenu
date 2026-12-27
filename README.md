# Launch your scripts from the Windows tray. 
## One PowerShell file, no install, plain text config.

[![Latest release](https://img.shields.io/github/v/release/homburgs/TrayMenu)](https://github.com/homburgs/TrayMenu/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/homburgs/TrayMenu/total)](https://github.com/homburgs/TrayMenu/releases)
[![License: MIT](https://img.shields.io/github/license/homburgs/TrayMenu)](LICENSE)
[![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-5391FE)](#requirements)
[![Platform: Windows](https://img.shields.io/badge/platform-Windows-0078D4)](#requirements)

[German](README.de.md) | English

Windows tray icon with a menu for launching your own programs, scripts, folders, and URLs with a click.

![Demo: Alt+M opens the tray menu, a submenu entry starts a server, and the page loads in the browser](docs/demo.gif)

## Requirements

- Windows with PowerShell 5.1 (included in Windows)
- `TrayMenu.ps1` and `TrayMenu.ico` in the same folder, both included in the [release ZIP](https://github.com/homburgs/TrayMenu/releases/latest)

In the repository, the code is split across `TrayMenu.ps1` and the `src` folder. To run it from a clone, keep both together, or run `build.ps1` to create the single-file version in `dist`.

## Start

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1
```

The console window stays occupied until the program exits. Add `-WindowStyle Hidden` before `-File` to run it without a visible window.

TrayMenu runs only once per Windows session; starting it again has no effect.

The user interface follows the Windows display language: German, English, French, Italian, or Spanish; English for any other language. To choose one yourself, append `-Language` with `de`, `en`, `fr`, `it`, or `es`:

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1 -Language fr
```

## Autostart

Choose "Start with Windows" in the menu to launch TrayMenu when you sign in to Windows. A check mark shows that autostart is on; choose the entry again to turn it off.

The entry creates or deletes the shortcut `TrayMenu` in the startup folder (`Win+R`, `shell:startup`). A `-Language` passed at launch is kept. If you move the script, turn autostart off and on again.

A console window may flash briefly at startup.

## Usage

Left-click or right-click the icon, or press `Alt+M`, to open the menu at the icon. The [shortcut can be changed](#keyboard-shortcut). These entries always appear below your own:

| Entry | Function |
|-------|----------|
| Configuration | Opens the configuration file in Notepad |
| Reload | Applies changes made to the configuration immediately |
| Start with Windows | Turns [autostart](#autostart) on or off |
| Exit | Exits the program |

Hold `Shift` while clicking an entry to run its file as administrator. This works for programs, CMD files, and PowerShell scripts; folders and URLs open normally.

Can't see the icon? Windows 11 often hides new icons behind the `^` arrow next to the clock. To always show it: Settings → Personalization → Taskbar → Other system tray icons.

## Configuration

File: `%USERPROFILE%\tray-menu.txt` (UTF-8). If it is missing, it is created with sample entries at startup or when you choose Reload. Changes are applied the next time you open the menu.

```
# Comment
@hotkey=Alt+M
Start build=C:\Scripts\build.cmd
---
Server:
    Start server=C:\Scripts\start server.cmd
    ---
    Database:
        Backup="%USERPROFILE%\Scripts\backup.cmd" --full
Logs=C:\Logs
Wiki=https://example.com/wiki
```

- `Name=Target`: menu entry that opens a file, folder, or URL. The name must not contain `=`.
- `Name:`: submenu. The more deeply indented lines below belong to it. Submenus can be nested to any depth.
- `---`: separator, also inside submenus
- `#` at the start of a line: comment
- `@hotkey=`: [keyboard shortcut](#keyboard-shortcut) that opens the menu

Indent with spaces or tabs; a tab counts as four spaces.

Use full paths; spaces need no quotation marks. For programs in the `PATH`, the name is enough: `Editor=notepad.exe`. PowerShell scripts (`.ps1`) are run, not opened in an editor. To pass arguments, put the path in quotation marks and the arguments after it: `Name="C:\Scripts\build.cmd" --clean`. Environment variables such as `%USERPROFILE%` are expanded. Each file starts with its own folder as the working directory.

Invalid lines, missing files, and launch errors are reported as notifications. Problems in the configuration appear together in one notification, invalid lines with their line number; long notifications are cut off.

### Keyboard shortcut

`@hotkey=` takes one or more of `Ctrl`, `Alt`, `Shift`, and `Win` plus a key, for example `Ctrl+Alt+M` or `Win+F9`. Without this line, `Alt+M` applies; `@hotkey=none` turns the shortcut off. A changed shortcut takes effect the next time you open the menu or choose Reload.

The shortcut works system-wide, so other programs no longer receive it. If it is invalid or already in use, a notification appears and no shortcut is active.

## License

Copyright (c) 2026 S. Homburg. Licensed under the [MIT License](LICENSE).
