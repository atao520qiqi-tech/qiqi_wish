package com.qiqi.wishboutique;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.AlertDialog;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.view.Menu;
import android.view.MenuItem;
import android.webkit.CookieManager;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

public class MainActivity extends android.app.Activity {
    private SharedPreferences prefs;
    private WebView webView;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        prefs = getSharedPreferences("qiqi", MODE_PRIVATE);
        if (android.os.Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 7);
        openShop();
    }

    @SuppressLint("SetJavaScriptEnabled") private void openShop() {
        String server = prefs.getString("server", "");
        if (server.isEmpty()) { showServerSetup(); return; }
        webView = new WebView(this);
        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true); settings.setDomStorageEnabled(true); settings.setDatabaseEnabled(true); settings.setAllowFileAccess(false);
        CookieManager.getInstance().setAcceptCookie(true);
        webView.setWebViewClient(new WebViewClient());
        setContentView(webView);
        webView.loadUrl(server);
    }

    private void showServerSetup() {
        LinearLayout box = new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL); box.setPadding(52, 90, 52, 40); box.setGravity(Gravity.CENTER_HORIZONTAL); box.setBackgroundColor(Color.rgb(255, 248, 250));
        TextView heart = new TextView(this); heart.setText("♥"); heart.setTextColor(Color.rgb(238, 105, 151)); heart.setTextSize(58); heart.setGravity(Gravity.CENTER); box.addView(heart);
        TextView title = new TextView(this); title.setText("琪琪许愿铺"); title.setTextColor(Color.rgb(94, 50, 73)); title.setTextSize(29); title.setGravity(Gravity.CENTER); box.addView(title);
        TextView hint = new TextView(this); hint.setText("第一次打开，请填写部署好的服务器网址\n例如：https://wish.example.com"); hint.setTextColor(Color.rgb(157, 111, 130)); hint.setTextSize(14); hint.setGravity(Gravity.CENTER); hint.setPadding(0, 22, 0, 22); box.addView(hint);
        EditText input = new EditText(this); input.setHint("https://你的域名"); input.setSingleLine(true); input.setTextColor(Color.rgb(94, 50, 73)); input.setTextSize(15); input.setPadding(25, 10, 25, 10); box.addView(input, new LinearLayout.LayoutParams(-1, -2));
        Button go = new Button(this); go.setText("进入许愿铺 ♥"); go.setTextColor(Color.WHITE); go.setTextSize(15); go.setBackgroundColor(Color.rgb(238, 105, 151)); LinearLayout.LayoutParams bp = new LinearLayout.LayoutParams(-1, -2); bp.topMargin = 28; box.addView(go, bp);
        go.setOnClickListener(v -> { String value=input.getText().toString().trim().replaceAll("/$", ""); if (!value.startsWith("https://")) { Toast.makeText(this,"服务器必须是 HTTPS 网址",Toast.LENGTH_LONG).show(); return; } prefs.edit().putString("server", value).apply(); openShop(); });
        setContentView(box);
    }

    @Override public boolean onCreateOptionsMenu(Menu menu) { menu.add("服务器设置"); return true; }
    @Override public boolean onOptionsItemSelected(MenuItem item) { new AlertDialog.Builder(this).setTitle("更换服务器").setMessage("将返回服务器设置页，订单数据仍保存在服务器中。").setNegativeButton("取消",null).setPositiveButton("继续",(d,w)->{prefs.edit().remove("server").apply();showServerSetup();}).show(); return true; }
    @Override public void onBackPressed() { if(webView!=null && webView.canGoBack()) webView.goBack(); else super.onBackPressed(); }
}
