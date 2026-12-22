# Fase 6 - Streaming en API 25 (Oculus Go)

Investigado 2026-12-21. Fuentes: APKMirror, Netflix Help, UploadVR, Disney Help.

## Netflix: NO viable en API 25
- Último build con minSdk 24: `com.netflix.mediaclient` 8.143.5 (21-feb-2025). Desde 9.x exige API 28.
- Netflix corta versiones viejas del lado servidor (error R39-1 documentado). Sin evidencia de que 8.143.x siga aceptado.
- `com.netflix.android_vr` (la de Go/Quest original): playback roto desde jul-2024 (UploadVR). Cerrado.
- Netflix Help advierte que OS modificados/root pueden no poder usar la app.

## Disney+: candidato único, funcionamiento en Go dudoso
- `com.disney.disneyplus` 26.23.1+rc1-2026.12.17, variante **universal Android 6.0+ (minSdk 23)**, bundle de 35.46 MB, base + 32 splits, incluye armeabi-v7a.
- Es build corriente (19-dic-2026): el servidor debería aceptarlo en un Android normal. En el Go quedan dudas: bundle, servicios Google/Widevine del firmware, Play Integrity, UI móvil en panel 2D.
- NO instalar: variante solo-arm64, Disney+ Android TV/Fire TV (exigen Android TV), versiones 2.x/3.x históricas.
- Descarga: la IP de esta PC está bloqueada por Cloudflare en APKMirror y APKPure pone Turnstile (no se resuelven captchas por programa). Vía limpia pendiente: Play Store en el propio equipo (entrega splits correctos para arm32 solo).

## Fallbacks legítimos vigentes en API 25
- VLC 3.7.0 armeabi-v7a desde videolan.org (oficial).
- Kodi 21.3 Omega ARMV7A 32-bit desde kodi.tv (oficial). Ya instalados en el equipo.
- YouTube: último minapi-23 = 17.27.36 (2022), riesgo alto de pantalla "actualiza la app".
- Firefox: 143 es la última para Android 7 (desde 144 exige Android 8). Instalado 128.0.3.

## Conclusión
Netflix se da por cerrado en API 25. Disney+ solo se prueba con la 26.23.1 universal minSdk 23, reversible, sin entregar credenciales a terceros.

Intento de descarga (2026-12-21): bloqueado desde esta PC. APKMirror devuelve "Sorry, you have been blocked" (Cloudflare) a esta IP incluso con navegador real; APKPure exige resolver un Turnstile (no se resuelven captchas por programa); el `com.android.vending` del Go es el stub 0.3.x de Oculus TV (no Google Play) y el intent `market://` resuelve a `VrResolverActivity`. Uptodown no expone la global `com.disney.disneyplus` (su slug público es la variante SEA `com.disneyplus.ph`).

Ruta manual para completar la prueba: en cualquier navegador normal abrir
https://www.apkmirror.com/apk/disney/disney/disney-26-23-1rc1-2026-12-17-release/disney-26-23-1rc1-2026-12-17-android-apk-download/
(variante universal Android 6.0+) y descargar el bundle `.apkm`. Con el archivo en la PC se instalan base + splits correctos para arm32 con `adb install-multiple`. El funcionamiento en el Go sigue sin probar (Widevine/Play Integrity/UI móvil).
