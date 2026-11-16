package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class PhongHoc {
    @SerializedName("id") public int id;
    @SerializedName("ten_phong") public String tenPhong;
    @SerializedName("suc_chua") public int sucChua;
    @SerializedName("so_lop") public int soLop;
}
