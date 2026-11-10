package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

import java.util.ArrayList;
import java.util.List;

public class Dashboard {
    @SerializedName("tong_hoc_vien") public int tongHocVien;
    @SerializedName("tong_giao_vien") public int tongGiaoVien;
    @SerializedName("tong_khoa_hoc") public int tongKhoaHoc;
    @SerializedName("lop_dang_mo") public int lopDangMo;
    @SerializedName("doanh_thu_thang") public String doanhThuThang;
    @SerializedName("ty_le_chuyen_can") public String tyLeChuyenCan;
    @SerializedName("lop_gan_day") public List<LopHoc> lopGanDay = new ArrayList<>();
    @SerializedName("buoi_sap_toi") public List<BuoiHoc> buoiSapToi = new ArrayList<>();

    public static class BuoiHoc {
        @SerializedName("id") public int id;
        @SerializedName("ngay") public String ngay;
        @SerializedName("so_thu_tu") public int soThuTu;
        @SerializedName("ma_lop") public String maLop;
        @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
        @SerializedName("ten_phong") public String tenPhong;
        @SerializedName("ten_giao_vien") public String tenGiaoVien;
    }
}
