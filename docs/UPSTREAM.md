# Fuentes externas y que incorporar de cada una

Revisado 2026-12-23. Clones locales de trabajo en `oculus-go-rebuild\upstream\`
(fuera del repo publico).

## 1. Poket-Jony/open-pacific  (https://github.com/poket-jony/open-pacific)

**Que es**: OpenPacific, el sistema base que corre en nuestro slot `_b` (Home stock
offline, biblioteca offline con apps instaladas, root Magisk auto-reparable tras
factory reset). Es la fuente del proyecto, no un competidor.

**Que incorporar (prioridad ALTA)**:
- `scripts/deploy.sh`: instalacion reproducible desde el ZIP oficial de Meta
  (`unlocked_build.zip`). Escribe stock en `_a` y OpenPacific en `_b`. Reemplaza
  nuestro proceso manual de restaurar tar despues de cada formateo de userdata.
- `scripts/patch_framework.sh`: `PackageManagerService.compareSignatures` -> MATCH.
  Es el patch de framework que nosotros intentamos por bind-mount y termino en
  fastboot.
- `scripts/patch_boot_magisk.sh`: `KEEPVERITY=false` (dm-verity obliga) y
  `LEGACYSAR=true` (necesario para que el root funcione en este equipo).
- `patch/` + `scripts/patch_ocms.sh|patch_horizon.sh|patch_systemux.sh|patch_companionserver.sh|patch_trust*.sh`:
  eliminan los gates de NUX/OTA/login en la imagen, por lo que **sobrevive a un
  factory reset** (lo que a nosotros nos obliga a restaurar a mano).
- `docs/recovery.md|device-constraints.md|troubleshooting.md|root-cause.md|architecture.md`:
  documentacion tecnica verificada en dispositivo.
- Requiere el ZIP oficial de Meta: https://developers.meta.com/vr/downloads/package/oculus-go-sw-unlock/

**Hallazgo importante**: tras varios boots fallidos de `_b`, el bootloader vuelve
solo a `_a` (explica el arranque en `_a` que vimos pese a `set_active b`).
`fastboot -w` solo borra userdata; un `/system` roto sobrevive.

## 2. kennethbicocchi/oculus-go-revival  (https://github.com/kennethbicocchi/oculus-go-revival)

**Que es**: otra revivida del Go centrada en SELinux manejable, autostart nativo y
**GoVR**: usar el Go como visor PC-VR cableado en Linux (ALVR, SteamVR, video
360/180, teclado del PC en tiempo real).

**Que incorporar**:
- `patches/init.oculus.properties.rc` + `patches/autostart-block.sh` (prioridad MEDIA):
  autostart como servicio init propio (`seclabel u:r:shell:s0`, unica combinacion
  valida) en vez de Magisk `service.d`. Incluye advertencias reales: no usar
  `LD_LIBRARY_PATH`, no redirigir salida a `/data/local/tmp` desde el dominio shell.
- `scripts/sysmod.sh`: relabel SELinux al tocar `/system`.
- `govr/` (prioridad BAJA aqui): requiere PC Linux; esta PC es Windows.
- **Advertencia**: segun su README, la app moderna Meta Horizon puede **wipear**
  un headset desbloqueado al emparejar.

## 3. dorssel/usbipd-win  (https://github.com/dorssel/usbipd-win/releases)

USB por red para WSL2/hipervisores (v5.3.0). **Necesario solo si** se corre el
`deploy.sh` de open-pacific dentro de WSL2 en esta PC Windows, porque WSL2 no ve el
USB del Go sin esto (`usbipd attach --wsl --busid ID`). No hace falta para nuestro
flujo adb/fastboot nativo en Windows.

## 4. Drivers ADB de Oculus (Meta)

https://developers.meta.com/vr/downloads/package/oculus-adb-drivers/
Ya instalados en esta PC (los archivos archivados que se usaron para el driver
firmado por Oculus VR). Referencia para reinstalar en otra PC.

## 5. Oculus Go SW Unlock (Meta)

https://developers.meta.com/vr/downloads/package/oculus-go-sw-unlock/
Version 1.0 (18-oct-2021). ZIP oficial con el firmware stock desbloqueado y
instrucciones. Es la fuente que necesita `deploy.sh` de open-pacific. No se
redistribuye en este repositorio (binarios de Meta).
