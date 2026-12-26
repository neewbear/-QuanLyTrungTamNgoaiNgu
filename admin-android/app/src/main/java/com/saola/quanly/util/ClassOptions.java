package com.saola.quanly.util;

import android.app.Activity;

import androidx.appcompat.app.AlertDialog;

import com.saola.quanly.api.ApiClient;
import com.saola.quanly.api.ApiUtils;
import com.saola.quanly.model.LopHoc;
import com.saola.quanly.model.User;

import java.util.ArrayList;
import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

/**
 * Tải danh sách lớp học mà tài khoản hiện tại được phép quản lý nội dung:
 * ADMIN quản lý mọi lớp; GIÁO VIÊN chỉ lớp mình được phân công (LopHoc.giaoVienId).
 */
public final class ClassOptions {
    public interface Listener {
        void onLoaded(List<LopHoc> classes);

        void onError(String message, int code);
    }

    public interface FilterListener {
        /** lopId = 0 nghĩa là tất cả lớp. */
        void onPick(int lopId);
    }

    private ClassOptions() {
    }

    public static boolean isAdmin(User user) {
        return user != null && "ADMIN".equals(user.vaiTro);
    }

    public static boolean canManageContent(User user) {
        return user != null && ("ADMIN".equals(user.vaiTro) || "GIAO_VIEN".equals(user.vaiTro));
    }

    public static void load(SessionManager session, Listener listener) {
        ApiClient.getService().getClasses(null).enqueue(new Callback<List<LopHoc>>() {
            @Override
            public void onResponse(Call<List<LopHoc>> call, Response<List<LopHoc>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    List<LopHoc> result = new ArrayList<>();
                    User user = session.getUser();
                    boolean admin = isAdmin(user);
                    for (LopHoc lop : response.body()) {
                        if (!admin) {
                            if (user == null || user.giaoVienId == null
                                    || lop.giaoVienId != user.giaoVienId) {
                                continue;
                            }
                        }
                        result.add(lop);
                    }
                    SubjectUtils.sortClasses(result);
                    listener.onLoaded(result);
                } else {
                    listener.onError(ApiUtils.errorMessage(response), response.code());
                }
            }

            @Override
            public void onFailure(Call<List<LopHoc>> call, Throwable t) {
                listener.onError(ApiUtils.networkMessage(t), -1);
            }
        });
    }

    /** Bỏ các lớp đã hủy (không thể đăng nội dung mới). */
    public static List<LopHoc> activeOnly(List<LopHoc> classes) {
        List<LopHoc> result = new ArrayList<>();
        if (classes == null) return result;
        for (LopHoc lop : classes) {
            if (!"HUY".equals(lop.trangThai)) result.add(lop);
        }
        return result;
    }

    public static LopHoc find(List<LopHoc> classes, int lopId) {
        if (classes == null) return null;
        for (LopHoc lop : classes) {
            if (lop.id == lopId) return lop;
        }
        return null;
    }

    public static String label(LopHoc lop) {
        return lop.maLop + " • " + (lop.tenKhoaHoc == null ? "--" : lop.tenKhoaHoc)
                + " • " + FormatUtils.statusLabel(lop.trangThai);
    }

    /** Hộp thoại chọn lớp để lọc danh sách (có mục "Tất cả lớp"). */
    public static void showFilterDialog(Activity activity, List<LopHoc> classes,
                                        int currentLopId, FilterListener listener) {
        List<String> labels = new ArrayList<>();
        List<Integer> ids = new ArrayList<>();
        labels.add("Tất cả lớp");
        ids.add(0);
        if (classes != null) {
            for (LopHoc lop : classes) {
                labels.add(label(lop));
                ids.add(lop.id);
            }
        }
        int checked = ids.indexOf(currentLopId);
        if (checked < 0) checked = 0;
        new AlertDialog.Builder(activity)
                .setTitle("Lọc theo lớp")
                .setSingleChoiceItems(labels.toArray(new String[0]), checked,
                        (dialog, which) -> {
                            dialog.dismiss();
                            listener.onPick(ids.get(which));
                        })
                .setNegativeButton("Hủy", null)
                .show();
    }
}
