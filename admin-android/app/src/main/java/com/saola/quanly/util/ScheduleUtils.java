package com.saola.quanly.util;

import android.text.TextUtils;

import com.saola.quanly.model.BuoiHoc;
import com.saola.quanly.model.LopHoc;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

/** Tính thời điểm kết thúc buổi học / lớp học theo lịch lớp (giờ Việt Nam). */
public final class ScheduleUtils {
    private static final TimeZone VN = TimeZone.getTimeZone("Asia/Ho_Chi_Minh");

    private ScheduleUtils() {
    }

    public static Date now() {
        return new Date();
    }

    private static Date parse(String pattern, String value) {
        if (value == null) return null;
        try {
            SimpleDateFormat format = new SimpleDateFormat(pattern, Locale.US);
            format.setLenient(false);
            format.setTimeZone(VN);
            return format.parse(value);
        } catch (ParseException e) {
            return null;
        }
    }

    private static int apiDayOfWeek(String ngay) {
        Date d = parse("yyyy-MM-dd", ngay);
        if (d == null) return 0;
        Calendar c = Calendar.getInstance(VN);
        c.setTime(d);
        int dow = c.get(Calendar.DAY_OF_WEEK);
        return dow == Calendar.SUNDAY ? 7 : dow - 1;
    }

    /** Giờ kết thúc (Date) của buổi học vào ngày `ngay` theo lịch lớp. */
    public static Date sessionEnd(String ngay, LopHoc lop) {
        if (ngay == null || ngay.length() < 10 || lop == null || lop.lich == null) return null;
        int apiDay = apiDayOfWeek(ngay.substring(0, 10));
        LopHoc.Lich matched = null;
        for (LopHoc.Lich slot : lop.lich) {
            if (slot.thuTrongTuan != apiDay || TextUtils.isEmpty(slot.gioKetThuc)) continue;
            if (matched == null || (slot.gioBatDau != null && matched.gioBatDau != null
                    && slot.gioBatDau.compareTo(matched.gioBatDau) < 0)) {
                matched = slot;
            }
        }
        if (matched == null) {
            matched = new LopHoc.Lich();
            matched.gioKetThuc = "23:59";
        }
        String ngayChuan = ngay.substring(0, 10);
        return parse("yyyy-MM-dd HH:mm", ngayChuan + " " + FormatUtils.time(matched.gioKetThuc));
    }

    public static boolean isFinished(String ngay, LopHoc lop, Date now) {
        Date end = sessionEnd(ngay, lop);
        if (end == null) return false;
        return !now.before(end);
    }

    /** Lớp đã kết thúc nếu trạng thái DA_KET_THUC hoặc mọi buổi không hủy đã qua giờ kết thúc. */
    public static boolean isClassEnded(LopHoc lop, List<BuoiHoc> sessions, Date now) {
        if (lop == null) return false;
        if ("DA_KET_THUC".equals(lop.trangThai)) return true;
        if (sessions != null && !sessions.isEmpty()) {
            Date maxEnd = null;
            for (BuoiHoc b : sessions) {
                if ("Huy".equals(b.trangThai) || TextUtils.isEmpty(b.ngay)) continue;
                Date end = sessionEnd(b.ngay, lop);
                if (end != null && (maxEnd == null || end.after(maxEnd))) {
                    maxEnd = end;
                }
            }
            if (maxEnd != null) return !now.before(maxEnd);
        }
        if (!TextUtils.isEmpty(lop.beGiang) && lop.beGiang.length() >= 10) {
            Date end = parse("yyyy-MM-dd HH:mm", lop.beGiang.substring(0, 10) + " 00:00");
            return end != null && !now.before(end);
        }
        return false;
    }

    public static boolean isSessionFinished(LopHoc lop, BuoiHoc session, Date now) {
        if (lop == null || session == null) return false;
        if ("Huy".equals(session.trangThai)) return false;
        return isFinished(session.ngay, lop, now);
    }

    public static String sessionEndLabel(LopHoc lop, BuoiHoc session) {
        Date end = sessionEnd(session == null ? null : session.ngay, lop);
        if (end == null) return "--";
        SimpleDateFormat format = new SimpleDateFormat("dd/MM/yyyy HH:mm", Locale.US);
        format.setTimeZone(VN);
        return format.format(end);
    }

    /**
     * Thời điểm mở nhập điểm Chuyên cần / Giữa kỳ: sau buổi 10 + 3 ngày (00:00 giờ Việt Nam).
     * Khớp quy tắc dữ liệu mẫu: ngay_buoi_10 + 3 <= hôm nay.
     */
    public static Date midtermOpenDate(List<BuoiHoc> sessions) {
        if (sessions == null) return null;
        for (BuoiHoc b : sessions) {
            if (b == null || "Huy".equals(b.trangThai)) continue;
            if (b.soThuTu == 10 && !TextUtils.isEmpty(b.ngay) && b.ngay.length() >= 10) {
                return addDays(b.ngay.substring(0, 10), 3);
            }
        }
        return null;
    }

    private static Date addDays(String ngay, int days) {
        Date d = parse("yyyy-MM-dd", ngay);
        if (d == null) return null;
        Calendar c = Calendar.getInstance(VN);
        c.setTime(d);
        c.add(Calendar.DAY_OF_MONTH, days);
        c.set(Calendar.HOUR_OF_DAY, 0);
        c.set(Calendar.MINUTE, 0);
        c.set(Calendar.SECOND, 0);
        c.set(Calendar.MILLISECOND, 0);
        return c.getTime();
    }

    public static String dateLabel(Date date) {
        if (date == null) return "";
        SimpleDateFormat format = new SimpleDateFormat("dd/MM/yyyy", Locale.US);
        format.setTimeZone(VN);
        return format.format(date);
    }
}
