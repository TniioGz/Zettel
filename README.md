# Zettel

**Elige tu sistema** · [Windows x64](#windows-x64) · [Linux x86-64](#linux-x86-64) · [macOS](#macos-desde-el-código)

[Descargas y estado de las compilaciones](https://github.com/TniioGz/Zettel/actions/workflows/desktop.yml)

![Vista previa del editor de Zettel](preview.png)

Captura ideas en macOS, Windows y Linux y guárdalas como archivos Markdown locales. La ventana aparece en la pantalla donde está el cursor.

## Descargar desde GitHub Actions

Al subir el contenido del proyecto a la raíz del repositorio, el flujo [Zettel desktop](.github/workflows/desktop.yml) compila y prueba cada plataforma. También se puede iniciar desde **Actions → Zettel desktop → Run workflow**. Entra en una ejecución correcta y descarga el archivo de tu sistema en **Artifacts**. Descomprime primero el paquete de Actions y después el archivo interior.

| Sistema | Paquete | Cómo abrirlo |
| --- | --- | --- |
| Windows x64 | `Zettel-Windows-x64.zip` | Extrae la carpeta completa y abre `Zettel.exe`. |
| Linux x86-64 | `Zettel-Linux-x86_64.tar.gz` | Ejecuta `tar -xzf Zettel-Linux-x86_64.tar.gz` y después `./Zettel/Zettel`. |
| macOS | `Zettel-macOS.zip` | Extrae y abre `Zettel.app`. La arquitectura depende del equipo de compilación. |

Mantén la carpeta `_internal` junto al ejecutable de Windows o Linux. Las compilaciones son portátiles y no llevan firma comercial. El flujo no publica releases. Linux se compila en Ubuntu 22.04 con glibc.

## Windows y Linux desde el código

Usa Python 3.12 de 64 bits. Desde la raíz del proyecto, crea un entorno virtual.

### Windows x64

En PowerShell

```powershell
py -3.12 -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt
.venv\Scripts\pythonw.exe desktop\zettel.py
```

### Linux x86-64

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python desktop/zettel.py
```

En Ubuntu, si falta el complemento gráfico de Qt, instala las bibliotecas indicadas en el paso Linux desktop dependencies del flujo. La bandeja depende del escritorio. Si no ves el casco, vuelve a ejecutar la aplicación para abrir los ajustes.

### Captura rápida

1. Elige la carpeta, la posición y el tamaño del diálogo. El retrato es opcional. En Windows y Linux puedes importar PNG, JPEG o WebP. Añade una segunda imagen del mismo rostro con los ojos cerrados para activar el parpadeo.
2. En Windows y Linux con X11 pulsa **Ctrl + Mayús + .**. Para cambiarlo, escribe una combinación de Ctrl, Alt o Mayús con una letra, número o punto y pulsa **Aplicar**.
3. **Ctrl + Intro** guarda una nota en Markdown. Intro añade una línea y Esc oculta el editor conservando el borrador en memoria. Los ajustes e imágenes se guardan localmente en `zettel.ini` en el directorio de datos de la aplicación. El borrador se pierde al salir.

**Wayland** gestiona los atajos globales y puede decidir la ubicación y el foco de la ventana. Configura un atajo personalizado en el escritorio con la ruta absoluta al ejecutable seguida de `--capture`. Si usas el código fuente, especifica las rutas absolutas del Python del entorno virtual y de `desktop/zettel.py` antes de `--capture`. La orden abre el editor de la instancia existente.

### Pruebas y empaquetado local

Con el entorno virtual activado, ejecuta en Windows o Linux los siguientes comandos.

```sh
python desktop/test_zettel.py -v
python -m pip install pyinstaller==6.16.0 pillow==11.3.0
python desktop/pack.py
```

El paquete se genera en `dist/` para el sistema en el que se ejecutan los comandos. El empaquetador prueba el ejecutable con una nota temporal. La prueba de registro del atajo requiere una sesión gráfica de Windows o X11 y la variable `ZETTEL_NATIVE=1`. Consulta los [avisos de dependencias](desktop/NOTICE.md).

## macOS desde el código

Necesitas macOS y las herramientas de línea de comandos de Xcode con Swift. Ejecuta estos comandos desde la carpeta del proyecto.

```sh
bash build.sh
open build/Zettel.app
```

El script genera el icono, compila la app con firma local y comprueba que dos notas consecutivas se guarden en archivos distintos. Puedes mover Zettel.app a Aplicaciones.

### Uso en macOS

1. Elige una carpeta y una de las cinco posiciones en Ajustes.
   Ajusta el tamaño del diálogo del 70 % al 150 % con − y +. Pulsa el porcentaje para volver al 100 %. El ajuste se guarda automáticamente.
2. Pulsa **⇧⌘.** para escribir. Si el atajo está ocupado, Zettel intenta usar **⌥⌘Z**. Puedes cambiarlo desde el icono del casco de la barra de menús.
3. Pulsa **⌘↩** o **Enviar** para guardar. Intro añade una línea y Esc oculta la ventana. El borrador permanece en memoria hasta que salgas de la app.

Cada archivo incluye fecha, hora y un identificador en el nombre. Zettel guarda las preferencias en macOS. Para mantener las ideas privadas, elige una carpeta fuera del repositorio.

### Diálogo

Escribe dentro del bocadillo. Al añadir líneas, la ventana crece y mantiene su posición. Para notas largas, el editor permite desplazarse. Al guardar, el signo cambia a una marca de confirmación. Solo el texto se guarda en el archivo Markdown.

### Personaje opcional en macOS

![Ajustes de Zettel](settings.png)

Haz clic en el marco del diálogo o abre el menú del casco y selecciona Ajustes. En **05 · Personaje**, elige una imagen PNG, JPEG, HEIC o WebP. Se recomienda un retrato cuadrado con el rostro centrado.

Para animar el parpadeo, pulsa **+ Parpadeo** y elige una segunda imagen con el mismo encuadre y los ojos cerrados. Si solo eliges una imagen, el retrato se mantiene estático. Al cambiar el retrato se elimina la segunda imagen. La papelera quita ambas sin modificar tus archivos originales.

Zettel guarda copias reducidas en las preferencias locales de macOS. Las imágenes no se envían a ningún servidor ni se incluyen en tus notas o en este repositorio.

La interfaz usa Space Grotesk bajo la licencia SIL Open Font License incluida en OFL.txt.

## Licencia y autoría

**Autor original de Zettel** · [TniioGz](https://github.com/TniioGz) · © 2026

Zettel se distribuye bajo una [licencia personalizada de uso no comercial](LICENSE).

Puedes usar, modificar y compartir Zettel gratuitamente con fines no comerciales. Al redistribuirlo, incluye la licencia completa y conserva el crédito a **TniioGz**. Si compartes una versión modificada, identifícala y describe tus cambios.

No se permite vender Zettel, monetizarlo ni usarlo con fines comerciales sin autorización previa y expresa por escrito de TniioGz. Esta condición también se aplica a las versiones modificadas.

Space Grotesk conserva su [licencia SIL Open Font License 1.1](OFL.txt). Tus notas y retratos no forman parte de la licencia de Zettel.

La edición de Windows y Linux incorpora cambios de portabilidad y de interfaz respecto del código original de macOS. Los componentes de terceros mantienen sus propias licencias.
