package me.zhongtao.wish;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.WindowInsets;
import android.widget.FrameLayout;
import android.webkit.*;
import android.net.Uri;
import java.io.IOException;
import java.io.ByteArrayInputStream;
import java.util.Collections;
import java.util.Locale;

public final class MainActivity extends Activity {
    private static final String LOCAL = "appassets.androidplatform.net";
    private static final String BACKEND = "wish.zhongtao.me";
    private WebView web;
    private static boolean matches(Uri u, String host) {
        return "https".equals(u.getScheme()) && host.equals(u.getHost())
            && u.getUserInfo() == null && (u.getPort() == -1 || u.getPort() == 443);
    }
    private static String mime(String name) {
        String ext = name.substring(name.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
        switch (ext) {
            case "html": return "text/html";
            case "js": return "application/javascript";
            case "json": return "application/json";
            case "css": return "text/css";
            case "woff": return "font/woff";
            case "woff2": return "font/woff2";
            case "ttf": return "font/ttf";
            case "png": return "image/png";
            case "jpg": case "jpeg": return "image/jpeg";
            case "svg": return "image/svg+xml";
            case "wav": return "audio/wav";
            default: return "application/octet-stream";
        }
    }
    private static WebResourceResponse missing() {
        return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found",
                Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
    }
    private final class Client extends WebViewClient {
        @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) {
            Uri u = req.getUrl();
            return !matches(u, LOCAL) || !("/".equals(u.getPath()) || "/index.html".equals(u.getPath()));
        }
        @Override public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest req) {
            Uri u = req.getUrl();
            String p = u.getPath();
            if (p == null) return missing();
            if (!req.isForMainFrame() && matches(u, BACKEND) && p.startsWith("/api/")) return null;
            if (!matches(u, LOCAL) || !"GET".equals(req.getMethod()) || p.contains("..") || p.contains("\\")) return missing();
            if (p.equals("/")) p = "/index.html";
            if (!p.equals("/index.html") && !p.startsWith("/static/")) return missing();
            try {
                String type = mime(p);
                String encoding = type.startsWith("text/") || type.equals("application/javascript") ? "UTF-8" : null;
                return new WebResourceResponse(type, encoding, 200, "OK",
                    Collections.singletonMap("Cache-Control","no-store"), getAssets().open(p.substring(1)));
            } catch (IOException ignored) { return missing(); }
        }
    }
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        FrameLayout frame = new FrameLayout(this);
        boolean isBoutique = "com.qiqi.wishboutique".equals(getPackageName());
        int backdrop = isBoutique ? 0xfffff8fa : 0xff2c3e50;
        frame.setBackgroundColor(backdrop);
        if (Build.VERSION.SDK_INT >= 30) {
            getWindow().setDecorFitsSystemWindows(false);
            frame.setOnApplyWindowInsetsListener((v, insets) -> {
                android.graphics.Insets edges = insets.getInsets(WindowInsets.Type.systemBars()
                        | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                v.setPadding(edges.left, edges.top, edges.right, edges.bottom);
                return WindowInsets.CONSUMED;
            });
        }
        if (isBoutique) {
            getWindow().setStatusBarColor(backdrop);
            int flags = View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
            if (Build.VERSION.SDK_INT >= 26) {
                flags |= View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
                getWindow().setNavigationBarColor(backdrop);
            }
            getWindow().getDecorView().setSystemUiVisibility(flags);
        }
        web = new WebView(this);
        web.setBackgroundColor(backdrop);
        web.setVerticalScrollBarEnabled(false);
        web.setHorizontalScrollBarEnabled(false);
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        WebSettings settings = web.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        settings.setMediaPlaybackRequiresUserGesture(!isBoutique);
        web.setWebViewClient(new Client());
        web.setWebChromeClient(new WebChromeClient());
        frame.addView(web, new FrameLayout.LayoutParams(-1,-1));
        setContentView(frame);
        web.loadUrl("https://" + LOCAL + "/");
    }
    @Override public void onBackPressed() {
        web.evaluateJavascript("window.wishBack ? window.wishBack() : false", handled -> {
            if (!"true".equals(handled) && !isFinishing()) moveTaskToBack(true);
        });
    }
    @Override protected void onPause() {
        web.evaluateJavascript("window.dispatchEvent(new Event('wishpause'))", null);
        web.onPause();
        web.pauseTimers();
        super.onPause();
    }
    @Override protected void onResume() {
        super.onResume();
        web.resumeTimers();
        web.onResume();
        web.evaluateJavascript("window.dispatchEvent(new Event('wishresume'))", null);
    }
    @Override protected void onDestroy() {
        ((FrameLayout) web.getParent()).removeView(web);
        web.destroy();
        super.onDestroy();
    }
}
