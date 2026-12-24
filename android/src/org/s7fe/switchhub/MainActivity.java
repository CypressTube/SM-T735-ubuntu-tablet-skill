package org.s7fe.switchhub;

import android.app.Activity;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/**
 * Tiny local-only boot picker for the SM-T735 dual-boot layout.
 *
 * Android stays in BOOT; Ubuntu's kernel is in RECOVERY and its rootfs is on
 * the microSD card, so neither button erases data. Changing the boot target
 * uses Magisk's su and must be approved in Magisk on first use.
 */
public final class MainActivity extends Activity {
    private TextView status;
    private Button ubuntuButton;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        LinearLayout panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        panel.setGravity(Gravity.CENTER_HORIZONTAL);
        int pad = (int) (28 * getResources().getDisplayMetrics().density);
        panel.setPadding(pad, pad, pad, pad);

        TextView title = new TextView(this);
        title.setText("Samsung Galaxy Tab S7 FE LTE\nSM-T735 · 双系统启动");
        title.setTextSize(26);
        title.setGravity(Gravity.CENTER);
        panel.addView(title);

        TextView explanation = new TextView(this);
        explanation.setText("\nAndroid 在内部存储中保持不动。\nUbuntu 从 microSD 上的独立根文件系统启动。\n"
                + "切换只改动下一次启动目标。\n");
        explanation.setTextSize(18);
        explanation.setGravity(Gravity.CENTER);
        panel.addView(explanation);

        ubuntuButton = new Button(this);
        ubuntuButton.setText("启动 Ubuntu");
        ubuntuButton.setTextSize(24);
        ubuntuButton.setOnClickListener(v -> requestBoot("recovery", "正在请求重启到 Ubuntu…"));
        panel.addView(ubuntuButton, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        Button androidButton = new Button(this);
        androidButton.setText("重启到 Android");
        androidButton.setTextSize(24);
        androidButton.setOnClickListener(v -> requestBoot(null, "正在正常重启到 Android…"));
        panel.addView(androidButton, new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

        status = new TextView(this);
        status.setText("首次切换时请在平板上允许 Magisk 的 root 授权。");
        status.setTextSize(17);
        status.setPadding(0, pad, 0, 0);
        panel.addView(status);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(panel);
        setContentView(scroll);
    }

    private void requestBoot(String mode, String message) {
        ubuntuButton.setEnabled(false);
        status.setText(message);
        final String command = mode == null ? "reboot" : "reboot " + mode;
        new Thread(() -> {
            String result;
            try {
                Process process = new ProcessBuilder("su", "-c", command)
                        .redirectErrorStream(true).start();
                BufferedReader reader = new BufferedReader(
                        new InputStreamReader(process.getInputStream()));
                StringBuilder output = new StringBuilder();
                String line;
                while ((line = reader.readLine()) != null) {
                    output.append(line).append('\n');
                }
                int code = process.waitFor();
                result = code == 0 ? "已提交重启请求。" : "重启命令返回 " + code + "\n" + output;
            } catch (Exception e) {
                result = "无法调用 su：" + e.getMessage();
            }
            final String shown = result;
            runOnUiThread(() -> {
                status.setText(shown);
                ubuntuButton.setEnabled(true);
            });
        }, "s7fe-boot-switch").start();
    }
}
