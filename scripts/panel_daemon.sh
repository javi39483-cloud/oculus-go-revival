#!/system/bin/sh
# panel_daemon.sh - Mantiene el launcher TV fijo en un panel de VrShell.
# 1) Si el panel desaparece (VrShell reinicio, crash), lo reabre.
# 2) Si una app 2D escapa a la capa cruda (Stack 1), la mueve al panel.
LOG=/data/local/tmp/panel_daemon.log
LAST_OPEN=0
LAST_MOVED=""
LAST_MOVED_T=0
WAKE_PREV=""
LAST_RECENTER=0

echo "$(date) daemon inicio" >> "$LOG" 2>/dev/null

while true; do
  sleep 5
  NOW=$(date +%s 2>/dev/null || echo 0)

  # al despertar de suspension: recentrar la vista (con guarda anti-loop)
  WAKE=$(dumpsys power 2>/dev/null | grep -m1 'mWakefulness=' | sed 's/.*mWakefulness=//')
  if [ "$WAKE_PREV" = "Asleep" ] && [ "$WAKE" = "Awake" ]; then
    echo "$(date) despertar -> asegurando panel" >> "$LOG" 2>/dev/null
    if [ $((NOW - LAST_RECENTER)) -ge 30 ]; then
      echo "$(date) recentrado automatico" >> "$LOG" 2>/dev/null
      LAST_RECENTER=$(date +%s 2>/dev/null || echo 0)
      sleep 3
      input keyevent 26
      sleep 4
      input keyevent 26
      sleep 2
    fi
    CST_W=$(dumpsys activity activities 2>/dev/null | grep -o 'VirtualActivityContainer{[0-9]*' | head -1 | sed 's/[^0-9]//g')
    if [ -n "$CST_W" ]; then
      am start --stack "$CST_W" -n com.leanbitlab.ltvL/.MainActivity >/dev/null 2>&1
    fi
  fi
  WAKE_PREV=$WAKE

  # pedido de reubicar pantalla desde el launcher
  if [ -f /sdcard/.pacific_recenter ]; then
    rm -f /sdcard/.pacific_recenter
    echo "$(date) reubicando pantalla" >> "$LOG" 2>/dev/null
    input keyevent 26
    sleep 5
    input keyevent 26
  fi

  # modo recentrar: abre una app normal a pantalla completa (ahi si funciona el boton Oculus)
  if [ -f /sdcard/.pacific_recenter_mode ]; then
    rm -f /sdcard/.pacific_recenter_mode
    echo "$(date) modo recentrar: abriendo app normal" >> "$LOG" 2>/dev/null
    monkey -p com.android.settings -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  fi

  # pedido de redimensionar el panel (acercar/alejar)
  if [ -f /sdcard/.pacific_panel_resize ]; then
    rm -f /sdcard/.pacific_panel_resize
    SZ=$(cat /sdcard/.pacific_panel_size 2>/dev/null)
    [ -z "$SZ" ] && SZ="1280x720"
    SH=$(cat /sdcard/.pacific_panel_shape 2>/dev/null)
    echo "$(date) redimensionando panel a $SZ forma $SH" >> "$LOG" 2>/dev/null
    am force-stop com.oculus.vrshell.desktop
    sleep 2
    sh /data/adb/scripts/panel_open.sh com.leanbitlab.ltvL "" "$SZ" "$SH" >> "$LOG" 2>&1
  fi

  CST=$(dumpsys activity activities 2>/dev/null | grep -o 'VirtualActivityContainer{[0-9]*' | head -1 | sed 's/[^0-9]//g')

  if [ -z "$CST" ]; then
    # No hay panel (VrShell clasico): reabrir con backoff
    if [ "$LAST_OPEN" = "0" ] || [ $((NOW - LAST_OPEN)) -ge 10 ]; then
      echo "$(date) panel ausente -> reabriendo" >> "$LOG" 2>/dev/null
      sh /data/adb/scripts/panel_open.sh com.leanbitlab.ltvL >> "$LOG" 2>&1
      LAST_OPEN=$(date +%s 2>/dev/null || echo 0)
    fi
    continue
  fi

  # Panel presente pero vacio -> volver a poner el launcher
  TASKS=$(am stack list 2>/dev/null | sed -n "/Stack id=$CST /,\$p" | grep -c 'taskId=')
  if [ "$TASKS" = "0" ]; then
    echo "$(date) panel vacio -> reabriendo launcher en panel" >> "$LOG" 2>/dev/null
    am start --stack "$CST" -n com.leanbitlab.ltvL/.MainActivity >/dev/null 2>&1
    sleep 3
    TID=$(am stack list 2>/dev/null | grep "taskId=.*: com.leanbitlab.ltvL/" | head -1 | sed 's/.*taskId=\([0-9]*\):.*/\1/')
    [ -n "$TID" ] && am stack movetask "$TID" "$CST" true >> "$LOG" 2>&1
  fi

  # Si el launcher quedo en la capa cruda (2D partido), devolverlo al panel
  RAW=$(dumpsys activity activities 2>/dev/null | grep 'TaskRecord{.*StackId=1 sz=' | grep -c 'A=com.leanbitlab.ltvL ')
  if [ "$RAW" != "0" ] && [ $((NOW - LAST_MOVED_T)) -ge 30 ]; then
    echo "$(date) launcher crudo detectado -> corrigiendo" >> "$LOG" 2>/dev/null
    am force-stop com.leanbitlab.ltvL
    sleep 2
    sh /data/adb/scripts/panel_open.sh com.leanbitlab.ltvL >> "$LOG" 2>&1
    LAST_MOVED_T=$(date +%s 2>/dev/null || echo 0)
    continue
  fi

  # Mover apps 2D que escaparon a la capa cruda (Stack 1)
  for TID in $(dumpsys activity activities 2>/dev/null | grep -o 'TaskRecord{[^}]*StackId=1 sz=' | sed 's/.*#\([0-9]*\) .*/\1/'); do
    PKG=$(dumpsys activity activities 2>/dev/null | grep "TaskRecord{[^}]*#${TID} " | head -1 | sed 's/.* A=\([^ ]*\) .*/\1/')
    [ -z "$PKG" ] && continue
    case "$PKG" in
      com.oculus.vrshell|com.oculus.systemux|com.oculus.home|com.oculus.horizon|com.leanbitlab.ltvL|com.oculus.vrshell.desktop) continue ;;
      com.oculus.os.*|com.android.*) continue ;;
    esac
    if [ "$TID" = "$LAST_MOVED" ] && [ $((NOW - LAST_MOVED_T)) -lt 20 ]; then
      continue
    fi
    echo "$(date) moviendo task $TID ($PKG) al panel $CST" >> "$LOG" 2>/dev/null
    am stack movetask "$TID" "$CST" true >> "$LOG" 2>&1
    LAST_MOVED=$TID
    LAST_MOVED_T=$(date +%s 2>/dev/null || echo 0)
  done
done
