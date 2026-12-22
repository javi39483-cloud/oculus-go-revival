#!/system/bin/sh
# Autostart: arranca el launcher TV dentro de un panel mono de VrShell
# y deja corriendo el vigia que mueve las apps 2D al panel.
LOG=/data/local/tmp/autostart.log
echo "$(date) autostart panel inicio" >> "$LOG" 2>/dev/null

for i in $(seq 1 120); do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2
done
sleep 20

# asegurar pantalla encendida
am broadcast -a com.oculus.vrpowermanager.prox_close >/dev/null 2>&1

# mantener vivo el stack 1 (evita el crash del ActivityManager al lanzar apps)
if am stack list 2>/dev/null | grep -q "Stack id=1 "; then
  am start --stack 1 -n com.pacific.controls/.KeeperActivity >/dev/null 2>&1
fi

sh /data/adb/scripts/panel_open.sh com.leanbitlab.ltvL >> "$LOG" 2>&1

# Reforzar que el launcher quede arriba aunque otra app restaurada se abra tarde
for i in 1 2 3; do
  sleep 15
  CST=$(dumpsys activity activities 2>/dev/null | grep -o 'VirtualActivityContainer{[0-9]*' | head -1 | sed 's/[^0-9]//g')
  [ -z "$CST" ] && continue
  TOP=$(am stack list 2>/dev/null | awk -v id="$CST" '$0 ~ "Stack id=" id " " {f=1; next} /^Stack id=/ {f=0} f && /taskId=/ {t=$0} END {print t}')
  case "$TOP" in
    *com.leanbitlab.ltvL*) echo "$(date) launcher ya al frente (paso $i)" >> "$LOG" ;;
    *) am start --stack "$CST" -n com.leanbitlab.ltvL/.MainActivity >/dev/null 2>&1; echo "$(date) re-frente launcher (paso $i)" >> "$LOG" ;;
  esac
done

# daemon: mantiene el panel fijo y mueve apps 2D al panel
nohup sh /data/adb/scripts/panel_daemon.sh >/dev/null 2>&1 &

echo "$(date) autostart panel fin" >> "$LOG" 2>/dev/null
