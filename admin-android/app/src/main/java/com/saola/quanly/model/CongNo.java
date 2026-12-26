package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class CongNo {
    @SerializedName("ghi_danh_id") public int ghiDanhId;
    @SerializedName("hoc_vien_id") public int hocVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("hoc_phi") public String hocPhi;
    @SerializedName("da_dong") public String daDong;
    @SerializedName("con_no") public String conNo;
    @SerializedName("han_thanh_toan") public String hanThanhToan;
    @SerializedName("qua_han") public boolean quaHan;
    @SerializedName("bi_khoa_hoc_phi") public boolean biKhoaHocPhi;
    @SerializedName("du_dieu_kien_hoc") public boolean duDieuKienHoc;
}
