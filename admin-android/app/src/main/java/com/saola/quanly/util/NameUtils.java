package com.saola.quanly.util;

import java.text.Collator;
import java.text.Normalizer;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * So sánh tên theo bảng chữ cái tiếng Việt và chuẩn hóa từ khóa tìm kiếm
 * (không phân biệt chữ hoa/thường, có dấu hay không dấu).
 */
public final class NameUtils {
    private static final Collator VI_COLLATOR = Collator.getInstance(
            new Locale.Builder().setLanguage("vi").setRegion("VN").build());
    private static final Pattern DIACRITICS =
            Pattern.compile("\\p{InCombiningDiacriticalMarks}+");

    private NameUtils() {
    }

    /** So sánh alphabetic theo tiếng Việt (null coi như chuỗi rỗng). */
    public static int compareVi(String a, String b) {
        String left = a == null ? "" : a;
        String right = b == null ? "" : b;
        synchronized (VI_COLLATOR) {
            return VI_COLLATOR.compare(left, right);
        }
    }

    /** Chuẩn hóa để tìm kiếm: chữ thường, bỏ dấu, đ -> d. */
    public static String searchKey(String input) {
        if (input == null) return "";
        String value = Normalizer.normalize(input, Normalizer.Form.NFD);
        value = DIACRITICS.matcher(value).replaceAll("");
        value = value.replace('đ', 'd').replace('Đ', 'D');
        return value.toLowerCase(Locale.ROOT).trim();
    }
}
