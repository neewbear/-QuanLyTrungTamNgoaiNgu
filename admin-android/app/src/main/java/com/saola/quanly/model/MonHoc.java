package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class MonHoc {
    @SerializedName("id") public int id;
    @SerializedName("ten") public String ten;
    @SerializedName("so_khoa_hoc") public int soKhoaHoc;
}
