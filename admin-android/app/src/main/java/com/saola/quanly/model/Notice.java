package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class Notice {
    @SerializedName("id") public int id;
    @SerializedName("lop_id") public int lopId;
    @SerializedName("tieu_de") public String tieuDe;
    @SerializedName("noi_dung") public String noiDung;
    @SerializedName("dang_luc") public String dangLuc;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("so_da_doc") public int soDaDoc;
}
