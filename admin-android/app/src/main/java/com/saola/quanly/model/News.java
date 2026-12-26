package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class News {
    @SerializedName("id") public int id;
    @SerializedName("tieu_de") public String tieuDe;
    @SerializedName("tom_tat") public String tomTat;
    @SerializedName("noi_dung") public String noiDung;
    @SerializedName("danh_muc") public String danhMuc;
    @SerializedName("ngay_dang") public String ngayDang;
    @SerializedName("ghim") public boolean ghim;
}
