package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class Assignment {
    @SerializedName("id") public int id;
    @SerializedName("lop_id") public int lopId;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("trang_thai_lop") public String trangThaiLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("tieu_de") public String tieuDe;
    @SerializedName("mo_ta") public String moTa;
    @SerializedName("loai") public String loai;
    @SerializedName("han_nop") public String hanNop;
    @SerializedName("diem_toi_da") public String diemToiDa;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("ngay_tao") public String ngayTao;
    @SerializedName("so_hoc_vien") public int soHocVien;
    @SerializedName("so_bai_nop") public int soBaiNop;
    @SerializedName("so_da_cham") public int soDaCham;
    @SerializedName("qua_han") public boolean quaHan;
}
