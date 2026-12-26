# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Windows tray icon whose context menu launches user-configured CMD files. The whole app is one PowerShell/WinForms script, `TrayMenu.ps1`. There is no build, lint, or test setup.

## Run

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File TrayMenu.ps1
```

This blocks in the WinForms message loop until "Beenden" is chosen in the tray menu, so start it in the background. Dot-sourcing the script to test individual functions also starts the app and blocks.

## Architecture

- **Config lives outside the repo**: `%USERPROFILE%\tray-menu.txt` (UTF-8), created with sample entries by `Update-Menu` (startup and reload) if missing. One entry per line: `Name=Path`, `Name:` for a submenu, `---` for a separator, `#` for a comment, `@hotkey=Alt+M` for the shortcut. Lines are split at the first `=` only, so paths may contain `=` but names may not.
- **Submenus**: more deeply indented lines belong to the `Name:` line above them (tab = 4 spaces). `Update-Menu` keeps the open levels on a stack; blank lines and comments are skipped before the indentation is evaluated, so they never close a submenu.
- **Reload**: `Update-Menu` builds a completely new `ContextMenuStrip` from the config and assigns it to `$notifyIcon`. It runs at startup and on "Neu laden"; the config file is not watched. The fixed entries (edit config, reload, exit) are appended after the configured ones.
- **Config errors**: `Add-ConfiguredItem` and `Set-Hotkey` add their errors to the `$problems` list; `Update-Menu` shows them in a single balloon tip, because a new one replaces the previous one.
- **Single instance**: a mutex (`Local\TrayMenu`) makes a second start in the same Windows session exit silently. Exit a running instance before testing changes.
- **Click handlers**: the target path is stored in the menu item's `Tag` and read from the event sender, instead of being captured from a loop variable.
- **Left click**: `NotifyIcon` only opens its menu on right click, so a `MouseUp` handler calls the private WinForms method `ShowContextMenu` via reflection. `ContextMenuStrip.Show()` would not close when clicking elsewhere.
- **Hotkey**: `HotkeyWindow` (C# via `Add-Type`) is a hidden window that receives `WM_HOTKEY` from `RegisterHotKey` and opens the menu at the tray icon via `TrayIconMenu.Show`. That repeats what `ShowContextMenu` does (private WinForms members via reflection), but with the position from `Shell_NotifyIconGetRect` instead of the mouse pointer; `ShowContextMenu` is the fallback. `Update-Menu` calls `Set-Hotkey` on every reload; without an `@hotkey` line `$defaultHotkey` applies.
- **Icon**: `TrayMenu.ico` is loaded from the script's folder and must be shipped with it. Sizes below 256 px are stored as BMP, because .NET Framework failed to draw some PNG entries.
- **Languages**: `$text` holds the texts for the active language (de, en, fr, it, es), picked at startup from `-Language`, else the Windows display language, else English. An existing config file is never translated; only the generated samples depend on the language.
- **Script-scope state**: functions use `$configFile`, `$defaultHotkey`, `$text`, `$notifyIcon` and `$hotkeyWindow` from script scope. `$notifyIcon` and `$hotkeyWindow` must exist before `Update-Menu` is called, because it registers the hotkey and reports config errors through the icon's balloon tips (`Show-ErrorMessage`).

## Conventions

- UI texts live in `$translations` and are written with real accents. A new text needs a key in all five languages. Comments are German, with umlauts transliterated (`ungueltige`).
- `TrayMenu.ps1` must stay UTF-8 **with BOM**; without it, Windows PowerShell 5.1 misreads the accents.
