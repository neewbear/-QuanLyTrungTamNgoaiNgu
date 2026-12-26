package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class Material {
    @SerializedName("id") public int id;
    @SerializedName("lop_id") public int lopId;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("trang_thai_lop") public String trangThaiLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("ten_giao_vien") public String tenGiaoVien;
    @SerializedName("tieu_de") public String tieuDe;
    @SerializedName("mo_ta") public String moTa;
    @SerializedName("loai") public String loai;
    @SerializedName("dung_luong") public String dungLuong;
    @SerializedName("duong_dan") public String duongDan;
    @SerializedName("ngay_dang") public String ngayDang;
}
