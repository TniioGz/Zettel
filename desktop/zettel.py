# SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
import os
import random
import sys
from datetime import datetime
from pathlib import Path
from uuid import uuid4

from PySide6.QtCore import (QBuffer, QIODevice, QPointF, QRectF, QSettings,
                            Qt, QTimer, QLockFile, QStandardPaths)
from PySide6.QtGui import (QColor, QCursor, QFont, QFontDatabase, QIcon, QImageReader,
                           QKeySequence, QPainter, QPainterPath, QPixmap, QPolygonF)
from PySide6.QtNetwork import QLocalServer, QLocalSocket
from PySide6.QtWidgets import (QApplication, QComboBox, QFileDialog, QHBoxLayout,
                               QKeySequenceEdit, QLabel, QMenu, QMessageBox, QPlainTextEdit,
                               QPushButton, QSpinBox, QSystemTrayIcon, QVBoxLayout, QWidget)
from shortcuts import Hotkey

ROOT = Path(getattr(sys, "_MEIPASS", Path(__file__).resolve().parent.parent))
POSITIONS = ["Abajo a la derecha", "Abajo a la izquierda", "Arriba a la derecha",
             "Arriba a la izquierda", "Centro"]
DEFAULT = "Ctrl+Shift+."


def save(folder, text):
    if not text.strip() or not folder:
        raise ValueError("Indica la carpeta y escribe una idea.")
    name = datetime.now().strftime("Idea %Y-%m-%d %H.%M.%S ") + uuid4().hex[:8] + ".md"
    path = Path(folder) / name
    with path.open("x", encoding="utf-8", newline="") as file:
        file.write(text + "\n")
    return path


def position(rect, width, height, index):
    if index == 4:
        return rect.x() + (rect.width()-width)//2, rect.y() + (rect.height()-height)//2
    x = 18 if index % 2 else rect.width()-width-18
    y = 18 if index >= 2 else rect.height()-height-18
    return rect.x()+x, rect.y()+y


def picture(path):
    reader = QImageReader(str(path))
    reader.setAutoTransform(True)
    size = reader.size()
    if size.isValid():
        reader.setScaledSize(size.scaled(480, 480, Qt.KeepAspectRatio))
    img = reader.read()
    if img.isNull():
        raise ValueError("No se pudo leer la imagen.")
    buf = QBuffer()
    buf.open(QIODevice.WriteOnly)
    if not img.save(buf, "PNG"):
        raise ValueError("No se pudo guardar la imagen.")
    return buf.data()


def poly(p, color, *points):
    shape = QPolygonF([QPointF(x, y) for x, y in zip(points[::2], points[1::2])])
    p.setPen(Qt.NoPen)
    p.setBrush(QColor(color))
    p.drawPolygon(shape)
    return shape


class IdeaText(QPlainTextEdit):
    def keyPressEvent(self, event):
        if event.key() in (Qt.Key_Return, Qt.Key_Enter) and event.modifiers() & Qt.ControlModifier:
            self.parentWidget().submit()
        elif event.key() == Qt.Key_Escape:
            self.parentWidget().hide()
        else:
            super().keyPressEvent(event)


class Capture(QWidget):
    def __init__(self, owner):
        super().__init__(None, Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.owner = owner
        self.setWindowTitle("Zettel")
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.edit = IdeaText(self)
        self.edit.setPlaceholderText("Escribe tu idea aquí…")
        self.edit.setTabChangesFocus(True)
        self.edit.setStyleSheet("background:black;color:white;border:0;selection-background-color:#784a9b")
        self.edit.textChanged.connect(self.layout_note)
        self.send = QPushButton("ENVIAR  Ctrl ↵", self)
        self.send.clicked.connect(self.submit)
        self.send.setStyleSheet("QPushButton{background:white;color:black;border:3px solid black;font-weight:900;font-style:italic} QPushButton:hover{background:#ffdc45}")
        self.avatar = QPushButton(self)
        self.avatar.setAccessibleName("Configurar personaje")
        self.avatar.setCursor(Qt.PointingHandCursor)
        self.avatar.setStyleSheet("background:transparent;border:0")
        self.avatar.clicked.connect(owner.settings)
        self.timer = QTimer(self)
        self.timer.setSingleShot(True)
        self.timer.timeout.connect(self.blink)
        self.finish = QTimer(self)
        self.finish.setSingleShot(True)
        self.finish.timeout.connect(self.hide)
        self.saved = self.closed = False
        self.area = None
        self.h = 0
        self.scale = 1
        self.images = [QPixmap(), QPixmap()]

    def show_note(self):
        self.finish.stop()
        self.timer.stop()
        self.saved = self.closed = False
        self.edit.setReadOnly(False)
        self.edit.setPlaceholderText("Escribe tu idea aquí…")
        self.send.setText("ENVIAR  Ctrl ↵")
        self.send.setEnabled(True)
        self.images = [QPixmap(), QPixmap()]
        for img, key in zip(self.images, ("portrait", "blink")):
            data = self.owner.cfg.value(key)
            if data:
                img.loadFromData(data)
        screen = QApplication.screenAt(QCursor.pos()) or QApplication.primaryScreen()
        self.area = screen.availableGeometry()
        self.scale = min(self.owner.cfg.value("size", 100, int)/100,
                         (self.area.width()-36)/654, (self.area.height()-36)/374)
        self.edit.setStyleSheet("background:black;color:white;border:0;font:bold %dpx Georgia,serif" % round(19*self.scale))
        self.send.setFont(QFont("Arial", max(8, round(10*self.scale))))
        self.layout_note()
        self.show()
        self.raise_()
        self.activateWindow()
        self.edit.setFocus()
        if not self.images[1].isNull():
            self.timer.start(random.randint(2800, 6300))

    def blink(self):
        self.closed = not self.closed
        self.update(self.avatar.geometry())
        if not self.saved:
            self.timer.start(145 if self.closed else random.randint(2800, 6300))

    def layout_note(self):
        if self.area is None or self.saved:
            return
        s = self.scale
        def box(w, *values):
            w.setGeometry(*(round(v*s) for v in values))
        if self.edit.width() != round(344*s):
            self.edit.resize(round(344*s), round(60*s))
        lines = self.edit.document().documentLayout().documentSize().height()
        h = self.h = min(156, max(0, int(lines-2)*27))
        self.resize(round(654*s), round((218+h)*s))
        self.move(*position(self.area, self.width(), self.height(), self.owner.cfg.value("position", 0, int)))
        box(self.edit, 47, 76, 344, 63+h)
        box(self.avatar, 469, 29+h/2, 180, 156)
        box(self.send, 277, 163+h, 132, 33)
        self.update()

    def paintEvent(self, event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing)
        p.setRenderHint(QPainter.SmoothPixmapTransform)
        p.scale(self.scale, self.scale)
        h = self.h
        p.save()
        p.translate(469, 29+h/2)
        poly(p,"black",0,0,179,19,166,155,9,140)
        poly(p,"white",7,8,171,23,161,146,16,134)
        border = poly(p,"black",13,14,164,28,155,140,21,129)
        clip = QPainterPath()
        clip.addPolygon(border)
        p.setClipPath(clip)
        image = self.images[int(self.closed and not self.images[1].isNull())]
        if image.isNull():
            p.setPen(Qt.white)
            p.drawEllipse(QPointF(90,78),19,19)
            p.drawLine(80,78,100,78)
            p.drawLine(90,68,90,88)
        else:
            size = image.size().scaled(154,130,Qt.KeepAspectRatioByExpanding)
            p.drawPixmap(QRectF(88-size.width()/2,77-size.height()/2,size.width(),size.height()), image, QRectF(image.rect()))
        p.restore()
        poly(p,"black",3,37,454,28,433,93+h/2,477,62+h/2,474,78+h/2,521,61+h/2,444,130+h/2,448,113+h/2,418,135+h/2,406,175+h,26,194+h)
        poly(p,"white",10,41,447,33,425,102+h/2,472,70+h/2,469,86+h/2,510,68+h/2,451,120+h/2,455,103+h/2,413,132+h/2,401,169+h,31,186+h)
        poly(p,"black",20,48,435,39,413,116+h/2,466,80+h/2,462,95+h/2,494,79+h/2,458,110+h/2,461,95+h/2,407,128+h/2,395,163+h,37,177+h)
        p.setPen(Qt.white)
        font = QFont("Arial", 28, QFont.Black)
        font.setPixelSize(36)
        p.setFont(font)
        p.drawText(48,165+h,"✓" if self.saved else "?")
        p.end()

    def submit(self):
        if self.saved or not self.edit.toPlainText().strip():
            return
        try:
            save(self.owner.cfg.value("folder",""), self.edit.toPlainText())
        except (OSError, ValueError) as exc:
            QMessageBox.warning(self,"No se guardó la idea",str(exc))
            return
        self.saved = True
        self.timer.stop()
        self.closed = True
        self.edit.clear()
        self.edit.setReadOnly(True)
        self.edit.setPlaceholderText("¡Idea guardada!")
        self.send.setText("¡LISTO!")
        self.send.setEnabled(False)
        self.update()
        if not self.images[1].isNull():
            self.timer.start(320)
        self.finish.start(680)

    def keyPressEvent(self, event):
        if event.key() == Qt.Key_Escape:
            self.hide()
        else:
            super().keyPressEvent(event)

    def hideEvent(self, event):
        self.timer.stop()
        self.finish.stop()
        self.area = None
        super().hideEvent(event)


class Settings(QWidget):
    def __init__(self, owner):
        super().__init__(None, Qt.FramelessWindowHint | Qt.Window)
        self.owner = owner
        self.cfg = owner.cfg
        self.setWindowTitle("Zettel · Ajustes")
        self.setAttribute(Qt.WA_TranslucentBackground)
        self.setStyleSheet("""
            QWidget {color:white; font: 15px 'Space Grotesk', sans-serif;}
            QLabel {background:transparent;}
            QLabel[heading="true"] {font:bold 18px Georgia,serif;}
            QPushButton {color:black;background:white;font:bold italic 14px Arial;
                         padding:7px 11px;border:0;}
            QPushButton:hover {background:#ffdc45}
            QPushButton:disabled {background:#aaa;}
            QComboBox,QSpinBox,QKeySequenceEdit,QLineEdit,QAbstractItemView {
                background:black;color:white;selection-background-color:#595959;}
            QComboBox,QSpinBox,QKeySequenceEdit {border:1px solid white;padding:4px;}
        """)
        self.setFixedSize(596,546)
        self.content = QVBoxLayout(self)
        self.content.setContentsMargins(58,79,61,53)
        self.content.setSpacing(10)
        close = self.button("×", self.hide)
        close.setGeometry(518,34,30,28)
        self.folder = QLabel()
        self.row("01   Carpeta de ideas", self.button("Elegir carpeta…", self.choose))
        self.folder.setFixedHeight(23)
        self.content.addWidget(self.folder)
        self.refresh_folder()
        self.key = QKeySequenceEdit(QKeySequence(self.cfg.value("key",DEFAULT)))
        self.key.setMaximumSequenceLength(1)
        self.key.setFixedWidth(147)
        self.row("02   Atajo global", self.key, self.button("Aplicar",self.apply_key))
        self.message = QLabel("Pulsa una combinación y selecciona Aplicar.")
        self.message.setWordWrap(True)
        self.message.setFixedHeight(42)
        self.content.addWidget(self.message)
        self.pos = QComboBox()
        self.pos.addItems(POSITIONS)
        self.pos.setCurrentIndex(self.cfg.value("position",0,int))
        self.pos.currentIndexChanged.connect(lambda n:self.cfg.setValue("position",n))
        self.row("03   Posición", self.pos)
        self.percent = QSpinBox()
        self.percent.setRange(70,150)
        self.percent.setSingleStep(5)
        self.percent.setSuffix(" %")
        self.percent.setValue(self.cfg.value("size",100,int))
        self.percent.valueChanged.connect(lambda n:self.cfg.setValue("size",n))
        self.row("04   Tamaño del diálogo", self.percent,self.button("100 %",lambda:self.percent.setValue(100)))
        self.face = self.button("Elegir…",lambda:self.import_image("portrait"))
        self.eyes = self.button("+ Parpadeo",lambda:self.import_image("blink"))
        self.clear = self.button("Quitar",self.remove)
        self.row("05   Personaje",self.face,self.eyes,self.clear)
        self.refresh_face()
        self.row("", self.button("Salir",QApplication.quit),self.button("ANOTAR IDEA  ↗",self.start))

    def button(self, name, fn):
        button = QPushButton(name,self)
        button.setCursor(Qt.PointingHandCursor)
        button.clicked.connect(fn)
        return button

    def row(self, title, *widgets):
        row = QHBoxLayout()
        label = QLabel(title)
        label.setProperty("heading",True)
        row.addWidget(label,1)
        for widget in widgets:
            row.addWidget(widget)
        self.content.addLayout(row)

    def paintEvent(self,event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing)
        poly(p,"black",4,36,594,15,559,516,24,544)
        poly(p,"white",10,41,587,21,553,510,30,537)
        poly(p,"black",18,47,580,29,547,503,37,530)
        p.translate(31,15)
        p.rotate(-4)
        p.setPen(Qt.white)
        p.setBrush(Qt.black)
        p.drawRect(0,0,159,45)
        font = QFont("Arial",24,QFont.Black,True)
        font.setPixelSize(30)
        p.setFont(font)
        p.drawText(12,34,"ZETTEL")
        p.end()

    def mousePressEvent(self,event):
        if event.button() == Qt.LeftButton and self.windowHandle():
            self.windowHandle().startSystemMove()

    def refresh_folder(self):
        name = self.cfg.value("folder","") or "Elige dónde guardar tus archivos .md"
        self.folder.setTextFormat(Qt.PlainText)
        self.folder.setText(self.folder.fontMetrics().elidedText(name,Qt.ElideMiddle,455))
        self.folder.setToolTip(name)

    def choose(self):
        path = QFileDialog.getExistingDirectory(self,"Carpeta de ideas",self.cfg.value("folder",""))
        if path:
            self.cfg.setValue("folder",path)
            self.refresh_folder()

    def start(self):
        if not self.cfg.value("folder",""):
            self.choose()
        if self.cfg.value("folder",""):
            self.owner.capture()

    def apply_key(self):
        name = self.key.keySequence().toString(QKeySequence.PortableText)
        try:
            self.owner.hotkey.bind(name)
        except Exception as exc:
            self.message.setText(str(exc))
            self.key.setKeySequence(QKeySequence(self.cfg.value("key",DEFAULT)))
            return
        self.cfg.setValue("key",name)
        self.message.setText("Atajo activo: " + name)

    def refresh_face(self):
        enabled = self.cfg.contains("portrait")
        self.face.setText("Cambiar" if enabled else "Elegir…")
        self.eyes.setEnabled(enabled)
        self.eyes.setText("Parpadeo" if self.cfg.contains("blink") else "+ Parpadeo")
        self.clear.setEnabled(enabled)

    def remove(self):
        for key in ("portrait","blink"):
            self.cfg.remove(key)
        self.refresh_face()

    def import_image(self, key):
        name,_ = QFileDialog.getOpenFileName(self,"Elige un retrato" if key=="portrait" else "Retrato con ojos cerrados",
                                             "", "Imágenes (*.png *.jpg *.jpeg *.webp)")
        if name:
            try:
                data = picture(name)
            except ValueError as exc:
                QMessageBox.warning(self,"Zettel",str(exc))
                return
            if key == "portrait":
                self.cfg.remove("blink")
            self.cfg.setValue(key,data)
            self.refresh_face()


class Zettel:
    def __init__(self, app, cfg):
        self.cfg = cfg
        self.hotkey = Hotkey(app,self.capture)
        self.dialog = Settings(self)
        self.note = Capture(self)
        self.tray = QSystemTrayIcon(app.windowIcon(),app)
        self.tray.setToolTip("Zettel")
        self.menu = QMenu()
        for label, fn in [("Anotar idea",self.capture),("Ajustes",self.settings),
                          ("Abrir carpeta",self.open_folder),("Salir",app.quit)]:
            self.menu.addAction(label).triggered.connect(fn)
        self.tray.setContextMenu(self.menu)
        self.tray.activated.connect(self.activated)
        app.aboutToQuit.connect(self.hotkey.close)
        app.aboutToQuit.connect(self.tray.hide)

    def activated(self, reason):
        if reason == QSystemTrayIcon.Trigger:
            self.capture()

    def open_folder(self):
        from PySide6.QtCore import QUrl
        from PySide6.QtGui import QDesktopServices
        folder = self.cfg.value("folder","")
        if not folder or not QDesktopServices.openUrl(QUrl.fromLocalFile(folder)):
            self.settings()

    def settings(self):
        self.note.hide()
        self.dialog.show()
        self.dialog.raise_()
        self.dialog.activateWindow()

    def capture(self):
        if not self.cfg.value("folder",""):
            return self.settings()
        if self.note.isVisible() and self.note.isActiveWindow() and not self.note.saved:
            self.note.edit.setFocus()
            return
        self.dialog.hide()
        self.note.show_note()


def main():
    app = QApplication(sys.argv)
    app.setApplicationName("Zettel")
    app.setQuitOnLastWindowClosed(False)
    app.setWindowIcon(QIcon(str(ROOT/"desktop"/"Helmet.png")))
    QFontDatabase.addApplicationFont(str(ROOT/"SpaceGrotesk.ttf"))
    if "--self-test" in sys.argv:
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            cfg = QSettings(str(Path(tmp)/"test.ini"), QSettings.IniFormat)
            cfg.setValue("folder", tmp)
            instance = Zettel(app,cfg)
            instance.capture()
            instance.note.edit.setPlainText("Zettel ✓")
            instance.note.submit()
            instance.note.hide()
            instance.hotkey.close()
            cfg.sync()
            path = next(Path(tmp).glob("*.md"))
            if app.windowIcon().isNull() or path.read_text(encoding="utf-8") != "Zettel ✓\n":
                return 1
        return 0
    home = Path(QStandardPaths.writableLocation(QStandardPaths.AppLocalDataLocation))
    home.mkdir(parents=True,exist_ok=True)
    lock = QLockFile(str(home/"instance.lock"))
    server = QLocalServer()
    server.setSocketOptions(QLocalServer.UserAccessOption)
    import hashlib
    name = "zettel-" + hashlib.sha256(str(home).encode()).hexdigest()[:18]
    capture = "--capture" in sys.argv
    if not lock.tryLock(0):
        client = QLocalSocket()
        client.connectToServer(name)
        if not client.waitForConnected(1500):
            return 1
        client.write(b"note" if capture else b"settings")
        client.waitForBytesWritten(1000)
        client.disconnectFromServer()
        return 0
    QLocalServer.removeServer(name)
    if not server.listen(name):
        raise RuntimeError(server.errorString())
    obj = Zettel(app,QSettings(str(home/"zettel.ini"),QSettings.IniFormat))
    def incoming():
        sock = server.nextPendingConnection()
        def receive():
            command = bytes(sock.readAll())
            sock.disconnectFromServer()
            if command == b"note":
                obj.capture()
            else:
                obj.settings()
        sock.disconnected.connect(sock.deleteLater)
        if sock.bytesAvailable():
            receive()
        else:
            sock.readyRead.connect(receive)
    server.newConnection.connect(incoming)
    if QSystemTrayIcon.isSystemTrayAvailable():
        obj.tray.show()
    obj.dialog.apply_key()
    obj.capture() if capture else obj.settings()
    result = app.exec()
    server.close()
    lock.unlock()
    return result


if __name__ == "__main__":
    sys.exit(main())
