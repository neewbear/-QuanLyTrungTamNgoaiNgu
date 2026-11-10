package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

public class HocVien {
    @SerializedName("id") public int id;
    @SerializedName("nguoi_dung_id") public int nguoiDungId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("ngay_sinh") public String ngaySinh;
    @SerializedName("so_dien_thoai") public String soDienThoai;
    @SerializedName("phu_huynh_nguoi_dung_id") public Integer phuHuynhNguoiDungId;
    @SerializedName("ten_dang_nhap") public String tenDangNhap;
    @SerializedName("email") public String email;
    @SerializedName("trang_thai") public Boolean trangThai;
    @SerializedName("so_lop") public int soLop;
}
