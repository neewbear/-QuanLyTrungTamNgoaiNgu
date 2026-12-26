package com.saola.quanly.util;

import android.content.Context;

import androidx.core.content.ContextCompat;

import com.saola.quanly.R;
import com.saola.quanly.model.LopHoc;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

/** Gom lớp theo khối ngôn ngữ / môn học để danh sách Admin gọn và dễ tìm. */
public final class SubjectUtils {
    public static final String ENG = "Tiếng Anh";
    public static final String CN = "Tiếng Trung";
    public static final String JP = "Tiếng Nhật";
    public static final String KR = "Tiếng Hàn";
    public static final String FR = "Tiếng Pháp";
    public static final String IT = "Tin học";
    public static final String KHAC = "Khác";

    public static final List<String> ORDER = Collections.unmodifiableList(
            Arrays.asList(ENG, CN, JP, KR, FR, IT, KHAC));

    private SubjectUtils() {
    }

    /** Ưu tiên tiền tố mã lớp (ENG/CN/JP/KR/FR/IT), sau đó tới tên môn học. */
    public static String subjectOf(LopHoc lop) {
        if (lop == null) return KHAC;
        String code = lop.maLop == null ? "" : lop.maLop.trim().toUpperCase(Locale.ROOT);
        if (code.startsWith("ENG")) return ENG;
        if (code.startsWith("CN")) return CN;
        if (code.startsWith("JP")) return JP;
        if (code.startsWith("KR")) return KR;
        if (code.startsWith("FR")) return FR;
        if (code.startsWith("IT")) return IT;
        String mon = lop.tenMon == null ? "" : lop.tenMon.trim();
        for (String name : ORDER) {
            if (name.equalsIgnoreCase(mon)) return name;
        }
        return KHAC;
    }

    public static int orderOf(String subject) {
        int index = ORDER.indexOf(subject);
        return index < 0 ? ORDER.size() : index;
    }

    public static int color(Context context, String subject) {
        int colorRes = R.color.lang_other;
        if (ENG.equals(subject)) colorRes = R.color.lang_eng;
        else if (CN.equals(subject)) colorRes = R.color.lang_cn;
        else if (JP.equals(subject)) colorRes = R.color.lang_jp;
        else if (KR.equals(subject)) colorRes = R.color.lang_kr;
        else if (FR.equals(subject)) colorRes = R.color.lang_fr;
        else if (IT.equals(subject)) colorRes = R.color.lang_it;
        return ContextCompat.getColor(context, colorRes);
    }

    /** Sắp lớp theo khối ngôn ngữ (Anh, Trung, Nhật, Hàn, Pháp, Tin học, Khác) rồi theo mã lớp. */
    public static void sortClasses(List<LopHoc> classes) {
        if (classes == null) return;
        Collections.sort(classes, (a, b) -> {
            int c = Integer.compare(orderOf(subjectOf(a)), orderOf(subjectOf(b)));
            if (c != 0) return c;
            String left = a == null || a.maLop == null ? "" : a.maLop;
            String right = b == null || b.maLop == null ? "" : b.maLop;
            int byCode = NameUtils.compareVi(left, right);
            if (byCode != 0) return byCode;
            String leftName = a == null || a.tenKhoaHoc == null ? "" : a.tenKhoaHoc;
            String rightName = b == null || b.tenKhoaHoc == null ? "" : b.tenKhoaHoc;
            return NameUtils.compareVi(leftName, rightName);
        });
    }
}
