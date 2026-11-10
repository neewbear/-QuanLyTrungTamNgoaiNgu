package com.trungtam.quanly.model;

import com.google.gson.annotations.SerializedName;

import java.util.ArrayList;
import java.util.List;

public class StudentDetail {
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
    @SerializedName("lop") public List<Enrollment> lop = new ArrayList<>();

    public static class Enrollment {
        @SerializedName("ghi_danh_id") public int ghiDanhId;
        @SerializedName("trang_thai") public String trangThai;
        @SerializedName("ngay_ghi_danh") public String ngayGhiDanh;
        @SerializedName("lop_id") public int lopId;
        @SerializedName("ma_lop") public String maLop;
        @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
        @SerializedName("ten_giao_vien") public String tenGiaoVien;
    }
}
