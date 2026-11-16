package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DauDiem {
    @SerializedName("id") public int id;
    @SerializedName("khoa_hoc_id") public int khoaHocId;
    @SerializedName("ten") public String ten;
    @SerializedName("he_so") public String heSo;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;

    public String label() {
        return ten + " (hệ số " + heSo + ")";
    }
}
