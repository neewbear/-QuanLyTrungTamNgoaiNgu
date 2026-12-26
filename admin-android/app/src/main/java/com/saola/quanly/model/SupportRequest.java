package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class SupportRequest {
    @SerializedName("id") public int id;
    @SerializedName("nguoi_dung_id") public int nguoiDungId;
    @SerializedName("ten_dang_nhap") public String tenDangNhap;
    @SerializedName("vai_tro") public String vaiTro;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("tieu_de") public String tieuDe;
    @SerializedName("loai") public String loai;
    @SerializedName("noi_dung") public String noiDung;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("phan_hoi") public String phanHoi;
    @SerializedName("ngay_tao") public String ngayTao;
    @SerializedName("ngay_cap_nhat") public String ngayCapNhat;
}
