# SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
import os
import sys
from PySide6.QtCore import QAbstractNativeEventFilter, QSocketNotifier


def parse(text):
    parts = text.split("+")
    mods, key = parts[:-1], parts[-1]
    if not mods or any(m not in ("Alt", "Ctrl", "Shift") for m in mods):
        raise ValueError("Usa Ctrl, Alt o Mayús con una letra, número o punto.")
    if len(key) != 1 or key not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.":
        raise ValueError("Elige una letra, un número o punto.")
    return mods, key


class Hotkey(QAbstractNativeEventFilter):
    def __init__(self, app, callback):
        super().__init__()
        self.app = app
        self.callback = callback
        self.active = None
        self.display = None
        self.ident = 1200
        if sys.platform == "win32":
            app.installNativeEventFilter(self)

    def nativeEventFilter(self, kind, message):
        if sys.platform == "win32" and bytes(kind).startswith(b"windows"):
            import ctypes
            from ctypes.wintypes import MSG
            msg = MSG.from_address(int(message))
            if msg.message == 0x312 and msg.wParam == self.ident:
                self.callback()
                return True, 0
        return False, 0

    def bind(self, text):
        mods, key = parse(text)
        if self.active == text:
            return
        busy = "Atajo ocupado. Prueba otra combinación."
        if sys.platform == "win32":
            import ctypes
            api = ctypes.windll.user32
            flags = sum({"Alt": 1, "Ctrl": 2, "Shift": 4}[m] for m in mods)
            code = 0xBE if key == "." else ord(key)
            new = 2401 - self.ident
            if not api.RegisterHotKey(None, new, flags | 0x4000, code):
                raise ValueError(busy)
            if self.active:
                api.UnregisterHotKey(None, self.ident)
            self.ident = new
        elif sys.platform == "linux" and not os.getenv("WAYLAND_DISPLAY") and os.getenv("DISPLAY"):
            from Xlib import X, display
            if self.display is None:
                self.display = display.Display()
                self.root = self.display.screen().root
                self.reader = QSocketNotifier(self.display.fileno(), QSocketNotifier.Read)
                self.reader.activated.connect(self.drain)
            code = self.display.keysym_to_keycode(ord(key.lower()))
            if not code:
                raise ValueError("Tecla no disponible en este teclado.")
            flags = sum({"Alt": X.Mod1Mask, "Ctrl": X.ControlMask, "Shift": X.ShiftMask}[m] for m in mods)
            grabs = [(code, flags | lock) for lock in (0, X.LockMask, X.Mod2Mask, X.LockMask | X.Mod2Mask)]
            failed = []
            def on_error(error, request):
                failed.append(error)
                return True
            for k, m in grabs:
                self.root.grab_key(k, m, False, X.GrabModeAsync, X.GrabModeAsync, onerror=on_error)
            self.display.sync()
            if failed:
                self.release(grabs)
                raise ValueError(busy)
            if self.active:
                self.release(self.grabs)
            self.grabs = grabs
        else:
            raise ValueError("Configura el atajo en tu escritorio con el argumento --capture.")
        self.active = text

    def release(self, grabs):
        for key, mask in grabs:
            self.root.ungrab_key(key, mask)
        self.display.sync()

    def drain(self, *args):
        from Xlib import X
        while self.display.pending_events():
            if self.display.next_event().type == X.KeyPress:
                self.callback()

    def close(self):
        if self.display is not None:
            self.reader.setEnabled(False)
            self.display.close()
        if sys.platform == "win32" and self.active:
            import ctypes
            ctypes.windll.user32.UnregisterHotKey(None, self.ident)
