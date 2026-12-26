# SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

os.environ.setdefault("QT_QPA_PLATFORM","offscreen")
from PySide6.QtCore import QRect, QSettings, Qt
from PySide6.QtTest import QTest
from zettel import QApplication, Zettel, QMessageBox, picture, position, save, ROOT
from shortcuts import parse


class Tests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QApplication.instance() or QApplication([])
        cls.tmp = tempfile.TemporaryDirectory()
        cls.path = Path(cls.tmp.name)
        cls.cfg = QSettings(str(cls.path/"prefs.ini"),QSettings.IniFormat)
        cls.cfg.setValue("folder",str(cls.path))
        cls.ui = Zettel(cls.app,cls.cfg)

    @classmethod
    def tearDownClass(cls):
        cls.ui.hotkey.close()
        cls.cfg.sync()
        cls.tmp.cleanup()

    def test_files(self):
        note = "# Mañana\n碧 ⚡"
        a = save(str(self.path),note)
        b = save(str(self.path),note)
        self.assertNotEqual(a,b)
        self.assertEqual(a.read_text(encoding="utf-8"),note+"\n")
        with self.assertRaises(ValueError):
            save(str(self.path),"  ")

    def test_screen(self):
        screen = QRect(-1200,30,1200,800)
        for i in range(5):
            x,y = position(screen,654,218,i)
            self.assertTrue(screen.contains(QRect(x,y,654,218)))
        self.assertEqual(parse("Ctrl+Shift+.")[1],".")
        with self.assertRaises(ValueError):
            parse("A")

    def test_capture(self):
        self.ui.settings()
        self.app.processEvents()
        if os.getenv("ZETTEL_PREVIEW"):
            self.ui.dialog.grab().save(os.environ["ZETTEL_PREVIEW"]+"-settings.png")
        self.ui.capture()
        n = self.ui.note
        self.app.processEvents()
        n.edit.setPlainText("Una idea para mañana")
        if os.getenv("ZETTEL_PREVIEW"):
            n.grab().save(os.environ["ZETTEL_PREVIEW"]+"-note.png")
        initial = n.height()
        n.edit.setPlainText("línea\n"*15)
        self.assertGreater(n.height(),initial)
        QTest.keyClick(n.edit,Qt.Key_Escape)
        self.assertFalse(n.isVisible())
        self.ui.capture()
        self.assertIn("línea",n.edit.toPlainText())
        with patch("zettel.save",side_effect=OSError("fail")), patch.object(QMessageBox,"warning"):
            n.submit()
        self.assertIn("línea",n.edit.toPlainText())
        self.app.processEvents()
        QTest.keyClick(n.edit,Qt.Key_Return,Qt.ControlModifier)
        self.assertTrue(n.saved)
        self.assertFalse(n.edit.toPlainText())
        QTest.qWait(810)
        self.assertFalse(n.isVisible())

    def test_portrait(self):
        data = picture(ROOT/"desktop"/"Helmet.png")
        for key in ("portrait","blink"):
            self.cfg.setValue(key,data)
        self.ui.capture()
        self.assertTrue(self.ui.note.timer.isActive())
        self.ui.note.hide()
        self.assertFalse(self.ui.note.timer.isActive())
        self.ui.dialog.remove()
        self.assertFalse(self.cfg.contains("blink"))

    @unittest.skipUnless(os.getenv("ZETTEL_NATIVE"),"requires native desktop")
    def test_native(self):
        self.ui.hotkey.bind("Ctrl+Shift+9")
        self.ui.hotkey.bind("Ctrl+Alt+8")


if __name__ == "__main__":
    unittest.main()
