package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

public class ChuyenCan {
    @SerializedName("lop_id") public int lopId;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("tong_luot") public int tongLuot;
    @SerializedName("co_mat") public int coMat;
    @SerializedName("di_muon") public int diMuon;
    @SerializedName("vang_co_phep") public int vangCoPhep;
    @SerializedName("vang_khong_phep") public int vangKhongPhep;
    @SerializedName("ty_le_chuyen_can") public String tyLeChuyenCan;
}
