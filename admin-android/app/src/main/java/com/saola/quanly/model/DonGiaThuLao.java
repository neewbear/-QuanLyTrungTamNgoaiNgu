package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class DonGiaThuLao {
    @SerializedName("id") public int id;
    @SerializedName("mon_id") public int monId;
    @SerializedName("ten_mon") public String tenMon;
    @SerializedName("trinh_do") public String trinhDo;
    @SerializedName("don_gia_moi_tiet") public String donGiaMoiTiet;
    @SerializedName("ghi_chu") public String ghiChu;

    public String label() {
        return (tenMon == null ? "--" : tenMon) + " • " + (trinhDo == null ? "--" : trinhDo);
    }
}
