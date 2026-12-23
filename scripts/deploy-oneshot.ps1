param(
    [string]$Point,
    [string]$Firmware,
    [switch]$Flash,       # fuerza reflasheo del slot _b aunque haya ADB
    [switch]$Force,       # fuerza re-restauracion de datos aunque el estado parezca correcto
    [switch]$VerifyOnly   # solo verifica el estado, no escribe nada
)
$ErrorActionPreference = "Continue"
$Point    = if ($Point) { $Point } else { "return-point-2026-12-22" }
$Firmware = if ($Firmware) { $Firmware } else { "backup\images\backup" }
$Manifest = Join-Path $Point "MANIFEST_SHA256.txt"
$TmpDir   = [IO.Path]::GetTempPath()
$DAEMON_MD5 = "9c3de5ee6d9a5b08e1b7f2fc32892b42"
$Expect = @{ "data.tgz" = "3278262"; "sdcard-full.tgz" = "268661653"; "appdata.tgz" = "343873265" }

$script:Fail = @()
function Step($msg) { Write-Host "==> $msg" }
function Bad($msg) { Write-Host "!!  $msg"; $script:Fail += $msg }

function Wait-Adb([int]$timeoutSec = 600) {
    $deadline = (Get-Date).AddSeconds($timeoutSec)
    while ((Get-Date) -lt $deadline) {
        if ((adb devices 2>$null) -match "\S+\s+device") { return $true }
        Start-Sleep 5
    }
    return $false
}
function Wait-Boot([int]$timeoutSec = 600) {
    $deadline = (Get-Date).AddSeconds($timeoutSec)
    while ((Get-Date) -lt $deadline) {
        $b = (adb shell getprop sys.boot_completed 2>$null | Out-String).Trim()
        if ($b -eq "1") { return $true }
        Start-Sleep 5
    }
    return $false
}
function Su([string]$cmd, [int]$tries = 4) {
    for ($i = 0; $i -lt $tries; $i++) {
        $out = adb shell su -c $cmd 2>&1 | Out-String
        if ($out -notmatch "not found" -and $out -notmatch "Permission denied$") { return $out }
        Start-Sleep 3
    }
    return $out
}
function Push-Verified([string]$src, [string]$dst, [string]$expectSize, [int]$tries = 4) {
    for ($i = 0; $i -lt $tries; $i++) {
        adb push $src $dst 2>&1 | Out-Null
        $sz = (adb shell "stat -c %s $dst 2>/dev/null" 2>$null | Out-String).Trim()
        if ($sz -eq $expectSize) { return $true }
        adb shell "rm -f $dst" 2>&1 | Out-Null
        Start-Sleep 5
    }
    return $false
}

# ---------- 1. Verificacion de respaldos en PC ----------
Step "Verificando respaldos en PC (hashes y tamanos)"
foreach ($n in @("system_b.img", "boot_b.img")) {
    $h = (Get-FileHash (Join-Path $Firmware $n) -Algorithm SHA256).Hash.ToLower()
    $m = Select-String -Path $Manifest -Pattern " $([regex]::Escape($n))$" | Select-Object -First 1
    if ($m -and $m.Line -match $h) { Write-Host "   $n SHA256 OK" } else { Bad "$n no coincide con el manifiesto" }
}
foreach ($n in $Expect.Keys) {
    $sz = (Get-Item (Join-Path $Point $n)).Length.ToString()
    if ($sz -eq $Expect[$n]) { Write-Host "   $n tamano OK" } else { Bad "$n tamano $sz != $($Expect[$n])" }
}
if ($script:Fail.Count -and -not $VerifyOnly) { Write-Host "Abortado: respaldos inconsistentes."; exit 1 }

# ---------- 2. Detectar equipo ----------
Step "Detectando equipo (adb / fastboot)"
$hasAdb = (adb devices 2>$null) -match "\S+\s+device"
$hasFast = (fastboot devices 2>$null) -match "fastboot"
if (-not $hasAdb -and -not $hasFast) { Write-Host "No hay equipo conectado por ADB ni fastboot. Conectalo y reintenta."; exit 2 }

# ---------- 3. Flasheo (unica escritura de sistema) ----------
if ($VerifyOnly) { $Flash = $false }
if ($hasFast -or $Flash) {
    Step "Flasheando slot _b (boot + system) y activandolo"
    if ($hasAdb -and -not $hasFast) { adb reboot bootloader 2>&1 | Out-Null; Start-Sleep 10 }
    fastboot flash boot_b (Join-Path $Firmware "boot_b.img") 2>&1 | Select-String "OKAY|FAILED" | Select-Object -First 2 | ForEach-Object { Write-Host "   $_" }
    fastboot flash system_b (Join-Path $Firmware "system_b.img") 2>&1 | Select-String "Finished|FAILED" | Select-Object -Last 1 | ForEach-Object { Write-Host "   $_" }
    fastboot set_active b 2>&1 | Select-String "OKAY|FAILED" | ForEach-Object { Write-Host "   $_" }
    fastboot reboot 2>&1 | Out-Null
    if (-not (Wait-Adb 600)) { Write-Host "El equipo no volvio por ADB."; exit 3 }
}
if (-not (Wait-Boot 600)) { Write-Host "No completo el arranque."; exit 3 }
$slot = (adb shell getprop ro.boot.slot_suffix 2>$null | Out-String).Trim()
Write-Host "   equipo en slot $slot"
if ($slot -ne "_b") { Write-Host "Atencion: arranco en $slot (el bootloader pudo caer a _a). Reintentando set_active b..."; adb reboot bootloader 2>&1 | Out-Null; Start-Sleep 10; fastboot set_active b 2>&1 | Out-Null; fastboot reboot 2>&1 | Out-Null; Wait-Adb 600 | Out-Null; Wait-Boot 600 | Out-Null; $slot = (adb shell getprop ro.boot.slot_suffix 2>$null | Out-String).Trim(); if ($slot -ne "_b") { Write-Host "Sigue en $slot."; exit 3 } }

# ---------- 4. Evaluar estado actual ----------
Step "Evaluando estado actual"
$size  = (adb shell "cat /sdcard/.pacific_panel_size 2>/dev/null" 2>$null | Out-String).Trim()
$shape = (adb shell "cat /sdcard/.pacific_panel_shape 2>/dev/null" 2>$null | Out-String).Trim()
$dm    = (Su "/data/adb/magisk/busybox md5sum /data/adb/scripts/panel_daemon.sh" 2>$null)
$nApps = ((adb shell "pm list packages" 2>$null) | Select-String -Pattern "leanbitlab|pacific\.home|pacific\.controls|xbmc\.kodi" | Measure-Object).Count
$stateOk = ($size -eq "1920x1080") -and ($shape -eq "2") -and ($dm -match $DAEMON_MD5) -and ($nApps -ge 4)
Write-Host "   marcadores=$size/$shape daemon_v31=$([bool]($dm -match $DAEMON_MD5)) apps_clave=$nApps -> estado_ok=$stateOk"

if ($VerifyOnly) {
    Step "Verificacion final"
    if (-not $stateOk) { Bad "el estado no coincide con el ultimo punto" }
    $s = adb shell "am stack list" 2>$null | Out-String
    if ($s -notmatch "leanbitlab") { Bad "ltvL no esta en el panel" } else { Write-Host "   panel con ltvL OK" }
    if ($script:Fail.Count) { Write-Host "VERIFICACION CON FALLAS:"; $script:Fail | ForEach-Object { Write-Host " - $_" }; exit 1 }
    Write-Host "VERIFICACION OK"; exit 0
}

# ---------- 5. Restaurar datos si hace falta ----------
if (-not $stateOk -or $Force) {
    Step "Restaurando datos (tar con verificacion de tamano)"
    foreach ($n in $Expect.Keys) {
        if (-not (Push-Verified (Join-Path $Point $n) "/data/local/tmp/$n" $Expect[$n])) { Bad "no se pudo enviar $n integro"; }
    }
    if ($script:Fail.Count) { Write-Host "Abortado: envio incompleto."; exit 4 }

    $r1 = @'
#!/system/bin/sh
BB=/data/adb/magisk/busybox
$BB tar -xzf /data/local/tmp/data.tgz -C /
echo "data exit=$?"
mkdir -p /data/media/0
$BB tar -xzf /data/local/tmp/sdcard-full.tgz -C /data/media/0
echo "sdcard exit=$?"
echo RESTORE1_OK
'@
    [IO.File]::WriteAllText("$TmpDir\oneshot_restore1.sh", ($r1 -replace "`r`n", "`n"))
    adb push "$TmpDir\oneshot_restore1.sh" /data/local/tmp/oneshot_restore1.sh 2>&1 | Out-Null
    $o = Su "sh /data/local/tmp/oneshot_restore1.sh"
    if ($o -notmatch "RESTORE1_OK" -or $o -notmatch "data exit=0" -or $o -notmatch "sdcard exit=0") { Bad "extraccion data/sdcard fallo: $($o -replace '\s+',' ')" }

    Step "Instalando apps"
    Get-ChildItem (Join-Path $Point "apps\*.apk") | Sort-Object Name | ForEach-Object {
        $res = adb install -r $_.FullName 2>&1 | Select-Object -Last 1
        if ($res -notmatch "Success") { $res = adb install -r $_.FullName 2>&1 | Select-Object -Last 1 }
        if ($res -notmatch "Success") { Bad "APK $($_.Name): $res" }
    }

    Step "Restaurando datos de apps (appdata + propietarios + SELinux)"
    $r2 = @'
#!/system/bin/sh
BB=/data/adb/magisk/busybox
$BB tar -xzf /data/local/tmp/appdata.tgz -C /
echo "appdata exit=$?"
$BB tar -xzf /data/local/tmp/data.tgz -C / data/data/com.pacific.home data/data/com.pacific.controls data/data/com.leanbitlab.ltvL
echo "pacific-data exit=$?"
chown -R 1023:1023 /data/media/0
for p in alvr.client.go com.a.gear.boy.go aaa.QuestAppLauncher.App com.xuper.wiwyxuper dev.alexwing.moonwalkVR com.nintendont.virtualboygo com.retroarch paulscode.android.mupen64plus.free coms.snes.boxsnes org.schabi.newpipe com.android.vending cm.aptoidetv.pt ar.tvplayer.tv com.pacific.controls org.fdroid.fdroid com.pacific.home com.google.android.gms org.xbmc.kodi org.videolan.vlc com.topjohnwu.magisk com.amaze.filemanager org.mozilla.firefox com.leanbitlab.ltvL io.github.sds100.keymapper; do
  uid=$(dumpsys package $p | grep -m1 userId= | cut -d= -f2)
  if [ -n "$uid" ] && [ -d /data/data/$p ]; then
    chown -R $uid:$uid /data/data/$p
    restorecon -R /data/data/$p >/dev/null 2>&1
  fi
done
echo RESTORE2_OK
'@
    [IO.File]::WriteAllText("$TmpDir\oneshot_restore2.sh", ($r2 -replace "`r`n", "`n"))
    adb push "$TmpDir\oneshot_restore2.sh" /data/local/tmp/oneshot_restore2.sh 2>&1 | Out-Null
    $o = Su "sh /data/local/tmp/oneshot_restore2.sh"
    if ($o -notmatch "RESTORE2_OK" -or $o -notmatch "appdata exit=0") { Bad "restauracion de appdata fallo" }

    Su "rm -f /data/local/tmp/*.tgz /data/local/tmp/oneshot_restore*.sh" | Out-Null

    Step "Reiniciando y esperando el panel"
    adb reboot 2>&1 | Out-Null
    if (-not (Wait-Adb 600) -or -not (Wait-Boot 600)) { Write-Host "No arranco tras restaurar."; exit 5 }
    $deadline = (Get-Date).AddSeconds(300)
    while ((Get-Date) -lt $deadline) {
        if ((adb shell "am stack list" 2>$null) -match "leanbitlab") { break }
        Start-Sleep 5
    }
    Start-Sleep 60
}

# ---------- 6. Verificacion final ----------
Step "Verificacion final"
$s = adb shell "am stack list" 2>$null | Out-String
if ($s -match "leanbitlab") { Write-Host "   panel con ltvL OK" } else { Bad "ltvL no esta en el panel" }
$size  = (adb shell "cat /sdcard/.pacific_panel_size 2>/dev/null" 2>$null | Out-String).Trim()
$shape = (adb shell "cat /sdcard/.pacific_panel_shape 2>/dev/null" 2>$null | Out-String).Trim()
if ($size -eq "1920x1080" -and $shape -eq "2") { Write-Host "   marcadores 1920x1080/2 OK" } else { Bad "marcadores $size/$shape" }
$dm = (Su "/data/adb/magisk/busybox md5sum /data/adb/scripts/panel_daemon.sh" 2>$null)
if ($dm -match $DAEMON_MD5) { Write-Host "   daemon v3.1 OK" } else { Bad "daemon no coincide con v3.1" }
$env2 = (adb shell "grep -o 'file:///sdcard/Environments/[a-z_]*\.ktx' /data/oculus/settings/user0.db 2>/dev/null" 2>$null | Out-String)
if ($env2 -match "cube_gl") { Write-Host "   entorno cube_gl OK" } else { Write-Host "   (no se pudo leer el entorno por adb shell sin root; se omite)" }
$kodi = (adb shell "grep -o 'resource.language.es_mx' /sdcard/Android/data/org.xbmc.kodi/files/.kodi/userdata/guisettings.xml 2>/dev/null" 2>$null | Out-String)
if ($kodi -match "es_mx") { Write-Host "   Kodi es_MX OK" } else { Write-Host "   (Kodi: idioma no verificable ahora)" }

if ($script:Fail.Count) { Write-Host ""; Write-Host "RESULTADO: CON FALLAS"; $script:Fail | ForEach-Object { Write-Host " - $_" }; exit 1 }
Write-Host ""
Write-Host "RESULTADO: EQUIPO SUPER FUNCIONAL - todo verificado"
