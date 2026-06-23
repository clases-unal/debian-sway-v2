#!/usr/bin/env bash
#
# configure_snapper.sh
#
# QUÉ HACE:
#   Configura Snapper para gestionar snapshots del subvolumen raíz (@) de
#   btrfs, con una política de retención pensada para no llenar el disco
#   (single-disk, sin partición /home separada en BTRFS, según se definió
#   con el usuario):
#
#     - Snapshots DIARIOS automáticos (timeline), límite: 10
#     - Snapshots PRE/POST automáticos en cada operación apt, límite: 10 pares
#     - Snapshots MENSUALES, límite: 4
#     - Limpieza automática corre una vez al día (systemd timer ya incluido
#       en el paquete snapper: snapper-cleanup.timer)
#
#   NO se activa el timeline por HORA (deliberado): generaría demasiados
#   snapshots redundantes para el uso descrito por el usuario.
#
#   El hook de apt (pre/post snapshot en cada "apt install/remove/upgrade")
#   se instala automáticamente por el propio paquete "snapper" de Debian en
#   /etc/apt/apt.conf.d/80snapper. Este script NO necesita crearlo a mano.
#
# QUIÉN LO LLAMA:
#   sway.sh, en el bloque "Snapshots del sistema (Snapper + Btrfs Assistant)"
#
# PROGRAMAS QUE USA:
#   - snapper (paquete apt, ya debe estar instalado por packages/base.txt
#     o se instala aquí mismo como red de seguridad)
#   - systemctl (control de timers, parte de systemd)
#
# REQUIERE:
#   - El subvolumen "/" debe estar montado como subvolumen btrfs llamado
#     "@" (o el nombre que use el layout de partición elegido). No se
#     reparticiona ni se mueve nada acá: solo se configura snapper sobre
#     lo que ya existe.

set -euo pipefail

echo "==> Configurando Snapper para snapshots del sistema (subvolumen raíz)"

# --- Instalación de paquetes (red de seguridad si no vinieron de base.txt)
sudo apt-get install -y snapper btrfs-assistant

# --- Crear configuración "root" para snapper si no existe ya -------------
if ! sudo snapper list-configs | grep -q "^root "; then
    echo "==> Creando configuración de snapper para / (config: root)"
    sudo snapper -c root create-config /
else
    echo "==> La configuración 'root' de snapper ya existe, se omite create-config"
fi

SNAPPER_CONFIG="/etc/snapper/configs/root"

if [[ ! -f "$SNAPPER_CONFIG" ]]; then
    echo "ERROR: no se encontró $SNAPPER_CONFIG tras create-config. Abortando."
    exit 1
fi

echo "==> Aplicando política de retención (sin timeline horario)"

# --- TIMELINE: snapshots automáticos diarios -------------------------------
sudo snapper -c root set-config "TIMELINE_CREATE=yes"
sudo snapper -c root set-config "TIMELINE_CLEANUP=yes"
sudo snapper -c root set-config "TIMELINE_LIMIT_HOURLY=0"
sudo snapper -c root set-config "TIMELINE_LIMIT_DAILY=10"
sudo snapper -c root set-config "TIMELINE_LIMIT_WEEKLY=0"
sudo snapper -c root set-config "TIMELINE_LIMIT_MONTHLY=4"
sudo snapper -c root set-config "TIMELINE_LIMIT_YEARLY=0"

# --- NUMBER: snapshots pre/post de apt (gestionados por el hook 80snapper) -
sudo snapper -c root set-config "NUMBER_CLEANUP=yes"
sudo snapper -c root set-config "NUMBER_LIMIT=10"
sudo snapper -c root set-config "NUMBER_LIMIT_IMPORTANT=10"

# --- EMPTY-PRE-POST: borra pares pre/post sin cambios relevantes entre sí -
sudo snapper -c root set-config "EMPTY_PRE_POST_CLEANUP=yes"
sudo snapper -c root set-config "EMPTY_PRE_POST_MIN_AGE=1800"

echo "==> Habilitando timers de systemd (timeline + limpieza automática)"
sudo systemctl enable --now snapper-timeline.timer
sudo systemctl enable --now snapper-cleanup.timer

echo "==> Verificando que el hook de apt esté presente (lo instala el paquete snapper)"
if [[ -f /etc/apt/apt.conf.d/80snapper ]]; then
    echo "    OK: /etc/apt/apt.conf.d/80snapper presente. apt creará snapshots pre/post automáticamente."
else
    echo "    AVISO: no se encontró /etc/apt/apt.conf.d/80snapper. Verifica la versión del paquete snapper."
fi

echo "==> Configuración de Snapper completa."
echo "    Gestión gráfica disponible vía: btrfs-assistant (buscar en wofi con Super+D)"
echo "    Resumen de política: 10 daily | 10 apt pre/post pairs | 4 monthly | limpieza diaria"
