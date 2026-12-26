package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class BuoiHoc {
    @SerializedName("id") public int id;
    @SerializedName("lop_id") public int lopId;
    @SerializedName("ngay") public String ngay;
    @SerializedName("so_thu_tu") public int soThuTu;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("ghi_chu") public String ghiChu;
    @SerializedName("ma_lop") public String maLop;
    @SerializedName("ten_khoa_hoc") public String tenKhoaHoc;
    @SerializedName("ten_phong") public String tenPhong;
    @SerializedName("ten_giao_vien") public String tenGiaoVien;
    @SerializedName("gio_ket_thuc") public String gioKetThuc;
    /** Server tính theo giờ VN; null nếu dữ liệu cũ chưa trả về. */
    @SerializedName("da_ket_thuc") public Boolean daKetThuc;

    public String label() {
        return "Buổi " + soThuTu + " • " + ngay;
    }
}
