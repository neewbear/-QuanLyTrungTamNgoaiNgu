package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class ClassStudent {
    @SerializedName("ghi_danh_id") public int ghiDanhId;
    @SerializedName("ngay_ghi_danh") public String ngayGhiDanh;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("hoc_vien_id") public int hocVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("ngay_sinh") public String ngaySinh;
    @SerializedName("so_dien_thoai") public String soDienThoai;
    @SerializedName("ten_dang_nhap") public String tenDangNhap;
    @SerializedName("hoc_phi") public String hocPhi;
    @SerializedName("da_dong") public String daDong;
    @SerializedName("con_no") public String conNo;
    @SerializedName("da_dong_du") public boolean daDongDu;
    @SerializedName("bi_khoa_hoc_phi") public boolean biKhoaHocPhi;
    @SerializedName("du_dieu_kien_hoc") public boolean duDieuKienHoc;
}
