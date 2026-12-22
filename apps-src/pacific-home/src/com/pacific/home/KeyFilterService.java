package com.pacific.home;

import android.accessibilityservice.AccessibilityService;
import android.accessibilityservice.AccessibilityServiceInfo;
import android.os.SystemClock;
import android.view.KeyEvent;
import android.view.accessibility.AccessibilityEvent;

import java.io.File;
import java.io.FileWriter;
import java.util.Scanner;

/** Filtra teclas globalmente: pulsacion larga de BACK = reubicar, de CENTER = cambiar forma. */
public class KeyFilterService extends AccessibilityService {

    private long downTime = 0;
    private int downKey = 0;
    private String lastPackage = "";

    @Override
    protected void onServiceConnected() {
        AccessibilityServiceInfo info = getServiceInfo();
        info.flags |= AccessibilityServiceInfo.FLAG_REQUEST_FILTER_KEY_EVENTS;
        info.eventTypes = AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED;
        setServiceInfo(info);
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        if (event.getEventType() == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED && event.getPackageName() != null) {
            lastPackage = event.getPackageName().toString();
        }
    }

    @Override
    public void onInterrupt() {
    }

    @Override
    public boolean onKeyEvent(KeyEvent event) {
        int code = event.getKeyCode();

        // en el launcher TV: el boton atras no hace nada
        if (code == KeyEvent.KEYCODE_BACK && "com.leanbitlab.ltvL".equals(lastPackage)) {
            android.util.Log.i("PacificKeys", "BACK consumido en launcher");
            return true;
        }
        if (event.getAction() == KeyEvent.ACTION_DOWN) {
            downTime = SystemClock.uptimeMillis();
            downKey = code;
            return false;
        }
        if (event.getAction() == KeyEvent.ACTION_UP && code == downKey) {
            long d = SystemClock.uptimeMillis() - downTime;
            android.util.Log.i("PacificKeys", "key=" + code + " dur=" + d + " long=" + event.isLongPress());
            if (d >= 1200 || event.isLongPress()) {
                if (code == KeyEvent.KEYCODE_BACK) {
                    write("/sdcard/.pacific_recenter", "1");
                    return true;
                }
                if (code == KeyEvent.KEYCODE_DPAD_CENTER) {
                    cycleShape();
                    return true;
                }
            }
        }
        return false;
    }

    private void write(String path, String data) {
        try {
            FileWriter f = new FileWriter(path);
            f.write(data);
            f.close();
        } catch (Exception e) {
        }
    }

    private void cycleShape() {
        int sh = 1;
        try {
            File f = new File("/sdcard/.pacific_panel_shape");
            if (f.exists()) {
                Scanner sc = new Scanner(f);
                if (sc.hasNextInt()) sh = sc.nextInt();
                sc.close();
            }
        } catch (Exception e) {
        }
        sh = sh >= 3 ? 1 : sh + 1;
        write("/sdcard/.pacific_panel_shape", String.valueOf(sh));
        write("/sdcard/.pacific_panel_resize", "1");
    }
}
