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

- **Config lives outside the repo**: `%USERPROFILE%\tray-menu.txt` (UTF-8), created with sample entries on first start if missing. One entry per line: `Name=Path`, `---` for a separator, `#` for a comment. Lines are split at the first `=` only, so paths may contain `=` but names may not.
- **Reload**: `Update-Menu` builds a completely new `ContextMenuStrip` from the config and assigns it to `$notifyIcon`. It runs at startup and on "Neu laden"; the config file is not watched. The fixed entries (edit config, reload, exit) are appended after the configured ones.
- **Click handlers**: the target path is stored in the menu item's `Tag` and read from the event sender, instead of being captured from a loop variable.
- **Left click**: `NotifyIcon` only opens its menu on right click, so a `MouseUp` handler calls the private WinForms method `ShowContextMenu` via reflection. `ContextMenuStrip.Show()` would not close when clicking elsewhere.
- **Icon**: `TrayMenu.ico` is loaded from the script's folder and must be shipped with it. Sizes below 256 px are stored as BMP, because .NET Framework failed to draw some PNG entries.
- **Languages**: `$text` holds the texts for the active language (de, en, fr, it, es), picked at startup from `-Language`, else the Windows display language, else English. An existing config file is never translated; only the generated samples depend on the language.
- **Script-scope state**: functions use `$configFile`, `$text` and `$notifyIcon` from script scope. `$notifyIcon` must exist before `Update-Menu` is called, because config errors are reported through its balloon tips (`Show-ErrorMessage`).

## Conventions

- UI texts live in `$translations` and are written with real accents. A new text needs a key in all five languages. Comments are German, with umlauts transliterated (`ungueltige`).
- `TrayMenu.ps1` must stay UTF-8 **with BOM**; without it, Windows PowerShell 5.1 misreads the accents.
