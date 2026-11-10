package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

public class User {
    @SerializedName("id") public int id;
    @SerializedName("ten_dang_nhap") public String tenDangNhap;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("email") public String email;
    @SerializedName("vai_tro") public String vaiTro;
    @SerializedName("giao_vien_id") public Integer giaoVienId;
    @SerializedName("hoc_vien_id") public Integer hocVienId;
    @SerializedName("trang_thai") public Boolean trangThai;
}
