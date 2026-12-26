package com.saola.quanly.util;

import com.saola.quanly.model.KhoaHoc;
import com.saola.quanly.model.LopHoc;

import java.util.List;
import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Quy uoc ma lop: <MA NGON NGU><BAC>-<STT>-<NAM KHAI GIANG>
 * Vi du: ENG1-01-2026 (Tieng Anh giao tiep A1, lop 01, khai giang 2026).
 * Ma ngon ngu: ENG (Anh), CN (Trung), JP (Nhat), KR (Han), FR (Phap), IT (Tin hoc).
 */
public final class ClassCodeUtils {
    public static final String PATTERN = "^(ENG|CN|JP|KR|FR|IT)([1-9][0-9]?)-(0[1-9]|[1-9][0-9])-([0-9]{4})$";
    public static final String HINT = "ENG1-01-2026";
    private static final Pattern CODE = Pattern.compile(PATTERN);

    private ClassCodeUtils() {
    }

    public static String normalize(String value) {
        if (value == null) return "";
        return value.trim().toUpperCase(Locale.ROOT).replaceAll("\\s+", "");
    }

    public static boolean isValidFormat(String value) {
        return CODE.matcher(normalize(value)).matches();
    }

    public static String prefixForSubject(String tenMon) {
        if (tenMon == null) return null;
        switch (tenMon.trim()) {
            case "Tiếng Anh":
                return "ENG";
            case "Tin học":
                return "IT";
            case "Tiếng Nhật":
                return "JP";
            case "Tiếng Hàn":
                return "KR";
            case "Tiếng Trung":
                return "CN";
            case "Tiếng Pháp":
                return "FR";
            default:
                return null;
        }
    }

    /** Bac cua khoa hoc = so thu tu khoa trong cung mon hoc (tinh theo id tang dan). */
    public static int levelOfCourse(List<KhoaHoc> courses, int courseId) {
        if (courses == null) return 1;
        KhoaHoc target = null;
        for (KhoaHoc k : courses) {
            if (k.id == courseId) {
                target = k;
                break;
            }
        }
        if (target == null) return 1;
        int level = 0;
        for (KhoaHoc k : courses) {
            if (k.monId == target.monId && k.id <= target.id) level++;
        }
        return Math.max(level, 1);
    }

    /** Goi y ma lop tiep theo: <prefix><level>-<STT>-<nam>, STT = so lon nhat cung dau ma + 1. */
    public static String suggestNext(String prefix, int level, String khaiGiang, List<LopHoc> classes) {
        if (prefix == null || khaiGiang == null || !khaiGiang.matches("\\d{4}-\\d{2}-\\d{2}")) return null;
        String head = prefix + level + "-";
        int maxSeq = 0;
        if (classes != null) {
            for (LopHoc l : classes) {
                String ma = normalize(l.maLop);
                if (!ma.startsWith(head)) continue;
                Matcher m = CODE.matcher(ma);
                if (m.matches()) {
                    try {
                        int seq = Integer.parseInt(m.group(3));
                        if (seq > maxSeq) maxSeq = seq;
                    } catch (NumberFormatException ignored) {
                    }
                }
            }
        }
        if (maxSeq >= 99) return null;
        return String.format(Locale.US, "%s%02d-%s", head, maxSeq + 1, khaiGiang.substring(0, 4));
    }
}
