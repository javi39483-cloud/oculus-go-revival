package com.pacific.controls;

import android.app.Activity;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;

import java.io.File;
import java.io.FileOutputStream;
import java.util.Scanner;

/** Controles del panel: tamano con barra de porcentaje, forma y boton Aplicar. */
public class MainActivity extends Activity {

    private static final String[] SIZES = {"960x540", "1280x720", "1920x1080"};
    private static final String[] SHAPE_NAMES = {
            "Plana (normal)",
            "Curva horizontal (cine)",
            "Curva vertical"
    };
    private static final int[] SHAPE_VALUES = {1, 2, 3};

    private File root;
    private TextView sizeText;
    private ProgressBar bar;
    private LinearLayout shapeList;
    private int pendingSize = 1;
    private int pendingShape = 1;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        root = android.os.Environment.getExternalStorageDirectory();
        pendingSize = sizeIndexFromFile();
        pendingShape = shapeFromFile();

        ScrollView sc = new ScrollView(this);
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setBackgroundColor(0xCC0E1216);
        l.setPadding(40, 30, 40, 30);

        TextView t = new TextView(this);
        t.setText("Panel Controls");
        t.setTextColor(0xFFFFFFFF);
        t.setTextSize(22);
        l.addView(t);

        Button rec = new Button(this);
        rec.setText("REUBICAR PANTALLA (centrar donde miro)");
        rec.setTextSize(18);
        rec.setPadding(20, 24, 20, 24);
        rec.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                try {
                    android.content.Intent it = new android.content.Intent("com.oculus.vrshell.intent.action.LAUNCH");
                    it.putExtra("intent_data", "systemux://dialog/panel-reorient");
                    sendBroadcast(it);
                } catch (Exception e) {
                }
                write(".pacific_recenter", "1");
            }
        });
        LinearLayout.LayoutParams rlp0 = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        rlp0.topMargin = 18;
        l.addView(rec, rlp0);

        sizeText = new TextView(this);
        sizeText.setTextColor(0xFFFFFFFF);
        sizeText.setTextSize(18);
        sizeText.setPadding(0, 24, 0, 8);
        l.addView(sizeText);

        bar = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        bar.setMax(100);
        bar.setLayoutParams(new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 40));
        l.addView(bar);

        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER);
        row.addView(mk("- 10%", new Runnable() { public void run() { pendingSize = Math.max(0, pendingSize - 1); refresh(); } }));
        row.addView(mk("+ 10%", new Runnable() { public void run() { pendingSize = Math.min(SIZES.length - 1, pendingSize + 1); refresh(); } }));
        l.addView(row);

        TextView t2 = new TextView(this);
        t2.setText("Forma de pantalla:");
        t2.setTextColor(0xFFFFFFFF);
        t2.setTextSize(18);
        t2.setPadding(0, 30, 0, 10);
        l.addView(t2);

        shapeList = new LinearLayout(this);
        shapeList.setOrientation(LinearLayout.VERTICAL);
        l.addView(shapeList);

        Button apply = new Button(this);
        apply.setText("APLICAR CAMBIOS");
        apply.setTextSize(18);
        apply.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                applyChanges();
            }
        });
        LinearLayout.LayoutParams alp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        alp.topMargin = 30;
        l.addView(apply, alp);

        // (boton reubicar movido arriba)

        sc.addView(l);
        setContentView(sc);
        refresh();
    }

    private Button mk(String text, final Runnable action) {
        Button b = new Button(this);
        b.setText(text);
        b.setTextSize(16);
        b.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                action.run();
            }
        });
        return b;
    }

    private String read(String name, String def) {
        try {
            File f = new File(root, name);
            if (!f.exists()) return def;
            Scanner sc = new Scanner(f);
            String v = sc.hasNext() ? sc.next() : def;
            sc.close();
            return v;
        } catch (Exception e) {
            return def;
        }
    }

    private void write(String name, String data) {
        try {
            FileOutputStream o = new FileOutputStream(new File(root, name));
            o.write(data.getBytes());
            o.close();
        } catch (Exception e) {
        }
    }

    private int sizeIndexFromFile() {
        String cur = read(".pacific_panel_size", "1280x720");
        for (int i = 0; i < SIZES.length; i++) {
            if (SIZES[i].equals(cur)) return i;
        }
        return 1;
    }

    private int shapeFromFile() {
        try {
            int sh = Integer.parseInt(read(".pacific_panel_shape", "1"));
            for (int i = 0; i < SHAPE_VALUES.length; i++) {
                if (SHAPE_VALUES[i] == sh) return sh;
            }
        } catch (Exception e) {
        }
        return 1;
    }

    private void applyChanges() {
        write(".pacific_panel_size", SIZES[pendingSize]);
        write(".pacific_panel_shape", String.valueOf(pendingShape));
        write(".pacific_panel_resize", "1");
        TextView tv = new TextView(this);
        tv.setText("Aplicado. El panel se reinicia...");
        tv.setTextColor(0xAAFFFFFF);
        tv.setTextSize(12);
        shapeList.addView(tv);
    }

    private void refresh() {
        int pct = (int) Math.round((pendingSize + 1) * 100.0 / SIZES.length);
        sizeText.setText("Tamano: " + SIZES[pendingSize] + "  (" + pct + "%)");
        bar.setProgress(pct);

        shapeList.removeAllViews();
        for (int i = 0; i < SHAPE_NAMES.length; i++) {
            final int val = SHAPE_VALUES[i];
            Button b = mk((val == pendingShape ? "[X] " : "[ ] ") + SHAPE_NAMES[i], new Runnable() {
                public void run() {
                    pendingShape = val;
                    refresh();
                }
            });
            b.setTextSize(14);
            shapeList.addView(b);
        }
    }
}
