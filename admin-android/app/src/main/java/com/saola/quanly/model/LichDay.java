package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class LichDay {
    @SerializedName("lop_id") public int lopId;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("ten_phong") public String tenPhong;
    @SerializedName("thu_trong_tuan") public int thuTrongTuan;
    @SerializedName("gio_bat_dau") public String gioBatDau;
    @SerializedName("gio_ket_thuc") public String gioKetThuc;
    @SerializedName("khai_giang") public String khaiGiang;
    @SerializedName("be_giang") public String beGiang;
}
