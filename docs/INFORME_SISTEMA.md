# Oculus Go (Pacific) - AnÃ¡lisis completo del sistema y plan de "sistema nuevo"

Fecha: 2026-12-18 Â· Dispositivo: `<SERIAL>` Â· Carpeta de trabajo: `C:\Users\Compras Publicas\oculus-go-rebuild`

---

## 1. Resumen ejecutivo

- Las gafas son un **Oculus Go (codename `pacific`, fabricante Oculus/Meta)** con **Android 7.1.1 (API 25)**, kernel **Qualcomm msm8996 3.18.31**, SoC Snapdragon 821, 3 GB de RAM y 64 GB de almacenamiento.
- El **bootloader estÃ¡ desbloqueado** (`ro.boot.flash.locked=0`, estado de verificaciÃ³n "orange") y el equipo tiene **root con Magisk 30.7**.
- El sistema que corre **no es el stock**: es **OpenPacific** (proyecto open source que revive la Home de Oculus offline) sobre el firmware oficial desbloqueado de Meta, con apps extra (launcher TV, Aptoide TV, F-Droid, RetroArch, ALVR, emuladores, etc.).
- **No existe ninguna versiÃ³n moderna de Android para este equipo**: no hay ROM Android 8+ pÃºblica, ni LineageOS funcional (solo un device tree 14.1 abandonado), ni soporte Treble. La vÃ­a realista de "sistema nuevo" es **modernizar el Android 7.1.1 existente** (root, launcher, apps, ajustes, imagen personalizada), no saltar de versiÃ³n de Android.
- Se respaldaron **todas las particiones** del equipo salvo `userdata` antes de tocar nada.

---

## 2. Hardware

| Componente | Dato medido |
|---|---|
| Modelo | Oculus Go (`vr_pacific`, modelo `Pacific`) |
| SoC | Qualcomm APQ8096pro (familia Snapdragon 821), CPU 4 nÃºcleos Kryo (ARMv8-A, aarch64) |
| Frecuencias observadas | 2 nÃºcleos hasta ~2.34 GHz, 2 nÃºcleos hasta ~0.98 GHz |
| RAM | 3 GB (â‰ˆ2.7 GB visibles; lÃ­mite de memoria para apps Oculus: 800 MB) |
| Almacenamiento | 64 GB UFS (~52 GB Ãºtiles en `/data`) |
| Pantalla | BOE 2K, 2560Ã—1440, 72 Hz, LCD rÃ¡pido, DSI dividido (panel `THGAF4G9N4LBAIRB`) |
| GPU | Adreno 530 |
| Tracking | Solo 3DoF (sin seguimiento posicional); controlador 3DoF `pacific_mp` (firmware 2.7.1) |
| BaterÃ­a | Li-ion, 53% al momento del anÃ¡lisis |

## 3. Software de fÃ¡brica (base)

| Dato | Valor |
|---|---|
| Android | 7.1.1 (API 25), `NGI77B` |
| Build | `user-20480400000200000` (firmware 18.0.0.x, Ãºltima versiÃ³n de Meta para el Go) |
| Parche de seguridad | **2018-11-05** (el equipo no recibe parches desde entonces) |
| Kernel | Linux 3.18.31-perf `#1 SMP PREEMPT` compilado 2021-10-05, aarch64 |
| Bootloader | `lk-20008400174500000`, **desbloqueado**, A/B por slots |
| Selinux | Enforcing |
| VrApi / API Oculus | `ro.ovr.os.api.version=48`, VrShell 18.0.0.922.517 |
| dm-verity | `veritymode=enforcing` (el boot de OpenPacific quita el flag de verificaciÃ³n del fstab) |

## 4. Estado actual del equipo (lo que corre hoy)

- **OpenPacific** (Poket-Jony/open-pacific, MIT) en el slot `_b`: system parcheado + boot parcheado con Magisk; el slot `_a` queda con el stock desbloqueado como respaldo.
- **Magisk 30.7** con Zygisk; `adb shell su` â†’ uid 0. El entorno se auto-repara en cada boot desde `/system/etc/openpacific/magisk-setup.sh` (sirve incluso tras un factory reset).
- **Launcher TV** `com.leanbitlab.ltvL` (v2026.12.17) con autostart vÃ­a `/data/adb/service.d/90-autostart-launcher.sh`; resoluciÃ³n de render fijada en 1536Ã—1536 (`debug.oculus.textureWidth/Height`).
- Apps de terceros instaladas: Aptoide TV, F-Droid, RetroArch, ALVR (VR remoto para PC), Netflix VR, Disney+, Gear Boy, Virtual Boy Go, MoonwalkVR, Key Mapper, Magisk, launcher TV.
- Paquetes de sistema Oculus: 110 en total, entre ellos VrShell, Horizon, OCMS, Home, SystemUX, SystemDriver, Updater, UserServer2, CompanionServer, TrackingService, etc.

## 5. Particiones y arranque

- Esquema **A/B** (slots `_a`/`_b`, activo `_b`), `ro.build.ab_update=true`, `system_root_image=true`.
- `/system` vive en `system_a`/`system_b` (~1.8 GB cada uno); `boot` 64 MB por slot; `userdata` 56 GB.
- El "vendor" **no es una particiÃ³n**: `vendor` estÃ¡ dentro de `/system` (no hay `/vendor` separado ni soporte Treble).
- Cadena de arranque Qualcomm completa con ABL (`aboot_a/b`), `xbl_a/b` en LUNs separados, `tz`, `hyp`, `rpm`, `keymaster`, `cmnlib`, `devcfg`, `pmic`, `ovrtz`, etc.
- El bootloader permite arrancar desde cualquiera de los dos slots, lo que es la red de seguridad del proyecto.

## 6. Seguridad - lectura honesta

- Bootloader desbloqueado + verificaciÃ³n debilitada por OpenPacific (las firmas de paquetes se aceptan en conjunto): **el equipo ya no separa apps por firma**.
- Sin parches de seguridad desde 2018 (Android 7.1.1). Muchas vulnerabilidades conocidas sin corregir.
- RecomendaciÃ³n: no iniciar sesiÃ³n en cuentas sensibles (banca, correo principal, Google/Meta personal). Usarlo como dispositivo de medios/VR retro/experimentos.

## 7. Ecosistema existente para el Go (lo que ofrece la comunidad)

| Proyecto | QuÃ© es | Estado |
|---|---|---|
| **OpenPacific** (Poket-Jony) | Home offline, root Magisk, imagen system parcheada; base del sistema actual | Verificado en dispositivo |
| **PacificLifeROM** (AkunDiscoRemake) | MÃ³dulos XR sobre el pipeline de OpenPacific (performance, sideload, desktop 2D, store) | Parcial, sigue en 7.1.1 |
| **LineageOS device tree** (WolfLink115, rama `cm-14.1`) | Device tree para LineageOS 14.1 (Android 7.1.2) | Abandonado ("headset frito"), sin ROM publicada |
| **ALVR** (polygraphene) | Streaming VR de PC al Go | Funcional (ya instalado) |
| **SideQuest** | Instalador de APKs para el Go | Alternativa a Aptoide/F-Droid |
| **romdump** (WolfLink115) | Dump de referencia del sistema stock | Ãštil como base de comparaciÃ³n |

**No existe**: ROM Android 8+, LineageOS compilada, TWRP publicada, GSI compatible, ni port de Android moderno.

## 8. Â¿Se puede instalar un Android mÃ¡s nuevo? (anÃ¡lisis con evidencia)

| OpciÃ³n | Â¿Existe? | Por quÃ© |
|---|---|---|
| ActualizaciÃ³n oficial | No | Meta discontinuÃ³ el Go; Ãºltimo firmware 18.x (2021) |
| Custom ROM Android 8+ | No | Sin proyecto pÃºblico; kernel 3.18 viejo; HALs propietarios (VrApi, tracker, display split-DSI) |
| GSI / Treble | No | El equipo es pre-Treble: no hay particiÃ³n `/vendor` ni VNDK; una GSI no arranca |
| LineageOS 14.1 | Solo device tree | Abandonado; requerirÃ­a compilar y portar drivers de pantalla/sensores |
| Linux / postmarketOS | No viable hoy | msm8996 tiene soporte mainline parcial en otros equipos, pero el panel BOE split-DSI y los sensores del Go no existen en mainline |
| Android moderno dentro de una VM | Irreal en 3 GB RAM / SD821 | Sin aceleraciÃ³n Ãºtil para VR |

**ConclusiÃ³n**: la "versiÃ³n mÃ¡s actual de Android" que se puede correr de forma realista en este hardware es **7.1.2 si algÃºn dÃ­a se retoma LineageOS 14.1**, o quedarse en 7.1.1. Ninguna opciÃ³n prÃ¡ctica supera a la actual.

## 9. QuÃ© significa entonces "armar un sistema nuevo" (opciones reales)

### OpciÃ³n A - OpenPacific "remasterizado" (recomendada, seguro y reversible)
Partir del sistema actual y empaquetar todo lo que hoy vive en `/data` dentro de la imagen de sistema:
- Launcher y autostart dentro de `/system` (sobrevive a factory reset).
- Ajustes de rendimiento/resoluciÃ³n en la imagen.
- Apps curadas (F-Droid, RetroArch, ALVR, emuladores) preinstaladas.
- Limpieza de servicios Oculus muertos.
- Imagen final `system_b` nueva, flasheable, verificable.

### OpciÃ³n B - PersonalizaciÃ³n profunda en vivo (sin reflashear)
Ajustes por root: gobernadores de CPU/GPU, resoluciÃ³n de render, DPI, animaciones, hosts, desbloqueo de apps, widgets del launcher, etc. Reversible y rÃ¡pido.

### OpciÃ³n C - Repurposing
- **PC VR**: ALVR ya instalado â†’ jugar SteamVR desde la PC.
- **Media player / TV**: launcher TV + Aptoide + Netflix VR + Disney+.
- **Retro**: RetroArch + emuladores ya instalados.

### OpciÃ³n D - Desarrollo de ROM propio (meses, alto riesgo)
Retomar el device tree `cm-14.1`, compilar LineageOS 14.1, portar los HALs de Oculus (VrApi/tracker/panel). No garantiza nada y requiere kernel source de Qualcomm msm8996.

## 9.bis Resultados verificados de esta sesiÃ³n (addendum)

- **Backup completo**: 48 particiones verificadas por tamaÃ±o (2.87 GB), incluida `system_b` completa. En `backup\images\backup`.
- **Apps nuevas instaladas y funcionando**: VLC 3.7.1, Kodi 21.3 (Omega), NewPipe 0.29.3 y **Firefox 128.0.3**.
  - Firefox 162 (Ãºltima) **no se puede instalar**: exige Android 8.0 (API 26) y el Go es API 25. Firefox 128 sÃ­ arranca.
  - VLC verificado corriendo (`pidof` = proceso vivo).
- **Autostart del launcher reparado**: el script original no dejaba el launcher al frente tras un reinicio (VrShell recuperaba el foco). Nueva versiÃ³n con reintentos y verificaciÃ³n en `/data/adb/service.d/90-autostart-launcher.sh` (original guardado como `.orig`), log en `/data/local/tmp/autostart.log`.
- **Prueba de reinicio completa**: reboot real â†’ boot completo â†’ root (`su`) OK â†’ resoluciÃ³n 1536 OK â†’ slot `_b` â†’ **launcher TV en primer plano** verificado.

### Addendum 2 (WiFi y apps)
- **WiFi conectado a `<WIFI-SSID>`** (hotspot del PC del usuario, 5 GHz, 433 Mbps, IP 192.168.137.35). Configurado agregando la red a `/data/misc/wifi/wpa_supplicant.conf` (backup del original en `backup\wpa_supplicant.conf.bak`) y recargando el WiFi. Si el PC se apaga, las gafas pierden internet.
- **`wiwyxuper` diagnosticado**: el error "se ha producido un error" era por falta de red (`UnknownHostException` en todos sus pedidos). Tras conectar el WiFi, el catÃ¡logo y los eventos cargan correctamente.
- **Firefox**: la versiÃ³n 162 exige API 26; quedÃ³ instalada la 128.0.3 (compatible con API 25).
- **Autostart del launcher TV**: desactivado por decisiÃ³n durante las pruebas (`/data/adb/service.d/90-autostart-launcher.sh.disabled`). Para reactivarlo: renombrar a `.sh` y reiniciar.
- **Home del sistema**: restaurada a `com.leanbitlab.ltvL`.

## 9.ter Apps 2D en VR: por quÃ© se ven partidas (mitad por ojo) e investigaciÃ³n de hoy

**SÃ­ntoma**: el launcher TV (y apps 2D comunes) se ven con la mitad de la imagen en cada ojo y sin puntero.

**Causa medida**:
- Una app 2D normal corre a pantalla completa en el display 0 (2560Ã—1440, stack 1) y VrShell queda detenido. La pantalla fÃ­sica es un Ãºnico panel de 2560 px compartido por los dos ojos â†’ el ojo izquierdo ve la mitad izquierda de la app y el derecho la mitad derecha. No es un emulador "2Dâ†’3D": es scanout directo sin mapeo mono.
- El modo correcto existe: paneles de VrShell (`AndroidPanelLayer`), donde la textura se mapea **mono** a ambos ojos (`stereo:0`) y el puntero lo dibuja el shell.

**Lo que probÃ© hoy** (con logs reales):
1. `am start` de VLC â†’ tarea fullscreen en stack 1, sin contenedor â†’ modo crudo partido.
2. Broadcast `com.oculus.vrshell.intent.action.LAUNCH` con `intent_pkg`/`intent_data` de VLC â†’ VrShell lo **rechaza**: solo acepta componentes `PanelService` vÃ¡lidos ("Specified component is not a valid panel service launch intent").
3. DescompilÃ© `VrDesktopPanelApp` (odex â†’ dex â†’ smali con baksmali) y encontrÃ© su protocolo: `LaunchConfiguration.create()` espera un `uri` tipo `vrdesktop://paquete/actividad` y parÃ¡metros de entorno (`panelWidth`, `panelHeight`, `panelShape`, `panelDensity`, `keyboardPosition`). Lanzado a mano por broadcast crashea (NPE, no llega el `uri`) â†’ ese flujo lo arma VrShell internamente, no se puede disparar desde afuera.
4. Confirmado: `VrDesktopPanelApp` sÃ­ hospeda activities en un VirtualDisplay (se observÃ³ F-Droid embebido a 720Ã—540 dentro de un contenedor de VrShell), pero solo cuando VrShell decide lanzarlo.

**ConclusiÃ³n**: que una app 2D arbitraria (launcher incluido) se vea como panel mono requiere o parchear el flujo interno de VrShell, o construir un panel host privilegiado propio (como el `desktophost` de PacificLifeROM). Ambas son ingenierÃ­a de varios ciclos con riesgo de romper el shell, no un ajuste.

## 9.quater Resultado del test de biblioteca (apps 2D desde la Home)

Con `wiwyxuper` abierto desde la biblioteca de la Home se confirmÃ³ en logs:

- VrShell **sÃ­** lo lanza dentro del display virtual del panel (log: `START ... cmp=com.xuper.wiwyxuper/.FireTvLauncher ... on display 17`).
- Pero la app es un **launcher** (`HOME`): al abrir su `HomeActivity` con `NEW_TASK`, en Android 7 la actividad termina en el **display 0** (limitaciÃ³n conocida de displays virtuales en 7.x). Escapa del panel y queda en modo crudo â†’ partida por ojo.
- `am stack list` mostrÃ³: Stack 1 (display 0) con las tareas 2D, Stack 0 con VrShell, y Stack 5 (720Ã—540, el contenedor del panel) **vacÃ­o**.
- ConclusiÃ³n: el mecanismo de panel funciona para apps que se quedan quietas en una sola actividad, pero cualquier app que lance otra actividad (launchers, reproductores con pantalla propia, etc.) se escapa al display principal. Corregirlo de raÃ­z requiere parchear el framework (forzar que los lanzamientos desde displays virtuales queden en ese display) - no es un ajuste de adb.

## 9.quinquies Modo estÃ¡ndar final: launcher TV dentro de panel VrShell

ConfiguraciÃ³n dejada como estÃ¡ndar (persistente, sobrevive reinicios):

- `/data/adb/service.d/90-autostart-panel.sh` â†’ al arrancar abre el launcher TV dentro de un panel mono de VrShell (1280Ã—720) y relanza el vigÃ­a.
- `/data/adb/scripts/panel_open.sh <paquete>` â†’ abre cualquier app en el panel (host `VrDesktopPanelApp` con `uri=vrdesktop://...`, mueve la tarea al contenedor y la trae al frente).
- `/data/adb/scripts/panel_watch.sh` â†’ vigÃ­a que mueve al panel cualquier app 2D que escape a la capa cruda (Stack 1).
- La barra de menÃº de Oculus NO se puede deshabilitar: VrShell aborta (SIGABRT) si su servicio `AnytimeUIAndroidPanelService` no estÃ¡. Se dejÃ³ habilitada.
- `COMPRASPUBLICASEC 0.3.10` (ec.compraspublicasec.app) no corre en Android 7.1.1: `ClassNotFoundException: java.lang.BootstrapMethodError` (APK compilada para Android 8+).

## 9.sexies ConfiguraciÃ³n final estable (2026-12-18)

- Arranque â†’ panel VR de VrShell (1280Ã—720) con el launcher TV **ltvL** al frente; daemon `panel_daemon.sh` lo mantiene y mueve las apps 2D al panel.
- **Home** ya no desmonta el panel ni cierra la app: se deshabilitaron `com.oculus.vrshell.home/ExploreService` y `.../LibraryService` (la Home clÃ¡sica de Oculus). La barra `AnytimeUI` de SystemUX sigue activa porque VrShell no arranca sin ella.
- Verificado tras reinicio: panel presente antes y despuÃ©s de apretar Home.
- PrecauciÃ³n: en este firmware, **mantener apretado el botÃ³n de encendido** puede crashear el proceso del sistema (bug pre-existente en el diÃ¡logo de apagado, `addAppToken: invalid stackId=1`). Un toque corto (dormir/despertar) es seguro.

## 10. Lo que ya se hizo en esta sesiÃ³n

1. DiagnÃ³stico USB: el Go estaba en modo **bootloader**; Windows no tenÃ­a driver (cÃ³digo 28).
2. InstalaciÃ³n del driver ADB de Oculus (firmado por Oculus VR) con permiso de administrador.
3. `fastboot reboot` â†’ arrancÃ³ Android â†’ `adb` funcionando.
4. Inventario completo: props, kernel, particiones, paquetes, espacio, versiones.
5. **Backup de todas las particiones** (salvo `userdata`) en `oculus-go-rebuild\backup\images\backup`, con verificaciÃ³n de tamaÃ±o por particiÃ³n.
6. Parseo del boot image (`boot_b`): kernel 9.7 MB + ramdisk Magisk 14.2 MB descomprimido.
7. InvestigaciÃ³n del ecosistema (GitHub) y del proyecto OpenPacific.

## 11. Plan propuesto por fases

- **Fase 1 (hecho)**: diagnÃ³stico + backup.
- **Fase 2**: imagen "OpenPacific remasterizada" con launcher/apps/ajustes horneados en `/system` (OpciÃ³n A).
- **Fase 3**: ajustes de rendimiento y calidad de vida en vivo (OpciÃ³n B).
- **Fase 4 (opcional)**: explorar LineageOS 14.1 sobre el device tree existente (OpciÃ³n D).
- **Fase 5 (opcional)**: dejarlo como kit PC-VR/media/retro (OpciÃ³n C).

---
*Informe generado automÃ¡ticamente durante la sesiÃ³n de anÃ¡lisis con acceso root real al dispositivo.*

---

## 12. Cierre de fases (2026-12-21)

Estado final verificado en el equipo:

- **Arranque fijo**: tras reinicio, el panel VR abre solo con ltvL al frente (~30 s post-boot), daemon `panel_daemon.sh` vivo, configuraciÃ³n persistente 1920x1080 forma 2 conservada. Verificado con reboot real.
- **Pacific Home** (`com.pacific.home`): fila horizontal estilo Apple TV, fondo ciudad neÃ³n dÃ­a/noche, dock y menÃº con todas las apps instaladas. Ventana visible en el panel (stack 5). Nota: lanzamientos `am start` muy tempranos en una sesiÃ³n pueden fallar con `addAppToken: invalid stackId=1` si aÃºn no existe el stack transitorio 1; tras el primer lanzamiento plano funciona. El screencap/`uiautomator` no ven el contenido del panel (VrShell compone por fuera del framebuffer).
- **Panel Controls** (`com.pacific.controls`): tamaÃ±o %, formas vÃ¡lidas 1/2/3 (5/6 bloqueadas en UI y scripts), Aplicar y Reubicar. Incluye KeeperActivity para el stack 1.
- **Entorno visual**: activo `file:///sdcard/Environments/cube_gl.ktx` (clave `environment_selected` en `/data/oculus/settings/user0.db`). AuditorÃ­a en PC: las 12 aristas del cubo son continuas (error 0.4-2.2); la primera versiÃ³n de caras tenÃ­a 6 aristas rotas. MD5 en equipo = MD5 en PC.
- **Retro**: RetroArch 1.22.2 + cores fceumm/gambatte/genesis_plus_gx/snes9x/pcsx_rearmed; carpetas `/sdcard/RetroArch/{roms,saves,states,system}`. Las ROMs y el gamepad Bluetooth los aporta el usuario.
- **Streaming**: Netflix cerrado en API 25 (Ãºltimo build minSdk 24 sin evidencia de aceptaciÃ³n; app VR muerta desde 2024). Disney+ tiene candidato real (26.23.1 universal Android 6.0+, minSdk 23) pero su descarga quedÃ³ bloqueada desde esta PC (Cloudflare bloquea la IP en APKMirror; APKPure exige Turnstile; el `vending` del Go es el stub de Oculus TV, no Google Play). Ruta manual documentada en `FASE6_STREAMING.md`.
- **Recentrado en cualquier direcciÃ³n**: confirmado como cÃ³digo nativo de VrShell; no parcheable desde Java/adb. Queda como proyecto de ingenierÃ­a inversa nativa.
- **PublicaciÃ³n**: repositorio pÃºblico `oculus-go-revival` con scripts, fuentes y docs sanitizados (sin serial ni credenciales WiFi).

## 13. Addendum (2026-12-22)

- **Regreso desde la prueba de LineageOS**: userdata habÃ­a sido formateada; restauraciÃ³n completa desde el punto de retorno (system_b+boot_b flasheados y verificados, tar de datos y SD, 24 APKs, chown por UID actual + restorecon). El wizard de setup apareciÃ³ en el primer arranque; con la DB de settings restaurada, el segundo arranque fue directo al panel. Verificado: marcadores 1920x1080/2, entorno cube_gl.ktx, WiFi y apps restauradas.
- **Daemon v3.1 (fix AtrÃ¡sâ†’Recents)**: cuando la app al frente del panel se cierra (AtrÃ¡s), el daemon pone ltvL al frente y pide a VrShell mostrar el panel (movetask + broadcast prox_close/LAUNCH con timeouts), en vez de dejar Recents encima. Si el panel queda vacÃ­o del todo, recrea el panel con la secuencia del arranque y reintenta cada ~60 s. Probado 2 veces con Kodi: log `app al frente cerrada -> launcher al frente` y panel final solo con ltvL. md5 del script v3.1: 93709cbb.
- **Kodi + TV legal en espaÃ±ol latino**: desde el repo oficial de Kodi se instalaron Pluto TV 1.6.2 y RTVE 1.0.0 con sus 14 dependencias oficiales y el idioma `resource.language.es_mx`; Kodi los registrÃ³ en su base (Addons33.db). Los binarios PVR/inputstream los descarga Kodi solo para ARM al activarlos en su GUI. No se instalaron addons pirata ni listas ilegales.
- **Punto de retorno 2026-12-22**: recaptura completa (`data.tgz` 42e94eca, `appdata.tgz` 2af3078e, `sdcard-full.tgz` 6c364072) verificada entrada por entrada; supersede al del 21/12, que se conserva.
