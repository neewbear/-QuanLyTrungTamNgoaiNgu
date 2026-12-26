package com.saola.quanly.api;

import com.google.gson.Gson;
import com.saola.quanly.model.ApiError;
import com.saola.quanly.util.FormatUtils;

import java.net.ConnectException;
import java.net.SocketTimeoutException;
import java.net.UnknownHostException;

import javax.net.ssl.SSLException;

import retrofit2.Response;

public final class ApiUtils {
    private ApiUtils() {
    }

    public static String errorMessage(Response<?> response) {
        try {
            if (response.errorBody() != null) {
                String body = response.errorBody().string();
                ApiError error = new Gson().fromJson(body, ApiError.class);
                if (error != null && error.message != null && !error.message.isEmpty()) {
                    if (error.conflict != null) {
                        ApiError.Conflict c = error.conflict;
                        StringBuilder detail = new StringBuilder();
                        if (c.maLop != null) detail.append("Lớp ").append(c.maLop);
                        if (c.giaoVien != null) {
                            if (detail.length() > 0) detail.append(" - ");
                            detail.append("GV ").append(c.giaoVien);
                        }
                        if (c.phong != null) {
                            if (detail.length() > 0) detail.append(" - ");
                            detail.append("Phòng ").append(c.phong);
                        }
                        if (c.thuTrongTuan != null && c.thuTrongTuan >= 2 && c.thuTrongTuan <= 8) {
                            if (detail.length() > 0) detail.append(" - ");
                            detail.append(FormatUtils.dayNameFull(c.thuTrongTuan - 1));
                        }
                        if (c.gioBatDau != null && c.gioKetThuc != null) {
                            if (detail.length() > 0) detail.append(" ");
                            detail.append(FormatUtils.time(c.gioBatDau)).append("-")
                                    .append(FormatUtils.time(c.gioKetThuc));
                        }
                        if (detail.length() > 0) {
                            return error.message + " (" + detail + ")";
                        }
                    }
                    return error.message;
                }
            }
        } catch (Exception ignored) {
        }
        return fallbackMessage(response.code());
    }

    private static String fallbackMessage(int code) {
        switch (code) {
            case 400:
                return "Dữ liệu gửi lên không hợp lệ (400).";
            case 401:
                return "Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.";
            case 403:
                return "Tài khoản không có quyền thực hiện chức năng này.";
            case 404:
                return "Không tìm thấy dữ liệu yêu cầu (404).";
            case 409:
                return "Dữ liệu bị trùng hoặc đang được sử dụng.";
            case 422:
                return "Dữ liệu chưa đúng định dạng (422).";
            case 429:
                return "Quá nhiều yêu cầu. Vui lòng thử lại sau ít phút.";
            default:
                return code >= 500
                        ? "Máy chủ đang gặp sự cố (" + code + "). Vui lòng thử lại."
                        : "Lỗi máy chủ (" + code + ")";
        }
    }

    public static String networkMessage(Throwable throwable) {
        Throwable cause = throwable;
        while (cause != null) {
            if (cause instanceof SocketTimeoutException) {
                return "Máy chủ phản hồi quá lâu. Kiểm tra mạng hoặc thử lại sau.";
            }
            if (cause instanceof UnknownHostException) {
                return "Không tìm thấy máy chủ. Kiểm tra lại địa chỉ API.";
            }
            if (cause instanceof ConnectException) {
                return "Không kết nối được máy chủ. Kiểm tra backend đã chạy chưa.";
            }
            if (cause instanceof SSLException) {
                return "Lỗi bảo mật kết nối (SSL). Kiểm tra chứng chỉ máy chủ.";
            }
            cause = cause.getCause();
        }
        String detail = throwable == null ? null : throwable.getMessage();
        if (detail == null || detail.trim().isEmpty()) {
            return "Không kết nối được máy chủ. Kiểm tra mạng và URL API.";
        }
        return "Không kết nối được máy chủ: " + detail;
    }
}
