# Punto de retorno - Oculus Go (Pacific) - 2026-12-21

Estado exacto del equipo ANTES de probar otro sistema operativo.
Slot activo de este estado: `_b` (OpenPacific + panel fijo + Magisk).
Carpeta privada en esta PC: NUNCA subir a GitHub (contiene `data.tgz` con la
configuración WiFi y datos de apps). La versión pública de este documento
está en el repo `oculus-go-revival`, carpeta `docs/`.

## Contenido

| Pieza | Donde |
|---|---|
| 48 imagenes de particiones (system_b, boot_b, splash, tz, xbl, etc.) | `..\..\backup\images\backup\` |
| `system_a.img` (stock slot a) + `fsc.img` | `firmware-extra\` (capturados 2026-12-21) |
| Hashes SHA256 de las 50 imagenes | `MANIFEST_SHA256.txt` |
| Datos criticos: `/data/adb` (Magisk+scripts), `/data/oculus/settings`, datos de ltvL/Pacific Home/Controls, `/data/misc/wifi` | `data.tgz` (SHA256 0a9d5b1e...) |
| SD: Environments (3 ktx), RetroArch, Roms, marcadores de panel | `sdcard.tgz` (SHA256 c181939a...) |
| 24 APKs de terceros instaladas (Kodi, VLC, RetroArch, Firefox, GMS, vending, etc.) | `apps\` |
| Inventario completo de paquetes | `PACKAGES.txt` |
| Scripts y APKs de launchers (copia previa) | `..\restore-point\` |

Notas de integridad: los MD5 de black.ktx / cube.ktx / cube_gl.ktx en el
equipo coinciden con las copias de PC. `environment_selected` =
`file:///sdcard/Environments/cube_gl.ktx` verificado el 2026-12-21.

## REGLAS para probar el sistema nuevo

1. **Instalar el sistema nuevo SOLO en el slot `_a`**:
   `fastboot set_active a` y flashear ahi. El slot `_b` NO se toca jamas:
   es el punto de retorno. Volver = `fastboot set_active b` + reiniciar.
2. **NUNCA relockear el bootloader** (`fastboot flashing lock`): con
   bootloader bloqueado y particiones modificadas, el equipo puede quedar
   en hard-brick sin recovery USB.
3. Bateria cargada y cable USB firme durante todo flasheo. No desconectar
   en medio de un `flash`.
4. El sistema nuevo probablemente pida formatear `userdata` en su primer
   arranque. Por eso este punto de retorno guarda los datos criticos en
   tar (no en la particion userdata): si userdata se formatea, se restaura
   desde los tar.
5. Antes de flashear, verificar hashes:
   `Get-FileHash backup\images\backup\*.img` contra MANIFEST_SHA256.txt.

## Volver a este estado (restauracion completa)

1. Firmware (fastboot):
   ```
   fastboot flash system_b  backup\images\backup\system_b.img
   fastboot flash boot_b    backup\images\backup\boot_b.img
   fastboot set_active b
   fastboot reboot
   ```
   Si el slot b quedo danado de verdad, flashear tambien el resto de
   imagenes `_b` y comunes desde el backup (mismo patron `flash <part> <img>`).
2. Esperar arranque completo (`sys.boot_completed=1`).
3. Apps: `adb install` de cada APK de `apps\` + las de `..\restore-point\apps\`.
4. Datos (como root en el equipo):
   ```
   cp /sdcard/data.tgz /data/local/tmp/   (o push por adb)
   tar -xzf /data/local/tmp/data.tgz -C /
   cp /sdcard/sdcard.tgz /data/local/tmp/
   mkdir -p /data/media/0 && tar -xzf /data/local/tmp/sdcard.tgz -C /data/media/0
   ```
   (Ajustar rutas segun montaje; los tar guardan rutas relativas a `/` y a la SD.)
5. Scripts Magisk: verificar `/data/adb/service.d/90-autostart-panel.sh`
   (viene en data.tgz) y permisos 755.
6. Reiniciar y verificar: panel con ltvL solo, daemon vivo
   (`panel_daemon.log`), marcadores 1920x1080 / forma 2, Pacific Home
   lanzable con `am start -n com.pacific.home/.MainActivity`.

## Que NO se puede restaurar automaticamente

- Tokens de cuentas Google / sesiones de apps: hay que volver a iniciar sesion.
- El contenido completo de `userdata` mas alla de lo capturado (cache de apps,
  descargas grandes fuera de las carpetas incluidas en sdcard.tgz).
- Si el sistema nuevo reescribe `fsc`/`persist`/`modemst`, restaurar tambien
  esas imagenes desde el backup antes de culpar al slot b.
