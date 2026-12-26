package com.saola.quanly.model;

import com.google.gson.annotations.SerializedName;

public class AssignmentSubmission {
    @SerializedName("bai_lam_id") public Integer baiLamId;
    @SerializedName("hoc_vien_id") public int hocVienId;
    @SerializedName("ho_ten") public String hoTen;
    @SerializedName("ten_dang_nhap") public String tenDangNhap;
    @SerializedName("trang_thai_ghi_danh") public String trangThaiGhiDanh;
    @SerializedName("noi_dung") public String noiDung;
    @SerializedName("diem") public String diem;
    @SerializedName("nhan_xet") public String nhanXet;
    @SerializedName("trang_thai") public String trangThai;
    @SerializedName("ngay_nop") public String ngayNop;

    public boolean daNop() {
        return baiLamId != null;
    }

    public boolean daCham() {
        return "DaCham".equals(trangThai);
    }
}
