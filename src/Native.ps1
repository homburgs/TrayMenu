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
