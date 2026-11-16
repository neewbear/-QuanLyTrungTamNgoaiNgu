package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DiemTrungBinh {
    @SerializedName("giao_vien_id") public int giaoVienId;
    @SerializedName("ten_giao_vien") public String tenGiaoVien;
    @SerializedName("so_lop") public int soLop;
    @SerializedName("so_diem") public int soDiem;
    @SerializedName("diem_trung_binh") public String diemTrungBinh;
}
