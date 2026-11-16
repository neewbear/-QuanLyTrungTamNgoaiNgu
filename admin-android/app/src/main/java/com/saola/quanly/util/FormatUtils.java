package com.saola.quanly.util;

import android.content.Context;
import android.graphics.Color;

import androidx.core.content.ContextCompat;

import com.saola.quanly.R;

import java.text.NumberFormat;
import java.util.Locale;

public final class FormatUtils {
    private FormatUtils() {
    }

    public static double parseDouble(String value) {
        if (value == null) return 0;
        try {
            return Double.parseDouble(value);
        } catch (Exception e) {
            return 0;
        }
    }

    public static String money(String value) {
        return money(parseDouble(value));
    }

    public static String money(double value) {
        NumberFormat format = NumberFormat.getInstance(new Locale("vi", "VN"));
        format.setMaximumFractionDigits(0);
        return format.format(value) + " đ";
    }

    public static String shortMoney(double value) {
        if (value >= 1_000_000_000d) {
            return String.format(Locale.US, "%.1f tỷ", value / 1_000_000_000d);
        }
        if (value >= 1_000_000d) {
            return String.format(Locale.US, "%.1f tr", value / 1_000_000d);
        }
        if (value >= 1_000d) {
            return String.format(Locale.US, "%.0fK", value / 1_000d);
        }
        return String.format(Locale.US, "%.0f", value);
    }

    public static String date(String value) {
        if (value == null || value.length() < 10) return "--";
        String[] parts = value.substring(0, 10).split("-");
        if (parts.length != 3) return value;
        return parts[2] + "/" + parts[1] + "/" + parts[0];
    }

    public static String time(String value) {
        if (value == null) return "--:--";
        return value.length() >= 5 ? value.substring(0, 5) : value;
    }

    public static String dayName(int day) {
        switch (day) {
            case 1: return "T2";
            case 2: return "T3";
            case 3: return "T4";
            case 4: return "T5";
            case 5: return "T6";
            case 6: return "T7";
            case 7: return "CN";
            default: return "?";
        }
    }

    public static String statusLabel(String status) {
        if (status == null) return "Không rõ";
        switch (status) {
            case "DANG_HOC":
            case "DangHoc": return "Đang học";
            case "SAP_KHAI_GIANG": return "Sắp khai giảng";
            case "DA_KET_THUC":
            case "HoanThanh": return "Đã kết thúc";
            case "HUY":
            case "Huy": return "Đã hủy";
            case "BaoLuu": return "Bảo lưu";
            case "DaLenLich": return "Đã lên lịch";
            case "DaHoanThanh": return "Đã hoàn thành";
            case "CoMat": return "Có mặt";
            case "DiMuon": return "Đi muộn";
            case "VangCoPhep": return "Vắng có phép";
            case "VangKhongPhep": return "Vắng không phép";
            default: return status;
        }
    }

    public static int statusColor(Context context, String status) {
        if (status == null) return ContextCompat.getColor(context, R.color.text_secondary);
        switch (status) {
            case "DANG_HOC":
            case "DangHoc":
                return ContextCompat.getColor(context, R.color.success);
            case "SAP_KHAI_GIANG":
                return ContextCompat.getColor(context, R.color.warning);
            case "HUY":
            case "Huy":
                return ContextCompat.getColor(context, R.color.danger);
            default:
                return ContextCompat.getColor(context, R.color.text_secondary);
        }
    }

    public static int statusBackground(Context context, String status) {
        int color = statusColor(context, status);
        return Color.argb(28, Color.red(color), Color.green(color), Color.blue(color));
    }
}
