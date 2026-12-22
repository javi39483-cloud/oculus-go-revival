package com.pacific.home;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ComponentName;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ResolveInfo;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.RadialGradient;
import android.graphics.Shader;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.animation.DecelerateInterpolator;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.GridLayout;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.Comparator;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.Random;

public class MainActivity extends Activity {

    private static final int SLOTS = 15;
    private SharedPreferences prefs;
    private TextView clock;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        prefs = getSharedPreferences("home", MODE_PRIVATE);
        seedDefaults();
        buildUi();
    }

    @Override
    protected void onResume() {
        super.onResume();
        buildUi();
    }

    private boolean isInstalled(String pkg) {
        try {
            getPackageManager().getPackageInfo(pkg, 0);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    private void seedDefaults() {
        if (prefs.getBoolean("seeded5", false)) return;
        String tvPkg = isInstalled("com.xuper.wiwyxuper") ? "com.xuper.wiwyxuper" : "org.xbmc.kodi";
        String tvLabel = isInstalled("com.xuper.wiwyxuper") ? "TV" : "TV (Kodi)";
        String browser = isInstalled("com.oculus.browser") ? "com.oculus.browser"
                : (isInstalled("org.mozilla.firefox") ? "org.mozilla.firefox" : null);
        String[][] defs = {
                {"Inicio", "com.leanbitlab.ltvL"},
                {"Biblioteca", "com.amaze.filemanager"},
                {"Navegador", browser},
                {tvLabel, tvPkg},
                {"Configuracion TV", "com.oculus.os.settings"},
                {"VLC", "org.videolan.vlc"},
                {"Kodi", "org.xbmc.kodi"},
                {"NewPipe", "org.schabi.newpipe"},
                {"Firefox", "org.mozilla.firefox"},
                {"Aptoide TV", "cm.aptoidetv.pt"},
                {"Reubicar", "@recenter"},
                {"Pantalla +", "@size:1920x1080"},
                {"Pantalla -", "@size:960x540"}
        };
        int slot = 0;
        SharedPreferences.Editor ed = prefs.edit();
        for (String[] d : defs) {
            if (slot >= SLOTS) break;
            if (d[1].startsWith("@") || isInstalled(d[1])) {
                ed.putString("slot" + slot + "_label", d[0]);
                ed.putString("slot" + slot + "_pkg", d[1]);
                ed.remove("slot" + slot + "_act");
                slot++;
            }
        }
        for (int j = slot; j < SLOTS; j++) {
            ed.remove("slot" + j + "_label");
            ed.remove("slot" + j + "_pkg");
            ed.remove("slot" + j + "_act");
        }
        ed.putBoolean("seeded5", true);
        ed.apply();
    }

    private int dp(float v) {
        return (int) (v * getResources().getDisplayMetrics().density + 0.5f);
    }

    private void buildUi() {
        FrameLayout root = new FrameLayout(this);
        root.addView(new CityBackgroundView(this), new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        LinearLayout overlay = new LinearLayout(this);
        overlay.setOrientation(LinearLayout.VERTICAL);
        overlay.setPadding(dp(48), dp(28), dp(48), dp(20));

        LinearLayout header = new LinearLayout(this);
        header.setOrientation(LinearLayout.HORIZONTAL);
        TextView title = new TextView(this);
        title.setText("Pacific TV");
        title.setTextColor(Color.WHITE);
        title.setTextSize(30);
        title.setShadowLayer(8, 0, 2, Color.BLACK);
        title.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        header.addView(title);
        clock = new TextView(this);
        clock.setTextColor(Color.WHITE);
        clock.setTextSize(20);
        clock.setShadowLayer(8, 0, 2, Color.BLACK);
        clock.setText(new SimpleDateFormat("HH:mm", Locale.getDefault()).format(new Date()));
        header.addView(clock);

        Button minus = makeSmallButton("-");
        minus.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                stepSize(-1);
            }
        });
        header.addView(minus);

        Button plus = makeSmallButton("+");
        plus.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                stepSize(1);
            }
        });
        header.addView(plus);
        overlay.addView(header);

        android.widget.HorizontalScrollView hs = new android.widget.HorizontalScrollView(this);
        hs.setHorizontalScrollBarEnabled(false);
        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setPadding(0, dp(24), 0, 0);
        hs.addView(row);

        boolean first = true;
        for (int i = 0; i < SLOTS; i++) {
            final int slot = i;
            String pkg = prefs.getString("slot" + i + "_pkg", null);
            String label = prefs.getString("slot" + i + "_label", null);
            View tile = makeTile(slot, pkg, label);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(150), ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(dp(10), dp(4), dp(10), dp(4));
            row.addView(tile, lp);
            if (first) {
                tile.requestFocus();
                first = false;
            }
        }
        java.util.HashSet<String> shownPkgs = new java.util.HashSet<String>();
        for (int i = 0; i < SLOTS; i++) {
            String pp = prefs.getString("slot" + i + "_pkg", null);
            if (pp != null) shownPkgs.add(pp);
        }
        java.util.List<ResolveInfo> allApps = getPackageManager().queryIntentActivities(
                new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0);
        java.util.HashSet<String> addedPkgs = new java.util.HashSet<String>();
        for (ResolveInfo ri : allApps) {
            String pp = ri.activityInfo.packageName;
            if (shownPkgs.contains(pp) || addedPkgs.contains(pp) || pp.equals(getPackageName())) continue;
            addedPkgs.add(pp);
            View extra = makeDockItem(String.valueOf(ri.loadLabel(getPackageManager())), pp);
            LinearLayout.LayoutParams elp = new LinearLayout.LayoutParams(dp(120), ViewGroup.LayoutParams.WRAP_CONTENT);
            elp.setMargins(dp(8), dp(4), dp(8), dp(4));
            row.addView(extra, elp);
        }
        overlay.addView(hs);

        View spacer = new View(this);
        overlay.addView(spacer, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

        LinearLayout dock = new LinearLayout(this);
        dock.setOrientation(LinearLayout.HORIZONTAL);
        dock.setGravity(Gravity.CENTER);
        dock.setPadding(0, 8, 0, 8);
        String[][] dockItems = {
                {"Inicio", "com.leanbitlab.ltvL"},
                {"Biblioteca", "com.amaze.filemanager"},
                {"Navegador", "com.oculus.browser"},
                {"TV", "com.xuper.wiwyxuper"},
                {"Config", "com.oculus.os.settings"}
        };
        for (String[] d : dockItems) {
            if (!isInstalled(d[1])) continue;
            dock.addView(makeDockItem(d[0], d[1]));
        }
        overlay.addView(dock);
        root.addView(overlay, new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        setContentView(root);
    }

    private View makeTile(final int slot, String pkg, String label) {
        LinearLayout tile = new LinearLayout(this);
        tile.setOrientation(LinearLayout.VERTICAL);
        tile.setGravity(Gravity.CENTER);
        tile.setPadding(dp(12), dp(14), dp(12), dp(12));
        tile.setFocusable(true);
        tile.setClickable(true);

        final GradientDrawable bg = new GradientDrawable();
        bg.setColor(Color.TRANSPARENT);
        bg.setCornerRadius(dp(14));
        tile.setBackground(bg);

        ImageView icon = new ImageView(this);
        int s = dp(84);
        icon.setLayoutParams(new LinearLayout.LayoutParams(s, s));
        if (pkg != null) {
            try {
                Drawable d = getPackageManager().getApplicationIcon(pkg);
                icon.setImageDrawable(d);
            } catch (Exception e) {
                icon.setImageResource(android.R.drawable.sym_def_app_icon);
            }
        } else {
            icon.setImageResource(android.R.drawable.ic_input_add);
        }
        tile.addView(icon);

        TextView tv = new TextView(this);
        tv.setText(pkg == null ? "Asignar" : label);
        tv.setTextColor(Color.WHITE);
        tv.setTextSize(14);
        tv.setGravity(Gravity.CENTER);
        tv.setSingleLine(true);
        tv.setEllipsize(TextUtils.TruncateAt.END);
        tv.setShadowLayer(10, 0, 2, Color.BLACK);
        tv.setTypeface(tv.getTypeface(), android.graphics.Typeface.BOLD);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        tlp.topMargin = dp(8);
        tile.addView(tv, tlp);

        tile.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                if (prefs.getString("slot" + slot + "_pkg", null) == null) {
                    showPicker(slot);
                } else {
                    launch(slot);
                }
            }
        });
        tile.setOnLongClickListener(new View.OnLongClickListener() {
            @Override
            public boolean onLongClick(View v) {
                showPicker(slot);
                return true;
            }
        });
        tile.setOnFocusChangeListener(new View.OnFocusChangeListener() {
            @Override
            public void onFocusChange(View v, boolean hasFocus) {
                bg.setColor(hasFocus ? Color.parseColor("#4DFFFFFF") : Color.TRANSPARENT);
                v.animate().scaleX(hasFocus ? 1.10f : 1f).scaleY(hasFocus ? 1.10f : 1f)
                        .alpha(hasFocus ? 1f : 0.9f)
                        .setDuration(150).setInterpolator(new DecelerateInterpolator()).start();
            }
        });
        return tile;
    }

    private View makeDockItem(String label, final String pkg) {
        LinearLayout item = new LinearLayout(this);
        item.setOrientation(LinearLayout.VERTICAL);
        item.setGravity(Gravity.CENTER);
        item.setPadding(dp(14), dp(6), dp(14), dp(6));
        item.setFocusable(true);
        item.setClickable(true);

        final GradientDrawable bg = new GradientDrawable();
        bg.setColor(Color.TRANSPARENT);
        bg.setCornerRadius(dp(10));
        item.setBackground(bg);

        ImageView icon = new ImageView(this);
        int s = dp(28);
        icon.setLayoutParams(new LinearLayout.LayoutParams(s, s));
        try {
            icon.setImageDrawable(getPackageManager().getApplicationIcon(pkg));
        } catch (Exception e) {
            icon.setImageResource(android.R.drawable.sym_def_app_icon);
        }
        item.addView(icon);

        TextView tv = new TextView(this);
        tv.setText(label);
        tv.setTextColor(Color.WHITE);
        tv.setTextSize(11);
        tv.setGravity(Gravity.CENTER);
        tv.setShadowLayer(8, 0, 1, Color.BLACK);
        item.addView(tv);

        item.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                launchPkg(pkg);
            }
        });
        item.setOnFocusChangeListener(new View.OnFocusChangeListener() {
            @Override
            public void onFocusChange(View v, boolean hasFocus) {
                bg.setColor(hasFocus ? Color.parseColor("#4DFFFFFF") : Color.TRANSPARENT);
                v.animate().scaleX(hasFocus ? 1.12f : 1f).scaleY(hasFocus ? 1.12f : 1f)
                        .setDuration(150).setInterpolator(new DecelerateInterpolator()).start();
            }
        });
        return item;
    }

    private void launchPkg(String pkg) {
        Intent it = getPackageManager().getLaunchIntentForPackage(pkg);
        if (it == null) {
            Toast.makeText(this, "No se pudo abrir " + pkg, Toast.LENGTH_SHORT).show();
            return;
        }
        it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        try {
            startActivity(it);
        } catch (Exception e) {
            Toast.makeText(this, "Error: " + e.getMessage(), Toast.LENGTH_LONG).show();
        }
    }

    private Button makeSmallButton(String text) {
        Button b = new Button(this);
        b.setText(text);
        b.setTextSize(22);
        b.setTextColor(Color.WHITE);
        b.setFocusable(true);
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(Color.parseColor("#66101820"));
        bg.setCornerRadius(dp(10));
        b.setBackground(bg);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(64), dp(48));
        lp.setMargins(dp(8), 0, 0, 0);
        b.setLayoutParams(lp);
        return b;
    }

    private void stepSize(int dir) {
        String[] sizes = {"960x540", "1280x720", "1920x1080"};
        String cur = prefs.getString("panel_size", "1280x720");
        int idx = 1;
        for (int i = 0; i < sizes.length; i++) {
            if (sizes[i].equals(cur)) idx = i;
        }
        idx = Math.max(0, Math.min(sizes.length - 1, idx + dir));
        String sz = sizes[idx];
        prefs.edit().putString("panel_size", sz).apply();
        try {
            java.io.File root = android.os.Environment.getExternalStorageDirectory();
            java.io.FileOutputStream fos = new java.io.FileOutputStream(new java.io.File(root, ".pacific_panel_size"));
            fos.write(sz.getBytes());
            fos.close();
            new java.io.File(root, ".pacific_panel_resize").createNewFile();
            Toast.makeText(this, "Panel: " + sz, Toast.LENGTH_SHORT).show();
        } catch (Exception e) {
            Toast.makeText(this, "Error: " + e.getMessage(), Toast.LENGTH_LONG).show();
        }
    }

    private void stepShape(int dir) {
        int[] shapes = {1, 2, 3};
        String[] names = {"Plana", "Curva", "Vertical"};
        int cur = prefs.getInt("panel_shape", 1);
        int idx = 0;
        for (int i = 0; i < shapes.length; i++) {
            if (shapes[i] == cur) idx = i;
        }
        idx = Math.max(0, Math.min(shapes.length - 1, idx + dir));
        int sh = shapes[idx];
        prefs.edit().putInt("panel_shape", sh).apply();
        try {
            java.io.File root = android.os.Environment.getExternalStorageDirectory();
            java.io.FileOutputStream fos = new java.io.FileOutputStream(new java.io.File(root, ".pacific_panel_shape"));
            fos.write(String.valueOf(sh).getBytes());
            fos.close();
            new java.io.File(root, ".pacific_panel_resize").createNewFile();
            Toast.makeText(this, "Forma: " + names[idx], Toast.LENGTH_SHORT).show();
        } catch (Exception e) {
            Toast.makeText(this, "Error: " + e.getMessage(), Toast.LENGTH_LONG).show();
        }
    }

    private void launch(int slot) {
        String pkg = prefs.getString("slot" + slot + "_pkg", null);
        String act = prefs.getString("slot" + slot + "_act", null);
        if (pkg == null) return;
        if (pkg.startsWith("@")) {
            try {
                java.io.File root = android.os.Environment.getExternalStorageDirectory();
                if (pkg.equals("@recenter")) {
                    new java.io.File(root, ".pacific_recenter").createNewFile();
                    Toast.makeText(this, "Reubicando pantalla...", Toast.LENGTH_SHORT).show();
                } else if (pkg.startsWith("@size:")) {
                    String sz = pkg.substring(6);
                    java.io.FileOutputStream fos = new java.io.FileOutputStream(new java.io.File(root, ".pacific_panel_size"));
                    fos.write(sz.getBytes());
                    fos.close();
                    new java.io.File(root, ".pacific_panel_resize").createNewFile();
                    Toast.makeText(this, "Redimensionando panel a " + sz, Toast.LENGTH_SHORT).show();
                }
            } catch (Exception e) {
                Toast.makeText(this, "Error: " + e.getMessage(), Toast.LENGTH_LONG).show();
            }
            return;
        }
        Intent it;
        if (act != null) {
            it = new Intent();
            it.setComponent(new ComponentName(pkg, act));
        } else {
            it = getPackageManager().getLaunchIntentForPackage(pkg);
        }
        if (it == null) {
            Toast.makeText(this, "No se pudo abrir " + pkg, Toast.LENGTH_SHORT).show();
            return;
        }
        it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        try {
            startActivity(it);
        } catch (Exception e) {
            Toast.makeText(this, "Error: " + e.getMessage(), Toast.LENGTH_LONG).show();
        }
    }

    private void showPicker(final int slot) {
        final List<ResolveInfo> apps = getPackageManager().queryIntentActivities(
                new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0);
        Collections.sort(apps, new Comparator<ResolveInfo>() {
            @Override
            public int compare(ResolveInfo a, ResolveInfo b) {
                return String.valueOf(a.loadLabel(getPackageManager()))
                        .compareToIgnoreCase(String.valueOf(b.loadLabel(getPackageManager())));
            }
        });
        final List<String> labels = new ArrayList<String>();
        for (ResolveInfo ri : apps) {
            labels.add(ri.loadLabel(getPackageManager()) + "\n" + ri.activityInfo.packageName);
        }
        new AlertDialog.Builder(this)
                .setTitle("Elegir APK")
                .setItems(labels.toArray(new CharSequence[0]), new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface d, int which) {
                        ResolveInfo ri = apps.get(which);
                        prefs.edit()
                                .putString("slot" + slot + "_label", String.valueOf(ri.loadLabel(getPackageManager())))
                                .putString("slot" + slot + "_pkg", ri.activityInfo.packageName)
                                .putString("slot" + slot + "_act", null)
                                .apply();
                        buildUi();
                    }
                })
                .setNeutralButton("Vaciar", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface d, int w) {
                        prefs.edit().remove("slot" + slot + "_label")
                                .remove("slot" + slot + "_pkg")
                                .remove("slot" + slot + "_act").apply();
                        buildUi();
                    }
                })
                .show();
    }

    /** Fondo procedural: ciudad con cielo de dia o de noche segun la hora. */
    static class CityBackgroundView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint winPaint = new Paint();

        CityBackgroundView(android.content.Context c) {
            super(c);
        }

        @Override
        protected void onDraw(Canvas canvas) {
            int w = getWidth();
            int h = getHeight();
            int hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
            boolean day = hour >= 6 && hour < 19;

            int top = day ? Color.parseColor("#26C6DA") : Color.parseColor("#1A0B2E");
            int horizon = day ? Color.parseColor("#FFF176") : Color.parseColor("#FF4081");
            paint.setShader(new LinearGradient(0, 0, 0, h * 0.75f, top, horizon, Shader.TileMode.CLAMP));
            canvas.drawRect(0, 0, w, h, paint);
            paint.setShader(null);

            if (day) {
                float sx = w * 0.78f, sy = h * 0.22f, sr = h * 0.06f;
                paint.setShader(new RadialGradient(sx, sy, sr * 4f,
                        new int[]{Color.parseColor("#80FFE9B0"), Color.TRANSPARENT},
                        null, Shader.TileMode.CLAMP));
                canvas.drawCircle(sx, sy, sr * 4f, paint);
                paint.setShader(null);
                paint.setColor(Color.parseColor("#FFF3C4"));
                canvas.drawCircle(sx, sy, sr, paint);
            } else {
                Random rnd = new Random(7);
                paint.setColor(Color.WHITE);
                for (int i = 0; i < 90; i++) {
                    float x = rnd.nextFloat() * w;
                    float y = rnd.nextFloat() * h * 0.55f;
                    float rr = 0.8f + rnd.nextFloat() * 1.6f;
                    paint.setAlpha(120 + rnd.nextInt(135));
                    canvas.drawCircle(x, y, rr, paint);
                }
                paint.setAlpha(255);
                float mx = w * 0.78f, my = h * 0.20f, mr = h * 0.05f;
                paint.setColor(Color.parseColor("#F2F4FF"));
                canvas.drawCircle(mx, my, mr, paint);
                paint.setColor(Color.parseColor("#0A0F26"));
                canvas.drawCircle(mx - mr * 0.55f, my - mr * 0.35f, mr * 0.92f, paint);
            }

            drawSkyline(canvas, w, h, h * 0.62f, day ? Color.parseColor("#8FA9BF") : Color.parseColor("#141A33"), 11, false);
            drawSkyline(canvas, w, h, h * 0.72f, day ? Color.parseColor("#5E7488") : Color.parseColor("#0B1020"), 21, !day);

            paint.setColor(day ? Color.parseColor("#2E3A45") : Color.parseColor("#05070F"));
            canvas.drawRect(0, h * 0.9f, w, h, paint);
        }

        private void drawSkyline(Canvas canvas, int w, int h, float baseY, int color, long seed, boolean windows) {
            Random rnd = new Random(seed);
            paint.setColor(color);
            float x = 0;
            while (x < w) {
                float bw = w * (0.03f + rnd.nextFloat() * 0.06f);
                float bh = h * (0.08f + rnd.nextFloat() * 0.22f);
                canvas.drawRect(x, baseY - bh, x + bw, baseY + h, paint);
                if (windows) {
                    winPaint.setColor(Color.parseColor("#FFD98A"));
                    for (float wx = x + 6; wx < x + bw - 6; wx += 14) {
                        for (float wy = baseY - bh + 8; wy < baseY - 8; wy += 18) {
                            if (rnd.nextFloat() < 0.35f) {
                                winPaint.setAlpha(120 + rnd.nextInt(135));
                                canvas.drawRect(wx, wy, wx + 6, wy + 9, winPaint);
                            }
                        }
                    }
                }
                x += bw + w * 0.004f;
            }
        }
    }
}
