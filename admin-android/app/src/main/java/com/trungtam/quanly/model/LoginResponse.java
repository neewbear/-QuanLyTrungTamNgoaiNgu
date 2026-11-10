package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

public class LoginResponse {
    @SerializedName("message") public String message;
    @SerializedName("token") public String token;
    @SerializedName("user") public User user;
}
