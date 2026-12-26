# Zettel
![Vista previa del editor de Zettel](preview.png)

Captura ideas desde cualquier app de macOS y guárdalas como archivos Markdown locales. La ventana aparece en la pantalla donde está el cursor.

## Compilar y abrir

Necesitas macOS y las herramientas de línea de comandos de Xcode con Swift. Ejecuta estos comandos desde la carpeta del proyecto.

```sh
bash build.sh
open build/Zettel.app
```

El script genera el icono, compila la app con firma local y comprueba que dos notas consecutivas se guarden en archivos distintos. Puedes mover Zettel.app a Aplicaciones.

## Uso

1. Elige una carpeta y una de las cinco posiciones en Ajustes.
   Ajusta el tamaño del diálogo del 70 % al 150 % con − y +. Pulsa el porcentaje para volver al 100 %. El ajuste se guarda automáticamente.
2. Pulsa **⇧⌘.** para escribir. Si el atajo está ocupado, Zettel intenta usar **⌥⌘Z**. Puedes cambiarlo desde el icono del casco de la barra de menús.
3. Pulsa **⌘↩** o **Enviar** para guardar. Intro añade una línea y Esc oculta la ventana. El borrador permanece en memoria hasta que salgas de la app.

Cada archivo incluye fecha, hora y un identificador en el nombre. Zettel guarda las preferencias en macOS. Para mantener las ideas privadas, elige una carpeta fuera del repositorio.

## Diálogo

Escribe dentro del bocadillo. Al añadir líneas, la ventana crece y mantiene su posición. Para notas largas, el editor permite desplazarse. Al guardar, el signo cambia a una marca de confirmación. Solo el texto se guarda en el archivo Markdown.

## Personaje opcional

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
