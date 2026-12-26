# Launch your scripts from the Windows tray. 
## One PowerShell file, no install, plain text config.

[German](README.de.md) | English

Windows tray icon with a menu for launching your own CMD files with a click.

![Demo: Alt+M opens the tray menu, a submenu entry starts a server, and the page loads in the browser](docs/demo.gif)

## Requirements

- Windows with PowerShell 5.1 (included in Windows)
- `TrayMenu.ps1` and `TrayMenu.ico` in the same folder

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

To launch TrayMenu when you sign in to Windows:

1. Press `Win+R`, enter `shell:startup`, and confirm.
2. In the folder that opens, right-click → New → Shortcut.
3. Enter this location, using your own path to the script:

   ```
   powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Path\to\TrayMenu.ps1"
   ```

4. Name the shortcut `TrayMenu`.

A console window may flash briefly at startup. To reduce this, set Run to "Minimized" in the shortcut's properties. To turn autostart off, delete the shortcut.

## Usage

Left-click or right-click the icon, or press `Alt+M`, to open the menu at the icon. The [shortcut can be changed](#keyboard-shortcut). These entries always appear below your own:

| Entry | Function |
|-------|----------|
| Configuration | Opens the configuration file in Notepad |
| Reload | Applies changes made to the configuration |
| Exit | Exits the program |

Can't see the icon? Windows 11 often hides new icons behind the `^` arrow next to the clock. To always show it: Settings → Personalization → Taskbar → Other system tray icons.

## Configuration

File: `%USERPROFILE%\tray-menu.txt` (UTF-8). If it is missing, it is created with sample entries at startup or when you choose Reload.

```
# Comment
@hotkey=Alt+M
Start build=C:\Scripts\build.cmd
---
Server:
    Start server=C:\Scripts\start server.cmd
    ---
    Database:
        Backup=C:\Scripts\backup.cmd
```

- `Name=Path`: menu entry. The name must not contain `=`.
- `Name:`: submenu. The more deeply indented lines below belong to it. Submenus can be nested to any depth.
- `---`: separator, also inside submenus
- `#` at the start of a line: comment
- `@hotkey=`: [keyboard shortcut](#keyboard-shortcut) that opens the menu

Indent with spaces or tabs; a tab counts as four spaces.

Use full paths without quotation marks, even if they contain spaces. Environment variables such as `%USERPROFILE%` are not expanded. Each file starts with its own folder as the working directory.

Invalid lines, missing files, and launch errors are reported as notifications. Problems in the configuration appear together in one notification, invalid lines with their line number; long notifications are cut off.

### Keyboard shortcut

`@hotkey=` takes one or more of `Ctrl`, `Alt`, `Shift`, and `Win` plus a key, for example `Ctrl+Alt+M` or `Win+F9`. Without this line, `Alt+M` applies; `@hotkey=none` turns the shortcut off. Choose Reload to apply changes.

The shortcut works system-wide, so other programs no longer receive it. If it is invalid or already in use, a notification appears and no shortcut is active.

## License

Copyright (c) 2026 S. Homburg. Licensed under the [MIT License](LICENSE).
