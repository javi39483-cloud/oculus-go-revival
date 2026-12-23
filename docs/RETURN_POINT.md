# Punto de retorno - Oculus Go (Pacific) - 2026-12-22

Estado exacto del equipo al guardar: slot `_b` activo, panel fijo con ltvL,
daemon v3.1 (anti-Recents), Kodi con addons oficiales en español latino.
Supersede al punto del 2026-12-21 (se conserva en `..\return-point-2026-12-21\`).
Carpeta PRIVADA en esta PC: nunca subir a GitHub (data.tgz trae la config WiFi).
La versión pública de este documento vive en el repo `oculus-go-revival/docs/`.

## Contenido y hashes (SHA256)

| Pieza | Donde |
|---|---|
| 48 imagenes de particiones (system_b, boot_b, splash, etc.) | `..\..\backup\images\backup\` |
| `system_a.img` + `fsc.img` | `firmware-extra\` |
| Hashes de las 50 imagenes | `MANIFEST_SHA256.txt` |
| `data.tgz` - /data/adb (Magisk + scripts + daemon v3.3 anti-Recents y contenedor por tamano), /data/oculus/settings, datos ltvL/Pacific, /data/misc/wifi (104 entradas) | SHA256 25872e92... |
| `appdata.tgz` - datos de las 21 apps de terceros (8555 entradas) | SHA256 2af3078e... |
| `sdcard-full.tgz` - SD COMPLETA: Environments, Roms, RetroArch, addons de Kodi (Pluto TV, RTVE, deps, idioma es_mx), marcadores (3950 entradas) | SHA256 6c364072... |
| 26 APKs de terceros (incluye SmartTube y Chiaki) | `apps\` |
| Inventario de paquetes | `PACKAGES.txt` |

Estado verificado al capturar: slot `_b`, daemon md5 93709cbb (v3.1),
marcadores 1920x1080 / forma 2, `environment_selected=cube_gl.ktx`,
Kodi con `locale.language=resource.language.es_mx` y addons registrados
(plugin.video.plutotv 1.6.2, plugin.video.rtve 1.0.0 + dependencias).

## Reglas para probar otro sistema (resumen)

1. Instalar el sistema nuevo solo en slot `_a` cuando la guía lo permita y
   no tocar `_b`: volver es `fastboot set_active b` + reiniciar.
2. NUNCA relockear el bootloader.
3. Batería cargada y USB firme durante el flasheo.
4. Si el otro sistema formatea userdata, restaurar desde estos tar (abajo).
   Ojo: al volver a este firmware con userdata nueva, el primer arranque
   puede mostrar el wizard de Oculus; con la DB de settings restaurada y un
   reinicio, arranca directo al panel (verificado el 2026-12-22).

## Restauración completa a este estado

1. Firmware: `fastboot flash system_b` + `boot_b` desde el backup,
   `fastboot set_active b`, `fastboot reboot`. Esperar boot_completed=1.
2. Apps: `adb install` de cada APK de `apps\`.
3. Datos (root en el equipo, userdata ya creada por el primer arranque):
   ```
   busybox tar -xzf data.tgz -C /
   busybox tar -xzf appdata.tgz -C /
   mkdir -p /data/media/0 && busybox tar -xzf sdcard-full.tgz -C /data/media/0
   ```
   (usar el busybox de Magisk: el tar de toybox necesita gunzip externo)
4. Propietarios/contextos de apps: por cada paquete, chown -R al UID actual
   (`dumpsys package <pkg>` userId) y `restorecon -R /data/data/<pkg>`.
   La SD queda con dueño media_rw (1023) tras la extracción como root.
5. Reiniciar y verificar: panel con ltvL solo, `panel_daemon.log` con
   "daemon inicio", marcadores 1920x1080/2, Kodi abre con idioma español.

## Notas

- El daemon v3.1: al cerrar la app al frente del panel (Atrás), pone ltvL
  al frente mostrando el panel (sin Recents). Verificado con Kodi.
- Binarios de Kodi (PVR/inputstream) no van en el tar: Kodi los descarga
  solo para ARM al activarlos desde su menú de addons.
- Cuentas Google: fuera de la captura (/data/system); puede requerir
  re-login tras restaurar en userdata formateada.
