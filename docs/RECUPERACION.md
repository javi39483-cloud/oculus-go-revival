# RecuperaciÃ³n - Oculus Go (Pacific)

Todo lo que se tocÃ³ es reversible. Ordenado de lo mÃ¡s suave a lo mÃ¡s profundo.

## 1. Si la UI se rompe o queda en negro
- Mantener apretado el botÃ³n de encendido ~10 s (apagado forzado) y encender de nuevo.
- Si arranca en el panel pero algo no anda: `adb shell am stack list` para ver el estado.
- La tecla inicio queda en VrShell; el panel se reabre solo con el daemon.

## 2. Desactivar el modo panel (volver al arranque clÃ¡sico)
En `/data/adb/service.d/`:
- `90-autostart-panel.sh` â†’ renombrar a `.off` (o borrarlo) y reiniciar.
- `88-adb-tcpip.sh` y `go_res.sh` son de la configuraciÃ³n previa; se pueden dejar.

## 3. Reactivar servicios deshabilitados
```
adb shell 'su -c "pm enable com.oculus.vrshell.home/com.oculus.vrshell.home.ExploreService"'
adb shell 'su -c "pm enable com.oculus.vrshell.home/com.oculus.vrshell.home.LibraryService"'
adb shell 'su -c "pm enable com.oculus.systemux/com.oculus.panelapp.anytimeui.AnytimeUIAndroidPanelService"'
```
Importante: nunca deshabilitar `AnytimeUIAndroidPanelService` - VrShell no arranca sin Ã©l (crash-loop).

## 4. Volver al slot stock (arranque de fÃ¡brica desbloqueado)
El slot `_a` tiene el firmware stock desbloqueado.
```
adb reboot bootloader
fastboot set_active a
fastboot reboot
```
Para volver: `fastboot set_active b; fastboot reboot`.

## 5. Restaurar particiones desde el backup
Backup en `C:\Users\Compras Publicas\oculus-go-rebuild\backup\images\backup`.
Ejemplo (boot):
```
fastboot flash boot_b backup\images\backup\boot_b.img
```
Ojo: `userdata` no se respaldÃ³ (se excluyÃ³ a propÃ³sito).

## 6. Si adb no ve el dispositivo
- Probar otro cable USB de datos / otro puerto (el conector micro-USB del Go es el punto dÃ©bil).
- `adb reconnect offline` suele revivir la conexiÃ³n.
- Driver: "Oculus ADB Interface" (ya instalado en esta PC).
- En bootloader: `fastboot devices` (driver "Oculus Bootloader Interface").

## 7. Apps de la sesiÃ³n
- Instaladas: VLC, Kodi, NewPipe, Firefox 128, HorizonClassic (`aaa.oculusgodotlauncher.app`), Pacific Home (`com.pacific.home`).
- Pacific Home se compila desde `oculus-go-rebuild\pacific-home` (build_app.ps1) con el SDK de `ElCuentaCuentos\android-sdk`.
- Keystore de firma: `pacific-home\pacific-home.jks` (clave local de prueba).

## 8. WiFi
La red guardada actual es el hotspot del PC `<WIFI-SSID>`. Si el PC se apaga, las gafas pierden internet. Config en `/data/misc/wifi/wpa_supplicant.conf` (backup del original en `backup\wpa_supplicant.conf.bak`).
