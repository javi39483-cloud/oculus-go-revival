# Oculus Go Revival - Panel Home

Colección de scripts, apps y documentación para revivir un **Oculus Go desbloqueado** (firmware oficial desbloqueado + root con Magisk): launcher fijo dentro de un panel VR de VrShell, controles de tamaño/forma de pantalla, entorno visual personalizable y guía de recuperación.

> **Aviso**: proyecto independiente, sin afiliación ni respaldo de Meta Platforms. "Oculus" y "Meta" son marcas de sus dueños y se usan solo para describir el hardware compatible. **No se redistribuye ningún binario de Meta**: el firmware se obtiene del paquete oficial de desbloqueo y las apps se compilan desde este código.

## Qué incluye

| Carpeta | Contenido |
|---|---|
| `scripts/` | `panel_open.sh` (abre una app en el panel VR), `panel_daemon.sh` (mantiene el panel fijo y mueve apps 2D adentro), `90-autostart-panel.sh` (arranque automático) |
| `apps-src/` | Código fuente Java de **Pacific Home** (launcher estilo Apple TV) y **Panel Controls** (tamaño %, formas, aplicar, reubicar) |
| `env-changer/` | Herramientas para convertir panoramas equirectangulares en cubemaps KTX (ASTC) para el entorno del visor |
| `docs/` | Informe técnico completo del sistema y guía de recuperación |

## Requisitos

- Oculus Go con bootloader **desbloqueado** y **root** (Magisk).
- `adb`/`fastboot` en la PC.
- Para compilar las apps: Android SDK (build-tools + platform), JDK.

## Instalación rápida

1. Copiar los scripts al equipo (con root):
   ```
   adb push scripts/* /data/local/tmp/
   mkdir -p /data/adb/scripts
   cp /data/local/tmp/panel_open.sh /data/local/tmp/panel_daemon.sh /data/adb/scripts/
   chmod 755 /data/adb/scripts/*
   cp /data/local/tmp/90-autostart-panel.sh /data/adb/service.d/
   chmod 755 /data/adb/service.d/90-autostart-panel.sh
   ```
2. Compilar e instalar las apps (ver `apps-src/*/` con `build_app.ps1` en Windows o equivalente).
3. Reiniciar: el panel arranca solo con el launcher TV.

## Cómo funciona

- Un daemon (root) mantiene un panel 2D de VrShell abierto y mueve al panel cualquier app 2D que escape a la capa cruda (2560×1440 dividida por ojo).
- La configuración visual (tamaño/forma) se guarda en `/sdcard/.pacific_panel_size` y `/sdcard/.pacific_panel_shape`.
- Formas válidas: **1** plana, **2** curva horizontal (cine), **3** curva vertical.

## Limitaciones conocidas

- El recentrado del botón Oculus dentro del launcher corre en código nativo de VrShell: no es parcheable desde afuera.
- Android 7.1.1 (API 25) es la última versión posible en este hardware: no existen ROMs Android 8+.
- Algunas apps modernas exigen API 26+ y no se pueden instalar.

## Licencia

MIT - ver [LICENSE](LICENSE).
