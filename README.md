# debian-sway-v2

Instalación automatizada de Sway y herramientas asociadas para Debian 13
(trixie) con btrfs, pensada para una instalación limpia, sin duplicar
aplicaciones que cumplan la misma función, y con snapshots del sistema
gestionables desde una interfaz gráfica.

## Prerrequisito de partición (se hace en el instalador de Debian, no aquí)

Este proyecto asume que ya particionaste el disco así:

- **EFI**: 512 MB
- **swap**: 1.5× tu RAM (habilita hibernación, usada por `swayidle` más abajo)
- **/ (raíz)**: el resto del disco, formateado como **btrfs**

Y, importante, dentro de esa partición btrfs, **subvolúmenes separados
`@` (para `/`) y `@home` (para `/home`)**. Esto no cambia cuánto espacio
le das a cada uno — ambos comparten el mismo pool de espacio libre del
disco, no son particiones de tamaño fijo — pero permite que los
snapshots de Snapper (que cubren `/`) no incluyan tus archivos
personales en `/home` (descargas, máquinas virtuales, etc.).

Si usas el instalador gráfico de Debian con btrfs, esto se ofrece como
una opción de layout ("separate /home partition" o similar) al llegar
al paso de particionado. Si no lo configuraste así y ya instalaste el
sistema, sigue funcionando igual, solo que los snapshots de Snapper
incluirán todo `/home` también.

## Qué hace este proyecto

Un solo script (`sway.sh`) instala y configura:

- **Sway** + barra de estado (waybar) + buscador de aplicaciones (wofi)
  + notificaciones (mako) + terminal (kitty)
- **Gestión de pantalla**: brillo, calibración de color, monitores
  externos (wdisplays)
- **Redes**: wifi, ethernet, bluetooth (NetworkManager, blueman)
- **Sonido**: altavoces, micrófonos, control de volumen (PipeWire, pamixer)
- **Multimedia**: VLC, Audacity, codecs libres y propietarios (ffmpeg, gstreamer)
- **Acceso**: teclado en inglés internacional, cámara, Thunderbolt
- **Dispositivos externos**: memorias USB, pantallas (udisks2, gvfs)
- **Fuentes**: gestor gráfico (font-manager) + JetBrainsMono Nerd Font
- **Oficina**: TeXStudio + TeX Live mínimo funcional (beamer, tablas,
  ecuaciones, código fuente)
- **Desarrollo**: git, curl, wget, python3, Kate, Ghostwriter (editor
  Markdown con vista previa lado a lado)
- **Snapshots del sistema**: Snapper + Btrfs Assistant (interfaz gráfica)
- **Login manager**: greetd + tuigreet (minimalista, sin Qt/GTK extra)
- **Suspensión e hibernación**: automática tras inactividad y al cerrar
  la tapa, usando el swap configurado en la instalación

Brave se instala con un script aparte (ver más abajo), y no forma parte
del flujo principal de `sway.sh`.

## Estructura del repositorio

```
debian-sway-v2/
├── sway.sh                       # Orquestador principal
├── README.md                     # Este archivo
├── packages/
│   ├── base.txt                  # sway, redes, sonido, brillo, fuentes...
│   ├── multimedia.txt            # vlc, audacity, codecs
│   ├── office.txt                # texstudio, texlive mínimo
│   ├── dev.txt                   # git, python, kate, ghostwriter
│   └── fonts.txt                 # (vacío a propósito, ver el archivo)
├── scripts/
│   ├── configure_greetd.sh       # greetd + tuigreet → sway
│   ├── configure_snapper.sh      # Política de snapshots
│   ├── install_fonts.sh          # JetBrainsMono Nerd Font (GitHub)
│   ├── install_brave.sh          # APARTE del flujo principal
│   ├── setup_xdg_dirs.sh         # Downloads/Documents/etc en $HOME
│   ├── deploy_configs.sh         # Copia config/ a ~/.config/
│   └── generate_shortcuts.sh     # Listado de atajos (usado por Super+K)
└── config/
    ├── sway/config
    ├── waybar/config.json
    ├── waybar/style.css
    ├── wofi/style.css
    ├── kitty/kitty.conf
    └── mako/config
```

## Uso

Desde la raíz del repositorio:

```
./sway.sh
```

El script recorre cada bloque (paquetes base, multimedia, oficina,
desarrollo, fuentes, greetd, snapper, despliegue de configuraciones,
flatpak) de forma secuencial. **Si un bloque falla, el script continúa
con los siguientes** y muestra un resumen al final indicando qué pasos
fallaron, para que puedas revisarlos y volver a ejecutar `./sway.sh`
sin problema (los pasos ya completados son seguros de repetir).

### Pendiente fuera de `sway.sh` (a propósito)

- **Brave**: `bash scripts/install_brave.sh`
- **AppImage**: no requiere instalar nada; simplemente
  `chmod +x archivo.AppImage && ./archivo.AppImage`
- **Reiniciar** el sistema al terminar, para que greetd tome control
  del inicio de sesión gráfico.

## Atajos de teclado esenciales

| Atajo | Acción |
|---|---|
| `Super+K` | **Ver TODOS los atajos activos** (se actualiza solo, lee el config en vivo) |
| `Super+Return` | Abrir terminal (kitty) |
| `Super+D` | Buscador de aplicaciones (wofi) |
| `Super+W` | Abrir Brave (tras instalarlo) |
| `Super+E` | Abrir gestor de archivos (Nemo) |
| `Super+L` | Bloquear pantalla |
| `Super+Escape` | Menú gráfico de apagado/reinicio/suspensión (wlogout) |
| `Super+Shift+Escape` | Mismo menú, modo texto (sin mouse) |
| `Super+P` | Gestor gráfico de pantallas externas (wdisplays) |
| `Super+Shift+V` | Control gráfico de audio (pavucontrol) |
| `Super+Flechas` / `Super+H,J,L` | Cambiar foco entre ventanas |
| `Super+Shift+Flechas` | Mover ventana |
| `Super+1..5` | Cambiar de espacio de trabajo |
| `Super+Shift+C` | Recargar configuración de sway |

Para la lista completa y siempre actualizada, usa **Super+K** en
cualquier momento dentro de sway.

### Limitación conocida del listado de atajos

`Super+K` lista todos los `bindsym`/`bindswitch` del archivo de
configuración, incluyendo los que viven dentro de modos especiales
(como el modo de sistema `Super+Shift+Escape`). Esos atajos comparten
letras simples (`e`, `h`, `l`, `p`, `r`, `s`) que solo tienen sentido
**dentro de ese modo**, así que pueden verse ambiguos en el listado
general sin indicar a qué modo pertenecen. No afecta el funcionamiento,
solo la claridad del listado en ese caso particular.

## Snapshots del sistema

Política configurada por `scripts/configure_snapper.sh`:

- **10 snapshots diarios** (timeline)
- **10 pares pre/post** por cada operación `apt install/remove/upgrade`
  (el hook se instala automáticamente junto con el paquete `snapper`)
- **4 snapshots mensuales**
- Limpieza automática una vez al día (systemd timer)
- Sin timeline por hora (deliberado, para no acumular snapshots redundantes)

Gestión gráfica: abre **Btrfs Assistant** desde el buscador de
aplicaciones (`Super+D`).

## Notas de hardware

- Las teclas multimedia físicas (brillo, volumen) están mapeadas en
  `config/sway/config` usando los keysyms estándar `XF86*`.
- El teclado está configurado como `us(intl)` (inglés internacional).
- La suspensión-con-hibernación automática (`systemctl
  suspend-then-hibernate`) requiere que el swap esté correctamente
  configurado, como se asume en el prerrequisito de partición arriba.
