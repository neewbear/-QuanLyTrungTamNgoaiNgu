package com.saola.quanly.util;

import android.content.Context;
import android.content.SharedPreferences;

import com.google.gson.Gson;
import com.saola.quanly.api.ApiClient;
import com.saola.quanly.model.User;

public class SessionManager {
    private static final String PREF = "quanly_session";
    private static final String KEY_TOKEN = "token";
    private static final String KEY_USER = "user";
    private static final String KEY_BASE_URL = "base_url";
    private static final String KEY_LAST_USERNAME = "last_username";

    private final SharedPreferences prefs;
    private final Gson gson = new Gson();

    public SessionManager(Context context) {
        prefs = context.getApplicationContext().getSharedPreferences(PREF, Context.MODE_PRIVATE);
        String savedUrl = prefs.getString(KEY_BASE_URL, "");
        if (savedUrl != null && !savedUrl.isEmpty()) {
            ApiClient.setBaseUrl(savedUrl);
        }
        ApiClient.setToken(prefs.getString(KEY_TOKEN, ""));
    }

    public void save(String token, User user) {
        prefs.edit()
                .putString(KEY_TOKEN, token)
                .putString(KEY_USER, gson.toJson(user))
                .apply();
        ApiClient.setToken(token);
    }

    public String getToken() {
        return prefs.getString(KEY_TOKEN, "");
    }

    public User getUser() {
        String json = prefs.getString(KEY_USER, null);
        if (json == null) return null;
        try {
            return gson.fromJson(json, User.class);
        } catch (Exception e) {
            return null;
        }
    }

    public boolean isLoggedIn() {
        return !getToken().isEmpty() && getUser() != null;
    }

    public String getBaseUrl() {
        String saved = prefs.getString(KEY_BASE_URL, "");
        return saved == null || saved.isEmpty() ? ApiClient.getBaseUrl() : saved;
    }

    public void setBaseUrl(String url) {
        prefs.edit().putString(KEY_BASE_URL, url).apply();
        ApiClient.setBaseUrl(url);
    }

    public String getLastUsername() {
        return prefs.getString(KEY_LAST_USERNAME, "");
    }

    public void setLastUsername(String username) {
        prefs.edit().putString(KEY_LAST_USERNAME, username == null ? "" : username).apply();
    }

    public void logout() {
        prefs.edit().remove(KEY_TOKEN).remove(KEY_USER).apply();
        ApiClient.setToken("");
    }
}
