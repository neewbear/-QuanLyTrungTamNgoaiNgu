package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class ApiError {
    @SerializedName("message") public String message;
    @SerializedName("conflict") public Conflict conflict;

    public static class Conflict {
        @SerializedName("LopHocId") public Integer lopHocId;
        @SerializedName("MaLop") public String maLop;
        @SerializedName("giao_vien") public String giaoVien;
        @SerializedName("phong") public String phong;
        @SerializedName("ThuTrongTuan") public Integer thuTrongTuan;
        @SerializedName("GioBatDau") public String gioBatDau;
        @SerializedName("GioKetThuc") public String gioKetThuc;
    }
}
