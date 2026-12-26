package com.saola.quanly;

import android.app.Activity;
import android.app.Application;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.ViewGroup;

import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

/**
 * Android 15+ (API 35+) vẽ tràn viền (edge-to-edge): nội dung có thể nằm dưới thanh trạng thái.
 * Với các màn hình dùng MaterialToolbar (android:id="@+id/toolbar"), cộng thêm đúng phần
 * thanh trạng thái vào chiều cao + padding trên của toolbar để tiêu đề, nút quay lại và
 * menu không bị che và vẫn bấm được. Các màn hình có header riêng (Tổng quan, Đăng nhập)
 * đã tự chừa khoảng trống phía trên nên bỏ qua.
 */
public class QuanLyApp extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        if (Build.VERSION.SDK_INT < 35) return;
        registerActivityLifecycleCallbacks(new ActivityLifecycleCallbacks() {
            @Override
            public void onActivityCreated(Activity activity, Bundle savedInstanceState) {
            }

            @Override
            public void onActivityPostCreated(Activity activity, Bundle savedInstanceState) {
                applyToolbarInset(activity);
            }

            @Override
            public void onActivityStarted(Activity activity) {
            }

            @Override
            public void onActivityResumed(Activity activity) {
            }

            @Override
            public void onActivityPaused(Activity activity) {
            }

            @Override
            public void onActivityStopped(Activity activity) {
            }

            @Override
            public void onActivitySaveInstanceState(Activity activity, Bundle outState) {
            }

            @Override
            public void onActivityDestroyed(Activity activity) {
            }
        });
    }

    private void applyToolbarInset(Activity activity) {
        final View toolbar = activity.findViewById(R.id.toolbar);
        if (toolbar == null) return;
        ViewCompat.setOnApplyWindowInsetsListener(toolbar, (v, windowInsets) -> {
            Insets bars = windowInsets.getInsets(
                    WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout());
            if (v.getTag(R.id.toolbar) == null && bars.top > 0) {
                v.setTag(R.id.toolbar, Boolean.TRUE);
                ViewGroup.LayoutParams lp = v.getLayoutParams();
                if (lp != null && lp.height > 0) {
                    lp.height = lp.height + bars.top;
                    v.setLayoutParams(lp);
                }
                v.setPadding(v.getPaddingLeft(), v.getPaddingTop() + bars.top,
                        v.getPaddingRight(), v.getPaddingBottom());
            }
            return windowInsets;
        });
        ViewCompat.requestApplyInsets(toolbar);
    }
}
