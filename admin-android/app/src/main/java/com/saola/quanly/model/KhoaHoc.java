package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class KhoaHoc {
    @SerializedName("id") public int id;
    @SerializedName("mon_id") public int monId;
    @SerializedName("ten_mon") public String tenMon;
    @SerializedName("ten") public String ten;
    @SerializedName("trinh_do") public String trinhDo;
    @SerializedName("mo_ta") public String moTa;
    @SerializedName("so_buoi") public int soBuoi;
    @SerializedName("hoc_phi") public String hocPhi;
    @SerializedName("so_lop") public int soLop;
}
