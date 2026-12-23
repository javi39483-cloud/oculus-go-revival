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
PREV_PAIRS=""
PREV_TOP_ID=""
PREV_TOP_PKG=""
LAST_SHOW=0

# Devuelve el id del stack que ES el panel: el que tiene el tamano configurado
# (puede cambiar de numero entre boots; no confiar en un numero fijo).
get_cst() {
  _SZ=$(cat /sdcard/.pacific_panel_size 2>/dev/null)
  [ -z "$_SZ" ] && _SZ="1920x1080"
  am stack list 2>/dev/null | sed -n 's/^Stack id=\([0-9][0-9]*\) bounds=\[0,0\]\[\([0-9][0-9]*\),\([0-9][0-9]*\)\].*/\1 \2x\3/p' | awk -v s="$_SZ" '$2==s {print $1; exit}'
}

# Muestra el panel con ltvL al frente (la tarea ya existe en el contenedor):
# la pone al frente y le pide a VrShell que muestre el panel (sin Recents).
show_launcher_front() {
  TID=$(am stack list 2>/dev/null | sed -n "/Stack id=$CST /,\$p" | grep 'taskId=' | grep 'com.leanbitlab.ltvL/' | head -1 | sed 's/.*taskId=\([0-9]*\):.*/\1/')
  [ -n "$TID" ] && am stack movetask "$TID" "$CST" true >/dev/null 2>&1
  am broadcast -a com.oculus.vrpowermanager.prox_close >/dev/null 2>&1
  SZ=$(cat /sdcard/.pacific_panel_size 2>/dev/null); [ -z "$SZ" ] && SZ="1920x1080"
  PW=${SZ%x*}; PH=${SZ#*x}
  SH=$(cat /sdcard/.pacific_panel_shape 2>/dev/null)
  case "$SH" in 1|2|3) ;; *) SH=2 ;; esac
  /data/adb/magisk/busybox timeout 20 am broadcast -a com.oculus.vrshell.intent.action.LAUNCH --es intent_pkg com.oculus.vrshell.desktop --es intent_data com.oculus.vrshell.desktop/.PanelService --es uri vrdesktop://com.leanbitlab.ltvL/.MainActivity --es panelWidth "$PW" --es panelHeight "$PH" --es panelShape "$SH" --es inputMode TV >/dev/null 2>&1
}

# Recrea el panel desde cero (como en el arranque) y pone el launcher.
# Solo se usa cuando el contenedor quedo sin ninguna tarea.
recreate_panel() {
  am force-stop com.oculus.vrshell.desktop >/dev/null 2>&1
  sleep 3
  am broadcast -a com.oculus.vrpowermanager.prox_close >/dev/null 2>&1
  input keyevent 26 >/dev/null 2>&1
  sleep 4
  input keyevent 26 >/dev/null 2>&1
  sleep 15
  /data/adb/magisk/busybox timeout 150 sh /data/adb/scripts/panel_open.sh com.leanbitlab.ltvL >> "$LOG" 2>&1
  LAST_SHOW=$(date +%s 2>/dev/null || echo 0)
}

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

  # Recents / setup de Oculus al frente -> cerrarlo y devolver el launcher
  RESUMED=$(dumpsys activity activities 2>/dev/null | grep -m1 'mResumedActivity' | sed 's/.*u0 //')
  case "$RESUMED" in
    *RecentsActivity*|*clearactivity*|*FallbackHome*)
      echo "$(date) overlay al frente ($RESUMED) -> cerrando y volviendo al launcher" >> "$LOG" 2>/dev/null
      input keyevent 4 >/dev/null 2>&1
      sleep 2
      CST_T=$(get_cst)
      if [ -n "$CST_T" ]; then
        CST=$CST_T
        show_launcher_front
      fi
      PREV_PAIRS=""
      PREV_TOP_ID=""
      PREV_TOP_PKG=""
      continue
      ;;
  esac

  CST=$(get_cst)

  if [ -z "$CST" ]; then
    # No hay panel (VrShell clasico): reabrir con backoff
    if [ "$LAST_OPEN" = "0" ] || [ $((NOW - LAST_OPEN)) -ge 10 ]; then
      echo "$(date) panel ausente -> reabriendo" >> "$LOG" 2>/dev/null
      am broadcast -a com.oculus.vrpowermanager.prox_close >/dev/null 2>&1
      sleep 5
      /data/adb/magisk/busybox timeout 150 sh /data/adb/scripts/panel_open.sh com.leanbitlab.ltvL >> "$LOG" 2>&1
      LAST_OPEN=$(date +%s 2>/dev/null || echo 0)
    fi
    PREV_PAIRS=""
    PREV_TOP_ID=""
    PREV_TOP_PKG=""
    continue
  fi

  # Panel presente pero vacio -> recrear el panel como en el arranque:
  # reiniciar el host (desktop), presencia simulada, espera y panel_open
  # con tope de tiempo (panel_open puede colgarse si VrShell no responde).
  TASKS=$(am stack list 2>/dev/null | sed -n "/Stack id=$CST /,\$p" | grep -c 'taskId=')
  if [ "$TASKS" = "0" ] && [ $((NOW - LAST_SHOW)) -ge 60 ]; then
    echo "$(date) panel vacio -> recreando panel con launcher" >> "$LOG" 2>/dev/null
    recreate_panel
    PREV_PAIRS=""
    PREV_TOP_ID=""
    PREV_TOP_PKG=""
    continue
  fi

  # Si la app que estaba AL FRENTE del panel desaparece (cerrada con Atras),
  # VrShell muestra Recents: volver a poner el launcher al frente mostrando
  # el panel. Si muere una app de fondo, no se toca nada.
  CUR_PAIRS=$(am stack list 2>/dev/null | sed -n "/Stack id=$CST /,\$p" | grep 'taskId=' | sed 's/.*taskId=\([0-9]*\): \([A-Za-z0-9_.]*\)\/.*/\1:\2/' | tr '\n' ' ')
  if [ -n "$PREV_TOP_ID" ] && [ "$PREV_TOP_PKG" != "com.leanbitlab.ltvL" ]; then
    CUR_IDS=$(echo "$CUR_PAIRS" | sed 's/:[A-Za-z0-9_.]*//g')
    case " $CUR_IDS " in
      *" $PREV_TOP_ID "*)
        ;;
      *)
        if [ $((NOW - LAST_SHOW)) -ge 30 ]; then
          echo "$(date) app al frente cerrada ($PREV_TOP_PKG) -> launcher al frente" >> "$LOG" 2>/dev/null
          case "$CUR_PAIRS" in
            *":com.leanbitlab.ltvL "*)
              show_launcher_front
              LAST_SHOW=$(date +%s 2>/dev/null || echo 0)
              ;;
            *"com.leanbitlab.ltvL"*)
              show_launcher_front
              LAST_SHOW=$(date +%s 2>/dev/null || echo 0)
              ;;
            *)
              recreate_panel
              ;;
          esac
          CUR_PAIRS=$(am stack list 2>/dev/null | sed -n "/Stack id=$CST /,\$p" | grep 'taskId=' | sed 's/.*taskId=\([0-9]*\): \([A-Za-z0-9_.]*\)\/.*/\1:\2/' | tr '\n' ' ')
        fi
        ;;
    esac
  fi
  PREV_PAIRS=$CUR_PAIRS
  PREV_TOP_ID=""
  PREV_TOP_PKG=""
  for PR in $PREV_PAIRS; do
    PREV_TOP_ID=${PR%%:*}
    PREV_TOP_PKG=${PR#*:}
  done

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
