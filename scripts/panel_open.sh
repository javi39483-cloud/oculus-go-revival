#!/system/bin/sh
# panel_open.sh <paquete> [actividad]
# Abre una app 2D dentro de un panel mono de VrShell (modo VR correcto).
# Robusto: limpia instancias viejas, espera el contenedor nuevo y verifica.

PKG="$1"
ACT="$2"
SZ="$3"
[ -z "$SZ" ] && SZ=$(cat /sdcard/.pacific_panel_size 2>/dev/null)
[ -z "$SZ" ] && SZ="1280x720"
PW=${SZ%x*}
PH=${SZ#*x}
SH="$4"
[ -z "$SH" ] && SH=$(cat /sdcard/.pacific_panel_shape 2>/dev/null)
case "$SH" in
  1|2|3) ;;
  *) SH=1 ;;
esac
[ -z "$PKG" ] && { echo "uso: panel_open.sh <paquete> [actividad]"; exit 1; }
if [ -z "$ACT" ]; then
  ACT=$(cmd package resolve-activity --brief "$PKG" 2>/dev/null | tail -1)
fi
[ -z "$ACT" ] && { echo "sin actividad para $PKG"; exit 1; }
echo "abriendo $ACT en panel"

# limpiar instancia previa para no confundir tareas viejas
am force-stop "$PKG" >/dev/null 2>&1
sleep 1

am broadcast -a com.oculus.vrshell.intent.action.LAUNCH \
  --es intent_pkg com.oculus.vrshell.desktop \
  --es intent_data com.oculus.vrshell.desktop/.PanelService \
  --es uri "vrdesktop://$ACT" \
  --es panelWidth $PW --es panelHeight $PH ${SH:+--es panelShape $SH} --es inputMode TV >/dev/null 2>&1

# esperar el stack del contenedor
CST=""
i=0
while [ $i -lt 20 ]; do
  CST=$(dumpsys activity activities 2>/dev/null | grep -o 'VirtualActivityContainer{[0-9]*' | head -1 | sed 's/[^0-9]//g')
  [ -n "$CST" ] && break
  sleep 2
  i=$((i + 1))
done
[ -z "$CST" ] && { echo "no encontre el contenedor del panel"; exit 3; }
echo "contenedor: stack $CST"

# esperar la tarea nueva
TID=""
i=0
while [ $i -lt 20 ]; do
  TID=$(am stack list 2>/dev/null | grep "taskId=.*: $PKG/" | head -1 | sed 's/.*taskId=\([0-9]*\):.*/\1/')
  [ -n "$TID" ] && break
  sleep 2
  i=$((i + 1))
done
[ -z "$TID" ] && { echo "no aparecio la tarea de $PKG"; exit 2; }
echo "tarea: $TID"

am stack movetask "$TID" "$CST" true
sleep 2
am start --stack "$CST" -n "$ACT" >/dev/null 2>&1
echo "lista: tarea $TID en stack $CST, $ACT al frente"
