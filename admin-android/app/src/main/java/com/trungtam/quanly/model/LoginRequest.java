package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

public class LoginRequest {
    @SerializedName("ten_dang_nhap") public final String tenDangNhap;
    @SerializedName("mat_khau") public final String matKhau;

    public LoginRequest(String tenDangNhap, String matKhau) {
        this.tenDangNhap = tenDangNhap;
        this.matKhau = matKhau;
    }
}
