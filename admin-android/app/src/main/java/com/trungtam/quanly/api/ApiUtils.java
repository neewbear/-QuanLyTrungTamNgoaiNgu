package com.trungtam.quanly.api;

import com.google.gson.Gson;
import com.trungtam.quanly.model.ApiError;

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
                    return error.message;
                }
            }
        } catch (Exception ignored) {
        }
        return "Lỗi máy chủ (" + response.code() + ")";
    }

    public static String networkMessage(Throwable throwable) {
        if (throwable == null || throwable.getMessage() == null) {
            return "Không kết nối được máy chủ. Kiểm tra mạng và URL API.";
        }
        return "Không kết nối được máy chủ: " + throwable.getMessage();
    }
}
