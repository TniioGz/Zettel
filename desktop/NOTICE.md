# Zettel · componentes de escritorio

Los términos de Zettel se aplican únicamente a sus componentes originales. Cada dependencia conserva su propia licencia. Los paquetes de escritorio usan bibliotecas dinámicas que pueden reemplazarse en la carpeta interna de la aplicación.

- Python, Python Software Foundation. [Licencia y código](https://www.python.org/downloads/).
- Qt, PySide6 y Shiboken6 6.9.3, The Qt Company y colaboradores. LGPL 3.0. [Fuentes de Qt](https://download.qt.io/archive/qt/6.9/6.9.3/single/) y [fuentes de Qt for Python](https://code.qt.io/cgit/pyside/pyside-setup.git/tag/?h=v6.9.3).
- En Linux, [python-xlib](https://github.com/python-xlib/python-xlib) 0.33, LGPL 2.1 o posterior, y [six](https://github.com/benjaminp/six), MIT.
- [PyInstaller](https://pyinstaller.org/) incluye su cargador con excepción de distribución.
- Space Grotesk, SIL Open Font License 1.1. Consulta OFL.txt.

Los textos de licencia de las bibliotecas se incluyen en la carpeta licenses del paquete. Para volver a compilar con otras versiones, instala las dependencias en un entorno virtual y ejecuta python desktop/pack.py desde la raíz.
