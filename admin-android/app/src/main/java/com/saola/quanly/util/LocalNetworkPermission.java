package com.saola.quanly.util;

import android.app.Activity;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import com.saola.quanly.api.ApiClient;

import java.net.URI;
import java.util.Locale;

/**
 * Android 17 (API 37) chan ket noi den dia chi mang noi bo (vd 10.0.2.2:3000 khi chay emulator
 * hay IP LAN cua may tinh) neu ung dung chua duoc cap quyen ACCESS_LOCAL_NETWORK.
 * Chi xin quyen khi dia chi may chu la mang noi bo; server Internet (Render) khong can quyen nay.
 */
public final class LocalNetworkPermission {
    public static final int REQUEST_CODE = 3701;
    private static final String PERMISSION_LOCAL_NETWORK = "android.permission.ACCESS_LOCAL_NETWORK";

    private LocalNetworkPermission() {
    }

    public static boolean isLocalServer(String url) {
        if (url == null) return false;
        try {
            URI uri = URI.create(url.trim());
            String host = uri.getHost();
            if (host == null) return false;
            host = host.toLowerCase(Locale.ROOT);
            if (host.equals("localhost") || host.equals("127.0.0.1") || host.equals("10.0.2.2")
                    || host.equals("::1") || host.equals("[::1]")) {
                return true;
            }
            if (host.startsWith("192.168.") || host.startsWith("10.") || host.startsWith("169.254.")) {
                return true;
            }
            if (host.matches("^172\\.(1[6-9]|2\\d|3[01])\\..*")) return true;
            return host.endsWith(".local");
        } catch (Exception ignored) {
            return false;
        }
    }

    public static boolean hasPermission(Activity activity) {
        if (Build.VERSION.SDK_INT < 37) return true;
        return ContextCompat.checkSelfPermission(activity, PERMISSION_LOCAL_NETWORK)
                == PackageManager.PERMISSION_GRANTED;
    }

    /**
     * Bao dam quyen truy cap mang noi bo neu may chu hien tai la dia chi noi bo.
     * Tra ve true neu da co quyen hoac khong can quyen; false neu vua gui yeu cau cap quyen.
     */
    public static boolean ensure(Activity activity) {
        if (Build.VERSION.SDK_INT < 37) return true;
        if (!isLocalServer(ApiClient.getBaseUrl())) return true;
        if (hasPermission(activity)) return true;
        ActivityCompat.requestPermissions(activity,
                new String[]{PERMISSION_LOCAL_NETWORK}, REQUEST_CODE);
        return false;
    }
}
