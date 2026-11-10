package com.trungtam.quanly.api;

import com.trungtam.quanly.BuildConfig;

import java.util.concurrent.TimeUnit;

import okhttp3.OkHttpClient;
import okhttp3.Request;
import retrofit2.Retrofit;
import retrofit2.converter.gson.GsonConverterFactory;

public class ApiClient {
    private static String token = "";
    private static String baseUrl = BuildConfig.API_BASE_URL;
    private static Retrofit retrofit;

    private ApiClient() {
    }

    public static void setToken(String value) {
        token = value == null ? "" : value;
        retrofit = null;
    }

    public static String getBaseUrl() {
        return baseUrl;
    }

    public static void setBaseUrl(String value) {
        if (value == null || value.trim().isEmpty()) return;
        String normalized = value.trim();
        if (!normalized.endsWith("/")) normalized = normalized + "/";
        baseUrl = normalized;
        retrofit = null;
    }

    public static ApiService getService() {
        if (retrofit == null) {
            OkHttpClient client = new OkHttpClient.Builder()
                    .addInterceptor(chain -> {
                        Request original = chain.request();
                        Request.Builder builder = original.newBuilder();
                        if (!token.isEmpty()) {
                            builder.header("Authorization", "Bearer " + token);
                        }
                        return chain.proceed(builder.build());
                    })
                    .connectTimeout(20, TimeUnit.SECONDS)
                    .readTimeout(30, TimeUnit.SECONDS)
                    .build();

            retrofit = new Retrofit.Builder()
                    .baseUrl(baseUrl)
                    .client(client)
                    .addConverterFactory(GsonConverterFactory.create())
                    .build();
        }
        return retrofit.create(ApiService.class);
    }
}
